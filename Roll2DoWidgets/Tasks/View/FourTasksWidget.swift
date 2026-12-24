import Roll2DoCore
import SwiftUI
import WidgetKit

struct FourTasksWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: TaskWidgetKind.fourTasks.rawValue,
            provider: ChosenTasksProvider(widget: .fourTasks)
        ) { entry in
            FourTasksWidgetView(content: entry.content)
                .environment(\.taskWidgetKind, .fourTasks)
                .containerBackground(for: .widget) { WidgetBackground() }
        }
        .configurationDisplayName(ChoosableWidget.fourTasks.name)
        .description("Roll for up to four tasks you choose in Roll2Do's settings.")
        .supportedFamilies([.systemLarge])
    }
}

private struct FourTasksWidgetView: View {
    let content: ChosenTasksEntry.Content

    var body: some View {
        switch content {
        case let .tasks(tasks):
            VStack(spacing: 14) {
                row(tasks.prefix(2))
                if tasks.count > 2 {
                    row(tasks.dropFirst(2))
                }
            }
        case .nothingChosen:
            NotReadyView(title: "No Tasks Chosen", message: "Tap to choose up to four")
                .widgetURL(DeepLink.chooseTasks(for: .fourTasks).url)
        case .unreadable:
            WidgetMessageView(title: "Couldn't Load Your Tasks", message: "Open Roll2Do to check on them.")
        }
    }

    private func row(_ tasks: ArraySlice<TaskWidgetData>) -> some View {
        HStack(spacing: 12) {
            ForEach(tasks) { data in
                VStack(spacing: 6) {
                    RollableDie(data: data)
                        // Keeps the name close to it when there is room to spare.
                        .aspectRatio(1, contentMode: .fit)
                    Link(destination: DeepLink.task(id: data.id).url) {
                        TaskLabel(data: data)
                    }
                }
                .natural20CellFlood(data.isNatural20, after: RollableDie.spinTime)
            }
        }
    }
}
