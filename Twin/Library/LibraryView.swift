import SwiftUI


enum LibraryMode: String, CaseIterable, Identifiable {
    case saved = "Saved"
    case memory = "Memory"


    var id: String { rawValue }
}


struct LibraryView: View {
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
        }
    }
}
