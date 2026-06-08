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

public enum TaskPriority: String, CaseIterable, Codable, Identifiable, Sendable {
    case high
    case medium
    case low

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .high: "高"
        case .medium: "中"
        case .low: "低"
        }
    }

    public var sortWeight: Int {
        switch self {
        case .high: 0
        case .medium: 1
        case .low: 2
        }
    }
}

public enum TaskRepeatRule: String, CaseIterable, Codable, Identifiable, Sendable {
    case none
    case weekly
    case monthly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: "不重复"
        case .weekly: "每周"
        case .monthly: "每月"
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
    public var priority: TaskPriority
    public var repeatRule: TaskRepeatRule
    public var plannedAt: Date?
    public var visitPerson: String
    public var visitLocation: String
    public var note: String
    public var projectId: UUID?
    public var sortIndex: Int
    public var createdAt: Date
    public var updatedAt: Date
    public var completedAt: Date?

    public init(
        id: UUID = UUID(),
        title: String,
        kind: TaskKind = .normal,
        status: TaskStatus = .todo,
        priority: TaskPriority = .medium,
        repeatRule: TaskRepeatRule = .none,
        plannedAt: Date? = nil,
        visitPerson: String = "",
        visitLocation: String = "",
        note: String = "",
        projectId: UUID? = nil,
        sortIndex: Int = 0,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.status = status
        self.priority = priority
        self.repeatRule = repeatRule
        self.plannedAt = plannedAt
        self.visitPerson = visitPerson
        self.visitLocation = visitLocation
        self.note = note
        self.projectId = projectId
        self.sortIndex = sortIndex
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.completedAt = completedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        kind = try container.decode(TaskKind.self, forKey: .kind)
        status = try container.decode(TaskStatus.self, forKey: .status)
        priority = try container.decodeIfPresent(TaskPriority.self, forKey: .priority) ?? .medium
        repeatRule = try container.decodeIfPresent(TaskRepeatRule.self, forKey: .repeatRule) ?? .none
        plannedAt = try container.decodeIfPresent(Date.self, forKey: .plannedAt)
        visitPerson = try container.decode(String.self, forKey: .visitPerson)
        visitLocation = try container.decode(String.self, forKey: .visitLocation)
        note = try container.decode(String.self, forKey: .note)
        projectId = try container.decodeIfPresent(UUID.self, forKey: .projectId)
        sortIndex = try container.decodeIfPresent(Int.self, forKey: .sortIndex) ?? 0
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        completedAt = try container.decodeIfPresent(Date.self, forKey: .completedAt)
    }
}
