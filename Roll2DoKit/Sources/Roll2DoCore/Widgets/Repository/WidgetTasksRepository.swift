import Foundation

public protocol WidgetTasksRepositoryProtocol: Sendable {
    func get() async throws -> WidgetTasks
    func update(_ widgetTasks: WidgetTasks) async throws
    func widgetTasksStream() async -> AsyncThrowingStream<WidgetTasks, Error>
}

public struct WidgetTasksRepository: WidgetTasksRepositoryProtocol {
    private let local: LocalDataSourceProtocol
    private let remote: RemoteDataSourceProtocol

    public init() {
        local = DataSourceContainer.shared.local
        remote = DataSourceContainer.shared.remote
    }

    public func get() async throws -> WidgetTasks {
        try await local.getSingleton(WidgetTasks.self)
    }

    public func update(_ widgetTasks: WidgetTasks) async throws {
        try await local.setSingleton(widgetTasks)
    }

    public func widgetTasksStream() async -> AsyncThrowingStream<WidgetTasks, Error> {
        await local.observeSingleton(WidgetTasks.self)
    }
}
