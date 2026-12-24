import Roll2DoCore
import SwiftUI

public struct DiceView: View {
    private let number: Int?
    private let isRolling: Bool
    private let config: DiceConfig
    private let spins: Int
    private let numberAfter: TimeInterval
    private let colorAfter: TimeInterval

    /// Without a `number` it's a bare die, for before a roll.
    ///
    /// A widget can't tick through numbers, it can only move from one drawing to
    /// the next. `spins` turns the die once each time it goes up, so rolling the
    /// same number twice still shows. `numberAfter` and `colorAfter` hold the new
    /// number and color back, for when something else has to stop first.
    public init(
        number: Int?,
        isRolling: Bool = false,
        config: DiceConfig,
        spins: Int = 0,
        numberAfter: TimeInterval = 0,
        colorAfter: TimeInterval = 0
    ) {
        self.number = number
        self.isRolling = isRolling
        self.config = config
        self.spins = spins
        self.numberAfter = numberAfter
        self.colorAfter = colorAfter
    }

    public var body: some View {
        ZStack {
            D20Shape()
                .fill(config.color)
                // Not a gradient of the color itself: widgets can't animate that,
                // so it would change right away and give the result away.
                .mask { shading }
                // Here too, or the spin's own animation would show the color early.
                .recoloring(after: colorAfter, value: config.color)
                .overlay {
                    D20Faces()
                        .opacity(number == nil ? 1 : 0)
                        .animation(.easeInOut(duration: 0.2).delay(numberAfter), value: number == nil)
                }
                .frame(width: config.size, height: config.size)
                // Two groups that keep the spin apart from the colors. A widget
                // gives one drawing one animation, so without them the die stays
                // still whenever its color changes.
                .compositingGroup()
                .rotationEffect(.degrees(Double(spins) * 360))
                .animation(.slowingDown(duration: 0.8), value: spins)
                .compositingGroup()
                .shadow(
                    color: config.color.opacity(0.4),
                    radius: isRolling ? 20 : 10,
                    y: 5
                )
                .recoloring(after: colorAfter, value: config.color)

            // Two numbers that swap. One that changes its color would do it right
            // away in a widget, before the die does. A group, or the fade gets
            // mixed up with the number's own animation.
            numberText
                .foregroundStyle(.white)
                .compositingGroup()
                .opacity(config.isInverted ? 0 : 1)
                .recoloring(after: colorAfter, value: config.color)
            numberText
                .foregroundStyle(RollResult.success.color)
                .compositingGroup()
                .opacity(config.isInverted ? 1 : 0)
                .recoloring(after: colorAfter, value: config.color)
        }
        .scaleEffect(isRolling ? 1.15 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: isRolling)
    }

    private var numberText: some View {
        Text(number.map { "\($0)" } ?? "")
            .font(.system(size: config.fontSize, weight: .bold, design: .rounded))
            .contentTransition(.numericText(value: Double(number ?? 0)))
            .animation(.spring(response: 0.15, dampingFraction: 0.5).delay(numberAfter), value: number)
    }

    private var shading: some View {
        LinearGradient(
            colors: [.black, .black.opacity(0.7)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(Color.black.opacity(config.isInverted ? 1 : 0))
    }
}

private extension View {
    /// Covers the glow too, or it gives the result away. The app shows its result
    /// when the roll ends, so there this does nothing.
    @ViewBuilder
    func recoloring(after delay: TimeInterval, value: Color) -> some View {
        if delay > 0 {
            animation(.easeInOut(duration: 0.3).delay(delay), value: value.animationValue)
        } else {
            self
        }
    }
}
