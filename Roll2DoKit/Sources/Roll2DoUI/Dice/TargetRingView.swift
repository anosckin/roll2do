import Roll2DoCore
import SwiftUI

/// The ring in the app. The arrow spins around it during a roll and stops at
/// the result.
public struct TargetRingView: View {
    private let landing: DiceLanding?
    private let dc: Int
    private let color: Color
    private let diameter: CGFloat

    @State private var position: Double

    private let turnsPerSecond: Double = 2

    /// `landing` is the latest roll, or `nil` before the first one.
    public init(landing: DiceLanding?, dc: Int, color: Color, diameter: CGFloat) {
        self.landing = landing
        self.dc = dc
        self.color = color
        self.diameter = diameter
        _position = State(initialValue: landing.map { Double($0.number) } ?? TargetRing.up)
    }

    public var body: some View {
        TargetRing(position: position, dc: dc, color: color, diameter: diameter)
            .onChange(of: landing) { _, landing in
                guard let landing else { return }
                spin(to: landing)
            }
    }

    /// Starts fast and slows down all the way. The fastest rolls are over before
    /// the eye can follow, so those get a short sweep instead.
    private func spin(to landing: DiceLanding) {
        let seconds = landing.duration / .seconds(1)
        let turns = (seconds * turnsPerSecond).rounded()
        // Rolling the same number again is a full turn.
        let ahead = (Double(landing.number) - position).truncatingRemainder(dividingBy: 20)
        let distance = ahead > 0 ? ahead : ahead + 20

        withAnimation(.slowingDown(duration: max(seconds, 0.35))) {
            position += turns * 20 + distance
        }
    }
}

public extension Animation {
    /// How the arrow comes to rest.
    static func slowingDown(duration: TimeInterval) -> Animation {
        .timingCurve(1 / 3, 2 / 3, 2 / 3, 1, duration: duration)
    }
}
