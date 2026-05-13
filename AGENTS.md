# AGENTS.md

## Project Overview

**VoiceInput** is a macOS menu-bar voice input app (Swift, macOS 14+). Hold the Fn key to record speech, release to transcribe and inject text into the focused input field.

## Build & Run

```bash
make build    # Build signed .app bundle → .build/VoiceInput.app
make run      # Build and launch
make install  # Copy to /Applications
make clean    # Remove build artifacts
```

Requires Xcode Command Line Tools and Swift 5.9+.

## Key Conventions

- **AppKit only** — no SwiftUI; use NSPanel, NSView, NSTextField, etc.
- **Flat source layout** — all `.swift` files live in `Sources/`
- **Single audio tap** — `AudioRecorder` owns the only tap on `AVAudioEngine.inputNode` (bus 0); `SpeechEngine` receives buffers via `appendBuffer()`, never installs its own tap
- **Non-activating UI** — the HUD panel uses `NSPanel` with `.borderless` + `.nonactivatingPanel` to avoid stealing focus
- **CVDisplayLink for animation** — `WaveformView` renders via display link, not `Timer`
- **CJK-aware injection** — `TextInjector` detects CJK input methods and temporarily switches to ASCII before simulating Cmd+V

## Permissions

The app requires three system permissions:
1. **Accessibility** — for CGEvent tap (Fn key monitoring) and simulating keystrokes
2. **Microphone** — for audio recording
3. **Speech Recognition** — for Apple Speech framework

## Architecture

`AppDelegate` orchestrates the flow:
1. `FnKeyMonitor` detects Fn press → `AudioRecorder.startRecording()` + `SpeechEngine.start()`
2. Audio buffers flow from recorder to both RMS meter (waveform) and speech recognizer
3. Fn release → `AudioRecorder.stopRecording()` + `SpeechEngine.stop()` → final text
4. Optional `LLMRefiner` post-processes the transcription
5. `TextInjector` injects result into the focused app
