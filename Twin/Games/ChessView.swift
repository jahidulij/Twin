import SwiftUI

@MainActor
final class ChessViewModel: ObservableObject {
    @Published private(set) var state = ChessState.initial()
    @Published private(set) var status: ChessStatus = .playing
    @Published private(set) var selected: Int?
    @Published private(set) var targets: [ChessMove] = []
    @Published private(set) var lastMove: ChessMove?
    @Published private(set) var thinking = false
    @Published var level: ChessLevel = .easy

    private var gameID = 0

    var isOver: Bool {
        switch status {
        case .checkmate, .stalemate, .drawFifty: return true
        default: return false
        }
    }

    var statusText: String {
        switch status {
        case .playing:
            return thinking ? "Computer is thinking" : "Your move"
        case .check:
            return state.turn == .white ? "Check! Your move" : "Check"
        case .checkmate(let winner):
            return winner == .white ? "Checkmate. You win" : "Checkmate. Computer wins"
        case .stalemate:
            return "Stalemate. Draw"
        case .drawFifty:
            return "Draw by the 50-move rule"
        }
    }

    func tap(_ square: Int) {
        guard !isOver, !thinking, state.turn == .white else { return }
        if targets.contains(where: { $0.to == square }),
           let move = targets.first(where: { $0.to == square }) {
            play(move)
            return
        }
        if let piece = state.board[square], piece.color == .white {
            selected = square
            targets = state.legalMoves().filter { $0.from == square }
        } else {
            selected = nil
            targets = []
        }
    }

    private func play(_ move: ChessMove) {
        state = state.applying(move)
        lastMove = move
        selected = nil
        targets = []
        status = state.status
        if !isOver && state.turn == .black {
            computerMove()
        }
    }

    private func computerMove() {
        thinking = true
        let id = gameID
        let snapshot = state
        let depth = level.depth
        Task {
            try? await Task.sleep(for: .milliseconds(200))
            let move = await Task.detached(priority: .userInitiated) {
                ChessAI.bestMove(snapshot, depth: depth)
            }.value
            guard id == gameID else { return }
            thinking = false
            if let move {
                play(move)
            }
        }
    }

    func newGame() {
        gameID += 1
        thinking = false
        state = ChessState.initial()
        status = .playing
        selected = nil
        targets = []
        lastMove = nil
    }
}

struct ChessView: View {
    @EnvironmentObject var games: GameStore
    @StateObject private var vm = ChessViewModel()

    private var checkedKing: Int? {
        switch vm.status {
        case .check, .checkmate:
            return vm.state.kingSquare(vm.state.turn)
        default:
            return nil
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Picker("Level", selection: $vm.level) {
                ForEach(ChessLevel.allCases) { item in
                    Text(item.label).tag(item)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 8) {
                if vm.thinking {
                    ProgressView()
                }
                Text(vm.statusText)
                    .font(.headline)
            }

            board

            if vm.isOver {
                Button("New Game") { vm.newGame() }
                    .buttonStyle(.borderedProminent)
            } else {
                Button("New Game") { vm.newGame() }
                    .buttonStyle(.bordered)
            }

            Text("You play White. Pawns promote to queens.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
        .padding()
        .navigationTitle("Chess")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: vm.level) { _, _ in vm.newGame() }
        .onChange(of: vm.status) { _, status in
            switch status {
            case .checkmate(let winner):
                games.recordResult(.chess, won: winner == .white)
            case .stalemate, .drawFifty:
                games.recordResult(.chess, won: false)
            default:
                break
            }
        }
    }

    private var board: some View {
        let king = checkedKing
        return VStack(spacing: 0) {
            ForEach(0..<8, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { c in
                        square(r * 8 + c, row: r, col: c, checkedKing: king)
                    }
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func square(_ index: Int, row: Int, col: Int, checkedKing: Int?) -> some View {
        let dark = (row + col) % 2 == 1
        let fill = dark ? Color(red: 0.46, green: 0.59, blue: 0.34) : Color(red: 0.93, green: 0.93, blue: 0.82)
        let isTarget = vm.targets.contains { $0.to == index }
        let piece = vm.state.board[index]
        let highlighted = vm.selected == index || vm.lastMove?.from == index || vm.lastMove?.to == index
        return ZStack {
            Rectangle().fill(fill)
            if highlighted {
                Rectangle().fill(Color.yellow.opacity(0.4))
            }
            if checkedKing == index {
                Rectangle().fill(Color.red.opacity(0.5))
            }
            if let piece {
                Text(piece.glyph)
                    .font(.system(size: 34))
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(piece.color == .white ? Color.white : Color.black)
                    .shadow(color: piece.color == .white ? Color.black : Color.clear, radius: 1)
            }
            if isTarget {
                if piece == nil {
                    Circle()
                        .fill(Color.black.opacity(0.25))
                        .frame(width: 12, height: 12)
                } else {
                    Circle()
                        .stroke(Color.black.opacity(0.35), lineWidth: 3)
                        .padding(3)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .contentShape(Rectangle())
        .onTapGesture { vm.tap(index) }
    }
}
