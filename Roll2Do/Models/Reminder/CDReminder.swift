import CoreData
import Foundation

@objc(CDReminder)
final class CDReminder: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var minutesAfterMidnight: Int32
    /// One bit per weekday.
    @NSManaged var weekdays: Int32
    @NSManaged var task: CDTaskItem?
}
