import SwiftUI


struct RootView: View {
    @EnvironmentObject var router: AppRouter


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
}
