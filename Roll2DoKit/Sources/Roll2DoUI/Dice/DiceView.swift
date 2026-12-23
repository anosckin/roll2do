import SwiftUI

public struct DiceView: View {
    private let number: Int
    private let isRolling: Bool
    private let config: DiceConfig

    public init(number: Int, isRolling: Bool = false, config: DiceConfig) {
        self.number = number
        self.isRolling = isRolling
        self.config = config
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
                .shadow(
                    color: config.colors.first?.opacity(0.4) ?? .accentColor.opacity(0.4),
                    radius: isRolling ? 20 : 10,
                    y: 5
                )

            Text("\(number)")
                .font(.system(size: config.fontSize, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText(value: Double(number)))
                .animation(.spring(response: 0.15, dampingFraction: 0.5), value: number)
        }
        .scaleEffect(isRolling ? 1.15 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: isRolling)
    }
}
