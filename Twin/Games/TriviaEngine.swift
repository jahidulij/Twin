import Foundation

struct TriviaItem: Identifiable, Equatable {
    let id = UUID()
    var prompt: String
    var options: [String]
    var answer: Int

    func shuffled() -> TriviaItem {
        guard options.indices.contains(answer) else { return self }
        let correct = options[answer]
        let mixed = options.shuffled()
        return TriviaItem(prompt: prompt, options: mixed, answer: mixed.firstIndex(of: correct) ?? 0)
    }
}

enum TriviaParser {
    static func prompt(topic: String, count: Int, bangla: Bool) -> String {
        var text = "Write \(count) multiple-choice trivia questions about \(topic). Use exactly this format for every question and nothing else, with a blank line between questions:\nQ: the question\nA) first option\nB) second option\nC) third option\nD) fourth option\nANSWER: the correct letter\nExactly one option is correct. Keep each question under 20 words. Keep the labels Q:, A), B), C), D) and ANSWER: in English."
        if bangla {
            text += " Write the questions and options in Bangla."
        }
        return text
    }

    static func parse(_ raw: String) -> [TriviaItem] {
        var items: [TriviaItem] = []
        var question: String?
        var options: [String] = []
        var answer: Int?

        func finish() {
            if let prompt = question, options.count == 4, let index = answer {
                items.append(TriviaItem(prompt: prompt, options: options, answer: index))
            }
            question = nil
            options = []
            answer = nil
        }

        for line in raw.components(separatedBy: .newlines) {
            var text = line.replacingOccurrences(of: "**", with: "").trimmingCharacters(in: .whitespaces)
            text = String(text.drop(while: { "#-*_ ".contains($0) }))
            guard !text.isEmpty else { continue }
            if let found = questionText(text) {
                finish()
                question = found
                continue
            }
            if text.lowercased().hasPrefix("answer") {
                answer = answerIndex(text)
                continue
            }
            if question != nil, options.count < 4, let option = optionText(text) {
                options.append(option)
            }
        }
        finish()
        return items
    }

    static func questionText(_ text: String) -> String? {
        if text.lowercased().hasPrefix("question"), let colon = text.firstIndex(of: ":") {
            let rest = String(text[text.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
            return rest.isEmpty ? nil : rest
        }
        let chars = Array(text)
        guard let first = chars.first, first == "Q" || first == "q" else { return nil }
        var index = 1
        while index < chars.count, chars[index].isNumber {
            index += 1
        }
        guard index < chars.count, [":", ".", ")"].contains(chars[index]) else { return nil }
        let rest = String(chars[(index + 1)...]).trimmingCharacters(in: .whitespaces)
        return rest.isEmpty ? nil : rest
    }

    static func optionText(_ text: String) -> String? {
        let chars = Array(text)
        guard chars.count >= 3,
              "ABCDabcd".contains(chars[0]),
              [")", ".", ":"].contains(chars[1]) else { return nil }
        let rest = String(chars[2...]).trimmingCharacters(in: .whitespaces)
        return rest.isEmpty ? nil : rest
    }

    static func answerIndex(_ text: String) -> Int? {
        let remainder: String
        if let colon = text.firstIndex(of: ":") {
            remainder = String(text[text.index(after: colon)...])
        } else {
            remainder = String(text.dropFirst(6))
        }
        let token = remainder.trimmingCharacters(in: .whitespaces).prefix(while: { $0.isLetter })
        guard token.count == 1, let letter = token.uppercased().first else { return nil }
        let letters = Array("ABCD")
        return letters.firstIndex(of: letter)
    }
}
