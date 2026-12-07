import SwiftUI

struct HomeView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var chat: ChatViewModel
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var lessons: LessonStore
    @EnvironmentObject var history: SearchHistory
    @EnvironmentObject var news: NewsStore
    @EnvironmentObject var sports: SportsStore
    @EnvironmentObject var games: GameStore
    @EnvironmentObject var weather: WeatherStore
    @State private var translateText = ""
    @State private var showSearch = false
    @State private var showWeather = false
    @State private var searchSeed = ""
    @State private var path = NavigationPath()

    private var recentPrompts: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for message in chat.messages.reversed() where message.role == .user {
            if seen.insert(message.text).inserted {
                result.append(message.text)
            }
            if result.count == 3 { break }
        }
        return result
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 16) {
                    summaryCard
                    searchCard
                    voiceCard
                    newsCard
                    sportsCard
                    aiCard
                    learningCard
                    gamesCard
                    recentChatsCard
                    bookmarksCard
                    savedArticlesCard
                    tipCard
                    translateCard
                }
                .padding()
            }
            .navigationTitle("Home")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        path.append(SportsSelection.league(.cricket))
                    } label: {
                        Image(systemName: "sportscourt")
                    }
                    Button {
                        path.append(NewsSelection.category(.world))
                    } label: {
                        Image(systemName: "newspaper")
                    }
                    Button {
                        openSearch("")
                    } label: {
                        Image(systemName: "magnifyingglass")
                    }
                }
            }
            .navigationDestination(for: NewsSelection.self) { selection in
                NewsView(initial: selection)
            }
            .navigationDestination(for: SportsSelection.self) { selection in
                SportsView(initial: selection)
            }
            .navigationDestination(for: Article.self) { article in
                ArticleView(article: article)
            }
            .navigationDestination(for: GamesRoute.self) { _ in
                GamesView()
            }
            .navigationDestination(for: GameKind.self) { kind in
                GameHost(kind: kind)
            }
            .sheet(isPresented: $showSearch) {
                SearchView(initialQuery: searchSeed)
            }
            .sheet(isPresented: $showWeather) {
                WeatherSheet()
            }
            .task {
                await weather.refresh()
                await news.refresh(.world)
                await news.refresh(.ai)
                await sports.refresh(.cricket, mode: .scores)
            }
            .onAppear { consumeNews() }
            .onChange(of: router.pendingNews) { _, _ in consumeNews() }
        }
    }

    private func consumeNews() {
        guard let selection = router.pendingNews else { return }
        router.pendingNews = nil
        path = NavigationPath()
        path.append(selection)
    }

    private func openSearch(_ seed: String) {
        searchSeed = seed
        showSearch = true
    }

    private var summaryCard: some View {
        Card(title: "Today's Summary", icon: "sun.max") {
            Text(HomeContent.greeting(hour: Calendar.current.component(.hour, from: Date())))
                .font(.title2.bold())
            Text(Date.now.formatted(date: .complete, time: .omitted))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            weatherRow
            HStack {
                stat(chat.messages.count, "Messages")
                stat(lessons.lessons.count, "Lessons")
                stat(library.saved.count, "Bookmarks")
                stat(library.memories.count, "Memories")
            }
        }
    }

    private var weatherRow: some View {
        Button {
            showWeather = true
        } label: {
            weatherContent
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var weatherContent: some View {
        if weather.city == nil {
            Label("Add your city for weather", systemImage: "cloud.sun")
                .foregroundStyle(.secondary)
        } else if let snapshot = weather.snapshot {
            HStack(spacing: 12) {
                Image(systemName: WeatherCodes.symbol(snapshot.code))
                    .font(.title)
                    .symbolRenderingMode(.multicolor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(WeatherFormat.degrees(snapshot.tempC, fahrenheit: weather.useFahrenheit)) · \(WeatherCodes.text(snapshot.code))")
                        .font(.headline)
                    Text("\(snapshot.cityName) · H \(WeatherFormat.degrees(snapshot.highC, fahrenheit: weather.useFahrenheit)) L \(WeatherFormat.degrees(snapshot.lowC, fahrenheit: weather.useFahrenheit)) · \(snapshot.rainChance)% rain")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let advice = WeatherCodes.advice(snapshot) {
                        Text(advice)
                            .font(.caption)
                    }
                    if weather.failed {
                        Text("Offline. Updated \(snapshot.updated.formatted(date: .omitted, time: .shortened)).")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
        } else if weather.loading {
            HStack(spacing: 10) {
                ProgressView()
                Text("Loading weather")
                    .foregroundStyle(.secondary)
            }
        } else {
            Label(weather.failed ? "Could not load weather. Tap to retry or change city." : "Weather", systemImage: "cloud")
                .foregroundStyle(.secondary)
        }
    }

    private var searchCard: some View {
        Card(title: "Search", icon: "magnifyingglass") {
            Button {
                openSearch("")
            } label: {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text("Search chats, notes, lessons")
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            ForEach(Array(history.items.prefix(3)), id: \.self) { item in
                row(item, icon: "clock.arrow.circlepath") {
                    openSearch(item)
                }
            }
        }
    }

    private var voiceCard: some View {
        Card(title: "Voice Assistant", icon: "mic") {
            Text("Talk to Twin hands-free. Speak over it to interrupt.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Start Voice Chat") { router.showVoice = true }
                .buttonStyle(.borderedProminent)
        }
    }

    private var newsCard: some View {
        Card(title: "Daily News", icon: "newspaper") {
            headlines(for: .world)
            Button("Open News") { path.append(NewsSelection.category(.world)) }
                .buttonStyle(.bordered)
        }
    }

    private var sportsCard: some View {
        Card(title: "Sports", icon: "sportscourt") {
            let items = sports.homeMatches()
            if items.isEmpty {
                Text("Live scores, schedules and tables. Open Sports to load them.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(items) { match in
                    row(summary(match), icon: match.state == .live ? "dot.radiowaves.left.and.right" : "sportscourt") {
                        path.append(SportsSelection.league(.cricket))
                    }
                }
            }
            HStack(spacing: 8) {
                Button("Cricket") { path.append(SportsSelection.league(.cricket)) }
                Button("Football") { path.append(SportsSelection.league(.premier)) }
                Button("Favorites") { path.append(SportsSelection.favorites) }
            }
            .buttonStyle(.bordered)
        }
    }

    private func summary(_ match: Match) -> String {
        let prefix = match.state == .live ? "LIVE · " : ""
        return "\(prefix)\(match.home) \(match.homeScore) v \(match.away) \(match.awayScore)"
    }

    private var aiCard: some View {
        Card(title: "AI Updates", icon: "sparkles") {
            headlines(for: .ai)
            Button("More AI news") { path.append(NewsSelection.category(.ai)) }
                .buttonStyle(.bordered)
        }
    }

    private var gamesCard: some View {
        Card(title: "Games", icon: "gamecontroller") {
            ForEach(Array(games.ordered().prefix(4))) { kind in
                row("\(kind.title) · \(games.summary(kind))", icon: kind.icon) {
                    path.append(kind)
                }
            }
            Button("All Games") { path.append(GamesRoute()) }
                .buttonStyle(.bordered)
        }
    }

    @ViewBuilder
    private func headlines(for category: NewsCategory) -> some View {
        let list = Array(news.articles(for: category).prefix(3))
        if list.isEmpty {
            Text(news.loading.contains(category.rawValue) ? "Loading headlines" : "No headlines yet. Open News to load them.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } else {
            ForEach(list) { article in
                row(article.title, icon: "newspaper") {
                    path.append(article)
                }
            }
        }
    }

    private var savedArticlesCard: some View {
        Card(title: "Saved Articles", icon: "doc.text") {
            if news.saved.isEmpty {
                Text("Open an article in News and tap the bookmark icon.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(news.saved.prefix(2))) { article in
                    row(article.title, icon: "bookmark.fill") {
                        path.append(article)
                    }
                }
                Button("Open Saved (\(news.saved.count))") { path.append(NewsSelection.saved) }
                    .buttonStyle(.bordered)
            }
        }
    }

    private var learningCard: some View {
        Card(title: "Continue Learning", icon: "graduationcap") {
            ForEach(HomeContent.topicsOfDay(), id: \.self) { topic in
                row(topic, icon: lessons.lesson(for: topic) == nil ? "book" : "checkmark.circle") {
                    router.learn(topic)
                }
            }
        }
    }

    private var recentChatsCard: some View {
        Card(title: "Recent Chats", icon: "bubble.left.and.bubble.right") {
            if recentPrompts.isEmpty {
                Text("No chats yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Open Chat") { router.tab = .chat }
                    .buttonStyle(.bordered)
            } else {
                ForEach(recentPrompts, id: \.self) { prompt in
                    row(prompt, icon: "arrow.uturn.left") {
                        router.ask(prompt, autoSend: false)
                    }
                }
            }
        }
    }

    private var bookmarksCard: some View {
        Card(title: "Bookmarks", icon: "bookmark") {
            if library.saved.isEmpty {
                Text("Long-press a message in Chat and tap Bookmark.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(library.saved.prefix(3))) { item in
                    row(item.text, icon: "bookmark.fill") {
                        router.tab = .library
                    }
                }
            }
        }
    }

    private var tipCard: some View {
        Card(title: "QA Tip of the Day", icon: "checkmark.seal") {
            Text(HomeContent.tipOfDay())
                .font(.body)
        }
    }

    private var translateCard: some View {
        Card(title: "Quick Translate", icon: "character.bubble") {
            TextField("Text to translate", text: $translateText, axis: .vertical)
                .lineLimit(1...3)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            HStack(spacing: 8) {
                Button("To Bangla") { translate(toBangla: true) }
                Button("To English") { translate(toBangla: false) }
            }
            .buttonStyle(.bordered)
            .disabled(translateText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private func translate(toBangla: Bool) {
        let text = translateText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        translateText = ""
        router.ask(HomeContent.translatePrompt(text, toBangla: toBangla), autoSend: true)
    }

    private func stat(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.title3.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func row(_ text: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .foregroundStyle(.tint)
                    .frame(width: 22)
                Text(text)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
