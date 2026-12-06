import Foundation
import UserNotifications

@MainActor
final class SportsStore: ObservableObject {
    struct Cache: Codable {
        var matches: [String: [Match]] = [:]
        var standings: [String: [StandingRow]] = [:]
        var updated: [String: Date] = [:]
    }

    struct Prefs: Codable {
        var favorites: [String] = []
        var reminded: [String] = []
    }

    @Published private(set) var matches: [String: [Match]] = [:]
    @Published private(set) var standings: [String: [StandingRow]] = [:]
    @Published private(set) var updated: [String: Date] = [:]
    @Published private(set) var favorites: [String] = []
    @Published private(set) var reminded: Set<String> = []
    @Published private(set) var loading: Set<String> = []
    @Published private(set) var failed: Set<String> = []
    @Published var autoRemind: Bool {
        didSet { UserDefaults.standard.set(autoRemind, forKey: "sportsAutoRemind") }
    }

    private let cacheFile: String
    private let prefsFile: String

    init(cacheFile: String = "sports-cache.json", prefsFile: String = "sports-prefs.json") {
        self.cacheFile = cacheFile
        self.prefsFile = prefsFile
        autoRemind = UserDefaults.standard.bool(forKey: "sportsAutoRemind")
        let cache = Self.load(Cache.self, from: cacheFile) ?? Cache()
        matches = cache.matches
        standings = cache.standings
        updated = cache.updated
        let prefs = Self.load(Prefs.self, from: prefsFile) ?? Prefs()
        favorites = prefs.favorites
        reminded = Set(prefs.reminded)
    }

    // MARK: Files

    static func fileURL(_ name: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
    }

    private static func load<T: Decodable>(_ type: T.Type, from name: String) -> T? {
        guard let data = try? Data(contentsOf: fileURL(name)) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private static func write<T: Encodable>(_ value: T, to name: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: fileURL(name), options: .atomic)
    }

    private func persist() {
        Self.write(Cache(matches: matches, standings: standings, updated: updated), to: cacheFile)
    }

    private func persistPrefs() {
        Self.write(Prefs(favorites: favorites, reminded: Array(reminded)), to: prefsFile)
    }

    // MARK: URLs

    static func key(_ league: SportsLeague, _ mode: SportsMode) -> String {
        "\(league.rawValue)-\(mode.rawValue)"
    }

