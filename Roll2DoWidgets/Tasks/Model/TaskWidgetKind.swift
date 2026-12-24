import SwiftUI
import WidgetKit

/// The widgets that show tasks. The same task can be in several of them.
enum TaskWidgetKind: String, CaseIterable {
    case oneTask = "TaskWidget"
    case fourTasks = "FourTasksWidget"
    case reminder = "ReminderWidget"

    /// iOS only redraws the widget that was tapped. That one is left out, since
    /// drawing it twice would cut its animation short.
    func reloadOthers() {
        for kind in Self.allCases where kind != self {
            WidgetCenter.shared.reloadTimelines(ofKind: kind.rawValue)
        }
    }
}

extension EnvironmentValues {
    /// The widget a die is in.
    @Entry var taskWidgetKind = TaskWidgetKind.oneTask
}
