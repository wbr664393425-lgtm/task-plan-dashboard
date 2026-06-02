# Task Plan Dashboard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a white-blue native macOS SwiftUI task board app for personal daily task management, visit tasks, and tracked projects with local folder paths.

**Architecture:** Use a Swift Package so the app can be built and tested with the installed Swift toolchain before a full Xcode project is required. Keep model and store logic in `TaskPlanCore`, SwiftUI views in `TaskPlanDashboard`, and behavior tests in `Tests/TaskPlanCoreTests`.

**Tech Stack:** Swift 6.2, SwiftUI, Foundation, XCTest, local JSON persistence first; SwiftData can replace the persistence layer later if full Xcode/macOS deployment setup is available.

---

## File Structure

- `Package.swift`：SwiftPM package definition, app executable target, core library target, and tests.
- `Sources/TaskPlanCore/TaskModels.swift`：task/project enums and data models.
- `Sources/TaskPlanCore/TaskStore.swift`：in-memory task/project operations and JSON save/load.
- `Sources/TaskPlanDashboard/TaskPlanDashboardApp.swift`：macOS SwiftUI app entry.
- `Sources/TaskPlanDashboard/ContentView.swift`：main window layout with quick entry and three-column board.
- `Sources/TaskPlanDashboard/TaskCardView.swift`：single task card rendering.
- `Sources/TaskPlanDashboard/TaskEditorView.swift`：edit sheet for task fields.
- `Sources/TaskPlanDashboard/ProjectPanelView.swift`：tracked project list and local path controls.
- `Tests/TaskPlanCoreTests/TaskStoreTests.swift`：store behavior tests.
- `changelog.md`：record each implementation milestone.

## Task 1: Create SwiftPM Skeleton

**Files:**
- Create: `Package.swift`
- Create: `Sources/TaskPlanCore/TaskModels.swift`
- Create: `Sources/TaskPlanCore/TaskStore.swift`
- Create: `Sources/TaskPlanDashboard/TaskPlanDashboardApp.swift`
- Create: `Sources/TaskPlanDashboard/ContentView.swift`
- Create: `Tests/TaskPlanCoreTests/TaskStoreTests.swift`
- Modify: `changelog.md`

- [ ] **Step 1: Create package manifest**

Add `Package.swift`:

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TaskPlanDashboard",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "TaskPlanDashboard", targets: ["TaskPlanDashboard"]),
        .library(name: "TaskPlanCore", targets: ["TaskPlanCore"])
    ],
    targets: [
        .target(name: "TaskPlanCore"),
        .executableTarget(
            name: "TaskPlanDashboard",
            dependencies: ["TaskPlanCore"]
        ),
        .testTarget(
            name: "TaskPlanCoreTests",
            dependencies: ["TaskPlanCore"]
        )
    ]
)
```

- [ ] **Step 2: Add minimal core files**

Add `Sources/TaskPlanCore/TaskModels.swift`:

```swift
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
```

Add `Sources/TaskPlanCore/TaskStore.swift`:

```swift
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
```

- [ ] **Step 3: Add minimal app entry**

Add `Sources/TaskPlanDashboard/TaskPlanDashboardApp.swift`:

```swift
import SwiftUI
import TaskPlanCore

@main
struct TaskPlanDashboardApp: App {
    @StateObject private var store = TaskStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
        .windowStyle(.titleBar)
    }
}
```

Add `Sources/TaskPlanDashboard/ContentView.swift`:

```swift
import SwiftUI
import TaskPlanCore

struct ContentView: View {
    @EnvironmentObject private var store: TaskStore

    var body: some View {
        Text("任务看板")
            .frame(minWidth: 980, minHeight: 640)
    }
}
```

- [ ] **Step 4: Add smoke test**

Add `Tests/TaskPlanCoreTests/TaskStoreTests.swift`:

```swift
import XCTest
@testable import TaskPlanCore

