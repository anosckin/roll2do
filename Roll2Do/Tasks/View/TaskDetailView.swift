import Roll2DoCore
import SwiftUI

struct TaskDetailView: View {
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var viewModel: TaskDetailViewModel
    @State private var isPresentingEditor = false

    init(taskId: UUID) {
        _viewModel = State(wrappedValue: TaskDetailViewModel(taskId: taskId))
    }

    var body: some View {
        @Bindable var viewModel = viewModel

        Group {
            switch viewModel.viewState {
            case .idle, .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .loaded(data):
                loadedContent(data)
            case .notFound:
                ContentUnavailableView(
                    "Task Not Found",
                    systemImage: "questionmark.folder",
                    description: Text("This task may have been deleted.")
                )
                .onAppear { router.navigateBack() }
            case let .error(error):
                ErrorStateView(error: error)
            }
        }
        .toolbar {
            if case let .loaded(data) = viewModel.viewState {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") {
                        isPresentingEditor = true
                    }
                    .disabled(data.diceVM.isRolling)
                }
            }
        }
        .sheet(isPresented: $isPresentingEditor) {
            if case let .loaded(data) = viewModel.viewState {
                TaskEditorView(taskId: data.task.id)
            }
        }
        .errorAlert($viewModel.rollError) {
            Button("Try Again") { viewModel.retryUnsavedRoll() }
            Button("Discard Roll", role: .cancel) { viewModel.discardUnsavedRoll() }
        }
        .task { await viewModel.setup() }
        .task(id: scenePhase) {
            // Notifications can be turned off in Settings while the app is open.
            guard scenePhase == .active else { return }
            await viewModel.refreshNotificationsAllowed()
        }
    }

    private func loadedContent(_ data: TaskDetailData) -> some View {
        VStack(spacing: 0) {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 24) {
                        Spacer()
                        TaskDiceView(
                            diceVM: data.diceVM,
                            currentDC: data.task.currentDC,
                            lastResult: data.lastResult,
                            dcAtRoll: data.dcAtRoll,
                            nextDC: data.nextDC,
                            isNatural20: data.isNatural20
                        )
                        Spacer()
                        if !data.task.reminders.isEmpty {
                            reminderSummary(data.task.reminders, isNatural20: data.isNatural20)
                        }
                    }
                    .padding(.horizontal)
                    // Fills the screen, and scrolls only when it doesn't fit.
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }

            RollDiceButton(
                viewModel: data.diceVM,
                style: .fullWidth,
                isNatural20: data.isNatural20,
                onStart: viewModel.handleRollStart,
                onComplete: viewModel.handleRollComplete
            )
            .padding()
        }
        .natural20Flood(data.isNatural20)
        .navigationTitle(data.task.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func reminderSummary(_ reminders: [Reminder], isNatural20: Bool) -> some View {
        if viewModel.areNotificationsAllowed {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(reminders) { reminder in
                    Label(reminder.summary, systemImage: "bell")
                }
            }
            .font(.footnote)
            .foregroundStyle(isNatural20 ? Color.white : .secondary)
        } else {
            Label("Reminders paused: notifications are off", systemImage: "bell.slash")
                .font(.subheadline)
                .foregroundStyle(isNatural20 ? .white : .orange)
            OpenNotificationSettingsButton()
                .font(.subheadline)
                .tint(isNatural20 ? .white : nil)
        }
    }
}
