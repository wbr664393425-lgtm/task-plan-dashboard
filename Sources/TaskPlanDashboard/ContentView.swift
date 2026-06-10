import AppKit
import SwiftUI
import TaskPlanCore

struct ContentView: View {
    @EnvironmentObject private var store: TaskStore

    @State private var title = ""
    @State private var kind: TaskKind = .normal
    @State private var priority: TaskPriority = .medium
    @State private var repeatRule: TaskRepeatRule = .none
    @State private var plannedAt = Date()
    @State private var usesPlannedTime = false
    @State private var visitPerson = ""
    @State private var visitLocation = ""
    @State private var note = ""
    @State private var selectedProjectId: UUID?
    @State private var errorMessage: String?
    @State private var isProjectPanelPresented = false
    @State private var editingTask: BoardTask?
    @State private var isDatePickerPresented = false
    @FocusState private var isTitleFocused: Bool

    private let themeBg = Color(red: 0.97, green: 0.98, blue: 1.0)
    private let cardBg = Color.white
    private let subtleBorder = Color.blue.opacity(0.08)
    private let textPrimary = Color(white: 0.15)
    private let textSecondary = Color(white: 0.45)

    var body: some View {
        VStack(spacing: 0) {
            header
            if let persistenceWarning = store.persistenceWarning {
                persistenceWarningBand(persistenceWarning)
            }
            quickEntry
            board
        }
        .frame(minWidth: 1024, minHeight: 680)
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
        .sheet(isPresented: $isProjectPanelPresented) {
            ProjectPanelView()
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
        .sheet(item: $editingTask) { task in
            TaskEditorView(task: task)
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }

    private func projectPath(for projectId: UUID?) -> String? {
        guard let projectId else { return nil }
        return store.projects.first { $0.id == projectId }?.localPath
    }

    private func openInFinder(path: String) {
        let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
        var isDir: ObjCBool = false
        guard !trimmed.isEmpty,
              FileManager.default.fileExists(atPath: trimmed, isDirectory: &isDir),
              isDir.boolValue else { return }
        NSWorkspace.shared.open(URL(fileURLWithPath: trimmed, isDirectory: true))
    }

    private func openInTerminal(path: String) {
        let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
        var isDir: ObjCBool = false
        guard !trimmed.isEmpty,
              FileManager.default.fileExists(atPath: trimmed, isDirectory: &isDir),
              isDir.boolValue else { return }
        let url = URL(fileURLWithPath: trimmed, isDirectory: true)
        let terminalURL = URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app")
        let config = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.open([url], withApplicationAt: terminalURL, configuration: config)
    }

    private var selectedProjectName: String {
        guard let id = selectedProjectId,
              let project = store.projects.first(where: { $0.id == id }) else {
            return "关联项目"
        }
        return project.name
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
            VStack(alignment: .leading, spacing: 4) {
                Text("今日任务")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(textPrimary)

                Text(Date().formatted(date: .long, time: .omitted))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(textSecondary)
            }

            Spacer()

            Button {
                isProjectPanelPresented = true
            } label: {
                Label("项目", systemImage: "folder")
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 16)
    }

    private var quickEntry: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                TextField("任务标题", text: $title)
                    .textFieldStyle(.roundedBorder)
                    .focused($isTitleFocused)
                    .onSubmit { addTask() }

                HStack(spacing: 0) {
                    ForEach(TaskKind.allCases) { k in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                kind = k
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: k == .visit ? "figure.walk" : "doc.text")
                                    .font(.system(size: 11, weight: .medium))
                                Text(k.displayName)
                                    .font(.system(size: 13, weight: .medium))
                            }
                            .foregroundStyle(kind == k ? .white : .secondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .background(
                    GeometryReader { geo in
                        let count = CGFloat(TaskKind.allCases.count)
                        let index = CGFloat(TaskKind.allCases.firstIndex(of: kind) ?? 0)
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Color.blue)
                            .frame(width: geo.size.width / count)
                            .offset(x: index * geo.size.width / count)
                            .animation(.easeInOut(duration: 0.2), value: kind)
                    }
                )
                .background(Color.gray.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                HStack(spacing: 0) {
                    ForEach(TaskPriority.allCases) { p in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                priority = p
                            }
                        } label: {
                            Text(p.displayName)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(priority == p ? .white : .secondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .background(
                    GeometryReader { geo in
                        let count = CGFloat(TaskPriority.allCases.count)
                        let index = CGFloat(TaskPriority.allCases.firstIndex(of: priority) ?? 0)
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(priorityColor(priority))
                            .frame(width: geo.size.width / count)
                            .offset(x: index * geo.size.width / count)
                            .animation(.easeInOut(duration: 0.2), value: priority)
                    }
                )
                .background(Color.gray.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        usesPlannedTime.toggle()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: usesPlannedTime ? "clock.fill" : "clock")
                            .font(.system(size: 12, weight: .medium))
                        Text("计划时间")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(usesPlannedTime ? .white : .secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(usesPlannedTime ? Color.blue : Color.gray.opacity(0.12))
                    )
                }
                .buttonStyle(.plain)

                if usesPlannedTime {
                    Button {
                        isDatePickerPresented.toggle()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "calendar")
                                .font(.system(size: 11, weight: .medium))
                            Text(plannedAt.formatted(.dateTime.month(.defaultDigits).day().hour().minute()))
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(Color.blue.opacity(0.08))
                        )
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: $isDatePickerPresented) {
                        VStack(spacing: 0) {
                            DatePicker("", selection: $plannedAt, displayedComponents: [.date, .hourAndMinute])
                                .datePickerStyle(.graphical)
                                .labelsHidden()
                        }
                        .padding(12)
                    }
                    .transition(.opacity.combined(with: .move(edge: .leading)))
                }

                Button("添加") {
                    addTask()
                }
                .keyboardShortcut(.return, modifiers: [.command])
                .buttonStyle(.borderedProminent)
            }

            if kind == .visit {
                HStack(spacing: 12) {
                    TextField("走访对象", text: $visitPerson)
                        .textFieldStyle(.roundedBorder)

                    TextField("走访地点", text: $visitLocation)
                        .textFieldStyle(.roundedBorder)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            HStack(spacing: 12) {
                repeatRuleControl

                Menu {
                    Button {
                        selectedProjectId = nil
                    } label: {
                        HStack {
                            Text("不关联项目")
                            if selectedProjectId == nil {
                                Image(systemName: "checkmark")
                            }
                        }
                    }

                    if !store.projects.isEmpty {
                        Divider()
                    }

                    ForEach(store.projects) { project in
                        Button {
                            selectedProjectId = project.id
                        } label: {
                            HStack {
                                Text(project.name)
                                if selectedProjectId == project.id {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: selectedProjectId != nil ? "folder.fill" : "folder")
                            .font(.system(size: 11, weight: .medium))
                        Text(selectedProjectName)
                            .font(.system(size: 13, weight: .medium))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .foregroundStyle(selectedProjectId != nil ? .blue : .secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(selectedProjectId != nil ? Color.blue.opacity(0.08) : Color.gray.opacity(0.12))
                    )
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                TextField("备注", text: $note)
                    .textFieldStyle(.roundedBorder)
            }
        }
        .padding(16)
        .animation(.easeInOut(duration: 0.2), value: kind)
        .animation(.easeInOut(duration: 0.2), value: usesPlannedTime)
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(subtleBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
        .padding(.horizontal, 24)
        .padding(.bottom, 20)
    }

    private func persistenceWarningBand(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.orange)

            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(Color(red: 0.40, green: 0.26, blue: 0.02))
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.orange.opacity(0.12))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.orange.opacity(0.28), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(.horizontal, 24)
        .padding(.bottom, 16)
    }

    private var board: some View {
        HStack(alignment: .top, spacing: 16) {
            ForEach(TaskStatus.allCases) { status in
                boardColumn(status)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
    }

    private func boardColumn(_ status: TaskStatus) -> some View {
        let tasks = store.tasks(in: status)
        let accent = statusAccent(status)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: statusIcon(status))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(accent)

                Text(status.displayName)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(textPrimary)

                Spacer()

                Text("\(tasks.count)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(accent.opacity(0.12))
                    .clipShape(Capsule())
            }
            .padding(.bottom, 4)

            if tasks.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: statusEmptyIcon(status))
                        .font(.system(size: 30))
                        .foregroundStyle(accent.opacity(0.25))
                        .padding(.bottom, 2)

                    Text(statusEmptyText(status))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(tasks) { task in
                            TaskCardView(
                                task: task,
                                projectName: store.projectName(for: task.projectId),
                                projectPath: projectPath(for: task.projectId)
                            )
                                .transition(.asymmetric(
                                    insertion: .opacity.combined(with: .scale(scale: 0.95)),
                                    removal: .opacity
                                ))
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

                                    if let path = projectPath(for: task.projectId),
                                       !path.isEmpty,
                                       FileManager.default.fileExists(atPath: path) {
                                        Divider()

                                        Button {
                                            openInFinder(path: path)
                                        } label: {
                                            Label("在访达中打开", systemImage: "folder")
                                        }

                                        Button {
                                            openInTerminal(path: path)
                                        } label: {
                                            Label("在终端中打开", systemImage: "terminal")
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
                    .padding(.bottom, 8)
                }
            }
        }
        .dropDestination(for: String.self) { taskIds, location in
            moveDroppedTasks(taskIds, to: status, at: location)
        } isTargeted: { _ in }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(statusColumnBg(status))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(accent.opacity(0.1), lineWidth: 1)
        )
    }

    private func addTask() {
        do {
            try withAnimation(.easeInOut(duration: 0.25)) {
                try store.performAndSave {
                    _ = try store.addTask(
                        title: title,
                        kind: kind,
                        priority: priority,
                        repeatRule: repeatRule,
                        plannedAt: usesPlannedTime ? plannedAt : nil,
                        visitPerson: visitPerson,
                        visitLocation: visitLocation,
                        note: note,
                        projectId: selectedProjectId
                    )
                }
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
            try withAnimation(.easeInOut(duration: 0.25)) {
                try store.performAndSave {
                    try store.moveTask(task.id, to: status)
                }
            }
        } catch TaskStoreError.taskNotFound {
            errorMessage = "未找到该任务，状态更新失败。"
        } catch TaskStoreError.persistenceUnavailable {
            errorMessage = "本地存储不可用，任务状态未保存。请先检查本地数据文件或存储路径。"
        } catch {
            errorMessage = "任务状态保存失败，请稍后重试。"
        }
    }

    private func moveDroppedTasks(_ taskIds: [String], to status: TaskStatus, at location: CGPoint = .zero) -> Bool {
        let ids = taskIds.compactMap(UUID.init(uuidString:))
        guard let taskId = ids.first else { return false }

        let isSameColumn = store.tasks.first(where: { $0.id == taskId })?.status == status
        let columnTasks = store.tasks(in: status)
        let targetIndex = estimateDropIndex(location: location, taskCount: columnTasks.count)

        do {
            try withAnimation(.easeInOut(duration: 0.25)) {
                try store.performAndSave {
                    if isSameColumn {
                        try store.reorderTask(taskId, toIndex: targetIndex, in: status)
                    } else {
                        try store.moveTask(taskId, to: status)
                        try store.reorderTask(taskId, toIndex: targetIndex, in: status)
                    }
                }
            }
            return true
        } catch TaskStoreError.taskNotFound {
            errorMessage = "未找到拖拽的任务，操作失败。"
        } catch TaskStoreError.persistenceUnavailable {
            errorMessage = "本地存储不可用，拖拽未保存。"
        } catch {
            errorMessage = "拖拽操作失败，请稍后重试。"
        }
        return false
    }

    private func estimateDropIndex(location: CGPoint, taskCount: Int) -> Int {
        let cardHeight: CGFloat = 90
        let spacing: CGFloat = 12
        let headerHeight: CGFloat = 40
        let y = max(0, location.y - headerHeight)
        let index = Int(y / (cardHeight + spacing))
        return min(index, taskCount)
    }

    private func delete(_ task: BoardTask) {
        do {
            try withAnimation(.easeInOut(duration: 0.25)) {
                try store.performAndSave {
                    try store.deleteTask(task.id)
                }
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
        priority = .medium
        repeatRule = .none
        usesPlannedTime = false
        plannedAt = Date()
        visitPerson = ""
        visitLocation = ""
        note = ""
        selectedProjectId = nil
        isTitleFocused = true
    }

    private func priorityColor(_ p: TaskPriority) -> Color {
        switch p {
        case .high: .red
        case .medium: .orange
        case .low: .blue
        }
    }

    private var repeatRuleControl: some View {
        HStack(spacing: 4) {
            ForEach(TaskRepeatRule.allCases) { rule in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        repeatRule = rule
                    }
                } label: {
                    Text(rule.displayName)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(repeatRule == rule ? Color.blue : Color(white: 0.42))
                        .frame(minWidth: 50)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(repeatRule == rule ? Color.blue.opacity(0.10) : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .stroke(repeatRule == rule ? Color.blue.opacity(0.24) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(Color.blue.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.blue.opacity(0.08), lineWidth: 1)
        )
        .fixedSize()
    }

    private func statusAccent(_ status: TaskStatus) -> Color {
        switch status {
        case .todo: .blue
        case .inProgress: .orange
        case .done: .green
        }
    }

    private func statusIcon(_ status: TaskStatus) -> String {
        switch status {
        case .todo: "tray.full.fill"
        case .inProgress: "bolt.fill"
        case .done: "checkmark.circle.fill"
        }
    }

    private func statusEmptyIcon(_ status: TaskStatus) -> String {
        switch status {
        case .todo: "tray"
        case .inProgress: "bolt"
        case .done: "checkmark.circle"
        }
    }

    private func statusEmptyText(_ status: TaskStatus) -> String {
        switch status {
        case .todo: "暂无待办任务"
        case .inProgress: "暂无进行中任务"
        case .done: "暂无已完成任务"
        }
    }

    private func statusColumnBg(_ status: TaskStatus) -> Color {
        switch status {
        case .todo: Color(red: 0.94, green: 0.955, blue: 0.99)
        case .inProgress: Color(red: 0.99, green: 0.96, blue: 0.93)
        case .done: Color(red: 0.93, green: 0.98, blue: 0.94)
        }
    }
}
