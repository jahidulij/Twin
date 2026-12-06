import Foundation

enum GameKind: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case ticTacToe
    case memory
    case game2048

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ticTacToe: return "Tic Tac Toe"
        case .memory: return "Memory"
        case .game2048: return "2048"
        }
    }

    var blurb: String {
        switch self {
        case .ticTacToe: return "Beat the computer or play a friend."
        case .memory: return "Match every pair in the fewest moves."
        case .game2048: return "Swipe to merge tiles up to 2048."
        }
    }

    var icon: String {
        switch self {
        case .ticTacToe: return "xmark.square"
        case .memory: return "brain.head.profile"
        case .game2048: return "number.square"
        }
    }

    var lowerIsBetter: Bool { self == .memory }
}

struct GamesRoute: Hashable {}

// MARK: Tic Tac Toe

enum Mark: String, Codable, Sendable {
    case x
    case o

    var other: Mark { self == .x ? .o : .x }
    var symbol: String { rawValue.uppercased() }
}

struct TicTacToeBoard: Equatable, Sendable {
    var cells: [Mark?] = Array(repeating: nil, count: 9)

    static let lines: [[Int]] = [
        [0, 1, 2], [3, 4, 5], [6, 7, 8],
        [0, 3, 6], [1, 4, 7], [2, 5, 8],
        [0, 4, 8], [2, 4, 6]
    ]

    var winningLine: [Int]? {
        for line in Self.lines {
            if let mark = cells[line[0]], cells[line[1]] == mark, cells[line[2]] == mark {
                return line
            }
        }
        return nil
    }

    var winner: Mark? {
        guard let line = winningLine else { return nil }
        return cells[line[0]]
    }

    var isFull: Bool {
        !cells.contains { $0 == nil }
    }

    var emptyIndices: [Int] {
        cells.indices.filter { cells[$0] == nil }
    }
}

enum TicTacToeAI {
    static func randomMove(_ board: TicTacToeBoard) -> Int? {
        board.emptyIndices.randomElement()
    }

    static func bestMove(_ board: TicTacToeBoard, for ai: Mark) -> Int? {
        let empty = board.emptyIndices
        guard !empty.isEmpty else { return nil }
        if empty.count == 9 { return 4 }
        var bestScore = Int.min
        var bestIndex = empty[0]
        for index in empty {
            var next = board
            next.cells[index] = ai
            let score = minimax(next, turn: ai.other, ai: ai, depth: 1)
            if score > bestScore {
                bestScore = score
                bestIndex = index
            }
        }
        return bestIndex
    }

    private static func minimax(_ board: TicTacToeBoard, turn: Mark, ai: Mark, depth: Int) -> Int {
        if let winner = board.winner {
            return winner == ai ? 10 - depth : depth - 10
        }
        if board.isFull { return 0 }
        var best = turn == ai ? Int.min : Int.max
        for index in board.emptyIndices {
            var next = board
            next.cells[index] = turn
            let score = minimax(next, turn: turn.other, ai: ai, depth: depth + 1)
            best = turn == ai ? max(best, score) : min(best, score)
        }
        return best
    }
}

// MARK: Memory

struct MemoryCard: Identifiable, Equatable, Sendable {
    let id: Int
    let symbol: String
    var isFaceUp = false
    var isMatched = false
}

enum FlipResult: Equatable {
    case ignored
    case first
    case match
    case mismatch
}

struct MemoryBoard: Sendable {
    static let symbols = ["🐶", "🐱", "🦊", "🐼", "🦁", "🐸", "🐵", "🐧"]

    private(set) var cards: [MemoryCard]
    private(set) var moves = 0
    private(set) var mismatch: [Int] = []

    init(layout: [String]) {
        cards = layout.enumerated().map { MemoryCard(id: $0.offset, symbol: $0.element) }
    }

