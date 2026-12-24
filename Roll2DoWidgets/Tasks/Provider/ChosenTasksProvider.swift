import Roll2DoCore
import WidgetKit

struct ChosenTasksEntry: TimelineEntry {
    enum Content {
        case tasks([TaskWidgetData])
        case nothingChosen
        case unreadable
    }

    let date: Date
    let content: Content
}

/// The tasks chosen for a widget in the app's settings.
struct ChosenTasksProvider: TimelineProvider {
    private static let retryAfter: TimeInterval = 15 * 60

    private let widget: ChoosableWidget
    private let taskRepository: TaskRepositoryProtocol
    private let historyRepository: HistoryRepositoryProtocol
    private let widgetTasksRepository: WidgetTasksRepositoryProtocol

    init(
        widget: ChoosableWidget,
        taskRepository: TaskRepositoryProtocol = TaskRepository(),
        historyRepository: HistoryRepositoryProtocol = HistoryRepository(),
        widgetTasksRepository: WidgetTasksRepositoryProtocol = WidgetTasksRepository()
    ) {
        self.widget = widget
        self.taskRepository = taskRepository
        self.historyRepository = historyRepository
        self.widgetTasksRepository = widgetTasksRepository
    }

    func placeholder(in _: Context) -> ChosenTasksEntry {
        ChosenTasksEntry(date: .now, content: .tasks(Array(TaskWidgetData.samples.prefix(widget.mostTasks))))
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (ChosenTasksEntry) -> Void) {
        let sample = placeholder(in: context)
        let isPreview = context.isPreview
        Task {
            let entry = await timeline().entries[0]
            // The widget gallery shows what it looks like, even before you chose any.
            if isPreview, case .tasks = entry.content {
                completion(entry)
            } else {
                completion(isPreview ? sample : entry)
            }
        }
    }

    func getTimeline(in _: Context, completion: @escaping @Sendable (Timeline<ChosenTasksEntry>) -> Void) {
        Task { await completion(timeline()) }
    }

    private func timeline() async -> Timeline<ChosenTasksEntry> {
        do {
            let tasks = try await widgetTasksRepository.get().chosen(for: widget, from: taskRepository.fetchAll())
            guard !tasks.isEmpty else {
                return Timeline(entries: [ChosenTasksEntry(date: .now, content: .nothingChosen)], policy: .never)
            }
            var data: [TaskWidgetData] = []
            for task in tasks {
                try await data.append(TaskWidgetData(task: task, rolls: historyRepository.fetchRolls(for: task.id)))
            }
            return Timeline(entries: entries(for: data), policy: .never)
        } catch {
            return Timeline(
                entries: [ChosenTasksEntry(date: .now, content: .unreadable)],
                policy: .after(.now + Self.retryAfter)
            )
        }
    }

    /// One now, and one for each result that stops being fresh.
    private func entries(for data: [TaskWidgetData]) -> [ChosenTasksEntry] {
        let changes = data.compactMap(\.resultEnds).filter { $0 > .now }.sorted()
        return ([.now] + changes).map { date in
            ChosenTasksEntry(date: date, content: .tasks(data.map { $0.shown(at: date) }))
        }
    }
}
