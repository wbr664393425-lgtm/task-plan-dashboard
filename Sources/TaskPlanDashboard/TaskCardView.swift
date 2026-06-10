import AppKit
import SwiftUI
import TaskPlanCore

struct TaskCardView: View {
    let task: BoardTask
    let projectName: String?
    let projectPath: String?
    @State private var isHovered = false
    @State private var errorMessage: String?

    private var hasValidPath: Bool {
        guard let projectPath, !projectPath.isEmpty else { return false }
        return FileManager.default.fileExists(atPath: projectPath)
    }

    private var timeText: String? {
        guard let plannedAt = task.plannedAt else { return nil }
        if Calendar.current.isDateInToday(plannedAt) {
            return plannedAt.formatted(date: .omitted, time: .shortened)
        }
        return plannedAt.formatted(date: .abbreviated, time: .shortened)
    }

    private var priorityAccent: Color {
        switch task.priority {
        case .high: .red
        case .medium: .orange
        case .low: .blue
        }
    }

    private var hasMetadata: Bool {
        timeText != nil
        || (task.kind == .visit && (!task.visitPerson.isEmpty || !task.visitLocation.isEmpty))
        || projectName != nil
    }

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 2)
                .fill(priorityAccent)
                .frame(width: 4)
                .padding(.vertical, 10)
                .padding(.leading, 4)

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    Text(task.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color(white: 0.12))
                        .lineLimit(2)

                    Spacer(minLength: 4)

                    if task.priority != .medium {
                        Text(task.priority.displayName)
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .foregroundStyle(priorityAccent)
                            .background(priorityAccent.opacity(0.1))
                            .clipShape(Capsule())
                    }

                    if task.repeatRule != .none {
                        Text(task.repeatRule.displayName)
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .foregroundStyle(Color.blue)
                            .background(Color.blue.opacity(0.1))
                            .clipShape(Capsule())
                    }

                    Text(task.kind.displayName)
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .foregroundStyle(task.kind == .visit ? Color.blue : Color.gray)
                        .background(task.kind == .visit ? Color.blue.opacity(0.1) : Color.gray.opacity(0.1))
                        .clipShape(Capsule())
                }

                if hasMetadata {
                    VStack(alignment: .leading, spacing: 5) {
                        if let timeText {
                            Label(timeText, systemImage: "clock")
                        }

                        if task.kind == .visit {
                            if !task.visitPerson.isEmpty {
                                Label(task.visitPerson, systemImage: "person")
                            }

                            if !task.visitLocation.isEmpty {
                                Label(task.visitLocation, systemImage: "mappin.and.ellipse")
                            }
                        }

                        if let projectName {
                            Label(projectName, systemImage: "folder")
                        }
                    }
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Color(white: 0.48))
                    .labelStyle(.titleAndIcon)
                }

                if !task.note.isEmpty {
                    Text(task.note)
                        .font(.system(size: 12))
                        .foregroundStyle(Color(white: 0.5))
                        .lineLimit(3)
                }

                if isHovered && hasValidPath {
                    HStack(spacing: 6) {
                        Spacer()

                        Button {
                            openInFinder()
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "folder")
                                    .font(.system(size: 10, weight: .medium))
                                Text("访达")
                                    .font(.system(size: 10, weight: .medium))
                            }
                            .foregroundStyle(.blue)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.blue.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            openInTerminal()
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "terminal")
                                    .font(.system(size: 10, weight: .medium))
                                Text("终端")
                                    .font(.system(size: 10, weight: .medium))
                            }
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.orange.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.black.opacity(isHovered ? 0.1 : 0.05), lineWidth: 1)
        )
        .shadow(
            color: Color.black.opacity(isHovered ? 0.08 : 0.03),
            radius: isHovered ? 8 : 4,
            x: 0,
            y: isHovered ? 3 : 1
        )
        .scaleEffect(isHovered ? 1.008 : 1.0)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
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

    private func openInFinder() {
        guard let projectPath else { return }
        let url = URL(fileURLWithPath: projectPath, isDirectory: true)
        let didOpen = NSWorkspace.shared.open(url)
        if !didOpen {
            errorMessage = "无法在访达中打开该路径，请检查路径是否存在。"
        }
    }

    private func openInTerminal() {
        guard let projectPath else { return }
        let url = URL(fileURLWithPath: projectPath, isDirectory: true)
        let config = NSWorkspace.OpenConfiguration()
        let terminalURL = URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app")
        NSWorkspace.shared.open([url], withApplicationAt: terminalURL, configuration: config) { _, error in
            if error != nil {
                Task { @MainActor in
                    errorMessage = "终端打开失败，请检查终端应用是否可用。"
                }
            }
        }
    }
}
