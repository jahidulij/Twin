import Foundation


struct SavedItem: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var text: String
    var isPrompt: Bool
    var date: Date


    init(text: String, isPrompt: Bool) {
        self.id = UUID()
        self.text = text
        self.isPrompt = isPrompt
        self.date = Date()
    }
}
