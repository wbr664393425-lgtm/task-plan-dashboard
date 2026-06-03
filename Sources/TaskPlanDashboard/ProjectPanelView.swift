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

    private let themeBg = Color(red: 0.97, green: 0.98, blue: 1.0)
    private let cardBg = Color.white
    private let columnBg = Color(red: 0.94, green: 0.965, blue: 0.995)
    private let subtleBorder = Color.blue.opacity(0.08)
    private let textPrimary = Color(white: 0.15)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            entryForm
            projectList
        }
        .padding(24)
        .frame(width: 800, height: 600)
        .background(themeBg)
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
            VStack(alignment: .leading, spacing: 6) {
                Text("在跟项目")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(textPrimary)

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
            HStack(spacing: 12) {
                TextField("项目名称", text: $name)
                    .textFieldStyle(.roundedBorder)

                TextField("本地路径", text: $localPath)
                    .textFieldStyle(.roundedBorder)

                Button("选择") {
                    selectDirectory()
                }
            }

            HStack(spacing: 12) {
                TextField("备注", text: $note)
                    .textFieldStyle(.roundedBorder)

                Button("添加项目") {
                    addProject()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(16)
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(subtleBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
    }

    private var projectList: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("项目列表")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(textPrimary)

                Spacer()

                Text("\(store.projects.count)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.blue.opacity(0.15))
                    .clipShape(Capsule())
            }

            if store.projects.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(store.projects) { project in
                            projectRow(project)
                        }
                    }
                    .padding(.top, 2)
                    .padding(.bottom, 8)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(columnBg)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(subtleBorder, lineWidth: 1)
        )
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 34, weight: .regular))
                .foregroundStyle(Color.blue.opacity(0.6))
                .padding(.bottom, 4)

            Text("暂无在跟项目")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(textPrimary)

            Text("添加项目后可在任务录入时关联。")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func projectRow(_ project: TrackedProject) -> some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(project.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(textPrimary)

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
                        .foregroundStyle(Color(red: 0.3, green: 0.35, blue: 0.4))
                        .lineLimit(3)
                        .padding(.top, 2)
                }
            }

            Spacer(minLength: 16)

            VStack(spacing: 10) {
                Button("打开路径") {
                    openPath(for: project)
                }

                Button("删除", role: .destructive) {
                    delete(project)
                }
            }
            .fixedSize()
        }
        .padding(14)
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(subtleBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 1)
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
