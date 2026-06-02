import SwiftUI
import TaskPlanCore

@main
struct TaskPlanDashboardApp: App {
    @StateObject private var store: TaskStore

    init() {
        _store = StateObject(wrappedValue: Self.makeStore())
    }

    static func makeStore(
        defaultURL: @MainActor () throws -> URL = TaskStore.defaultStorageURL,
        load: @MainActor (URL) throws -> TaskStore = TaskStore.load(storageURL:)
    ) -> TaskStore {
        TaskStore.makePersistent(defaultURL: defaultURL, load: load)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
        .windowStyle(.titleBar)
    }
}
