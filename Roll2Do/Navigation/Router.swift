import Foundation
import Observation
import Roll2DoCore

@MainActor @Observable
final class Router {
    var path: [Destination] = []

    enum Destination: Hashable {
        case taskDetail(taskId: UUID)
        case widgetTasks(ChoosableWidget)
    }

    func navigate(to destination: Destination) {
        path.append(destination)
    }

    func navigateBack() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    func navigateToRoot() {
        path.removeAll()
    }
}
