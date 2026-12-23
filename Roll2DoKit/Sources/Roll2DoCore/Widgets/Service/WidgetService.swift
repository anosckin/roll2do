import Foundation
import WidgetKit

public protocol WidgetServiceProtocol: Actor {
    func keepInSync() async
}

/// Widgets show a copy of what is stored, and iOS only redraws them when asked.
public actor WidgetService: WidgetServiceProtocol {
    private let taskRepository: TaskRepositoryProtocol
    private let historyRepository: HistoryRepositoryProtocol

    public init(
        taskRepository: TaskRepositoryProtocol = TaskRepository(),
        historyRepository: HistoryRepositoryProtocol = HistoryRepository()
    ) {
        self.taskRepository = taskRepository
        self.historyRepository = historyRepository
    }

    /// Follows edits and deletes through the tasks, and rolls through the history.
    public func keepInSync() async {
        let tasks = await taskRepository.tasksStream()
        let history = await historyRepository.historyStream()
        async let followTasks: Void = reload(onEach: tasks)
        async let followHistory: Void = reload(onEach: history)
        _ = await (followTasks, followHistory)
    }

    private func reload(onEach changes: AsyncThrowingStream<some Sendable, Error>) async {
        do {
            for try await _ in changes {
                WidgetCenter.shared.reloadAllTimelines()
            }
        } catch {
            // It can't be read. The task list and the history say so.
        }
    }
}
