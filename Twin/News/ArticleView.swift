import SwiftUI
struct ArticleRow: View {
    let article: Article
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(article.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(3)
            HStack(spacing: 4) {
                Text(article.source)
                Text("·")
                Text(article.date, style: .relative)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}
struct ArticleView: View {
    let article: Article
    @EnvironmentObject var news: NewsStore
    @EnvironmentObject var settings: AppSettings
    @State private var working = false
    @State private var errorText: String?
    var body: some View {
        let summaryKey = "sum-" + article.id
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(article.title)
                    .font(.title3.bold())
                Text("\(article.source) · \(article.date.formatted(date: .abbreviated, time: .shortened))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if !article.snippet.isEmpty {
                    Text(article.snippet)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Label("Summary", systemImage: "text.alignleft")
                        .font(.headline)
                    if let text = news.text(for: summaryKey) {
                        Text(NewsPrompts.clean(text))
                    } else if working {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Summarizing")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Button("Summarize") { summarize() }
                            .buttonStyle(.borderedProminent)
                    }
                    Text("Based on the headline and snippet only.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let errorText {
                        Text(errorText)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                if let url = URL(string: article.link) {
                    Link(destination: url) {
                        Label("Read full article", systemImage: "safari")
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationTitle("Article")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    news.toggleSaved(article)
                } label: {
                    Image(systemName: news.isSaved(article.id) ? "bookmark.fill" : "bookmark")
                }
                if let url = URL(string: article.link) {
                    ShareLink(item: url)
                }
            }
        }
    }
    private func summarize() {
        guard !working else { return }
        working = true
        errorText = nil
        let provider = settings.makeProvider()
        let system = SystemPrompt.build(length: .short, language: settings.language)
        Task {
            defer { working = false }
            do {
                _ = try await news.summarize(article, provider: provider, system: system)
            } catch {
                errorText = error.localizedDescription
            }
        }
    }
}
