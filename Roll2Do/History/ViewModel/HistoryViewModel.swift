import Foundation
import Observation
import Roll2DoCore

@MainActor @Observable
final class HistoryViewModel {
    enum ViewState {
        case idle
        case loading
        case loaded
        case error(UserFacingError)
    }

    enum Filter: Equatable, Hashable {
        case all
        case freeRolls
        case task(String)

        var title: String {
            switch self {
            case .all: "All"
            case .freeRolls: "Free Rolls"
            case let .task(name): name
            }
        }

        var emptyTitle: String {
            switch self {
            case .all: "No Rolls Yet"
            case .freeRolls: "No Free Rolls"
            case .task: "No Rolls for This Task"
            }
        }

        var emptyDescription: String {
            switch self {
            case .all: "Your roll history will appear here."
            case .freeRolls: "Use the Roll tab to make free rolls."
            case .task: "Roll dice on this task to see history here."
            }
        }
    }

    private(set) var viewState: ViewState = .idle
    private(set) var entries: [RollHistoryEntry] = []
    var filter: Filter = .all
    var alertError: UserFacingError?

    var canClear: Bool {
        guard case .loaded = viewState else { return false }
        return !entries.isEmpty
    }

    var uniqueTaskNames: [String] {
        Array(Set(entries.compactMap(\.taskName))).sorted()
    }

    var filteredEntries: [RollHistoryEntry] {
        switch filter {
        case .all:
            entries
        case .freeRolls:
            entries.filter { $0.taskName == nil }
        case let .task(name):
            entries.filter { $0.taskName == name }
        }
    }

    private static let loadError = UserFacingError(
        title: "Couldn't Load Your Roll History",
        message: "Roll2Do couldn't read your past rolls. Close the app and open it again."
    )

    private let repository: HistoryRepositoryProtocol
    private var watcherTask: Task<Void, Never>?

    init(repository: HistoryRepositoryProtocol = HistoryRepository()) {
        self.repository = repository
    }

    func setup() async {
        guard case .idle = viewState else { return }
        viewState = .loading
        do {
            entries = try await repository.fetchAll()
            viewState = .loaded
            startWatching()
        } catch {
            viewState = .error(Self.loadError)
        }
    }

    func deleteEntries(at offsets: IndexSet) {
        let toDelete = offsets.map { filteredEntries[$0] }
        Task {
            for entry in toDelete {
                do {
                    try await repository.delete(id: entry.id)
                } catch {
                    let roll = entry.taskName.map { "Your \(entry.rollValue) for \($0)" }
                        ?? "Your free roll of \(entry.rollValue)"
                    alertError = UserFacingError(
                        title: "Couldn't Delete That Roll",
                        message: "\(roll) is still in your history. Try deleting it again."
                    )
                    return
                }
            }
        }
    }

    func clear() {
        Task {
            do {
                try await repository.clear()
                // A task filter would point at a task with no rolls left.
                filter = .all
            } catch {
                alertError = UserFacingError(
                    title: "Couldn't Clear Your History",
                    message: "Your rolls are all still there. Try clearing them again."
                )
            }
        }
    }

    private func startWatching() {
        watcherTask?.cancel()
        watcherTask = Task { [weak self, repository] in
            let stream = await repository.historyStream()
            do {
                for try await items in stream {
                    self?.entries = items
                }
            } catch {
                self?.viewState = .error(Self.loadError)
            }
        }
    }

    isolated deinit {
        watcherTask?.cancel()
    }
}
