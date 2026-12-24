import SwiftUI

/// A die in its ring, for when there is nothing to roll for yet.
public struct UnknownDie: View {
    private let diameter: CGFloat
    private let color: Color

    public init(diameter: CGFloat, color: Color = Color(.systemGray3)) {
        self.diameter = diameter
        self.color = color
    }

    public var body: some View {
        ZStack {
            D20Shape()
                .fill(color)
                .frame(width: diameter * 0.62, height: diameter * 0.62)
            Text("?")
                .font(.system(size: diameter * 0.26, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
            TargetRing(position: TargetRing.up, dc: 21, color: color, diameter: diameter)
        }
        // The text next to it says what is missing.
        .accessibilityHidden(true)
    }
}
