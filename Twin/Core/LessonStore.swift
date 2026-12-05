import Foundation


@MainActor
final class LessonStore: ObservableObject {
    @Published private(set) var lessons: [Lesson] = []
    private let file: String


    init(file: String = "lessons.json") {
        self.file = file
        if let data = try? Data(contentsOf: Self.fileURL(file)),
           let items = try? JSONDecoder().decode([Lesson].self, from: data) {
            lessons = items.sorted { $0.date > $1.date }
        }
    }


    static func fileURL(_ name: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
    }


    func lesson(for topic: String) -> Lesson? {
        lessons.first { $0.topic.caseInsensitiveCompare(topic) == .orderedSame }
    }


    func save(_ lesson: Lesson) {
        lessons.removeAll { $0.topic.caseInsensitiveCompare(lesson.topic) == .orderedSame }
        lessons.append(lesson)
        lessons.sort { $0.date > $1.date }
        persist()
    }


    func delete(_ id: UUID) {
        lessons.removeAll { $0.id == id }
        persist()
    }


    func streak(today: Date = Date()) -> Int {
        let calendar = Calendar.current
        let days = Set(lessons.map { calendar.startOfDay(for: $0.date) })
        var day = calendar.startOfDay(for: today)
        if !days.contains(day) {
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = previous
        }
        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }


    private func persist() {
        guard let data = try? JSONEncoder().encode(lessons) else { return }
        try? data.write(to: Self.fileURL(file), options: .atomic)
    }
}
