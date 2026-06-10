import Foundation
import XCTest
@testable import TaskPlanCore

final class TaskModelsTests: XCTestCase {
    // MARK: - TaskStatus

    func testTaskStatusIdMatchesRawValue() {
        for status in TaskStatus.allCases {
            XCTAssertEqual(status.id, status.rawValue)
        }
    }

    func testTaskStatusDisplayNames() {
        XCTAssertEqual(TaskStatus.todo.displayName, "待办")
        XCTAssertEqual(TaskStatus.inProgress.displayName, "进行中")
        XCTAssertEqual(TaskStatus.done.displayName, "已完成")
    }

    func testTaskStatusAllCases() {
        XCTAssertEqual(TaskStatus.allCases, [.todo, .inProgress, .done])
    }

    // MARK: - TaskKind

    func testTaskKindIdMatchesRawValue() {
        for kind in TaskKind.allCases {
            XCTAssertEqual(kind.id, kind.rawValue)
        }
    }

    func testTaskKindDisplayNames() {
        XCTAssertEqual(TaskKind.normal.displayName, "普通")
        XCTAssertEqual(TaskKind.visit.displayName, "走访")
    }

    func testTaskKindAllCases() {
        XCTAssertEqual(TaskKind.allCases, [.normal, .visit])
    }

    // MARK: - TaskPriority

    func testTaskPriorityIdMatchesRawValue() {
        for priority in TaskPriority.allCases {
            XCTAssertEqual(priority.id, priority.rawValue)
        }
    }

    func testTaskPriorityDisplayNames() {
        XCTAssertEqual(TaskPriority.high.displayName, "高")
        XCTAssertEqual(TaskPriority.medium.displayName, "中")
        XCTAssertEqual(TaskPriority.low.displayName, "低")
    }

    func testTaskPrioritySortWeightOrdering() {
        XCTAssertEqual(TaskPriority.high.sortWeight, 0)
        XCTAssertEqual(TaskPriority.medium.sortWeight, 1)
        XCTAssertEqual(TaskPriority.low.sortWeight, 2)
        XCTAssertTrue(TaskPriority.high.sortWeight < TaskPriority.medium.sortWeight)
        XCTAssertTrue(TaskPriority.medium.sortWeight < TaskPriority.low.sortWeight)
    }

    func testTaskPriorityAllCases() {
        XCTAssertEqual(TaskPriority.allCases, [.high, .medium, .low])
    }

    // MARK: - TaskRepeatRule

    func testTaskRepeatRuleIdMatchesRawValue() {
        for rule in TaskRepeatRule.allCases {
            XCTAssertEqual(rule.id, rule.rawValue)
        }
    }

    func testTaskRepeatRuleDisplayNames() {
        XCTAssertEqual(TaskRepeatRule.none.displayName, "不重复")
        XCTAssertEqual(TaskRepeatRule.weekly.displayName, "每周")
        XCTAssertEqual(TaskRepeatRule.monthly.displayName, "每月")
    }

    func testTaskRepeatRuleAllCases() {
        XCTAssertEqual(TaskRepeatRule.allCases, [.none, .weekly, .monthly])
    }

    // MARK: - Enum Codable round trips

    func testEnumsAreCodableRoundTrip() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        for status in TaskStatus.allCases {
            let data = try encoder.encode(status)
            XCTAssertEqual(try decoder.decode(TaskStatus.self, from: data), status)
        }
        for kind in TaskKind.allCases {
            let data = try encoder.encode(kind)
            XCTAssertEqual(try decoder.decode(TaskKind.self, from: data), kind)
        }
        for priority in TaskPriority.allCases {
            let data = try encoder.encode(priority)
            XCTAssertEqual(try decoder.decode(TaskPriority.self, from: data), priority)
        }
        for rule in TaskRepeatRule.allCases {
            let data = try encoder.encode(rule)
            XCTAssertEqual(try decoder.decode(TaskRepeatRule.self, from: data), rule)
        }
    }

    // MARK: - TrackedProject

    func testTrackedProjectInitAppliesDefaults() {
        let project = TrackedProject(name: "客户系统")

        XCTAssertEqual(project.name, "客户系统")
        XCTAssertEqual(project.localPath, "")
        XCTAssertEqual(project.note, "")
    }

    func testTrackedProjectEquatableIgnoresNothing() {
        let id = UUID()
        let date = Date(timeIntervalSince1970: 1_000)
        let a = TrackedProject(id: id, name: "A", localPath: "/a", note: "n", createdAt: date, updatedAt: date)
        var b = a
        XCTAssertEqual(a, b)
        b.name = "B"
        XCTAssertNotEqual(a, b)
    }

    // MARK: - BoardTask

    func testBoardTaskInitAppliesDefaults() {
        let task = BoardTask(title: "整理计划")

        XCTAssertEqual(task.title, "整理计划")
        XCTAssertEqual(task.kind, .normal)
        XCTAssertEqual(task.status, .todo)
        XCTAssertEqual(task.priority, .medium)
        XCTAssertEqual(task.repeatRule, .none)
        XCTAssertNil(task.plannedAt)
        XCTAssertEqual(task.visitPerson, "")
        XCTAssertEqual(task.visitLocation, "")
        XCTAssertEqual(task.note, "")
        XCTAssertNil(task.projectId)
        XCTAssertEqual(task.sortIndex, 0)
        XCTAssertNil(task.completedAt)
    }

    func testBoardTaskDecodingAppliesDefaultsForMissingOptionalKeys() throws {
        let taskId = UUID()
        let json = """
        {
          "id": "\(taskId.uuidString)",
          "title": "旧任务",
          "kind": "normal",
          "status": "todo",
          "visitPerson": "",
          "visitLocation": "",
          "note": "",
          "createdAt": 0,
          "updatedAt": 0
        }
        """

        let data = try XCTUnwrap(json.data(using: .utf8))
        let task = try JSONDecoder().decode(BoardTask.self, from: data)

        XCTAssertEqual(task.id, taskId)
        XCTAssertEqual(task.priority, .medium)
        XCTAssertEqual(task.repeatRule, .none)
        XCTAssertEqual(task.sortIndex, 0)
        XCTAssertNil(task.plannedAt)
        XCTAssertNil(task.projectId)
        XCTAssertNil(task.completedAt)
    }

    func testBoardTaskCodableRoundTripPreservesAllFields() throws {
        let original = BoardTask(
            title: "走访客户",
            kind: .visit,
            status: .inProgress,
            priority: .high,
            repeatRule: .weekly,
            plannedAt: Date(timeIntervalSince1970: 1_700_000_000),
            visitPerson: "王经理",
            visitLocation: "A座",
            note: "重要",
            projectId: UUID(),
            sortIndex: 3,
            completedAt: nil
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(BoardTask.self, from: data)

        XCTAssertEqual(decoded, original)
    }
}
