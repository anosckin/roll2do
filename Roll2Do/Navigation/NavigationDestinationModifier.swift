import SwiftUI

struct NavigationDestinationModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.navigationDestination(for: Router.Destination.self) { destination in
            switch destination {
            case let .taskDetail(taskId):
                // The id gives each task its own screen state when a reminder
                // swaps one open task for another.
                TaskDetailView(taskId: taskId)
                    .id(taskId)
            case let .widgetTasks(widget):
                // The same goes for the two widgets.
                WidgetTasksView(widget: widget)
                    .id(widget)
            }
        }
    }
}

extension View {
    func registerNavigationDestinations() -> some View {
        modifier(NavigationDestinationModifier())
    }
}
