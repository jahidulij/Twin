import Foundation


@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var memories: [MemoryItem] = []
    @Published private(set) var saved: [SavedItem] = []


    private let memoryFile: String
    private let savedFile: String


    init(memoryFile: String = "memories.json", savedFile: String = "saved.json") {
        self.memoryFile = memoryFile
        self.savedFile = savedFile
        self.memories = Self.load(memoryFile)
        self.saved = Self.load(savedFile)
    }


    static func fileURL(_ name: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
    }


    private static func load<T: Decodable>(_ name: String) -> [T] {
        guard let data = try? Data(contentsOf: fileURL(name)),
              let items = try? JSONDecoder().decode([T].self, from: data) else { return [] }
        return items
    }


    private static func write<T: Encodable>(_ items: [T], to name: String) {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL(name), options: .atomic)
    }


    func addMemory(kind: MemoryKind, text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, !memories.contains(where: { $0.text == clean }) else { return }
        memories.insert(MemoryItem(kind: kind, text: clean), at: 0)
        Self.write(memories, to: memoryFile)
    }


    func updateMemory(id: UUID, kind: MemoryKind, text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, let index = memories.firstIndex(where: { $0.id == id }) else { return }
        memories[index].kind = kind
        memories[index].text = clean
        Self.write(memories, to: memoryFile)
    }


    func deleteMemory(_ id: UUID) {
        memories.removeAll { $0.id == id }
        Self.write(memories, to: memoryFile)
    }


    func isSaved(_ text: String) -> Bool {
        saved.contains { $0.text == text }
    }


    func toggleSaved(text: String, isPrompt: Bool) {
        if let index = saved.firstIndex(where: { $0.text == text }) {
            saved.remove(at: index)
        } else {
            saved.insert(SavedItem(text: text, isPrompt: isPrompt), at: 0)
        }
        Self.write(saved, to: savedFile)
    }


    func deleteSaved(_ id: UUID) {
        saved.removeAll { $0.id == id }
        Self.write(saved, to: savedFile)
    }


    func memoryContext() -> String {
        var lines: [String] = []
        var total = 0
        for item in memories {
            let line = "- \(item.kind.label): \(item.text)"
            if total + line.count > 2000 { break }
            lines.append(line)
            total += line.count
        }
        return lines.joined(separator: "\n")
    }
}
