import XCTest
@testable import Twin

@MainActor
final class ChessTests: XCTestCase {
    private func play(_ state: ChessState, _ from: Int, _ to: Int) throws -> ChessState {
        let move = try XCTUnwrap(state.legalMoves().first { $0.from == from && $0.to == to })
        return state.applying(move)
    }

    func testMoveCounts() {
        let state = ChessState.initial()
        XCTAssertEqual(state.perft(1), 20)
        XCTAssertEqual(state.perft(2), 400)
        XCTAssertEqual(state.perft(3), 8902)
    }

    func testFoolsMate() throws {
        var state = ChessState.initial()
        state = try play(state, 53, 45)
        state = try play(state, 12, 28)
        state = try play(state, 54, 38)
        state = try play(state, 3, 39)
        XCTAssertEqual(state.status, .checkmate(winner: .black))
    }

    func testCastling() {
        var state = ChessState.empty()
        state.board[60] = Piece(color: .white, kind: .king)
        state.board[56] = Piece(color: .white, kind: .rook)
        state.board[63] = Piece(color: .white, kind: .rook)
        state.board[4] = Piece(color: .black, kind: .king)
        state.rights = CastlingRights(wK: true, wQ: true, bK: false, bQ: false)
        let moves = state.legalMoves()
        XCTAssertTrue(moves.contains(ChessMove(from: 60, to: 62)))
        XCTAssertTrue(moves.contains(ChessMove(from: 60, to: 58)))
        let after = state.applying(ChessMove(from: 60, to: 62))
        XCTAssertEqual(after.board[61], Piece(color: .white, kind: .rook))
        XCTAssertNil(after.board[63])
        XCTAssertFalse(after.rights.wK)
    }

    func testEnPassant() {
        var state = ChessState.empty()
        state.board[62] = Piece(color: .white, kind: .king)
        state.board[6] = Piece(color: .black, kind: .king)
        state.board[28] = Piece(color: .white, kind: .pawn)
        state.board[27] = Piece(color: .black, kind: .pawn)
        state.enPassant = 19
        XCTAssertTrue(state.legalMoves().contains(ChessMove(from: 28, to: 19)))
        let after = state.applying(ChessMove(from: 28, to: 19))
        XCTAssertNil(after.board[27])
        XCTAssertEqual(after.board[19], Piece(color: .white, kind: .pawn))
    }

    func testPromotion() {
        var state = ChessState.empty()
        state.board[60] = Piece(color: .white, kind: .king)
        state.board[23] = Piece(color: .black, kind: .king)
        state.board[8] = Piece(color: .white, kind: .pawn)
        XCTAssertTrue(state.legalMoves().contains(ChessMove(from: 8, to: 0, promotion: .queen)))
        let after = state.applying(ChessMove(from: 8, to: 0, promotion: .queen))
        XCTAssertEqual(after.board[0], Piece(color: .white, kind: .queen))
    }

    func testStalemate() {
        var state = ChessState.empty()
        state.board[0] = Piece(color: .black, kind: .king)
        state.board[13] = Piece(color: .white, kind: .queen)
        state.board[22] = Piece(color: .white, kind: .king)
        state.turn = .black
        XCTAssertEqual(state.status, .stalemate)
    }

    func testAIFindsMateInOne() {
        var state = ChessState.empty()
        state.board[62] = Piece(color: .white, kind: .king)
        state.board[56] = Piece(color: .white, kind: .rook)
        state.board[6] = Piece(color: .black, kind: .king)
        state.board[13] = Piece(color: .black, kind: .pawn)
        state.board[14] = Piece(color: .black, kind: .pawn)
        state.board[15] = Piece(color: .black, kind: .pawn)
        let move = ChessAI.bestMove(state, depth: 2)
        XCTAssertEqual(move, ChessMove(from: 56, to: 0))
    }

    func testEasyLevelReturnsLegalMove() {
        let state = ChessState.initial()
        let move = ChessAI.bestMove(state, depth: 0)
        XCTAssertNotNil(move)
        XCTAssertTrue(state.legalMoves().contains { $0 == move })
    }
}

