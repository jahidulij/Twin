import Foundation


enum HomeContent {
    static let qaTips: [String] = [
        "Test behavior, not implementation. Tests tied to internals break on every refactor.",
        "A flaky test is a bug in the test or the product. Quarantine it, then fix it.",
        "Boundary values find more bugs than random values: test min, max, just below and just above.",
        "Follow the test pyramid: many unit tests, fewer API tests, few UI tests.",
        "Every bug report needs steps, expected result, actual result and environment.",
        "Replace fixed sleeps with explicit waits on a condition.",
        "One test, one reason to fail. Keep assertions focused.",
        "Keep tests independent. Shared state and ordering cause hidden failures.",
        "Automate regression checks. Use exploratory testing for new risk.",
        "Prefer stable locators: test IDs beat XPath tied to layout.",
        "Test the unhappy path: empty input, timeouts, bad data, no network.",
        "Prioritize tests by risk: impact times likelihood.",
        "Create test data in code. Do not depend on a shared environment's leftovers.",
        "Name tests after behavior so a failure says what broke.",
        "Track escaped defects. They show where your tests are blind."
    ]


    static let learningTopics: [String] = [
        "The Apollo 11 Moon landing",
        "Alan Turing and the Enigma code",
        "Einstein's miracle year, 1905",
        "The life of Steve Jobs",
        "The invention of the printing press",
        "The fall of the Berlin Wall",
        "How the internet began: ARPANET",
        "The discovery of penicillin",
        "Ada Lovelace and the first program",
        "The Silk Road",
        "The Hubble Space Telescope",
        "The Liberation War of Bangladesh, 1971",
        "The building of the Panama Canal",
        "The Transformer paper behind modern AI",
        "The test pyramid in software testing",
        "How Git was created",
        "The Voyager space probes"
    ]


    static func dayIndex(_ date: Date = Date()) -> Int {
        Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
    }


    static func tipOfDay(_ date: Date = Date()) -> String {
        qaTips[dayIndex(date) % qaTips.count]
    }


    static func topicsOfDay(count: Int = 3, date: Date = Date()) -> [String] {
        let start = dayIndex(date) * count
        return (0..<count).map { learningTopics[(start + $0) % learningTopics.count] }
    }


    static func greeting(hour: Int) -> String {
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }


    static func learningPrompt(for topic: String) -> String {
        "Teach me about \(topic) in under 2 minutes. Use exactly three labeled parts: What happened, Why it matters, Fun fact."
    }


    static func translatePrompt(_ text: String, toBangla: Bool) -> String {
        let target = toBangla ? "Bangla" : "English"
        return "Translate to \(target). Use natural phrasing, not word for word. Reply with only the translation:\n\(text)"
    }
}
