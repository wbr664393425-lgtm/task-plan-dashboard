import Foundation

public enum TaskStoreError: Error, Equatable, Sendable {
    case emptyTaskTitle
    case emptyProjectName
    case taskNotFound
    case projectNotFound
}

@MainActor
public final class TaskStore: ObservableObject {
    @Published public private(set) var tasks: [BoardTask]
    @Published public private(set) var projects: [TrackedProject]

    public init(tasks: [BoardTask] = [], projects: [TrackedProject] = []) {
        self.tasks = tasks
        self.projects = projects
    }

    @discardableResult
    public func addTask(
        title: String,
        kind: TaskKind,
        plannedAt: Date? = nil,
        visitPerson: String = "",
        visitLocation: String = "",
        note: String = "",
        projectId: UUID? = nil
    ) throws -> BoardTask {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { throw TaskStoreError.emptyTaskTitle }

        let now = Date()
        let task = BoardTask(
            title: trimmedTitle,
            kind: kind,
            plannedAt: plannedAt,
            visitPerson: visitPerson,
            visitLocation: visitLocation,
            note: note,
            projectId: projectId,
            createdAt: now,
            updatedAt: now
        )
        tasks.insert(task, at: 0)
        return task
    }

    public func updateTask(_ task: BoardTask) throws {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else {
            throw TaskStoreError.taskNotFound
        }
        var updated = task
        updated.title = updated.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !updated.title.isEmpty else { throw TaskStoreError.emptyTaskTitle }
        updated.updatedAt = Date()
        tasks[index] = updated
    }

    public func moveTask(_ taskId: UUID, to status: TaskStatus) throws {
        guard let index = tasks.firstIndex(where: { $0.id == taskId }) else {
            throw TaskStoreError.taskNotFound
        }
        tasks[index].status = status
        tasks[index].updatedAt = Date()
        tasks[index].completedAt = status == .done ? Date() : nil
    }

    public func deleteTask(_ taskId: UUID) throws {
        guard let index = tasks.firstIndex(where: { $0.id == taskId }) else {
            throw TaskStoreError.taskNotFound
        }
        tasks.remove(at: index)
    }

    @discardableResult
    public func addProject(name: String, localPath: String, note: String = "") throws -> TrackedProject {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw TaskStoreError.emptyProjectName }

        let now = Date()
        let project = TrackedProject(
            name: trimmedName,
            localPath: localPath,
            note: note,
            createdAt: now,
            updatedAt: now
        )
        projects.insert(project, at: 0)
        return project
    }

    public func updateProject(_ project: TrackedProject) throws {
        guard let index = projects.firstIndex(where: { $0.id == project.id }) else {
            throw TaskStoreError.projectNotFound
        }
        var updated = project
        updated.name = updated.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !updated.name.isEmpty else { throw TaskStoreError.emptyProjectName }
        updated.updatedAt = Date()
        projects[index] = updated
    }

    public func deleteProject(_ projectId: UUID) throws {
        guard let index = projects.firstIndex(where: { $0.id == projectId }) else {
            throw TaskStoreError.projectNotFound
        }
        projects.remove(at: index)
        for taskIndex in tasks.indices where tasks[taskIndex].projectId == projectId {
            tasks[taskIndex].projectId = nil
            tasks[taskIndex].updatedAt = Date()
        }
    }

    public func tasks(in status: TaskStatus) -> [BoardTask] {
        tasks
            .filter { $0.status == status }
            .sorted { lhs, rhs in
                switch (lhs.plannedAt, rhs.plannedAt) {
                case let (left?, right?): left < right
                case (_?, nil): true
                case (nil, _?): false
                case (nil, nil): lhs.createdAt > rhs.createdAt
                }
            }
    }

    public func projectName(for projectId: UUID?) -> String? {
        guard let projectId else { return nil }
        return projects.first { $0.id == projectId }?.name
    }
}
