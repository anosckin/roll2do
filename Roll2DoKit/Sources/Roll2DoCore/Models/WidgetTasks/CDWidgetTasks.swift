import CoreData
import Foundation

@objc(CDWidgetTasks)
final class CDWidgetTasks: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var oneTaskId: UUID?
    @NSManaged var fourTaskIds: [UUID]?

    static func fetchRequest() -> NSFetchRequest<CDWidgetTasks> {
        NSFetchRequest<CDWidgetTasks>(entityName: "CDWidgetTasks")
    }
}
