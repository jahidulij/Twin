import SwiftUI

enum TTTMode: String, CaseIterable, Identifiable {
    case easy
    case hard
    case twoPlayer

    var id: String { rawValue }

    var label: String {
        switch self {
        case .easy: return "Easy"
        case .hard: return "Hard"
        case .twoPlayer: return "2 Players"
        }
    }
}

enum TTTResult: Equatable {
    case win(Mark)
    case draw
}

@MainActor
final class TicTacToeViewModel: ObservableObject {
    @Published private(set) var board = TicTacToeBoard()
    @Published private(set) var turn: Mark = .x
    @Published private(set) var result: TTTResult?
    @Published private(set) var scoreX = 0
    @Published private(set) var scoreO = 0
    @Published private(set) var draws = 0
    @Published var mode: TTTMode = .easy

    private var gameID = 0
    private var thinking = false

    var status: String {
        if let result {
            switch result {
            case .draw:
                return "It's a draw"
            case .win(let mark):
                if mode == .twoPlayer { return "\(mark.symbol) wins" }
                return mark == .x ? "You win" : "Computer wins"
            }
        }
        if mode == .twoPlayer { return "\(turn.symbol)'s turn" }
        return turn == .x ? "Your turn" : "Computer is thinking"
    }

    func tap(_ index: Int) {
        guard result == nil, !thinking, board.cells.indices.contains(index), board.cells[index] == nil else { return }
        if mode != .twoPlayer && turn != .x { return }
        place(index)
        if result == nil && mode != .twoPlayer {
            computerMove()
        }
    }

    private func place(_ index: Int) {
        board.cells[index] = turn
        if let winner = board.winner {
            result = .win(winner)
            if winner == .x { scoreX += 1 } else { scoreO += 1 }
        } else if board.isFull {
            result = .draw
            draws += 1
        } else {
            turn = turn.other
        }
    }

    private func computerMove() {
        thinking = true
        let id = gameID
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard id == gameID else { return }
            let move = mode == .hard ? TicTacToeAI.bestMove(board, for: .o) : TicTacToeAI.randomMove(board)
            if let move, result == nil {
                place(move)
            }
            thinking = false
        }
    }

    func newGame() {
        gameID += 1
        thinking = false
        board = TicTacToeBoard()
        turn = .x
        result = nil
    }

    func resetAll() {
        newGame()
        scoreX = 0
        scoreO = 0
        draws = 0
    }
}

struct TicTacToeView: View {
    @EnvironmentObject var games: GameStore
    @StateObject private var vm = TicTacToeViewModel()

    var body: some View {
        VStack(spacing: 20) {
            Picker("Mode", selection: $vm.mode) {
                ForEach(TTTMode.allCases) { item in
                    Text(item.label).tag(item)
                }
            }
            .pickerStyle(.segmented)

            Text(vm.status)
                .font(.title3.weight(.semibold))

            grid

            HStack(spacing: 24) {
                scoreLabel(vm.mode == .twoPlayer ? "X" : "You", vm.scoreX)
                scoreLabel("Draws", vm.draws)
                scoreLabel(vm.mode == .twoPlayer ? "O" : "Computer", vm.scoreO)
            }

            Button("New Game") { vm.newGame() }
                .buttonStyle(.borderedProminent)

            if vm.mode == .hard {
                Text("Hard mode never loses. The best you can do is draw.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding()
        .navigationTitle("Tic Tac Toe")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: vm.mode) { _, _ in vm.resetAll() }
        .onChange(of: vm.result) { _, result in
            guard let result else { return }
            let won = vm.mode != .twoPlayer && result == .win(.x)
            games.recordResult(.ticTacToe, won: won)
        }
    }

    private var grid: some View {
        let line = vm.board.winningLine ?? []
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
            ForEach(0..<9, id: \.self) { index in
                Button {
                    vm.tap(index)
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(line.contains(index) ? Color.accentColor.opacity(0.25) : Color(.secondarySystemBackground))
                        Text(vm.board.cells[index]?.symbol ?? "")
                            .font(.system(size: 56, weight: .bold, design: .rounded))
                            .foregroundStyle(vm.board.cells[index] == .x ? Color.accentColor : Color.orange)
                    }
                    .aspectRatio(1, contentMode: .fit)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func scoreLabel(_ title: String, _ value: Int) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.title2.bold())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
