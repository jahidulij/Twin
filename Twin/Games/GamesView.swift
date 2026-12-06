import SwiftUI

struct GamesView: View {
    @EnvironmentObject var games: GameStore

    var body: some View {
        List {
            Section {
                ForEach(games.ordered()) { kind in
                    NavigationLink(value: kind) {
                        HStack(spacing: 12) {
                            Image(systemName: kind.icon)
                                .font(.title2)
                                .foregroundStyle(.tint)
                                .frame(width: 34)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(kind.title)
                                        .font(.headline)
                                    if games.isFavorite(kind) {
                                        Image(systemName: "star.fill")
                                            .font(.caption)
                                            .foregroundStyle(.yellow)
                                    }
                                }
                                Text(kind.blurb)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text(games.summary(kind))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            games.toggleFavorite(kind)
                        } label: {
                            Label("Favorite", systemImage: games.isFavorite(kind) ? "star.slash" : "star")
                        }
                        .tint(.yellow)
                    }
                }
            } footer: {
                Text("Swipe right on a game to favorite it. AI Trivia needs a provider; the rest work offline.")
            }
        }
        .navigationTitle("Games")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct GameHost: View {
    let kind: GameKind

    var body: some View {
        switch kind {
        case .ticTacToe:
            TicTacToeView()
        case .memory:
            MemoryView()
        case .game2048:
            Game2048View()
        case .sudoku:
            SudokuView()
        case .snake:
            SnakeView()
        case .quiz:
            QuizView()
        case .wordSearch:
            WordSearchView()
        case .trivia:
            TriviaView()
        case .chess:
            ChessView()
        }
    }
}
