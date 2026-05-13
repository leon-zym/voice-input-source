import Cocoa

final class HUDContentView: NSView {
    private let visualEffect: NSVisualEffectView
    private let waveformView: WaveformView
    private let textLabel: NSTextField

    private let capsuleHeight: CGFloat = 56
    private let cornerRadius: CGFloat = 28
    private let waveformSize = NSSize(width: 44, height: 32)
    private let horizontalPadding: CGFloat = 20
    private let spacing: CGFloat = 12
    private let textMinWidth: CGFloat = 160
    private let textMaxWidth: CGFloat = 560

    override init(frame: NSRect) {
        visualEffect = NSVisualEffectView()
        waveformView = WaveformView(frame: NSRect(origin: .zero, size: NSSize(width: 44, height: 32)))
        textLabel = NSTextField(labelWithString: "")

        super.init(frame: NSRect(x: 0, y: 0, width: 260, height: 56))
        wantsLayer = true

        visualEffect.material = .hudWindow
        visualEffect.state = .active
        visualEffect.blendingMode = .behindWindow
        visualEffect.wantsLayer = true
        visualEffect.translatesAutoresizingMaskIntoConstraints = false
        addSubview(visualEffect)

        visualEffect.layer?.cornerRadius = cornerRadius
        visualEffect.layer?.masksToBounds = true
        visualEffect.layer?.cornerCurve = .continuous

        waveformView.translatesAutoresizingMaskIntoConstraints = false
        visualEffect.addSubview(waveformView)

        textLabel.font = .systemFont(ofSize: 14, weight: .medium)
        textLabel.textColor = .white
        textLabel.lineBreakMode = .byTruncatingTail
        textLabel.maximumNumberOfLines = 1
        textLabel.translatesAutoresizingMaskIntoConstraints = false
        visualEffect.addSubview(textLabel)

        NSLayoutConstraint.activate([
            visualEffect.leadingAnchor.constraint(equalTo: leadingAnchor),
            visualEffect.trailingAnchor.constraint(equalTo: trailingAnchor),
            visualEffect.topAnchor.constraint(equalTo: topAnchor),
            visualEffect.bottomAnchor.constraint(equalTo: bottomAnchor),

            waveformView.leadingAnchor.constraint(equalTo: visualEffect.leadingAnchor, constant: horizontalPadding),
            waveformView.centerYAnchor.constraint(equalTo: visualEffect.centerYAnchor),
            waveformView.widthAnchor.constraint(equalToConstant: waveformSize.width),
            waveformView.heightAnchor.constraint(equalToConstant: waveformSize.height),

            textLabel.leadingAnchor.constraint(equalTo: waveformView.trailingAnchor, constant: spacing),
            textLabel.trailingAnchor.constraint(equalTo: visualEffect.trailingAnchor, constant: -horizontalPadding),
            textLabel.centerYAnchor.constraint(equalTo: visualEffect.centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        visualEffect.layer?.cornerRadius = cornerRadius
        visualEffect.layer?.masksToBounds = true
    }

    func setText(_ text: String) {
        textLabel.stringValue = text
    }

    func updateAudioLevel(_ level: Float) {
        waveformView.updateLevel(level)
    }

    func resetAudioLevel() {
        waveformView.resetLevel()
    }

    func desiredWidth() -> CGFloat {
        let textWidth = textLabel.attributedStringValue.size().width + 8
        let clampedTextWidth = max(textMinWidth, min(textMaxWidth, textWidth))
        return horizontalPadding + waveformSize.width + spacing + clampedTextWidth + horizontalPadding
    }
}
