import Roll2DoCore
import SwiftUI

@main
struct Roll2DoApp: App {
    init() {
        DependencyContainer.shared.reminders.startListeningForTaps()
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
    }
}

struct MainTabView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var viewModel = MainTabViewModel()

    var body: some View {
        @Bindable var viewModel = viewModel
        @Bindable var tasksRouter = viewModel.tasksRouter

        TabView(selection: $viewModel.selectedTab) {
            NavigationStack {
                D20RollerView()
            }
            .tabItem { Label("Roll", systemImage: "dice.fill") }
            .tag(MainTabViewModel.Tab.roll)

            NavigationStack(path: $tasksRouter.path) {
                TaskListView()
                    .registerNavigationDestinations()
            }
            .environment(tasksRouter)
            .tabItem { Label("Tasks", systemImage: "list.bullet") }
            .tag(MainTabViewModel.Tab.tasks)

            NavigationStack {
                HistoryView()
            }
            .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
            .tag(MainTabViewModel.Tab.history)

            NavigationStack {
                SettingsView()
            }
            .tabItem { Label("Settings", systemImage: "gearshape.fill") }
            .tag(MainTabViewModel.Tab.settings)
        }
        .task { await viewModel.keepRemindersInSync() }
        .task { await viewModel.keepWidgetsInSync() }
        .task { await viewModel.followOpenedReminders() }
        .onOpenURL { url in
            guard let link = DeepLink(url: url) else { return }
            viewModel.open(link)
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await viewModel.appBecameActive() }
        }
    }
}
