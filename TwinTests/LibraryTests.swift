import XCTest
@testable import Twin


@MainActor
final class LibraryTests: XCTestCase {
    private func makeNames() -> (String, String) {
        let id = UUID().uuidString
        return ("\(id)-m.json", "\(id)-s.json")
    }


    private func cleanup(_ names: (String, String)) {
        try? FileManager.default.removeItem(at: LibraryStore.fileURL(names.0))
        try? FileManager.default.removeItem(at: LibraryStore.fileURL(names.1))
    }


    func testMemoryPersistsAndFeedsContext() {
        let names = makeNames()
        defer { cleanup(names) }
        let store = LibraryStore(memoryFile: names.0, savedFile: names.1)
        store.addMemory(kind: .goal, text: "Learn Swift")
        store.addMemory(kind: .goal, text: "Learn Swift")
        XCTAssertEqual(store.memories.count, 1)
        XCTAssertTrue(store.memoryContext().contains("Learn Swift"))
        let reloaded = LibraryStore(memoryFile: names.0, savedFile: names.1)
        XCTAssertEqual(reloaded.memories.count, 1)
    }


    func testToggleSaved() {
        let names = makeNames()
        defer { cleanup(names) }
        let store = LibraryStore(memoryFile: names.0, savedFile: names.1)
        store.toggleSaved(text: "hello", isPrompt: true)
        XCTAssertTrue(store.isSaved("hello"))
        store.toggleSaved(text: "hello", isPrompt: true)
        XCTAssertFalse(store.isSaved("hello"))
    }


    func testPromptIncludesMemory() {
        let prompt = SystemPrompt.build(length: .short, language: .auto, memory: "- Goal: Learn Swift")
        XCTAssertTrue(prompt.contains("Learn Swift"))
        let plain = SystemPrompt.build(length: .short, language: .auto)
        XCTAssertFalse(plain.contains("Known facts"))
    }
}
