import Foundation
import Observation
import Roll2DoCore

@MainActor @Observable
final class DiceViewModel {
    private(set) var isRolling = false
    /// `nil` until the first roll.
    private(set) var displayedNumber: Int?
    private(set) var landing: DiceLanding?
    private(set) var speedMultiplier: Double

    init(initialSpeed: Double = Settings.default.rollSpeedMultiplier) {
        _speedMultiplier = initialSpeed
    }

    var isNatural20: Bool {
        !isRolling && landing?.number == 20
    }

    func setSpeedMultiplier(_ value: Double) {
        speedMultiplier = value
    }

    /// `nil` when it was already rolling, since that roll reports its own number.
    func roll() async -> Int? {
        guard !isRolling else { return nil }

        isRolling = true
        defer { isRolling = false }

        let multiplier = speedMultiplier
        let tickCount = max(1, Int(11.0 * multiplier))
        let intervals = (0 ..< tickCount).map { tick in
            let progress = Double(tick) / Double(tickCount)
            return Duration.milliseconds((30.0 + progress * 100.0) * multiplier)
        }
        let finalDelay = Duration.milliseconds(100.0 * multiplier)

        let number = Int.random(in: 1 ... 20)
        landing = DiceLanding(number: number, duration: intervals.reduce(finalDelay, +))

        if multiplier > 0 {
            // Sleeps until set times, so small delays don't add up and the roll
            // takes as long as the landing says.
            var next = ContinuousClock.now
            for (tick, interval) in intervals.enumerated() {
                next += interval
                try? await Task.sleep(until: next)
                displayedNumber = tick == tickCount - 1 ? number : Int.random(in: 1 ... 20)
            }
            try? await Task.sleep(until: next + finalDelay)
        }
        displayedNumber = number

        return number
    }
}