@MainActor
final class TaskStoreTests: XCTestCase {
    func testStoreStartsEmpty() {
        let store = TaskStore()

        XCTAssertEqual(store.tasks.count, 0)
        XCTAssertEqual(store.projects.count, 0)
    }
}
```

- [ ] **Step 5: Run build and tests**

Run: `swift test`

Expected: test suite passes with `Executed 1 test`.

- [ ] **Step 6: Update changelog**

Append to `changelog.md`:

```markdown
- Initialized the SwiftPM macOS app skeleton with core models, app entry, and a smoke test.
```

- [ ] **Step 7: Commit**

```bash
git add Package.swift Sources Tests changelog.md
git commit -m "chore: initialize swift app skeleton"
```

## Task 2: Implement Core Task and Project Operations

**Files:**
- Modify: `Sources/TaskPlanCore/TaskStore.swift`
- Modify: `Tests/TaskPlanCoreTests/TaskStoreTests.swift`
- Modify: `changelog.md`

- [ ] **Step 1: Add failing behavior tests**

Replace `Tests/TaskPlanCoreTests/TaskStoreTests.swift` with:

```swift
import XCTest
@testable import TaskPlanCore

@MainActor
final class TaskStoreTests: XCTestCase {
    func testAddTaskCreatesTodoTask() throws {
        let store = TaskStore()

        let task = try store.addTask(title: "整理今天计划", kind: .normal)

        XCTAssertEqual(task.title, "整理今天计划")
        XCTAssertEqual(task.kind, .normal)
        XCTAssertEqual(task.status, .todo)
        XCTAssertEqual(store.tasks.count, 1)
    }

    func testAddTaskRejectsBlankTitle() {
        let store = TaskStore()

        XCTAssertThrowsError(try store.addTask(title: "   ", kind: .normal)) { error in
            XCTAssertEqual(error as? TaskStoreError, .emptyTaskTitle)
        }
    }

    func testMoveTaskToDoneSetsCompletedAt() throws {
        let store = TaskStore()
        let task = try store.addTask(title: "发送日报", kind: .normal)

        try store.moveTask(task.id, to: .done)

        let updated = try XCTUnwrap(store.tasks.first)
        XCTAssertEqual(updated.status, .done)
        XCTAssertNotNil(updated.completedAt)
    }

    func testAddProjectRejectsBlankName() {
        let store = TaskStore()

        XCTAssertThrowsError(try store.addProject(name: "", localPath: "")) { error in
            XCTAssertEqual(error as? TaskStoreError, .emptyProjectName)
        }
    }

    func testDeletingProjectKeepsTaskAndClearsAssociation() throws {
        let store = TaskStore()
        let project = try store.addProject(name: "重点项目", localPath: "/tmp/demo")
        let task = try store.addTask(title: "跟进材料", kind: .normal, projectId: project.id)

        try store.deleteProject(project.id)

        XCTAssertEqual(store.projects.count, 0)
        let updated = try XCTUnwrap(store.tasks.first { $0.id == task.id })
        XCTAssertNil(updated.projectId)
    }
}
```

- [ ] **Step 2: Run tests to verify failure**

Run: `swift test`

Expected: failures for missing `TaskStoreError`, `addTask`, `moveTask`, `addProject`, and `deleteProject`.

- [ ] **Step 3: Implement store operations**

Replace `Sources/TaskPlanCore/TaskStore.swift` with:

```swift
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
```

- [ ] **Step 4: Run tests**

Run: `swift test`

Expected: all tests pass.

- [ ] **Step 5: Update changelog**

Append:

```markdown
- Added validated task and project store operations for creating, editing, moving, and deleting records.
```

- [ ] **Step 6: Commit**

```bash
git add Sources/TaskPlanCore Tests/TaskPlanCoreTests changelog.md
git commit -m "feat: add task and project store operations"
```

## Task 3: Add Local JSON Persistence

**Files:**
- Modify: `Sources/TaskPlanCore/TaskStore.swift`
- Modify: `Tests/TaskPlanCoreTests/TaskStoreTests.swift`
- Modify: `changelog.md`

- [ ] **Step 1: Add failing persistence test**

Append to `TaskStoreTests`:

```swift
    func testSaveAndLoadRoundTrip() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let store = TaskStore(storageURL: fileURL)
        let project = try store.addProject(name: "客户系统", localPath: "/tmp/customer")
        _ = try store.addTask(title: "走访客户", kind: .visit, visitPerson: "王经理", visitLocation: "A座", projectId: project.id)
        try store.save()

        let reloaded = try TaskStore.load(storageURL: fileURL)

        XCTAssertEqual(reloaded.projects.count, 1)
        XCTAssertEqual(reloaded.tasks.count, 1)
        XCTAssertEqual(reloaded.tasks.first?.kind, .visit)
        XCTAssertEqual(reloaded.tasks.first?.visitPerson, "王经理")
        XCTAssertEqual(reloaded.tasks.first?.projectId, project.id)
    }
