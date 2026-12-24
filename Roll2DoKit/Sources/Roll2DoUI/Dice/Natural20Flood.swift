import Roll2DoCore
import SwiftUI

/// Fills its space with green, starting at the die.
public struct Natural20Flood: View {
    private let isOn: Bool
    private let center: Anchor<CGPoint>?
    private let delay: TimeInterval

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// `center` comes from `DieCenterKey`. `delay` holds the green back until the
    /// die has stopped.
    public init(isOn: Bool, center: Anchor<CGPoint>?, delay: TimeInterval = 0) {
        self.isOn = isOn
        self.center = center
        self.delay = delay
    }

    public var body: some View {
        GeometryReader { space in
            if let center {
                let die = space[center]
                // Just far enough to reach the corner furthest from the die.
                let radius = hypot(
                    max(die.x, space.size.width - die.x),
                    max(die.y, space.size.height - die.y)
                )
                Circle()
                    .fill(RollResult.success.color)
                    .frame(width: radius * 2, height: radius * 2)
                    .scaleEffect(isOn || reduceMotion ? 1 : 0.001)
                    .opacity(isOn || !reduceMotion ? 1 : 0)
                    .position(die)
                    .animation(.easeOut(duration: isOn ? 0.5 : 0.25).delay(delay), value: isOn)
            }
        }
    }
}

public extension View {
    /// Marks the die the green spreads from.
    func natural20Center() -> some View {
        anchorPreference(key: DieCenterKey.self, value: .center) { $0 }
    }
}

public struct DieCenterKey: PreferenceKey {
    public static var defaultValue: Anchor<CGPoint>? {
        nil
    }

    public static func reduce(value: inout Anchor<CGPoint>?, nextValue: () -> Anchor<CGPoint>?) {
        value = value ?? nextValue()
    }
}
