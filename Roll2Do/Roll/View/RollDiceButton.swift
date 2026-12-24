import Roll2DoCore
import Roll2DoUI
import SwiftUI

struct RollDiceButton: View {
    var viewModel: DiceViewModel
    let style: Style
    /// Turns it white, to stand out on the green.
    var isNatural20 = false
    var onStart: (() -> Void)?
    var onComplete: ((Int) -> Void)?

    var body: some View {
        Button(action: roll) {
            title
                .font(style.font)
                .padding(style.padding)
                .frame(maxWidth: style.maxWidth)
        }
        .buttonStyle(.borderedProminent)
        .tint(isNatural20 ? .white : nil)
        .disabled(viewModel.isRolling)
    }

    /// Only colored on the green, so the button keeps its own label colors
    /// everywhere else, like the gray while rolling.
    private var title: Text {
        let title = Text(viewModel.isRolling ? "Rolling..." : style.title)
        return isNatural20 ? title.foregroundStyle(RollResult.success.color) : title
    }

    private func roll() {
        Task {
            onStart?()
            guard let result = await viewModel.roll() else { return }
            onComplete?(result)
        }
    }
}

extension RollDiceButton {
    enum Style {
        case fullWidth
        case large

        var title: String {
            switch self {
            case .fullWidth: "Roll"
            case .large: "Roll Dice"
            }
        }

        var font: Font {
            switch self {
            case .fullWidth: .title3.bold()
            case .large: .title2.bold()
            }
        }

        var padding: EdgeInsets {
            switch self {
            case .fullWidth: EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0)
            case .large: EdgeInsets(top: 12, leading: 24, bottom: 12, trailing: 24)
            }
        }

        var maxWidth: CGFloat? {
            switch self {
            case .fullWidth: .infinity
            case .large: nil
            }
        }
    }
}
