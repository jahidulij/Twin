import Foundation

struct GridPoint: Hashable, Sendable {
    var x: Int
    var y: Int
}

enum SnakeDirection: Sendable {
    case up
    case down
    case left
    case right

    var opposite: SnakeDirection {
        switch self {
        case .up: return .down
        case .down: return .up
        case .left: return .right
        case .right: return .left
        }
    }

    var dx: Int {
        switch self {
        case .left: return -1
        case .right: return 1
        default: return 0
        }
    }

    var dy: Int {
        switch self {
        case .up: return -1
        case .down: return 1
        default: return 0
        }
    }
}

struct SnakeGame: Sendable {
    let cols: Int
    let rows: Int
    private(set) var snake: [GridPoint]
    private(set) var direction: SnakeDirection
    private(set) var queued: SnakeDirection?
    private(set) var food: GridPoint
    private(set) var score = 0
    private(set) var isOver = false

    init(
        cols: Int = 15,
        rows: Int = 20,
        snake: [GridPoint]? = nil,
        direction: SnakeDirection = .right,
        food: GridPoint? = nil
    ) {
        self.cols = cols
        self.rows = rows
        let startX = cols / 2
        let startY = rows / 2
        self.snake = snake ?? [
            GridPoint(x: startX, y: startY),
            GridPoint(x: startX - 1, y: startY),
            GridPoint(x: startX - 2, y: startY)
        ]
        self.direction = direction
        self.food = food ?? GridPoint(x: min(cols - 1, startX + 3), y: startY)
    }

    var interval: Int {
        max(70, 160 - score * 4)
    }

    mutating func turn(_ new: SnakeDirection) {
        let reference = queued ?? direction
        guard new != reference.opposite, new != reference else { return }
        queued = new
    }

    mutating func step<G: RandomNumberGenerator>(using generator: inout G) {
        guard !isOver else { return }
        if let next = queued {
            direction = next
            queued = nil
        }
        let head = snake[0]
        let target = GridPoint(x: head.x + direction.dx, y: head.y + direction.dy)
        guard target.x >= 0, target.x < cols, target.y >= 0, target.y < rows else {
            isOver = true
            return
        }
        let eating = target == food
        let body = eating ? snake : Array(snake.dropLast())
        if body.contains(target) {
            isOver = true
            return
        }
        snake.insert(target, at: 0)
        if eating {
            score += 1
            if !placeFood(using: &generator) {
                isOver = true
            }
        } else {
            snake.removeLast()
        }
    }

    private mutating func placeFood<G: RandomNumberGenerator>(using generator: inout G) -> Bool {
        let occupied = Set(snake)
        var empties: [GridPoint] = []
        for y in 0..<rows {
            for x in 0..<cols {
                let point = GridPoint(x: x, y: y)
                if !occupied.contains(point) {
                    empties.append(point)
                }
            }
        }
        guard let spot = empties.randomElement(using: &generator) else { return false }
        food = spot
        return true
    }
}
