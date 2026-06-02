import Foundation

public enum TaskStatus: String, CaseIterable, Codable, Identifiable, Sendable {
    case todo
    case inProgress
    case done

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .todo: "待办"
        case .inProgress: "进行中"
        case .done: "已完成"
        }
    }
}

public enum TaskKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case normal
    case visit

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .normal: "普通"
        case .visit: "走访"
        }
    }
}

public struct TrackedProject: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var localPath: String
    public var note: String
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        localPath: String = "",
        note: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.localPath = localPath
        self.note = note
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct BoardTask: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var title: String
    public var kind: TaskKind
    public var status: TaskStatus
    public var plannedAt: Date?
    public var visitPerson: String
    public var visitLocation: String
    public var note: String
    public var projectId: UUID?
    public var createdAt: Date
    public var updatedAt: Date
    public var completedAt: Date?

    public init(
        id: UUID = UUID(),
        title: String,
        kind: TaskKind = .normal,
        status: TaskStatus = .todo,
        plannedAt: Date? = nil,
        visitPerson: String = "",
        visitLocation: String = "",
        note: String = "",
        projectId: UUID? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.status = status
        self.plannedAt = plannedAt
        self.visitPerson = visitPerson
        self.visitLocation = visitLocation
        self.note = note
        self.projectId = projectId
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.completedAt = completedAt
    }
}
