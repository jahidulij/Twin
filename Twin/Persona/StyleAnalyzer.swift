import Foundation

struct StyleProfile: Codable, Equatable, Sendable {
    var messageCount = 0
    var averageWords = 0
    var questionPercent = 0
    var emojiPercent = 0
    var lowercasePercent = 0
    var periodPercent = 0
    var topWords: [String] = []
    var openers: [String] = []
}

enum StyleAnalyzer {
    static let stopWords: Set<String> = [
        "that", "this", "with", "have", "what", "when", "your", "from", "they", "will", "would",
        "there", "their", "about", "which", "could", "should", "just", "like", "than", "then",
        "into", "been", "were", "does", "dont", "cant", "also", "very", "some", "more", "much"
    ]

    static func analyze(_ texts: [String]) -> StyleProfile {
        let clean = texts
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        var profile = StyleProfile()
        guard !clean.isEmpty else { return profile }

        var totalWords = 0
        var questions = 0
        var emoji = 0
        var lowercase = 0
        var periods = 0
        var wordCounts: [String: Int] = [:]
        var openerCounts: [String: Int] = [:]

        for text in clean {
            let words = VoiceHeuristics.wordList(text)
            totalWords += words.count
            if text.contains("?") { questions += 1 }
            if text.unicodeScalars.contains(where: { $0.properties.isEmojiPresentation }) { emoji += 1 }
            if let first = text.first, first.isLetter, first.isLowercase { lowercase += 1 }
            if text.hasSuffix(".") { periods += 1 }
            if let opener = words.first { openerCounts[opener, default: 0] += 1 }
            for word in words where word.count >= 4 && !stopWords.contains(word) {
                wordCounts[word, default: 0] += 1
            }
        }

        let count = clean.count
        profile.messageCount = count
        profile.averageWords = totalWords / count
        profile.questionPercent = questions * 100 / count
        profile.emojiPercent = emoji * 100 / count
        profile.lowercasePercent = lowercase * 100 / count
        profile.periodPercent = periods * 100 / count
        profile.topWords = rank(wordCounts, limit: 8)
        profile.openers = rank(openerCounts, limit: 3)
        return profile
    }

    private static func rank(_ counts: [String: Int], limit: Int) -> [String] {
        counts
            .filter { $0.value >= 2 }
            .sorted { a, b in a.value != b.value ? a.value > b.value : a.key < b.key }
            .prefix(limit)
            .map { $0.key }
    }

    static func describe(_ profile: StyleProfile) -> String {
        guard profile.messageCount >= 5 else { return "" }
        var parts: [String] = []
        let size = profile.averageWords <= 8 ? "very short" : (profile.averageWords <= 20 ? "short" : "longer")
        parts.append("Messages are \(size), about \(profile.averageWords) words on average.")
        if profile.questionPercent >= 40 { parts.append("Often asks questions.") }
        if profile.lowercasePercent >= 60 { parts.append("Usually starts messages in lowercase.") }
        if profile.periodPercent <= 20 { parts.append("Rarely ends messages with a period.") }
        if profile.emojiPercent >= 20 { parts.append("Uses emoji.") }
        if !profile.openers.isEmpty {
            parts.append("Common openers: " + profile.openers.joined(separator: ", ") + ".")
        }
        if !profile.topWords.isEmpty {
            parts.append("Frequent topics: " + profile.topWords.joined(separator: ", ") + ".")
        }
        return parts.joined(separator: " ")
    }
}
