import SwiftUI


struct LearnView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var store: LessonStore
    @State private var path: [String] = []
    @State private var custom = ""


    var body: some View {
        let today = LearningCatalog.topicOfDay()
        NavigationStack(path: $path) {
            List {
                Section {
                    NavigationLink(value: today) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Today's lesson")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(today)
                                    .font(.headline)
                            }
                            Spacer(minLength: 0)
                            if store.lesson(for: today) != nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                    Label("\(store.streak()) day streak", systemImage: "flame")
                        .foregroundStyle(.secondary)
                }


                Section("Your topic") {
                    TextField("Any topic", text: $custom)
                        .submitLabel(.go)
                        .onSubmit { startCustom() }
                    Button("Teach me") { startCustom() }
                        .disabled(custom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }


                if !store.lessons.isEmpty {
                    Section("Saved lessons") {
                        ForEach(store.lessons) { lesson in
                            NavigationLink(value: lesson.topic) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lesson.topic)
                                    Text(lesson.date.formatted(date: .abbreviated, time: .omitted))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    store.delete(lesson.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }


                Section("Browse") {
                    ForEach(LearningCatalog.categories) { category in
                        DisclosureGroup {
                            ForEach(category.topics, id: \.self) { topic in
                                NavigationLink(value: topic) {
                                    HStack {
                                        Text(topic)
                                        Spacer(minLength: 0)
                                        if store.lesson(for: topic) != nil {
                                            Image(systemName: "checkmark")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        } label: {
                            Label(category.name, systemImage: category.icon)
                        }
                    }
                }
            }
            .navigationTitle("Learn")
            .navigationDestination(for: String.self) { topic in
                LessonView(topic: topic)
            }
            .onAppear { consumePending() }
            .onChange(of: router.pendingTopic) { _, _ in consumePending() }
        }
    }


    private func startCustom() {
        let topic = custom.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !topic.isEmpty else { return }
        custom = ""
        path.append(topic)
    }


    private func consumePending() {
        guard let topic = router.pendingTopic else { return }
        router.pendingTopic = nil
        path = [topic]
    }
}
