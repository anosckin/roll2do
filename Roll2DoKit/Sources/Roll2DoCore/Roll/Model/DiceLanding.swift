import Foundation

/// Where a roll will stop, and when. Decided before the die moves, so the arrow
/// around it can slow down to the right number.
public struct DiceLanding: Equatable, Sendable {
    public let id = UUID()
    public let number: Int
    public let duration: Duration

    public init(number: Int, duration: Duration) {
        self.number = number
        self.duration = duration
    }
}
