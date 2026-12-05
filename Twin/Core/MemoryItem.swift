import Foundation


enum MemoryKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case note
    case preference
    case project
    case idea
    case goal


    var id: String { rawValue }


    var label: String {
        switch self {
        case .note: return "Note"
        case .preference: return "Preference"
        case .project: return "Project"
        case .idea: return "Idea"
        case .goal: return "Goal"
        }
    }


    var plural: String { label + "s" }


    var icon: String {
        switch self {
        case .note: return "note.text"
        case .preference: return "slider.horizontal.3"
        case .project: return "folder"
        case .idea: return "lightbulb"
        case .goal: return "target"
        }
    }
}


struct MemoryItem: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var kind: MemoryKind
    var text: String
    var date: Date


    init(kind: MemoryKind, text: String) {
        self.id = UUID()
        self.kind = kind
        self.text = text
        self.date = Date()
    }
}
