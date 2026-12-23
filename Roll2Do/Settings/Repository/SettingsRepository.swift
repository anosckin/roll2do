import Foundation

protocol SettingsRepositoryProtocol: Sendable {
    func get() async throws -> Settings
    func update(_ settings: Settings) async throws
    func settingsStream() async -> AsyncThrowingStream<Settings, Error>
}

struct SettingsRepository: SettingsRepositoryProtocol {
    private let local: LocalDataSourceProtocol
    private let remote: RemoteDataSourceProtocol

    init() {
        local = DataSourceContainer.shared.local
        remote = DataSourceContainer.shared.remote
    }

    func get() async throws -> Settings {
        try await local.getSingleton(Settings.self)
    }

    func update(_ settings: Settings) async throws {
        try await local.setSingleton(settings)
    }

    func settingsStream() async -> AsyncThrowingStream<Settings, Error> {
        await local.observeSingleton(Settings.self)
    }
}