```

- [ ] **Step 2: Run tests to verify failure**

Run: `swift test`

Expected: failures for missing `storageURL`, `save`, and `load`.

- [ ] **Step 3: Implement JSON persistence**

Add this private state and methods inside `TaskStore`:

```swift
    private let storageURL: URL?

    private struct Snapshot: Codable {
        var tasks: [BoardTask]
        var projects: [TrackedProject]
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
        let baseURL = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directoryURL = baseURL.appendingPathComponent("TaskPlanDashboard", isDirectory: true)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        return directoryURL.appendingPathComponent("tasks.json")
    }

    public static func load(storageURL: URL) throws -> TaskStore {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            return TaskStore(storageURL: storageURL)
        }
        let data = try Data(contentsOf: storageURL)
        let snapshot = try JSONDecoder.taskPlan.decode(Snapshot.self, from: data)
        return TaskStore(tasks: snapshot.tasks, projects: snapshot.projects, storageURL: storageURL)
    }

    public func save() throws {
        guard let storageURL else { return }
        let directoryURL = storageURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let snapshot = Snapshot(tasks: tasks, projects: projects)
        let data = try JSONEncoder.taskPlan.encode(snapshot)
        try data.write(to: storageURL, options: [.atomic])
    }
```

Add these helpers below `TaskStore`:

```swift
private extension JSONEncoder {
    static var taskPlan: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

private extension JSONDecoder {
    static var taskPlan: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
```

Remove the earlier duplicate `public init(tasks:projects:)` before running tests.

- [ ] **Step 4: Run tests**

Run: `swift test`

Expected: all tests pass.

- [ ] **Step 5: Update changelog**

Append:

```markdown
- Added local JSON persistence for tasks and tracked projects.
```

- [ ] **Step 6: Commit**

```bash
git add Sources/TaskPlanCore/TaskStore.swift Tests/TaskPlanCoreTests/TaskStoreTests.swift changelog.md
git commit -m "feat: persist task board data locally"
```

## Task 4: Build White-Blue Main Board UI

**Files:**
- Modify: `Sources/TaskPlanDashboard/TaskPlanDashboardApp.swift`
- Modify: `Sources/TaskPlanDashboard/ContentView.swift`
- Create: `Sources/TaskPlanDashboard/TaskCardView.swift`
- Modify: `changelog.md`

- [ ] **Step 1: Load persisted store in app entry**

Replace `TaskPlanDashboardApp.swift` with:

```swift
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
```

- [ ] **Step 2: Add task card view**

Add `Sources/TaskPlanDashboard/TaskCardView.swift`:

```swift
import SwiftUI
import TaskPlanCore

struct TaskCardView: View {
    let task: BoardTask
    let projectName: String?

