import Foundation
import Observation
import Roll2DoCore

@MainActor @Observable
final class WidgetTasksViewModel {
    enum ViewState {
        case idle
        case loading
        case loaded
        case error(UserFacingError)
    }

    private(set) var viewState: ViewState = .idle
    private(set) var tasks: [TaskItem] = []
    private var widgetTasks = WidgetTasks()

    var alertError: UserFacingError?

    let widget: ChoosableWidget

    private static let loadError = UserFacingError(
        title: "Couldn't Load Your Tasks",
        message: "Roll2Do couldn't read which tasks your widget has. Close the app and open it again."
    )

    private let taskRepository: TaskRepositoryProtocol
    private let widgetTasksRepository: WidgetTasksRepositoryProtocol
    private var lastSave: Task<Void, Never>?
    private var watchers: [Task<Void, Never>] = []

    init(
        widget: ChoosableWidget,
        taskRepository: TaskRepositoryProtocol = TaskRepository(),
        widgetTasksRepository: WidgetTasksRepositoryProtocol = WidgetTasksRepository()
    ) {
        self.widget = widget
        self.taskRepository = taskRepository
        self.widgetTasksRepository = widgetTasksRepository
    }

    var chosen: [TaskItem] {
        widgetTasks.chosen(for: widget, from: tasks)
    }

    var hint: String {
        switch widget {
        case .oneTask:
            "The \(widget.name) widget rolls for the one you choose."
        case .fourTasks where isFull:
            "That's all four. Take one off to choose another."
        case .fourTasks:
            "Choose up to four for the \(widget.name) widget."
        }
    }

    func isChosen(_ task: TaskItem) -> Bool {
        widgetTasks[widget].contains(task.id)
    }

    func canChange(_ task: TaskItem) -> Bool {
        isChosen(task) || !isFull
    }

    /// Choosing another task for a widget with one just swaps it.
    private var isFull: Bool {
        widget.mostTasks > 1 && chosen.count >= widget.mostTasks
    }

    func setup() async {
        guard case .idle = viewState else { return }
        viewState = .loading
        do {
            tasks = try await taskRepository.fetchAll()
            widgetTasks = try await widgetTasksRepository.get()
            viewState = .loaded
            startWatching()
        } catch {
            viewState = .error(Self.loadError)
        }
    }

    /// One at a time, so two quick taps don't overwrite each other.
    func toggle(_ task: TaskItem) {
        let previous = lastSave
        lastSave = Task {
            await previous?.value
            await save(task)
        }
    }

    private func save(_ task: TaskItem) async {
        let wasChosen = isChosen(task)
        do {
            var stored = try await widgetTasksRepository.get()
            stored.toggle(task, for: widget, from: tasks)
            try await widgetTasksRepository.update(stored)
        } catch {
            alertError = UserFacingError(
                title: wasChosen ? "Couldn't Take \(task.name) Off" : "Couldn't Choose \(task.name)",
                message: "Your widget still has the tasks it had before. Tap \(task.name) to try again."
            )
        }
    }

    private func startWatching() {
        watchers.forEach { $0.cancel() }
        watchers = [
            Task { [weak self, taskRepository] in
                let stream = await taskRepository.tasksStream()
                do {
                    for try await tasks in stream {
                        self?.tasks = tasks
                    }
                } catch {
                    self?.viewState = .error(Self.loadError)
                }
            },
            Task { [weak self, widgetTasksRepository] in
                let stream = await widgetTasksRepository.widgetTasksStream()
                do {
                    for try await widgetTasks in stream {
                        self?.widgetTasks = widgetTasks
                    }
                } catch {
                    self?.viewState = .error(Self.loadError)
                }
            },
        ]
    }

    isolated deinit {
        watchers.forEach { $0.cancel() }
    }
}
