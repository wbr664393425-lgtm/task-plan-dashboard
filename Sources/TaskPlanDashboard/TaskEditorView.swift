import SwiftUI
import TaskPlanCore

struct TaskEditorView: View {
    @EnvironmentObject private var store: TaskStore
    @Environment(\.dismiss) private var dismiss

    private let originalTask: BoardTask

    @State private var title: String
    @State private var kind: TaskKind
    @State private var priority: TaskPriority
    @State private var repeatRule: TaskRepeatRule
    @State private var status: TaskStatus
    @State private var plannedAt: Date
    @State private var usesPlannedTime: Bool
    @State private var visitPerson: String
    @State private var visitLocation: String
    @State private var selectedProjectId: UUID?
    @State private var note: String
    @State private var errorMessage: String?
    @FocusState private var isTitleFocused: Bool

    private let themeBg = Color(red: 0.97, green: 0.98, blue: 1.0)
    private let textPrimary = Color(white: 0.15)

    init(task: BoardTask) {
        originalTask = task
        _title = State(initialValue: task.title)
        _kind = State(initialValue: task.kind)
        _priority = State(initialValue: task.priority)
        _repeatRule = State(initialValue: task.repeatRule)
        _status = State(initialValue: task.status)
        _plannedAt = State(initialValue: task.plannedAt ?? Date())
        _usesPlannedTime = State(initialValue: task.plannedAt != nil)
        _visitPerson = State(initialValue: task.visitPerson)
        _visitLocation = State(initialValue: task.visitLocation)
        _selectedProjectId = State(initialValue: task.projectId)
        _note = State(initialValue: task.note)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            Form {
                Section {
                    TextField("任务标题", text: $title)
                        .focused($isTitleFocused)

                    Picker("类型", selection: $kind) {
                        ForEach(TaskKind.allCases) { kind in
                            Text(kind.displayName).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("优先级", selection: $priority) {
                        ForEach(TaskPriority.allCases) { p in
                            Text(p.displayName).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("重复", selection: $repeatRule) {
                        ForEach(TaskRepeatRule.allCases) { rule in
                            Text(rule.displayName).tag(rule)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("状态", selection: $status) {
                        ForEach(TaskStatus.allCases) { status in
                            Text(status.displayName).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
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
                }

                Section {
                    TextField("备注", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.blue.opacity(0.08), lineWidth: 1)
            )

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
        .padding(24)
        .frame(width: 580, height: 600)
        .background(themeBg)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isTitleFocused = true
            }
        }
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
        VStack(alignment: .leading, spacing: 6) {
            Text("编辑任务")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(textPrimary)

            Text("修改任务内容、状态、计划时间和关联项目。")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
        }
    }

    private func save() {
        var task = originalTask
        task.title = title
        task.kind = kind
        task.priority = priority
        task.repeatRule = repeatRule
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
