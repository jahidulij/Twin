import SwiftUI

@main
struct TwinApp: App {
    @StateObject private var session = AppSession()

    var body: some Scene {
        WindowGroup {
            ContentRoot()
                .id(session.epoch)
                .environmentObject(session)
        }
    }
}

struct ContentRoot: View {
    @StateObject private var settings = AppSettings()
    @StateObject private var library = LibraryStore()
    @StateObject private var router = AppRouter()
    @StateObject private var chat = ChatViewModel()
    @StateObject private var lessons = LessonStore()
    @StateObject private var learn = LearnViewModel()
    @StateObject private var voice = VoiceAssistant()
    @StateObject private var history = SearchHistory()
    @StateObject private var news = NewsStore()
    @StateObject private var sports = SportsStore()
    @StateObject private var games = GameStore()
    @StateObject private var persona = PersonaStore.shared
    @StateObject private var weather = WeatherStore()

    var body: some View {
        RootView()
            .environmentObject(settings)
            .environmentObject(library)
            .environmentObject(router)
            .environmentObject(chat)
            .environmentObject(lessons)
            .environmentObject(learn)
            .environmentObject(voice)
            .environmentObject(history)
            .environmentObject(news)
            .environmentObject(sports)
            .environmentObject(games)
            .environmentObject(persona)
            .environmentObject(weather)
            .task { persona.learn(from: chat.messages) }
    }
}
