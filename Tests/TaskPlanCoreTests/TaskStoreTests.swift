import Foundation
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

    func testAddTaskStoresRepeatRule() throws {
        let store = TaskStore()

        let weeklyTask = try store.addTask(title: "每周复盘", kind: .normal, repeatRule: .weekly)
        let monthlyTask = try store.addTask(title: "月度整理", kind: .normal, repeatRule: .monthly)

        XCTAssertEqual(weeklyTask.repeatRule, .weekly)
        XCTAssertEqual(monthlyTask.repeatRule, .monthly)
        XCTAssertEqual(store.tasks.first { $0.id == weeklyTask.id }?.repeatRule, .weekly)
        XCTAssertEqual(store.tasks.first { $0.id == monthlyTask.id }?.repeatRule, .monthly)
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

    func testMoveAlreadyDoneTaskToDonePreservesCompletedAt() throws {
        let store = TaskStore()
        let task = try store.addTask(title: "复盘会议", kind: .normal)
        try store.moveTask(task.id, to: .done)
        let completedAt = try XCTUnwrap(store.tasks.first?.completedAt)

        try store.moveTask(task.id, to: .done)

        let updated = try XCTUnwrap(store.tasks.first)
        XCTAssertEqual(updated.completedAt, completedAt)
    }

    func testMoveTaskToSameStatusPreservesUpdatedAt() throws {
        let store = TaskStore()
        let task = try store.addTask(title: "保持待办", kind: .normal)
        let updatedAt = task.updatedAt

        try store.moveTask(task.id, to: .todo)

        let updated = try XCTUnwrap(store.tasks.first)
        XCTAssertEqual(updated.status, .todo)
        XCTAssertEqual(updated.updatedAt, updatedAt)
    }

    func testUpdateTaskStatusToDoneSetsCompletedAt() throws {
        let store = TaskStore()
        let task = try store.addTask(title: "提交总结", kind: .normal)
        var edited = task
        edited.status = .done

        try store.updateTask(edited)

        let updated = try XCTUnwrap(store.tasks.first)
        XCTAssertEqual(updated.status, .done)
        XCTAssertNotNil(updated.completedAt)
    }

    func testUpdateDoneTaskStillDonePreservesCompletedAt() throws {
        let store = TaskStore()
        let task = try store.addTask(title: "归档材料", kind: .normal)
        try store.moveTask(task.id, to: .done)
        let completedAt = try XCTUnwrap(store.tasks.first?.completedAt)
        var edited = try XCTUnwrap(store.tasks.first)
        edited.title = "归档全部材料"
        edited.status = .done

        try store.updateTask(edited)

        let updated = try XCTUnwrap(store.tasks.first)
        XCTAssertEqual(updated.status, .done)
        XCTAssertEqual(updated.completedAt, completedAt)
    }

    func testUpdateDoneTaskToNonDoneClearsCompletedAt() throws {
        let store = TaskStore()
        let task = try store.addTask(title: "复核报价", kind: .normal)
        try store.moveTask(task.id, to: .done)
        var edited = try XCTUnwrap(store.tasks.first)
        edited.status = .inProgress

        try store.updateTask(edited)

        let updated = try XCTUnwrap(store.tasks.first)
        XCTAssertEqual(updated.status, .inProgress)
        XCTAssertNil(updated.completedAt)
    }

    func testUpdateTaskPreservesCreatedAt() throws {
        let store = TaskStore()
        let task = try store.addTask(title: "整理文档", kind: .normal)
        let createdAt = task.createdAt
        var edited = task
        edited.title = "整理归档文档"
        edited.createdAt = Date(timeIntervalSince1970: 0)

        try store.updateTask(edited)

        let updated = try XCTUnwrap(store.tasks.first)
        XCTAssertEqual(updated.title, "整理归档文档")
        XCTAssertEqual(updated.createdAt, createdAt)
    }

    func testUpdateTaskCanChangeRepeatRule() throws {
        let store = TaskStore()
        let task = try store.addTask(title: "客户回访", kind: .visit, repeatRule: .weekly)
        var edited = task
        edited.repeatRule = .monthly

        try store.updateTask(edited)

        let updated = try XCTUnwrap(store.tasks.first)
        XCTAssertEqual(updated.repeatRule, .monthly)
    }

    func testAddTaskRejectsUnknownProjectId() {
        let store = TaskStore()

        XCTAssertThrowsError(try store.addTask(title: "跟进项目", kind: .normal, projectId: UUID())) { error in
            XCTAssertEqual(error as? TaskStoreError, .projectNotFound)
        }
    }

    func testUpdateTaskRejectsUnknownProjectId() throws {
        let store = TaskStore()
        let task = try store.addTask(title: "同步进度", kind: .normal)
        var edited = task
        edited.projectId = UUID()

        XCTAssertThrowsError(try store.updateTask(edited)) { error in
            XCTAssertEqual(error as? TaskStoreError, .projectNotFound)
        }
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

    func testSaveAndLoadRoundTrip() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let store = TaskStore(storageURL: fileURL)
        let project = try store.addProject(name: "客户系统", localPath: "/tmp/customer")
        _ = try store.addTask(
            title: "走访客户",
            kind: .visit,
            repeatRule: .monthly,
            visitPerson: "王经理",
            visitLocation: "A座",
            projectId: project.id
        )
        try store.save()

        let reloaded = try TaskStore.load(storageURL: fileURL)

        XCTAssertEqual(reloaded.projects.count, 1)
        XCTAssertEqual(reloaded.tasks.count, 1)
        let reloadedProject = try XCTUnwrap(reloaded.projects.first)
        let reloadedTask = try XCTUnwrap(reloaded.tasks.first)
        XCTAssertEqual(reloadedProject.id, project.id)
        XCTAssertEqual(reloadedProject.name, "客户系统")
        XCTAssertEqual(reloadedProject.localPath, "/tmp/customer")
        XCTAssertEqual(reloadedTask.title, "走访客户")
        XCTAssertEqual(reloadedTask.kind, .visit)
        XCTAssertEqual(reloadedTask.visitPerson, "王经理")
        XCTAssertEqual(reloadedTask.visitLocation, "A座")
        XCTAssertEqual(reloadedTask.projectId, project.id)
        XCTAssertEqual(reloadedTask.repeatRule, .monthly)
    }

    func testLoadDefaultsMissingRepeatRuleToNone() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }
        let taskId = UUID()
        let snapshot = """
        {
          "projects" : [],
          "tasks" : [
            {
              "completedAt" : null,
              "createdAt" : "2026-06-02T10:00:00.123Z",
              "id" : "\(taskId.uuidString)",
              "kind" : "normal",
              "note" : "",
              "plannedAt" : null,
              "priority" : "high",
              "sortIndex" : 0,
              "projectId" : null,
              "status" : "todo",
              "title" : "旧数据任务",
              "updatedAt" : "2026-06-02T10:00:00.123Z",
              "visitLocation" : "",
              "visitPerson" : ""
            }
          ]
        }
        """
        try XCTUnwrap(snapshot.data(using: .utf8)).write(to: fileURL)

        let reloaded = try TaskStore.load(storageURL: fileURL)

        let task = try XCTUnwrap(reloaded.tasks.first)
        XCTAssertEqual(task.id, taskId)
        XCTAssertEqual(task.repeatRule, .none)
    }

    func testSaveAndLoadPreservesSubmillisecondFractionalSeconds() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }
        let plannedAt = Date(timeIntervalSince1970: 1_717_204_800.789123)

        let store = TaskStore(storageURL: fileURL)
        _ = try store.addTask(title: "确认精确时间", kind: .normal, plannedAt: plannedAt)
        try store.save()

        let reloaded = try TaskStore.load(storageURL: fileURL)

        let reloadedTask = try XCTUnwrap(reloaded.tasks.first)
        XCTAssertEqual(reloadedTask.plannedAt, plannedAt)
    }

    func testSaveOnMemoryOnlyStoreThrowsPersistenceUnavailable() throws {
        let store = TaskStore()
        _ = try store.addTask(title: "内存任务", kind: .normal)

        XCTAssertThrowsError(try store.save()) { error in
            XCTAssertEqual(error as? TaskStoreError, .persistenceUnavailable)
        }
    }

    func testPersistentStoreFactoryUsesMemoryOnlyStoreWhenLoadFails() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }
        let invalidData = try XCTUnwrap("not json".data(using: .utf8))
        try invalidData.write(to: fileURL)

        let store = TaskStore.makePersistent(
            defaultURL: { fileURL },
            load: TaskStore.load(storageURL:)
        )

        XCTAssertFalse(store.hasPersistentStorage)
        let warning = try XCTUnwrap(store.persistenceWarning)
        XCTAssertTrue(
            warning.hasPrefix(TaskStore.loadFailureWarningPrefix),
            "Expected warning to start with load-failure prefix, got: \(warning)"
        )
        XCTAssertTrue(
            warning.contains("原因："),
            "Expected warning to include error reason"
        )
        _ = try store.addTask(title: "加载失败后保存", kind: .normal)
        XCTAssertThrowsError(try store.save()) { error in
            XCTAssertEqual(error as? TaskStoreError, .persistenceUnavailable)
        }

        XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path))
        XCTAssertEqual(try Data(contentsOf: fileURL), invalidData)
    }

    func testPersistentStoreFactoryUsesMemoryOnlyStoreWhenDefaultURLFails() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let store = TaskStore.makePersistent(
            defaultURL: { throw CocoaError(.fileNoSuchFile) },
            load: { _ in TaskStore(storageURL: fileURL) }
        )

        XCTAssertFalse(store.hasPersistentStorage)
        let warning = try XCTUnwrap(store.persistenceWarning)
        XCTAssertTrue(
            warning.hasPrefix(TaskStore.defaultStorageUnavailableWarningPrefix),
            "Expected warning to start with storage-unavailable prefix, got: \(warning)"
        )
        XCTAssertTrue(
            warning.contains("原因："),
            "Expected warning to include error reason"
        )
        _ = try store.addTask(title: "默认路径失败", kind: .normal)
        XCTAssertThrowsError(try store.save()) { error in
            XCTAssertEqual(error as? TaskStoreError, .persistenceUnavailable)
        }

        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
    }

    func testPerformAndSaveRollsBackTaskMutationWhenSaveFails() throws {
        let directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let store = TaskStore(storageURL: directoryURL)
        let originalTask = try store.addTask(title: "保留任务", kind: .normal)

        XCTAssertThrowsError(try store.performAndSave {
            _ = try store.addTask(title: "应回滚任务", kind: .normal)
        })

        XCTAssertEqual(store.tasks.map(\.id), [originalTask.id])
        XCTAssertEqual(store.tasks.first?.title, "保留任务")
    }

    func testPerformAndSaveRollsBackProjectMutationWhenSaveFails() throws {
        let directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let store = TaskStore(storageURL: directoryURL)

        XCTAssertThrowsError(try store.performAndSave {
            _ = try store.addProject(name: "应回滚项目", localPath: "/tmp/project")
        })

        XCTAssertTrue(store.projects.isEmpty)
    }

    func testMissingFileLoadThenSaveCreatesFileAndReloadsData() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let store = try TaskStore.load(storageURL: fileURL)
        _ = try store.addTask(title: "首次保存", kind: .normal)
        try store.save()

        XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path))
        let reloaded = try TaskStore.load(storageURL: fileURL)
        XCTAssertEqual(reloaded.tasks.first?.title, "首次保存")
    }

    func testLoadRejectsTaskWithUnknownProjectId() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }
        let taskId = UUID()
        let unknownProjectId = UUID()
        let snapshot = """
        {
          "projects" : [],
          "tasks" : [
            {
              "completedAt" : null,
              "createdAt" : "2026-06-02T10:00:00.123Z",
              "id" : "\(taskId.uuidString)",
              "kind" : "normal",
              "note" : "",
              "plannedAt" : null,
              "projectId" : "\(unknownProjectId.uuidString)",
              "status" : "todo",
              "title" : "孤立任务",
              "updatedAt" : "2026-06-02T10:00:00.123Z",
              "visitLocation" : "",
              "visitPerson" : ""
            }
          ]
        }
        """
        try XCTUnwrap(snapshot.data(using: .utf8)).write(to: fileURL)

        XCTAssertThrowsError(try TaskStore.load(storageURL: fileURL)) { error in
            XCTAssertEqual(error as? TaskStoreError, .projectNotFound)
        }
    }
}
