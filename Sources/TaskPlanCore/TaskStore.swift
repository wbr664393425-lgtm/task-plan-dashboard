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
    private let storageURL: URL?

    private struct Snapshot: Codable {
        let tasks: [BoardTask]
        let projects: [TrackedProject]
    }

    public convenience init(storageURL: URL) {
        self.init(tasks: [], projects: [], storageURL: storageURL)
    }

    public init(tasks: [BoardTask] = [], projects: [TrackedProject] = [], storageURL: URL? = nil) {
        self.tasks = tasks
        self.projects = projects
        self.storageURL = storageURL
    }

    public static func defaultStorageURL() throws -> URL {
        let directory = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("Application Support", isDirectory: true)
            .appendingPathComponent("TaskPlanDashboard", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("tasks").appendingPathExtension("json")
    }

    public static func load(storageURL: URL) throws -> TaskStore {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            return TaskStore(storageURL: storageURL)
        }

        let data = try Data(contentsOf: storageURL)
        let snapshot = try decoder().decode(Snapshot.self, from: data)
        let validatedSnapshot = try validateAndNormalize(snapshot)
        return TaskStore(tasks: validatedSnapshot.tasks, projects: validatedSnapshot.projects, storageURL: storageURL)
    }

    public func save() throws {
        guard let storageURL else { return }

        let directory = storageURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let snapshot = Snapshot(tasks: tasks, projects: projects)
        let data = try Self.encoder().encode(snapshot)
        try data.write(to: storageURL, options: .atomic)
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
        try validateProjectExists(projectId)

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
        let trimmedTitle = task.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { throw TaskStoreError.emptyTaskTitle }
        try validateProjectExists(task.projectId)

        let now = Date()
        let existing = tasks[index]
        var updated = existing
        updated.title = trimmedTitle
        updated.kind = task.kind
        updated.status = task.status
        updated.plannedAt = task.plannedAt
        updated.visitPerson = task.visitPerson
        updated.visitLocation = task.visitLocation
        updated.note = task.note
        updated.projectId = task.projectId
        updated.updatedAt = now
        updated.completedAt = task.status == .done ? existing.completedAt ?? now : nil
        tasks[index] = updated
    }

    public func moveTask(_ taskId: UUID, to status: TaskStatus) throws {
        guard let index = tasks.firstIndex(where: { $0.id == taskId }) else {
            throw TaskStoreError.taskNotFound
        }
        let now = Date()
        let wasDone = tasks[index].status == .done
        let existingCompletedAt = tasks[index].completedAt
        tasks[index].status = status
        tasks[index].updatedAt = now
        tasks[index].completedAt = status == .done ? (wasDone ? existingCompletedAt : nil) ?? now : nil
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

    private func validateProjectExists(_ projectId: UUID?) throws {
        guard let projectId else { return }
        guard projects.contains(where: { $0.id == projectId }) else {
            throw TaskStoreError.projectNotFound
        }
    }

    private static func validateAndNormalize(_ snapshot: Snapshot) throws -> Snapshot {
        for project in snapshot.projects {
            let trimmedName = project.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty else { throw TaskStoreError.emptyProjectName }
        }

        let projectIds = Set(snapshot.projects.map(\.id))
        var normalizedTasks = snapshot.tasks
        for index in normalizedTasks.indices {
            let trimmedTitle = normalizedTasks[index].title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedTitle.isEmpty else { throw TaskStoreError.emptyTaskTitle }

            if let projectId = normalizedTasks[index].projectId, !projectIds.contains(projectId) {
                throw TaskStoreError.projectNotFound
            }

            if normalizedTasks[index].status == .done {
                normalizedTasks[index].completedAt = normalizedTasks[index].completedAt ?? normalizedTasks[index].updatedAt
            } else {
                normalizedTasks[index].completedAt = nil
            }
        }

        return Snapshot(tasks: normalizedTasks, projects: snapshot.projects)
    }

    private nonisolated static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(Self.iso8601WithFractionalSeconds().string(from: date))
        }
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    private nonisolated static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            if let date = Self.iso8601WithFractionalSeconds().date(from: value) {
                return date
            }
            if let date = Self.iso8601WithoutFractionalSeconds().date(from: value) {
                return date
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Expected an ISO-8601 date string."
            )
        }
        return decoder
    }

    private nonisolated static func iso8601WithFractionalSeconds() -> ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }

    private nonisolated static func iso8601WithoutFractionalSeconds() -> ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }
}
