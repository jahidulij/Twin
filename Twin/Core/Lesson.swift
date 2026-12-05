import Foundation


struct Lesson: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var topic: String
    var what: String
    var why: String
    var fun: String
    var date: Date


    init(topic: String, what: String, why: String, fun: String, date: Date = Date()) {
        self.id = UUID()
        self.topic = topic
        self.what = what
        self.why = why
        self.fun = fun
        self.date = date
    }


    var readMinutes: Int {
        let words = (what + " " + why + " " + fun).split(whereSeparator: { $0.isWhitespace }).count
        return max(1, Int((Double(words) / 200).rounded(.up)))
    }


    var shareText: String {
        var parts = [topic, "What happened: " + what]
        if !why.isEmpty { parts.append("Why it matters: " + why) }
        if !fun.isEmpty { parts.append("Fun fact: " + fun) }
        return parts.joined(separator: "\n\n")
    }
}
