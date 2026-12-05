import Foundation


enum HTTP {
    static func postJSON(url: String, headers: [String: String], body: [String: Any]) async throws -> [String: Any] {
        guard let u = URL(string: url) else { throw AIError.badResponse }
        var req = URLRequest(url: u)
        req.httpMethod = "POST"
        req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (key, value) in headers {
            req.setValue(value, forHTTPHeaderField: key)
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: req)
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else {
            let message = ((json["error"] as? [String: Any])?["message"] as? String) ?? "Request failed (HTTP \(code))."
            throw AIError.server(message)
        }
        return json
    }
}
