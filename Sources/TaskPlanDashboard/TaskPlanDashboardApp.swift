import SwiftUI
import TaskPlanCore

@main
struct TaskPlanDashboardApp: App {
    @StateObject private var store: TaskStore
    @StateObject private var notchController = NotchHoverController()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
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
                .preferredColorScheme(.light)
                .onAppear {
                    DispatchQueue.main.async {
                        NSApplication.shared.activate(ignoringOtherApps: true)
                        NSApp.windows.first?.makeKeyAndOrderFront(nil)
                    }
                    notchController.start(store: store)
                }
        }
        .windowStyle(.titleBar)
    }
}
