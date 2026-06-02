import SwiftUI
import TaskPlanCore

struct ContentView: View {
    @EnvironmentObject private var store: TaskStore

    @State private var title = ""
    @State private var kind: TaskKind = .normal
    @State private var plannedAt = Date()
    @State private var usesPlannedTime = false
    @State private var visitPerson = ""
    @State private var visitLocation = ""
    @State private var note = ""
    @State private var selectedProjectId: UUID?
    @State private var errorMessage: String?
    @State private var isProjectPanelPresented = false
    @State private var editingTask: BoardTask?

    var body: some View {
        VStack(spacing: 0) {
            header
            if let persistenceWarning = store.persistenceWarning {
                persistenceWarningBand(persistenceWarning)
            }
            quickEntry
            board
        }
        .frame(minWidth: 980, minHeight: 640)
        .background(Color(red: 0.965, green: 0.980, blue: 1.0))
        .alert("操作失败", isPresented: errorAlertBinding) {
            Button("知道了") {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "")
        }
        .sheet(isPresented: $isProjectPanelPresented) {
            ProjectPanelView()
                .environmentObject(store)
        }
        .sheet(item: $editingTask) { task in
            TaskEditorView(task: task)
                .environmentObject(store)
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
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("今日任务")
                    .font(.system(size: 24, weight: .bold))

                Text(Date().formatted(date: .abbreviated, time: .omitted))
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                isProjectPanelPresented = true
            } label: {
                Label("项目", systemImage: "folder")
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 22)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }

    private var quickEntry: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                TextField("任务标题", text: $title)
                    .textFieldStyle(.roundedBorder)

                Picker("类型", selection: $kind) {
                    ForEach(TaskKind.allCases) { kind in
                        Text(kind.displayName).tag(kind)
                    }
                }
                .frame(width: 120)

                Toggle("计划时间", isOn: $usesPlannedTime)
                    .toggleStyle(.checkbox)
                    .fixedSize()

                if usesPlannedTime {
                    DatePicker("", selection: $plannedAt, displayedComponents: [.date, .hourAndMinute])
                        .labelsHidden()
                        .frame(width: 190)
                }

