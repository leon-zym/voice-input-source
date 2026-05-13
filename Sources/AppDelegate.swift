import Cocoa
import AVFoundation
import Speech

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let fnKeyMonitor = FnKeyMonitor()
    private let audioRecorder = AudioRecorder()
    private let speechEngine = SpeechEngine()
    private let textInjector = TextInjector()
    private let llmRefiner = LLMRefiner()
    private let hudPanel = HUDPanelController()
    private var settingsWindowController: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupStatusBar()
        requestPermissions()
        fnKeyMonitor.onFnDown = { [weak self] in self?.startRecording() }
        fnKeyMonitor.onFnUp = { [weak self] in self?.stopRecording() }
        fnKeyMonitor.start()
    }

    private func requestPermissions() {
        AVCaptureDevice.requestAccess(for: .audio) { _ in }
        SFSpeechRecognizer.requestAuthorization { _ in }
    }

    // MARK: - Status Bar

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "mic.circle", accessibilityDescription: "Voice Input")
        }
        statusItem.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let langMenu = NSMenu()
        let languages: [(String, String)] = [
            ("English", "en-US"),
            ("简体中文", "zh-CN"),
            ("繁體中文", "zh-TW"),
            ("日本語", "ja-JP"),
            ("한국어", "ko-KR"),
        ]
        let currentLocale = LanguageManager.shared.currentLocaleIdentifier
        for (title, locale) in languages {
            let item = NSMenuItem(title: title, action: #selector(languageSelected(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = locale
            item.state = (locale == currentLocale) ? .on : .off
            langMenu.addItem(item)
        }
        let langItem = NSMenuItem(title: "Language", action: nil, keyEquivalent: "")
        langItem.submenu = langMenu
        menu.addItem(langItem)

        let llmMenu = NSMenu()
        let enableItem = NSMenuItem(
            title: "Enabled",
            action: #selector(toggleLLM(_:)),
            keyEquivalent: ""
        )
        enableItem.target = self
        enableItem.state = LLMSettings.shared.isEnabled ? .on : .off
        llmMenu.addItem(enableItem)
        llmMenu.addItem(NSMenuItem.separator())
        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openLLMSettings(_:)), keyEquivalent: "")
        settingsItem.target = self
        llmMenu.addItem(settingsItem)
        let llmItem = NSMenuItem(title: "LLM Refinement", action: nil, keyEquivalent: "")
        llmItem.submenu = llmMenu
        menu.addItem(llmItem)

        menu.addItem(NSMenuItem.separator())
        let quitItem = NSMenuItem(title: "Quit Voice Input", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        return menu
    }

    @objc private func languageSelected(_ sender: NSMenuItem) {
        guard let locale = sender.representedObject as? String else { return }
        LanguageManager.shared.currentLocaleIdentifier = locale
        statusItem.menu = buildMenu()
    }

    @objc private func toggleLLM(_ sender: NSMenuItem) {
        LLMSettings.shared.isEnabled.toggle()
        statusItem.menu = buildMenu()
    }

    @objc private func openLLMSettings(_ sender: NSMenuItem) {
        if settingsWindowController == nil {
            settingsWindowController = SettingsWindowController()
        }
        settingsWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Recording

    private func startRecording() {
        DispatchQueue.main.async { [self] in
            hudPanel.show(text: "Listening…")
            speechEngine.onPartialResult = { [weak self] text in
                DispatchQueue.main.async { self?.hudPanel.updateText(text) }
            }
            audioRecorder.onAudioLevel = { [weak self] level in
                DispatchQueue.main.async { self?.hudPanel.updateAudioLevel(level) }
            }
            audioRecorder.onAudioBuffer = { [weak self] buffer in
                self?.speechEngine.appendBuffer(buffer)
            }
            do {
                let locale = LanguageManager.shared.currentLocaleIdentifier
                try speechEngine.start(locale: locale)
                try audioRecorder.startRecording()
            } catch {
                print("Failed to start recording: \(error)")
                hudPanel.dismiss()
            }
        }
    }

    private func stopRecording() {
        DispatchQueue.main.async { [self] in
            audioRecorder.stopRecording()
            speechEngine.stop { [weak self] finalText in
                DispatchQueue.main.async {
                    self?.handleTranscriptionResult(finalText)
                }
            }
        }
    }

    private func handleTranscriptionResult(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            hudPanel.dismiss()
            return
        }

        let settings = LLMSettings.shared
        if settings.isEnabled && settings.isConfigured {
            hudPanel.updateText("Refining…")
            llmRefiner.refine(text: trimmed) { [weak self] refined in
                DispatchQueue.main.async {
                    let result = refined ?? trimmed
                    self?.hudPanel.updateText(result)
                    self?.hudPanel.dismissAfterDelay(0.4)
                    self?.textInjector.inject(text: result)
                }
            }
        } else {
            hudPanel.dismissAfterDelay(0.3)
            textInjector.inject(text: trimmed)
        }
    }
}
