import Foundation

enum PersonaKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case sample
    case answer
    case rule
    case template

    var id: String { rawValue }

    var label: String {
        switch self {
        case .sample: return "Writing sample"
        case .answer: return "Common answer"
        case .rule: return "Decision rule"
        case .template: return "Template"
        }
    }

    var plural: String {
        switch self {
        case .sample: return "Writing samples"
        case .answer: return "Common answers"
        case .rule: return "Decision rules"
        case .template: return "Templates"
        }
    }

    var hint: String {
        switch self {
        case .sample: return "Paste emails or messages you wrote. Twin copies the tone."
        case .answer: return "A question you often get, and how you answer it."
        case .rule: return "How you decide, for example: I prefer simple solutions."
        case .template: return "Reusable messages, prompts or checklists you use."
        }
    }
}

struct PersonaEntry: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var kind: PersonaKind
    var title: String
    var text: String
    var date: Date

    init(kind: PersonaKind, title: String, text: String) {
        self.id = UUID()
        self.kind = kind
        self.title = title
        self.text = text
        self.date = Date()
    }
}

@MainActor
final class PersonaStore: ObservableObject {
    struct Saved: Codable {
        var entries: [PersonaEntry] = []
        var profile = StyleProfile()
    }

    static let shared = PersonaStore()

    @Published private(set) var entries: [PersonaEntry] = []
    @Published private(set) var profile = StyleProfile()
    private let file: String

    init(file: String = "persona.json") {
        self.file = file
        reload()
    }

    static func fileURL(_ name: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
    }

    func reload() {
        if let data = try? Data(contentsOf: Self.fileURL(file)),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            entries = saved.entries
            profile = saved.profile
        } else {
            entries = []
            profile = StyleProfile()
        }
    }

    private func persist() {
        let saved = Saved(entries: entries, profile: profile)
        guard let data = try? JSONEncoder().encode(saved) else { return }
        try? data.write(to: Self.fileURL(file), options: .atomic)
    }

    func entries(_ kind: PersonaKind) -> [PersonaEntry] {
        entries.filter { $0.kind == kind }
    }

    func add(kind: PersonaKind, title: String, text: String) {
        let cleanText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanText.isEmpty else { return }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        entries.insert(PersonaEntry(kind: kind, title: cleanTitle, text: cleanText), at: 0)
        persist()
    }

    func delete(_ id: UUID) {
        entries.removeAll { $0.id == id }
        persist()
    }

    static func isGenerated(_ text: String) -> Bool {
        text.hasPrefix("Teach me about") || text.hasPrefix("Translate to")
    }

    func learn(from messages: [ChatMessage]) {
        var texts = messages
            .filter { $0.role == .user }
            .map { $0.text }
            .filter { !Self.isGenerated($0) }
        texts += entries(.sample).map { $0.text }
        profile = StyleAnalyzer.analyze(texts)
        persist()
    }

    func promptSection(maxChars: Int = 1500) -> String {
        var parts: [String] = []
        let style = StyleAnalyzer.describe(profile)
        if !style.isEmpty {
            parts.append("Writing style: " + style)
        }
        for entry in entries(.rule).prefix(6) {
            parts.append("Decision pattern: " + String(entry.text.prefix(160)))
        }
        for entry in entries(.answer).prefix(4) {
            parts.append("When asked \"\(String(entry.title.prefix(100)))\", the user answers: \(String(entry.text.prefix(160)))")
        }
        for entry in entries(.sample).prefix(3) {
            parts.append("Writing sample: " + String(entry.text.prefix(200)))
        }
        for entry in entries(.template).prefix(2) {
            parts.append("Template: " + String(entry.text.prefix(200)))
        }
        guard !parts.isEmpty else { return "" }
        return String(parts.joined(separator: "\n").prefix(maxChars))
    }
}
