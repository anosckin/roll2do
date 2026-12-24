import Roll2DoCore
import Roll2DoUI
import SwiftUI

extension View {
    /// Marks the die the green spreads from, and makes it jump.
    func natural20Die(_ isNatural20: Bool) -> some View {
        modifier(Jump(isNatural20: isNatural20))
            .anchorPreference(key: DieCenterKey.self, value: .center) { $0 }
    }

    /// Fills the whole screen with green, starting at the die.
    func natural20Flood(_ isNatural20: Bool) -> some View {
        backgroundPreferenceValue(DieCenterKey.self) { center in
            Flood(isOn: isNatural20, center: center)
        }
        // Light text in the bars, also in light mode.
        .toolbarColorScheme(isNatural20 ? .dark : nil, for: .navigationBar, .tabBar)
        .preference(key: Natural20Key.self, value: isNatural20)
    }

    /// Tells what is around the screen, like the tab bar, that it's green.
    func onNatural20Change(_ action: @escaping (Bool) -> Void) -> some View {
        onPreferenceChange(Natural20Key.self, perform: action)
    }
}

private struct Jump: ViewModifier {
    let isNatural20: Bool

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 1.0, trigger: isNatural20) { die, scale in
            die.scaleEffect(isNatural20 ? scale : 1)
        } keyframes: { _ in
            SpringKeyframe(1.28, duration: 0.18, spring: .snappy)
            SpringKeyframe(1, duration: 0.6, spring: .bouncy)
        }
    }
}

private struct Flood: View {
    let isOn: Bool
    let center: Anchor<CGPoint>?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { screen in
            if let center {
                let die = screen[center]
                // Just far enough to reach the corner furthest from the die.
                let radius = hypot(
                    max(die.x, screen.size.width - die.x),
                    max(die.y, screen.size.height - die.y)
                )
                Circle()
                    .fill(RollResult.success.color)
                    .frame(width: radius * 2, height: radius * 2)
                    .scaleEffect(isOn || reduceMotion ? 1 : 0.001)
                    .opacity(isOn || !reduceMotion ? 1 : 0)
                    .position(die)
                    .animation(.easeOut(duration: isOn ? 0.5 : 0.25), value: isOn)
            }
        }
        .ignoresSafeArea()
    }
}

private struct Natural20Key: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

private struct DieCenterKey: PreferenceKey {
    static var defaultValue: Anchor<CGPoint>? { nil }

    static func reduce(value: inout Anchor<CGPoint>?, nextValue: () -> Anchor<CGPoint>?) {
        value = value ?? nextValue()
    }
}
