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
}
