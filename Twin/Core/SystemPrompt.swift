import Foundation

enum ResponseLength: String, CaseIterable, Identifiable {
    case short
    case normal
    case detailed

    var id: String { rawValue }

    var label: String {
        switch self {
        case .short: return "Short"
        case .normal: return "Normal"
        case .detailed: return "Detailed"
        }
    }

    var instruction: String {
        switch self {
        case .short: return "Keep answers very short: one to three sentences unless asked for more."
        case .normal: return "Keep answers concise and structured."
        case .detailed: return "Give thorough answers with clear structure."
        }
    }
}

enum ResponseLanguage: String, CaseIterable, Identifiable {
    case auto
    case english
    case bangla

    var id: String { rawValue }

    var label: String {
        switch self {
        case .auto: return "Match my message"
        case .english: return "English"
        case .bangla: return "Bangla"
        }
    }

    var instruction: String {
        switch self {
        case .auto: return "Reply in the language the user writes in."
        case .english: return "Always reply in English."
        case .bangla: return "Always reply in Bangla, in natural spoken style."
        }
    }
}

enum SystemPrompt {
    static func build(
        length: ResponseLength,
        language: ResponseLanguage,
        memory: String = "",
        persona: String = ""
    ) -> String {
        var parts = [
            "You are Twin, a personal assistant. Be precise, intelligent, practical and professional. No filler, no motivational speeches, no unnecessary words. If a short answer is enough, give only a short answer.",
            length.instruction,
            language.instruction
        ]
        let trimmedMemory = memory.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedMemory.isEmpty {
            parts.append("Known facts about the user. Use them only when relevant and never recite them unprompted:\n" + trimmedMemory)
        }
        let trimmedPersona = persona.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedPersona.isEmpty {
            parts.append("Personality mode is on. When writing or answering as the user, imitate them using these notes. Keep replies short unless asked otherwise.\n" + trimmedPersona)
        }
        return parts.joined(separator: " ")
    }
}
