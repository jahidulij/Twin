import XCTest
@testable import Twin


@MainActor
final class LearnTests: XCTestCase {
    private func tempName() -> String {
        "\(UUID().uuidString)-lessons.json"
    }


    func testParsePlainFormat() {
        let raw = "WHAT: It happened in 1969.\nWHY: It changed science.\nFUN: It was watched live."
        let parts = LessonParser.parse(raw)
        XCTAssertEqual(parts?.what, "It happened in 1969.")
        XCTAssertEqual(parts?.why, "It changed science.")
        XCTAssertEqual(parts?.fun, "It was watched live.")
    }


    func testParseMarkdownAndMultiline() {
        let raw = "**What happened:** Line one.\nLine two.\n\n**Why it matters:** Big impact.\n**Fun fact:** Cool detail."
        let parts = LessonParser.parse(raw)
        XCTAssertEqual(parts?.what, "Line one. Line two.")
        XCTAssertEqual(parts?.why, "Big impact.")
        XCTAssertEqual(parts?.fun, "Cool detail.")
    }


    func testFallbackKeepsRawText() {
        let lesson = LessonParser.makeLesson(topic: "Test", raw: "Just some free text.")
        XCTAssertEqual(lesson.what, "Just some free text.")
        XCTAssertTrue(lesson.why.isEmpty)
        XCTAssertTrue(lesson.fun.isEmpty)
    }


    func testStorePersistsAndReplacesByTopic() {
        let name = tempName()
        defer { try? FileManager.default.removeItem(at: LessonStore.fileURL(name)) }
        let store = LessonStore(file: name)
        store.save(Lesson(topic: "Git", what: "a", why: "b", fun: "c"))
        store.save(Lesson(topic: "git", what: "new", why: "b", fun: "c"))
        XCTAssertEqual(store.lessons.count, 1)
        XCTAssertEqual(store.lesson(for: "GIT")?.what, "new")
        let reloaded = LessonStore(file: name)
        XCTAssertEqual(reloaded.lessons.count, 1)
    }


    func testStreak() {
        let name = tempName()
        defer { try? FileManager.default.removeItem(at: LessonStore.fileURL(name)) }
        let store = LessonStore(file: name)
        XCTAssertEqual(store.streak(), 0)
        let now = Date()
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now
        store.save(Lesson(topic: "A", what: "a", why: "b", fun: "c", date: now))
        store.save(Lesson(topic: "B", what: "a", why: "b", fun: "c", date: yesterday))
        XCTAssertEqual(store.streak(today: now), 2)
    }


    func testCatalog() {
        XCTAssertFalse(LearningCatalog.allTopics.isEmpty)
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertEqual(LearningCatalog.topicOfDay(date), LearningCatalog.topicOfDay(date))
    }


    func testRouterLearn() {
        let router = AppRouter()
        router.learn("Git")
        XCTAssertEqual(router.tab, .learn)
        XCTAssertEqual(router.pendingTopic, "Git")
    }
}
