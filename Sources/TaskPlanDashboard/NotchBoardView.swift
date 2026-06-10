import AppKit
import SwiftUI
import TaskPlanCore

enum NotchMetrics {
    static let horizontalPadding: CGFloat = 14
    static let bottomPadding: CGFloat = 16

    static func panelWidth(for visibleWidth: CGFloat) -> CGFloat {
        visibleWidth + horizontalPadding * 2
    }
}

@MainActor
final class NotchPresentation: ObservableObject {
    @Published var isExpanded = false
    @Published var notchWidth: CGFloat = 200
    @Published var notchHeight: CGFloat = 32
    @Published var visibleWidth: CGFloat = 200
    @Published var visibleHeight: CGFloat = 300
}

struct NotchBoardView: View {
    @ObservedObject var presentation: NotchPresentation
    @EnvironmentObject private var store: TaskStore
    var onOpenMainWindow: () -> Void = {}
    @State private var errorMessage: String?

    private var inProgressTasks: [BoardTask] { store.tasks(in: .inProgress) }
    private var todoTasks: [BoardTask] { store.tasks(in: .todo) }
    private var doneCount: Int { store.tasks(in: .done).count }
    private var pendingCount: Int { inProgressTasks.count + todoTasks.count }

    private var currentWidth: CGFloat {
        presentation.isExpanded ? presentation.visibleWidth : presentation.notchWidth
    }

    private var currentHeight: CGFloat {
        presentation.isExpanded ? presentation.visibleHeight : presentation.notchHeight
    }

    private var panelShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: presentation.isExpanded ? 4 : 10,
            bottomLeadingRadius: presentation.isExpanded ? 24 : 12,
            bottomTrailingRadius: presentation.isExpanded ? 24 : 12,
            topTrailingRadius: presentation.isExpanded ? 4 : 10,
            style: .continuous
        )
    }

    var body: some View {
        ZStack(alignment: .top) {
            panelShape
                .fill(.black)
                .overlay(
                    panelShape
                        .fill(.ultraThinMaterial)
                        .opacity(0.25)
                )
                .overlay(
                    panelShape.stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
                .frame(width: currentWidth, height: currentHeight)

            content
                .frame(width: presentation.visibleWidth, alignment: .top)
                .frame(width: currentWidth, height: currentHeight, alignment: .top)
                .clipShape(panelShape)
                .opacity(presentation.isExpanded ? 1 : 0)
        }
        .frame(
            width: NotchMetrics.panelWidth(for: presentation.visibleWidth),
            height: presentation.visibleHeight + NotchMetrics.bottomPadding,
            alignment: .top
        )
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: presentation.isExpanded)
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: presentation.visibleHeight)
        .environment(\.colorScheme, .dark)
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

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            if pendingCount == 0 {
                emptyState
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12) {
                        if !inProgressTasks.isEmpty {
                            section(title: "进行中", icon: "bolt.fill", accent: .orange, tasks: inProgressTasks)
                        }
                        if !todoTasks.isEmpty {
                            section(title: "待办", icon: "tray.full.fill", accent: .blue, tasks: todoTasks)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 10)
                }
            }

            footer
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text("未完成任务")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Spacer()

            Text("\(pendingCount)")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.white.opacity(0.16))
                .clipShape(Capsule())
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 6)
    }

    private func section(title: String, icon: String, accent: Color, tasks: [BoardTask]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(accent)
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                Text("\(tasks.count)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.3))
            }
            .padding(.leading, 2)

            VStack(spacing: 6) {
                ForEach(tasks) { task in
                    NotchTaskRow(
                        task: task,
                        projectName: store.projectName(for: task.projectId),
                        timeText: timeText(for: task),
                        onComplete: { complete(task) }
                    )
                    .transition(.asymmetric(
                        insertion: .opacity,
                        removal: .opacity.combined(with: .move(edge: .trailing))
                    ))
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 34))
                .foregroundStyle(Color.green.opacity(0.7))
            Text("全部完成啦")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
            Text("没有待处理的任务")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }

    private var footer: some View {
        HStack(spacing: 5) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.4))
            Text("已完成 \(doneCount)")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))

            Spacer()

            Button {
                onOpenMainWindow()
            } label: {
                Image(systemName: "macwindow")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))
            }
            .buttonStyle(.plain)
            .help("打开主窗口")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.05))
    }

    private func complete(_ task: BoardTask) {
        do {
            try withAnimation(.easeInOut(duration: 0.25)) {
                try store.performAndSave {
                    try store.moveTask(task.id, to: .done)
                }
            }
        } catch TaskStoreError.taskNotFound {
            errorMessage = "未找到该任务，完成操作失败。"
        } catch TaskStoreError.persistenceUnavailable {
            errorMessage = "本地存储不可用，任务状态未保存。"
        } catch {
            errorMessage = "任务完成失败，请稍后重试。"
        }
    }

    private func timeText(for task: BoardTask) -> String? {
        guard let plannedAt = task.plannedAt else { return nil }
        if Calendar.current.isDateInToday(plannedAt) {
            return "今天 " + plannedAt.formatted(date: .omitted, time: .shortened)
        }
        if Calendar.current.isDateInTomorrow(plannedAt) {
            return "明天 " + plannedAt.formatted(date: .omitted, time: .shortened)
        }
        return plannedAt.formatted(.dateTime.month().day().hour().minute())
    }
}

private struct NotchTaskRow: View {
    let task: BoardTask
    let projectName: String?
    let timeText: String?
    let onComplete: () -> Void

    @State private var isHovered = false

    private var priorityColor: Color {
        switch task.priority {
        case .high: Color(red: 1.0, green: 0.42, blue: 0.42)
        case .medium: Color(red: 1.0, green: 0.7, blue: 0.35)
        case .low: Color(red: 0.45, green: 0.7, blue: 1.0)
        }
    }

    private var statusIcon: String {
        task.status == .inProgress ? "play.circle.fill" : "circle"
    }

    private var hasSubInfo: Bool {
        timeText != nil || projectName != nil || task.repeatRule != .none
    }

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 2)
                .fill(priorityColor)
                .frame(width: 3)

            Image(systemName: statusIcon)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(task.status == .inProgress ? Color(red: 1.0, green: 0.7, blue: 0.35) : .white.opacity(0.35))

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                if hasSubInfo {
                    HStack(spacing: 8) {
                        if let timeText {
                            Label(timeText, systemImage: "clock")
                        }
                        if let projectName {
                            Label(projectName, systemImage: "folder")
                        }
                        if task.repeatRule != .none {
                            Label(task.repeatRule.displayName, systemImage: "arrow.triangle.2.circlepath")
                        }
                    }
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
                    .labelStyle(.titleAndIcon)
                    .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            if task.priority != .medium {
                Text(task.priority.displayName)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(priorityColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(priorityColor.opacity(0.15))
                    .clipShape(Capsule())
            }

            if isHovered {
                Button {
                    onComplete()
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Color.green.opacity(0.85))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .help("标记完成")
                .transition(.opacity.combined(with: .scale))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(isHovered ? 0.1 : 0.04))
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .onHover { isHovered = $0 }
    }
}
