import XCTest
@testable import Twin
@MainActor
final class NewsTests: XCTestCase {
    private func sample(title: String = "Headline", link: String = "https://example.com/a") -> Article {
        Article(title: title, link: link, source: "Example", date: Date(), snippet: "Snippet text")
    }
    private func names() -> (String, String, String) {
        let id = UUID().uuidString
        return ("\(id)-c.json", "\(id)-s.json", "\(id)-t.json")
    }
    private func cleanup(_ n: (String, String, String)) {
        for name in [n.0, n.1, n.2] {
            try? FileManager.default.removeItem(at: NewsStore.fileURL(name))
        }
    }
    func testParseRSS() {
        let rss = """
        <?xml version="1.0"?><rss version="2.0"><channel><title>Feed</title><item><title>Hello &amp; world</title><link>https://example.com/a</link><description><![CDATA[<p>Body <b>text</b></p>]]></description><pubDate>Mon, 01 Jan 2024 10:00:00 GMT</pubDate></item></channel></rss>
        """
        let items = RSSParser.parse(Data(rss.utf8), fallbackSource: "Example")
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.title, "Hello & world")
        XCTAssertEqual(items.first?.snippet, "Body text")
        XCTAssertEqual(items.first?.source, "Example")
        XCTAssertEqual(items.first?.date.timeIntervalSince1970, 1_704_103_200)
    }
    func testParseAtom() {
        let atom = """
        <feed xmlns="http://www.w3.org/2005/Atom"><title>T</title><entry><title>Atom title</title><link href="https://example.com/b" rel="alternate"/><updated>2024-01-02T10:00:00Z</updated><summary>Summary here</summary></entry></feed>
        """
        let items = RSSParser.parse(Data(atom.utf8), fallbackSource: "Atom Feed")
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.link, "https://example.com/b")
        XCTAssertEqual(items.first?.snippet, "Summary here")
    }
    func testGoogleNewsItem() {
        let rss = """
        <rss version="2.0"><channel><item><title>Big news - BBC</title><link>https://news.google.com/rss/articles/xyz</link><source url="https://bbc.com">BBC</source><description>Big news BBC</description><pubDate>Mon, 01 Jan 2024 10:00:00 GMT</pubDate></item></channel></rss>
        """
        let items = RSSParser.parse(Data(rss.utf8), fallbackSource: "Google News")
        XCTAssertEqual(items.first?.title, "Big news")
        XCTAssertEqual(items.first?.source, "BBC")
        XCTAssertEqual(items.first?.snippet, "")
    }
    func testInvalidItemsAreSkipped() {
        let rss = "<rss><channel><item><title>No link</title></item></channel></rss>"
        XCTAssertTrue(RSSParser.parse(Data(rss.utf8), fallbackSource: "X").isEmpty)
        XCTAssertTrue(RSSParser.parse(Data("not xml".utf8), fallbackSource: "X").isEmpty)
    }
    func testSaveTogglePersists() {
        let n = names()
        defer { cleanup(n) }
        let store = NewsStore(cacheFile: n.0, savedFile: n.1, textFile: n.2)
        let article = sample()
        store.toggleSaved(article)
        XCTAssertTrue(store.isSaved(article.id))
        let reloaded = NewsStore(cacheFile: n.0, savedFile: n.1, textFile: n.2)
        XCTAssertEqual(reloaded.saved.count, 1)
        reloaded.toggleSaved(article)
        XCTAssertFalse(reloaded.isSaved(article.id))
    }
    func testTextsPersist() {
        let n = names()
        defer { cleanup(n) }
        let store = NewsStore(cacheFile: n.0, savedFile: n.1, textFile: n.2)
        let key = NewsStore.digestKey(.world)
        store.setText("Brief text", for: key)
        let reloaded = NewsStore(cacheFile: n.0, savedFile: n.1, textFile: n.2)
        XCTAssertEqual(reloaded.text(for: key), "Brief text")
        XCTAssertTrue(key.hasPrefix("digest-world-"))
    }
    func testDigestPromptUsesAtMostEightHeadlines() {
        let list = (0..<12).map { sample(title: "Headline \($0)", link: "https://example.com/\($0)") }
        let prompt = NewsPrompts.digest(category: .technology, articles: list)
        let bullets = prompt.components(separatedBy: "\n").filter { $0.hasPrefix("- ") }
        XCTAssertEqual(bullets.count, 8)
        XCTAssertTrue(prompt.contains("Technology"))
    }
    func testCleanStripsMarkdown() {
        XCTAssertEqual(NewsPrompts.clean("**Bold** text"), "Bold text")
    }
    func testSearchFindsSavedArticle() {
        let article = sample(title: "Swift 7 released")
        let results = SearchEngine.search(
            query: "swift",
            messages: [],
            memories: [],
            saved: [],
            lessons: [],
            articles: [article]
        )
        XCTAssertEqual(results.first?.category, .article)
        XCTAssertEqual(results.first?.target, .article(article.id))
    }
    func testFeedsAreValid() {
        for category in NewsCategory.allCases {
            XCTAssertFalse(category.feeds.isEmpty)
            for feed in category.feeds {
                XCTAssertNotNil(URL(string: feed.url))
                XCTAssertTrue(feed.url.hasPrefix("https://"))
            }
        }
    }
    func testRouterOpenNews() {
        let router = AppRouter()
        router.tab = .chat
        router.openNews(.saved)
        XCTAssertEqual(router.tab, .home)
        XCTAssertEqual(router.pendingNews, .saved)
    }
}
