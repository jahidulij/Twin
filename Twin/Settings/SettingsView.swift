import SwiftUI


struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var library: LibraryStore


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


                Section("About") {
                    Text("Twin \(AppInfo.display)")
                }
            }
            .navigationTitle("Settings")
        }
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
