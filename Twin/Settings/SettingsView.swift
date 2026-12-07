import SwiftUI
import UniformTypeIdentifiers

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var persona: PersonaStore
    @EnvironmentObject var session: AppSession

    @State private var exportDocument = BackupDocument(data: Data())
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var pendingImport: Data?
    @State private var confirmImport = false
    @State private var confirmDelete = false
    @State private var message: String?
    @State private var reloadAfterMessage = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Provider") {
                    Picker("Provider", selection: $settings.provider) {
                        ForEach(ProviderKind.allCases) { kind in
                            Text(kind.displayName).tag(kind)
                        }
                    }
                }

                Section("Responses") {
                    Picker("Length", selection: $settings.length) {
                        ForEach(ResponseLength.allCases) { item in
                            Text(item.label).tag(item)
                        }
                    }
                    Picker("Language", selection: $settings.language) {
                        ForEach(ResponseLanguage.allCases) { item in
                            Text(item.label).tag(item)
                        }
                    }
                }

                Section {
                    Toggle("Personality mode", isOn: $settings.personaEnabled)
                    NavigationLink("Teach Twin") {
                        PersonaView()
                    }
                } header: {
                    Text("Personality")
                } footer: {
                    Text("\(persona.entries.count) things taught. Twin writes in your style when personality mode is on.")
                }

                Section {
                    Toggle("Use memories in chat", isOn: $settings.useMemory)
                } header: {
                    Text("Memory")
                } footer: {
                    Text("\(library.memories.count) memories saved. Manage them in the Library tab.")
                }

                ForEach(ProviderKind.allCases.filter { $0.isCloud }) { kind in
                    Section(kind.displayName) {
                        SecureField("API key", text: keyBinding(kind))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        TextField("Model", text: modelBinding(kind))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }

                Section {
                    Button("Export backup") { exportBackup() }
                    Button("Import backup") { showImporter = true }
                } header: {
                    Text("Data")
                } footer: {
                    Text("A backup holds chats, memories, bookmarks, lessons, saved articles, games, sports favorites, weather city and your personality notes. Images and API keys are not included.")
                }

                Section {
                    Text("Everything is stored on this iPhone. Apple On-Device keeps your messages on the phone. With Claude, OpenAI or Gemini, your messages and notes go to that provider using your own key. News, sports and weather requests go to BBC, CBC, Google News, ESPN and Open-Meteo.")
                        .font(.footnote)
                    Button("Remove API keys", role: .destructive) { removeKeys() }
                    Button("Delete all data", role: .destructive) { confirmDelete = true }
                } header: {
                    Text("Privacy")
                }

                Section("About") {
                    Text("Twin \(AppInfo.display)")
                }
            }
            .navigationTitle("Settings")
            .fileExporter(
                isPresented: $showExporter,
                document: exportDocument,
                contentType: .json,
                defaultFilename: "Twin-backup"
            ) { result in
                if case .failure(let error) = result {
                    message = error.localizedDescription
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                switch result {
                case .success(let url):
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer {
                        if scoped { url.stopAccessingSecurityScopedResource() }
                    }
                    if let data = try? Data(contentsOf: url) {
                        pendingImport = data
                        confirmImport = true
                    } else {
                        message = "Could not read that file."
                    }
                case .failure(let error):
                    message = error.localizedDescription
                }
            }
            .confirmationDialog("Replace your current data with this backup?", isPresented: $confirmImport, titleVisibility: .visible) {
                Button("Replace", role: .destructive) { runImport() }
                Button("Cancel", role: .cancel) { pendingImport = nil }
            }
            .confirmationDialog("Delete all chats, memories, lessons, games and notes?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete everything", role: .destructive) { deleteAll() }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Twin", isPresented: messageBinding) {
                Button("OK") {}
            } message: {
                Text(message ?? "")
            }
        }
    }

    private var messageBinding: Binding<Bool> {
        Binding(
            get: { message != nil },
            set: { shown in
                if !shown {
                    message = nil
                    if reloadAfterMessage {
                        reloadAfterMessage = false
                        session.reload()
                    }
                }
            }
        )
    }

    private func exportBackup() {
        if let data = DataTransfer.makeBackup() {
            exportDocument = BackupDocument(data: data)
            showExporter = true
        } else {
            message = "Could not create the backup."
        }
    }

    private func runImport() {
        guard let data = pendingImport else { return }
        pendingImport = nil
        do {
            let count = try DataTransfer.restore(data)
            message = "Restored \(count) data files. Twin will reload now."
            reloadAfterMessage = true
        } catch {
            message = error.localizedDescription
        }
    }

    private func deleteAll() {
        DataTransfer.deleteAll()
        try? FileManager.default.removeItem(at: AttachmentStore.directory)
        message = "All data deleted. Twin will reload now."
        reloadAfterMessage = true
    }

    private func removeKeys() {
        for kind in ProviderKind.allCases where kind.isCloud {
            settings.setApiKey("", for: kind)
        }
        message = "API keys removed."
    }

    private func keyBinding(_ kind: ProviderKind) -> Binding<String> {
        Binding(
            get: { settings.apiKey(for: kind) },
            set: { settings.setApiKey($0, for: kind) }
        )
    }

    private func modelBinding(_ kind: ProviderKind) -> Binding<String> {
        Binding(
            get: { settings.model(for: kind) },
            set: { settings.setModel($0, for: kind) }
        )
    }
}
