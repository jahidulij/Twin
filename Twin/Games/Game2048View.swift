import SwiftUI
import UIKit

@MainActor
final class Game2048ViewModel: ObservableObject {
    @Published private(set) var game: Game2048
    @Published var showWin = false

    private var wonShown = false
    private var rng = SystemRandomNumberGenerator()

    init() {
        var fresh = Game2048()
        var generator = SystemRandomNumberGenerator()
        fresh.spawn(using: &generator)
        fresh.spawn(using: &generator)
        game = fresh
    }

    func swipe(_ direction: SlideDirection) {
        guard !game.isOver else { return }
        if game.move(direction) {
            game.spawn(using: &rng)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            if game.hasWon && !wonShown {
                wonShown = true
                showWin = true
            }
        }
    }

    func newGame() {
        var fresh = Game2048()
        fresh.spawn(using: &rng)
        fresh.spawn(using: &rng)
        game = fresh
        showWin = false
        wonShown = false
    }
}

struct Game2048View: View {
    @EnvironmentObject var games: GameStore
    @StateObject private var vm = Game2048ViewModel()

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                scoreBox("Score", vm.game.score)
                scoreBox("Best", max(games.stat(.game2048).best ?? 0, vm.game.score))
            }

            ZStack {
                board
                if vm.game.isOver {
                    overlay("Game over", button: "New Game") { restart() }
                } else if vm.showWin {
                    overlay("You made 2048!", button: "Keep Going") { vm.showWin = false }
                }
            }

            Button("New Game") { restart() }
                .buttonStyle(.bordered)

            Text("Swipe to move the tiles.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
        .padding()
        .navigationTitle("2048")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: vm.game.isOver) { _, over in
            if over {
                games.record(.game2048, score: vm.game.score)
            }
        }
    }

    private func restart() {
        if vm.game.score > 0 && !vm.game.isOver {
            games.record(.game2048, score: vm.game.score)
        }
        vm.newGame()
    }

    private var board: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
            ForEach(0..<16, id: \.self) { index in
                tile(vm.game.grid[index / 4][index % 4])
            }
        }
        .padding(8)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20)
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    if abs(dx) > abs(dy) {
                        vm.swipe(dx > 0 ? .right : .left)
                    } else {
                        vm.swipe(dy > 0 ? .down : .up)
                    }
                }
        )
    }

    private func tile(_ value: Int) -> some View {
        let shade = value == 0 ? 0 : min(0.25 + log2(Double(value)) / 12, 1)
        return ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(value == 0 ? Color(.tertiarySystemFill) : Color.orange.opacity(shade))
            if value != 0 {
                Text("\(value)")
                    .font(.title2.bold())
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundStyle(value >= 8 ? Color.white : Color.primary)
                    .padding(2)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func overlay(_ title: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.title2.bold())
            Button(button, action: action)
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
