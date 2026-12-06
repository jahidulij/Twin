import Foundation


@MainActor
final class SearchHistory: ObservableObject {
    @Published private(set) var items: [String]
    private let key: String


    init(key: String = "recentSearches") {
        self.key = key
        self.items = UserDefaults.standard.stringArray(forKey: key) ?? []
    }


    func add(_ query: String) {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 2 else { return }
        items.removeAll { $0.caseInsensitiveCompare(clean) == .orderedSame }
        items.insert(clean, at: 0)
        if items.count > 10 {
            items = Array(items.prefix(10))
        }
        persist()
    }


    func remove(_ item: String) {
        items.removeAll { $0 == item }
        persist()
    }


    func clear() {
        items = []
        persist()
    }


    private func persist() {
        UserDefaults.standard.set(items, forKey: key)
    }
}