    private var timeText: String? {
        guard let plannedAt = task.plannedAt else { return nil }
        return plannedAt.formatted(date: .omitted, time: .shortened)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(task.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                Spacer()
                Text(task.kind.displayName)
                    .font(.system(size: 11, weight: .medium))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .foregroundStyle(task.kind == .visit ? Color.blue : Color.secondary)
                    .background(task.kind == .visit ? Color.blue.opacity(0.10) : Color.gray.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            VStack(alignment: .leading, spacing: 4) {
                if let timeText {
                    Label(timeText, systemImage: "clock")
                }
                if task.kind == .visit {
                    if !task.visitPerson.isEmpty {
                        Label(task.visitPerson, systemImage: "person")
                    }
                    if !task.visitLocation.isEmpty {
                        Label(task.visitLocation, systemImage: "mappin.and.ellipse")
                    }
                }
                if let projectName {
                    Label(projectName, systemImage: "folder")
                }
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            .labelStyle(.titleAndIcon)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.blue.opacity(0.10))
        )
        .shadow(color: Color.black.opacity(0.04), radius: 5, x: 0, y: 2)
    }
}
```

- [ ] **Step 3: Build board layout and quick entry**

Replace `ContentView.swift` with:

```swift
import SwiftUI
import TaskPlanCore

struct ContentView: View {
    @EnvironmentObject private var store: TaskStore

    @State private var title = ""
    @State private var kind: TaskKind = .normal
    @State private var plannedAt = Date()
    @State private var usesPlannedTime = false
    @State private var visitPerson = ""
    @State private var visitLocation = ""
    @State private var note = ""
    @State private var selectedProjectId: UUID?
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            header
            quickEntry
            board
        }
        .frame(minWidth: 980, minHeight: 640)
        .background(Color(red: 0.965, green: 0.980, blue: 1.0))
        .alert("保存失败", isPresented: .constant(errorMessage != nil)) {
            Button("知道了") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("今日任务")
                    .font(.system(size: 24, weight: .bold))
                Text(Date().formatted(date: .abbreviated, time: .omitted))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 22)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }

    private var quickEntry: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                TextField("任务标题", text: $title)
                    .textFieldStyle(.roundedBorder)
                Picker("类型", selection: $kind) {
                    ForEach(TaskKind.allCases) { kind in
                        Text(kind.displayName).tag(kind)
                    }
                }
                .frame(width: 120)
                Toggle("计划时间", isOn: $usesPlannedTime)
                    .toggleStyle(.checkbox)
                if usesPlannedTime {
                    DatePicker("", selection: $plannedAt, displayedComponents: [.date, .hourAndMinute])
                        .labelsHidden()
                        .frame(width: 190)
                }
                Button("添加") {
                    addTask()
                }
                .keyboardShortcut(.return, modifiers: [.command])
                .buttonStyle(.borderedProminent)
            }

            if kind == .visit {
                HStack(spacing: 10) {
                    TextField("走访对象", text: $visitPerson)
                        .textFieldStyle(.roundedBorder)
                    TextField("走访地点", text: $visitLocation)
                        .textFieldStyle(.roundedBorder)
                }
            }

