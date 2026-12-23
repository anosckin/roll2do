import AppIntents
import Roll2DoCore

/// Rolls for a task from a widget, by the same rules as the app. iOS redraws
/// the widget when this returns, so there is no need to ask for it here.
struct RollForTaskIntent: AppIntent {
    static let title: LocalizedStringResource = "Roll for a Task"
    static let isDiscoverable = false

    @Parameter(title: "Task")
    var taskId: String

    init() {}

    init(taskId: UUID) {
        self.taskId = taskId.uuidString
    }

    func perform() async throws -> some IntentResult {
        let services = DependencyContainer.shared
        guard let id = UUID(uuidString: taskId),
              let task = try await TaskRepository().fetch(id: id)
        else {
            // Deleted since the widget was drawn. Redrawing it says so.
            return .result()
        }

        let roll = services.rolls.resolve(roll: Int.random(in: 1 ... 20), against: task.currentDC, for: task)
        // When this throws the die stays as it was: no roll that isn't stored.
        try await services.rolls.record(roll)
        // Quiet on purpose: the roll is stored, and the app does this again when
        // it opens.
        try? await services.reminders.sync()
        return .result()
    }
}
