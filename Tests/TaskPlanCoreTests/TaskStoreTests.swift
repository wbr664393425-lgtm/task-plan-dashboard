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