@MainActor
final class WordAndTriviaTests: XCTestCase {
    func testWordSearchGeneration() {
        let puzzle = WordSearchEngine.generate(words: ["SWIFT", "PYTHON", "DEBUG"])
        XCTAssertEqual(Set(puzzle.words), Set(["SWIFT", "PYTHON", "DEBUG"]))
        for word in puzzle.words {
            let cells = puzzle.placements[word] ?? []
            XCTAssertEqual(String(cells.map { puzzle.letters[$0.y][$0.x] }), word)
            XCTAssertEqual(WordSearchEngine.match(path: cells, in: puzzle), word)
            XCTAssertEqual(WordSearchEngine.match(path: Array(cells.reversed()), in: puzzle), word)
        }
        XCTAssertFalse(puzzle.letters.flatMap { $0 }.contains(" "))
    }

    func testWordSearchLine() {
        let diagonal = WordSearchEngine.line(from: GridPoint(x: 0, y: 0), to: GridPoint(x: 3, y: 3))
        XCTAssertEqual(diagonal?.count, 4)
        XCTAssertNil(WordSearchEngine.line(from: GridPoint(x: 0, y: 0), to: GridPoint(x: 1, y: 2)))
        let backwards = WordSearchEngine.line(from: GridPoint(x: 4, y: 0), to: GridPoint(x: 1, y: 0))
        XCTAssertEqual(backwards?.first, GridPoint(x: 4, y: 0))
        XCTAssertEqual(backwards?.last, GridPoint(x: 1, y: 0))
    }

    func testTriviaParserPlainAndMarkdown() {
        let raw = """
        Q1: What is Swift?
        A) A bird
        B) A language
        C) A fruit
        D) A car
        ANSWER: B

        **Q2:** Who made it?
        **A)** Apple
        **B)** Google
        **C)** Meta
        **D)** Intel
        **ANSWER:** A) Apple
        """
        let items = TriviaParser.parse(raw)
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items[0].prompt, "What is Swift?")
        XCTAssertEqual(items[0].options[items[0].answer], "A language")
        XCTAssertEqual(items[1].options[items[1].answer], "Apple")
    }

    func testTriviaParserDropsIncomplete() {
        let raw = "Q: Broken?\nA) one\nB) two\nANSWER: A"
        XCTAssertTrue(TriviaParser.parse(raw).isEmpty)
        XCTAssertNil(TriviaParser.answerIndex("ANSWER: The correct one is C"))
    }

    func testTriviaShuffleKeepsCorrectAnswer() {
        let item = TriviaItem(prompt: "Q", options: ["a", "b", "c", "d"], answer: 2)
        for _ in 0..<20 {
            let mixed = item.shuffled()
            XCTAssertEqual(mixed.options[mixed.answer], "c")
            XCTAssertEqual(Set(mixed.options), Set(item.options))
        }
    }

    func testStoreSummariesForLastGames() {
        let name = "\(UUID().uuidString)-games.json"
        defer { try? FileManager.default.removeItem(at: GameStore.fileURL(name)) }
        let store = GameStore(file: name)
        store.recordResult(.chess, won: true)
        store.recordResult(.chess, won: false)
        XCTAssertEqual(store.summary(.chess), "Won 1 of 2")
        store.record(.wordSearch, score: 95)
        store.record(.wordSearch, score: 120)
        XCTAssertEqual(store.summary(.wordSearch), "Best: 1:35")
        store.record(.trivia, score: 60)
        store.record(.trivia, score: 80)
        XCTAssertEqual(store.summary(.trivia), "Best: 80%")
        XCTAssertEqual(GameKind.allCases.count, 9)
    }
}

