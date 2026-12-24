import CoreData
import Foundation

extension WidgetTasks: PersistableSingleton {
    static let entityName = "CDWidgetTasks"
    static let defaultValue = WidgetTasks()

    static func map(_ cd: CDWidgetTasks) -> WidgetTasks {
        WidgetTasks(ids: [
            .oneTask: Set([cd.oneTaskId].compactMap(\.self)),
            .fourTasks: Set(cd.fourTaskIds ?? []),
        ])
    }

    static func apply(_ value: WidgetTasks, to cd: CDWidgetTasks) {
        cd.id = WidgetTasks.singletonId
        cd.oneTaskId = value[.oneTask].first
        cd.fourTaskIds = Array(value[.fourTasks])
    }
}
