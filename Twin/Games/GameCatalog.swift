import Foundation

enum GameKind: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case ticTacToe
    case memory
    case game2048
    case sudoku
    case snake
    case quiz

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ticTacToe: return "Tic Tac Toe"
        case .memory: return "Memory"
        case .game2048: return "2048"
        case .sudoku: return "Sudoku"
        case .snake: return "Snake"
        case .quiz: return "Quiz"
        }
    }

    var blurb: String {
        switch self {
        case .ticTacToe: return "Beat the computer or play a friend."
        case .memory: return "Match every pair in the fewest moves."
        case .game2048: return "Swipe to merge tiles up to 2048."
        case .sudoku: return "Fill the grid. Every puzzle has one solution."
        case .snake: return "Eat, grow and avoid the walls."
        case .quiz: return "Test yourself on tech, science and more."
        }
    }

    var icon: String {
        switch self {
        case .ticTacToe: return "xmark.square"
        case .memory: return "brain.head.profile"
        case .game2048: return "number.square"
        case .sudoku: return "square.grid.3x3"
        case .snake: return "waveform.path"
        case .quiz: return "questionmark.circle"
        }
    }

    var lowerIsBetter: Bool {
        self == .memory || self == .sudoku
    }
}

enum Clock {
    static func text(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
