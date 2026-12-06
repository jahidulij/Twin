import Foundation

enum PieceColor: String, Sendable {
    case white
    case black

    var opposite: PieceColor { self == .white ? .black : .white }
}

enum PieceKind: Int, Sendable {
    case pawn
    case knight
    case bishop
    case rook
    case queen
    case king

    var value: Int {
        switch self {
        case .pawn: return 100
        case .knight: return 320
        case .bishop: return 330
        case .rook: return 500
        case .queen: return 900
        case .king: return 0
        }
    }
}

struct Piece: Equatable, Sendable {
    var color: PieceColor
    var kind: PieceKind

    var glyph: String {
        let base: String
        switch kind {
        case .king: base = "\u{265A}"
        case .queen: base = "\u{265B}"
        case .rook: base = "\u{265C}"
        case .bishop: base = "\u{265D}"
        case .knight: base = "\u{265E}"
        case .pawn: base = "\u{265F}"
        }
        return base + "\u{FE0E}"
    }
}

struct ChessMove: Hashable, Sendable {
    var from: Int
    var to: Int
    var promotion: PieceKind?

    init(from: Int, to: Int, promotion: PieceKind? = nil) {
        self.from = from
        self.to = to
        self.promotion = promotion
    }
}

struct CastlingRights: Equatable, Sendable {
    var wK = true
    var wQ = true
    var bK = true
    var bQ = true
}

enum ChessStatus: Equatable, Sendable {
    case playing
    case check
    case checkmate(winner: PieceColor)
    case stalemate
    case drawFifty
}

struct ChessState: Sendable {
    var board: [Piece?]
    var turn: PieceColor = .white
    var rights = CastlingRights()
    var enPassant: Int? = nil
    var halfmoveClock = 0

