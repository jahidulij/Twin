import XCTest
@testable import Twin


@MainActor
final class VoiceTests: XCTestCase {
    func testEchoIsNotInterruption() {
        let spoken = VoiceHeuristics.tokens(of: "A flaky test passes and fails randomly.")
        XCTAssertFalse(VoiceHeuristics.isInterruption(heard: "a flaky test passes", spoken: spoken))
        XCTAssertFalse(VoiceHeuristics.isInterruption(heard: "", spoken: spoken))
    }


    func testNewWordsInterrupt() {
        let spoken = VoiceHeuristics.tokens(of: "A flaky test passes and fails randomly.")
        XCTAssertTrue(VoiceHeuristics.isInterruption(heard: "wait what about python", spoken: spoken))
    }


    func testStopWordInterruptsUnlessSpoken() {
        let other = VoiceHeuristics.tokens(of: "Testing is fun.")
        XCTAssertTrue(VoiceHeuristics.isInterruption(heard: "stop", spoken: other))
        let withStop = VoiceHeuristics.tokens(of: "Please stop the build.")
        XCTAssertFalse(VoiceHeuristics.isInterruption(heard: "stop", spoken: withStop))
    }


    func testUserPortionSkipsEcho() {
        let spoken = VoiceHeuristics.tokens(of: "The test is flaky because of timing.")
        let portion = VoiceHeuristics.userPortion(heard: "the test is flaky tell me about python", spoken: spoken)
        XCTAssertEqual(portion, "tell me about python")
    }


    func testOnlyStopWords() {
        XCTAssertTrue(VoiceHeuristics.isOnlyStopWords("wait stop"))
        XCTAssertFalse(VoiceHeuristics.isOnlyStopWords("wait what"))
        XCTAssertFalse(VoiceHeuristics.isOnlyStopWords(""))
    }


    func testSpeakableStripsMarkdown() {
        XCTAssertEqual(VoiceHeuristics.speakable("**Hi** x"), "Hi x")
    }


    func testLanguageDetectionEnglish() {
        XCTAssertEqual(VoiceHeuristics.languageCode(of: "This is a simple English sentence about testing software."), "en")
    }


    func testVoiceLanguageCodes() {
        XCTAssertEqual(VoiceLanguage.english.code, "en")
        XCTAssertEqual(VoiceLanguage.bangla.code, "bn")
    }


    func testRouterShowVoiceDefault() {
        XCTAssertFalse(AppRouter().showVoice)
    }
}
