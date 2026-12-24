import Foundation
import Roll2DoCore

/// A task with its last roll, as the widgets show it.
struct TaskWidgetData: Identifiable {
    private static let resultLasts: TimeInterval = 60 * 60

    let task: TaskItem
    /// `nil` once it's old enough that you'd be rolling again.
    var lastRoll: RollHistoryEntry?
    var rollCount = 0

    var id: UUID {
        task.id
    }

    /// When the result makes way for the next target.
    var resultEnds: Date? {
        lastRoll.map { $0.timestamp + Self.resultLasts }
    }

    /// What it shows at `date`: the result while it's fresh, then the target
    /// again. A roll from before `start` doesn't count.
    func shown(at date: Date, since start: Date = .distantPast) -> TaskWidgetData {
        guard let lastRoll, let resultEnds, lastRoll.timestamp < start || resultEnds <= date else { return self }
        var ready = self
        ready.lastRoll = nil
        return ready
    }
}

extension TaskWidgetData {
    /// `rolls` are the task's own, newest first.
    init(task: TaskItem, rolls: [RollHistoryEntry]) {
        self.init(task: task, lastRoll: rolls.first, rollCount: rolls.count)
    }

    /// For the widget gallery, before there are tasks to show.
    static let samples = [
        TaskWidgetData(task: TaskItem(name: "Laundry", initialDC: 12, dcDecreasePerMiss: 3)),
        TaskWidgetData(task: TaskItem(name: "Dishes", initialDC: 15, dcDecreasePerMiss: 3)),
        TaskWidgetData(task: TaskItem(name: "Vacuum", initialDC: 9, dcDecreasePerMiss: 3)),
        TaskWidgetData(task: TaskItem(name: "Groceries", initialDC: 15, dcDecreasePerMiss: 3)),
    ]
}
