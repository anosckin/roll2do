import Foundation
import Observation
import Roll2DoCore

@MainActor @Observable
final class TaskDetailViewModel {
    enum ViewState {
        case idle
        case loading
        case loaded(TaskDetailData)
        case error(UserFacingError)
        case notFound
    }

    private(set) var viewState: ViewState = .idle
    var rollError: UserFacingError?
    private(set) var areNotificationsAllowed = true

    private static let taskError = UserFacingError(
        title: "Couldn't Open This Task",
        message: "Roll2Do couldn't read its saved details. Go back and open it again."
    )
    private static let rollSpeedError = UserFacingError(
        title: "Couldn't Load Your Roll Speed",
        message: "Roll2Do couldn't read how fast your dice should roll. Go back and open this task again."
    )

    private let taskId: UUID
    private let taskRepository: TaskRepositoryProtocol
    private let settingsRepository: SettingsRepositoryProtocol
    private let rollService: RollServiceProtocol
    private let reminderService: ReminderServiceProtocol
    private var unsavedRoll: TaskRoll?

    private var taskWatcher: Task<Void, Never>?
    private var settingsWatcher: Task<Void, Never>?

    init(
        taskId: UUID,
        taskRepository: TaskRepositoryProtocol = TaskRepository(),
        settingsRepository: SettingsRepositoryProtocol = SettingsRepository(),
        rollService: RollServiceProtocol = DependencyContainer.shared.rolls,
        reminderService: ReminderServiceProtocol = DependencyContainer.shared.reminders
    ) {
        self.taskId = taskId
        self.taskRepository = taskRepository
        self.settingsRepository = settingsRepository
        self.rollService = rollService
        self.reminderService = reminderService
    }

    func setup() async {
        guard case .idle = viewState else { return }
        viewState = .loading

        let task: TaskItem
        do {
            guard let found = try await taskRepository.fetch(id: taskId) else {
                viewState = .notFound
                return
            }
            task = found
        } catch {
            viewState = .error(Self.taskError)
            return
        }

        let settings: Settings
        do {
            settings = try await settingsRepository.get()
        } catch {
            viewState = .error(Self.rollSpeedError)
            return
        }
        let diceVM = DiceViewModel(initialSpeed: settings.rollSpeedMultiplier)

        let data = TaskDetailData(diceVM: diceVM, task: task)
        viewState = .loaded(data)
        startWatchingTask()
        startWatchingSettings(diceVM: diceVM)
    }

    func refreshNotificationsAllowed() async {
        areNotificationsAllowed = await reminderService.isAllowed()
    }

    func handleRollStart() {
        guard case var .loaded(data) = viewState else { return }
        data.lastResult = .none
        data.dcAtRoll = data.task.currentDC
        viewState = .loaded(data)
    }

    func handleRollComplete(_ finalRoll: Int) {
        guard case var .loaded(data) = viewState else { return }
        let roll = rollService.resolve(roll: finalRoll, against: data.dcAtRoll, for: data.task)
        data.lastResult = roll.result
        data.nextDC = roll.nextDC
        viewState = .loaded(data)
        record(roll)
    }

    /// Saves the roll the user already made, so a good one isn't lost.
    func retryUnsavedRoll() {
        guard let roll = unsavedRoll else { return }
        record(roll)
    }

    /// Clears the result too: it would claim a DC change that never happened.
    func discardUnsavedRoll() {
        unsavedRoll = nil
        guard case var .loaded(data) = viewState else { return }
        data.lastResult = .none
        viewState = .loaded(data)
    }

    private func record(_ roll: TaskRoll) {
        Task {
            do {
                try await rollService.record(roll)
                unsavedRoll = nil
            } catch {
                unsavedRoll = roll
                let name = roll.entry.taskName ?? "this task"
                rollError = UserFacingError(
                    title: "This Roll Didn't Save",
                    message: "You rolled \(roll.entry.rollValue), but the DC and history for \(name) haven't changed."
                )
            }
        }
    }

    private func startWatchingTask() {
        taskWatcher?.cancel()
        taskWatcher = Task { [weak self, taskRepository, taskId] in
            let stream = await taskRepository.taskStream(id: taskId)
            do {
                for try await item in stream {
                    self?.updateTask(item)
                }
                self?.handleTaskDeleted()
            } catch {
                self?.viewState = .error(Self.taskError)
            }
        }
    }

    private func startWatchingSettings(diceVM: DiceViewModel) {
        settingsWatcher?.cancel()
        settingsWatcher = Task { [weak self, weak diceVM, settingsRepository] in
            let stream = await settingsRepository.settingsStream()
            do {
                for try await settings in stream {
                    diceVM?.setSpeedMultiplier(settings.rollSpeedMultiplier)
                }
            } catch {
                self?.viewState = .error(Self.rollSpeedError)
            }
        }
    }

    private func updateTask(_ item: TaskItem) {
        guard case var .loaded(data) = viewState else { return }
        if item.currentDC != data.task.currentDC, item.currentDC != data.nextDC {
            // The difficulty was edited, so the last result names the wrong DC.
            data.lastResult = .none
        }
        data.task = item
        viewState = .loaded(data)
    }

    private func handleTaskDeleted() {
        viewState = .notFound
    }

    isolated deinit {
        taskWatcher?.cancel()
        settingsWatcher?.cancel()
    }
}

struct TaskDetailData {
    let diceVM: DiceViewModel
    var task: TaskItem
    var lastResult: RollResult = .none
    var dcAtRoll: Int = 0
    var nextDC: Int = 0

    /// Ends with the result, so a cleared one takes the celebration with it.
    @MainActor var isNatural20: Bool {
        lastResult == .success && diceVM.isNatural20
    }
}
