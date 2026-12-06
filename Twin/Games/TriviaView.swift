import SwiftUI

enum TriviaPhase: Equatable {
    case setup
    case loading
    case playing
    case result
}

@MainActor
final class TriviaViewModel: ObservableObject {
    @Published var topic = ""
    @Published private(set) var phase: TriviaPhase = .setup
    @Published private(set) var items: [TriviaItem] = []
    @Published private(set) var index = 0
    @Published private(set) var picked: Int?
    @Published private(set) var correct = 0
    @Published private(set) var errorText: String?

    var current: TriviaItem? {
        items.indices.contains(index) ? items[index] : nil
    }

    var percent: Int {
        items.isEmpty ? 0 : correct * 100 / items.count
    }

    func start(topic: String, bangla: Bool, provider: any AIProvider, system: String) {
        let clean = topic.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, phase != .loading else { return }
        phase = .loading
        errorText = nil
        Task {
            do {
                let request = TriviaParser.prompt(topic: clean, count: 5, bangla: bangla)
                let raw = try await provider.reply(to: [ChatMessage(role: .user, text: request)], system: system)
                let parsed = TriviaParser.parse(raw).map { $0.shuffled() }
                guard parsed.count >= 2 else {
                    errorText = "The model did not return usable questions. Try again or pick another topic."
                    phase = .setup
                    return
                }
                items = parsed
                index = 0
                picked = nil
                correct = 0
                phase = .playing
            } catch {
                errorText = error.localizedDescription
                phase = .setup
            }
        }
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

struct TriviaView: View {
    @EnvironmentObject var games: GameStore
    @EnvironmentObject var settings: AppSettings
    @StateObject private var vm = TriviaViewModel()

    private let presets = ["Software testing", "Swift", "World history", "Space", "Canada", "Bangladesh", "Science", "Movies"]

    var body: some View {
        Group {
            switch vm.phase {
            case .setup:
                setup
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Writing questions")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .playing:
                playing
            case .result:
                result
            }
        }
        .navigationTitle("AI Trivia")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: vm.phase) { _, phase in
            if phase == .result {
                games.record(.trivia, score: vm.percent)
            }
        }
    }

    private var setup: some View {
        List {
            Section {
                TextField("Any topic", text: $vm.topic)
                    .submitLabel(.go)
                    .onSubmit { start() }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), alignment: .leading)], spacing: 8) {
                    ForEach(presets, id: \.self) { item in
                        Button(item) { vm.topic = item }
                            .buttonStyle(.bordered)
                            .font(.footnote)
                    }
                }
            } header: {
                Text("Topic")
            } footer: {
                Text("Questions are written by \(settings.provider.displayName), so they can contain mistakes. This needs Apple On-Device or an internet connection.")
            }

            if let error = vm.errorText {
                Section {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button("Start 5 Questions") { start() }
                    .frame(maxWidth: .infinity)
                    .disabled(vm.topic.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    private func start() {
        vm.start(
            topic: vm.topic,
            bangla: settings.language == .bangla,
            provider: settings.makeProvider(),
            system: SystemPrompt.build(length: .short, language: settings.language)
        )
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

    private func optionButton(_ item: TriviaItem, _ option: Int) -> some View {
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
            if let best = games.stat(.trivia).best {
                Text("Best: \(best)%")
                    .foregroundStyle(.secondary)
            }
            Button("New Topic") { vm.reset() }
                .buttonStyle(.borderedProminent)
            Spacer()
        }
        .padding()
    }
}
