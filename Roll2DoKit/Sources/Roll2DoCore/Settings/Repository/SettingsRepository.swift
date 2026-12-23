import Foundation

public protocol SettingsRepositoryProtocol: Sendable {
    func get() async throws -> Settings
    func update(_ settings: Settings) async throws
    func settingsStream() async -> AsyncThrowingStream<Settings, Error>
}

public struct SettingsRepository: SettingsRepositoryProtocol {
    private let local: LocalDataSourceProtocol
    private let remote: RemoteDataSourceProtocol

    public init() {
        local = DataSourceContainer.shared.local
        remote = DataSourceContainer.shared.remote
    }

    public func get() async throws -> Settings {
        try await local.getSingleton(Settings.self)
    }

    public func update(_ settings: Settings) async throws {
        try await local.setSingleton(settings)
    }

    public func settingsStream() async -> AsyncThrowingStream<Settings, Error> {
        await local.observeSingleton(Settings.self)
    }
}
