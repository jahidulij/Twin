import Foundation


@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = ChatStore.load()
    @Published var input = ""
    @Published var isSending = false
    @Published var errorText: String?


    func send(provider: any AIProvider, system: String) async {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }
        input = ""
        do {
            _ = try await ask(text, provider: provider, system: system)
        } catch {
            errorText = error.localizedDescription
        }
    }


    func ask(_ text: String, provider: any AIProvider, system: String) async throws -> String {
        errorText = nil
        messages.append(ChatMessage(role: .user, text: text))
        ChatStore.save(messages)
        isSending = true
        defer { isSending = false }
        let reply = try await provider.reply(to: messages, system: system)
        messages.append(ChatMessage(role: .assistant, text: reply))
        ChatStore.save(messages)
        return reply
    }


    func clear() {
        messages = []
        errorText = nil
        ChatStore.save(messages)
    }
}
