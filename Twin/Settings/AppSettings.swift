import Foundation
import SwiftUI

@MainActor
final class AppSettings: ObservableObject {
    @Published var provider: ProviderKind {
        didSet { UserDefaults.standard.set(provider.rawValue, forKey: "provider") }
    }
    @Published var length: ResponseLength {
        didSet { UserDefaults.standard.set(length.rawValue, forKey: "length") }
    }
    @Published var language: ResponseLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "language") }
    }
    @Published var useMemory: Bool {
        didSet { UserDefaults.standard.set(useMemory, forKey: "useMemory") }
    }
    @Published var personaEnabled: Bool {
        didSet { UserDefaults.standard.set(personaEnabled, forKey: "personaEnabled") }
    }

    init() {
        let d = UserDefaults.standard
        provider = ProviderKind(rawValue: d.string(forKey: "provider") ?? "") ?? .apple
        length = ResponseLength(rawValue: d.string(forKey: "length") ?? "") ?? .short
        language = ResponseLanguage(rawValue: d.string(forKey: "language") ?? "") ?? .auto
        useMemory = d.object(forKey: "useMemory") as? Bool ?? true
        personaEnabled = d.object(forKey: "personaEnabled") as? Bool ?? false
    }

    func apiKey(for kind: ProviderKind) -> String {
        Keychain.get("key.\(kind.rawValue)")
    }

    func setApiKey(_ value: String, for kind: ProviderKind) {
        Keychain.set(value.trimmingCharacters(in: .whitespacesAndNewlines), for: "key.\(kind.rawValue)")
        objectWillChange.send()
    }

    func model(for kind: ProviderKind) -> String {
        let saved = UserDefaults.standard.string(forKey: "model.\(kind.rawValue)") ?? ""
        return saved.isEmpty ? kind.defaultModel : saved
    }

    func setModel(_ value: String, for kind: ProviderKind) {
        UserDefaults.standard.set(value.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "model.\(kind.rawValue)")
        objectWillChange.send()
    }

    func systemPrompt(memory: String) -> String {
        SystemPrompt.build(
            length: length,
            language: language,
            memory: useMemory ? memory : "",
            persona: personaEnabled ? PersonaStore.shared.promptSection() : ""
        )
    }

    func makeProvider() -> any AIProvider {
        switch provider {
        case .apple:
            return AppleProvider()
        case .claude:
            return ClaudeProvider(apiKey: apiKey(for: .claude), model: model(for: .claude))
        case .openai:
            return OpenAIProvider(apiKey: apiKey(for: .openai), model: model(for: .openai))
        case .gemini:
            return GeminiProvider(apiKey: apiKey(for: .gemini), model: model(for: .gemini))
        }
    }
}
