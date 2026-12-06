import Foundation

enum SportsParser {
    static func text(_ value: Any?) -> String {
        if let string = value as? String { return string }
        if let number = value as? NSNumber { return number.stringValue }
        return ""
    }

    static func number(_ value: Any?) -> Int {
        if let number = value as? NSNumber { return number.intValue }
        if let string = value as? String, let parsed = Double(string) { return Int(parsed) }
        return 0
    }

    static func parseDate(_ value: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        let formats = [
            "yyyy-MM-dd'T'HH:mm'Z'",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        ]
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: value) {
                return date
            }
        }
        return ISO8601DateFormatter().date(from: value)
    }

    static func mapState(_ value: String) -> MatchState {
        switch value.lowercased() {
        case "in": return .live
        case "post": return .post
        default: return .pre
        }
    }

    static func teamName(_ competitor: [String: Any]) -> String {
        let team = competitor["team"] as? [String: Any]
        for key in ["displayName", "name", "abbreviation"] {
            let value = text(team?[key])
            if !value.isEmpty { return value }
        }
        for key in ["displayName", "name", "abbreviation"] {
            let value = text(competitor[key])
            if !value.isEmpty { return value }
        }
        return "TBD"
    }

    private static func root(_ data: Data) -> [String: Any]? {
        (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    static func scoreboard(_ data: Data, series: String) -> [Match]? {
        guard let root = root(data), let events = root["events"] as? [[String: Any]] else { return nil }
        var result: [Match] = []
        for event in events {
            let id = text(event["id"])
            guard !id.isEmpty,
                  let competition = (event["competitions"] as? [[String: Any]])?.first,
                  let competitors = competition["competitors"] as? [[String: Any]],
                  competitors.count >= 2 else { continue }
            let status = event["status"] as? [String: Any]
            let type = status?["type"] as? [String: Any]
            var detail = text(type?["shortDetail"])
            if detail.isEmpty { detail = text(type?["detail"]) }
            let home = competitors.first(where: { text($0["homeAway"]) == "home" }) ?? competitors[0]
            let away = competitors.first(where: { text($0["homeAway"]) == "away" }) ?? competitors[1]
            result.append(Match(
                id: id,
                series: series,
                home: teamName(home),
                away: teamName(away),
                homeScore: text(home["score"]),
                awayScore: text(away["score"]),
                homeWinner: (home["winner"] as? Bool) ?? false,
                awayWinner: (away["winner"] as? Bool) ?? false,
                state: mapState(text(type?["state"])),
                detail: detail,
                date: parseDate(text(event["date"])) ?? Date()
            ))
        }
        return result
    }

    static func header(_ data: Data) -> [Match]? {
        guard let root = root(data), let sports = root["sports"] as? [[String: Any]] else { return nil }
        var result: [Match] = []
        var seen = Set<String>()
        for sport in sports {
            for league in (sport["leagues"] as? [[String: Any]]) ?? [] {
                let series = text(league["name"])
                for event in (league["events"] as? [[String: Any]]) ?? [] {
                    let id = text(event["id"])
                    guard !id.isEmpty,
                          seen.insert(id).inserted,
                          let competitors = event["competitors"] as? [[String: Any]],
                          competitors.count >= 2 else { continue }
                    let fullStatus = event["fullStatus"] as? [String: Any]
                    let type = fullStatus?["type"] as? [String: Any]
                    var stateText = text(type?["state"])
                    if stateText.isEmpty { stateText = text(event["status"]) }
                    var detail = text(type?["shortDetail"])
                    if detail.isEmpty { detail = text(type?["detail"]) }
                    if detail.isEmpty { detail = text(event["summary"]) }
                    let first = competitors[0]
                    let second = competitors[1]
                    result.append(Match(
                        id: id,
                        series: series,
                        home: teamName(first),
                        away: teamName(second),
                        homeScore: text(first["score"]),
                        awayScore: text(second["score"]),
                        homeWinner: (first["winner"] as? Bool) ?? false,
                        awayWinner: (second["winner"] as? Bool) ?? false,
                        state: mapState(stateText),
                        detail: detail,
                        date: parseDate(text(event["date"])) ?? Date()
                    ))
                }
            }
        }
        return result
    }

    static func standings(_ data: Data) -> [StandingRow]? {
        guard let root = root(data), let children = root["children"] as? [[String: Any]] else { return nil }
        var rows: [StandingRow] = []
        for child in children {
            let entries = ((child["standings"] as? [String: Any])?["entries"] as? [[String: Any]]) ?? []
            for (index, entry) in entries.enumerated() {
                let team = entry["team"] as? [String: Any]
                var name = text(team?["displayName"])
                if name.isEmpty { name = text(team?["name"]) }
                guard !name.isEmpty else { continue }
                var stats: [String: Int] = [:]
                for stat in (entry["stats"] as? [[String: Any]]) ?? [] {
                    let key = text(stat["name"])
                    guard !key.isEmpty else { continue }
                    stats[key] = number(stat["value"] ?? stat["displayValue"])
                }
                rows.append(StandingRow(
                    rank: stats["rank"] ?? (index + 1),
                    team: name,
                    played: stats["gamesPlayed"] ?? 0,
                    won: stats["wins"] ?? 0,
                    drawn: stats["ties"] ?? stats["draws"] ?? 0,
                    lost: stats["losses"] ?? 0,
                    diff: stats["pointDifferential"] ?? 0,
                    points: stats["points"] ?? 0
                ))
            }
        }
        if children.count > 1 {
            rows.sort {
                if $0.points != $1.points { return $0.points > $1.points }
                return $0.diff > $1.diff
            }
            for index in rows.indices {
                rows[index].rank = index + 1
            }
        } else {
            rows.sort { $0.rank < $1.rank }
        }
        return rows
    }
}
