import Foundation
import NaturalLanguage


enum VoiceLanguage: String, CaseIterable, Identifiable {
    case english
    case bangla


    var id: String { rawValue }


    var code: String {
        switch self {
        case .english: return "en"
        case .bangla: return "bn"
        }
    }


    var label: String {
        switch self {
        case .english: return "English"
        case .bangla: return "বাংলা"
        }
    }
}


enum VoiceHeuristics {
    static let stopWords: Set<String> = ["stop", "wait", "pause", "cancel", "enough", "quiet", "silence"]


    static func wordList(_ text: String) -> [String] {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
    }


    static func tokens(of text: String) -> Set<String> {
        Set(wordList(text))
    }


    static func isInterruption(heard: String, spoken: Set<String>) -> Bool {
        let fresh = wordList(heard).filter { !spoken.contains($0) }
        if fresh.count >= 2 { return true }
        return fresh.contains(where: { stopWords.contains($0) })
    }


    static func userPortion(heard: String, spoken: Set<String>) -> String {
        let words = heard.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        let start = words.firstIndex(where: { word in
            let normalized = wordList(word).first ?? ""
            return !normalized.isEmpty && !spoken.contains(normalized)
        })
        guard let start else { return "" }
        return words[start...].joined(separator: " ")
    }


    static func isOnlyStopWords(_ text: String) -> Bool {
        let words = wordList(text)
        return !words.isEmpty && words.allSatisfy { stopWords.contains($0) }
    }


    static func speakable(_ text: String) -> String {
        var result = text
        for symbol in ["**", "*", "`", "#", "_"] {
            result = result.replacingOccurrences(of: symbol, with: "")
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }


    static func languageCode(of text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        return recognizer.dominantLanguage?.rawValue ?? "en"
    }
}
