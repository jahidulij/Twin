import SwiftUI

@MainActor
final class SudokuViewModel: ObservableObject {
    @Published private(set) var puzzle: SudokuPuzzle?
    @Published private(set) var values: [Int] = Array(repeating: 0, count: 81)
    @Published private(set) var conflicts: Set<Int> = []
    @Published var selected: Int?
    @Published private(set) var loading = false
    @Published private(set) var completed = false
    @Published private(set) var elapsed = 0
    @Published private(set) var hints = 0
    @Published var difficulty: SudokuDifficulty = .easy

    private var gameID = 0

    func newGame() {
        gameID += 1
        let id = gameID
        let clues = difficulty.clues
        loading = true
        completed = false
        selected = nil
        elapsed = 0
        hints = 0
        puzzle = nil
        conflicts = []
        Task {
            let generated = await Task.detached(priority: .userInitiated) {
                SudokuEngine.generate(clues: clues)
            }.value
            guard id == gameID else { return }
            puzzle = generated
            values = generated.givens
            loading = false
        }
    }

    func tick() {
        if puzzle != nil && !loading && !completed {
            elapsed += 1
        }
    }

    func isGiven(_ index: Int) -> Bool {
        (puzzle?.givens[index] ?? 0) != 0
    }

    func enter(_ number: Int) {
        guard let puzzle, let index = selected, !completed, puzzle.givens[index] == 0 else { return }
        values[index] = number
        refresh()
    }

    func erase() {
        enter(0)
    }

    func hint() {
        guard let puzzle, !completed else { return }
        var target: Int?
        if let index = selected, puzzle.givens[index] == 0, values[index] != puzzle.solution[index] {
            target = index
        } else {
            target = (0..<81).first { puzzle.givens[$0] == 0 && values[$0] != puzzle.solution[$0] }
        }
        guard let target else { return }
        values[target] = puzzle.solution[target]
        selected = target
        hints += 1
        refresh()
    }

    private func refresh() {
        conflicts = SudokuEngine.conflicts(values)
        if let puzzle, values == puzzle.solution {
            completed = true
        }
    }
}

struct SudokuView: View {
    @EnvironmentObject var games: GameStore
    @StateObject private var vm = SudokuViewModel()
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 12) {
            Picker("Difficulty", selection: $vm.difficulty) {
                ForEach(SudokuDifficulty.allCases) { item in
                    Text(item.label).tag(item)
                }
            }
            .pickerStyle(.segmented)

            HStack {
                Label(Clock.text(vm.elapsed), systemImage: "timer")
                    .monospacedDigit()
                Spacer()
                if let best = games.stat(.sudoku).best {
                    Text("Best \(Clock.text(best))")
                        .foregroundStyle(.secondary)
                }
            }
            .font(.subheadline)

            if vm.loading || vm.puzzle == nil {
                ProgressView("Creating puzzle")
                    .frame(maxWidth: .infinity, minHeight: 300)
            } else {
                boardView
            }

            if vm.completed {
                VStack(spacing: 8) {
                    Text("Solved in \(Clock.text(vm.elapsed))")
                        .font(.headline)
                    Button("New Puzzle") { vm.newGame() }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                keypad
            }

            Spacer(minLength: 0)
        }
        .padding()
        .navigationTitle("Sudoku")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if vm.puzzle == nil && !vm.loading {
                vm.newGame()
            }
        }
        .onChange(of: vm.difficulty) { _, _ in vm.newGame() }
        .onReceive(timer) { _ in vm.tick() }
        .onChange(of: vm.completed) { _, done in
            if done {
                games.record(.sudoku, score: vm.elapsed)
            }
        }
    }

    private var boardView: some View {
        VStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { boxRow in
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { boxCol in
                        VStack(spacing: 1) {
                            ForEach(0..<3, id: \.self) { r in
                                HStack(spacing: 1) {
                                    ForEach(0..<3, id: \.self) { c in
                                        cell((boxRow * 3 + r) * 9 + boxCol * 3 + c)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(4)
        .background(Color.secondary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func cell(_ index: Int) -> some View {
        let given = vm.isGiven(index)
        let value = vm.values[index]
        let selectedValue = vm.selected.map { vm.values[$0] } ?? 0
        let isSelected = vm.selected == index
        let related = value != 0 && value == selectedValue
        let textColor: Color = vm.conflicts.contains(index) ? .red : (given ? .primary : .accentColor)
        let background: Color = isSelected
            ? Color.accentColor.opacity(0.35)
            : (related ? Color.accentColor.opacity(0.15) : Color(.systemBackground))
        return Button {
            vm.selected = index
        } label: {
            ZStack {
                background
                Text(value == 0 ? "" : "\(value)")
                    .font(.title3.weight(given ? .bold : .regular))
                    .foregroundStyle(textColor)
                    .minimumScaleFactor(0.5)
            }
            .aspectRatio(1, contentMode: .fit)
        }
        .buttonStyle(.plain)
    }

    private var keypad: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(1...9, id: \.self) { number in
                    Button {
                        vm.enter(number)
                    } label: {
                        Text("\(number)")
                            .font(.title3.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack(spacing: 12) {
                Button {
                    vm.erase()
                } label: {
                    Label("Erase", systemImage: "delete.left")
                }
                .buttonStyle(.bordered)
                Button {
                    vm.hint()
                } label: {
                    Label("Hint", systemImage: "lightbulb")
                }
                .buttonStyle(.bordered)
                Button {
                    vm.newGame()
                } label: {
                    Label("New", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
            }
            if vm.hints > 0 {
                Text("Hints used: \(vm.hints)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
