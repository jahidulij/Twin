import SwiftUI


struct MemoryListView: View {
    @EnvironmentObject var library: LibraryStore
    let query: String
    @State private var editorTarget: EditorTarget?


    private var filtered: [MemoryItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return library.memories }
        return library.memories.filter { $0.text.localizedCaseInsensitiveContains(q) }
    }


    var body: some View {
        let current = filtered
        Group {
            if library.memories.isEmpty {
                ContentUnavailableView {
                    Label("No memories yet", systemImage: "brain")
                } description: {
                    Text("Add notes, preferences, projects, ideas and goals. Twin uses them in chat.")
                } actions: {
                    Button("Add Memory") { editorTarget = .new }
                }
            } else if current.isEmpty {
                ContentUnavailableView.search(text: query)
            } else {
                List {
                    ForEach(MemoryKind.allCases) { kind in
                        let rows = current.filter { $0.kind == kind }
                        if !rows.isEmpty {
                            Section(kind.plural) {
                                ForEach(rows) { item in
                                    Button {
                                        editorTarget = .edit(item)
                                    } label: {
                                        Text(item.text)
                                            .foregroundStyle(.primary)
                                            .multilineTextAlignment(.leading)
                                            .lineLimit(4)
                                    }
                                    .swipeActions {
                                        Button(role: .destructive) {
                                            library.deleteMemory(item.id)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editorTarget = .new
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(item: $editorTarget) { target in
            MemoryEditor(existing: target.item)
        }
    }
}
