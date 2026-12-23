import Foundation
import UserNotifications

public protocol ReminderServiceProtocol: Actor {
    /// Ids of tasks whose reminder the user tapped, for one screen to follow.
    nonisolated var openedTaskIds: AsyncStream<UUID> { get }
    /// Call before the app finishes launching, or a tap that launched it is lost.
    nonisolated func startListeningForTaps()

    func isAllowed() async -> Bool
    func requestPermission() async throws -> Bool
    func hasRoom(for reminders: [Reminder], on taskId: UUID?) async throws -> Bool
    func sync() async throws
    func keepInSync() async
}

/// Schedules local notifications for tasks that have reminders. The stored
/// tasks are the source of truth and iOS holds a copy, so there is no "add" or
/// "cancel": `sync()` makes iOS match what is stored, whatever changed.
public actor ReminderService: ReminderServiceProtocol {
    /// iOS keeps this many scheduled notifications per app and silently drops the rest.
    private static let systemLimit = 64
    private static let idPrefix = "reminder."

    public nonisolated var openedTaskIds: AsyncStream<UUID> {
        tapHandler.taskIds
    }

    private let taskRepository: TaskRepositoryProtocol
    private let tapHandler = ReminderTapHandler()
    private var lastSync: Task<Void, Error>?

    public init(taskRepository: TaskRepositoryProtocol = TaskRepository()) {
        self.taskRepository = taskRepository
    }

    public nonisolated func startListeningForTaps() {
        UNUserNotificationCenter.current().delegate = tapHandler
    }

    public func isAllowed() async -> Bool {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral: true
        case .notDetermined, .denied: false
        @unknown default: false
        }
    }

    /// iOS only shows its prompt the first time. After that this returns the
    /// user's earlier answer.
    public func requestPermission() async throws -> Bool {
        try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    /// Checked before saving, because iOS doesn't say when it drops a reminder.
    public func hasRoom(for reminders: [Reminder], on taskId: UUID?) async throws -> Bool {
        let others = try await taskRepository.fetchAll().filter { $0.id != taskId }
        let used = others.reduce(0) { $0 + moments(for: $1.reminders).count }
        return used + moments(for: reminders).count <= Self.systemLimit
    }

    /// Runs one at a time, so an older sync can't overwrite a newer one.
    public func sync() async throws {
        let previous = lastSync
        let current = Task {
            _ = await previous?.result
            try await matchStoredTasks()
        }
        lastSync = current
        try await current.value
    }

    /// Follows every change to the tasks: edits, deletes, and rolls, since the
    /// reminder's text includes the DC.
    public func keepInSync() async {
        let changes = await taskRepository.tasksStream()
        do {
            for try await _ in changes {
                // Quiet on purpose: the user didn't ask for this one. Saving a
                // reminder calls `sync()` itself and reports a failure, and the
                // next change or launch tries again.
                try? await sync()
            }
        } catch {
            // The tasks can't be read. The task list says so.
        }
    }

    private func matchStoredTasks() async throws {
        guard await isAllowed() else { return }
        let center = UNUserNotificationCenter.current()
        let wanted = try await taskRepository.fetchAll().flatMap(notifications)
        let wantedIds = Set(wanted.map(\.identifier))
        let outdatedIds = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(Self.idPrefix) && !wantedIds.contains($0) }

        center.removePendingNotificationRequests(withIdentifiers: outdatedIds)
        for request in wanted {
            // Replaces the scheduled one with the same id.
            try await center.add(request)
        }
    }

    private func notifications(for task: TaskItem) -> [UNNotificationRequest] {
        let content = UNMutableNotificationContent()
        content.title = "Time to Roll for \(task.name)"
        content.body = task.currentDC <= 1
            ? "You can't miss this time."
            : "You need \(task.currentDC) or higher."
        content.sound = .default
        content.userInfo = [ReminderTapHandler.taskIdKey: task.id.uuidString]

        return moments(for: task.reminders).map { moment in
            UNNotificationRequest(
                identifier: "\(Self.idPrefix)\(task.id.uuidString).\(moment.weekday ?? 0).\(moment.hour ?? 0).\(moment.minute ?? 0)",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: moment, repeats: true)
            )
        }
    }

    /// The repeating moments to notify at. Reminders that share a time are
    /// merged first, so an overlap doesn't notify twice. A time used on all
    /// seven days is one daily moment, anything else is one per weekday.
    private func moments(for reminders: [Reminder]) -> [DateComponents] {
        Dictionary(grouping: reminders, by: \.minutesAfterMidnight).flatMap { minutes, reminders in
            let days = reminders.reduce(into: Set<Weekday>()) { $0.formUnion($1.weekdays) }
            let time = DateComponents(hour: minutes / 60, minute: minutes % 60)
            if days.count == Weekday.allCases.count { return [time] }
            return days.map { day in
                var moment = time
                moment.weekday = day.rawValue
                return moment
            }
        }
    }
}
