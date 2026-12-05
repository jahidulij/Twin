import SwiftUI
import UIKit


struct SavedListView: View {
    @EnvironmentObject var library: LibraryStore
    let query: String


    private var items: [SavedItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return library.saved }
        return library.saved.filter { $0.text.localizedCaseInsensitiveContains(q) }
    }


    var body: some View {
        if library.saved.isEmpty {
            ContentUnavailableView(
                "No bookmarks yet",
                systemImage: "bookmark",
                description: Text("Long-press a message in Chat and tap Bookmark.")
            )
        } else if items.isEmpty {
            ContentUnavailableView.search(text: query)
        } else {
            List {
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.text)
                            .lineLimit(5)
                        Text("\(item.isPrompt ? "Prompt" : "Response") · \(item.date.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .contextMenu {
                        Button {
                            UIPasteboard.general.string = item.text
                        } label: {
                            Label("Copy", systemImage: "doc.on.doc")
                        }
                        ShareLink(item: item.text)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            library.deleteSaved(item.id)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
    }
}
