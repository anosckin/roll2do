import Roll2DoCore
import SwiftUI

struct RollDiceButton: View {
    var viewModel: DiceViewModel
    let style: Style
    var onStart: (() -> Void)?
    var onComplete: ((Int) -> Void)?

    var body: some View {
        Button(action: roll) {
            Text(viewModel.isRolling ? "Rolling..." : style.title)
                .font(style.font)
                .padding(style.padding)
                .frame(maxWidth: style.maxWidth)
        }
        .buttonStyle(.borderedProminent)
        .disabled(viewModel.isRolling)
    }

    private func roll() {
        Task {
            onStart?()
            let result = await viewModel.roll()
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
