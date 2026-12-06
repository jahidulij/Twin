import SwiftUI

@MainActor
final class SnakeViewModel: ObservableObject {
    @Published private(set) var game = SnakeGame()
    @Published private(set) var running = false

    private var loopID = 0
    private var rng = SystemRandomNumberGenerator()

    func start() {
        guard !running, !game.isOver else { return }
        running = true
        loopID += 1
        let id = loopID
        Task {
            while true {
                try? await Task.sleep(for: .milliseconds(game.interval))
                guard id == loopID, running else { return }
                game.step(using: &rng)
                if game.isOver {
                    running = false
                    return
                }
            }
        }
    }

    func pause() {
        running = false
        loopID += 1
    }

    func turn(_ direction: SnakeDirection) {
        game.turn(direction)
        if !running && !game.isOver {
            start()
        }
    }

    func newGame() {
        pause()
        game = SnakeGame()
    }
}

struct SnakeView: View {
    @EnvironmentObject var games: GameStore
    @StateObject private var vm = SnakeViewModel()

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                scoreBox("Score", vm.game.score)
                scoreBox("Best", max(games.stat(.snake).best ?? 0, vm.game.score))
            }

            ZStack {
                board
                if vm.game.isOver {
                    overlay("Game over")
                } else if !vm.running {
                    overlay("Swipe or tap Start")
                }
            }

            dpad

            HStack(spacing: 12) {
                if vm.running {
                    Button("Pause") { vm.pause() }
                        .buttonStyle(.bordered)
                } else if !vm.game.isOver {
                    Button("Start") { vm.start() }
                        .buttonStyle(.borderedProminent)
                }
                Button("New Game") { vm.newGame() }
                    .buttonStyle(.bordered)
            }

            Spacer(minLength: 0)
        }
        .padding()
        .navigationTitle("Snake")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { vm.pause() }
        .onChange(of: vm.game.isOver) { _, over in
            if over {
                games.record(.snake, score: vm.game.score)
            }
        }
    }

    private var board: some View {
        Canvas { context, size in
            let cell = min(size.width / CGFloat(vm.game.cols), size.height / CGFloat(vm.game.rows))
            func rect(_ point: GridPoint) -> CGRect {
                CGRect(
                    x: CGFloat(point.x) * cell + 1,
                    y: CGFloat(point.y) * cell + 1,
                    width: cell - 2,
                    height: cell - 2
                )
            }
            context.fill(Path(roundedRect: rect(vm.game.food), cornerRadius: cell / 3), with: .color(Color.red))
            for (index, point) in vm.game.snake.enumerated() {
                let shade: Color = index == 0 ? Color.green : Color.green.opacity(0.7)
                context.fill(Path(roundedRect: rect(point), cornerRadius: cell / 4), with: .color(shade))
            }
        }
        .aspectRatio(CGFloat(vm.game.cols) / CGFloat(vm.game.rows), contentMode: .fit)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .gesture(
            DragGesture(minimumDistance: 15)
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    if abs(dx) > abs(dy) {
                        vm.turn(dx > 0 ? .right : .left)
                    } else {
                        vm.turn(dy > 0 ? .down : .up)
                    }
                }
        )
    }

    private var dpad: some View {
        VStack(spacing: 6) {
            arrow("arrow.up", .up)
            HStack(spacing: 40) {
                arrow("arrow.left", .left)
                arrow("arrow.right", .right)
            }
            arrow("arrow.down", .down)
        }
    }

    private func arrow(_ name: String, _ direction: SnakeDirection) -> some View {
        Button {
            vm.turn(direction)
        } label: {
            Image(systemName: name)
                .font(.title3.bold())
                .frame(width: 56, height: 40)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func overlay(_ text: String) -> some View {
        Text(text)
            .font(.title3.bold())
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
    }

    private func scoreBox(_ title: String, _ value: Int) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.title2.bold())
                .monospacedDigit()
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
