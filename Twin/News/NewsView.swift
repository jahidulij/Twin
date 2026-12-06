import SwiftUI
struct NewsView: View {
    @EnvironmentObject var news: NewsStore
    @EnvironmentObject var settings: AppSettings
    @State private var selection: NewsSelection
    @State private var briefing = false
    @State private var briefError: String?
    init(initial: NewsSelection) {
        _selection = State(initialValue: initial)
    }
    var body: some View {
        VStack(spacing: 0) {
            chips
            content
        }
        .navigationTitle("News")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: selection) {
            if case .category(let category) = selection {
                await news.refresh(category)
            }
        }
        .onChange(of: selection) { _, _ in briefError = nil }
    }
    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(NewsCategory.allCases) { category in
                    chip(category.label, icon: category.icon, selected: selection == .category(category)) {
                        selection = .category(category)
                    }
                }
                chip("Saved (\(news.saved.count))", icon: "bookmark", selected: selection == .saved) {
                    selection = .saved
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }
    private func chip(_ title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(selected ? Color.accentColor : Color(.secondarySystemBackground), in: Capsule())
        }
        .buttonStyle(.plain)
    }
    @ViewBuilder
    private var content: some View {
        switch selection {
        case .saved:
            savedList
        case .category(let category):
            categoryList(category)
        }
    }
    @ViewBuilder
    private var savedList: some View {
        if news.saved.isEmpty {
            ContentUnavailableView(
                "No saved articles",
                systemImage: "bookmark",
                description: Text("Open an article and tap the bookmark icon.")
            )
        } else {
            List {
                ForEach(news.saved) { article in
                    NavigationLink(value: article) {
                        ArticleRow(article: article)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            news.toggleSaved(article)
                        } label: {
                            Label("Remove", systemImage: "bookmark.slash")
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
    }
    private func categoryList(_ category: NewsCategory) -> some View {
        let articles = news.articles(for: category)
        let isLoading = news.loading.contains(category.rawValue)
        return List {
            Section {
                briefCard(category, hasArticles: !articles.isEmpty)
            }
            if articles.isEmpty {
                Section {
                    if isLoading {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Loading headlines")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(news.failed.contains(category.rawValue)
                                 ? "Could not load headlines. Check your connection."
                                 : "No headlines yet.")
                                .foregroundStyle(.secondary)
                            Button("Retry") {
                                Task { await news.refresh(category, force: true) }
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
            } else {
                Section {
                    ForEach(articles) { article in
                        NavigationLink(value: article) {
                            ArticleRow(article: article)
                        }
                    }
                } footer: {
                    Text(footerText(category))
                }
            }
        }
        .refreshable { await news.refresh(category, force: true) }
    }
    @ViewBuilder
    private func briefCard(_ category: NewsCategory, hasArticles: Bool) -> some View {
        let key = NewsStore.digestKey(category)
        VStack(alignment: .leading, spacing: 8) {
            Label("Brief", systemImage: "text.alignleft")
                .font(.headline)
            if let text = news.text(for: key) {
                Text(NewsPrompts.clean(text))
                if briefing {
                    ProgressView()
                } else {
                    Button {
                        generateBrief(category)
                    } label: {
                        Label("Refresh brief", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.borderless)
                }
            } else if briefing {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Writing brief")
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("A summary of today's headlines, readable in under a minute.")
                    .foregroundStyle(.secondary)
                Button("Generate brief") { generateBrief(category) }
                    .buttonStyle(.borderless)
                    .disabled(!hasArticles)
            }
            if let briefError {
                Text(briefError)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
    }
    private func footerText(_ category: NewsCategory) -> String {
        let key = category.rawValue
        guard let date = news.updated[key] else { return "" }
        let time = date.formatted(date: .abbreviated, time: .shortened)
        if news.failed.contains(key) {
            return "Offline. Showing headlines saved \(time)."
        }
        return "Updated \(time)."
    }
    private func generateBrief(_ category: NewsCategory) {
        guard !briefing else { return }
        briefing = true
        briefError = nil
        let provider = settings.makeProvider()
        let system = SystemPrompt.build(length: .short, language: settings.language)
        Task {
            defer { briefing = false }
            do {
                _ = try await news.generateDigest(category, provider: provider, system: system)
            } catch {
                briefError = error.localizedDescription
            }
        }
    }
}
