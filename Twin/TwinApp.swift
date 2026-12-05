import SwiftUI


@main
struct TwinApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var library = LibraryStore()
    @StateObject private var router = AppRouter()
    @StateObject private var chat = ChatViewModel()


    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(library)
                .environmentObject(router)
                .environmentObject(chat)
        }
    }
}
