import Foundation
import Observation

@MainActor @Observable
final class DiceViewModel {
    /// Where a roll will stop, and when. Decided before the die moves, so the
    /// arrow around it can slow down to the right number.
    struct Landing: Equatable {
        let id = UUID()
        let number: Int
        let duration: Duration
    }

    private(set) var isRolling = false
    private(set) var displayedNumber = 20
    private(set) var landing: Landing?
    private(set) var scale: Double = 1.0
    private(set) var speedMultiplier: Double

    init(initialSpeed: Double = Settings.default.rollSpeedMultiplier) {
        _speedMultiplier = initialSpeed
    }

    func setSpeedMultiplier(_ value: Double) {
        speedMultiplier = value
    }

    func roll() async -> Int {
        guard !isRolling else { return displayedNumber }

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
        landing = Landing(number: number, duration: intervals.reduce(finalDelay, +))

        if multiplier > 0 {
            scale = 1.15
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
        scale = 1.0

        return number
    }
}
