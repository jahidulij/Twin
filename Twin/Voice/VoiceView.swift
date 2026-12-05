import SwiftUI


struct VoiceView: View {
    @EnvironmentObject var voice: VoiceAssistant
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var chat: ChatViewModel
    @Environment(\.dismiss) private var dismiss


    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer(minLength: 0)


                Button {
                    orbTapped()
                } label: {
                    ZStack {
                        Circle()
                            .fill(color.opacity(0.18))
                            .frame(width: 220, height: 220)
                        Circle()
                            .fill(color)
                            .frame(width: 150, height: 150)
                        Image(systemName: icon)
                            .font(.system(size: 56))
                            .foregroundStyle(.white)
                            .symbolEffect(.pulse, isActive: voice.state == .listening)
                            .symbolEffect(.variableColor.iterative, isActive: voice.state == .speaking)
                    }
                }
                .buttonStyle(.plain)


                Text(statusText)
                    .font(.headline)


                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if !voice.transcript.isEmpty {
                            Text(voice.transcript)
                                .foregroundStyle(.secondary)
                        }
                        if !voice.reply.isEmpty {
                            Text(voice.reply)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 220)


                if let error = voice.errorText {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
                if let notice = voice.notice {
                    Text(notice)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }


                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("Voice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") {
                        voice.stop()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Language", selection: $voice.language) {
                            ForEach(VoiceLanguage.allCases) { item in
                                Text(item.label).tag(item)
                            }
                        }
                        Toggle("Interrupt by voice", isOn: $voice.voiceInterrupt)
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .task { await voice.start(respond: responder) }
        .onDisappear { voice.stop() }
        .onChange(of: voice.language) { _, _ in restart() }
    }


    private var responder: VoiceAssistant.Responder {
        { [settings = self.settings, library = self.library, chat = self.chat] text in
            try await chat.ask(
                text,
                provider: settings.makeProvider(),
                system: settings.systemPrompt(memory: library.memoryContext()) + VoiceAssistant.voiceInstruction
            )
        }
    }


    private var color: Color {
        switch voice.state {
        case .idle: return .gray
        case .listening: return .accentColor
        case .thinking: return .orange
        case .speaking: return .green
        }
    }


    private var icon: String {
        switch voice.state {
        case .idle: return "mic"
        case .listening, .speaking: return "waveform"
        case .thinking: return "ellipsis"
        }
    }


    private var statusText: String {
        switch voice.state {
        case .idle: return "Tap to start"
        case .listening: return "Listening"
        case .thinking: return "Thinking"
        case .speaking: return voice.voiceInterrupt ? "Speaking. Talk or tap to interrupt" : "Speaking. Tap to interrupt"
        }
    }


    private func orbTapped() {
        if voice.state == .idle {
            Task { await voice.start(respond: responder) }
        } else {
            voice.tap()
        }
    }


    private func restart() {
        guard voice.state != .idle else { return }
        voice.stop()
        Task { await voice.start(respond: responder) }
    }
}
