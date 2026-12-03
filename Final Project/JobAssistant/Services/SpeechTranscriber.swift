import Foundation
@preconcurrency import AVFoundation
@preconcurrency import Speech

/// Live speech-to-text for "Speak" in the experience library (Apple Speech framework).
@Observable
final class SpeechTranscriber {
    enum Status: Equatable {
        case idle, recording, denied, unavailable
        case failed(String)
    }

    var transcript = ""
    var status: Status = .idle

    private var engine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    var isRecording: Bool { status == .recording }

    func start(locale: Locale = Locale(identifier: "en-US")) async {
        guard await Self.authorize() else { status = .denied; return }
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else {
            status = .unavailable; return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let engine = AVAudioEngine()
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            Self.installTap(on: engine.inputNode, request: request)
            engine.prepare()
            try engine.start()

            let prefix = transcript.isEmpty ? "" : transcript + " "
            task = Self.startTask(recognizer: recognizer, request: request) { [weak self] text, finished, error in
                guard let self else { return }
                if let text { self.transcript = prefix + text }
                if error != nil || finished { self.stop() }
            }
            self.engine = engine
            self.request = request
            status = .recording
        } catch {
            status = .failed(error.localizedDescription)
        }
    }

    func stop() {
        engine?.stop()
        engine?.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.finish()
        engine = nil
        request = nil
        task = nil
        if status == .recording { status = .idle }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // Audio and recognition callbacks arrive off the main thread, so they're built outside main-actor isolation.

    nonisolated private static func installTap(on node: AVAudioInputNode, request: SFSpeechAudioBufferRecognitionRequest) {
        let format = node.outputFormat(forBus: 0)
        node.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
    }

    nonisolated private static func startTask(
        recognizer: SFSpeechRecognizer,
        request: SFSpeechAudioBufferRecognitionRequest,
        onUpdate: @escaping @MainActor (String?, Bool, Error?) -> Void
    ) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: request) { result, error in
            let text = result?.bestTranscription.formattedString
            let finished = result?.isFinal ?? false
            Task { @MainActor in onUpdate(text, finished, error) }
        }
    }

    nonisolated private static func authorize() async -> Bool {
        let speech = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0 == .authorized) }
        }
        guard speech else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }
}
