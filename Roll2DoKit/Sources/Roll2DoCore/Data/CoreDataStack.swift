import CoreData
import Foundation

final class CoreDataStack: @unchecked Sendable {
    static let shared = CoreDataStack()

    /// The app and its widgets are separate processes. This folder is the only
    /// one they can both open.
    private static let appGroup = "group.com.nikasalia.Roll2Do"

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "Roll2Do", managedObjectModel: Self.loadModel())

        let url = inMemory ? URL(fileURLWithPath: "/dev/null") : Self.storeURL
        let store = NSPersistentStoreDescription(url: url)
        store.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
        store.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)
        container.persistentStoreDescriptions = [store]

        Self.takingTurns(at: url) {
            container.loadPersistentStores { _, error in
                if let error {
                    fatalError("CoreData failed to load persistent stores: \(error)")
                }
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergePolicy(merge: .mergeByPropertyObjectTrumpMergePolicyType)
    }

    func newBackgroundContext() -> NSManagedObjectContext {
        let ctx = container.newBackgroundContext()
        ctx.mergePolicy = NSMergePolicy(merge: .mergeByPropertyObjectTrumpMergePolicyType)
        // Never trust a cached row: the other process may have changed it.
        ctx.stalenessInterval = 0
        return ctx
    }

    /// Core Data only tells a context about changes made in its own process.
    /// This brings in the rest, so a roll in a widget reaches an open screen.
    func mergeChangesFromOtherProcesses(into context: NSManagedObjectContext) {
        let author = Bundle.main.bundleIdentifier ?? "Roll2Do"
        let coordinator = container.persistentStoreCoordinator
        let changes = NotificationCenter.default.notifications(
            named: .NSPersistentStoreRemoteChange,
            object: coordinator
        ).map { _ in }
        let start = coordinator.currentPersistentHistoryToken(fromStores: nil)

        Task {
            await context.perform { context.transactionAuthor = author }
            var token = start
            for await _ in changes {
                token = await context.perform { [token] in
                    Self.mergeHistory(after: token, notBy: author, into: context)
                }
            }
        }
    }

    /// Returns where to continue next time.
    private static func mergeHistory(
        after token: NSPersistentHistoryToken?,
        notBy author: String,
        into context: NSManagedObjectContext
    ) -> NSPersistentHistoryToken? {
        let request = NSPersistentHistoryChangeRequest.fetchHistory(after: token)
        // Quiet on purpose: the token stays put, so the next change tries again.
        guard let result = try? context.execute(request) as? NSPersistentHistoryResult,
              let transactions = result.result as? [NSPersistentHistoryTransaction]
        else { return token }

        for transaction in transactions where transaction.author != author {
            context.mergeChanges(fromContextDidSave: transaction.objectIDNotification())
        }
        return transactions.last?.token ?? token
    }

    /// The app and its widgets can start at the same moment, like right after an
    /// update. Moving the database to a new version fails when two processes do
    /// it at once, so the second one waits here.
    private static func takingTurns(at url: URL, _ work: () -> Void) {
        let lock = open(url.appendingPathExtension("lock").path, O_CREAT | O_RDWR, 0o600)
        // Closing it lets the next one in.
        defer { close(lock) }
        flock(lock, LOCK_EX)
        work()
    }

    /// In this package's bundle, so the app and its widgets both find it.
    private static func loadModel() -> NSManagedObjectModel {
        guard let url = Bundle.module.url(forResource: "Roll2Do", withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: url)
        else {
            fatalError("The Roll2Do data model is missing from the app")
        }
        return model
    }

    private static var storeURL: URL {
        guard let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) else {
            fatalError("Missing the App Group \(appGroup), check the target's entitlements")
        }
        return folder.appending(path: "Roll2Do.sqlite")
    }
}
