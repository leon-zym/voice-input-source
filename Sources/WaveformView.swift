import Cocoa

final class WaveformView: NSView {
    private let barCount = 5
    private let barWeights: [CGFloat] = [0.5, 0.8, 1.0, 0.75, 0.55]
    private let barSpacing: CGFloat = 3
    private let barWidth: CGFloat = 4
    private let minBarHeight: CGFloat = 4
    private let attackRate: Float = 0.40
    private let releaseRate: Float = 0.15
    private let jitterRange: Float = 0.04

    private var smoothedLevel: Float = 0
    private var barHeights: [CGFloat] = [0, 0, 0, 0, 0]
    private var displayLink: CVDisplayLink?
    private var currentLevel: Float = 0

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        startDisplayLink()
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit {
        stopDisplayLink()
    }

    func updateLevel(_ level: Float) {
        currentLevel = level
    }

    func resetLevel() {
        currentLevel = 0
        smoothedLevel = 0
        barHeights = Array(repeating: 0, count: barCount)
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }

        let totalBarWidth = CGFloat(barCount) * barWidth + CGFloat(barCount - 1) * barSpacing
        let startX = (bounds.width - totalBarWidth) / 2

        for i in 0..<barCount {
            let h = max(minBarHeight, barHeights[i] * bounds.height)
            let x = startX + CGFloat(i) * (barWidth + barSpacing)
            let y = (bounds.height - h) / 2
            let rect = NSRect(x: x, y: y, width: barWidth, height: h)
            let path = NSBezierPath(roundedRect: rect, xRadius: barWidth / 2, yRadius: barWidth / 2)
            ctx.setFillColor(NSColor.white.withAlphaComponent(0.9).cgColor)
            path.fill()
        }
    }

    private func tick() {
        let level = currentLevel
        if level > smoothedLevel {
            smoothedLevel += (level - smoothedLevel) * attackRate
        } else {
            smoothedLevel += (level - smoothedLevel) * releaseRate
        }

        for i in 0..<barCount {
            let weight = barWeights[i]
            let jitter = 1.0 + CGFloat(Float.random(in: -jitterRange...jitterRange))
            barHeights[i] = CGFloat(smoothedLevel) * weight * jitter
        }

        DispatchQueue.main.async { [weak self] in
            self?.needsDisplay = true
        }
    }

    private func startDisplayLink() {
        CVDisplayLinkCreateWithActiveCGDisplays(&displayLink)
        guard let displayLink = displayLink else { return }

        let callback: CVDisplayLinkOutputCallback = { _, _, _, _, _, userInfo -> CVReturn in
            guard let userInfo = userInfo else { return kCVReturnSuccess }
            let view = Unmanaged<WaveformView>.fromOpaque(userInfo).takeUnretainedValue()
            view.tick()
            return kCVReturnSuccess
        }

        CVDisplayLinkSetOutputCallback(displayLink, callback, Unmanaged.passUnretained(self).toOpaque())
        CVDisplayLinkStart(displayLink)
    }

    private func stopDisplayLink() {
        guard let link = displayLink else { return }
        CVDisplayLinkStop(link)
        displayLink = nil
    }
}