@MainActor
final class PersonaAndBackupTests: XCTestCase {
    func testStyleAnalysis() {
        let texts = [
            "hey can you check the build",
            "hey what is the status of the build",
            "hey is the deploy ready",
            "why did the deploy fail?",
            "check the deploy logs",
            "hey send me the report"
        ]
        let profile = StyleAnalyzer.analyze(texts)
        XCTAssertEqual(profile.messageCount, 6)
        XCTAssertGreaterThan(profile.averageWords, 3)
        XCTAssertTrue(profile.openers.contains("hey"))
        XCTAssertTrue(profile.topWords.contains("deploy"))
        XCTAssertEqual(profile.lowercasePercent, 100)
        XCTAssertTrue(StyleAnalyzer.describe(profile).contains("words"))
        XCTAssertEqual(StyleAnalyzer.describe(StyleAnalyzer.analyze(["hi"])), "")
    }

    func testPersonaStorePersistsAndBuildsPrompt() {
        let name = "\(UUID().uuidString)-persona.json"
        defer { try? FileManager.default.removeItem(at: PersonaStore.fileURL(name)) }
        let store = PersonaStore(file: name)
        store.add(kind: .rule, title: "", text: "I prefer simple solutions.")
        store.add(kind: .answer, title: "Favorite language?", text: "Swift.")
        store.add(kind: .sample, title: "", text: "hey, quick update on the build")
        store.add(kind: .sample, title: "", text: "   ")
        XCTAssertEqual(store.entries.count, 3)
        let section = store.promptSection()
        XCTAssertTrue(section.contains("I prefer simple solutions."))
        XCTAssertTrue(section.contains("Favorite language?"))
        let reloaded = PersonaStore(file: name)
        XCTAssertEqual(reloaded.entries.count, 3)
        if let first = reloaded.entries.first {
            reloaded.delete(first.id)
        }
        XCTAssertEqual(reloaded.entries.count, 2)
    }

    func testLearnIgnoresGeneratedPrompts() {
        let name = "\(UUID().uuidString)-persona.json"
        defer { try? FileManager.default.removeItem(at: PersonaStore.fileURL(name)) }
        let store = PersonaStore(file: name)
        let messages = [
            ChatMessage(role: .user, text: "Teach me about Git in under 2 minutes"),
            ChatMessage(role: .user, text: "Translate to Bangla. Reply with only the translation"),
            ChatMessage(role: .assistant, text: "ignored reply"),
            ChatMessage(role: .user, text: "how are you")
        ]
        store.learn(from: messages)
        XCTAssertEqual(store.profile.messageCount, 1)
    }

    func testPersonaPromptOnlyWhenProvided() {
        let on = SystemPrompt.build(length: .short, language: .auto, memory: "", persona: "Writing style: short")
        XCTAssertTrue(on.contains("Personality mode is on"))
        let off = SystemPrompt.build(length: .short, language: .auto)
        XCTAssertFalse(off.contains("Personality mode"))
    }

    func testBackupRoundTripAndSafety() throws {
        let source = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let target = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: source)
            try? FileManager.default.removeItem(at: target)
        }
        try Data("[1,2,3]".utf8).write(to: source.appendingPathComponent("chat.json"))
        try Data("{}".utf8).write(to: source.appendingPathComponent("games.json"))

        let backup = try XCTUnwrap(DataTransfer.makeBackup(directory: source))
        let count = try DataTransfer.restore(backup, into: target)
        XCTAssertEqual(count, 2)
        XCTAssertEqual(try Data(contentsOf: target.appendingPathComponent("chat.json")), Data("[1,2,3]".utf8))

        let hostile = DataTransfer.Backup(version: 1, created: Date(), files: ["../evil.json": Data("x".utf8)])
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let hostileData = try encoder.encode(hostile)
        XCTAssertThrowsError(try DataTransfer.restore(hostileData, into: target))
        XCTAssertThrowsError(try DataTransfer.restore(Data("nope".utf8), into: target))

        DataTransfer.deleteAll(directory: target)
        XCTAssertFalse(FileManager.default.fileExists(atPath: target.appendingPathComponent("chat.json").path))
    }
}
