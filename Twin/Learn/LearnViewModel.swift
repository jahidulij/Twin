import Foundation


struct LearnError {
    let topic: String
    let message: String
}


@MainActor
final class LearnViewModel: ObservableObject {
    @Published var generating: String?
    @Published var error: LearnError?


    func start(topic: String, provider: any AIProvider, system: String, store: LessonStore) {
        guard generating == nil else { return }
        generating = topic
        error = nil
        Task {
            defer { generating = nil }
            do {
                let history = [ChatMessage(role: .user, text: LessonParser.prompt(topic: topic))]
                let raw = try await provider.reply(to: history, system: system)
                store.save(LessonParser.makeLesson(topic: topic, raw: raw))
            } catch {
                self.error = LearnError(topic: topic, message: error.localizedDescription)
            }
        }
    }
}
