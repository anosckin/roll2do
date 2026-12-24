import Foundation
import Observation
import Roll2DoCore

@MainActor @Observable
final class MainTabViewModel {
    enum Tab: Hashable {
        case roll
        case tasks
        case history
        case settings
    }

    var selectedTab: Tab = .roll
    let tasksRouter = Router()
    let settingsRouter = Router()

    private let reminderService: ReminderServiceProtocol
    private let widgetService: WidgetServiceProtocol

    init(
        reminderService: ReminderServiceProtocol = DependencyContainer.shared.reminders,
        widgetService: WidgetServiceProtocol = DependencyContainer.shared.widgets
    ) {
        self.reminderService = reminderService
        self.widgetService = widgetService
    }

    func keepRemindersInSync() async {
        await reminderService.keepInSync()
    }

    func keepWidgetsInSync() async {
        await widgetService.keepInSync()
    }

    /// The user may have just allowed notifications in Settings.
    func appBecameActive() async {
        try? await reminderService.sync()
    }

    func followOpenedReminders() async {
        for await taskId in reminderService.openedTaskIds {
            open(.task(id: taskId))
        }
    }

    func open(_ link: DeepLink) {
        switch link {
        case .roll:
            selectedTab = .roll
        case let .task(id):
            selectedTab = .tasks
            tasksRouter.path = [.taskDetail(taskId: id)]
        case let .chooseTasks(widget):
            selectedTab = .settings
            settingsRouter.path = [.widgetTasks(widget)]
        }
    }
}
