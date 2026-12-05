import SwiftUI


@main
struct TwinApp: App {
    @StateObject private var settings = AppSettings()


    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
        }
    }
}
