# Task Plan Dashboard

A native macOS task board app built with SwiftUI for managing daily tasks, field-visit tasks, and tracked projects — featuring a Dynamic Island–style notch hover panel.

## Features

- **Kanban board** with color-coded columns: `待办` (To-do), `进行中` (In Progress), `已完成` (Done).
- **Quick task entry** for capturing tasks without leaving the board.
- **Normal & visit task types** for daily work and customer/field visits.
- **Task priority** (high / medium / low) with smart sorting.
- **Repeat options** for tasks that should be handled every week or every month.
- **Drag & drop** across columns, plus in-column reordering.
- **Tracked projects** with local folder paths; open a project in **Finder** or **Terminal** straight from a task card.
- **Notch hover panel**: hover over the screen notch and a Dynamic Island–style panel pops out, showing unfinished tasks with one-click "complete".
- **Task editing** for updating details after creation.
- **Local JSON persistence** for tasks and tracked projects.

## Requirements

- macOS 14 (Sonoma) or later
- Swift 6 toolchain (Xcode 16 / Swift 6)

## Build & Run

```sh
swift build
swift run TaskPlanDashboard
```

## Test

```sh
swift test
```

## Project Structure

- `Sources/TaskPlanCore` — data models and the persistent task store (platform-agnostic, fully unit-tested).
- `Sources/TaskPlanDashboard` — the SwiftUI app: main board, task editor, project panel, and the notch hover panel.
- `Tests/TaskPlanCoreTests` — unit tests for the core store.
