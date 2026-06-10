import Foundation
import XCTest
@testable import TaskPlanCore

@MainActor
final class TaskStoreCoverageTests: XCTestCase {
    // MARK: - deleteTask

    func testDeleteTaskRemovesTask() throws {
        let store = TaskStore()
        let keep = try store.addTask(title: "保留", kind: .normal)
        let remove = try store.addTask(title: "删除", kind: .normal)

        try store.deleteTask(remove.id)

        XCTAssertEqual(store.tasks.map(\.id), [keep.id])
    }

    func testDeleteTaskRejectsUnknownId() {
        let store = TaskStore()

        XCTAssertThrowsError(try store.deleteTask(UUID())) { error in
            XCTAssertEqual(error as? TaskStoreError, .taskNotFound)
        }
    }

    // MARK: - updateTask / moveTask not found

    func testUpdateTaskRejectsUnknownId() {
        let store = TaskStore()
        let ghost = BoardTask(title: "幽灵任务")

        XCTAssertThrowsError(try store.updateTask(ghost)) { error in
            XCTAssertEqual(error as? TaskStoreError, .taskNotFound)
        }
    }

    func testMoveTaskRejectsUnknownId() {
        let store = TaskStore()

        XCTAssertThrowsError(try store.moveTask(UUID(), to: .done)) { error in
            XCTAssertEqual(error as? TaskStoreError, .taskNotFound)
        }
    }

    // MARK: - updateProject

    func testUpdateProjectChangesFieldsAndTrimsName() throws {
        let store = TaskStore()
        let project = try store.addProject(name: "原始", localPath: "/tmp/a")
        var edited = project
        edited.name = "  更新后  "
        edited.localPath = "/tmp/b"
        edited.note = "备注"

        try store.updateProject(edited)

        let updated = try XCTUnwrap(store.projects.first { $0.id == project.id })
        XCTAssertEqual(updated.name, "更新后")
        XCTAssertEqual(updated.localPath, "/tmp/b")
        XCTAssertEqual(updated.note, "备注")
    }

    func testUpdateProjectRejectsUnknownId() {
        let store = TaskStore()
        let ghost = TrackedProject(name: "幽灵项目")

        XCTAssertThrowsError(try store.updateProject(ghost)) { error in
            XCTAssertEqual(error as? TaskStoreError, .projectNotFound)
        }
    }

    func testUpdateProjectRejectsBlankName() throws {
        let store = TaskStore()
        let project = try store.addProject(name: "有效", localPath: "/tmp/a")
        var edited = project
        edited.name = "   "

        XCTAssertThrowsError(try store.updateProject(edited)) { error in
            XCTAssertEqual(error as? TaskStoreError, .emptyProjectName)
        }
    }

    func testDeleteProjectRejectsUnknownId() {
        let store = TaskStore()

        XCTAssertThrowsError(try store.deleteProject(UUID())) { error in
            XCTAssertEqual(error as? TaskStoreError, .projectNotFound)
        }
    }

    // MARK: - tasks(in:) sorting

    func testTasksInStatusSortsBySortIndexAscending() {
        let first = BoardTask(title: "首", sortIndex: 0)
        let second = BoardTask(title: "次", sortIndex: 1)
        let third = BoardTask(title: "末", sortIndex: 2)
        // Provide them out of order to ensure sorting (not insertion order) is what's checked.
        let store = TaskStore(tasks: [third, first, second])

        let ordered = store.tasks(in: .todo)

        XCTAssertEqual(ordered.map(\.id), [first.id, second.id, third.id])
    }

    func testTasksInStatusPriorityTieBreakerWhenSortIndexEqual() {
        let now = Date()
        let high = BoardTask(title: "高", priority: .high, sortIndex: 0, createdAt: now)
        let medium = BoardTask(title: "中", priority: .medium, sortIndex: 0, createdAt: now)
        let low = BoardTask(title: "低", priority: .low, sortIndex: 0, createdAt: now)
        let store = TaskStore(tasks: [low, medium, high])

        let ordered = store.tasks(in: .todo)

        XCTAssertEqual(ordered.map(\.id), [high.id, medium.id, low.id])
    }

