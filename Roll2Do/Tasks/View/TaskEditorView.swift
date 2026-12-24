import Roll2DoCore
import SwiftUI

struct TaskEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var viewModel: TaskEditorViewModel

    init(taskId: UUID?) {
        _viewModel = State(wrappedValue: TaskEditorViewModel(taskId: taskId))
    }

    var body: some View {
        NavigationStack {
            Group {
                if let error = viewModel.loadError {
                    ErrorStateView(error: error)
                } else {
                    form
                }
            }
            .navigationTitle(viewModel.editorTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            if await viewModel.save() {
                                dismiss()
                            }
                        }
                    }
                    .disabled(!viewModel.isFormValid || viewModel.saveState == .saving)
                }
            }
            .errorAlert(
                Binding(
                    get: {
                        if case let .error(error) = viewModel.saveState { return error }
                        return nil
                    },
                    set: { newValue in
                        if newValue == nil { viewModel.dismissError() }
                    }
                )
            )
            .task { await viewModel.setup() }
        }
    }

    private var form: some View {
        @Bindable var viewModel = viewModel
        return Form {
            Section {
                TextField("Task name", text: $viewModel.name)
                    .autocapitalization(.words)
            } footer: {
                if viewModel.isNameDuplicate, !viewModel.trimmedName.isEmpty {
                    Text("A task with this name already exists.")
                        .foregroundStyle(.red)
                }
            }

            Section {
                modePicker
            }

            if viewModel.editorMode == .simple {
                simpleSettings
            } else {
                advancedSettings
            }

            reminderSettings
        }
        .errorAlert($viewModel.reminderError) {
            OpenNotificationSettingsButton()
            Button("Not Now", role: .cancel) {}
        }
        .onChange(of: scenePhase) { _, phase in
            // Back from Settings, maybe with notifications turned on.
            guard phase == .active else { return }
            Task { await viewModel.refreshNotificationsAllowed() }
        }
    }

    /// Segments keep their small text whatever text size you use. Rows grow.
    @ViewBuilder private var modePicker: some View {
        @Bindable var viewModel = viewModel
        let picker = Picker("Settings", selection: $viewModel.editorMode) {
            ForEach(TaskEditorViewModel.EditorMode.allCases) { mode in
                Text(mode.title).tag(mode)
            }
        }
        .labelsHidden()

        if textSize > .large {
            picker
                .pickerStyle(.inline)
        } else {
            picker
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        }
    }

    private var reminderSettings: some View {
        @Bindable var viewModel = viewModel
        return Section {
            ForEach($viewModel.reminders) { $reminder in
                ReminderRow(reminder: $reminder) {
                    viewModel.removeReminder(id: reminder.id)
                }
            }
            Button {
                Task { await viewModel.addReminder() }
            } label: {
                Label("Add Reminder", systemImage: "plus")
                    .fontWeight(.semibold)
            }
            if areRemindersBlocked {
                OpenNotificationSettingsButton()
            }
        } header: {
            Text("Reminders")
        } footer: {
            if viewModel.isMissingReminderDays {
                Text("Every reminder needs at least one day.")
                    .foregroundStyle(.red)
            } else if areRemindersBlocked {
                Text("These won't arrive until you allow notifications for Roll2Do in Settings.")
                    .foregroundStyle(.red)
            } else {
                Text("Add as many as you like, each with its own time and days.")
            }
        }
    }

    private var areRemindersBlocked: Bool {
        !viewModel.reminders.isEmpty && !viewModel.areNotificationsAllowed
    }

    private var simpleSettings: some View {
        @Bindable var viewModel = viewModel
        return Section {
            Picker("Frequency", selection: $viewModel.selectedPreset) {
                ForEach(TaskPreset.allCases) { preset in
                    Text(preset.title).tag(preset)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } header: {
            Text("How often do you want to do this?")
        } footer: {
            Text(viewModel.selectedPreset.description)
        }
    }

    @ViewBuilder private var advancedSettings: some View {
        @Bindable var viewModel = viewModel

        Section {
            Stepper("Initial DC: \(viewModel.initialDC)", value: $viewModel.initialDC, in: 1 ... 20)
        } footer: {
            Text("The difficulty class to beat on a d20 roll.")
        }

        Section {
            Stepper("DC drop per miss: \(viewModel.dcDropPerMiss)", value: $viewModel.dcDropPerMiss, in: 0 ... 10)
        } footer: {
            Text("How much the DC decreases each time you skip the task, making it easier next time.")
        }

        Section {
            Stepper("Minimum DC: \(viewModel.minDC)", value: $viewModel.minDC, in: 1 ... viewModel.initialDC)
        } footer: {
            Text("The lowest the DC can drop to after repeated misses.")
        }
    }
}
