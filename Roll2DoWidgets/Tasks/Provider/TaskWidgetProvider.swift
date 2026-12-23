import Roll2DoCore
import WidgetKit

struct TaskWidgetEntry: TimelineEntry {
    enum Content {
        case task(TaskWidgetData)
        case noTasks
        case deleted
        case unreadable
    }

    let date: Date
    let content: Content
}

struct TaskWidgetData {
    let task: TaskItem
    /// `nil` once it's old enough that you'd be rolling again.
    var lastRoll: RollHistoryEntry?
    var rollCount = 0

    static let sample = TaskWidgetData(task: TaskItem(name: "Laundry", initialDC: 12, dcDecreasePerMiss: 3))
}

struct TaskWidgetProvider: AppIntentTimelineProvider {
    private static let resultLasts: TimeInterval = 60 * 60
    private static let retryAfter: TimeInterval = 15 * 60

    private let taskRepository: TaskRepositoryProtocol
    private let historyRepository: HistoryRepositoryProtocol

    init(
        taskRepository: TaskRepositoryProtocol = TaskRepository(),
        historyRepository: HistoryRepositoryProtocol = HistoryRepository()
    ) {
        self.taskRepository = taskRepository
        self.historyRepository = historyRepository
    }

    func placeholder(in _: Context) -> TaskWidgetEntry {
        TaskWidgetEntry(date: .now, content: .task(.sample))
    }

    func snapshot(for configuration: PickTaskIntent, in context: Context) async -> TaskWidgetEntry {
        let entry = await timeline(for: configuration, in: context).entries[0]
        // The widget gallery shows what it looks like, even before the first task.
        if context.isPreview, case .task = entry.content {
            return entry
        }
        return context.isPreview ? placeholder(in: context) : entry
    }

    func timeline(for configuration: PickTaskIntent, in _: Context) async -> Timeline<TaskWidgetEntry> {
        do {
            guard let task = try await pickedTask(configuration) else {
                let content: TaskWidgetEntry.Content = configuration.task == nil ? .noTasks : .deleted
                return Timeline(entries: [TaskWidgetEntry(date: .now, content: content)], policy: .never)
            }
            let rolls = try await historyRepository.fetchRolls(for: task.id)
            return Timeline(entries: entries(for: task, rolls: rolls), policy: .never)
        } catch {
            return Timeline(
                entries: [TaskWidgetEntry(date: .now, content: .unreadable)],
                policy: .after(.now + Self.retryAfter)
            )
        }
    }

    /// Nothing is picked when the widget was added before the first task.
    private func pickedTask(_ configuration: PickTaskIntent) async throws -> TaskItem? {
        if let picked = configuration.task {
            return try await taskRepository.fetch(id: picked.id)
        }
        return try await taskRepository.fetchAll().first
    }

    /// The result of the last roll while it's fresh, then back to the target.
    private func entries(for task: TaskItem, rolls: [RollHistoryEntry]) -> [TaskWidgetEntry] {
        let ready = TaskWidgetData(task: task, rollCount: rolls.count)
        guard let lastRoll = rolls.first, lastRoll.timestamp + Self.resultLasts > .now else {
            return [TaskWidgetEntry(date: .now, content: .task(ready))]
        }
        var rolled = ready
        rolled.lastRoll = lastRoll
        return [
            TaskWidgetEntry(date: .now, content: .task(rolled)),
            TaskWidgetEntry(date: lastRoll.timestamp + Self.resultLasts, content: .task(ready)),
        ]
    }
}
