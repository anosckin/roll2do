import Foundation

/// Holds services — components that manage shared state across screens.
/// Services exist when logic belongs to the app rather than to a single screen:
/// cross-screen state (auth), business logic not tied to UI (payments),
/// long-running operations that outlive screens (uploads), or coordination
/// between multiple repositories (checkout).
///
/// Services are actors (not @MainActor) so work runs off the main thread.
/// ViewModels are @MainActor because they drive UI; services are not, because
/// they may do heavier work (validation, network, encryption) that shouldn't
/// block the UI. State flows back to VMs via AsyncStream.
public final class DependencyContainer: Sendable {
    public static let shared = DependencyContainer()

    public let rolls: RollServiceProtocol
    public let reminders: ReminderServiceProtocol
    public let widgets: WidgetServiceProtocol

    public init(
        rolls: RollServiceProtocol = RollService(),
        reminders: ReminderServiceProtocol = ReminderService(),
        widgets: WidgetServiceProtocol = WidgetService()
    ) {
        self.rolls = rolls
        self.reminders = reminders
        self.widgets = widgets
    }
}
