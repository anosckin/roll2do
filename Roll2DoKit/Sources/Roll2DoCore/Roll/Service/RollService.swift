import Foundation

/// A roll made for a task. Nothing is stored until it is recorded.
public struct TaskRoll: Sendable {
    public let taskId: UUID
    public let result: RollResult
    /// The DC to beat next time.
    public let nextDC: Int
    public let entry: RollHistoryEntry
}

public protocol RollServiceProtocol: Actor {
    nonisolated func resolve(roll: Int, against dc: Int, for task: TaskItem) -> TaskRoll
    func record(_ roll: TaskRoll) async throws
}

/// Owns the rules of the game: what counts as a success, and what a roll does
/// to the task's DC. ViewModels show the result, they don't decide it.
public actor RollService: RollServiceProtocol {
    private let taskRepository: TaskRepositoryProtocol
    private let historyRepository: HistoryRepositoryProtocol

    public init(
        taskRepository: TaskRepositoryProtocol = TaskRepository(),
        historyRepository: HistoryRepositoryProtocol = HistoryRepository()
    ) {
        self.taskRepository = taskRepository
        self.historyRepository = historyRepository
    }

    /// Pure, so the result can be shown the moment the die lands.
    public nonisolated func resolve(roll: Int, against dc: Int, for task: TaskItem) -> TaskRoll {
        let result: RollResult = roll >= dc ? .success : .failure
        return TaskRoll(
            taskId: task.id,
            result: result,
            nextDC: nextDC(for: task, after: result),
            entry: RollHistoryEntry(rollValue: roll, targetDC: dc, taskId: task.id, taskName: task.name)
        )
    }

    /// Stores the new DC and the history entry in one save, so they can't drift
    /// apart. When this throws nothing was stored, so the same roll can be
    /// recorded again.
    public func record(_ roll: TaskRoll) async throws {
        guard var task = try await taskRepository.fetch(id: roll.taskId) else {
            // Deleted while the die was rolling. The roll still happened.
            try await historyRepository.append(roll.entry)
            return
        }
        task.currentDC = nextDC(for: task, after: roll.result)
        try await taskRepository.save(task, recording: roll.entry)
    }

    /// Success resets the DC, a miss lowers it but never below the task's minimum.
    private nonisolated func nextDC(for task: TaskItem, after result: RollResult) -> Int {
        switch result {
        case .none: task.currentDC
        case .success: task.initialDC
        case .failure: max(task.minDC, task.currentDC - task.dcDecreasePerMiss)
        }
    }
}
