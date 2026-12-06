import Foundation
@MainActor
final class NewsStore: ObservableObject {
    struct Cache: Codable {
        var items: [String: [Article]] = [:]
        var updated: [String: Date] = [:]
    }
    struct StoredText: Codable {
        var text: String
        var date: Date
    }
    @Published private(set) var items: [String: [Article]] = [:]
    @Published private(set) var updated: [String: Date] = [:]
    @Published private(set) var saved: [Article] = []
    @Published private(set) var texts: [String: StoredText] = [:]
    @Published private(set) var loading: Set<String> = []
    @Published private(set) var failed: Set<String> = []
    private let cacheFile: String
    private let savedFile: String
    private let textFile: String
    init(
        cacheFile: String = "news-cache.json",
        savedFile: String = "news-saved.json",
        textFile: String = "news-texts.json"
    ) {
        self.cacheFile = cacheFile
        self.savedFile = savedFile
        self.textFile = textFile
        let cache = Self.load(Cache.self, from: cacheFile) ?? Cache()
        items = cache.items
        updated = cache.updated
        saved = Self.load([Article].self, from: savedFile) ?? []
        texts = Self.load([String: StoredText].self, from: textFile) ?? [:]
    }
    static func fileURL(_ name: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
    }
    private static func load<T: Decodable>(_ type: T.Type, from name: String) -> T? {
        guard let data = try? Data(contentsOf: fileURL(name)) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
    private static func write<T: Encodable>(_ value: T, to name: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: fileURL(name), options: .atomic)
    }
    static func digestKey(_ category: NewsCategory, date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return "digest-\(category.rawValue)-\(formatter.string(from: date))"
    }
    func articles(for category: NewsCategory) -> [Article] {
        items[category.rawValue] ?? []
    }
    func refresh(_ category: NewsCategory, force: Bool = false) async {
        let key = category.rawValue
        if loading.contains(key) { return }
        if !force, let last = updated[key], Date().timeIntervalSince(last) < 900, !(items[key] ?? []).isEmpty {
            return
        }
        loading.insert(key)
        failed.remove(key)
        defer { loading.remove(key) }
        var merged: [Article] = []
        for feed in category.feeds {
            if let found = try? await Self.download(feed) {
                merged += found
            }
        }
        guard !merged.isEmpty else {
            failed.insert(key)
            return
        }
        var seen = Set<String>()
        var unique: [Article] = []
        for article in merged.sorted(by: { $0.date > $1.date }) {
            let linkNew = seen.insert(article.link).inserted
            let titleNew = seen.insert(article.title.lowercased()).inserted
            if linkNew && titleNew {
                unique.append(article)
            }
        }
        items[key] = Array(unique.prefix(30))
        updated[key] = Date()
        Self.write(Cache(items: items, updated: updated), to: cacheFile)
    }
    nonisolated private static func download(_ feed: NewsFeed) async throws -> [Article] {
        guard let url = URL(string: feed.url) else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue("Mozilla/5.0 (iPhone) Twin", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let source = feed.source
        return await Task.detached { RSSParser.parse(data, fallbackSource: source) }.value
    }
    func isSaved(_ id: String) -> Bool {
        saved.contains { $0.id == id }
    }
    func toggleSaved(_ article: Article) {
        if let index = saved.firstIndex(where: { $0.id == article.id }) {
            saved.remove(at: index)
        } else {
            saved.insert(article, at: 0)
        }
        Self.write(saved, to: savedFile)
    }
    func text(for key: String) -> String? {
        texts[key]?.text
    }
    func setText(_ text: String, for key: String) {
        texts[key] = StoredText(text: text, date: Date())
        if texts.count > 120 {
            let keep = texts.sorted { $0.value.date > $1.value.date }.prefix(100)
            texts = Dictionary(uniqueKeysWithValues: keep.map { ($0.key, $0.value) })
        }
        Self.write(texts, to: textFile)
    }
    func generateDigest(_ category: NewsCategory, provider: any AIProvider, system: String) async throws -> String {
        let list = articles(for: category)
        guard !list.isEmpty else { throw AIError.unavailable("No headlines to summarize yet.") }
        let prompt = NewsPrompts.digest(category: category, articles: list)
        let reply = try await provider.reply(to: [ChatMessage(role: .user, text: prompt)], system: system)
        setText(reply, for: Self.digestKey(category))
        return reply
    }
    func summarize(_ article: Article, provider: any AIProvider, system: String) async throws -> String {
        let prompt = NewsPrompts.summary(article: article)
        let reply = try await provider.reply(to: [ChatMessage(role: .user, text: prompt)], system: system)
        setText(reply, for: "sum-" + article.id)
        return reply
    }
}
