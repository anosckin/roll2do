import Roll2DoCore
import SwiftUI

struct SettingsView: View {
    @State private var viewModel = SettingsViewModel()

    var body: some View {
        @Bindable var viewModel = viewModel

        Form {
            Section("Widgets") {
                ForEach(ChoosableWidget.allCases) { widget in
                    NavigationLink(value: Router.Destination.widgetTasks(widget)) {
                        LabeledContent(widget.name, value: viewModel.choice(for: widget))
                    }
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Roll Speed")
                        Spacer()
                        Text(viewModel.speedDescription)
                            .foregroundStyle(.secondary)
                    }

                    Slider(
                        value: Binding(
                            get: { viewModel.rollSpeedMultiplier },
                            set: { viewModel.rollSpeedMultiplier = $0 }
                        ),
                        in: SettingsViewModel.minSpeedMultiplier ... SettingsViewModel.maxSpeedMultiplier,
                        step: 0.1
                    )
                    .disabled(!viewModel.isReady)

                    HStack {
                        Text("Instant")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("Very Slow")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Animation")
            } footer: {
                Text(
                    "Adjust how fast the dice animation plays. \"Instant\" shows the result immediately, while \"Very Slow\" takes about 4x as long as normal."
                )
            }

            Section {
                Button {
                    viewModel.resetToDefaults()
                } label: {
                    HStack {
                        Spacer()
                        Text("Reset Roll Speed")
                        Spacer()
                    }
                }
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .errorAlert($viewModel.alertError)
        .task { await viewModel.setup() }
    }
}
