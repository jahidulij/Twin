import XCTest
@testable import Twin


@MainActor
final class HomeTests: XCTestCase {
    func testTipIsStablePerDay() {
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertEqual(HomeContent.tipOfDay(date), HomeContent.tipOfDay(date))
        XCTAssertFalse(HomeContent.tipOfDay(date).isEmpty)
    }


    func testTopicsAreDistinct() {
        let topics = HomeContent.topicsOfDay(count: 3, date: Date(timeIntervalSince1970: 1_800_000_000))
        XCTAssertEqual(topics.count, 3)
        XCTAssertEqual(Set(topics).count, 3)
    }


    func testGreeting() {
        XCTAssertEqual(HomeContent.greeting(hour: 8), "Good morning")
        XCTAssertEqual(HomeContent.greeting(hour: 14), "Good afternoon")
        XCTAssertEqual(HomeContent.greeting(hour: 21), "Good evening")
        XCTAssertEqual(HomeContent.greeting(hour: 2), "Good evening")
    }


    func testPrompts() {
        XCTAssertTrue(HomeContent.translatePrompt("hello", toBangla: true).contains("Bangla"))
        XCTAssertTrue(HomeContent.translatePrompt("hello", toBangla: false).contains("English"))
        XCTAssertTrue(HomeContent.learningPrompt(for: "Git").contains("Fun fact"))
    }


    func testRouterAskSwitchesToChat() {
        let router = AppRouter()
        router.ask("hi", autoSend: true)
        XCTAssertEqual(router.tab, .chat)
        XCTAssertEqual(router.pending?.text, "hi")
        XCTAssertEqual(router.pending?.autoSend, true)
    }
}
