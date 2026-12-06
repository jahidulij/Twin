import Foundation

enum MatchState: String, Codable, Sendable {
    case pre
    case live
    case post
}

struct Match: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var series: String
    var home: String
    var away: String
    var homeScore: String
    var awayScore: String
    var homeWinner: Bool
    var awayWinner: Bool
    var state: MatchState
    var detail: String
    var date: Date
}

struct StandingRow: Identifiable, Codable, Hashable, Sendable {
    var rank: Int
    var team: String
    var played: Int
    var won: Int
    var drawn: Int
    var lost: Int
    var diff: Int
    var points: Int

    var id: String { team }
}

enum SportsLeague: String, CaseIterable, Identifiable, Codable, Sendable {
    case cricket
    case premier
    case champions
    case laliga
    case seriea
    case bundesliga
    case ligue1
    case mls

    var id: String { rawValue }

    var label: String {
        switch self {
        case .cricket: return "Cricket"
        case .premier: return "Premier League"
        case .champions: return "Champions League"
        case .laliga: return "La Liga"
        case .seriea: return "Serie A"
        case .bundesliga: return "Bundesliga"
        case .ligue1: return "Ligue 1"
        case .mls: return "MLS"
        }
    }

    var icon: String {
        self == .cricket ? "cricket.ball" : "soccerball"
    }

    var slug: String {
        switch self {
        case .cricket: return ""
        case .premier: return "eng.1"
        case .champions: return "uefa.champions"
        case .laliga: return "esp.1"
        case .seriea: return "ita.1"
        case .bundesliga: return "ger.1"
        case .ligue1: return "fra.1"
        case .mls: return "usa.1"
        }
    }

    var isCricket: Bool { self == .cricket }
    var hasTable: Bool { self != .cricket }
}

enum SportsMode: String, CaseIterable, Identifiable {
    case scores
    case upcoming
    case table

    var id: String { rawValue }

    var label: String {
        switch self {
        case .scores: return "Scores"
        case .upcoming: return "Upcoming"
        case .table: return "Table"
        }
    }
}

enum SportsSelection: Hashable {
    case league(SportsLeague)
    case favorites
}
