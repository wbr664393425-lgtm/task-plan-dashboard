import SwiftUI
import TaskPlanCore

struct ContentView: View {
    @EnvironmentObject private var store: TaskStore

    var body: some View {
        Text("任务看板")
            .frame(minWidth: 980, minHeight: 640)
    }
}
