import SwiftUI
import TaskPlanCore

@main
struct TaskPlanDashboardApp: App {
    @StateObject private var store = TaskStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
        .windowStyle(.titleBar)
    }
}
