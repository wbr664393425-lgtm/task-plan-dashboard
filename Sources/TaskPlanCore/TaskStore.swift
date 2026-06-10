import Foundation

public enum TaskStoreError: Error, Equatable, Sendable {
    case emptyTaskTitle
    case emptyProjectName
    case taskNotFound
    case projectNotFound
    case persistenceUnavailable
}

@MainActor
public final class TaskStore: ObservableObject {
    @Published public private(set) var tasks: [BoardTask]
    @Published public private(set) var projects: [TrackedProject]
    public let persistenceWarning: String?
    private let storageURL: URL?

    public var hasPersistentStorage: Bool {
        storageURL != nil
    }

    private struct Snapshot: Codable {
        let tasks: [BoardTask]
        let projects: [TrackedProject]
    }

    public convenience init(storageURL: URL) {
        self.init(tasks: [], projects: [], storageURL: storageURL)
    }

    public init(
        tasks: [BoardTask] = [],
        projects: [TrackedProject] = [],
        storageURL: URL? = nil,
        persistenceWarning: String? = nil
    ) {
        self.tasks = tasks
        self.projects = projects
        self.storageURL = storageURL
        self.persistenceWarning = persistenceWarning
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

    public static func makePersistent(
        defaultURL: @MainActor () throws -> URL = defaultStorageURL,
        load: @MainActor (URL) throws -> TaskStore = load(storageURL:)
    ) -> TaskStore {
        do {
            let storageURL = try defaultURL()
            do {
                return try load(storageURL)
            } catch {
                return TaskStore(persistenceWarning: loadFailureWarning(error))
            }
        } catch {
            return TaskStore(persistenceWarning: defaultStorageUnavailableWarning(error))
        }
    }

    public func save() throws {
        guard let storageURL else { throw TaskStoreError.persistenceUnavailable }

        let directory = storageURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let snapshot = Snapshot(tasks: tasks, projects: projects)
        let data = try Self.encoder().encode(snapshot)
        try data.write(to: storageURL, options: .atomic)
    }

    public func performAndSave(_ mutation: () throws -> Void) throws {
        let previousTasks = tasks
        let previousProjects = projects

        do {
            try mutation()
            try save()
        } catch {
            tasks = previousTasks
            projects = previousProjects
            throw error
        }
    }

    @discardableResult
    public func addTask(
        title: String,
        kind: TaskKind,
        priority: TaskPriority = .medium,
        repeatRule: TaskRepeatRule = .none,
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
        let nextIndex = (tasks.filter { $0.status == .todo }.map(\.sortIndex).max() ?? -1) + 1
        let task = BoardTask(
            title: trimmedTitle,
            kind: kind,
            priority: priority,
            repeatRule: repeatRule,
            plannedAt: plannedAt,
            visitPerson: visitPerson,
            visitLocation: visitLocation,
            note: note,
            projectId: projectId,
            sortIndex: nextIndex,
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
        updated.priority = task.priority
        updated.repeatRule = task.repeatRule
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
        guard tasks[index].status != status else { return }
        let now = Date()
        let wasDone = tasks[index].status == .done
        let existingCompletedAt = tasks[index].completedAt
        let nextIndex = (tasks.filter { $0.status == status }.map(\.sortIndex).max() ?? -1) + 1
        tasks[index].status = status
        tasks[index].sortIndex = nextIndex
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
                if lhs.sortIndex != rhs.sortIndex {
                    return lhs.sortIndex < rhs.sortIndex
                }
                if lhs.priority.sortWeight != rhs.priority.sortWeight {
                    return lhs.priority.sortWeight < rhs.priority.sortWeight
                }
                return lhs.createdAt > rhs.createdAt
            }
    }

    public func reorderTask(_ taskId: UUID, toIndex targetIndex: Int, in status: TaskStatus) throws {
        guard tasks.contains(where: { $0.id == taskId }) else {
            throw TaskStoreError.taskNotFound
        }
        var columnTasks = tasks(in: status)
        guard let fromIndex = columnTasks.firstIndex(where: { $0.id == taskId }) else {
            throw TaskStoreError.taskNotFound
        }
        let task = columnTasks.remove(at: fromIndex)
        let clampedTarget = min(targetIndex, columnTasks.count)
        columnTasks.insert(task, at: clampedTarget)

        for (newSortIndex, columnTask) in columnTasks.enumerated() {
            if let globalIndex = tasks.firstIndex(where: { $0.id == columnTask.id }) {
                tasks[globalIndex].sortIndex = newSortIndex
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

    static let loadFailureWarningPrefix = "本地数据加载失败，当前为临时内存模式。为避免覆盖原数据，本次修改不会写入原数据文件。"
    static let defaultStorageUnavailableWarningPrefix = "本地存储路径不可用，当前为临时内存模式。修改无法持久保存。"

    private static func loadFailureWarning(_ error: any Error) -> String {
        "\(loadFailureWarningPrefix)\n原因：\(error.localizedDescription)"
    }

    private static func defaultStorageUnavailableWarning(_ error: any Error) -> String {
        "\(defaultStorageUnavailableWarningPrefix)\n原因：\(error.localizedDescription)"
    }

    private nonisolated static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(Self.encodeISO8601UTC(date))
        }
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    private nonisolated static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            if let date = Self.decodeISO8601UTC(value) {
                return date
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Expected an ISO-8601 date string."
            )
        }
        return decoder
    }

    private nonisolated static func encodeISO8601UTC(_ date: Date) -> String {
        var wholeSeconds = floor(date.timeIntervalSince1970)
        var nanoseconds = Int(((date.timeIntervalSince1970 - wholeSeconds) * 1_000_000_000).rounded())
        if nanoseconds == 1_000_000_000 {
            wholeSeconds += 1
            nanoseconds = 0
        }

        let wholeDate = Date(timeIntervalSince1970: wholeSeconds)
        let components = utcGregorianCalendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: wholeDate
        )
        let base = String(
            format: "%04d-%02d-%02dT%02d:%02d:%02d",
            components.year ?? 0,
            components.month ?? 0,
            components.day ?? 0,
            components.hour ?? 0,
            components.minute ?? 0,
            components.second ?? 0
        )

        guard nanoseconds > 0 else { return "\(base)Z" }

        var fractional = String(format: "%09d", nanoseconds)
        while fractional.last == "0" {
            fractional.removeLast()
        }
        return "\(base).\(fractional)Z"
    }

