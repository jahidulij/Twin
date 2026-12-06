import XCTest
@testable import Twin

@MainActor
final class MoreGamesTests: XCTestCase {
    func testSudokuGenerationIsValidAndUnique() {
        let puzzle = SudokuEngine.generate(clues: 40)
        XCTAssertEqual(puzzle.solution.count, 81)
        XCTAssertFalse(puzzle.solution.contains(0))
        XCTAssertTrue(SudokuEngine.conflicts(puzzle.solution).isEmpty)
        for index in 0..<81 where puzzle.givens[index] != 0 {
            XCTAssertEqual(puzzle.givens[index], puzzle.solution[index])
        }
        XCTAssertGreaterThanOrEqual(puzzle.givens.filter { $0 != 0 }.count, 40)
        var copy = puzzle.givens
        XCTAssertEqual(SudokuEngine.solveCount(&copy, limit: 2), 1)
    }

    func testSudokuConflicts() {
        var grid = Array(repeating: 0, count: 81)
        grid[0] = 5
        grid[8] = 5
        grid[40] = 7
        XCTAssertEqual(SudokuEngine.conflicts(grid), [0, 8])
        grid[8] = 6
        XCTAssertTrue(SudokuEngine.conflicts(grid).isEmpty)
    }

    func testSudokuCandidates() {
        var grid = Array(repeating: 0, count: 81)
        grid[1] = 3
        grid[9] = 4
        grid[10] = 8
        let options = SudokuEngine.candidates(grid, 0)
        XCTAssertFalse(options.contains(3))
        XCTAssertFalse(options.contains(4))
        XCTAssertFalse(options.contains(8))
        XCTAssertTrue(options.contains(1))
    }

    func testSnakeMovesAndIgnoresReverse() {
        var generator = SystemRandomNumberGenerator()
        var game = SnakeGame(cols: 15, rows: 20,
                             snake: [GridPoint(x: 5, y: 5), GridPoint(x: 4, y: 5), GridPoint(x: 3, y: 5)],
                             direction: .right,
                             food: GridPoint(x: 12, y: 12))
        game.turn(.left)
        game.step(using: &generator)
        XCTAssertEqual(game.snake[0], GridPoint(x: 6, y: 5))
        XCTAssertEqual(game.snake.count, 3)
        game.turn(.down)
        game.step(using: &generator)
        XCTAssertEqual(game.snake[0], GridPoint(x: 6, y: 6))
    }

    func testSnakeEatsAndGrows() {
        var generator = SystemRandomNumberGenerator()
        var game = SnakeGame(cols: 15, rows: 20,
                             snake: [GridPoint(x: 5, y: 5), GridPoint(x: 4, y: 5), GridPoint(x: 3, y: 5)],
                             direction: .right,
                             food: GridPoint(x: 6, y: 5))
        game.step(using: &generator)
        XCTAssertEqual(game.snake.count, 4)
        XCTAssertEqual(game.score, 1)
        XCTAssertFalse(game.snake.contains(game.food))
    }

    func testSnakeHitsWall() {
        var generator = SystemRandomNumberGenerator()
        var game = SnakeGame(cols: 15, rows: 20,
                             snake: [GridPoint(x: 14, y: 5), GridPoint(x: 13, y: 5), GridPoint(x: 12, y: 5)],
                             direction: .right,
                             food: GridPoint(x: 2, y: 2))
        game.step(using: &generator)
        XCTAssertTrue(game.isOver)
    }

    func testSnakeHitsItself() {
        var generator = SystemRandomNumberGenerator()
        let body = [
            GridPoint(x: 5, y: 5), GridPoint(x: 5, y: 6), GridPoint(x: 4, y: 6),
            GridPoint(x: 4, y: 5), GridPoint(x: 4, y: 4), GridPoint(x: 5, y: 4)
        ]
        var game = SnakeGame(cols: 15, rows: 20, snake: body, direction: .up, food: GridPoint(x: 10, y: 10))
        game.turn(.left)
        game.step(using: &generator)
        XCTAssertTrue(game.isOver)
    }

    func testQuizBankIsSound() {
        for category in QuizCategory.allCases {
            XCTAssertGreaterThanOrEqual(QuizBank.all.filter { $0.category == category }.count, 8)
        }
        for question in QuizBank.all {
            XCTAssertEqual(question.wrong.count, 3)
            let options = [question.correct] + question.wrong
            XCTAssertEqual(Set(options).count, 4, question.prompt)
        }
    }

    func testQuizRound() {
        let round = QuizEngine.makeRound(category: .science)
        XCTAssertEqual(round.count, 8)
        for item in round {
            XCTAssertEqual(item.options.count, 4)
            XCTAssertTrue(item.options.indices.contains(item.answer))
            XCTAssertEqual(item.category, .science)
        }
        XCTAssertEqual(QuizEngine.makeRound(category: nil).count, 10)
    }

    func testQuizViewModelScoring() {
        let model = QuizViewModel()
        model.category = .tech
        model.start()
        XCTAssertEqual(model.phase, .playing)
        guard let first = model.current else { return XCTFail("No question") }
        model.pick(first.answer)
        model.pick((first.answer + 1) % 4)
        XCTAssertEqual(model.correct, 1)
        model.next()
        XCTAssertEqual(model.index, 1)
        XCTAssertNil(model.picked)
    }

    func testStoreSummariesForNewGames() {
        let name = "\(UUID().uuidString)-games.json"
        defer { try? FileManager.default.removeItem(at: GameStore.fileURL(name)) }
        let store = GameStore(file: name)
        store.record(.sudoku, score: 400)
        store.record(.sudoku, score: 305)
        XCTAssertEqual(store.stat(.sudoku).best, 305)
        XCTAssertEqual(store.summary(.sudoku), "Best: 5:05")
        store.record(.quiz, score: 70)
        store.record(.quiz, score: 90)
        XCTAssertEqual(store.summary(.quiz), "Best: 90%")
        store.record(.snake, score: 12)
        XCTAssertEqual(store.summary(.snake), "Best: 12")
        XCTAssertEqual(Clock.text(65), "1:05")
    }
}
