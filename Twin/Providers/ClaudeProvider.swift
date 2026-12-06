import Foundation


struct ClaudeProvider: AIProvider {
    let apiKey: String
    let model: String


    func reply(to history: [ChatMessage], system: String) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingKey("Claude") }


        var messages: [[String: Any]] = []
        for (index, message) in history.enumerated() {
            let images = VisionPayload.images(for: message, index: index, total: history.count)
            let text = message.modelText(vision: !images.isEmpty)
            if images.isEmpty {
                messages.append(["role": message.role.rawValue, "content": text])
            } else {
                var blocks: [[String: Any]] = []
                for image in images {
                    let source: [String: Any] = ["type": "base64", "media_type": "image/jpeg", "data": image]
                    blocks.append(["type": "image", "source": source])
                }
                blocks.append(["type": "text", "text": text])
                messages.append(["role": message.role.rawValue, "content": blocks])
            }
        }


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
