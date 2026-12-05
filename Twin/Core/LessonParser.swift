import Foundation


enum LessonParser {
    static func prompt(topic: String) -> String {
        "Teach me about \(topic) in under 2 minutes of reading, about 200 words in total. Use exactly this format and nothing else. Keep the labels WHAT:, WHY: and FUN: in English even if you reply in another language.\nWHAT: what happened, 3 to 5 sentences\nWHY: why it matters, 1 to 2 sentences\nFUN: one fun fact, 1 sentence"
    }


    static func parse(_ raw: String) -> (what: String, why: String, fun: String)? {
        var sections: [String: [String]] = [:]
        var current: String?
        for line in raw.components(separatedBy: .newlines) {
            let cleaned = line.trimmingCharacters(in: .whitespaces)
            if let found = marker(in: cleaned) {
                current = found.key
                if !found.rest.isEmpty {
                    sections[found.key, default: []].append(found.rest)
                }
            } else if let key = current, !cleaned.isEmpty {
                sections[key, default: []].append(cleaned)
            }
        }
        let what = sections["what"]?.joined(separator: " ") ?? ""
        let why = sections["why"]?.joined(separator: " ") ?? ""
        let fun = sections["fun"]?.joined(separator: " ") ?? ""
        guard !what.isEmpty, !why.isEmpty, !fun.isEmpty else { return nil }
        return (what, why, fun)
    }


    static func makeLesson(topic: String, raw: String) -> Lesson {
        if let parts = parse(raw) {
            return Lesson(topic: topic, what: parts.what, why: parts.why, fun: parts.fun)
        }
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return Lesson(topic: topic, what: text, why: "", fun: "")
    }


    private static func marker(in line: String) -> (key: String, rest: String)? {
        let stripped = line.drop(while: { "*#_- ".contains($0) })
        guard let colon = stripped.firstIndex(of: ":") else { return nil }
        let label = stripped[..<colon]
            .lowercased()
            .replacingOccurrences(of: "*", with: "")
            .trimmingCharacters(in: .whitespaces)
        let keys: [String: String] = [
            "what happened": "what",
            "what": "what",
            "why it matters": "why",
            "why": "why",
            "fun fact": "fun",
            "fun": "fun"
        ]
        guard let key = keys[label] else { return nil }
        let rest = stripped[stripped.index(after: colon)...]
            .replacingOccurrences(of: "*", with: "")
            .trimmingCharacters(in: .whitespaces)
        return (key, rest)
    }
}
