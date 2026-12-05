import SwiftUI


enum EditorTarget: Identifiable {
    case new
    case edit(MemoryItem)


    var id: String {
        switch self {
        case .new: return "new"
        case .edit(let item): return item.id.uuidString
        }
    }


    var item: MemoryItem? {
        if case .edit(let item) = self { return item }
        return nil
    }
}


struct MemoryEditor: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var library: LibraryStore


    let existing: MemoryItem?
    @State private var kind: MemoryKind
    @State private var text: String


    init(existing: MemoryItem?) {
        self.existing = existing
        _kind = State(initialValue: existing?.kind ?? .note)
        _text = State(initialValue: existing?.text ?? "")
    }


    var body: some View {
        NavigationStack {
            Form {
                Picker("Type", selection: $kind) {
                    ForEach(MemoryKind.allCases) { item in
                        Label(item.label, systemImage: item.icon).tag(item)
                    }
                }
                Section("Text") {
                    TextEditor(text: $text)
                        .frame(minHeight: 140)
                }
            }
            .navigationTitle(existing == nil ? "New Memory" : "Edit Memory")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }


    private func save() {
        if let existing {
            library.updateMemory(id: existing.id, kind: kind, text: text)
        } else {
            library.addMemory(kind: kind, text: text)
        }
        dismiss()
    }
}
