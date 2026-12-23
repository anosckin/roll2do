import Foundation

public struct RollHistoryEntry: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let rollValue: Int
    public let targetDC: Int?
    public let taskName: String?

    public var wasSuccess: Bool? {
        guard let dc = targetDC else { return nil }
        return rollValue >= dc
    }

    public init(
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
