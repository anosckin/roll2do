import CoreData
import Foundation

extension TaskItem: PersistableModel {
    static let entityName = "CDTaskItem"

    static func attributeName(for field: Field) -> String {
        switch field {
        case .id: #keyPath(CDTaskItem.id)
        case .name: #keyPath(CDTaskItem.name)
        }
    }

    static func map(_ cd: CDTaskItem) -> TaskItem {
        TaskItem(
            id: cd.id,
            name: cd.name,
            icon: cd.icon,
            initialDC: Int(cd.initialDC),
            currentDC: Int(cd.currentDC),
            dcDecreasePerMiss: Int(cd.dcDecreasePerMiss),
            minDC: Int(cd.minDC),
            usesAdvancedSettings: cd.usesAdvancedSettings,
            reminders: reminders(of: cd)
        )
    }

    static func apply(_ item: TaskItem, to cd: CDTaskItem) {
        cd.id = item.id
        cd.name = item.name
        cd.icon = item.icon
        cd.initialDC = Int32(item.initialDC)
        cd.currentDC = Int32(item.currentDC)
        cd.dcDecreasePerMiss = Int32(item.dcDecreasePerMiss)
        cd.minDC = Int32(item.minDC)
        cd.usesAdvancedSettings = item.usesAdvancedSettings
        applyReminders(item.reminders, to: cd)
    }

    /// Earliest first. The id settles ties, so the order never changes between reads.
    private static func reminders(of cd: CDTaskItem) -> [Reminder] {
        cd.reminders.map(Reminder.map).sorted {
            ($0.minutesAfterMidnight, $0.id.uuidString) < ($1.minutesAfterMidnight, $1.id.uuidString)
        }
    }

    private static func applyReminders(_ reminders: [Reminder], to cd: CDTaskItem) {
        // Every roll saves the task, and almost none of them change its reminders.
        guard let context = cd.managedObjectContext, Set(reminders) != Set(cd.reminders.map(Reminder.map)) else { return }
        cd.reminders.forEach(context.delete)
        cd.reminders = Set(reminders.map { reminder in
            let row = CDReminder(context: context)
            Reminder.apply(reminder, to: row)
            return row
        })
    }
}