    private static let knightD: [(Int, Int)] = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)]
    private static let kingD: [(Int, Int)] = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
    private static let bishopD: [(Int, Int)] = [(-1, -1), (-1, 1), (1, -1), (1, 1)]
    private static let rookD: [(Int, Int)] = [(-1, 0), (1, 0), (0, -1), (0, 1)]

    static func empty() -> ChessState {
        ChessState(
            board: Array(repeating: nil, count: 64),
            rights: CastlingRights(wK: false, wQ: false, bK: false, bQ: false)
        )
    }

    static func initial() -> ChessState {
        var state = ChessState(board: Array(repeating: nil, count: 64))
        let back: [PieceKind] = [.rook, .knight, .bishop, .queen, .king, .bishop, .knight, .rook]
        for c in 0..<8 {
            state.board[c] = Piece(color: .black, kind: back[c])
            state.board[8 + c] = Piece(color: .black, kind: .pawn)
            state.board[48 + c] = Piece(color: .white, kind: .pawn)
            state.board[56 + c] = Piece(color: .white, kind: back[c])
        }
        return state
    }

    func kingSquare(_ color: PieceColor) -> Int? {
        board.firstIndex(where: { $0 == Piece(color: color, kind: .king) })
    }

    func inCheck(_ color: PieceColor) -> Bool {
        guard let king = kingSquare(color) else { return false }
        return isAttacked(king, by: color.opposite)
    }

    func isAttacked(_ square: Int, by color: PieceColor) -> Bool {
        let r = square / 8
        let c = square % 8
        let pawnRow = color == .white ? r + 1 : r - 1
        if pawnRow >= 0, pawnRow < 8 {
            for dc in [-1, 1] {
                let pc = c + dc
                if pc >= 0, pc < 8, let piece = board[pawnRow * 8 + pc], piece.color == color, piece.kind == .pawn {
                    return true
                }
            }
        }
        for (dr, dc) in Self.knightD {
            let nr = r + dr
            let nc = c + dc
            if nr >= 0, nr < 8, nc >= 0, nc < 8,
               let piece = board[nr * 8 + nc], piece.color == color, piece.kind == .knight {
                return true
            }
        }
        for (dr, dc) in Self.kingD {
            let nr = r + dr
            let nc = c + dc
            if nr >= 0, nr < 8, nc >= 0, nc < 8,
               let piece = board[nr * 8 + nc], piece.color == color, piece.kind == .king {
                return true
            }
        }
        for (dr, dc) in Self.bishopD {
            var nr = r + dr
            var nc = c + dc
            while nr >= 0, nr < 8, nc >= 0, nc < 8 {
                if let piece = board[nr * 8 + nc] {
                    if piece.color == color, piece.kind == .bishop || piece.kind == .queen {
                        return true
                    }
                    break
                }
                nr += dr
                nc += dc
            }
        }
        for (dr, dc) in Self.rookD {
            var nr = r + dr
            var nc = c + dc
            while nr >= 0, nr < 8, nc >= 0, nc < 8 {
                if let piece = board[nr * 8 + nc] {
                    if piece.color == color, piece.kind == .rook || piece.kind == .queen {
                        return true
                    }
                    break
                }
                nr += dr
                nc += dc
            }
        }
        return false
    }

    func pseudoMoves(for color: PieceColor) -> [ChessMove] {
        var moves: [ChessMove] = []
        for i in 0..<64 {
            guard let piece = board[i], piece.color == color else { continue }
            let r = i / 8
            let c = i % 8
            switch piece.kind {
            case .pawn:
                pawnMoves(from: i, row: r, col: c, color: color, into: &moves)
            case .knight:
                stepMoves(from: i, row: r, col: c, deltas: Self.knightD, color: color, into: &moves)
            case .king:
                stepMoves(from: i, row: r, col: c, deltas: Self.kingD, color: color, into: &moves)
                castlingMoves(from: i, color: color, into: &moves)
            case .bishop:
                slideMoves(from: i, row: r, col: c, deltas: Self.bishopD, color: color, into: &moves)
            case .rook:
                slideMoves(from: i, row: r, col: c, deltas: Self.rookD, color: color, into: &moves)
            case .queen:
                slideMoves(from: i, row: r, col: c, deltas: Self.bishopD + Self.rookD, color: color, into: &moves)
            }
        }
        return moves
    }

    private func pawnMoves(from i: Int, row r: Int, col c: Int, color: PieceColor, into moves: inout [ChessMove]) {
        let dir = color == .white ? -1 : 1
        let startRow = color == .white ? 6 : 1
        let lastRow = color == .white ? 0 : 7
        let nr = r + dir
        guard nr >= 0, nr < 8 else { return }
        let promotion: PieceKind? = nr == lastRow ? .queen : nil
        if board[nr * 8 + c] == nil {
            moves.append(ChessMove(from: i, to: nr * 8 + c, promotion: promotion))
            if r == startRow, board[(r + 2 * dir) * 8 + c] == nil {
                moves.append(ChessMove(from: i, to: (r + 2 * dir) * 8 + c))
            }
        }
        for dc in [-1, 1] {
            let nc = c + dc
            guard nc >= 0, nc < 8 else { continue }
            let target = nr * 8 + nc
            if let other = board[target] {
                if other.color != color {
                    moves.append(ChessMove(from: i, to: target, promotion: promotion))
                }
            } else if target == enPassant {
                moves.append(ChessMove(from: i, to: target))
            }
        }
    }

    private func stepMoves(from i: Int, row r: Int, col c: Int, deltas: [(Int, Int)], color: PieceColor, into moves: inout [ChessMove]) {
        for (dr, dc) in deltas {
            let nr = r + dr
            let nc = c + dc
            guard nr >= 0, nr < 8, nc >= 0, nc < 8 else { continue }
            let target = nr * 8 + nc
            if board[target]?.color != color {
                moves.append(ChessMove(from: i, to: target))
            }
        }
    }

    private func slideMoves(from i: Int, row r: Int, col c: Int, deltas: [(Int, Int)], color: PieceColor, into moves: inout [ChessMove]) {
        for (dr, dc) in deltas {
            var nr = r + dr
            var nc = c + dc
            while nr >= 0, nr < 8, nc >= 0, nc < 8 {
                let target = nr * 8 + nc
                if let other = board[target] {
                    if other.color != color {
                        moves.append(ChessMove(from: i, to: target))
                    }
                    break
                }
                moves.append(ChessMove(from: i, to: target))
                nr += dr
                nc += dc
            }
        }
    }

    private func castlingMoves(from i: Int, color: PieceColor, into moves: inout [ChessMove]) {
        let home = color == .white ? 60 : 4
        guard i == home, !isAttacked(i, by: color.opposite) else { return }
        let opponent = color.opposite
        let rook = Piece(color: color, kind: .rook)
        let kingSide = color == .white ? rights.wK : rights.bK
        let queenSide = color == .white ? rights.wQ : rights.bQ
        if kingSide,
           board[home + 1] == nil, board[home + 2] == nil,
           board[home + 3] == rook,
           !isAttacked(home + 1, by: opponent), !isAttacked(home + 2, by: opponent) {
            moves.append(ChessMove(from: home, to: home + 2))
        }
        if queenSide,
           board[home - 1] == nil, board[home - 2] == nil, board[home - 3] == nil,
           board[home - 4] == rook,
           !isAttacked(home - 1, by: opponent), !isAttacked(home - 2, by: opponent) {
            moves.append(ChessMove(from: home, to: home - 2))
        }
    }

    func legalMoves() -> [ChessMove] {
        pseudoMoves(for: turn).filter { move in
            let next = applying(move)
            guard let king = next.kingSquare(turn) else { return false }
            return !next.isAttacked(king, by: turn.opposite)
        }
    }

    func applying(_ move: ChessMove) -> ChessState {
        var next = self
        guard let piece = next.board[move.from] else { return next }
        let captured = next.board[move.to]
        next.board[move.to] = piece
        next.board[move.from] = nil

        if piece.kind == .pawn, move.to == enPassant, captured == nil, move.from % 8 != move.to % 8 {
            next.board[(move.from / 8) * 8 + move.to % 8] = nil
        }
        if let promotion = move.promotion {
            next.board[move.to] = Piece(color: piece.color, kind: promotion)
        }
        if piece.kind == .king, abs(move.to % 8 - move.from % 8) == 2 {
            let row = move.from / 8
            if move.to % 8 == 6 {
                next.board[row * 8 + 5] = next.board[row * 8 + 7]
                next.board[row * 8 + 7] = nil
            } else {
                next.board[row * 8 + 3] = next.board[row * 8]
                next.board[row * 8] = nil
            }
        }
        if piece.kind == .king {
            if piece.color == .white {
                next.rights.wK = false
                next.rights.wQ = false
            } else {
                next.rights.bK = false
                next.rights.bQ = false
            }
        }
        for square in [move.from, move.to] {
            switch square {
            case 63: next.rights.wK = false
            case 56: next.rights.wQ = false
            case 7: next.rights.bK = false
            case 0: next.rights.bQ = false
            default: break
            }
        }
        next.enPassant = nil
        if piece.kind == .pawn, abs(move.to / 8 - move.from / 8) == 2 {
            next.enPassant = ((move.from / 8 + move.to / 8) / 2) * 8 + move.from % 8
        }
        next.halfmoveClock = (piece.kind == .pawn || captured != nil) ? 0 : halfmoveClock + 1
        next.turn = turn.opposite
        return next
    }

    var status: ChessStatus {
        let moves = legalMoves()
        if moves.isEmpty {
            return inCheck(turn) ? .checkmate(winner: turn.opposite) : .stalemate
        }
        if halfmoveClock >= 100 {
            return .drawFifty
        }
        return inCheck(turn) ? .check : .playing
    }

    func perft(_ depth: Int) -> Int {
        if depth == 0 { return 1 }
        let moves = legalMoves()
        if depth == 1 { return moves.count }
        return moves.reduce(0) { $0 + applying($1).perft(depth - 1) }
    }
}

