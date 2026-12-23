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
            usesAdvancedSettings: cd.usesAdvancedSettings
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
    }
}
