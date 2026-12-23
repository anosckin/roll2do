import AppIntents
import Roll2DoCore

/// The plain roll. iOS redraws the widget when this returns, so there is no need
/// to ask for it here.
struct RollDiceIntent: AppIntent {
    static let title: LocalizedStringResource = "Roll the Dice"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        // When this throws the die stays as it was: no roll that isn't stored.
        try await HistoryRepository().append(RollHistoryEntry(rollValue: Int.random(in: 1 ... 20)))
        return .result()
    }
}
