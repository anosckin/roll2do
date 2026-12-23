import Foundation

struct RollHistoryEntry: Identifiable, Hashable, Sendable {
    let id: UUID
    let timestamp: Date
    let rollValue: Int
    let targetDC: Int?
    let taskName: String?

    var wasSuccess: Bool? {
        guard let dc = targetDC else { return nil }
        return rollValue >= dc
    }

    init(
        id: UUID = UUID(),
        timestamp: Date = .now,
        rollValue: Int,
        targetDC: Int? = nil,
        taskName: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.rollValue = rollValue
        self.targetDC = targetDC
        self.taskName = taskName
    }
}

extension RollHistoryEntry: Queryable {
    enum Field: Sendable {
        case timestamp
    }
}
