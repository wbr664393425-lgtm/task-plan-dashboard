import SwiftUI
import TaskPlanCore

struct TaskEditorView: View {
    @EnvironmentObject private var store: TaskStore
    @Environment(\.dismiss) private var dismiss

    private let originalTask: BoardTask

    @State private var title: String
    @State private var kind: TaskKind
    @State private var status: TaskStatus
    @State private var plannedAt: Date
    @State private var usesPlannedTime: Bool
    @State private var visitPerson: String
    @State private var visitLocation: String
    @State private var selectedProjectId: UUID?
    @State private var note: String
    @State private var errorMessage: String?

    init(task: BoardTask) {
        originalTask = task
        _title = State(initialValue: task.title)
        _kind = State(initialValue: task.kind)
        _status = State(initialValue: task.status)
        _plannedAt = State(initialValue: task.plannedAt ?? Date())
        _usesPlannedTime = State(initialValue: task.plannedAt != nil)
        _visitPerson = State(initialValue: task.visitPerson)
        _visitLocation = State(initialValue: task.visitLocation)
        _selectedProjectId = State(initialValue: task.projectId)
        _note = State(initialValue: task.note)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header

            Form {
                TextField("任务标题", text: $title)

                Picker("类型", selection: $kind) {
                    ForEach(TaskKind.allCases) { kind in
                        Text(kind.displayName).tag(kind)
                    }
                }
                .pickerStyle(.segmented)

                Picker("状态", selection: $status) {
                    ForEach(TaskStatus.allCases) { status in
                        Text(status.displayName).tag(status)
                    }
                }
                .pickerStyle(.segmented)

                Toggle("计划时间", isOn: $usesPlannedTime)

                if usesPlannedTime {
                    DatePicker("日期时间", selection: $plannedAt, displayedComponents: [.date, .hourAndMinute])
                }

                if kind == .visit {
                    TextField("走访对象", text: $visitPerson)
                    TextField("走访地点", text: $visitLocation)
                }

                Picker("关联项目", selection: $selectedProjectId) {
                    Text("不关联项目").tag(Optional<UUID>.none)

                    ForEach(store.projects) { project in
                        Text(project.name).tag(Optional(project.id))
                    }
                }

                TextField("备注", text: $note, axis: .vertical)
                    .lineLimit(3...6)
            }
            .formStyle(.grouped)

            HStack {
                Spacer()

                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("保存") {
                    save()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(22)
        .frame(width: 560, height: 560)
        .background(Color(red: 0.965, green: 0.980, blue: 1.0))
        .alert("操作失败", isPresented: errorAlertBinding) {
            Button("知道了") {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    errorMessage = nil
                }
            }
        )
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("编辑任务")
                .font(.system(size: 22, weight: .bold))

            Text("修改任务内容、状态、计划时间和关联项目。")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
        }
    }

    private func save() {
        var task = originalTask
        task.title = title
        task.kind = kind
        task.status = status
        task.plannedAt = usesPlannedTime ? plannedAt : nil
        task.visitPerson = kind == .visit ? visitPerson : ""
        task.visitLocation = kind == .visit ? visitLocation : ""
        task.projectId = selectedProjectId
        task.note = note

        do {
            try store.performAndSave {
                try store.updateTask(task)
            }
            dismiss()
        } catch TaskStoreError.emptyTaskTitle {
            errorMessage = "任务标题不能为空，请填写后再保存。"
        } catch TaskStoreError.projectNotFound {
            errorMessage = "关联项目不存在，请重新选择项目。"
        } catch TaskStoreError.taskNotFound {
            errorMessage = "未找到该任务，保存失败。"
        } catch {
            errorMessage = "任务保存失败，请稍后重试。"
        }
    }
}