            HStack(spacing: 10) {
                Picker("关联项目", selection: $selectedProjectId) {
                    Text("不关联项目").tag(Optional<UUID>.none)
                    ForEach(store.projects) { project in
                        Text(project.name).tag(Optional(project.id))
                    }
                }
                TextField("备注", text: $note)
                    .textFieldStyle(.roundedBorder)
            }
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.blue.opacity(0.14)))
        .padding(.horizontal, 22)
        .padding(.bottom, 16)
    }

    private var board: some View {
        HStack(alignment: .top, spacing: 14) {
            ForEach(TaskStatus.allCases) { status in
                boardColumn(status)
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 22)
    }

    private func boardColumn(_ status: TaskStatus) -> some View {
        let tasks = store.tasks(in: status)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(status.displayName)
                    .font(.system(size: 15, weight: .bold))
                Spacer()
                Text("\(tasks.count)")
                    .foregroundStyle(.secondary)
            }

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(tasks) { task in
                        TaskCardView(task: task, projectName: store.projectName(for: task.projectId))
                            .contextMenu {
                                Button("移到待办") { move(task, to: .todo) }
                                Button("移到进行中") { move(task, to: .inProgress) }
                                Button("标记完成") { move(task, to: .done) }
                                Divider()
                                Button("删除", role: .destructive) { delete(task) }
                            }
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(red: 0.925, green: 0.955, blue: 0.995))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.blue.opacity(0.10)))
    }

    private func addTask() {
        do {
            _ = try store.addTask(
                title: title,
                kind: kind,
                plannedAt: usesPlannedTime ? plannedAt : nil,
                visitPerson: visitPerson,
                visitLocation: visitLocation,
                note: note,
                projectId: selectedProjectId
            )
            try store.save()
            title = ""
            kind = .normal
            usesPlannedTime = false
            visitPerson = ""
            visitLocation = ""
            note = ""
            selectedProjectId = nil
        } catch {
            errorMessage = "请检查任务标题是否为空。"
        }
    }

    private func move(_ task: BoardTask, to status: TaskStatus) {
        do {
            try store.moveTask(task.id, to: status)
            try store.save()
        } catch {
            errorMessage = "任务状态更新失败。"
        }
    }

    private func delete(_ task: BoardTask) {
        do {
            try store.deleteTask(task.id)
            try store.save()
        } catch {
            errorMessage = "任务删除失败。"
        }
    }
}
```

- [ ] **Step 4: Run build**

Run: `swift build`

Expected: build succeeds and produces the executable target.

- [ ] **Step 5: Update changelog**

Append:

```markdown
- Built the white-blue main task board UI with quick entry, task cards, and context-menu status actions.
```

- [ ] **Step 6: Commit**

```bash
git add Sources/TaskPlanDashboard changelog.md
git commit -m "feat: build main task board interface"
```

## Task 5: Add Project Panel and Finder Path Opening

**Files:**
- Modify: `Sources/TaskPlanDashboard/ContentView.swift`
- Create: `Sources/TaskPlanDashboard/ProjectPanelView.swift`
- Modify: `changelog.md`

- [ ] **Step 1: Add project panel view**

Add `Sources/TaskPlanDashboard/ProjectPanelView.swift`:

```swift
import SwiftUI
import AppKit
import TaskPlanCore

