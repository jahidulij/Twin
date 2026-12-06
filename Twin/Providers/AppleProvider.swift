import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif


struct AppleProvider: AIProvider {
    func reply(to history: [ChatMessage], system: String) async throws -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard case .available = SystemLanguageModel.default.availability else {
                throw AIError.unavailable("Apple Intelligence is not available. Turn it on in iOS Settings, or pick another provider.")
            }
            let session = LanguageModelSession(instructions: system)
            let response = try await session.respond(to: transcript(history))
            return response.content
        }
        #endif
        throw AIError.unavailable("The on-device model needs iOS 26 or later.")
    }


    private func transcript(_ history: [ChatMessage]) -> String {
        var picked: [(ChatMessage, String)] = []
        var budget = 6000
        for message in history.suffix(12).reversed() {
            var body = message.modelText(vision: false)
            if body.count > 4500 {
                body = String(body.prefix(4500)) + "…"
            }
            if !picked.isEmpty && body.count > budget { break }
            budget -= body.count
            picked.append((message, body))
        }
        let ordered = Array(picked.reversed())
        guard ordered.count > 1 else { return ordered.first?.1 ?? "" }
        let lines = ordered.map { ($0.0.role == .user ? "User: " : "Assistant: ") + $0.1 }
        return lines.joined(separator: "\n") + "\nAssistant:"
    }
}
