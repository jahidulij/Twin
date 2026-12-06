import SwiftUI

enum QuizPhase: Equatable {
    case setup
    case playing
    case result
}

@MainActor
final class QuizViewModel: ObservableObject {
    @Published var category: QuizCategory?
    @Published private(set) var items: [QuizItem] = []
    @Published private(set) var index = 0
    @Published private(set) var picked: Int?
    @Published private(set) var correct = 0
    @Published private(set) var phase: QuizPhase = .setup

    var current: QuizItem? {
        items.indices.contains(index) ? items[index] : nil
    }

    var percent: Int {
        items.isEmpty ? 0 : correct * 100 / items.count
    }

    func start() {
        items = QuizEngine.makeRound(category: category)
        index = 0
        picked = nil
        correct = 0
        phase = items.isEmpty ? .setup : .playing
    }

    func pick(_ option: Int) {
        guard picked == nil, let current else { return }
        picked = option
        if option == current.answer {
            correct += 1
        }
    }

    func next() {
        if index + 1 < items.count {
            index += 1
            picked = nil
        } else {
            phase = .result
        }
    }

    func reset() {
        phase = .setup
    }
}

struct QuizView: View {
    @EnvironmentObject var games: GameStore
    @StateObject private var vm = QuizViewModel()

    var body: some View {
        Group {
            switch vm.phase {
            case .setup:
                setup
            case .playing:
                playing
            case .result:
                result
            }
        }
        .navigationTitle("Quiz")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: vm.phase) { _, phase in
            if phase == .result {
                games.record(.quiz, score: vm.percent)
            }
        }
    }

    private var setup: some View {
        List {
            Section {
                categoryRow(title: "All categories", icon: "square.grid.2x2", selected: vm.category == nil) {
                    vm.category = nil
                }
                ForEach(QuizCategory.allCases) { item in
                    categoryRow(title: item.title, icon: item.icon, selected: vm.category == item) {
                        vm.category = item
                    }
                }
            } header: {
                Text("Choose a category")
            } footer: {
                Text("Up to 10 questions per round. Everything works offline.")
            }
            Section {
                Button("Start Quiz") { vm.start() }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    private func categoryRow(title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: icon)
                    .foregroundStyle(.primary)
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                }
            }
        }
    }

    @ViewBuilder
    private var playing: some View {
        if let item = vm.current {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("Question \(vm.index + 1) of \(vm.items.count)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(vm.correct) correct")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Text(item.prompt)
                        .font(.title3.bold())
                    ForEach(item.options.indices, id: \.self) { option in
                        optionButton(item, option)
                    }
                    if vm.picked != nil {
                        Button(vm.index + 1 < vm.items.count ? "Next" : "See Result") { vm.next() }
                            .buttonStyle(.borderedProminent)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding()
            }
        }
    }

    private func optionButton(_ item: QuizItem, _ option: Int) -> some View {
        let picked = vm.picked
        var background = Color(.secondarySystemBackground)
        if let picked {
            if option == item.answer {
                background = Color.green.opacity(0.35)
            } else if option == picked {
                background = Color.red.opacity(0.35)
            }
        }
        return Button {
            vm.pick(option)
        } label: {
            Text(item.options[option])
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(picked != nil)
    }

    private var result: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("\(vm.percent)%")
                .font(.system(size: 64, weight: .bold, design: .rounded))
            Text("\(vm.correct) of \(vm.items.count) correct")
                .font(.title3)
            if let best = games.stat(.quiz).best {
                Text("Best: \(best)%")
                    .foregroundStyle(.secondary)
            }
            Button("Play Again") { vm.start() }
                .buttonStyle(.borderedProminent)
            Button("Change Category") { vm.reset() }
                .buttonStyle(.bordered)
            Spacer()
        }
        .padding()
    }
}
