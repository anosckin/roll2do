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
            }
        }
    }
}

extension View {
    func registerNavigationDestinations() -> some View {
        modifier(NavigationDestinationModifier())
    }
}
