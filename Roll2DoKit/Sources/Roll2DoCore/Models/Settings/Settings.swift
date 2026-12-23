import Foundation

public struct Settings: Sendable, Equatable {
    public var rollSpeedMultiplier: Double

    public init(rollSpeedMultiplier: Double) {
        self.rollSpeedMultiplier = rollSpeedMultiplier
    }

    public static let `default` = Settings(rollSpeedMultiplier: 1.0)
    public static let minSpeedMultiplier: Double = 0.0
    public static let maxSpeedMultiplier: Double = 2.0

    public var speedDescription: String {
        switch rollSpeedMultiplier {
        case 0:
            "Instant"
        case 0.01 ..< 0.5:
            "Very Fast"
        case 0.5 ..< 0.8:
            "Fast"
        case 0.8 ..< 1.2:
            "Normal"
        case 1.2 ..< 1.6:
            "Slow"
        default:
            "Very Slow"
        }
    }
}
