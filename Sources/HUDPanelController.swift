import Cocoa

final class HUDPanelController {
    private var panel: NSPanel?
    private var contentView: HUDContentView?
    private var dismissWorkItem: DispatchWorkItem?

    func show(text: String) {
        dismissWorkItem?.cancel()

        if panel == nil {
            createPanel()
        }
        guard let panel = panel, let contentView = contentView, let screen = NSScreen.main else { return }

        contentView.setText(text)
        contentView.resetAudioLevel()

        let desiredWidth = contentView.desiredWidth()
        let targetFrame = NSRect(
            x: (screen.frame.width - desiredWidth) / 2,
            y: 60,
            width: desiredWidth,
            height: 56
        )

        let startFrame = NSRect(
            x: targetFrame.midX - 40,
            y: targetFrame.origin.y - 5,
            width: 80,
            height: 56
        )
        panel.setFrame(startFrame, display: false)
        panel.alphaValue = 0
        panel.setIsVisible(true)
        panel.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.35
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.175, 0.885, 0.32, 1.275)
            panel.animator().setFrame(targetFrame, display: true)
            panel.animator().alphaValue = 1
        }
    }

    func updateText(_ text: String) {
        contentView?.setText(text)
        animateLayout()
    }

    func updateAudioLevel(_ level: Float) {
        contentView?.updateAudioLevel(level)
    }

    func dismiss() {
        dismissWorkItem?.cancel()
        guard let panel = panel else { return }

        let currentFrame = panel.frame
        let shrunkFrame = NSRect(
            x: currentFrame.midX - 40,
            y: currentFrame.origin.y,
            width: 80,
            height: 56
        )

        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.22
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().setFrame(shrunkFrame, display: true)
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            panel.setIsVisible(false)
            self?.panel = nil
            self?.contentView = nil
        })
    }

    func dismissAfterDelay(_ delay: TimeInterval) {
        dismissWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.dismiss()
        }
        dismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func createPanel() {
        let contentView = HUDContentView()
        self.contentView = contentView

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 260, height: 56),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isMovableByWindowBackground = false
        panel.hidesOnDeactivate = false
        panel.contentView = contentView

        self.panel = panel
    }

    private func animateLayout() {
        guard let panel = panel, let contentView = contentView, let screen = NSScreen.main else { return }
        let desiredWidth = contentView.desiredWidth()
        let frame = NSRect(
            x: (screen.frame.width - desiredWidth) / 2,
            y: 60,
            width: desiredWidth,
            height: 56
        )
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.25
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(frame, display: true)
        }
    }
}
