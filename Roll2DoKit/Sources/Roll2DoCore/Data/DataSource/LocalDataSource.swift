import CoreData
import Foundation

protocol LocalDataSourceProtocol: Actor {
    // Generic persistence (collections).
    // Reads throw when the store can't be read, so `nil` and `[]` only ever
    // mean "not there", never "we couldn't look".
    func fetchOne<T: PersistableModel>(_: T.Type, id: UUID) async throws -> T?
    func fetchAll<T: PersistableModel>(
        _: T.Type,
        matching query: Query<T>,
        sortedBy field: T.Field,
        ascending: Bool
    ) async throws -> [T]
    func upsert(_ value: some PersistableModel) async throws
    /// All or nothing: every value is stored in one save, or none are.
    func upsertTogether(_ values: [any PersistableModel]) async throws
    func delete(_: (some PersistableModel).Type, id: UUID) async throws
    func deleteAll(_: (some PersistableModel).Type) async throws

    // Generic observation (FRC-backed).
    // Async streams are used over Combine to keep a single concurrency paradigm
    // (async/await + actors) throughout the codebase, with no framework dependency.
    // `observe` finishes when the row is deleted and throws when it can't be read.
    func observeAll<T: PersistableModel>(_: T.Type, sortedBy field: T.Field, ascending: Bool) -> AsyncThrowingStream<[T], Error>
    func observe<T: PersistableModel>(_: T.Type, id: UUID) -> AsyncThrowingStream<T, Error>

    // Generic singleton API (one row, fixed UUID).
    // `getSingleton` / `observeSingleton` coalesce missing rows to `T.defaultValue`.
    // The `IfPresent` variants surface absence as `nil`, for singletons where
    // "absent" is a meaningful state (e.g. no signed-in user).
    func getSingleton<T: PersistableSingleton>(_: T.Type) async throws -> T
    func getSingletonIfPresent<T: PersistableSingleton>(_: T.Type) async throws -> T?
    func setSingleton(_ value: some PersistableSingleton) async throws
    func observeSingleton<T: PersistableSingleton>(_: T.Type) -> AsyncThrowingStream<T, Error>
    func observeSingletonIfPresent<T: PersistableSingleton>(_: T.Type) -> AsyncThrowingStream<T?, Error>

    /// Generic predicate-based existence check
    func exists<T: PersistableModel>(_: T.Type, matching query: Query<T>) async throws -> Bool
}

extension LocalDataSourceProtocol {
    func fetchAll<T: PersistableModel>(_: T.Type, sortedBy field: T.Field, ascending: Bool) async throws -> [T] {
        try await fetchAll(T.self, matching: Query(), sortedBy: field, ascending: ascending)
    }
}

