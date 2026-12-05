import Foundation


struct OpenAIProvider: AIProvider {
    let apiKey: String
    let model: String


    func reply(to history: [ChatMessage], system: String) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingKey("OpenAI") }
        var messages: [[String: String]] = [["role": "system", "content": system]]
        messages += history.map { ["role": $0.role.rawValue, "content": $0.text] }
        let json = try await HTTP.postJSON(
            url: "https://api.openai.com/v1/chat/completions",
            headers: ["Authorization": "Bearer \(apiKey)"],
            body: ["model": model, "messages": messages]
        )
        guard let choices = json["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let text = message["content"] as? String else { throw AIError.badResponse }
        return text
    }
}
