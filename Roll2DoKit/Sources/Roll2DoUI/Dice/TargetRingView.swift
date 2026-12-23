import Roll2DoCore
import SwiftUI

/// The numbers of the die as a ring, clockwise from the top. The ones that win
/// are lit. An arrow spins around it during a roll and stops at the result.
public struct TargetRingView: View {
    private let landing: DiceLanding?
    private let dc: Int
    private let color: Color

    /// The number the arrow points at. Until the first roll that is none of
    /// them: 0.5 is straight up, between 20 and 1. It only goes up, so the arrow
    /// always turns clockwise: 27 is 7 again, one turn later.
    @State private var position: Double

    private let radius: CGFloat = 142
    private let lineWidth: CGFloat = 8
    private let turnsPerSecond: Double = 2

    /// `landing` is the latest roll, or `nil` before the first one.
    public init(landing: DiceLanding?, dc: Int, color: Color) {
        self.landing = landing
        self.dc = dc
        self.color = color
        _position = State(initialValue: landing.map { Double($0.number) } ?? 0.5)
    }

    public var body: some View {
        ZStack {
            ForEach(1 ... 20, id: \.self) { number in
                RingSegment(number: number)
                    .stroke(
                        number >= dc ? color : Color(.systemFill),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
            }
            .animation(.easeInOut(duration: 0.3), value: dc)
            .animation(.easeInOut(duration: 0.3), value: color)

            arrow
        }
        .frame(width: radius * 2, height: radius * 2)
        .padding(lineWidth / 2)
        .onChange(of: landing) { _, landing in
            guard let landing else { return }
            spin(to: landing)
        }
        // The text under the die says the same thing.
        .accessibilityHidden(true)
    }

    private var arrow: some View {
        ArrowShape()
            .fill(color)
            .stroke(color, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            .frame(width: 16, height: 14)
            .animation(.easeInOut(duration: 0.3), value: color)
            .offset(y: 19 - radius)
            .rotationEffect(RingSegment.middle(of: position))
    }

    /// Starts fast and slows down all the way. The fastest rolls are over before
    /// the eye can follow, so those get a short sweep instead.
    private func spin(to landing: DiceLanding) {
        let seconds = landing.duration / .seconds(1)
        let turns = (seconds * turnsPerSecond).rounded()
        // Rolling the same number again is a full turn.
        let ahead = (Double(landing.number) - position).truncatingRemainder(dividingBy: 20)
        let distance = ahead > 0 ? ahead : ahead + 20

        withAnimation(.timingCurve(1 / 3, 2 / 3, 2 / 3, 1, duration: max(seconds, 0.35))) {
            position += turns * 20 + distance
        }
    }
}

private struct RingSegment: Shape {
    let number: Int

    private static let width = Angle.degrees(360 / 20)
    private static let gap = Angle.degrees(7)

    /// Measured clockwise from the top.
    static func middle(of number: Double) -> Angle {
        width * (number - 0.5)
    }

    func path(in rect: CGRect) -> Path {
        let middle = Self.middle(of: Double(number)) - .degrees(90)
        let reach = (Self.width - Self.gap) / 2

        var path = Path()
        path.addArc(
            center: CGPoint(x: rect.midX, y: rect.midY),
            radius: min(rect.width, rect.height) / 2,
            startAngle: middle - reach,
            endAngle: middle + reach,
            clockwise: false
        )
        return path
    }
}

/// Points up: a triangle with a shallow notch cut out of its base.
private struct ArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - rect.height * 0.28))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
