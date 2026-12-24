import Roll2DoCore
import Roll2DoUI
import SwiftUI

/// The die in its ring, and under it what to roll or how the last roll went.
struct TaskDiceView: View {
    let diceVM: DiceViewModel
    let currentDC: Int
    let lastResult: RollResult
    let dcAtRoll: Int
    let nextDC: Int
    let isNatural20: Bool

    var body: some View {
        VStack(spacing: 32) {
            ZStack {
                DiceView(
                    number: diceVM.displayedNumber,
                    isRolling: diceVM.isRolling,
                    config: isNatural20 ? .task.inverted(on: color) : .task.with(colors: [color, color.opacity(0.7)])
                )
                .natural20Die(isNatural20)
                TargetRingView(landing: diceVM.landing, dc: ringDC, color: isNatural20 ? .white : color)
            }

            VStack(spacing: 6) {
                message
            }
            .multilineTextAlignment(.center)
            // Keeps the die still when a result adds a second line.
            .frame(minHeight: 72, alignment: .top)
            .animation(.easeInOut(duration: 0.2), value: lastResult)
        }
    }

    private var color: Color {
        lastResult.color
    }

    /// A result keeps the DC it was rolled against. With the new one, a miss
    /// could land among the winning numbers.
    private var ringDC: Int {
        // The whole ring lights up.
        if isNatural20 { return 1 }
        return lastResult == .none ? currentDC : dcAtRoll
    }

    @ViewBuilder private var message: some View {
        switch lastResult {
        case .none:
            Text(RollText.target(currentDC))
                .font(.title.bold())
                .opacity(diceVM.isRolling ? 0 : 1)
        case .success:
            Text(isNatural20 ? RollText.natural20 : "Success!")
                .font(.title.bold())
                .foregroundStyle(isNatural20 ? .white : color)
            Text("Time to do it!")
                .foregroundStyle(isNatural20 ? Color.white : .secondary)
        case .failure:
            Text("Not this time")
                .font(.title.bold())
                .foregroundStyle(color)
            Text(RollText.nextTarget(nextDC, after: dcAtRoll))
                .foregroundStyle(.secondary)
        }
    }
}
