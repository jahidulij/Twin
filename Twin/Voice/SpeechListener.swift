import AVFoundation
import Speech


enum VoiceError: Error {
    case unsupportedLanguage
}


final class SpeechListener: @unchecked Sendable {
    typealias Handler = @Sendable (_ text: String, _ isFinal: Bool, _ failed: Bool) -> Void


    private var engine = AVAudioEngine()
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?
    private var generation = 0


    static func requestPermissions() async -> Bool {
        let speech = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
        guard speech else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }


    static func resolveLocale(language: String) -> Locale? {
        let matches = SFSpeechRecognizer.supportedLocales().filter {
            $0.language.languageCode?.identifier == language
        }
        if language == "en" {
            return matches.first(where: { $0.language.region?.identifier == "US" }) ?? matches.first
        }
        return matches.first
    }


    func startEngine(locale: Locale) throws {
        guard let created = SFSpeechRecognizer(locale: locale), created.isAvailable else {
            throw VoiceError.unsupportedLanguage
        }
        lock.lock()
        recognizer = created
        lock.unlock()


        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .voiceChat, options: [.defaultToSpeaker])
        try session.setActive(true)


        do {
            try launch(voiceProcessing: true)
        } catch {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            engine = AVAudioEngine()
            try launch(voiceProcessing: false)
        }
    }


    private func launch(voiceProcessing: Bool) throws {
        let input = engine.inputNode
        if voiceProcessing {
            try input.setVoiceProcessingEnabled(true)
        }
        input.installTap(onBus: 0, bufferSize: 2048, format: nil) { [weak self] buffer, _ in
            self?.append(buffer)
        }
        engine.prepare()
        try engine.start()
    }


    private func append(_ buffer: AVAudioPCMBuffer) {
        lock.lock()
        let current = request
        lock.unlock()
        current?.append(buffer)
    }


    func beginRecognition(handler: @escaping Handler) {
        stopRecognition()


        lock.lock()
        guard let recognizer else {
            lock.unlock()
            return
        }
        let gen = generation
        let newRequest = SFSpeechAudioBufferRecognitionRequest()
        newRequest.shouldReportPartialResults = true
        newRequest.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
        request = newRequest
        lock.unlock()


        let newTask = recognizer.recognitionTask(with: newRequest) { [weak self] result, error in
            guard let self else { return }
            self.lock.lock()
            let isCurrent = (gen == self.generation)
            self.lock.unlock()
            guard isCurrent else { return }
            if let result {
                handler(result.bestTranscription.formattedString, result.isFinal, false)
            } else if error != nil {
                handler("", false, true)
            }
        }


        lock.lock()
        let stale = (gen != generation)
        if !stale { task = newTask }
        lock.unlock()
        if stale { newTask.cancel() }
    }


    func stopRecognition() {
        lock.lock()
        generation += 1
        let oldTask = task
        let oldRequest = request
        task = nil
        request = nil
        lock.unlock()
        oldRequest?.endAudio()
        oldTask?.cancel()
    }


    func stopEngine() {
        stopRecognition()
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
