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

    private static let ringSizes: ClosedRange<CGFloat> = 200 ... 292

    var body: some View {
        VStack(spacing: 32) {
            die
                // Smaller when big text needs the space.
                .frame(minHeight: Self.ringSizes.lowerBound, maxHeight: Self.ringSizes.upperBound)
            messages
        }
    }

    private var die: some View {
        GeometryReader { space in
            let diameter = min(space.size.width, space.size.height)
            let config = DiceConfig.task.with(size: diameter * 0.65)
            ZStack {
                DiceView(
                    number: number,
                    isRolling: diceVM.isRolling,
                    config: isNatural20 ? config.inverted(on: color) : config.with(color: color)
                )
                .natural20Die(isNatural20)
                TargetRingView(
                    landing: diceVM.landing,
                    dc: ringDC,
                    color: isNatural20 ? .white : color,
                    diameter: diameter
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// Always as tall as the longest message, whatever the text size, so the die
    /// stays where it is when the message changes.
    private var messages: some View {
        ZStack {
            RollMessage(title: RollText.target(18))
            RollMessage(title: RollText.natural20, detail: Self.success)
            RollMessage(title: Self.miss, detail: RollText.nextTarget(18, after: 18))
            RollMessage(title: Self.miss, detail: RollText.nextTarget(18, after: 19))
        }
        .hidden()
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) {
            message
                .animation(.easeInOut(duration: 0.2), value: lastResult)
        }
    }

    /// A result can also be cleared without a new roll, like when the DC is
    /// edited. Its number goes with it.
    private var number: Int? {
        lastResult == .none && !diceVM.isRolling ? nil : diceVM.displayedNumber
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

    private static let success = "Time to do it!"
    private static let miss = "Not this time"

    @ViewBuilder private var message: some View {
        switch lastResult {
        case .none:
            RollMessage(title: RollText.target(currentDC))
                .opacity(diceVM.isRolling ? 0 : 1)
        case .success:
            RollMessage(
                title: isNatural20 ? RollText.natural20 : "Success!",
                detail: Self.success,
                titleColor: isNatural20 ? .white : color,
                detailColor: isNatural20 ? .white : .secondary
            )
        case .failure:
            RollMessage(title: Self.miss, detail: RollText.nextTarget(nextDC, after: dcAtRoll), titleColor: color)
        }
    }
}

private struct RollMessage: View {
    let title: String
    var detail: String?
    var titleColor = Color.primary
    var detailColor = Color.secondary

    var body: some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.title.bold())
                .foregroundStyle(titleColor)
            if let detail {
                Text(detail)
                    .foregroundStyle(detailColor)
            }
        }
        .multilineTextAlignment(.center)
        // Wraps instead of being cut off.
        .fixedSize(horizontal: false, vertical: true)
    }
}
