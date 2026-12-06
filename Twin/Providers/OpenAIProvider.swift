import Foundation


struct OpenAIProvider: AIProvider {
    let apiKey: String
    let model: String


    func reply(to history: [ChatMessage], system: String) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingKey("OpenAI") }


        var messages: [[String: Any]] = [["role": "system", "content": system]]
        for (index, message) in history.enumerated() {
            let images = VisionPayload.images(for: message, index: index, total: history.count)
            let text = message.modelText(vision: !images.isEmpty)
            if images.isEmpty {
                messages.append(["role": message.role.rawValue, "content": text])
            } else {
                var blocks: [[String: Any]] = [["type": "text", "text": text]]
                for image in images {
                    let url: [String: Any] = ["url": "data:image/jpeg;base64,\(image)"]
                    blocks.append(["type": "image_url", "image_url": url])
                }
                messages.append(["role": message.role.rawValue, "content": blocks])
            }
        }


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
