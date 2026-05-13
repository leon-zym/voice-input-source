import Speech
import AVFoundation

final class SpeechEngine {
    var onPartialResult: ((String) -> Void)?

    private var recognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var lastTranscription = ""
    private var completion: ((String) -> Void)?

    func start(locale: String) throws {
        stop(completion: nil)

        let sfLocale = Locale(identifier: locale)
        recognizer = SFSpeechRecognizer(locale: sfLocale)
        guard let recognizer = recognizer, recognizer.isAvailable else {
            throw SpeechError.recognizerUnavailable
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        recognitionRequest = request

        lastTranscription = ""

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self = self else { return }
            if let result = result {
                self.lastTranscription = result.bestTranscription.formattedString
                self.onPartialResult?(self.lastTranscription)
            }
            if result?.isFinal == true || error != nil {
                self.finalize()
            }
        }
    }

    func appendBuffer(_ buffer: AVAudioPCMBuffer) {
        recognitionRequest?.append(buffer)
    }

    func stop(completion: ((String) -> Void)?) {
        self.completion = completion
        recognitionRequest?.endAudio()
        if completion == nil {
            cleanup()
        }
    }

    private func finalize() {
        let text = lastTranscription
        let cb = completion
        cleanup()
        cb?(text)
    }

    private func cleanup() {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
        recognizer = nil
        completion = nil
    }

    enum SpeechError: Error {
        case recognizerUnavailable
    }
}
