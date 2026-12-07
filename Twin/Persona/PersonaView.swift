import SwiftUI

struct PersonaView: View {
    @EnvironmentObject var persona: PersonaStore
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var chat: ChatViewModel
    @State private var editing: PersonaKind?

    var body: some View {
        List {
            Section {
                Toggle("Personality mode", isOn: $settings.personaEnabled)
            } footer: {
                Text("When on, Twin adds your style notes to every prompt so drafts and answers sound like you. This is not model training. Your notes are sent to the selected provider along with your messages.")
            }

            Section("What Twin has learned") {
                if persona.profile.messageCount < 5 {
                    Text("Send at least 5 messages in Chat, or add writing samples below, and Twin will learn your style.")
                        .foregroundStyle(.secondary)
                } else {
                    Text(StyleAnalyzer.describe(persona.profile))
                    Text("Based on \(persona.profile.messageCount) of your messages and samples.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Button("Refresh from chats") {
                    persona.learn(from: chat.messages)
                }
            }

            ForEach(PersonaKind.allCases) { kind in
                Section {
                    ForEach(persona.entries(kind)) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            if !entry.title.isEmpty {
                                Text(entry.title)
                                    .font(.subheadline.weight(.semibold))
                            }
                            Text(entry.text)
                                .lineLimit(4)
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                persona.delete(entry.id)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                    Button("Add \(kind.label.lowercased())") { editing = kind }
                } header: {
                    Text(kind.plural)
                } footer: {
                    Text(kind.hint)
                }
            }
        }
        .navigationTitle("Teach Twin")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { kind in
            PersonaEditor(kind: kind)
        }
        .onAppear { persona.learn(from: chat.messages) }
    }
}

struct PersonaEditor: View {
    let kind: PersonaKind
    @EnvironmentObject var persona: PersonaStore
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var text = ""

    var body: some View {
        NavigationStack {
            Form {
                if kind == .answer {
                    Section("Question") {
                        TextField("What people ask you", text: $title)
                    }
                }
                Section(kind == .answer ? "Your answer" : "Text") {
                    TextEditor(text: $text)
                        .frame(minHeight: 160)
                }
            }
            .navigationTitle(kind.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        persona.add(kind: kind, title: title, text: text)
                        persona.learn(from: [])
                        dismiss()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
