# Changelog

## 2026-06-02

- Created the initial product design specification for the personal macOS task board app.
- Added repository ignore rules for local brainstorm artifacts and macOS/Xcode generated files.
- Added the white-blue UI style direction to the product design specification.
- Added the implementation plan for the SwiftUI macOS task board app.
- Initialized the SwiftPM macOS app skeleton with core models, app entry, and a smoke test.
- Added validated task and project store operations for creating, editing, moving, and deleting records.
- Tightened task store invariants for completion timestamps and project associations.
- Added local JSON persistence for tasks and tracked projects.
- Expanded persistence round-trip coverage for project and visit task fields.
- Hardened JSON persistence with app startup loading, fractional date encoding, and snapshot validation.
- Fixed persistent startup fallback and high-precision ISO date round-tripping.
- Built the white-blue main task board UI with quick entry, task cards, and context-menu status actions.
- Added transactional save rollback for task mutations and clearer planned date display.
- Added the tracked project panel with local folder selection, Finder opening, and task association support.
- Hardened project path opening to require valid folders and report Finder open failures.
- Added task editing and drag-and-drop status changes across board columns.
- Tightened drag-and-drop status handling and documented edit completion timestamp behavior.
- Avoided timestamp changes for same-column tasks in mixed drag-and-drop payloads.
- Added README documentation and completed final build/test verification.
- Prevented persistence load failures from overwriting existing local data and surfaced storage warnings.

## 2026-06-08

- Added the design specification for weekly and monthly recurring task options.
- Added the implementation plan for weekly and monthly recurring task options.
- Added weekly and monthly repeat options to the task model, quick entry form, task editor, task cards, and notch hover panel.
- Preserved compatibility with existing local JSON task files by defaulting missing repeat options to non-recurring.
- Refined the quick-entry repeat option control to use a lighter macOS-style white-blue segmented treatment.
