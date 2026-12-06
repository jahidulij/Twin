import SwiftUI


struct RootView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var chat: ChatViewModel
    @EnvironmentObject var voice: VoiceAssistant


    var body: some View {
        TabView(selection: $router.tab) {
            HomeView()
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)
            ChatView()
                .tabItem { Label("Chat", systemImage: "bubble.left.and.bubble.right") }
                .tag(AppTab.chat)
            LearnView()
                .tabItem { Label("Learn", systemImage: "graduationcap") }
                .tag(AppTab.learn)
            LibraryView()
                .tabItem { Label("Library", systemImage: "books.vertical") }
                .tag(AppTab.library)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
        .fullScreenCover(isPresented: $router.showVoice) {
            VoiceView()
                .environmentObject(settings)
                .environmentObject(library)
                .environmentObject(chat)
                .environmentObject(voice)
        }
    }
}


#Preview {
    RootView()
        .environmentObject(AppSettings())
        .environmentObject(LibraryStore())
        .environmentObject(AppRouter())
        .environmentObject(ChatViewModel())
        .environmentObject(LessonStore())
        .environmentObject(LearnViewModel())
        .environmentObject(VoiceAssistant())
        .environmentObject(SearchHistory())
}
