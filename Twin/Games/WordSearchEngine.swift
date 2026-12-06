import Foundation

enum WordTheme: String, CaseIterable, Identifiable {
    case tech
    case qa
    case space
    case world

    var id: String { rawValue }

    var label: String {
        switch self {
        case .tech: return "Tech"
        case .qa: return "QA"
        case .space: return "Space"
        case .world: return "World"
        }
    }

    var words: [String] {
        switch self {
        case .tech:
            return ["SWIFT", "PYTHON", "JAVA", "KOTLIN", "DEBUG", "SERVER", "CLOUD", "QUERY", "BUILD", "DEPLOY", "SCRIPT", "CACHE", "SWIFTUI", "GITHUB"]
        case .qa:
            return ["REGRESSION", "SMOKE", "BUGFIX", "SELENIUM", "ASSERT", "MOCK", "COVERAGE", "AUTOMATE", "BOUNDARY", "FLAKY", "REPORT", "SCENARIO"]
        case .space:
            return ["PLANET", "GALAXY", "ORBIT", "COMET", "ROCKET", "NEBULA", "SATURN", "COSMOS", "METEOR", "LUNAR", "APOLLO", "PULSAR"]
        case .world:
            return ["CANADA", "DHAKA", "TORONTO", "OTTAWA", "BENGAL", "MAPLE", "RIVER", "DELTA", "MONTREAL", "TIGER", "ISLAND", "VALLEY"]
        }
    }

    func pick(_ count: Int) -> [String] {
        Array(words.shuffled().prefix(count))
    }
}

struct WordSearchPuzzle {
    let size: Int
    var letters: [[Character]]
    let words: [String]
    let placements: [String: [GridPoint]]
}

enum WordSearchEngine {
    static let directions: [(Int, Int)] = [
        (1, 0), (0, 1), (1, 1), (1, -1), (-1, 0), (0, -1), (-1, -1), (-1, 1)
    ]

    static func generate(words: [String], size: Int = 10) -> WordSearchPuzzle {
        var letters = Array(repeating: Array(repeating: Character(" "), count: size), count: size)
        var placements: [String: [GridPoint]] = [:]
        var placed: [String] = []

        for word in words.map({ $0.uppercased() }).sorted(by: { $0.count > $1.count }) {
            let chars = Array(word)
            guard !chars.isEmpty, chars.count <= size else { continue }
            for _ in 0..<300 {
                let direction = directions[Int.random(in: 0..<directions.count)]
                let startX = Int.random(in: 0..<size)
                let startY = Int.random(in: 0..<size)
                let endX = startX + direction.0 * (chars.count - 1)
                let endY = startY + direction.1 * (chars.count - 1)
                guard endX >= 0, endX < size, endY >= 0, endY < size else { continue }
                var points: [GridPoint] = []
                var fits = true
                for (index, character) in chars.enumerated() {
                    let point = GridPoint(x: startX + direction.0 * index, y: startY + direction.1 * index)
                    let existing = letters[point.y][point.x]
                    if existing != " " && existing != character {
                        fits = false
                        break
                    }
                    points.append(point)
                }
                if fits {
                    for (index, point) in points.enumerated() {
                        letters[point.y][point.x] = chars[index]
                    }
                    placements[word] = points
                    placed.append(word)
                    break
                }
            }
        }

        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        for y in 0..<size {
            for x in 0..<size where letters[y][x] == " " {
                letters[y][x] = alphabet[Int.random(in: 0..<alphabet.count)]
            }
        }
        return WordSearchPuzzle(size: size, letters: letters, words: placed, placements: placements)
    }

    static func line(from start: GridPoint, to end: GridPoint) -> [GridPoint]? {
        let dx = end.x - start.x
        let dy = end.y - start.y
        guard dx == 0 || dy == 0 || abs(dx) == abs(dy) else { return nil }
        let steps = max(abs(dx), abs(dy))
        let stepX = dx == 0 ? 0 : (dx > 0 ? 1 : -1)
        let stepY = dy == 0 ? 0 : (dy > 0 ? 1 : -1)
        return (0...steps).map { GridPoint(x: start.x + stepX * $0, y: start.y + stepY * $0) }
    }

    static func match(path: [GridPoint], in puzzle: WordSearchPuzzle) -> String? {
        guard path.count >= 2 else { return nil }
        for point in path {
            guard point.x >= 0, point.x < puzzle.size, point.y >= 0, point.y < puzzle.size else { return nil }
        }
        let text = String(path.map { puzzle.letters[$0.y][$0.x] })
        for word in puzzle.words where word == text || String(word.reversed()) == text {
            return word
        }
        return nil
    }
}
