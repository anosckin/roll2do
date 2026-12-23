import AppIntents
import Roll2DoCore

/// A task as iOS lists it when you pick one for the widget.
struct TaskEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Task"
    static let defaultQuery = TaskEntityQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct TaskEntityQuery: EntityQuery {
    func entities(for ids: [UUID]) async throws -> [TaskEntity] {
        let tasks = try await TaskRepository().fetchAll()
        return ids.map { id in
            // A deleted task stays picked. Without it iOS forgets the choice, and
            // the widget would quietly show another task.
            TaskEntity(id: id, name: tasks.first { $0.id == id }?.name ?? "Deleted Task")
        }
    }

    func suggestedEntities() async throws -> [TaskEntity] {
        try await TaskRepository().fetchAll().map { TaskEntity(id: $0.id, name: $0.name) }
    }

    func defaultResult() async -> TaskEntity? {
        try? await suggestedEntities().first
    }
}
