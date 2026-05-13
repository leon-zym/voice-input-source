import Cocoa
import Carbon

final class TextInjector {
    func inject(text: String) {
        let pasteboard = NSPasteboard.general
        let previousContents = pasteboard.pasteboardItems?.compactMap { item -> [String: Data]? in
            var dict = [String: Data]()
            for type in item.types {
                if let data = item.data(forType: type) {
                    dict[type.rawValue] = data
                }
            }
            return dict.isEmpty ? nil : dict
        } ?? []

        let originalInputSource = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue()
        let needsSwitch = isCJKInputSourceActive()

        if needsSwitch {
            switchToASCIIInput()
            usleep(50_000)
        }

        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        simulateCmdV()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if needsSwitch, let original = originalInputSource {
                TISSelectInputSource(original)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                self.restorePasteboard(previousContents, to: pasteboard)
            }
        }
    }

    private func isCJKInputSourceActive() -> Bool {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
              let idPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else {
            return false
        }
        let sourceID = Unmanaged<CFString>.fromOpaque(idPtr).takeUnretainedValue() as String
        let cjkPrefixes = [
            "com.apple.inputmethod.SCIM",
            "com.apple.inputmethod.TCIM",
            "com.apple.inputmethod.Korean",
            "com.apple.inputmethod.Japanese",
            "com.apple.inputmethod.ChineseHandwriting",
            "com.sogou.inputmethod",
            "com.baidu.inputmethod",
            "com.tencent.inputmethod",
        ]
        return cjkPrefixes.contains(where: { sourceID.hasPrefix($0) })
    }

    private func switchToASCIIInput() {
        let criteria = [
            kTISPropertyInputSourceCategory!: kTISCategoryKeyboardInputSource!,
            kTISPropertyInputSourceType!: kTISTypeKeyboardLayout!,
        ] as CFDictionary
        guard let sourceList = TISCreateInputSourceList(criteria, false)?.takeRetainedValue() as? [TISInputSource] else { return }

        for source in sourceList {
            guard let idPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { continue }
            let sourceID = Unmanaged<CFString>.fromOpaque(idPtr).takeUnretainedValue() as String
            if sourceID == "com.apple.keylayout.ABC" || sourceID == "com.apple.keylayout.US" {
                TISSelectInputSource(source)
                return
            }
        }
        if let first = sourceList.first {
            TISSelectInputSource(first)
        }
    }

    private func simulateCmdV() {
        let source = CGEventSource(stateID: .hidSystemState)
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true)
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
        keyDown?.flags = .maskCommand
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cgAnnotatedSessionEventTap)
        keyUp?.post(tap: .cgAnnotatedSessionEventTap)
    }

    private func restorePasteboard(_ contents: [[String: Data]], to pasteboard: NSPasteboard) {
        guard !contents.isEmpty else { return }
        pasteboard.clearContents()
        for itemDict in contents {
            let item = NSPasteboardItem()
            for (typeRaw, data) in itemDict {
                item.setData(data, forType: NSPasteboard.PasteboardType(rawValue: typeRaw))
            }
            pasteboard.writeObjects([item])
        }
    }
}
