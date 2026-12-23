import AppIntents

struct PickTaskIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Pick a Task"

    @Parameter(title: "Task")
    var task: TaskEntity?
}
