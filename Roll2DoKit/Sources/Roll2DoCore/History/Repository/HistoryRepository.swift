import Foundation

public protocol HistoryRepositoryProtocol: Sendable {
    func fetchAll() async throws -> [RollHistoryEntry]
    func append(_ entry: RollHistoryEntry) async throws
    func delete(id: UUID) async throws
    func clear() async throws
    func historyStream() async -> AsyncThrowingStream<[RollHistoryEntry], Error>
}

public struct HistoryRepository: HistoryRepositoryProtocol {
    private let local: LocalDataSourceProtocol
    private let remote: RemoteDataSourceProtocol

    public init() {
        local = DataSourceContainer.shared.local
        remote = DataSourceContainer.shared.remote
    }

    public func fetchAll() async throws -> [RollHistoryEntry] {
        try await local.fetchAll(RollHistoryEntry.self, sortedBy: .timestamp, ascending: false)
    }

    public func append(_ entry: RollHistoryEntry) async throws {
        try await local.upsert(entry)
    }

    public func delete(id: UUID) async throws {
        try await local.delete(RollHistoryEntry.self, id: id)
    }

    public func clear() async throws {
        try await local.deleteAll(RollHistoryEntry.self)
    }

    public func historyStream() async -> AsyncThrowingStream<[RollHistoryEntry], Error> {
        await local.observeAll(RollHistoryEntry.self, sortedBy: .timestamp, ascending: false)
    }
}
