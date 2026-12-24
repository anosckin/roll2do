import AppIntents
import Roll2DoCore

/// Rolls for a task from a widget, by the same rules as the app. iOS redraws
/// that widget when this returns.
struct RollForTaskIntent: AppIntent {
    static let title: LocalizedStringResource = "Roll for a Task"
    static let isDiscoverable = false

    @Parameter(title: "Task")
    var taskId: String

    @Parameter(title: "Widget")
    var widget: String

    init() {}

    init(taskId: UUID, widget: TaskWidgetKind) {
        self.taskId = taskId.uuidString
        self.widget = widget.rawValue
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
        TaskWidgetKind(rawValue: widget)?.reloadOthers()
        // Quiet on purpose: the roll is stored, and the app does this again when
        // it opens.
        try? await services.reminders.sync()
        return .result()
    }
}
