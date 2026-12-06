import SwiftUI

enum MemorySize: Int, CaseIterable, Identifiable {
    case small = 6
    case large = 8

    var id: Int { rawValue }

    var label: String {
        self == .small ? "12 cards" : "16 cards"
    }
}

@MainActor
final class MemoryViewModel: ObservableObject {
    @Published private(set) var board = MemoryBoard(layout: MemoryBoard.makeLayout(pairs: 6))
    @Published private(set) var finished = false
    @Published var size: MemorySize = .small

    private var gameID = 0

    func tap(_ index: Int) {
        let flipped = board.flip(index)
        if flipped == .mismatch {
            let id = gameID
            Task {
                try? await Task.sleep(for: .milliseconds(800))
                guard id == gameID else { return }
                board.resolveMismatch()
            }
        }
        if board.isComplete {
            finished = true
        }
    }

    func newGame() {
        gameID += 1
        finished = false
        board = MemoryBoard(layout: MemoryBoard.makeLayout(pairs: size.rawValue))
    }
}

struct MemoryView: View {
    @EnvironmentObject var games: GameStore
    @StateObject private var vm = MemoryViewModel()

    var body: some View {
        VStack(spacing: 16) {
            Picker("Size", selection: $vm.size) {
                ForEach(MemorySize.allCases) { item in
                    Text(item.label).tag(item)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 32) {
                stat("Moves", "\(vm.board.moves)")
                stat("Best", games.stat(.memory).best.map { "\($0)" } ?? "–")
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(vm.board.cards) { card in
                    cardView(card)
                }
            }

            if vm.finished {
                VStack(spacing: 8) {
                    Text("Done in \(vm.board.moves) moves")
                        .font(.headline)
                    Button("Play Again") { vm.newGame() }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                Button("New Game") { vm.newGame() }
                    .buttonStyle(.bordered)
            }

            Spacer(minLength: 0)
        }
        .padding()
        .navigationTitle("Memory")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: vm.size) { _, _ in vm.newGame() }
        .onChange(of: vm.finished) { _, done in
            if done {
                games.record(.memory, score: vm.board.moves)
            }
        }
    }

    private func cardView(_ card: MemoryCard) -> some View {
        let open = card.isFaceUp || card.isMatched
        return ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(open ? Color(.secondarySystemBackground) : Color.accentColor)
            if open {
                Text(card.symbol)
                    .font(.system(size: 34))
            } else {
                Image(systemName: "questionmark")
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .opacity(card.isMatched ? 0.5 : 1)
        .onTapGesture { vm.tap(card.id) }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title2.bold())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
