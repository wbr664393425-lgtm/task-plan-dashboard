import AppKit
import SwiftUI
import TaskPlanCore

struct ProjectPanelView: View {
    @EnvironmentObject private var store: TaskStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var localPath = ""
    @State private var note = ""
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            entryForm
            projectList
        }
        .padding(22)
        .frame(width: 760, height: 560)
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
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("在跟项目")
                    .font(.system(size: 22, weight: .bold))

                Text("维护项目名称、本地路径和备注，任务可在主界面关联项目。")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("关闭") {
                dismiss()
            }
        }
    }

    private var entryForm: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                TextField("项目名称", text: $name)
                    .textFieldStyle(.roundedBorder)

                TextField("本地路径", text: $localPath)
                    .textFieldStyle(.roundedBorder)

                Button("选择") {
                    selectDirectory()
                }
            }

            HStack(spacing: 10) {
                TextField("备注", text: $note)
                    .textFieldStyle(.roundedBorder)

                Button("添加项目") {
                    addProject()
                }
                .buttonStyle(.borderedProminent)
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
    }

    private var projectList: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("项目列表")
                    .font(.system(size: 15, weight: .bold))

                Spacer()

                Text("\(store.projects.count)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            if store.projects.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(store.projects) { project in
                            projectRow(project)
                        }
                    }
                    .padding(.top, 2)
                }
            }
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

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(.blue.opacity(0.55))

            Text("暂无在跟项目")
                .font(.system(size: 14, weight: .medium))

            Text("添加项目后可在任务录入时关联。")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func projectRow(_ project: TrackedProject) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(project.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color(red: 0.08, green: 0.16, blue: 0.28))

                if project.localPath.isEmpty {
                    Text("未设置本地路径")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                } else {
                    Text(project.localPath)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .textSelection(.enabled)
                }

                if !project.note.isEmpty {
                    Text(project.note)
                        .font(.system(size: 12))
                        .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.36))
                        .lineLimit(3)
                }
            }

            Spacer(minLength: 12)

            VStack(spacing: 8) {
                Button("打开路径") {
                    openPath(for: project)
                }

                Button("删除", role: .destructive) {
                    delete(project)
                }
            }
            .fixedSize()
        }
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.blue.opacity(0.12))
        )
    }

    private func selectDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.prompt = "选择"

        if panel.runModal() == .OK, let url = panel.url {
            localPath = url.path
        }
    }

    private func addProject() {
        let trimmedLocalPath = localPath.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            try store.performAndSave {
                _ = try store.addProject(name: name, localPath: trimmedLocalPath, note: trimmedNote)
            }
            resetForm()
        } catch TaskStoreError.emptyProjectName {
            errorMessage = "项目名称不能为空，请填写后再添加。"
        } catch {
            errorMessage = "项目保存失败，请稍后重试。"
        }
    }

    private func openPath(for project: TrackedProject) {
        let trimmedPath = project.localPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPath.isEmpty else {
            errorMessage = "本地路径不能为空，请重新选择。"
            return
        }

        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: trimmedPath, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            errorMessage = "本地路径不存在或不是文件夹，请重新选择。"
            return
        }

        let didOpen = NSWorkspace.shared.open(URL(fileURLWithPath: trimmedPath, isDirectory: true))
        if !didOpen {
            errorMessage = "本地路径打开失败，请检查文件夹权限或重新选择。"
        }
    }

    private func delete(_ project: TrackedProject) {
        do {
            try store.performAndSave {
                try store.deleteProject(project.id)
            }
        } catch TaskStoreError.projectNotFound {
            errorMessage = "未找到该项目，删除失败。"
        } catch {
            errorMessage = "项目删除保存失败，请稍后重试。"
        }
    }

    private func resetForm() {
        name = ""
        localPath = ""
        note = ""
    }
}
