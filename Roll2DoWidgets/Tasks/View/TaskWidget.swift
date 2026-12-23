import Roll2DoCore
import SwiftUI
import WidgetKit

struct TaskWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "TaskWidget",
            intent: PickTaskIntent.self,
            provider: TaskWidgetProvider()
        ) { entry in
            TaskWidgetView(content: entry.content)
                .containerBackground(for: .widget) { WidgetBackground() }
        }
        .configurationDisplayName("Task")
        .description("Roll for one of your tasks.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct TaskWidgetView: View {
    let content: TaskWidgetEntry.Content

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch content {
        case let .task(data):
            Group {
                if family == .systemMedium {
                    MediumTaskView(data: data)
                } else {
                    SmallTaskView(data: data)
                }
            }
            .widgetURL(DeepLink.task(id: data.task.id).url)
        case .noTasks:
            WidgetMessageView(title: "No Tasks Yet", message: "Add one in Roll2Do.")
        case .deleted:
            WidgetMessageView(title: "Task Deleted", message: "Touch and hold to pick another.")
        case .unreadable:
            WidgetMessageView(title: "Couldn't Load Your Task", message: "Open Roll2Do to check on it.")
        }
    }
}

private struct WidgetMessageView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.subheadline.bold())
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
