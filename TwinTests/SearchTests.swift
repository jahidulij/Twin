import XCTest
@testable import Twin


@MainActor
final class SearchTests: XCTestCase {
    private func run(
        _ query: String,
        messages: [ChatMessage] = [],
        memories: [MemoryItem] = [],
        saved: [SavedItem] = [],
        lessons: [Lesson] = []
    ) -> [SearchResult] {
        SearchEngine.search(query: query, messages: messages, memories: memories, saved: saved, lessons: lessons)
    }


    func testEmptyQueryReturnsNothing() {
        let messages = [ChatMessage(role: .user, text: "hello")]
        XCTAssertTrue(run("", messages: messages).isEmpty)
        XCTAssertTrue(run("   ", messages: messages).isEmpty)
    }


    func testAllTermsRequired() {
        let messages = [
            ChatMessage(role: .user, text: "how to fix a flaky test"),
            ChatMessage(role: .user, text: "write a stable test")
        ]
        XCTAssertEqual(run("flaky test", messages: messages).count, 1)
        XCTAssertEqual(run("test", messages: messages).count, 2)
    }


    func testCaseAndDiacriticsIgnored() {
        let memories = [MemoryItem(kind: .note, text: "Café plans for Friday")]
        XCTAssertEqual(run("CAFE", memories: memories).count, 1)
    }


    func testProjectCategory() {
        let memories = [
            MemoryItem(kind: .project, text: "Twin iOS app"),
            MemoryItem(kind: .goal, text: "Ship the twin app")
        ]
        let results = run("twin", memories: memories)
        XCTAssertEqual(results.filter { $0.category == .project }.count, 1)
        XCTAssertEqual(results.filter { $0.category == .note }.count, 1)
    }


    func testDocumentSearchDedupesByName() {
        let first = ChatMessage(role: .user, text: "read", docName: "Report.pdf", docText: "Quarterly revenue grew")
        let second = ChatMessage(role: .user, text: "again", docName: "Report.pdf", docText: "Quarterly revenue grew")
        let results = run("revenue", messages: [first, second])
        XCTAssertEqual(results.filter { $0.category == .document }.count, 1)
        XCTAssertEqual(results.first(where: { $0.category == .document })?.title, "Report.pdf")
    }


    func testBookmarkAndLesson() {
        let saved = [SavedItem(text: "Use explicit waits", isPrompt: false)]
        let lessons = [Lesson(topic: "Alan Turing", what: "He broke Enigma.", why: "It shortened the war.", fun: "He loved running.")]
        XCTAssertEqual(run("waits", saved: saved).first?.category, .bookmark)
        let found = run("enigma", lessons: lessons)
        XCTAssertEqual(found.first?.category, .lesson)
        XCTAssertEqual(found.first?.target, .lesson("Alan Turing"))
    }


    func testTitleMatchRanksHigher() {
        let lessons = [
            Lesson(topic: "Git history", what: "other", why: "x", fun: "y"),
            Lesson(topic: "Other", what: "talks about git", why: "x", fun: "y")
        ]
        let results = run("git", lessons: lessons)
        XCTAssertEqual(results.first?.title, "Git history")
    }


    func testSnippetContainsTermAndEllipsis() {
        let text = String(repeating: "a", count: 200) + " needle " + String(repeating: "b", count: 200)
        let snippet = SearchEngine.snippet(text, terms: ["needle"])
        XCTAssertTrue(snippet.contains("needle"))
        XCTAssertTrue(snippet.hasPrefix("…"))
        XCTAssertTrue(snippet.hasSuffix("…"))
        XCTAssertLessThan(snippet.count, 200)
    }


    func testHistoryDedupesAndCaps() {
        let key = "test-history-\(UUID().uuidString)"
        defer { UserDefaults.standard.removeObject(forKey: key) }
        let history = SearchHistory(key: key)
        history.add("swift")
        history.add("python")
        history.add("SWIFT")
        XCTAssertEqual(history.items, ["SWIFT", "python"])
        history.add("a")
        XCTAssertEqual(history.items.count, 2)
        for index in 0..<15 {
            history.add("query \(index)")
        }
        XCTAssertEqual(history.items.count, 10)
        let reloaded = SearchHistory(key: key)
        XCTAssertEqual(reloaded.items.first, "query 14")
        history.clear()
        XCTAssertTrue(history.items.isEmpty)
    }


    func testRouterHelpers() {
        let router = AppRouter()
        let id = UUID()
        router.openMessage(id)
        XCTAssertEqual(router.tab, .chat)
        XCTAssertEqual(router.focusMessage, id)
        router.openLibrary(mode: .memory, query: "swift")
        XCTAssertEqual(router.tab, .library)
        XCTAssertEqual(router.libraryMode, .memory)
        XCTAssertEqual(router.libraryQuery, "swift")
    }
}
