import Foundation


struct GeminiProvider: AIProvider {
    let apiKey: String
    let model: String


    func reply(to history: [ChatMessage], system: String) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingKey("Gemini") }
        let contents: [[String: Any]] = history.map {
            ["role": $0.role == .user ? "user" : "model", "parts": [["text": $0.text]]]
        }
        let json = try await HTTP.postJSON(
            url: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent",
            headers: ["x-goog-api-key": apiKey],
            body: [
                "systemInstruction": ["parts": [["text": system]]],
                "contents": contents
            ]
        )
        guard let candidates = json["candidates"] as? [[String: Any]],
              let content = candidates.first?["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]] else { throw AIError.badResponse }
        let text = parts.compactMap { $0["text"] as? String }.joined()
        guard !text.isEmpty else { throw AIError.badResponse }
        return text
    }
}