    private nonisolated static func decodeISO8601UTC(_ value: String) -> Date? {
        guard value.count >= 20,
              value[value.index(value.startIndex, offsetBy: 4)] == "-",
              value[value.index(value.startIndex, offsetBy: 7)] == "-",
              value[value.index(value.startIndex, offsetBy: 10)] == "T",
              value[value.index(value.startIndex, offsetBy: 13)] == ":",
              value[value.index(value.startIndex, offsetBy: 16)] == ":",
              value.last == "Z"
        else {
            return nil
        }

        let timestamp = String(value.dropLast())
        let dateTimeParts = timestamp.split(separator: "T", omittingEmptySubsequences: false)
        guard dateTimeParts.count == 2 else { return nil }

        let dateParts = dateTimeParts[0].split(separator: "-", omittingEmptySubsequences: false)
        guard dateParts.count == 3,
              let year = Int(dateParts[0]),
              let month = Int(dateParts[1]),
              let day = Int(dateParts[2])
        else {
            return nil
        }

        let secondParts = dateTimeParts[1].split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        guard secondParts.count <= 2 else { return nil }

        let timeParts = secondParts[0].split(separator: ":", omittingEmptySubsequences: false)
        guard timeParts.count == 3,
              let hour = Int(timeParts[0]),
              let minute = Int(timeParts[1]),
              let second = Int(timeParts[2])
        else {
            return nil
        }

        var fractionalSeconds = 0.0
        if secondParts.count == 2 {
            let fractional = secondParts[1]
            guard (1...9).contains(fractional.count),
                  fractional.unicodeScalars.allSatisfy({ ("0"..."9").contains($0) }),
                  let parsedFraction = Double("0.\(fractional)")
            else {
                return nil
            }
            fractionalSeconds = parsedFraction
        }

        var components = DateComponents()
        components.calendar = utcGregorianCalendar
        components.timeZone = TimeZone(secondsFromGMT: 0)
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        components.second = second

        guard let baseDate = utcGregorianCalendar.date(from: components) else {
            return nil
        }
        let resolved = utcGregorianCalendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: baseDate
        )
        guard resolved.year == year,
              resolved.month == month,
              resolved.day == day,
              resolved.hour == hour,
              resolved.minute == minute,
              resolved.second == second
        else {
            return nil
        }
        return baseDate.addingTimeInterval(fractionalSeconds)
    }

    private nonisolated static var utcGregorianCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }
}
