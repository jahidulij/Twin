import XCTest
@testable import Twin

@MainActor
final class GamesTests: XCTestCase {
    func testTicTacToeWinnerAndDraw() {
        var board = TicTacToeBoard()
        board.cells[0] = .x
        board.cells[1] = .x
        board.cells[2] = .x
        XCTAssertEqual(board.winner, .x)
        XCTAssertEqual(board.winningLine ?? [], [0, 1, 2])

        var draw = TicTacToeBoard()
        let marks: [Mark] = [.x, .o, .x, .x, .o, .o, .o, .x, .x]
        for (index, mark) in marks.enumerated() {
            draw.cells[index] = mark
        }
        XCTAssertNil(draw.winner)
        XCTAssertTrue(draw.isFull)
    }

    func testAIBlocksAndTakesCenter() {
        XCTAssertEqual(TicTacToeAI.bestMove(TicTacToeBoard(), for: .o), 4)
        var board = TicTacToeBoard()
        board.cells[0] = .x
        board.cells[1] = .x
        board.cells[4] = .o
        XCTAssertEqual(TicTacToeAI.bestMove(board, for: .o), 2)
    }

    func testAIWinsWhenPossible() {
        var board = TicTacToeBoard()
        board.cells[0] = .o
        board.cells[1] = .o
        board.cells[3] = .x
        board.cells[4] = .x
        XCTAssertEqual(TicTacToeAI.bestMove(board, for: .o), 2)
    }

    func testHardAINeverLosesToRandomPlay() {
        for _ in 0..<30 {
            var board = TicTacToeBoard()
            var turn = Mark.x
            while board.winner == nil && !board.isFull {
                let move = turn == .o ? TicTacToeAI.bestMove(board, for: .o) : TicTacToeAI.randomMove(board)
                guard let move else { break }
                board.cells[move] = turn
                turn = turn.other
            }
            XCTAssertNotEqual(board.winner, .x)
        }
    }

    func testMemoryMatchAndComplete() {
        var board = MemoryBoard(layout: ["a", "b", "a", "b"])
        XCTAssertEqual(board.flip(0), .first)
        XCTAssertEqual(board.flip(2), .match)
        XCTAssertEqual(board.moves, 1)
        XCTAssertEqual(board.flip(1), .first)
        XCTAssertEqual(board.flip(3), .match)
        XCTAssertTrue(board.isComplete)
        XCTAssertEqual(board.moves, 2)
    }

    func testMemoryMismatchLocksUntilResolved() {
        var board = MemoryBoard(layout: ["a", "b", "a", "b"])
        XCTAssertEqual(board.flip(0), .first)
        XCTAssertEqual(board.flip(1), .mismatch)
        XCTAssertEqual(board.flip(2), .ignored)
        board.resolveMismatch()
        XCTAssertFalse(board.cards[0].isFaceUp)
        XCTAssertFalse(board.cards[1].isFaceUp)
        XCTAssertEqual(board.flip(0), .first)
    }

    func testMemoryLayoutHasPairs() {
        let layout = MemoryBoard.makeLayout(pairs: 6)
        XCTAssertEqual(layout.count, 12)
        XCTAssertEqual(Set(layout).count, 6)
    }

    func testSlide() {
        var result = Game2048.slide([2, 2, 4, 0])
        XCTAssertEqual(result.row, [4, 4, 0, 0])
        XCTAssertEqual(result.gained, 4)
        result = Game2048.slide([2, 2, 2, 2])
        XCTAssertEqual(result.row, [4, 4, 0, 0])
        XCTAssertEqual(result.gained, 8)
        result = Game2048.slide([0, 2, 0, 2])
        XCTAssertEqual(result.row, [4, 0, 0, 0])
        result = Game2048.slide([2, 4, 8, 16])
        XCTAssertEqual(result.row, [2, 4, 8, 16])
        XCTAssertEqual(result.gained, 0)
    }

    func testMoveDirections() {
        var game = Game2048(grid: [
            [2, 0, 0, 2],
            [0, 0, 0, 0],
            [4, 0, 0, 0],
            [4, 0, 0, 0]
        ])
        XCTAssertTrue(game.move(.left))
        XCTAssertEqual(game.grid[0], [4, 0, 0, 0])
        XCTAssertEqual(game.score, 4)
        XCTAssertTrue(game.move(.down))
        XCTAssertEqual(game.grid[3][0], 8)
        XCTAssertEqual(game.score, 12)
        XCTAssertTrue(game.move(.right))
        XCTAssertEqual(game.grid[3][3], 8)
        XCTAssertTrue(game.move(.up))
        XCTAssertEqual(game.grid[0][3], 4)
        XCTAssertEqual(game.grid[1][3], 8)
    }

    func testNoChangeReturnsFalse() {
        var game = Game2048(grid: [
            [2, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertFalse(game.move(.left))
        XCTAssertEqual(game.score, 0)
    }

    func testGameOverAndWin() {
        let stuck = Game2048(grid: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ])
        XCTAssertTrue(stuck.isOver)
        let open = Game2048(grid: [
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 4]
        ])
        XCTAssertFalse(open.isOver)
        XCTAssertTrue(Game2048(grid: [[2048, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]]).hasWon)
    }

    func testSpawnAddsOneTile() {
        var game = Game2048()
        var generator = SystemRandomNumberGenerator()
        game.spawn(using: &generator)
        XCTAssertEqual(game.grid.flatMap { $0 }.filter { $0 != 0 }.count, 1)
    }

    func testStoreBestAndFavorites() {
        let name = "\(UUID().uuidString)-games.json"
        defer { try? FileManager.default.removeItem(at: GameStore.fileURL(name)) }
        let store = GameStore(file: name)
        store.record(.memory, score: 20)
        store.record(.memory, score: 14)
        store.record(.memory, score: 30)
        XCTAssertEqual(store.stat(.memory).best, 14)
        XCTAssertEqual(store.stat(.memory).plays, 3)
        store.record(.game2048, score: 100)
        store.record(.game2048, score: 80)
        XCTAssertEqual(store.stat(.game2048).best, 100)
        store.recordResult(.ticTacToe, won: true)
        store.recordResult(.ticTacToe, won: false)
        XCTAssertEqual(store.summary(.ticTacToe), "Won 1 of 2")
        store.toggleFavorite(.game2048)
        XCTAssertEqual(store.ordered().first, .game2048)
        let reloaded = GameStore(file: name)
        XCTAssertEqual(reloaded.stat(.memory).best, 14)
        XCTAssertTrue(reloaded.isFavorite(.game2048))
    }
}
