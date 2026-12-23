import CoreData
import Foundation

extension Settings: PersistableSingleton {
    static let entityName = "CDSettings"
    static let defaultValue = Settings.default

    static func map(_ cd: CDSettings) -> Settings {
        Settings(rollSpeedMultiplier: cd.rollSpeedMultiplier)
    }

    static func apply(_ value: Settings, to cd: CDSettings) {
        cd.id = Settings.singletonId
        cd.rollSpeedMultiplier = value.rollSpeedMultiplier
    }
}
