import Foundation
import Roll2DoCore

extension RollHistoryEntry {
    private static let resultLasts: TimeInterval = 60 * 60

    /// When a widget stops showing it. A number that stays any longer makes you
    /// wonder whether you rolled it.
    var resultEnds: Date {
        timestamp + Self.resultLasts
    }

    var isNatural20: Bool {
        rollValue == 20
    }
}
