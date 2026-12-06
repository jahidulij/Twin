import SwiftUI

struct MatchRow: View {
    let match: Match
    @EnvironmentObject var sports: SportsStore

    private var statusText: String {
        switch match.state {
        case .pre:
            return match.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
        case .live:
            return match.detail.isEmpty ? "LIVE" : "LIVE · \(match.detail)"
        case .post:
            return match.detail.isEmpty ? "Final" : match.detail
        }
    }

    private var shareText: String {
        "\(match.home) \(match.homeScore) v \(match.away) \(match.awayScore) (\(statusText))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(statusText)
                .font(.caption.weight(.semibold))
                .foregroundStyle(match.state == .live ? Color.red : Color.secondary)
            line(match.home, score: match.homeScore, winner: match.homeWinner)
            line(match.away, score: match.awayScore, winner: match.awayWinner)
        }
        .padding(.vertical, 2)
        .contextMenu {
            favoriteButton(match.home)
            favoriteButton(match.away)
            if match.state == .pre && match.date > Date() {
                if sports.reminded.contains(match.id) {
                    Button {
                        sports.unremind(match.id)
                    } label: {
                        Label("Cancel reminder", systemImage: "bell.slash")
                    }
                } else {
                    Button {
                        Task { await sports.remind(match) }
                    } label: {
                        Label("Remind me", systemImage: "bell")
                    }
                }
            }
            ShareLink(item: shareText)
        }
    }

    private func favoriteButton(_ team: String) -> some View {
        let isFavorite = sports.isFavorite(team)
        return Button {
            sports.toggleFavorite(team)
        } label: {
            Label(
                isFavorite ? "Unfavorite \(team)" : "Favorite \(team)",
                systemImage: isFavorite ? "star.slash" : "star"
            )
        }
    }

    private func line(_ team: String, score: String, winner: Bool) -> some View {
        HStack(spacing: 6) {
            if sports.isFavorite(team) {
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundStyle(.yellow)
            }
            Text(team)
                .fontWeight(winner ? .bold : .regular)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text(match.state == .pre ? "–" : score)
                .monospacedDigit()
                .fontWeight(winner ? .bold : .regular)
        }
    }
}