struct ProjectPanelView: View {
    @EnvironmentObject private var store: TaskStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var localPath = ""
    @State private var note = ""
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("在跟项目")
                    .font(.system(size: 22, weight: .bold))
                Spacer()
                Button("关闭") { dismiss() }
            }

            VStack(spacing: 10) {
                TextField("项目名称", text: $name)
                    .textFieldStyle(.roundedBorder)
                HStack {
                    TextField("本地路径", text: $localPath)
                        .textFieldStyle(.roundedBorder)
                    Button("选择") { choosePath() }
                }
                TextField("备注", text: $note)
                    .textFieldStyle(.roundedBorder)
                HStack {
                    Spacer()
                    Button("添加项目") { addProject() }
                        .buttonStyle(.borderedProminent)
                }
            }
            .padding(12)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.blue.opacity(0.14)))

            List {
                ForEach(store.projects) { project in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(project.name)
                                .font(.system(size: 14, weight: .semibold))
                            Spacer()
                            Button("打开路径") { open(project) }
                            Button("删除", role: .destructive) { delete(project) }
                        }
                        if !project.localPath.isEmpty {
                            Text(project.localPath)
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        if !project.note.isEmpty {
                            Text(project.note)
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                    .padding(.vertical, 5)
                }
            }
        }
        .padding(18)
        .frame(width: 620, height: 520)
        .background(Color(red: 0.965, green: 0.980, blue: 1.0))
        .alert("项目操作失败", isPresented: .constant(errorMessage != nil)) {
            Button("知道了") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func choosePath() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK {
            localPath = panel.url?.path ?? ""
        }
    }

    private func addProject() {
        do {
            _ = try store.addProject(name: name, localPath: localPath, note: note)
            try store.save()
            name = ""
            localPath = ""
            note = ""
        } catch {
            errorMessage = "请输入项目名称。"
        }
    }

    private func open(_ project: TrackedProject) {
        guard !project.localPath.isEmpty, FileManager.default.fileExists(atPath: project.localPath) else {
            errorMessage = "本地路径不存在，请重新选择。"
            return
        }
        NSWorkspace.shared.open(URL(fileURLWithPath: project.localPath))
    }

    private func delete(_ project: TrackedProject) {
        do {
            try store.deleteProject(project.id)
            try store.save()
        } catch {
            errorMessage = "项目删除失败。"
        }
    }
}
```

- [ ] **Step 2: Add project button and sheet to main view**

In `ContentView`, add state:

```swift
@State private var isProjectPanelPresented = false
```

In `header`, add this button before `Spacer()` or after it:

```swift
Button {
    isProjectPanelPresented = true
} label: {
    Label("项目", systemImage: "folder")
}
```

Add this modifier to the root `VStack` chain:

```swift
.sheet(isPresented: $isProjectPanelPresented) {
    ProjectPanelView()
        .environmentObject(store)
}
```

- [ ] **Step 3: Run build and tests**

Run: `swift test && swift build`

Expected: tests and build both pass.

- [ ] **Step 4: Update changelog**

Append:

```markdown
- Added the tracked project panel with local folder selection, Finder opening, and task association support.
```

- [ ] **Step 5: Commit**

```bash
git add Sources/TaskPlanDashboard changelog.md
git commit -m "feat: add tracked project panel"
```

## Task 6: Add Task Editing Sheet and Drag Status Changes

**Files:**
- Modify: `Sources/TaskPlanDashboard/ContentView.swift`
- Create: `Sources/TaskPlanDashboard/TaskEditorView.swift`
- Modify: `changelog.md`

- [ ] **Step 1: Add task editor view**

Add `Sources/TaskPlanDashboard/TaskEditorView.swift`:

```swift
import SwiftUI
import TaskPlanCore

struct TaskEditorView: View {
    @EnvironmentObject private var store: TaskStore
    @Environment(\.dismiss) private var dismiss

    @State private var task: BoardTask
    @State private var usesPlannedTime: Bool
    @State private var errorMessage: String?

