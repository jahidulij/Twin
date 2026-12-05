import Foundation


enum AppTab: Hashable {
    case home
    case chat
    case learn
    case library
    case settings
}


struct PendingPrompt: Equatable {
    let id = UUID()
    let text: String
    let autoSend: Bool
}


@MainActor
final class AppRouter: ObservableObject {
    @Published var tab: AppTab = .home
    @Published var pending: PendingPrompt?
    @Published var pendingTopic: String?
    @Published var showVoice = false


    func ask(_ text: String, autoSend: Bool) {
        pending = PendingPrompt(text: text, autoSend: autoSend)
        tab = .chat
    }


    func learn(_ topic: String) {
        pendingTopic = topic
        tab = .learn
    }
}