    func testTasksInStatusCreatedAtTieBreakerWhenSortIndexAndPriorityEqual() {
        let older = BoardTask(
            title: "较早",
            priority: .medium,
            sortIndex: 0,
            createdAt: Date(timeIntervalSince1970: 100)
        )
        let newer = BoardTask(
            title: "较新",
            priority: .medium,
            sortIndex: 0,
            createdAt: Date(timeIntervalSince1970: 200)
        )
        let store = TaskStore(tasks: [older, newer])

        let ordered = store.tasks(in: .todo)

        // Newer createdAt sorts first.
        XCTAssertEqual(ordered.map(\.id), [newer.id, older.id])
    }

    func testTasksInStatusFiltersByStatus() {
        let todo = BoardTask(title: "待办", status: .todo)
        let done = BoardTask(title: "完成", status: .done)
        let store = TaskStore(tasks: [todo, done])

        XCTAssertEqual(store.tasks(in: .todo).map(\.id), [todo.id])
        XCTAssertEqual(store.tasks(in: .done).map(\.id), [done.id])
        XCTAssertTrue(store.tasks(in: .inProgress).isEmpty)
    }

    // MARK: - addTask / moveTask sortIndex

    func testAddTaskAssignsIncreasingSortIndexInTodoColumn() throws {
        let store = TaskStore()
        let first = try store.addTask(title: "第一", kind: .normal)
        let second = try store.addTask(title: "第二", kind: .normal)
        let third = try store.addTask(title: "第三", kind: .normal)

        let indexFor = { (id: UUID) in store.tasks.first { $0.id == id }?.sortIndex }
        XCTAssertEqual(indexFor(first.id), 0)
        XCTAssertEqual(indexFor(second.id), 1)
        XCTAssertEqual(indexFor(third.id), 2)
    }

    func testMoveTaskAppendsToEndOfTargetColumn() throws {
        let store = TaskStore()
        let a = try store.addTask(title: "A", kind: .normal)
        let b = try store.addTask(title: "B", kind: .normal)

        try store.moveTask(a.id, to: .inProgress)
        try store.moveTask(b.id, to: .inProgress)

        let movedA = try XCTUnwrap(store.tasks.first { $0.id == a.id })
        let movedB = try XCTUnwrap(store.tasks.first { $0.id == b.id })
        XCTAssertEqual(movedA.sortIndex, 0)
        XCTAssertEqual(movedB.sortIndex, 1)
    }

    // MARK: - reorderTask

    func testReorderTaskMovesTaskToNewPosition() throws {
        let store = TaskStore()
        let first = try store.addTask(title: "第一", kind: .normal)
        let second = try store.addTask(title: "第二", kind: .normal)
        let third = try store.addTask(title: "第三", kind: .normal)
        // Insertion order in todo column: first(0), second(1), third(2)

        try store.reorderTask(third.id, toIndex: 0, in: .todo)

        XCTAssertEqual(store.tasks(in: .todo).map(\.id), [third.id, first.id, second.id])
    }

    func testReorderTaskClampsTargetIndexBeyondColumnCount() throws {
        let store = TaskStore()
        let first = try store.addTask(title: "第一", kind: .normal)
        let second = try store.addTask(title: "第二", kind: .normal)

        try store.reorderTask(first.id, toIndex: 99, in: .todo)

        XCTAssertEqual(store.tasks(in: .todo).map(\.id), [second.id, first.id])
    }

    func testReorderTaskRejectsUnknownId() {
        let store = TaskStore()

        XCTAssertThrowsError(try store.reorderTask(UUID(), toIndex: 0, in: .todo)) { error in
            XCTAssertEqual(error as? TaskStoreError, .taskNotFound)
        }
    }

    func testReorderTaskRejectsTaskFromDifferentColumn() throws {
        let store = TaskStore()
        let task = try store.addTask(title: "待办任务", kind: .normal)

        // Task exists, but not in the requested (.done) column.
        XCTAssertThrowsError(try store.reorderTask(task.id, toIndex: 0, in: .done)) { error in
            XCTAssertEqual(error as? TaskStoreError, .taskNotFound)
        }
    }

    // MARK: - projectName(for:)

