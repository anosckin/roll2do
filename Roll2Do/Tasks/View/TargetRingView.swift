import SwiftUI

/// The numbers of the die as a ring, clockwise from the top. The ones that win
/// are lit, and after a roll an arrow points at the number that came up.
struct TargetRingView: View {
    let dc: Int
    let roll: Int?
    let color: Color

    private let radius: CGFloat = 137
    private let lineWidth: CGFloat = 8

    var body: some View {
        ZStack {
            ForEach(1 ... 20, id: \.self) { number in
                RingSegment(number: number)
                    .stroke(
                        number >= dc ? color : Color(.systemFill),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
            }

            if let roll {
                arrow(to: roll)
                    .transition(.opacity)
            }
        }
        .frame(width: radius * 2, height: radius * 2)
        .padding(lineWidth / 2)
        .animation(.easeInOut(duration: 0.3), value: dc)
        .animation(.easeInOut(duration: 0.3), value: roll)
        // The text under the die says the same thing.
        .accessibilityHidden(true)
    }

    private func arrow(to number: Int) -> some View {
        ArrowShape()
            .fill(color)
            .stroke(color, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            .frame(width: 16, height: 14)
            .offset(y: 19 - radius)
            .rotationEffect(RingSegment.middle(of: number))
    }
}

private struct RingSegment: Shape {
    let number: Int

    private static let width = Angle.degrees(360 / 20)
    private static let gap = Angle.degrees(7)

    /// Measured clockwise from the top.
    static func middle(of number: Int) -> Angle {
        width * (Double(number) - 0.5)
    }

    func path(in rect: CGRect) -> Path {
        let middle = Self.middle(of: number) - .degrees(90)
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
