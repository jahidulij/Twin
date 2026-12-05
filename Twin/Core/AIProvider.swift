import Foundation


enum AIError: LocalizedError {
    case missingKey(String)
    case unavailable(String)
    case server(String)
    case badResponse


    var errorDescription: String? {
        switch self {
        case .missingKey(let name):
            return "Add your \(name) API key in Settings."
        case .unavailable(let message):
            return message
        case .server(let message):
            return message
        case .badResponse:
            return "Unexpected response from the provider."
        }
    }
}


protocol AIProvider: Sendable {
    func reply(to history: [ChatMessage], system: String) async throws -> String
}


enum ProviderKind: String, CaseIterable, Identifiable {
    case apple
    case claude
    case openai
    case gemini


    var id: String { rawValue }


    var displayName: String {
        switch self {
        case .apple: return "Apple On-Device"
        case .claude: return "Claude"
        case .openai: return "OpenAI"
        case .gemini: return "Gemini"
        }
    }


    var isCloud: Bool { self != .apple }


    var defaultModel: String {
        switch self {
        case .apple: return ""
        case .claude: return "claude-sonnet-5-5"
        case .openai: return "gpt-4o-mini"
        case .gemini: return "gemini-2.0-flash"
        }
    }
}
