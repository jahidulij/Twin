import XCTest
@testable import Twin


final class CoreTests: XCTestCase {
    func testPromptContainsLengthAndLanguage() {
        let prompt = SystemPrompt.build(length: .short, language: .bangla)
        XCTAssertTrue(prompt.contains("very short"))
        XCTAssertTrue(prompt.contains("Bangla"))
    }


    func testMessageRoundTrip() throws {
        let original = ChatMessage(role: .user, text: "hello")
        let data = try JSONEncoder().encode([original])
        let decoded = try JSONDecoder().decode([ChatMessage].self, from: data)
        XCTAssertEqual(decoded.first?.text, "hello")
        XCTAssertEqual(decoded.first?.role, .user)
    }


    func testProviderDefaults() {
        XCTAssertFalse(ProviderKind.apple.isCloud)
        XCTAssertTrue(ProviderKind.claude.isCloud)
        XCTAssertFalse(ProviderKind.claude.defaultModel.isEmpty)
    }
}
