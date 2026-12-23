import Foundation

public protocol TaskRepositoryProtocol: Sendable {
    func fetchAll() async throws -> [TaskItem]
    func fetch(id: UUID) async throws -> TaskItem?
    func isNameTaken(_ name: String, excluding id: UUID?) async throws -> Bool
    func save(_ item: TaskItem) async throws
    func save(_ item: TaskItem, recording entry: RollHistoryEntry) async throws
    func delete(id: UUID) async throws
    func tasksStream() async -> AsyncThrowingStream<[TaskItem], Error>
    func taskStream(id: UUID) async -> AsyncThrowingStream<TaskItem, Error>
}

public struct TaskRepository: TaskRepositoryProtocol {
    private let local: LocalDataSourceProtocol
    private let remote: RemoteDataSourceProtocol

    public init() {
        local = DataSourceContainer.shared.local
        remote = DataSourceContainer.shared.remote
    }

    public func fetchAll() async throws -> [TaskItem] {
        try await local.fetchAll(TaskItem.self, sortedBy: .name, ascending: true)
    }

    public func fetch(id: UUID) async throws -> TaskItem? {
        try await local.fetchOne(TaskItem.self, id: id)
    }

    public func isNameTaken(_ name: String, excluding id: UUID?) async throws -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var conditions: [QueryCondition<TaskItem>] = [.equalIgnoringCase(field: .name, value: trimmed)]
        if let id {
            conditions.append(.notEqual(field: .id, value: .uuid(id)))
        }
        return try await local.exists(TaskItem.self, matching: Query(conditions))
    }

    public func save(_ item: TaskItem) async throws {
        try await local.upsert(item)
    }

    public func save(_ item: TaskItem, recording entry: RollHistoryEntry) async throws {
        try await local.upsertTogether([item, entry])
    }

    public func delete(id: UUID) async throws {
        try await local.delete(TaskItem.self, id: id)
    }

    public func tasksStream() async -> AsyncThrowingStream<[TaskItem], Error> {
        await local.observeAll(TaskItem.self, sortedBy: .name, ascending: true)
    }

    public func taskStream(id: UUID) async -> AsyncThrowingStream<TaskItem, Error> {
        await local.observe(TaskItem.self, id: id)
    }
}
