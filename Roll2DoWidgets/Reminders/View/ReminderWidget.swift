import Roll2DoCore
import SwiftUI
import WidgetKit

struct ReminderWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: TaskWidgetKind.reminder.rawValue, provider: ReminderWidgetProvider()) { entry in
            ReminderWidgetView(entry: entry)
                .environment(\.taskWidgetKind, .reminder)
                .containerBackground(for: .widget) { WidgetBackground() }
        }
        .configurationDisplayName("Last Reminder")
        .description("Roll for the task you were last reminded about.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct ReminderWidgetView: View {
    let entry: ReminderWidgetEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch entry.content {
        case let .reminded(data, time):
            Group {
                if family == .systemMedium {
                    MediumTaskView(data: data, remindedAt: "\(day(of: time)) at \(clock(time))")
                } else {
                    SmallTaskView(data: data, remindedAt: isToday(time) ? clock(time) : "\(day(of: time)) at \(clock(time))")
                }
            }
            .natural20Flood(data.isNatural20, after: RollableDie.spinTime)
            .widgetURL(DeepLink.task(id: data.id).url)
        case .noReminders:
            NotReadyView(title: "No Reminders Yet", message: "Add one in Roll2Do")
        case .unreadable:
            WidgetMessageView(title: "Couldn't Load Your Reminders", message: "Open Roll2Do to check on them.")
        }
    }

    private func clock(_ time: Date) -> String {
        time.formatted(date: .omitted, time: .shortened)
    }

    private func isToday(_ time: Date) -> Bool {
        Calendar.current.isDate(time, inSameDayAs: entry.date)
    }

    /// Seen from the entry's own date: iOS draws them ahead of time.
    private func day(of time: Date) -> String {
        if isToday(time) { return "Today" }
        if let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: entry.date),
           Calendar.current.isDate(time, inSameDayAs: yesterday)
        {
            return "Yesterday"
        }
        return time.formatted(.dateTime.weekday(.wide))
    }
}
