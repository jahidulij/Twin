import XCTest
import UIKit
@testable import Twin


final class AttachmentTests: XCTestCase {
    func testLegacyMessageDecodes() throws {
        let json = #"[{"id":"\#(UUID().uuidString)","role":"user","text":"hi","date":0}]"#
        let decoded = try JSONDecoder().decode([ChatMessage].self, from: Data(json.utf8))
        XCTAssertEqual(decoded.first?.text, "hi")
        XCTAssertNil(decoded.first?.images)
        XCTAssertNil(decoded.first?.docText)
    }


    func testModelTextHandlesVisionFlag() {
        let message = ChatMessage(
            role: .user,
            text: "Summarize",
            images: ["a.jpg"],
            imageText: "STOP sign",
            docName: "doc.pdf",
            docText: "Body text"
        )
        XCTAssertTrue(message.modelText(vision: false).contains("STOP sign"))
        XCTAssertFalse(message.modelText(vision: true).contains("STOP sign"))
        XCTAssertTrue(message.modelText(vision: true).contains("Body text"))
        XCTAssertTrue(message.modelText(vision: true).hasPrefix("Summarize"))
    }


    func testImageSaveDownscalesAndDeletes() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: 3000, height: 1500)
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
        let name = try XCTUnwrap(AttachmentStore.save(image))
        let loaded = try XCTUnwrap(AttachmentStore.image(named: name))
        let longest = max(loaded.size.width * loaded.scale, loaded.size.height * loaded.scale)
        XCTAssertLessThanOrEqual(longest, 1568)
        XCTAssertGreaterThan(longest, 1000)
        XCTAssertNotNil(AttachmentStore.data(name))
        AttachmentStore.delete([name])
        XCTAssertNil(AttachmentStore.data(name))
    }


    func testReadsTextFile() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).txt")
        try "Hello document".write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        let output = try DocumentReader.read(url: url)
        XCTAssertEqual(output.text, "Hello document")
        XCTAssertEqual(output.name, url.lastPathComponent)
    }


    func testEmptyFileThrows() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).txt")
        try "   \n".write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertThrowsError(try DocumentReader.read(url: url))
    }


    func testTruncate() {
        let long = String(repeating: "a", count: DocumentReader.maxChars + 500)
        let result = DocumentReader.truncate(long)
        XCTAssertTrue(result.contains("[Truncated]"))
        XCTAssertLessThan(result.count, long.count)
        XCTAssertEqual(DocumentReader.truncate("short"), "short")
    }


    func testDraftDefaults() {
        var draft = AttachmentDraft()
        XCTAssertTrue(draft.isEmpty)
        draft.images = ["a.jpg", "b.jpg"]
        draft.analysis = ["a.jpg": "Text A", "b.jpg": ""]
        XCTAssertFalse(draft.isEmpty)
        XCTAssertTrue(draft.imageText.contains("Image 1:"))
        XCTAssertFalse(draft.imageText.contains("Image 2:"))
        XCTAssertTrue(draft.defaultPrompt.contains("image"))
        draft.docName = "x.pdf"
        XCTAssertTrue(draft.defaultPrompt.contains("document"))
    }
}
