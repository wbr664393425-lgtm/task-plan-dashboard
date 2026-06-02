# Task Plan Dashboard

Task Plan Dashboard is a personal native macOS task board app for managing daily tasks, visit tasks, and tracked projects.

## Features

- White-blue SwiftUI interface designed for a clean macOS desktop workflow.
- Kanban board columns for `待办`, `进行中`, and `已完成`.
- Quick task entry for capturing tasks without leaving the board.
- Normal and visit task types for daily work and customer or field visits.
- Tracked projects with local folder paths for connecting tasks to project workspaces.
- Local JSON persistence for tasks and tracked projects.
- Task editing for updating task details after creation.
- Drag-and-drop status changes across board columns.

## Development

Build the app:

```sh
swift build
```

Run tests:

```sh
swift test
```

## Environment Note

On the current machine, `swift test` is blocked because the installed Command Line Tools setup lacks `XCTest`. A full Xcode toolchain or another XCTest-capable Swift setup is needed to run the test suite.
