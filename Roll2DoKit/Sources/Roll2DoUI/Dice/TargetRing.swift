import SwiftUI

/// The numbers of the die as a ring, clockwise from the top. The ones that win
/// are lit, and an arrow points at one of them.
public struct TargetRing: View {
    /// Straight up, between 20 and 1.
    public static let up = 0.5

    private let position: Double
    private let dc: Int
    private let color: Color
    private let diameter: CGFloat
    private let recolor: Animation

    /// `position` is the number the arrow points at. It can keep going up, so
    /// the arrow always turns clockwise: 27 is 7 again, one turn later.
    public init(
        position: Double,
        dc: Int,
        color: Color,
        diameter: CGFloat,
        recolor: Animation = .easeInOut(duration: 0.3)
    ) {
        self.position = position
        self.dc = dc
        self.color = color
        self.diameter = diameter
        self.recolor = recolor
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
            .animation(recolor, value: dc)
            .animation(recolor, value: color.animationValue)

            arrow
        }
        .padding(lineWidth / 2)
        .frame(width: diameter, height: diameter)
        // The text next to the die says the same thing.
        .accessibilityHidden(true)
    }

    private var arrow: some View {
        ArrowShape()
            .fill(color)
            .stroke(color, style: StrokeStyle(lineWidth: arrowWidth / 8, lineJoin: .round))
            .frame(width: arrowWidth, height: arrowWidth * 0.875)
            .animation(recolor, value: color.animationValue)
            // Or a widget holds the turn back until the color changes too.
            .compositingGroup()
            .offset(y: lineWidth * 1.5 + arrowWidth * 0.44 - radius)
            .rotationEffect(RingSegment.middle(of: position))
    }

    private var radius: CGFloat {
        (diameter - lineWidth) / 2
    }

    // Small rings keep lines that are thick enough to see.
    private var lineWidth: CGFloat {
        max(4, diameter * 0.0274)
    }

    private var arrowWidth: CGFloat {
        max(9, diameter * 0.0548)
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
