import Foundation
import WidgetKit

public protocol WidgetServiceProtocol: Actor {
    func keepInSync() async
}

/// Widgets show a copy of what is stored, and iOS only redraws them when asked.
public actor WidgetService: WidgetServiceProtocol {
    private let taskRepository: TaskRepositoryProtocol
    private let historyRepository: HistoryRepositoryProtocol
    private let widgetTasksRepository: WidgetTasksRepositoryProtocol

    public init(
        taskRepository: TaskRepositoryProtocol = TaskRepository(),
        historyRepository: HistoryRepositoryProtocol = HistoryRepository(),
        widgetTasksRepository: WidgetTasksRepositoryProtocol = WidgetTasksRepository()
    ) {
        self.taskRepository = taskRepository
        self.historyRepository = historyRepository
        self.widgetTasksRepository = widgetTasksRepository
    }

    /// Follows edits and deletes through the tasks, rolls through the history,
    /// and what you choose for the widgets.
    public func keepInSync() async {
        let tasks = await taskRepository.tasksStream()
        let history = await historyRepository.historyStream()
        let choices = await widgetTasksRepository.widgetTasksStream()
        async let followTasks: Void = reload(onEach: tasks)
        async let followHistory: Void = reload(onEach: history)
        async let followChoices: Void = reload(onEach: choices)
        _ = await (followTasks, followHistory, followChoices)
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