    static func makeLayout(pairs: Int) -> [String] {
        let chosen = Array(symbols.prefix(max(1, min(pairs, symbols.count))))
        return (chosen + chosen).shuffled()
    }

    var isComplete: Bool {
        !cards.isEmpty && cards.allSatisfy { $0.isMatched }
    }

    mutating func flip(_ index: Int) -> FlipResult {
        guard cards.indices.contains(index),
              mismatch.isEmpty,
              !cards[index].isFaceUp,
              !cards[index].isMatched else { return .ignored }
        let open = cards.indices.filter { cards[$0].isFaceUp && !cards[$0].isMatched }
        cards[index].isFaceUp = true
        guard let first = open.first else { return .first }
        moves += 1
        if cards[first].symbol == cards[index].symbol {
            cards[first].isMatched = true
            cards[index].isMatched = true
            return .match
        }
        mismatch = [first, index]
        return .mismatch
    }

    mutating func resolveMismatch() {
        for index in mismatch where cards.indices.contains(index) {
            cards[index].isFaceUp = false
        }
        mismatch = []
    }
}

// MARK: 2048

enum SlideDirection: Sendable {
    case up
    case down
    case left
    case right
}

struct Game2048: Sendable {
    static let size = 4

    private(set) var grid: [[Int]]
    private(set) var score: Int

    init(grid: [[Int]] = Array(repeating: Array(repeating: 0, count: 4), count: 4), score: Int = 0) {
        self.grid = grid
        self.score = score
    }

    static func slide(_ row: [Int]) -> (row: [Int], gained: Int) {
        let tiles = row.filter { $0 != 0 }
        var result: [Int] = []
        var gained = 0
        var index = 0
        while index < tiles.count {
            if index + 1 < tiles.count && tiles[index] == tiles[index + 1] {
                let merged = tiles[index] * 2
                result.append(merged)
                gained += merged
                index += 2
            } else {
                result.append(tiles[index])
                index += 1
            }
        }
        while result.count < row.count {
            result.append(0)
        }
        return (result, gained)
    }

    @discardableResult
    mutating func move(_ direction: SlideDirection) -> Bool {
        let size = Self.size
        var updated = grid
        var gainedTotal = 0
        for k in 0..<size {
            var line: [Int]
            switch direction {
            case .left:
                line = grid[k]
            case .right:
                line = Array(grid[k].reversed())
            case .up:
                line = (0..<size).map { grid[$0][k] }
            case .down:
                line = Array((0..<size).map { grid[$0][k] }.reversed())
            }
            let slid = Self.slide(line)
            gainedTotal += slid.gained
            let out: [Int] = (direction == .right || direction == .down) ? Array(slid.row.reversed()) : slid.row
            switch direction {
            case .left, .right:
                updated[k] = out
            case .up, .down:
                for r in 0..<size {
                    updated[r][k] = out[r]
                }
            }
        }
        guard updated != grid else { return false }
        grid = updated
        score += gainedTotal
        return true
    }

    mutating func spawn<G: RandomNumberGenerator>(using generator: inout G) {
        var empties: [(Int, Int)] = []
        for r in 0..<Self.size {
            for c in 0..<Self.size where grid[r][c] == 0 {
                empties.append((r, c))
            }
        }
        guard let spot = empties.randomElement(using: &generator) else { return }
        grid[spot.0][spot.1] = Int.random(in: 0..<10, using: &generator) == 0 ? 4 : 2
    }

    var maxTile: Int {
        grid.flatMap { $0 }.max() ?? 0
    }

    var hasWon: Bool { maxTile >= 2048 }

    var isOver: Bool {
        for r in 0..<Self.size {
            for c in 0..<Self.size {
                if grid[r][c] == 0 { return false }
                if c + 1 < Self.size && grid[r][c] == grid[r][c + 1] { return false }
                if r + 1 < Self.size && grid[r][c] == grid[r + 1][c] { return false }
            }
        }
        return true
    }
}
