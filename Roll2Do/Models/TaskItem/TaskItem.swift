import Foundation

struct TaskItem: Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    var icon: String?
    var initialDC: Int
    var currentDC: Int
    var dcDecreasePerMiss: Int
    var minDC: Int
    var usesAdvancedSettings: Bool

    init(
        id: UUID = UUID(),
        name: String,
        icon: String? = nil,
        initialDC: Int,
        currentDC: Int? = nil,
        dcDecreasePerMiss: Int,
        minDC: Int = 1,
        usesAdvancedSettings: Bool = false
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.initialDC = initialDC
        self.currentDC = currentDC ?? initialDC
        self.dcDecreasePerMiss = dcDecreasePerMiss
        self.minDC = minDC
        self.usesAdvancedSettings = usesAdvancedSettings
    }
}

extension TaskItem: Queryable {
    enum Field: Sendable {
        case id
        case name
    }
}