actor LocalDataSource: LocalDataSourceProtocol {
    private let stack: CoreDataStack
    /// Accessed only via context.perform; the queue makes access safe.
    private let context: NSManagedObjectContext

    init(stack: CoreDataStack = .shared) {
        self.stack = stack
        context = stack.newBackgroundContext()
        stack.mergeChangesFromOtherProcesses(into: context)
    }

    // MARK: - Generic persistence helpers

    func fetchOne<T: PersistableModel>(_: T.Type, id: UUID) async throws -> T? {
        try await withCheckedThrowingContinuation { continuation in
            context.perform { [context] in
                let request = NSFetchRequest<T.CDEntity>(entityName: T.entityName)
                request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
                request.fetchLimit = 1
                continuation.resume(with: Result { try context.fetch(request).first.map(T.map) })
            }
        }
    }

    func fetchAll<T: PersistableModel>(
        _: T.Type,
        matching query: Query<T>,
        sortedBy field: T.Field,
        ascending: Bool
    ) async throws -> [T] {
        try await withCheckedThrowingContinuation { continuation in
            context.perform { [context] in
                let request = NSFetchRequest<T.CDEntity>(entityName: T.entityName)
                request.predicate = query.toNSPredicate()
                request.sortDescriptors = [NSSortDescriptor(key: T.attributeName(for: field), ascending: ascending)]
                continuation.resume(with: Result { try context.fetch(request).map(T.map) })
            }
        }
    }

    func upsert(_ value: some PersistableModel) async throws {
        try await upsertTogether([value])
    }

    func upsertTogether(_ values: [any PersistableModel]) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            context.perform { [context] in
                do {
                    for value in values {
                        try Self.apply(value, in: context)
                    }
                    try context.save()
                    continuation.resume()
                } catch {
                    context.rollback()
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Updates the row with the value's id, or inserts it. Doesn't save.
    private static func apply<T: PersistableModel>(_ value: T, in context: NSManagedObjectContext) throws {
        let request = NSFetchRequest<T.CDEntity>(entityName: T.entityName)
        request.predicate = NSPredicate(format: "id == %@", value.id as CVarArg)
        request.fetchLimit = 1
        let existing = try context.fetch(request).first
        T.apply(value, to: existing ?? T.CDEntity(context: context))
    }

    func delete<T: PersistableModel>(_: T.Type, id: UUID) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            context.perform { [context] in
                do {
                    let request = NSFetchRequest<T.CDEntity>(entityName: T.entityName)
                    request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
                    request.fetchLimit = 1
                    if let cd = try context.fetch(request).first {
                        context.delete(cd)
                        try context.save()
                    }
                    continuation.resume()
                } catch {
                    context.rollback()
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    func deleteAll<T: PersistableModel>(_: T.Type) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            context.perform { [context] in
                do {
                    let request: NSFetchRequest<NSFetchRequestResult> = NSFetchRequest(entityName: T.entityName)
                    let delete = NSBatchDeleteRequest(fetchRequest: request)
                    delete.resultType = .resultTypeObjectIDs
                    let result = try context.execute(delete) as? NSBatchDeleteResult
                    if let ids = result?.result as? [NSManagedObjectID], !ids.isEmpty {
                        NSManagedObjectContext.mergeChanges(
                            fromRemoteContextSave: [NSDeletedObjectsKey: ids],
                            into: [context]
                        )
                    }
                    try context.save()
                    continuation.resume()
                } catch {
                    context.rollback()
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    // MARK: - Generic observation (FRC)

    nonisolated func observeAll<T: PersistableModel>(
        _: T.Type,
        sortedBy field: T.Field,
        ascending: Bool
    ) -> AsyncThrowingStream<[T], Error> {
        AsyncThrowingStream { continuation in
            let observer = FRCObserver<T>(
                context: context,
                sortKey: T.attributeName(for: field),
                ascending: ascending,
                predicate: nil,
                onUpdate: { items in continuation.yield(items) },
                onEmpty: nil,
                onFailure: { error in continuation.finish(throwing: error) }
            )
            observer.start()
            continuation.onTermination = { _ in observer.detach() }
        }
    }

    nonisolated func observe<T: PersistableModel>(_: T.Type, id: UUID) -> AsyncThrowingStream<T, Error> {
        AsyncThrowingStream { continuation in
            let observer = FRCObserver<T>(
                context: context,
                sortKey: "id",
                ascending: true,
                predicate: NSPredicate(format: "id == %@", id as CVarArg),
                onUpdate: { items in
                    if let item = items.first {
                        continuation.yield(item)
                    }
                },
                onEmpty: { continuation.finish() },
                onFailure: { error in continuation.finish(throwing: error) }
            )
            observer.start()
            continuation.onTermination = { _ in observer.detach() }
        }
    }

    // MARK: - Generic singleton API

    func getSingleton<T: PersistableSingleton>(_: T.Type) async throws -> T {
        try await getSingletonIfPresent(T.self) ?? T.defaultValue
    }

    func getSingletonIfPresent<T: PersistableSingleton>(_: T.Type) async throws -> T? {
        try await withCheckedThrowingContinuation { continuation in
            context.perform { [context] in
                let request = NSFetchRequest<T.CDEntity>(entityName: T.entityName)
                request.predicate = NSPredicate(format: "id == %@", T.singletonId as CVarArg)
                request.fetchLimit = 1
                continuation.resume(with: Result { try context.fetch(request).first.map(T.map) })
            }
        }
    }

    func setSingleton<T: PersistableSingleton>(_ value: T) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            context.perform { [context] in
                do {
                    let request = NSFetchRequest<T.CDEntity>(entityName: T.entityName)
                    request.predicate = NSPredicate(format: "id == %@", T.singletonId as CVarArg)
                    request.fetchLimit = 1
                    let existing = try context.fetch(request).first
                    let cd = existing ?? T.CDEntity(context: context)
                    T.apply(value, to: cd)
                    try context.save()
                    continuation.resume()
                } catch {
                    context.rollback()
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    nonisolated func observeSingleton<T: PersistableSingleton>(_: T.Type) -> AsyncThrowingStream<T, Error> {
        AsyncThrowingStream { continuation in
            let observer = SingletonObserver<T>(
                context: context,
                onUpdate: { value in continuation.yield(value ?? T.defaultValue) },
                onFailure: { error in continuation.finish(throwing: error) }
            )
            observer.start()
            continuation.onTermination = { _ in observer.detach() }
        }
    }

    nonisolated func observeSingletonIfPresent<T: PersistableSingleton>(_: T.Type) -> AsyncThrowingStream<T?, Error> {
        AsyncThrowingStream { continuation in
            let observer = SingletonObserver<T>(
                context: context,
                onUpdate: { value in continuation.yield(value) },
                onFailure: { error in continuation.finish(throwing: error) }
            )
            observer.start()
            continuation.onTermination = { _ in observer.detach() }
        }
    }

    // MARK: - Generic predicate-based existence check

    func exists<T: PersistableModel>(_: T.Type, matching query: Query<T>) async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            context.perform { [context] in
                let request = NSFetchRequest<T.CDEntity>(entityName: T.entityName)
                request.predicate = query.toNSPredicate()
                request.fetchLimit = 1
                continuation.resume(with: Result { try context.count(for: request) > 0 })
            }
        }
    }
}

// MARK: - FRC observer (collections + per-id, generic over PersistableModel)

private final class FRCObserver<T: PersistableModel>: NSObject, NSFetchedResultsControllerDelegate, @unchecked Sendable {
    private let frc: NSFetchedResultsController<T.CDEntity>
    private let onUpdate: @Sendable ([T]) -> Void
    private let onEmpty: (@Sendable () -> Void)?
    private let onFailure: @Sendable (Error) -> Void

    init(
        context: NSManagedObjectContext,
        sortKey: String,
        ascending: Bool,
        predicate: NSPredicate?,
        onUpdate: @escaping @Sendable ([T]) -> Void,
        onEmpty: (@Sendable () -> Void)?,
        onFailure: @escaping @Sendable (Error) -> Void
    ) {
        let request = NSFetchRequest<T.CDEntity>(entityName: T.entityName)
        request.sortDescriptors = [NSSortDescriptor(key: sortKey, ascending: ascending)]
        request.predicate = predicate
        frc = NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: context,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
        self.onUpdate = onUpdate
        self.onEmpty = onEmpty
        self.onFailure = onFailure
        super.init()
        frc.delegate = self
    }

    func start() {
        frc.managedObjectContext.perform {
            do {
                try self.frc.performFetch()
                self.emit()
            } catch {
                self.onFailure(error)
            }
        }
    }

    func detach() {
        frc.managedObjectContext.perform {
            self.frc.delegate = nil
        }
    }

    nonisolated func controllerDidChangeContent(_: NSFetchedResultsController<NSFetchRequestResult>) {
        emit()
    }

    private func emit() {
        let items = (frc.fetchedObjects ?? []).map(T.map)
        onUpdate(items)
        if items.isEmpty, let onEmpty {
            onEmpty()
        }
    }
}

// MARK: - Singleton observer (generic over PersistableSingleton)

private final class SingletonObserver<T: PersistableSingleton>: NSObject, NSFetchedResultsControllerDelegate, @unchecked Sendable {
    private let frc: NSFetchedResultsController<T.CDEntity>
    private let context: NSManagedObjectContext
    private let onUpdate: @Sendable (T?) -> Void
    private let onFailure: @Sendable (Error) -> Void

    init(
        context: NSManagedObjectContext,
        onUpdate: @escaping @Sendable (T?) -> Void,
        onFailure: @escaping @Sendable (Error) -> Void
    ) {
        self.context = context
        let request = NSFetchRequest<T.CDEntity>(entityName: T.entityName)
        request.predicate = NSPredicate(format: "id == %@", T.singletonId as CVarArg)
        // FRC requires a sort descriptor; sorting by id is stable and trivial.
        request.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]
        request.fetchLimit = 1
        frc = NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: context,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
        self.onUpdate = onUpdate
        self.onFailure = onFailure
        super.init()
        frc.delegate = self
    }

    func start() {
        context.perform {
            do {
                try self.frc.performFetch()
                self.emit()
            } catch {
                self.onFailure(error)
            }
        }
    }

    func detach() {
        context.perform {
            self.frc.delegate = nil
        }
    }

    nonisolated func controllerDidChangeContent(_: NSFetchedResultsController<NSFetchRequestResult>) {
        emit()
    }

    private func emit() {
        onUpdate(frc.fetchedObjects?.first.map(T.map))
    }
}