                Button("添加") {
                    addTask()
                }
                .keyboardShortcut(.return, modifiers: [.command])
                .buttonStyle(.borderedProminent)
            }

            if kind == .visit {
                HStack(spacing: 10) {
                    TextField("走访对象", text: $visitPerson)
                        .textFieldStyle(.roundedBorder)

                    TextField("走访地点", text: $visitLocation)
                        .textFieldStyle(.roundedBorder)
                }
            }

            HStack(spacing: 10) {
                Picker("关联项目", selection: $selectedProjectId) {
                    Text("不关联项目").tag(Optional<UUID>.none)

                    ForEach(store.projects) { project in
                        Text(project.name).tag(Optional(project.id))
                    }
                }
                .frame(width: 210)

                TextField("备注", text: $note)
                    .textFieldStyle(.roundedBorder)
            }
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.blue.opacity(0.14))
        )
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 3)
        .padding(.horizontal, 22)
        .padding(.bottom, 16)
    }

    private func persistenceWarningBand(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.orange)

            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(Color(red: 0.40, green: 0.26, blue: 0.02))
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.orange.opacity(0.12))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.orange.opacity(0.28))
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .padding(.horizontal, 22)
        .padding(.bottom, 12)
    }

    private var board: some View {
        HStack(alignment: .top, spacing: 14) {
            ForEach(TaskStatus.allCases) { status in
                boardColumn(status)
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 22)
    }

    private func boardColumn(_ status: TaskStatus) -> some View {
        let tasks = store.tasks(in: status)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(status.displayName)
                    .font(.system(size: 15, weight: .bold))

                Spacer()

                Text("\(tasks.count)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(tasks) { task in
                        TaskCardView(task: task, projectName: store.projectName(for: task.projectId))
                            .onTapGesture(count: 2) {
                                editingTask = task
                            }
                            .draggable(task.id.uuidString)
                            .contextMenu {
                                ForEach(TaskStatus.allCases.filter { $0 != task.status }) { targetStatus in
                                    Button(moveActionTitle(for: targetStatus)) {
                                        move(task, to: targetStatus)
                                    }
                                }

                                Divider()

                                Button("删除", role: .destructive) {
                                    delete(task)
                                }
                            }
                    }
                }
                .padding(.top, 2)
            }
        }
        .dropDestination(for: String.self) { taskIds, _ in
            moveDroppedTasks(taskIds, to: status)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(red: 0.925, green: 0.955, blue: 0.995))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.blue.opacity(0.10))
        )
    }

    private func addTask() {
        do {
            try store.performAndSave {
                _ = try store.addTask(
                    title: title,
                    kind: kind,
                    plannedAt: usesPlannedTime ? plannedAt : nil,
                    visitPerson: visitPerson,
                    visitLocation: visitLocation,
                    note: note,
                    projectId: selectedProjectId
                )
            }
            resetEntryForm()
        } catch TaskStoreError.emptyTaskTitle {
            errorMessage = "任务标题不能为空，请填写后再添加。"
        } catch TaskStoreError.projectNotFound {
            errorMessage = "关联项目不存在，请重新选择项目。"
        } catch TaskStoreError.persistenceUnavailable {
            errorMessage = "本地存储不可用，任务未保存。请先检查本地数据文件或存储路径。"
        } catch {
            errorMessage = "任务保存失败，请稍后重试。"
        }
    }

    private func move(_ task: BoardTask, to status: TaskStatus) {
        do {
            try store.performAndSave {
                try store.moveTask(task.id, to: status)
            }
        } catch TaskStoreError.taskNotFound {
            errorMessage = "未找到该任务，状态更新失败。"
        } catch TaskStoreError.persistenceUnavailable {
            errorMessage = "本地存储不可用，任务状态未保存。请先检查本地数据文件或存储路径。"
        } catch {
            errorMessage = "任务状态保存失败，请稍后重试。"
        }
    }

    private func moveDroppedTasks(_ taskIds: [String], to status: TaskStatus) -> Bool {
        let ids = taskIds.map(UUID.init(uuidString:))
        guard ids.allSatisfy({ $0 != nil }) else { return false }
        let validIds = ids.compactMap { $0 }
        guard !validIds.isEmpty else { return false }

        let idsToMove = validIds.filter { id in
            guard let task = store.tasks.first(where: { $0.id == id }) else { return true }
            return task.status != status
        }
        guard !idsToMove.isEmpty else { return false }

        do {
            try store.performAndSave {
                for id in idsToMove {
                    try store.moveTask(id, to: status)
                }
            }
            return true
        } catch TaskStoreError.taskNotFound {
            errorMessage = "未找到拖拽的任务，状态更新失败。"
        } catch TaskStoreError.persistenceUnavailable {
            errorMessage = "本地存储不可用，拖拽状态未保存。请先检查本地数据文件或存储路径。"
        } catch {
            errorMessage = "拖拽状态保存失败，请稍后重试。"
        }
        return false
    }

    private func delete(_ task: BoardTask) {
        do {
            try store.performAndSave {
                try store.deleteTask(task.id)
            }
        } catch TaskStoreError.taskNotFound {
            errorMessage = "未找到该任务，删除失败。"
        } catch TaskStoreError.persistenceUnavailable {
            errorMessage = "本地存储不可用，任务未删除。请先检查本地数据文件或存储路径。"
        } catch {
            errorMessage = "任务删除保存失败，请稍后重试。"
        }
    }

    private func moveActionTitle(for status: TaskStatus) -> String {
        switch status {
        case .todo:
            "移到待办"
        case .inProgress:
            "移到进行中"
        case .done:
            "标记完成"
        }
    }

    private func resetEntryForm() {
        title = ""
        kind = .normal
        usesPlannedTime = false
        plannedAt = Date()
        visitPerson = ""
        visitLocation = ""
        note = ""
        selectedProjectId = nil
    }
}
