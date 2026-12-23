import CoreData
import Foundation

extension RollHistoryEntry: PersistableModel {
    static let entityName = "CDRollHistoryEntry"

    static func attributeName(for field: Field) -> String {
        switch field {
        case .taskId: #keyPath(CDRollHistoryEntry.taskId)
        case .timestamp: #keyPath(CDRollHistoryEntry.timestamp)
        }
    }

    static func map(_ cd: CDRollHistoryEntry) -> RollHistoryEntry {
        RollHistoryEntry(
            id: cd.id,
            timestamp: cd.timestamp,
            rollValue: Int(cd.rollValue),
            targetDC: cd.targetDC.map { Int(truncating: $0) },
            taskId: cd.taskId,
            taskName: cd.taskName
        )
    }

    static func apply(_ entry: RollHistoryEntry, to cd: CDRollHistoryEntry) {
        cd.id = entry.id
        cd.timestamp = entry.timestamp
        cd.rollValue = Int32(entry.rollValue)
        cd.targetDC = entry.targetDC.map { NSNumber(value: $0) }
        cd.taskId = entry.taskId
        cd.taskName = entry.taskName
    }
}
