import AVFoundation


final class SpeechSpeaker: NSObject, AVSpeechSynthesizerDelegate, @unchecked Sendable {
    private let synthesizer = AVSpeechSynthesizer()
    var onFinish: (@Sendable () -> Void)?


    override init() {
        super.init()
        synthesizer.delegate = self
    }


    static func voice(for text: String) -> AVSpeechSynthesisVoice? {
        let code = VoiceHeuristics.languageCode(of: text)
        if code == "en" {
            return AVSpeechSynthesisVoice(language: "en-US")
        }
        return AVSpeechSynthesisVoice.speechVoices().first(where: { $0.language.hasPrefix(code) })
    }


    func speak(_ text: String, voice: AVSpeechSynthesisVoice?) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.volume = 1.0
        synthesizer.speak(utterance)
    }


    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }


    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        onFinish?()
    }
}
