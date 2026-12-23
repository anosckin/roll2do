import SwiftUI

/// The die, and under it what to roll or how the last roll went.
struct TaskDiceView: View {
    let diceVM: DiceViewModel
    let currentDC: Int
    let lastResult: RollResult
    let dcAtRoll: Int
    let nextDC: Int

    var body: some View {
        VStack(spacing: 32) {
            DiceView(viewModel: diceVM, config: diceConfig)

            VStack(spacing: 6) {
                message
            }
            .multilineTextAlignment(.center)
            // Keeps the die still when a result adds a second line.
            .frame(minHeight: 72, alignment: .top)
            .animation(.easeInOut(duration: 0.2), value: lastResult)
        }
    }

    private var diceConfig: DiceConfig {
        switch lastResult {
        case .none:
            .task
        case .success:
            .task.with(colors: [Color.green, Color.green.opacity(0.7)])
        case .failure:
            .task.with(colors: [Color.orange, Color.orange.opacity(0.7)])
        }
    }

    @ViewBuilder private var message: some View {
        switch lastResult {
        case .none:
            Text(target)
                .font(.title.bold())
                .opacity(diceVM.isRolling ? 0 : 1)
        case .success:
            Text("Success!")
                .font(.title.bold())
                .foregroundStyle(.green)
            Text("Time to do it!")
                .foregroundStyle(.secondary)
        case .failure:
            Text("Not this time")
                .font(.title.bold())
                .foregroundStyle(.orange)
            Text(nextTarget)
                .foregroundStyle(.secondary)
        }
    }

    private var target: String {
        switch currentDC {
        case ...1: "You can't miss"
        case 20...: "Roll a 20"
        default: "Roll \(currentDC) or higher"
        }
    }

    private var nextTarget: String {
        if nextDC <= 1 {
            "Next time you can't miss."
        } else if nextDC < dcAtRoll {
            "Next time you only need \(nextDC)."
        } else if nextDC >= 20 {
            "You still need a 20."
        } else {
            "You still need \(nextDC) or higher."
        }
    }
}
