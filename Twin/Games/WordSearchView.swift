import SwiftUI

@MainActor
final class WordSearchViewModel: ObservableObject {
    @Published private(set) var puzzle: WordSearchPuzzle
    @Published private(set) var found: Set<String> = []
    @Published private(set) var foundCells: Set<GridPoint> = []
    @Published private(set) var first: GridPoint?
    @Published private(set) var elapsed = 0
    @Published private(set) var finished = false
    @Published var theme: WordTheme = .tech

    init() {
        puzzle = WordSearchEngine.generate(words: WordTheme.tech.pick(8))
    }

    func newGame() {
        puzzle = WordSearchEngine.generate(words: theme.pick(8))
        found = []
        foundCells = []
        first = nil
        elapsed = 0
        finished = false
    }

    func tick() {
        if !finished {
            elapsed += 1
        }
    }

    func tap(_ point: GridPoint) {
        guard !finished else { return }
        guard let start = first else {
            first = point
            return
        }
        first = nil
        guard let path = WordSearchEngine.line(from: start, to: point),
              let word = WordSearchEngine.match(path: path, in: puzzle),
              !found.contains(word) else { return }
        found.insert(word)
        foundCells.formUnion(path)
        if found.count == puzzle.words.count {
            finished = true
        }
    }
}

struct WordSearchView: View {
    @EnvironmentObject var games: GameStore
    @StateObject private var vm = WordSearchViewModel()
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 12) {
            Picker("Theme", selection: $vm.theme) {
                ForEach(WordTheme.allCases) { item in
                    Text(item.label).tag(item)
                }
            }
            .pickerStyle(.segmented)

            HStack {
                Label(Clock.text(vm.elapsed), systemImage: "timer")
                    .monospacedDigit()
                Spacer()
                Text("\(vm.found.count) of \(vm.puzzle.words.count) found")
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)

            board

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), alignment: .leading)], spacing: 6) {
                ForEach(vm.puzzle.words, id: \.self) { word in
                    Text(word)
                        .font(.footnote.weight(.semibold))
                        .strikethrough(vm.found.contains(word))
                        .foregroundStyle(vm.found.contains(word) ? Color.secondary : Color.primary)
                }
            }

            if vm.finished {
                Text("Done in \(Clock.text(vm.elapsed))")
                    .font(.headline)
            }
            if vm.finished {
                Button("New Puzzle") { vm.newGame() }
                    .buttonStyle(.borderedProminent)
            } else {
                Button("New Puzzle") { vm.newGame() }
                    .buttonStyle(.bordered)
            }

            Text("Tap the first letter, then the last letter of a word.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
        .padding()
        .navigationTitle("Word Search")
        .navigationBarTitleDisplayMode(.inline)
        .onReceive(timer) { _ in vm.tick() }
        .onChange(of: vm.theme) { _, _ in vm.newGame() }
        .onChange(of: vm.finished) { _, done in
            if done {
                games.record(.wordSearch, score: vm.elapsed)
            }
        }
    }

    private var board: some View {
        VStack(spacing: 2) {
            ForEach(0..<vm.puzzle.size, id: \.self) { y in
                HStack(spacing: 2) {
                    ForEach(0..<vm.puzzle.size, id: \.self) { x in
                        cell(x, y)
                    }
                }
            }
        }
    }

    private func cell(_ x: Int, _ y: Int) -> some View {
        let point = GridPoint(x: x, y: y)
        let isFound = vm.foundCells.contains(point)
        let isFirst = vm.first == point
        let background: Color = isFirst ? Color.accentColor : (isFound ? Color.green : Color(.secondarySystemBackground))
        return Button {
            vm.tap(point)
        } label: {
            Text(String(vm.puzzle.letters[y][x]))
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .foregroundStyle(isFound || isFirst ? Color.white : Color.primary)
                .background(background, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
