import Foundation

enum SearchCategory: String, CaseIterable, Identifiable, Sendable {
    case chat
    case document
    case note
    case project
    case bookmark
    case lesson
    case article

    var id: String { rawValue }

    var label: String {
        switch self {
        case .chat: return "Chats"
        case .document: return "Documents"
        case .note: return "Notes"
        case .project: return "Projects"
        case .bookmark: return "Bookmarks"
        case .lesson: return "Lessons"
        case .article: return "Saved Articles"
        }
    }

    var icon: String {
        switch self {
        case .chat: return "bubble.left.and.bubble.right"
        case .document: return "doc.text"
        case .note: return "note.text"
        case .project: return "folder"
        case .bookmark: return "bookmark"
        case .lesson: return "graduationcap"
        case .article: return "newspaper"
        }
    }
}

enum SearchTarget: Equatable, Sendable {
    case message(UUID)
    case memory(UUID)
    case saved(UUID)
    case lesson(String)
    case article(String)
}

struct SearchResult: Identifiable, Equatable, Sendable {
    let id: String
    let category: SearchCategory
    let title: String
    let snippet: String
    let date: Date
    let score: Int
    let target: SearchTarget
}

enum SearchEngine {
    static let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]

    static func terms(_ query: String) -> [String] {
        query.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    }

    static func matches(_ text: String, terms: [String]) -> Bool {
        !terms.isEmpty && terms.allSatisfy { text.range(of: $0, options: options) != nil }
    }

    static func snippet(_ text: String, terms: [String]) -> String {
        let flat = text.replacingOccurrences(of: "\n", with: " ")
        for term in terms {
            guard let range = flat.range(of: term, options: options) else { continue }
            let start = flat.index(range.lowerBound, offsetBy: -40, limitedBy: flat.startIndex) ?? flat.startIndex
            let end = flat.index(range.upperBound, offsetBy: 80, limitedBy: flat.endIndex) ?? flat.endIndex
            var result = String(flat[start..<end])
            if start > flat.startIndex { result = "…" + result }
            if end < flat.endIndex { result += "…" }
            return result
        }
        return String(flat.prefix(120))
    }

    static func score(title: String, body: String, terms: [String]) -> Int {
        var total = 0
        for term in terms {
            total += 1
            if title.range(of: term, options: options) != nil {
                total += 3
            }
        }
        if terms.count > 1 {
            let phrase = terms.joined(separator: " ")
            if (title + " " + body).range(of: phrase, options: options) != nil {
                total += 5
            }
        }
        return total
    }

    static func search(
        query: String,
        messages: [ChatMessage],
        memories: [MemoryItem],
        saved: [SavedItem],
        lessons: [Lesson],
        articles: [Article] = [],
        limit: Int = 100
    ) -> [SearchResult] {
        let terms = terms(query)
        guard !terms.isEmpty else { return [] }
        var results: [SearchResult] = []

        for message in messages where matches(message.text, terms: terms) {
            let title = message.role == .user ? "You" : "Twin"
            results.append(SearchResult(
                id: "chat-\(message.id.uuidString)",
                category: .chat,
                title: title,
                snippet: snippet(message.text, terms: terms),
                date: message.date,
                score: score(title: title, body: message.text, terms: terms),
                target: .message(message.id)
            ))
        }

        var seenDocuments = Set<String>()
        for message in messages.reversed() {
            guard let name = message.docName, let body = message.docText,
                  !seenDocuments.contains(name) else { continue }
            guard matches(name + "\n" + body, terms: terms) else { continue }
            seenDocuments.insert(name)
            results.append(SearchResult(
                id: "doc-\(message.id.uuidString)",
                category: .document,
                title: name,
                snippet: snippet(body, terms: terms),
                date: message.date,
                score: score(title: name, body: body, terms: terms),
                target: .message(message.id)
            ))
        }

        for item in memories where matches(item.text, terms: terms) {
            let isProject = item.kind == .project
            results.append(SearchResult(
                id: "memory-\(item.id.uuidString)",
                category: isProject ? .project : .note,
                title: item.kind.label,
                snippet: snippet(item.text, terms: terms),
                date: item.date,
                score: score(title: item.kind.label, body: item.text, terms: terms),
                target: .memory(item.id)
            ))
        }

        for item in saved where matches(item.text, terms: terms) {
            let title = item.isPrompt ? "Bookmarked prompt" : "Bookmarked response"
            results.append(SearchResult(
                id: "saved-\(item.id.uuidString)",
                category: .bookmark,
                title: title,
                snippet: snippet(item.text, terms: terms),
                date: item.date,
                score: score(title: title, body: item.text, terms: terms),
                target: .saved(item.id)
            ))
        }

        for lesson in lessons {
            let body = [lesson.what, lesson.why, lesson.fun].joined(separator: "\n")
            guard matches(lesson.topic + "\n" + body, terms: terms) else { continue }
            results.append(SearchResult(
                id: "lesson-\(lesson.id.uuidString)",
                category: .lesson,
                title: lesson.topic,
                snippet: snippet(body, terms: terms),
                date: lesson.date,
                score: score(title: lesson.topic, body: body, terms: terms),
                target: .lesson(lesson.topic)
            ))
        }

        for article in articles {
            let haystack = article.title + "\n" + article.snippet + "\n" + article.source
            guard matches(haystack, terms: terms) else { continue }
            results.append(SearchResult(
                id: "article-\(article.id)",
                category: .article,
                title: article.title,
                snippet: article.snippet.isEmpty ? article.source : snippet(article.snippet, terms: terms),
                date: article.date,
                score: score(title: article.title, body: article.snippet, terms: terms),
                target: .article(article.id)
            ))
        }

        results.sort {
            if $0.score != $1.score { return $0.score > $1.score }
            return $0.date > $1.date
        }
        return Array(results.prefix(limit))
    }
}
