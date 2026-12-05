import Foundation


enum VoiceState: Equatable {
    case idle
    case listening
    case thinking
    case speaking
}


@MainActor
final class VoiceAssistant: ObservableObject {
    typealias Responder = @MainActor (String) async throws -> String


    static let voiceInstruction = " This is a spoken conversation. Reply in one to three short plain sentences. No markdown, lists, emojis or links."


    @Published private(set) var state: VoiceState = .idle
    @Published private(set) var transcript = ""
    @Published private(set) var reply = ""
    @Published private(set) var errorText: String?
    @Published private(set) var notice: String?
    @Published var language: VoiceLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "voiceLanguage") }
    }
    @Published var voiceInterrupt: Bool {
        didSet { UserDefaults.standard.set(voiceInterrupt, forKey: "voiceInterrupt") }
    }


    private var listener: SpeechListener?
    private let speaker = SpeechSpeaker()
    private var respond: Responder?
    private var silenceTask: Task<Void, Never>?
    private var thinkingTask: Task<Void, Never>?
    private var prefix = ""
    private var spokenTokens: Set<String> = []
    private var starting = false
    private var stopRequested = false
    private var lastFailure: Date?
    private var rapidFailures = 0


    init() {
        let defaults = UserDefaults.standard
        language = VoiceLanguage(rawValue: defaults.string(forKey: "voiceLanguage") ?? "") ?? .english
        voiceInterrupt = defaults.object(forKey: "voiceInterrupt") as? Bool ?? true
    }


    // MARK: Session


    func start(respond: @escaping Responder) async {
        guard state == .idle, !starting else { return }
        starting = true
        stopRequested = false
        defer { starting = false }


        errorText = nil
        notice = nil
        transcript = ""
        reply = ""
        prefix = ""
        rapidFailures = 0
        lastFailure = nil


        guard await SpeechListener.requestPermissions() else {
            errorText = "Allow Microphone and Speech Recognition for Twin in iOS Settings."
            return
        }
        guard !stopRequested else { return }
        guard let locale = SpeechListener.resolveLocale(language: language.code) else {
            errorText = "\(language.label) speech recognition is not available on this iPhone."
            return
        }


        let newListener = SpeechListener()
        do {
            try newListener.startEngine(locale: locale)
        } catch {
            errorText = "Could not start the microphone. Close other audio apps and try again."
            return
        }


        self.respond = respond
        listener = newListener
        speaker.onFinish = { [weak self] in
            Task { @MainActor in self?.speechFinished() }
        }
        beginListening()
    }


    func stop() {
        stopRequested = true
        silenceTask?.cancel()
        thinkingTask?.cancel()
        speaker.onFinish = nil
        speaker.stop()
        listener?.stopEngine()
        listener = nil
        respond = nil
        prefix = ""
        state = .idle
    }


    func tap() {
        switch state {
        case .idle:
            break
        case .listening:
            finishUtterance()
        case .thinking:
            thinkingTask?.cancel()
            beginListening()
        case .speaking:
            speaker.stop()
            prefix = ""
            beginListening()
        }
    }


    // MARK: Listening


    private func beginListening() {
        silenceTask?.cancel()
        state = .listening
        transcript = prefix
        startRecognition()
    }


    private func startRecognition() {
        listener?.beginRecognition { [weak self] text, isFinal, failed in
            Task { @MainActor in
                self?.handle(text: text, isFinal: isFinal, failed: failed)
            }
        }
    }


    private func handle(text: String, isFinal: Bool, failed: Bool) {
        switch state {
        case .listening:
            if failed {
                recognitionFailed()
                return
            }
            let combined = [prefix, text].filter { !$0.isEmpty }.joined(separator: " ")
            transcript = combined
            scheduleSilence()
            if isFinal {
                if combined.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    startRecognition()
                } else {
                    finishUtterance()
                }
            }
        case .speaking:
            guard voiceInterrupt else { return }
            if failed {
                recognitionFailed()
                return
            }
            if VoiceHeuristics.isInterruption(heard: text, spoken: spokenTokens) {
                interrupt(heard: text)
            }
        case .idle, .thinking:
            break
        }
    }


    private func scheduleSilence() {
        silenceTask?.cancel()
        guard !transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        silenceTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(1400))
            guard !Task.isCancelled else { return }
            self?.finishUtterance()
        }
    }


    private func recognitionFailed() {
        let now = Date()
        if let last = lastFailure, now.timeIntervalSince(last) < 1.0 {
            rapidFailures += 1
        } else {
            rapidFailures = 0
        }
        lastFailure = now
        if rapidFailures >= 4 {
            errorText = "Speech recognition stopped. Tap the orb to restart."
            stop()
            return
        }
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard let self, self.listener != nil else { return }
            if self.state == .listening || (self.state == .speaking && self.voiceInterrupt) {
                self.startRecognition()
            }
        }
    }


    // MARK: Thinking and speaking


    private func finishUtterance() {
        silenceTask?.cancel()
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard state == .listening, !text.isEmpty, let respond else { return }
        listener?.stopRecognition()
        prefix = ""
        state = .thinking
        thinkingTask = Task { [weak self] in
            do {
                let answer = try await respond(text)
                guard !Task.isCancelled else { return }
                self?.speak(answer)
            } catch {
                guard !Task.isCancelled else { return }
                self?.fail(error.localizedDescription)
            }
        }
    }


    private func fail(_ message: String) {
        errorText = message
        guard listener != nil else { return }
        beginListening()
    }


    private func speak(_ text: String) {
        reply = text
        let spoken = VoiceHeuristics.speakable(text)
        guard !spoken.isEmpty else {
            beginListening()
            return
        }
        spokenTokens = VoiceHeuristics.tokens(of: spoken)
        let voice = SpeechSpeaker.voice(for: spoken)
        if voice == nil && VoiceHeuristics.languageCode(of: spoken) == "bn" {
            notice = "No Bangla voice is installed. Add one in iOS Settings > Accessibility > Spoken Content > Voices."
        } else {
            notice = nil
        }
        state = .speaking
        speaker.speak(spoken, voice: voice)
        if voiceInterrupt {
            startRecognition()
        }
    }


    private func speechFinished() {
        guard state == .speaking else { return }
        prefix = ""
        beginListening()
    }


    private func interrupt(heard: String) {
        speaker.stop()
        var carried = VoiceHeuristics.userPortion(heard: heard, spoken: spokenTokens)
        if VoiceHeuristics.isOnlyStopWords(carried) {
            carried = ""
        }
        prefix = carried
        beginListening()
        scheduleSilence()
    }
}
