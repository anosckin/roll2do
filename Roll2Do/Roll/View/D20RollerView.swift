import Roll2DoCore
import Roll2DoUI
import SwiftUI

struct D20RollerView: View {
    @State private var viewModel = RollScreenViewModel()

    var body: some View {
        @Bindable var viewModel = viewModel

        Group {
            switch viewModel.viewState {
            case .idle, .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .loaded(data):
                loadedContent(data)
            case let .error(error):
                ErrorStateView(error: error)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .errorAlert($viewModel.alertError)
        .task { await viewModel.setup() }
    }

    private func loadedContent(_ data: RollScreenData) -> some View {
        let isNatural20 = data.diceVM.isNatural20

        return VStack(spacing: 40) {
            // Keeps the space of the longer one, or the die could move when the
            // other needs fewer lines.
            Text("Roll the Dice")
                .hidden()
                .overlay {
                    Text(isNatural20 ? RollText.natural20 : "Roll the Dice")
                        .foregroundStyle(isNatural20 ? .white : .primary)
                }
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)

            DiceView(
                number: data.diceVM.displayedNumber,
                isRolling: data.diceVM.isRolling,
                config: isNatural20 ? .freeRoll.inverted(on: RollResult.success.color) : .freeRoll
            )
            .natural20Die(isNatural20)

            RollDiceButton(
                viewModel: data.diceVM,
                style: .large,
                isNatural20: isNatural20,
                onComplete: viewModel.onRollComplete
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .natural20Flood(isNatural20)
    }
}
