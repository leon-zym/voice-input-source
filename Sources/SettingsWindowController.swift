import Cocoa

final class SettingsWindowController: NSWindowController, NSTextFieldDelegate {
    private var baseURLField: NSTextField!
    private var apiKeyField: NSTextField!
    private var modelField: NSTextField!
    private var testButton: NSButton!
    private var saveButton: NSButton!
    private var statusLabel: NSTextField!

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 260),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: true
        )
        window.title = "LLM Refinement Settings"
        window.center()
        window.isReleasedWhenClosed = false
        self.init(window: window)
        setupUI()
        loadSettings()
    }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        let padding: CGFloat = 20
        let labelWidth: CGFloat = 100
        let fieldHeight: CGFloat = 24
        var y: CGFloat = 210

        func addRow(label: String, field: NSTextField) {
            let lbl = NSTextField(labelWithString: label)
            lbl.frame = NSRect(x: padding, y: y, width: labelWidth, height: fieldHeight)
            lbl.alignment = .right
            lbl.font = .systemFont(ofSize: 13)
            contentView.addSubview(lbl)

            field.frame = NSRect(x: padding + labelWidth + 8, y: y, width: 480 - padding * 2 - labelWidth - 8, height: fieldHeight)
            field.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
            contentView.addSubview(field)

            y -= 40
        }

        baseURLField = NSTextField()
        baseURLField.placeholderString = "https://api.openai.com/v1"
        addRow(label: "API Base URL:", field: baseURLField)

        apiKeyField = NSTextField()
        apiKeyField.placeholderString = "sk-..."
        addRow(label: "API Key:", field: apiKeyField)

        modelField = NSTextField()
        modelField.placeholderString = "gpt-4o-mini"
        addRow(label: "Model:", field: modelField)

        y -= 10

        testButton = NSButton(title: "Test", target: self, action: #selector(testConnection))
        testButton.frame = NSRect(x: padding + labelWidth + 8, y: y, width: 80, height: 32)
        testButton.bezelStyle = .rounded
        contentView.addSubview(testButton)

        saveButton = NSButton(title: "Save", target: self, action: #selector(saveSettings))
        saveButton.frame = NSRect(x: padding + labelWidth + 100, y: y, width: 80, height: 32)
        saveButton.bezelStyle = .rounded
        saveButton.keyEquivalent = "\r"
        contentView.addSubview(saveButton)

        statusLabel = NSTextField(labelWithString: "")
        statusLabel.frame = NSRect(x: padding + labelWidth + 190, y: y + 6, width: 180, height: fieldHeight)
        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.textColor = .secondaryLabelColor
        contentView.addSubview(statusLabel)
    }

    private func loadSettings() {
        let s = LLMSettings.shared
        baseURLField.stringValue = s.apiBaseURL
        apiKeyField.stringValue = s.apiKey
        modelField.stringValue = s.model
    }

    @objc private func saveSettings() {
        let s = LLMSettings.shared
        s.apiBaseURL = baseURLField.stringValue
        s.apiKey = apiKeyField.stringValue
        s.model = modelField.stringValue
        statusLabel.textColor = .systemGreen
        statusLabel.stringValue = "Saved"
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            self?.statusLabel.stringValue = ""
        }
    }

    @objc private func testConnection() {
        saveSettings()
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.stringValue = "Testing…"
        testButton.isEnabled = false

        LLMRefiner().testConnection { [weak self] success, message in
            DispatchQueue.main.async {
                self?.testButton.isEnabled = true
                self?.statusLabel.textColor = success ? .systemGreen : .systemRed
                self?.statusLabel.stringValue = message
            }
        }
    }
}
