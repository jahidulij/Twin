import Foundation
struct NewsFeed: Sendable {
    let url: String
    let source: String
}
enum NewsCategory: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case technology
    case ai
    case apple
    case canada
    case bangladesh
    case world
    case sports
    case business
    var id: String { rawValue }
    var label: String {
        switch self {
        case .technology: return "Technology"
        case .ai: return "AI"
        case .apple: return "Apple"
        case .canada: return "Canada"
        case .bangladesh: return "Bangladesh"
        case .world: return "World"
        case .sports: return "Sports"
        case .business: return "Business"
        }
    }
    var icon: String {
        switch self {
        case .technology: return "cpu"
        case .ai: return "sparkles"
        case .apple: return "apple.logo"
        case .canada: return "leaf"
        case .bangladesh: return "globe.asia.australia"
        case .world: return "globe"
        case .sports: return "sportscourt"
        case .business: return "chart.line.uptrend.xyaxis"
        }
    }
    var feeds: [NewsFeed] {
        switch self {
        case .technology:
            return [NewsFeed(url: "https://feeds.bbci.co.uk/news/technology/rss.xml", source: "BBC Technology")]
        case .ai:
            return [NewsFeed(url: "https://news.google.com/rss/search?q=artificial+intelligence+when:2d&hl=en-US&gl=US&ceid=US:en", source: "Google News")]
        case .apple:
            return [NewsFeed(url: "https://news.google.com/rss/search?q=Apple+iPhone+when:7d&hl=en-US&gl=US&ceid=US:en", source: "Google News")]
        case .canada:
            return [NewsFeed(url: "https://www.cbc.ca/webfeed/rss/rss-canada", source: "CBC News")]
        case .bangladesh:
            return [NewsFeed(url: "https://news.google.com/rss/search?q=Bangladesh+when:2d&hl=en-US&gl=US&ceid=US:en", source: "Google News")]
        case .world:
            return [NewsFeed(url: "https://feeds.bbci.co.uk/news/world/rss.xml", source: "BBC World")]
        case .sports:
            return [NewsFeed(url: "https://feeds.bbci.co.uk/sport/rss.xml", source: "BBC Sport")]
        case .business:
            return [NewsFeed(url: "https://feeds.bbci.co.uk/news/business/rss.xml", source: "BBC Business")]
        }
    }
}
enum NewsSelection: Hashable {
    case category(NewsCategory)
    case saved
}
struct Article: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var title: String
    var link: String
    var source: String
    var date: Date
    var snippet: String
    init(title: String, link: String, source: String, date: Date, snippet: String) {
        self.id = link
        self.title = title
        self.link = link
        self.source = source
        self.date = date
        self.snippet = snippet
    }
}
enum NewsPrompts {
    static func digest(category: NewsCategory, articles: [Article]) -> String {
        let lines = articles.prefix(8).map { article -> String in
            if article.snippet.isEmpty {
                return "- \(article.title) (\(article.source))"
            }
            return "- \(article.title) (\(article.source)): \(String(article.snippet.prefix(160)))"
        }
        let intro = "Write a news brief for \(category.label) that can be read in under one minute, about 90 words. Use 3 to 5 short bullet points, one sentence each. Use only the headlines below. Do not add facts, dates or numbers that are not listed.\n"
        return intro + lines.joined(separator: "\n")
    }
    static func summary(article: Article) -> String {
        var text = "Summarize this news item in 2 to 3 short sentences. Use only the information below. Do not add facts.\nTitle: \(article.title)\nSource: \(article.source)"
        if !article.snippet.isEmpty {
            text += "\nSnippet: \(article.snippet)"
        }
        return text
    }
    static func clean(_ text: String) -> String {
        text.replacingOccurrences(of: "**", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
