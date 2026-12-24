import Roll2DoCore
import SwiftUI
import WidgetKit

struct OneTaskWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: TaskWidgetKind.oneTask.rawValue,
            provider: ChosenTasksProvider(widget: .oneTask)
        ) { entry in
            OneTaskWidgetView(content: entry.content)
                .environment(\.taskWidgetKind, .oneTask)
                .containerBackground(for: .widget) { WidgetBackground() }
        }
        .configurationDisplayName(ChoosableWidget.oneTask.name)
        .description("Roll for a task you choose in Roll2Do's settings.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct OneTaskWidgetView: View {
    let content: ChosenTasksEntry.Content

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch content {
        case let .tasks(tasks):
            if let data = tasks.first {
                Group {
                    if family == .systemMedium {
                        MediumTaskView(data: data)
                    } else {
                        SmallTaskView(data: data)
                    }
                }
                .natural20Flood(data.isNatural20, after: RollableDie.spinTime)
                .widgetURL(DeepLink.task(id: data.id).url)
            }
        case .nothingChosen:
            NotReadyView(title: "No Task Chosen", message: "Tap to choose one")
                .widgetURL(DeepLink.chooseTasks(for: .oneTask).url)
        case .unreadable:
            WidgetMessageView(title: "Couldn't Load Your Task", message: "Open Roll2Do to check on it.")
        }
    }
}