    static func dayString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd"
        return formatter.string(from: date)
    }

    static func scoreboardURL(_ league: SportsLeague, upcoming: Bool) -> String {
        let calendar = Calendar.current
        let today = Date()
        let start = calendar.date(byAdding: .day, value: upcoming ? 1 : -1, to: today) ?? today
        let end = calendar.date(byAdding: .day, value: upcoming ? 7 : 0, to: today) ?? today
        return "https://site.api.espn.com/apis/site/v2/sports/soccer/\(league.slug)/scoreboard?dates=\(dayString(start))-\(dayString(end))&limit=100"
    }

    static func standingsURL(_ league: SportsLeague) -> String {
        "https://site.api.espn.com/apis/v2/sports/soccer/\(league.slug)/standings"
    }

    static func cricketURL() -> String {
        let zone = TimeZone.current.identifier.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "UTC"
        return "https://site.api.espn.com/apis/personalized/v2/scoreboard/header?sport=cricket&region=in&tz=\(zone)"
    }

    nonisolated private static func download(_ urlString: String) async throws -> Data {
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue("Mozilla/5.0 (iPhone) Twin", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    // MARK: Data

    func list(_ league: SportsLeague, _ mode: SportsMode) -> [Match] {
        matches[Self.key(league, mode)] ?? []
    }

    func put(_ list: [Match], key: String) {
        matches[key] = list
        updated[key] = Date()
        persist()
    }

    static func sortedScores(_ list: [Match]) -> [Match] {
        list.sorted { a, b in
            if (a.state == .live) != (b.state == .live) { return a.state == .live }
            return a.date > b.date
        }
    }

    func refresh(_ league: SportsLeague, mode: SportsMode, force: Bool = false) async {
        if league.isCricket && mode == .table { return }
        let key = Self.key(league, mode)
        if loading.contains(key) { return }
        let ttl: TimeInterval = mode == .scores ? 60 : 900
        if !force, let last = updated[key], Date().timeIntervalSince(last) < ttl { return }
        loading.insert(key)
        failed.remove(key)
        defer { loading.remove(key) }
        do {
            if league.isCricket {
                let data = try await Self.download(Self.cricketURL())
                let parsed = await Task.detached { SportsParser.header(data) }.value
                guard let all = parsed else { throw URLError(.cannotParseResponse) }
                let scoresKey = Self.key(league, .scores)
                let upcomingKey = Self.key(league, .upcoming)
                put(Self.sortedScores(all.filter { $0.state != .pre }), key: scoresKey)
                put(all.filter { $0.state == .pre }.sorted { $0.date < $1.date }, key: upcomingKey)
                failed.remove(scoresKey)
                failed.remove(upcomingKey)
            } else if mode == .table {
                let data = try await Self.download(Self.standingsURL(league))
                let parsed = await Task.detached { SportsParser.standings(data) }.value
                guard let rows = parsed, !rows.isEmpty else { throw URLError(.cannotParseResponse) }
                standings[key] = rows
                updated[key] = Date()
                persist()
            } else {
                let upcoming = mode == .upcoming
                let data = try await Self.download(Self.scoreboardURL(league, upcoming: upcoming))
                let series = league.label
                let parsed = await Task.detached { SportsParser.scoreboard(data, series: series) }.value
                guard let found = parsed else { throw URLError(.cannotParseResponse) }
                put(upcoming ? found.sorted { $0.date < $1.date } : Self.sortedScores(found), key: key)
            }
        } catch {
            failed.insert(key)
        }
        if mode == .upcoming && autoRemind {
            await applyAutoReminders()
        }
    }

    func homeMatches(limit: Int = 3) -> [Match] {
        var seen = Set<String>()
        var unique: [Match] = []
        for match in matches.values.flatMap({ $0 }) where match.state != .pre {
            if seen.insert(match.id).inserted {
                unique.append(match)
            }
        }
        return Array(Self.sortedScores(unique).prefix(limit))
    }

    // MARK: Favorites

    func isFavorite(_ team: String) -> Bool {
        favorites.contains(team)
    }

    func toggleFavorite(_ team: String) {
        if let index = favorites.firstIndex(of: team) {
            favorites.remove(at: index)
        } else {
            favorites.append(team)
        }
        persistPrefs()
    }

    func involvesFavorite(_ match: Match) -> Bool {
        favorites.contains(match.home) || favorites.contains(match.away)
    }

    func favoriteMatches() -> [Match] {
        var byID: [String: Match] = [:]
        for match in matches.values.flatMap({ $0 }) where involvesFavorite(match) {
            byID[match.id] = match
        }
        func rank(_ match: Match) -> Int {
            switch match.state {
            case .live: return 0
            case .pre: return 1
            case .post: return 2
            }
        }
        return byID.values.sorted { a, b in
            if rank(a) != rank(b) { return rank(a) < rank(b) }
            if a.state == .post { return a.date > b.date }
            return a.date < b.date
        }
    }

    // MARK: Reminders

    @discardableResult
    func remind(_ match: Match) async -> Bool {
        let fire = match.date.addingTimeInterval(-600)
        guard fire > Date() else { return false }
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return false }
        let content = UNMutableNotificationContent()
        content.title = "\(match.home) vs \(match.away)"
        content.body = "Starts in 10 minutes."
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        let request = UNNotificationRequest(identifier: "match-\(match.id)", content: content, trigger: trigger)
        try? await center.add(request)
        reminded.insert(match.id)
        persistPrefs()
        return true
    }

    func unremind(_ id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["match-\(id)"])
        reminded.remove(id)
        persistPrefs()
    }

    func applyAutoReminders() async {
        guard autoRemind, !favorites.isEmpty else { return }
        let soon = Date().addingTimeInterval(600)
        let candidates = matches.values.flatMap { $0 }.filter {
            $0.state == .pre && $0.date > soon && involvesFavorite($0) && !reminded.contains($0.id)
        }
        for match in candidates {
            await remind(match)
        }
    }
}
