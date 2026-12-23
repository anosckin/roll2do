import CoreData
import Foundation

/// Not a `PersistableModel`: a reminder is only ever stored and read as part of
/// its task, so the two can't get out of step.
extension Reminder {
    static let entityName = "CDReminder"

    static func map(_ cd: CDReminder) -> Reminder {
        Reminder(
            id: cd.id,
            hour: Int(cd.minutesAfterMidnight) / 60,
            minute: Int(cd.minutesAfterMidnight) % 60,
            weekdays: Set(Weekday.allCases.filter { cd.weekdays & $0.bit != 0 })
        )
    }

    static func apply(_ reminder: Reminder, to cd: CDReminder) {
        cd.id = reminder.id
        cd.minutesAfterMidnight = Int32(reminder.minutesAfterMidnight)
        cd.weekdays = reminder.weekdays.reduce(0) { $0 | $1.bit }
    }
}

private extension Weekday {
    var bit: Int32 {
        1 << Int32(rawValue)
    }
}
