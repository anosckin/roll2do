import SwiftUI

@main
struct Roll2DoApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
    }
}

struct MainTabView: View {
    @State private var tasksRouter = Router()

    var body: some View {
        TabView {
            NavigationStack {
                D20RollerView()
            }
            .tabItem { Label("Roll", systemImage: "dice.fill") }

            NavigationStack(path: $tasksRouter.path) {
                TaskListView()
                    .registerNavigationDestinations()
            }
            .environment(tasksRouter)
            .tabItem { Label("Tasks", systemImage: "list.bullet") }

            NavigationStack {
                HistoryView()
            }
            .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }

            NavigationStack {
                SettingsView()
            }
            .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
    }
}
