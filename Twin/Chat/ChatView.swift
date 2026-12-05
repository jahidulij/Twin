import SwiftUI


struct ChatView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var vm: ChatViewModel


    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(vm.messages) { message in
                                MessageBubble(message: message)
                                    .id(message.id)
                            }
                            if vm.isSending {
                                ProgressView()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 8)
                            }
                        }
                        .padding()
                    }
                    .onChange(of: vm.messages.count) { _, _ in
                        if let last = vm.messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }


                if let error = vm.errorText {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                        .padding(.vertical, 6)
                }


                HStack(alignment: .bottom, spacing: 8) {
                    TextField("Message", text: $vm.input, axis: .vertical)
                        .lineLimit(1...5)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    Button {
                        send()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 34))
                    }
                    .disabled(vm.isSending || vm.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .navigationTitle(settings.provider.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        router.showVoice = true
                    } label: {
                        Image(systemName: "waveform")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        vm.clear()
                    } label: {
                        Image(systemName: "trash")
                    }
                    .disabled(vm.messages.isEmpty)
                }
            }
            .onAppear { consumePending() }
            .onChange(of: router.pending) { _, _ in consumePending() }
        }
    }


    private func consumePending() {
        guard let pending = router.pending else { return }
        router.pending = nil
        vm.input = pending.text
        if pending.autoSend { send() }
    }


    private func send() {
        let provider = settings.makeProvider()
        let system = settings.systemPrompt(memory: library.memoryContext())
        Task { await vm.send(provider: provider, system: system) }
    }
}
