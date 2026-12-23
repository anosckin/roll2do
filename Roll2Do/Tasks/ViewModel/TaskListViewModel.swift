import Foundation
import Observation
import Roll2DoCore

@MainActor @Observable
final class TaskListViewModel {
    enum ViewState {
        case idle
        case loading
        case loaded
        case error(UserFacingError)
    }

    private(set) var viewState: ViewState = .idle
    private(set) var tasks: [TaskItem] = []

    var isPresentingEditor: Bool = false
    var editingTaskId: UUID?
    var alertError: UserFacingError?

    private static let loadError = UserFacingError(
        title: "Couldn't Load Your Tasks",
        message: "Roll2Do couldn't read your saved tasks. Close the app and open it again."
    )

    private let repository: TaskRepositoryProtocol
    private var watcherTask: Task<Void, Never>?

    init(repository: TaskRepositoryProtocol = TaskRepository()) {
        self.repository = repository
    }

    func setup() async {
        guard case .idle = viewState else { return }
        viewState = .loading
        do {
            tasks = try await repository.fetchAll()
            viewState = .loaded
            startWatching()
        } catch {
            viewState = .error(Self.loadError)
        }
    }

    func delete(_ task: TaskItem) {
        Task {
            do {
                try await repository.delete(id: task.id)
            } catch {
                alertError = UserFacingError(
                    title: "Couldn't Delete \(task.name)",
                    message: "It's still in your list. Try deleting it again."
                )
            }
        }
    }

    func presentNewTask() {
        editingTaskId = nil
        isPresentingEditor = true
    }

    func presentEdit(id: UUID) {
        editingTaskId = id
        isPresentingEditor = true
    }

    private func startWatching() {
        watcherTask?.cancel()
        watcherTask = Task { [weak self, repository] in
            let stream = await repository.tasksStream()
            do {
                for try await items in stream {
                    self?.tasks = items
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
