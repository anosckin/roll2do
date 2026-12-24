import Roll2DoCore
import WidgetKit

struct RollWidgetEntry: TimelineEntry {
    let date: Date
    /// `nil` before the first roll, and again once the last one is old.
    var lastRoll: RollHistoryEntry?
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
        Task { await completion(entries()[0]) }
    }

    func getTimeline(in _: Context, completion: @escaping @Sendable (Timeline<RollWidgetEntry>) -> Void) {
        Task { await completion(Timeline(entries: entries(), policy: .never)) }
    }

    /// The last roll while it's fresh, then a die that's ready to roll.
    private func entries() async -> [RollWidgetEntry] {
        // Quiet on purpose: the die still works as a button, and a fresh one is
        // better than an error about a number nobody needs.
        let rolls = await (try? historyRepository.fetchRolls(for: nil)) ?? []
        let now = Date.now
        guard let lastRoll = rolls.first, lastRoll.resultEnds > now else {
            return [RollWidgetEntry(date: now, rollCount: rolls.count)]
        }
        return [
            RollWidgetEntry(date: now, lastRoll: lastRoll, rollCount: rolls.count),
            RollWidgetEntry(date: lastRoll.resultEnds, rollCount: rolls.count),
        ]
    }
}
