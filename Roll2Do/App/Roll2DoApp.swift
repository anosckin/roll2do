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
    @State private var greenTabs: Set<MainTabViewModel.Tab> = []

    var body: some View {
        @Bindable var viewModel = viewModel
        @Bindable var tasksRouter = viewModel.tasksRouter
        @Bindable var settingsRouter = viewModel.settingsRouter

        TabView(selection: $viewModel.selectedTab) {
            NavigationStack {
                D20RollerView()
            }
            .onNatural20Change { setGreen(.roll, $0) }
            .tint(nil)
            .tabItem { Label("Roll", systemImage: "dice.fill") }
            .tag(MainTabViewModel.Tab.roll)

            NavigationStack(path: $tasksRouter.path) {
                TaskListView()
                    .registerNavigationDestinations()
            }
            .environment(tasksRouter)
            .onNatural20Change { setGreen(.tasks, $0) }
            .tint(nil)
            .tabItem { Label("Tasks", systemImage: "list.bullet") }
            .tag(MainTabViewModel.Tab.tasks)

            NavigationStack {
                HistoryView()
            }
            .tint(nil)
            .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
            .tag(MainTabViewModel.Tab.history)

            NavigationStack(path: $settingsRouter.path) {
                SettingsView()
                    .registerNavigationDestinations()
            }
            .environment(settingsRouter)
            .tint(nil)
            .tabItem { Label("Settings", systemImage: "gearshape.fill") }
            .tag(MainTabViewModel.Tab.settings)
        }
        // The selected tab is hard to read in red on green. The screens inside
        // set their tint back, or it would reach their buttons too.
        .tint(greenTabs.contains(viewModel.selectedTab) ? .white : nil)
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

    private func setGreen(_ tab: MainTabViewModel.Tab, _ isGreen: Bool) {
        if isGreen {
            greenTabs.insert(tab)
        } else {
            greenTabs.remove(tab)
        }
    }
}