    func testProjectNameReturnsNameForKnownId() throws {
        let store = TaskStore()
        let project = try store.addProject(name: "重点项目", localPath: "/tmp/a")

        XCTAssertEqual(store.projectName(for: project.id), "重点项目")
    }

    func testProjectNameReturnsNilForNilId() {
        let store = TaskStore()

        XCTAssertNil(store.projectName(for: nil))
    }

    func testProjectNameReturnsNilForUnknownId() {
        let store = TaskStore()

        XCTAssertNil(store.projectName(for: UUID()))
    }

    // MARK: - persistence helpers

    func testHasPersistentStorageReflectsStorageURL() {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")

        XCTAssertTrue(TaskStore(storageURL: fileURL).hasPersistentStorage)
        XCTAssertFalse(TaskStore().hasPersistentStorage)
    }

    func testSaveCreatesIntermediateDirectories() throws {
        let nestedURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
            .appendingPathComponent("nested", isDirectory: true)
            .appendingPathComponent("tasks")
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: nestedURL.deletingLastPathComponent().deletingLastPathComponent()) }

        let store = TaskStore(storageURL: nestedURL)
        _ = try store.addTask(title: "嵌套保存", kind: .normal)
        try store.save()

        XCTAssertTrue(FileManager.default.fileExists(atPath: nestedURL.path))
        let reloaded = try TaskStore.load(storageURL: nestedURL)
        XCTAssertEqual(reloaded.tasks.first?.title, "嵌套保存")
    }

    func testLoadRejectsMalformedDateString() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }
        let snapshot = """
        {
          "projects" : [],
          "tasks" : [
            {
              "completedAt" : null,
              "createdAt" : "not-a-date",
              "id" : "\(UUID().uuidString)",
              "kind" : "normal",
              "note" : "",
              "plannedAt" : null,
              "priority" : "high",
              "repeatRule" : "none",
              "sortIndex" : 0,
              "projectId" : null,
              "status" : "todo",
              "title" : "坏日期",
              "updatedAt" : "2026-06-02T10:00:00Z",
              "visitLocation" : "",
              "visitPerson" : ""
            }
          ]
        }
        """
        try XCTUnwrap(snapshot.data(using: .utf8)).write(to: fileURL)

        XCTAssertThrowsError(try TaskStore.load(storageURL: fileURL))
    }

    func testLoadRejectsInvalidCalendarDate() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }
        let snapshot = """
        {
          "projects" : [],
          "tasks" : [
            {
              "completedAt" : null,
              "createdAt" : "2026-13-40T10:00:00Z",
              "id" : "\(UUID().uuidString)",
              "kind" : "normal",
              "note" : "",
              "plannedAt" : null,
              "priority" : "high",
              "repeatRule" : "none",
              "sortIndex" : 0,
              "projectId" : null,
              "status" : "todo",
              "title" : "非法日期",
              "updatedAt" : "2026-06-02T10:00:00Z",
              "visitLocation" : "",
              "visitPerson" : ""
            }
          ]
        }
        """
        try XCTUnwrap(snapshot.data(using: .utf8)).write(to: fileURL)

        XCTAssertThrowsError(try TaskStore.load(storageURL: fileURL))
    }

    func testValidateAndNormalizeFillsCompletedAtForDoneTaskMissingIt() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }
        let snapshot = """
        {
          "projects" : [],
          "tasks" : [
            {
              "completedAt" : null,
              "createdAt" : "2026-06-02T10:00:00Z",
              "id" : "\(UUID().uuidString)",
              "kind" : "normal",
              "note" : "",
              "plannedAt" : null,
              "priority" : "high",
              "repeatRule" : "none",
              "sortIndex" : 0,
              "projectId" : null,
              "status" : "done",
              "title" : "已完成但缺时间",
              "updatedAt" : "2026-06-02T10:00:00Z",
              "visitLocation" : "",
              "visitPerson" : ""
            }
          ]
        }
        """
        try XCTUnwrap(snapshot.data(using: .utf8)).write(to: fileURL)

        let reloaded = try TaskStore.load(storageURL: fileURL)

        let task = try XCTUnwrap(reloaded.tasks.first)
        XCTAssertEqual(task.status, .done)
        XCTAssertEqual(task.completedAt, task.updatedAt)
    }

    func testValidateAndNormalizeRejectsBlankProjectName() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }
        let snapshot = """
        {
          "projects" : [
            {
              "createdAt" : "2026-06-02T10:00:00Z",
              "id" : "\(UUID().uuidString)",
              "localPath" : "",
              "name" : "   ",
              "note" : "",
              "updatedAt" : "2026-06-02T10:00:00Z"
            }
          ],
          "tasks" : []
        }
        """
        try XCTUnwrap(snapshot.data(using: .utf8)).write(to: fileURL)

        XCTAssertThrowsError(try TaskStore.load(storageURL: fileURL)) { error in
            XCTAssertEqual(error as? TaskStoreError, .emptyProjectName)
        }
    }

    // MARK: - defaultStorageURL / makePersistent defaults

    func testDefaultStorageURLPointsAtTasksJsonFile() throws {
        let url = try TaskStore.defaultStorageURL()

        XCTAssertEqual(url.lastPathComponent, "tasks.json")
        XCTAssertTrue(url.pathComponents.contains("TaskPlanDashboard"))
    }

    func testMakePersistentUsesDefaultLoaderForMissingFile() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        // load: is left as the default (TaskStore.load(storageURL:)).
        let store = TaskStore.makePersistent(defaultURL: { fileURL })

        XCTAssertTrue(store.hasPersistentStorage)
        XCTAssertNil(store.persistenceWarning)
        XCTAssertTrue(store.tasks.isEmpty)
    }

    func testMakePersistentUsesDefaultStorageURLProvider() throws {
        let injectedURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: injectedURL) }

        // defaultURL: is left as the default (TaskStore.defaultStorageURL).
        let store = TaskStore.makePersistent(load: { _ in TaskStore(storageURL: injectedURL) })

        XCTAssertTrue(store.hasPersistentStorage)
        XCTAssertNil(store.persistenceWarning)
    }

    // MARK: - date encoding edge cases

    func testSaveAndLoadHandlesNanosecondRolloverDate() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }
        // Fractional part rounds up to a full second (1_000_000_000 ns), exercising rollover.
        let plannedAt = Date(timeIntervalSince1970: 1.9999999996)

        let store = TaskStore(storageURL: fileURL)
        _ = try store.addTask(title: "纳秒进位", kind: .normal, plannedAt: plannedAt)
        try store.save()

        let reloaded = try TaskStore.load(storageURL: fileURL)
        let reloadedTask = try XCTUnwrap(reloaded.tasks.first)
        let reloadedPlannedAt = try XCTUnwrap(reloadedTask.plannedAt)
        XCTAssertEqual(reloadedPlannedAt.timeIntervalSince1970, 2.0, accuracy: 1e-9)
    }

    func testLoadRejectsStructurallyMalformedDateStrings() throws {
        // Each value passes the coarse length/separator checks but fails a finer parse step.
        let malformedDates = [
            "20a6-06-02T10:00:00Z",   // non-numeric date component
            "2026-06-02T1a:00:00Z",   // non-numeric time component
            "2026-06-02T10:00:00.abZ" // non-numeric fractional seconds
        ]

        for badDate in malformedDates {
            let fileURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("json")
            defer { try? FileManager.default.removeItem(at: fileURL) }
            let snapshot = """
            {
              "projects" : [],
              "tasks" : [
                {
                  "completedAt" : null,
                  "createdAt" : "\(badDate)",
                  "id" : "\(UUID().uuidString)",
                  "kind" : "normal",
                  "note" : "",
                  "plannedAt" : null,
                  "priority" : "high",
                  "repeatRule" : "none",
                  "sortIndex" : 0,
                  "projectId" : null,
                  "status" : "todo",
                  "title" : "坏日期",
                  "updatedAt" : "2026-06-02T10:00:00Z",
                  "visitLocation" : "",
                  "visitPerson" : ""
                }
              ]
            }
            """
            try XCTUnwrap(snapshot.data(using: .utf8)).write(to: fileURL)

            XCTAssertThrowsError(try TaskStore.load(storageURL: fileURL), "Expected \(badDate) to be rejected")
        }
    }
}
