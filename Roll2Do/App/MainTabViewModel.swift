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

    private let reminderService: ReminderServiceProtocol

    init(reminderService: ReminderServiceProtocol = DependencyContainer.shared.reminders) {
        self.reminderService = reminderService
    }

    func keepRemindersInSync() async {
        await reminderService.keepInSync()
    }

    /// The user may have just allowed notifications in Settings.
    func appBecameActive() async {
        try? await reminderService.sync()
    }

    func followOpenedReminders() async {
        for await taskId in reminderService.openedTaskIds {
            selectedTab = .tasks
            tasksRouter.path = [.taskDetail(taskId: taskId)]
        }
    }
}
