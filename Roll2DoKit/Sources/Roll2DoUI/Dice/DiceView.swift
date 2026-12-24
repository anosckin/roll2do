import SwiftUI

public struct DiceView: View {
    private let number: Int
    private let isRolling: Bool
    private let config: DiceConfig
    private let spins: Int
    private let settlesAfter: TimeInterval

    /// A widget can't tick through numbers, it can only move from one drawing to
    /// the next. `spins` turns the die once each time it goes up, so rolling the
    /// same number twice still shows. `settlesAfter` holds the new number and
    /// color back until the arrow around the die has stopped.
    public init(
        number: Int,
        isRolling: Bool = false,
        config: DiceConfig,
        spins: Int = 0,
        settlesAfter: TimeInterval = 0
    ) {
        self.number = number
        self.isRolling = isRolling
        self.config = config
        self.spins = spins
        self.settlesAfter = settlesAfter
    }

    public var body: some View {
        ZStack {
            D20Shape()
                .fill(
                    LinearGradient(
                        colors: config.colors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: config.size, height: config.size)
                .rotationEffect(.degrees(Double(spins) * 360))
                .animation(.slowingDown(duration: 0.8), value: spins)
                .shadow(
                    color: config.colors.first?.opacity(0.4) ?? Color.appAccent.opacity(0.4),
                    radius: isRolling ? 20 : 10,
                    y: 5
                )
                .recoloring(after: settlesAfter, value: config.colors)

            Text("\(number)")
                .font(.system(size: config.fontSize, weight: .bold, design: .rounded))
                .foregroundStyle(config.numberColor)
                .contentTransition(.numericText(value: Double(number)))
                .animation(.spring(response: 0.15, dampingFraction: 0.5).delay(settlesAfter), value: number)
        }
        .scaleEffect(isRolling ? 1.15 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: isRolling)
    }
}

private extension View {
    /// Covers the glow too, or it gives the result away. The app shows its result
    /// when the roll ends, so there this does nothing.
    @ViewBuilder
    func recoloring(after delay: TimeInterval, value: [Color]) -> some View {
        if delay > 0 {
            animation(.easeInOut(duration: 0.3).delay(delay), value: value)
        } else {
            self
        }
    }
}
