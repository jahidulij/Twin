import Foundation

@MainActor
final class GameStore: ObservableObject {
    struct Stat: Codable, Equatable {
        var best: Int?
        var plays: Int
        var wins: Int

        static let empty = Stat(best: nil, plays: 0, wins: 0)
    }

    struct Saved: Codable {
        var stats: [String: Stat] = [:]
        var favorites: [String] = []
    }

    @Published private(set) var stats: [String: Stat] = [:]
    @Published private(set) var favorites: Set<String> = []
    private let file: String

    init(file: String = "games.json") {
        self.file = file
        if let data = try? Data(contentsOf: Self.fileURL(file)),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            stats = saved.stats
            favorites = Set(saved.favorites)
        }
    }

    static func fileURL(_ name: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
    }

    private func persist() {
        let saved = Saved(stats: stats, favorites: Array(favorites))
        guard let data = try? JSONEncoder().encode(saved) else { return }
        try? data.write(to: Self.fileURL(file), options: .atomic)
    }

    func stat(_ kind: GameKind) -> Stat {
        stats[kind.rawValue] ?? .empty
    }

    func record(_ kind: GameKind, score: Int) {
        var current = stat(kind)
        current.plays += 1
        if let best = current.best {
            current.best = kind.lowerIsBetter ? min(best, score) : max(best, score)
        } else {
            current.best = score
        }
        stats[kind.rawValue] = current
        persist()
    }

    func recordResult(_ kind: GameKind, won: Bool) {
        var current = stat(kind)
        current.plays += 1
        if won { current.wins += 1 }
        stats[kind.rawValue] = current
        persist()
    }

    func isFavorite(_ kind: GameKind) -> Bool {
        favorites.contains(kind.rawValue)
    }

    func toggleFavorite(_ kind: GameKind) {
        if favorites.contains(kind.rawValue) {
            favorites.remove(kind.rawValue)
        } else {
            favorites.insert(kind.rawValue)
        }
        persist()
    }

    func summary(_ kind: GameKind) -> String {
        let current = stat(kind)
        switch kind {
        case .ticTacToe, .chess:
            return current.plays == 0 ? "Not played yet" : "Won \(current.wins) of \(current.plays)"
        case .memory:
            guard let best = current.best else { return "Not played yet" }
            return "Best: \(best) moves"
        case .game2048, .snake:
            guard let best = current.best else { return "Not played yet" }
            return "Best: \(best)"
        case .sudoku, .wordSearch:
            guard let best = current.best else { return "Not played yet" }
            return "Best: \(Clock.text(best))"
        case .quiz, .trivia:
            guard let best = current.best else { return "Not played yet" }
            return "Best: \(best)%"
        }
    }

    func ordered() -> [GameKind] {
        let favorite = GameKind.allCases.filter { isFavorite($0) }
        let others = GameKind.allCases.filter { !isFavorite($0) }
        return favorite + others
    }
}
