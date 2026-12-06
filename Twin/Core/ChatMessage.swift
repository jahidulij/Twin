import Foundation


struct ChatMessage: Identifiable, Codable, Equatable, Sendable {
    enum Role: String, Codable, Sendable {
        case user
        case assistant
    }


    var id: UUID
    var role: Role
    var text: String
    var date: Date
    var images: [String]?
    var imageText: String?
    var docName: String?
    var docText: String?


    init(
        role: Role,
        text: String,
        images: [String]? = nil,
        imageText: String? = nil,
        docName: String? = nil,
        docText: String? = nil
    ) {
        self.id = UUID()
        self.role = role
        self.text = text
        self.date = Date()
        self.images = images
        self.imageText = imageText
        self.docName = docName
        self.docText = docText
    }


    /// Text sent to the model. When vision is true the images travel with the request,
    /// so the on-device image analysis is left out.
    func modelText(vision: Bool) -> String {
        var parts = [text]
        if let docText, !docText.isEmpty {
            parts.append("[Attached document: \(docName ?? "file")]\n\(docText)")
        }
        if !vision, let imageText, !imageText.isEmpty {
            parts.append("[Attached image, analyzed on device]\n\(imageText)")
        }
        return parts.joined(separator: "\n\n")
    }
}
