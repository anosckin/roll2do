import Foundation

/// A widget that only rolls for the tasks you choose for it.
public enum ChoosableWidget: String, CaseIterable, Identifiable, Sendable {
    case oneTask = "one"
    case fourTasks = "four"

    public var id: Self {
        self
    }

    public var name: String {
        switch self {
        case .oneTask: "One Task"
        case .fourTasks: "Four Tasks"
        }
    }

    public var mostTasks: Int {
        switch self {
        case .oneTask: 1
        case .fourTasks: 4
        }
    }
}

/// Which tasks each of those widgets rolls for. A chosen task can be deleted
/// later, so look them up in the tasks that are there.
public struct WidgetTasks: Sendable, Equatable {
    private var ids: [ChoosableWidget: Set<UUID>]

    public init(ids: [ChoosableWidget: Set<UUID>] = [:]) {
        self.ids = ids
    }

    public subscript(widget: ChoosableWidget) -> Set<UUID> {
        ids[widget] ?? []
    }

    /// In the order of `tasks`.
    public func chosen(for widget: ChoosableWidget, from tasks: [TaskItem]) -> [TaskItem] {
        tasks.filter { self[widget].contains($0.id) }
    }

    /// Chooses the task, or takes it off again. A widget for one task swaps it,
    /// one that's full stays as it is.
    public mutating func toggle(_ task: TaskItem, for widget: ChoosableWidget, from tasks: [TaskItem]) {
        var chosen = Set(chosen(for: widget, from: tasks).map(\.id))
        if chosen.contains(task.id) {
            chosen.remove(task.id)
        } else if widget.mostTasks == 1 {
            chosen = [task.id]
        } else if chosen.count < widget.mostTasks {
            chosen.insert(task.id)
        }
        ids[widget] = chosen
    }
}
