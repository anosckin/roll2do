import Foundation
import Observation
import Roll2DoCore

@MainActor @Observable
final class RollScreenViewModel {
    enum ViewState {
        case idle
        case loading
        case loaded(RollScreenData)
        case error(UserFacingError)
    }

    private(set) var viewState: ViewState = .idle
    var alertError: UserFacingError?

    private static let rollSpeedError = UserFacingError(
        title: "Couldn't Load Your Roll Speed",
        message: "Roll2Do couldn't read how fast your dice should roll. Close the app and open it again."
    )

    private let historyRepository: HistoryRepositoryProtocol
    private let settingsRepository: SettingsRepositoryProtocol
    private var settingsWatcher: Task<Void, Never>?

    init(
        historyRepository: HistoryRepositoryProtocol = HistoryRepository(),
        settingsRepository: SettingsRepositoryProtocol = SettingsRepository()
    ) {
        self.historyRepository = historyRepository
        self.settingsRepository = settingsRepository
    }

    func setup() async {
        guard case .idle = viewState else { return }
        viewState = .loading

        do {
            let settings = try await settingsRepository.get()
            let diceVM = DiceViewModel(initialSpeed: settings.rollSpeedMultiplier)
            viewState = .loaded(RollScreenData(diceVM: diceVM))
            startWatchingSettings(diceVM: diceVM)
        } catch {
            viewState = .error(Self.rollSpeedError)
        }
    }

    func onRollComplete(_ value: Int) {
        Task {
            do {
                try await historyRepository.append(RollHistoryEntry(rollValue: value))
            } catch {
                alertError = UserFacingError(
                    title: "This Roll Didn't Save",
                    message: "You rolled \(value), but it isn't in your history."
                )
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

    isolated deinit {
        settingsWatcher?.cancel()
    }
}

struct RollScreenData {
    let diceVM: DiceViewModel
}
