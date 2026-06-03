import AppKit
import SwiftUI
import TaskPlanCore

@MainActor
final class NotchHoverController: NSObject, ObservableObject {
    private var panel: NSPanel?
    private var pollTimer: Timer?
    private weak var store: TaskStore?
    private var isShown = false
    private var hideWorkItem: DispatchWorkItem?
    private var orderOutWorkItem: DispatchWorkItem?

    private let presentation = NotchPresentation()

    func start(store: TaskStore) {
        guard self.store == nil else { return }
        self.store = store

        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(
            timeInterval: 0.12,
            target: self,
            selector: #selector(handleTick),
            userInfo: nil,
            repeats: true
        )
    }

    @objc nonisolated private func handleTick() {
        MainActor.assumeIsolated {
            self.tick()
        }
    }

    private func tick() {
        let mouse = NSEvent.mouseLocation

        if isShown {
            if isMouseInsidePanel(mouse) || isInTriggerZone(mouse) {
                cancelHide()
            } else {
                scheduleHide()
            }
        } else if isInTriggerZone(mouse) {
            show()
        }
    }

    // MARK: - 刘海区域检测

    private func notchScreen() -> NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main
    }

    private func notchRect(on screen: NSScreen) -> CGRect {
        let frame = screen.frame
        let topInset = screen.safeAreaInsets.top
        let height = topInset > 0 ? topInset : 12

        let leftMaxX = screen.auxiliaryTopLeftArea?.maxX ?? (frame.midX - 100)
        let rightMinX = screen.auxiliaryTopRightArea?.minX ?? (frame.midX + 100)
        let width = max(80, rightMinX - leftMaxX)

        return CGRect(x: leftMaxX, y: frame.maxY - height, width: width, height: height)
    }

    private func isInTriggerZone(_ point: CGPoint) -> Bool {
        guard let screen = notchScreen() else { return false }
        let rect = notchRect(on: screen)
        let expanded = CGRect(
            x: rect.minX - 12,
            y: rect.minY - 6,
            width: rect.width + 24,
            height: rect.height + 6
        )
        return expanded.contains(point)
    }

    private func isMouseInsidePanel(_ point: CGPoint) -> Bool {
        guard isShown, let panel else { return false }
        return panel.frame.insetBy(dx: -8, dy: -8).contains(point)
    }

    private func topEdge(on screen: NSScreen) -> CGFloat {
        // 刘海底部下沿；无刘海时贴菜单栏底部
        screen.frame.maxY - screen.safeAreaInsets.top
    }

    // MARK: - 显示 / 收起

    private func show() {
        guard let store, let screen = notchScreen() else { return }
        cancelHide()
        cancelOrderOut()
        isShown = true

        let panel = ensurePanel(store: store)
        let visibleHeight = estimatedVisibleHeight()
        let notch = notchRect(on: screen)
        let visibleWidth = max(notch.width, 190)
        let panelW = NotchMetrics.panelWidth(for: visibleWidth)
        let panelH = visibleHeight + NotchMetrics.bottomPadding

        let screenFrame = screen.frame
        let top = topEdge(on: screen)
        let targetX = screenFrame.midX - panelW / 2
        let y = top - panelH

        panel.setFrame(
            CGRect(x: targetX, y: y, width: panelW, height: panelH),
            display: true
        )

        // 起始：从刘海尺寸开始，展开后宽度与刘海一致
        presentation.notchWidth = notch.width
        presentation.notchHeight = max(notch.height, 14)
        presentation.visibleWidth = visibleWidth
        presentation.visibleHeight = visibleHeight
        presentation.isExpanded = false

        panel.alphaValue = 1
        panel.orderFrontRegardless()

        // 下一帧触发弹性展开
        DispatchQueue.main.async { [weak self] in
            self?.presentation.isExpanded = true
        }
    }

    private func hide() {
        guard isShown else { return }
        isShown = false
        presentation.isExpanded = false
        scheduleOrderOut()
    }

    private func scheduleOrderOut() {
        cancelOrderOut()
        let item = DispatchWorkItem { [weak self] in
            self?.orderOutWorkItem = nil
            guard let self, !self.isShown else { return }
            self.panel?.orderOut(nil)
        }
        orderOutWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: item)
    }

    private func cancelOrderOut() {
        orderOutWorkItem?.cancel()
        orderOutWorkItem = nil
    }

    private func estimatedVisibleHeight() -> CGFloat {
        guard let store else { return 300 }
        let inProgress = store.tasks(in: .inProgress)
        let todo = store.tasks(in: .todo)
        let total = inProgress.count + todo.count

        let headerHeight: CGFloat = 42
        let footerHeight: CGFloat = 42
        let contentVerticalPadding: CGFloat = 24

        if total == 0 {
            return headerHeight + 148 + footerHeight
        }

        func rowHeight(_ task: BoardTask) -> CGFloat {
            (task.plannedAt != nil || task.projectId != nil) ? 49 : 33
        }

        func sectionHeight(_ tasks: [BoardTask]) -> CGFloat {
            guard !tasks.isEmpty else { return 0 }
            let rows = tasks.reduce(CGFloat(0)) { $0 + rowHeight($1) }
            let spacing = CGFloat(max(0, tasks.count - 1)) * 6
            return 22 + rows + spacing
        }

        var sections = sectionHeight(inProgress) + sectionHeight(todo)
        if !inProgress.isEmpty && !todo.isEmpty {
            sections += 14
        }

        let raw = headerHeight + contentVerticalPadding + sections + footerHeight
        let maxHeight = (notchScreen()?.frame.height ?? 900) * 0.7
        return min(max(raw, 150), maxHeight)
    }

    private func scheduleHide() {
        guard hideWorkItem == nil else { return }
        let item = DispatchWorkItem { [weak self] in
            self?.hideWorkItem = nil
            self?.hide()
        }
        hideWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: item)
    }

    private func cancelHide() {
        hideWorkItem?.cancel()
        hideWorkItem = nil
    }

    // MARK: - 面板构建

    private func ensurePanel(store: TaskStore) -> NSPanel {
        if let panel { return panel }

        let panel = NSPanel(
            contentRect: CGRect(x: 0, y: 0, width: 240, height: 320),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hasShadow = false
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = false
        panel.animationBehavior = .none

        let rootView = NotchBoardView(
            presentation: presentation,
            onOpenMainWindow: { [weak self] in
                self?.openMainWindow()
            }
        )
        .environmentObject(store)

        let hosting = NSHostingView(rootView: rootView)
        hosting.autoresizingMask = [.width, .height]
        panel.contentView = hosting

        self.panel = panel
        return panel
    }

    private func openMainWindow() {
        hide()
        NSApp.activate(ignoringOtherApps: true)
        for window in NSApp.windows where !(window is NSPanel) {
            window.makeKeyAndOrderFront(nil)
            return
        }
    }
}
