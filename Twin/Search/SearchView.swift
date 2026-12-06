import SwiftUI

struct SearchView: View {
    @EnvironmentObject var chat: ChatViewModel
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var lessons: LessonStore
    @EnvironmentObject var news: NewsStore
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var history: SearchHistory
    @Environment(\.dismiss) private var dismiss

    @State private var query: String
    @State private var results: [SearchResult] = []
    @State private var filter: SearchCategory?

    init(initialQuery: String = "") {
        _query = State(initialValue: initialQuery)
    }

    private var trimmed: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var visible: [SearchResult] {
        guard let filter else { return results }
        return results.filter { $0.category == filter }
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Search")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                }
                .searchable(
                    text: $query,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Chats, notes, lessons, documents"
                )
                .onSubmit(of: .search) { history.add(query) }
                .task(id: query) {
                    try? await Task.sleep(for: .milliseconds(150))
                    guard !Task.isCancelled else { return }
                    let found = SearchEngine.search(
                        query: query,
                        messages: chat.messages,
                        memories: library.memories,
                        saved: library.saved,
                        lessons: lessons.lessons,
                        articles: news.saved
                    )
                    results = found
                    if let current = filter, !found.contains(where: { $0.category == current }) {
                        filter = nil
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if trimmed.isEmpty {
            recents
        } else {
            VStack(spacing: 0) {
                if !results.isEmpty {
                    chips
                }
                if visible.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    List(visible) { result in
                        row(result)
                    }
                    .listStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var recents: some View {
        if history.items.isEmpty {
            ContentUnavailableView(
                "Search everything",
                systemImage: "magnifyingglass",
                description: Text("Chats, notes, projects, bookmarks, lessons, documents and saved articles.")
            )
        } else {
            List {
                Section {
                    ForEach(history.items, id: \.self) { item in
                        Button {
                            query = item
                        } label: {
                            Label(item, systemImage: "clock.arrow.circlepath")
                                .foregroundStyle(.primary)
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                history.remove(item)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text("Recent")
                        Spacer()
                        Button("Clear") { history.clear() }
                            .font(.footnote)
                            .textCase(nil)
                    }
                }
            }
        }
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("All (\(results.count))", selected: filter == nil) {
                    filter = nil
                }
                ForEach(SearchCategory.allCases) { category in
                    let count = results.filter { $0.category == category }.count
                    if count > 0 {
                        chip("\(category.label) (\(count))", selected: filter == category) {
                            filter = category
                        }
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }

    private func chip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(selected ? Color.accentColor : Color(.secondarySystemBackground), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func row(_ result: SearchResult) -> some View {
        Button {
            open(result)
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: result.category.icon)
                    .foregroundStyle(.tint)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 3) {
                    Text(result.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(result.snippet)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                    Text(result.date.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func open(_ result: SearchResult) {
        history.add(query)
        let searched = trimmed
        switch result.target {
        case .message(let id):
            router.openMessage(id)
        case .memory:
            router.openLibrary(mode: .memory, query: searched)
        case .saved:
            router.openLibrary(mode: .saved, query: searched)
        case .lesson(let topic):
            router.learn(topic)
        case .article:
            router.openNews(.saved)
        }
        dismiss()
    }
}
