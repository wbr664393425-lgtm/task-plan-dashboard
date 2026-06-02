import Foundation

@MainActor
public final class TaskStore: ObservableObject {
    @Published public private(set) var tasks: [BoardTask]
    @Published public private(set) var projects: [TrackedProject]

    public init(tasks: [BoardTask] = [], projects: [TrackedProject] = []) {
        self.tasks = tasks
        self.projects = projects
    }
}
