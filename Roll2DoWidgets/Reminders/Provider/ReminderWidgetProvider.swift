import Foundation
import Roll2DoCore
import WidgetKit

struct ReminderWidgetEntry: TimelineEntry {
    enum Content {
        case reminded(TaskWidgetData, at: Date)
        case noReminders
        case unreadable
    }

    let date: Date
    let content: Content
}

/// Shows the task whose reminder went off last, and moves on by itself when the
/// next one does.
struct ReminderWidgetProvider: TimelineProvider {
    /// How far ahead it plans before iOS asks again. Always past a midnight, so
    /// there is a next time to ask.
    private static let planned: TimeInterval = 2 * 24 * 60 * 60
    /// A widget has little memory, and each change is a drawing it has to keep.
    private static let mostChanges = 40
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

    func placeholder(in _: Context) -> ReminderWidgetEntry {
        let morning = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: .now) ?? .now
        return ReminderWidgetEntry(date: .now, content: .reminded(TaskWidgetData.samples[0], at: morning))
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (ReminderWidgetEntry) -> Void) {
        let sample = placeholder(in: context)
        let isPreview = context.isPreview
        Task {
            let entry = await timeline().entries[0]
            // The widget gallery shows what it looks like, even before the first reminder.
            if isPreview, case .reminded = entry.content {
                completion(entry)
            } else {
                completion(isPreview ? sample : entry)
            }
        }
    }

    func getTimeline(in _: Context, completion: @escaping @Sendable (Timeline<ReminderWidgetEntry>) -> Void) {
        Task { await completion(timeline()) }
    }

    private func timeline() async -> Timeline<ReminderWidgetEntry> {
        do {
            var data: [TaskWidgetData] = []
            for task in try await taskRepository.fetchAll() where !task.reminders.isEmpty {
                try await data.append(TaskWidgetData(task: task, rolls: historyRepository.fetchRolls(for: task.id)))
            }
            let now = Date.now
            guard !data.isEmpty else {
                return Timeline(entries: [ReminderWidgetEntry(date: now, content: .noReminders)], policy: .never)
            }
            let changes = changes(for: data, after: now, upTo: now + Self.planned).prefix(Self.mostChanges)
            return Timeline(entries: ([now] + changes).map { entry(for: data, at: $0) }, policy: .atEnd)
        } catch {
            return Timeline(
                entries: [ReminderWidgetEntry(date: .now, content: .unreadable)],
                policy: .after(.now + Self.retryAfter)
            )
        }
    }

    /// When it has something else to show: a reminder goes off, a result stops
    /// being fresh, or "Today" turns into "Yesterday".
    private func changes(for data: [TaskWidgetData], after start: Date, upTo end: Date) -> [Date] {
        let reminders = data.flatMap(\.task.reminders).flatMap { $0.times(after: start, upTo: end) }
        let results = data.compactMap(\.resultEnds).filter { $0 > start }
        let midnights = Reminder(hour: 0).times(after: start, upTo: end)
        return Set(reminders + results + midnights).sorted()
    }

    private func entry(for data: [TaskWidgetData], at date: Date) -> ReminderWidgetEntry {
        let reminded = data.compactMap { data in
            data.task.reminders.compactMap { $0.lastTime(upTo: date) }.max().map { (data: data, time: $0) }
        }
        guard let latest = reminded.map(\.time).max() else {
            return ReminderWidgetEntry(date: date, content: .noReminders)
        }
        let due = reminded.filter { $0.time == latest }.map(\.data)
        return ReminderWidgetEntry(date: date, content: .reminded(next(of: due, since: latest, at: date), at: latest))
    }

    /// Several tasks can share a time. They take turns: the result you just
    /// rolled, then the next one you haven't rolled for.
    private func next(of due: [TaskWidgetData], since time: Date, at date: Date) -> TaskWidgetData {
        let shown = due.map { $0.shown(at: date, since: time) }
        let justRolled = shown.filter { $0.lastRoll != nil }.max { $0.rolledAt < $1.rolledAt }
        let waiting = due.firstIndex { $0.rolledAt < time }
        return justRolled ?? shown[waiting ?? 0]
    }
}

private extension TaskWidgetData {
    var rolledAt: Date {
        lastRoll?.timestamp ?? .distantPast
    }
}
