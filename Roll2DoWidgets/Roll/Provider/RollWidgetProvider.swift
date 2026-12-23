import Roll2DoCore
import WidgetKit

struct RollWidgetEntry: TimelineEntry {
    let date: Date
    /// 20 until the first roll, like in the app.
    var number = 20
    var rollCount = 0
}

struct RollWidgetProvider: TimelineProvider {
    private let historyRepository: HistoryRepositoryProtocol

    init(historyRepository: HistoryRepositoryProtocol = HistoryRepository()) {
        self.historyRepository = historyRepository
    }

    func placeholder(in _: Context) -> RollWidgetEntry {
        RollWidgetEntry(date: .now)
    }

    func getSnapshot(in _: Context, completion: @escaping @Sendable (RollWidgetEntry) -> Void) {
        Task { await completion(latestRoll()) }
    }

    func getTimeline(in _: Context, completion: @escaping @Sendable (Timeline<RollWidgetEntry>) -> Void) {
        // Like a real die, it stays on its last number until the next roll.
        Task { await completion(Timeline(entries: [latestRoll()], policy: .never)) }
    }

    private func latestRoll() async -> RollWidgetEntry {
        // Quiet on purpose: the die still works as a button, and a fresh one is
        // better than an error about a number nobody needs.
        let rolls = await (try? historyRepository.fetchRolls(for: nil)) ?? []
        return RollWidgetEntry(date: .now, number: rolls.first?.rollValue ?? 20, rollCount: rolls.count)
    }
}