enum ChessLevel: String, CaseIterable, Identifiable {
    case easy
    case medium
    case hard

    var id: String { rawValue }

    var label: String {
        switch self {
        case .easy: return "Easy"
        case .medium: return "Medium"
        case .hard: return "Hard"
        }
    }

    var depth: Int {
        switch self {
        case .easy: return 0
        case .medium: return 2
        case .hard: return 3
        }
    }
}

enum ChessAI {
    static func evaluate(_ state: ChessState) -> Int {
        var total = 0
        for i in 0..<64 {
            guard let piece = state.board[i] else { continue }
            var value = piece.kind.value
            if piece.kind != .king {
                let r = abs(3.5 - Double(i / 8))
                let c = abs(3.5 - Double(i % 8))
                value += Int(6 - (r + c))
            }
            if piece.kind == .pawn {
                let advance = piece.color == .white ? (6 - i / 8) : (i / 8 - 1)
                value += advance * 4
            }
            total += piece.color == .white ? value : -value
        }
        return total
    }

    private static func order(_ moves: [ChessMove], _ state: ChessState) -> [ChessMove] {
        func key(_ move: ChessMove) -> Int {
            var score = 0
            if let victim = state.board[move.to] {
                score += victim.kind.value * 10 - (state.board[move.from]?.kind.value ?? 0)
            }
            if move.promotion != nil {
                score += 800
            }
            return score
        }
        return moves.sorted { key($0) > key($1) }
    }

    static func bestMove(_ state: ChessState, depth: Int) -> ChessMove? {
        let moves = state.legalMoves()
        guard !moves.isEmpty else { return nil }
        if depth <= 0 { return moves.randomElement() }
        var best = moves[0]
        var bestScore = -1_000_000
        var alpha = -1_000_000
        for move in order(moves.shuffled(), state) {
            let score = -negamax(state.applying(move), depth: depth - 1, alpha: -1_000_000, beta: -alpha, ply: 1)
            if score > bestScore {
                bestScore = score
                best = move
            }
            if score > alpha {
                alpha = score
            }
        }
        return best
    }

    private static func negamax(_ state: ChessState, depth: Int, alpha: Int, beta: Int, ply: Int) -> Int {
        if depth == 0 {
            let value = evaluate(state)
            return state.turn == .white ? value : -value
        }
        let moves = state.legalMoves()
        if moves.isEmpty {
            return state.inCheck(state.turn) ? -(100_000 - ply) : 0
        }
        if state.halfmoveClock >= 100 { return 0 }
        var a = alpha
        for move in order(moves, state) {
            let score = -negamax(state.applying(move), depth: depth - 1, alpha: -beta, beta: -a, ply: ply + 1)
            if score >= beta { return score }
            if score > a { a = score }
        }
        return a
    }
}
