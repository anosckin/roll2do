import Foundation
import UserNotifications

/// Turns taps on reminders into a stream of task ids. Separate from
/// `ReminderService` because the delegate has to be an `NSObject`.
final class ReminderTapHandler: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let taskIdKey = "taskId"

    let taskIds: AsyncStream<UUID>
    private let continuation: AsyncStream<UUID>.Continuation

    override init() {
        (taskIds, continuation) = AsyncStream.makeStream()
        super.init()
    }

    func userNotificationCenter(
        _: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let value = response.notification.request.content.userInfo[Self.taskIdKey] as? String
        if let taskId = value.flatMap(UUID.init(uuidString:)) {
            continuation.yield(taskId)
        }
        completionHandler()
    }

    /// Without this, iOS hides reminders that arrive while the app is open.
    func userNotificationCenter(
        _: UNUserNotificationCenter,
        willPresent _: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}
