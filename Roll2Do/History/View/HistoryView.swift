import SwiftUI

struct HistoryView: View {
    @State private var viewModel = HistoryViewModel()
    @State private var isConfirmingClear = false

    var body: some View {
        @Bindable var viewModel = viewModel

        Group {
            switch viewModel.viewState {
            case .idle, .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loaded:
                loadedContent
            case let .error(error):
                ErrorStateView(error: error)
            }
        }
        .navigationTitle("History")
        .toolbarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.canClear {
                ToolbarItem(placement: .topBarLeading) {
                    clearButton
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                filterMenu
            }
        }
        .errorAlert($viewModel.alertError)
        .task { await viewModel.setup() }
    }

    private var clearButton: some View {
        Button {
            isConfirmingClear = true
        } label: {
            Image(systemName: "trash")
        }
        .accessibilityLabel("Clear History")
        // Not a confirmationDialog: that runs its buttons' actions about a second
        // after the tap, once it has finished closing.
        .alert("Clear Your Roll History?", isPresented: $isConfirmingClear) {
            Button("Clear All Rolls", role: .destructive) { viewModel.clear() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes all your task rolls and free rolls, and can't be undone. Your tasks and their DCs stay the same.")
        }
    }

    private var filterMenu: some View {
        Menu {
            Button {
                viewModel.filter = .all
            } label: {
                HStack {
                    Text("All")
                    if viewModel.filter == .all {
                        Image(systemName: "checkmark")
                    }
                }
            }

            Button {
                viewModel.filter = .freeRolls
            } label: {
                HStack {
                    Text("Free Rolls")
                    if viewModel.filter == .freeRolls {
                        Image(systemName: "checkmark")
                    }
                }
            }

            if !viewModel.uniqueTaskNames.isEmpty {
                Divider()

                ForEach(viewModel.uniqueTaskNames, id: \.self) { taskName in
                    Button {
                        viewModel.filter = .task(taskName)
                    } label: {
                        HStack {
                            Text(taskName)
                            if viewModel.filter == .task(taskName) {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }
        } label: {
            Label(viewModel.filter.title, systemImage: "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("Filter history")
        .accessibilityValue(viewModel.filter.title)
    }

    private var loadedContent: some View {
        // A real container, or swapping the list for the empty state won't animate.
        ZStack {
            if viewModel.filteredEntries.isEmpty {
                emptyState
            } else {
                historyList
            }
        }
        .animation(.default, value: viewModel.filteredEntries)
    }

    private var emptyState: some View {
        ContentUnavailableView(
            viewModel.filter.emptyTitle,
            systemImage: "dice",
            description: Text(viewModel.filter.emptyDescription)
        )
    }

    private var historyList: some View {
        List {
            ForEach(viewModel.filteredEntries) { entry in
                HistoryRow(entry: entry)
            }
            .onDelete(perform: viewModel.deleteEntries)
        }
    }
}

private struct HistoryRow: View {
    let entry: RollHistoryEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                if let taskName = entry.taskName {
                    Text(taskName)
                        .font(.headline)
                } else {
                    Text("Free Roll")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }

                Text(entry.timestamp, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    +
                    Text(" at ")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    +
                    Text(entry.timestamp, style: .time)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("\(entry.rollValue)")
                    .font(.title2.bold())
                    .foregroundStyle(rollColor)

                if let dc = entry.targetDC {
                    Text("vs DC \(dc)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var rollColor: Color {
        guard let success = entry.wasSuccess else {
            return .primary
        }
        return success ? .green : .orange
    }
}
