import Foundation

@MainActor
final class AppSession: ObservableObject {
    @Published private(set) var epoch = UUID()

    func reload() {
        PersonaStore.shared.reload()
        epoch = UUID()
    }
}
