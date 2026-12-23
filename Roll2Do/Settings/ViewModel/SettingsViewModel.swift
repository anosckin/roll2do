import Foundation
import Observation
import Roll2DoCore

@MainActor @Observable
final class SettingsViewModel {
    var rollSpeedMultiplier: Double {
        didSet {
            guard oldValue != rollSpeedMultiplier, !isApplyingRemoteUpdate else { return }
            persist()
        }
    }

    private(set) var isReady: Bool = false
    var alertError: UserFacingError?

    var speedDescription: String {
        Settings(rollSpeedMultiplier: rollSpeedMultiplier).speedDescription
    }

    static let minSpeedMultiplier = Settings.minSpeedMultiplier
    static let maxSpeedMultiplier = Settings.maxSpeedMultiplier

    private let repository: SettingsRepositoryProtocol
    private var watcherTask: Task<Void, Never>?
    private var isApplyingRemoteUpdate = false
    private var savedMultiplier = Settings.default.rollSpeedMultiplier

    init(repository: SettingsRepositoryProtocol = SettingsRepository()) {
        self.repository = repository
        _rollSpeedMultiplier = Settings.default.rollSpeedMultiplier
    }

    func setup() async {
        do {
            let settings = try await repository.get()
            applySaved(settings.rollSpeedMultiplier)
            isReady = true
            startWatching()
        } catch {
            handleLoadFailure()
        }
    }

    func resetToDefaults() {
        rollSpeedMultiplier = Settings.default.rollSpeedMultiplier
    }

    private func persist() {
        let value = rollSpeedMultiplier
        Task {
            do {
                try await repository.update(Settings(rollSpeedMultiplier: value))
            } catch {
                applySaved(savedMultiplier)
                alertError = UserFacingError(
                    title: "Your Roll Speed Wasn't Saved",
                    message: "It's back to the last speed you saved. Try changing it again."
                )
            }
        }
    }

    /// Shows a stored value without writing it straight back to the store.
    private func applySaved(_ value: Double) {
        savedMultiplier = value
        guard rollSpeedMultiplier != value else { return }
        isApplyingRemoteUpdate = true
        rollSpeedMultiplier = value
        isApplyingRemoteUpdate = false
    }

    private func handleLoadFailure() {
        isReady = false
        alertError = UserFacingError(
            title: "Couldn't Load Your Roll Speed",
            message: "Roll2Do couldn't read your saved speed, so the slider is locked. Leave Settings and come back to try again."
        )
    }

    private func startWatching() {
        watcherTask?.cancel()
        watcherTask = Task { [weak self, repository] in
            let stream = await repository.settingsStream()
            do {
                for try await settings in stream {
                    self?.applySaved(settings.rollSpeedMultiplier)
                }
            } catch {
                self?.handleLoadFailure()
            }
        }
    }

    isolated deinit {
        watcherTask?.cancel()
    }
}
