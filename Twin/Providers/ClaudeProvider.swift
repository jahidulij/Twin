import Foundation


struct ClaudeProvider: AIProvider {
    let apiKey: String
    let model: String


    func reply(to history: [ChatMessage], system: String) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingKey("Claude") }
        let messages = history.map { ["role": $0.role.rawValue, "content": $0.text] }
        let json = try await HTTP.postJSON(
            url: "https://api.anthropic.com/v1/messages",
            headers: ["x-api-key": apiKey, "anthropic-version": "2023-06-01"],
            body: ["model": model, "max_tokens": 1024, "system": system, "messages": messages]
        )
        guard let content = json["content"] as? [[String: Any]] else { throw AIError.badResponse }
        let text = content.compactMap { $0["text"] as? String }.joined()
        guard !text.isEmpty else { throw AIError.badResponse }
        return text
    }
}
