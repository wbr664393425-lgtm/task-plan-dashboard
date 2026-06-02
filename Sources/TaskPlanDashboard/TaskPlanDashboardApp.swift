import SwiftUI
import TaskPlanCore

@main
struct TaskPlanDashboardApp: App {
    @StateObject private var store: TaskStore

    init() {
        let loadedStore: TaskStore
        do {
            loadedStore = try TaskStore.load(storageURL: TaskStore.defaultStorageURL())
        } catch {
            loadedStore = TaskStore()
        }
        _store = StateObject(wrappedValue: loadedStore)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
        .windowStyle(.titleBar)
    }
}