    init(task: BoardTask) {
        _task = State(initialValue: task)
        _usesPlannedTime = State(initialValue: task.plannedAt != nil)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("编辑任务")
                .font(.system(size: 22, weight: .bold))

            TextField("任务标题", text: $task.title)
                .textFieldStyle(.roundedBorder)

            Picker("任务类型", selection: $task.kind) {
                ForEach(TaskKind.allCases) { kind in
                    Text(kind.displayName).tag(kind)
                }
            }

            Picker("任务状态", selection: $task.status) {
                ForEach(TaskStatus.allCases) { status in
                    Text(status.displayName).tag(status)
                }
            }

            Toggle("计划时间", isOn: $usesPlannedTime)
                .toggleStyle(.checkbox)

            if usesPlannedTime {
                DatePicker("时间", selection: Binding(
                    get: { task.plannedAt ?? Date() },
                    set: { task.plannedAt = $0 }
                ), displayedComponents: [.date, .hourAndMinute])
            }

            if task.kind == .visit {
                TextField("走访对象", text: $task.visitPerson)
                    .textFieldStyle(.roundedBorder)
                TextField("走访地点", text: $task.visitLocation)
                    .textFieldStyle(.roundedBorder)
            }

            Picker("关联项目", selection: $task.projectId) {
                Text("不关联项目").tag(Optional<UUID>.none)
                ForEach(store.projects) { project in
                    Text(project.name).tag(Optional(project.id))
                }
            }

            TextField("备注", text: $task.note, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(3...5)

            HStack {
                Button("取消") { dismiss() }
                Spacer()
                Button("保存") { save() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(18)
        .frame(width: 520)
        .alert("保存失败", isPresented: .constant(errorMessage != nil)) {
            Button("知道了") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func save() {
        do {
            if !usesPlannedTime {
                task.plannedAt = nil
            }
            if task.status == .done, task.completedAt == nil {
                task.completedAt = Date()
            }
            if task.status != .done {
                task.completedAt = nil
            }
            try store.updateTask(task)
            try store.save()
            dismiss()
        } catch {
            errorMessage = "请检查任务标题是否为空。"
        }
    }
}
```

- [ ] **Step 2: Wire editor and drag/drop**

In `ContentView`, add:

```swift
@State private var editingTask: BoardTask?
```

Add this modifier to each `TaskCardView`:

```swift
.onTapGesture(count: 2) {
    editingTask = task
}
.draggable(task.id.uuidString)
```

Add this modifier to each board column container:

```swift
.dropDestination(for: String.self) { ids, _ in
    guard let idString = ids.first, let taskId = UUID(uuidString: idString) else { return false }
    moveTaskById(taskId, to: status)
    return true
}
```

Add this sheet modifier to the root `VStack` chain:

```swift
.sheet(item: $editingTask) { task in
    TaskEditorView(task: task)
        .environmentObject(store)
}
```

Add helper:

```swift
private func moveTaskById(_ taskId: UUID, to status: TaskStatus) {
    do {
        try store.moveTask(taskId, to: status)
        try store.save()
    } catch {
        errorMessage = "任务状态更新失败。"
    }
}
```

- [ ] **Step 3: Run build and tests**

Run: `swift test && swift build`

Expected: tests and build both pass.

- [ ] **Step 4: Update changelog**

Append:

```markdown
- Added task editing and drag-and-drop status changes across board columns.
```

- [ ] **Step 5: Commit**

```bash
git add Sources/TaskPlanDashboard changelog.md
git commit -m "feat: add task editing and drag status changes"
```

## Task 7: Final Verification and Documentation

**Files:**
- Modify: `changelog.md`
- Optional create: `README.md`

- [ ] **Step 1: Add README**

Add `README.md`:

```markdown
# Task Plan Dashboard

Personal native macOS task board app for daily tasks, visit tasks, and tracked projects.

## Features

- White-blue SwiftUI interface.
- Kanban columns: 待办, 进行中, 已完成.
- Quick task entry.
- Normal and visit task types.
- Tracked projects with local folder paths.
- Local JSON persistence.

## Development

Run tests:

```bash
swift test
```

Build:

```bash
swift build
```
```

- [ ] **Step 2: Run final verification**

Run:

```bash
swift test
swift build
git status --short
```

Expected:

- `swift test` passes.
- `swift build` passes.
- `git status --short` shows only `README.md` and `changelog.md` before the final commit.

- [ ] **Step 3: Update changelog**

Append:

```markdown
- Added README documentation and completed final build/test verification.
```

- [ ] **Step 4: Commit**

```bash
git add README.md changelog.md
git commit -m "docs: add development readme"
```

## Self-Review

- Spec coverage: the plan covers native SwiftUI app setup, white-blue UI, task board columns, ordinary/visit tasks, quick entry, tracked projects, local paths, local persistence, editing, delete behavior, and validation.
- Scope control: the plan keeps server, database, cloud sync, calendar, and reminders out of first version.
- Type consistency: models use `BoardTask`, `TaskKind`, `TaskStatus`, `TrackedProject`, and `TaskStore` consistently across tests and UI tasks.
- Known environment constraint: full `xcodebuild` is unavailable because the active developer directory is Command Line Tools, so verification uses `swift test` and `swift build`.
