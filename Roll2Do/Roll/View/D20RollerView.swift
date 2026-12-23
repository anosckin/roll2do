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
        VStack(spacing: 40) {
            Text("Roll the Dice")
                .font(.largeTitle.bold())

            DiceView(
                number: data.diceVM.displayedNumber,
                isRolling: data.diceVM.isRolling,
                config: .freeRoll
            )

            RollDiceButton(
                viewModel: data.diceVM,
                style: .large,
                onComplete: viewModel.onRollComplete
            )
        }
    }
}
