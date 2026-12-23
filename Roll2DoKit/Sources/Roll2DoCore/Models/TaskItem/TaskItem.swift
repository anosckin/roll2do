import Foundation

public struct TaskItem: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var icon: String?
    public var initialDC: Int
    public var currentDC: Int
    public var dcDecreasePerMiss: Int
    public var minDC: Int
    public var usesAdvancedSettings: Bool
    /// Empty when the user hasn't opted in to any.
    public var reminders: [Reminder]

    public init(
        id: UUID = UUID(),
        name: String,
        icon: String? = nil,
        initialDC: Int,
        currentDC: Int? = nil,
        dcDecreasePerMiss: Int,
        minDC: Int = 1,
        usesAdvancedSettings: Bool = false,
        reminders: [Reminder] = []
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.initialDC = initialDC
        self.currentDC = currentDC ?? initialDC
        self.dcDecreasePerMiss = dcDecreasePerMiss
        self.minDC = minDC
        self.usesAdvancedSettings = usesAdvancedSettings
        self.reminders = reminders
    }
}

extension TaskItem: Queryable {
    enum Field: Sendable {
        case id
        case name
    }
}
