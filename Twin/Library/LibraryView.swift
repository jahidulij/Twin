import SwiftUI


enum LibraryMode: String, CaseIterable, Identifiable {
    case saved = "Saved"
    case memory = "Memory"


    var id: String { rawValue }
}


struct LibraryView: View {
    @EnvironmentObject var router: AppRouter
    @State private var mode: LibraryMode = .saved
    @State private var query = ""


    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                Picker("Section", selection: $mode) {
                    ForEach(LibraryMode.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)


                switch mode {
                case .saved:
                    SavedListView(query: query)
                case .memory:
                    MemoryListView(query: query)
                }
            }
            .navigationTitle("Library")
            .searchable(text: $query)
            .onAppear { consume() }
            .onChange(of: router.libraryMode) { _, _ in consume() }
        }
    }


    private func consume() {
        guard let target = router.libraryMode else { return }
        mode = target
        query = router.libraryQuery
        router.libraryMode = nil
        router.libraryQuery = ""
    }
}
