import Foundation

struct SudokuPuzzle: Sendable, Equatable {
    var givens: [Int]
    var solution: [Int]
}

enum SudokuDifficulty: String, CaseIterable, Identifiable {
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

    var clues: Int {
        switch self {
        case .easy: return 40
        case .medium: return 32
        case .hard: return 26
        }
    }
}

enum SudokuEngine {
    static func candidates(_ grid: [Int], _ index: Int) -> [Int] {
        let row = index / 9
        let col = index % 9
        var mask = 0
        for k in 0..<9 {
            mask |= 1 << grid[row * 9 + k]
            mask |= 1 << grid[k * 9 + col]
        }
        let boxRow = (row / 3) * 3
        let boxCol = (col / 3) * 3
        for r in 0..<3 {
            for c in 0..<3 {
                mask |= 1 << grid[(boxRow + r) * 9 + boxCol + c]
            }
        }
        return (1...9).filter { mask & (1 << $0) == 0 }
    }

    private static func mostConstrained(_ grid: [Int]) -> (index: Int, options: [Int])? {
        var bestIndex = -1
        var bestOptions: [Int] = []
        for index in 0..<81 where grid[index] == 0 {
            let options = candidates(grid, index)
            if bestIndex == -1 || options.count < bestOptions.count {
                bestIndex = index
                bestOptions = options
                if options.count <= 1 { break }
            }
        }
        return bestIndex == -1 ? nil : (bestIndex, bestOptions)
    }

    static func solveCount(_ grid: inout [Int], limit: Int) -> Int {
        guard let cell = mostConstrained(grid) else { return 1 }
        var total = 0
        for value in cell.options {
            grid[cell.index] = value
            total += solveCount(&grid, limit: limit)
            grid[cell.index] = 0
            if total >= limit { break }
        }
        return total
    }

    static func fill(_ grid: inout [Int]) -> Bool {
        guard let cell = mostConstrained(grid) else { return true }
        for value in cell.options.shuffled() {
            grid[cell.index] = value
            if fill(&grid) { return true }
            grid[cell.index] = 0
        }
        return false
    }

    static func generate(clues: Int) -> SudokuPuzzle {
        var solution = Array(repeating: 0, count: 81)
        _ = fill(&solution)
        var puzzle = solution
        var removed = 0
        let target = 81 - clues
        for index in (0..<81).shuffled() {
            if removed >= target { break }
            let saved = puzzle[index]
            puzzle[index] = 0
            var copy = puzzle
            if solveCount(&copy, limit: 2) == 1 {
                removed += 1
            } else {
                puzzle[index] = saved
            }
        }
        return SudokuPuzzle(givens: puzzle, solution: solution)
    }

    static func conflicts(_ grid: [Int]) -> Set<Int> {
        var result = Set<Int>()
        for index in 0..<81 where grid[index] != 0 {
            let value = grid[index]
            let row = index / 9
            let col = index % 9
            for other in 0..<81 where other != index && grid[other] == value {
                let otherRow = other / 9
                let otherCol = other % 9
                let sameBox = (row / 3 == otherRow / 3) && (col / 3 == otherCol / 3)
                if row == otherRow || col == otherCol || sameBox {
                    result.insert(index)
                    break
                }
            }
        }
        return result
    }
}
