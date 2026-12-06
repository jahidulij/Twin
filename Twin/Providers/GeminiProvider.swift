import Foundation


struct GeminiProvider: AIProvider {
    let apiKey: String
    let model: String


    func reply(to history: [ChatMessage], system: String) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingKey("Gemini") }


        var contents: [[String: Any]] = []
        for (index, message) in history.enumerated() {
            let images = VisionPayload.images(for: message, index: index, total: history.count)
            let text = message.modelText(vision: !images.isEmpty)
            var parts: [[String: Any]] = []
            for image in images {
                let inline: [String: Any] = ["mime_type": "image/jpeg", "data": image]
                parts.append(["inline_data": inline])
            }
            parts.append(["text": text])
            contents.append(["role": message.role == .user ? "user" : "model", "parts": parts])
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
