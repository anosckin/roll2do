import Roll2DoCore
import SwiftUI

/// Where you choose which tasks a widget rolls for.
struct WidgetTasksView: View {
    @State private var viewModel: WidgetTasksViewModel

    init(widget: ChoosableWidget) {
        _viewModel = State(initialValue: WidgetTasksViewModel(widget: widget))
    }

    var body: some View {
        @Bindable var viewModel = viewModel

        Group {
            switch viewModel.viewState {
            case .idle, .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loaded:
                if viewModel.tasks.isEmpty {
                    ContentUnavailableView(
                        "No Tasks Yet",
                        systemImage: "checklist",
                        description: Text("Add a task in the Tasks tab, then choose it here.")
                    )
                } else {
                    taskList
                }
            case let .error(error):
                ErrorStateView(error: error)
            }
        }
        .navigationTitle(viewModel.widget.name)
        .navigationBarTitleDisplayMode(.inline)
        .errorAlert($viewModel.alertError)
        .task { await viewModel.setup() }
    }

    private var taskList: some View {
        List {
            Section {
                ForEach(viewModel.tasks) { task in
                    row(for: task)
                }
            } footer: {
                Text(viewModel.hint)
            }
        }
        .animation(.default, value: viewModel.chosen.map(\.id))
    }

    private func row(for task: TaskItem) -> some View {
        Button {
            viewModel.toggle(task)
        } label: {
            HStack {
                Text(task.name)
                    .foregroundStyle(viewModel.canChange(task) ? .primary : .secondary)
                Spacer()
                if viewModel.isChosen(task) {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(.tint)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!viewModel.canChange(task))
        .accessibilityAddTraits(viewModel.isChosen(task) ? .isSelected : [])
    }
}
