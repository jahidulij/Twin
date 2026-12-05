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
        let recent = history.suffix(12)
        guard recent.count > 1 else { return recent.first?.text ?? "" }
        let lines = recent.map { ($0.role == .user ? "User: " : "Assistant: ") + $0.text }
        return lines.joined(separator: "\n") + "\nAssistant:"
    }
}
