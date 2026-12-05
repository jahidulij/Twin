import SwiftUI


struct LessonView: View {
    let topic: String
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: LessonStore
    @EnvironmentObject var vm: LearnViewModel


    var body: some View {
        let lesson = store.lesson(for: topic)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(topic)
                    .font(.title2.bold())


                if let lesson {
                    Text("\(lesson.readMinutes) min read · \(lesson.date.formatted(date: .abbreviated, time: .omitted))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    block("What happened", icon: "book", text: lesson.what)
                    if !lesson.why.isEmpty {
                        block("Why it matters", icon: "target", text: lesson.why)
                    }
                    if !lesson.fun.isEmpty {
                        block("Fun fact", icon: "sparkles", text: lesson.fun)
                    }
                }


                if vm.generating == topic {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Preparing lesson")
                            .foregroundStyle(.secondary)
                    }
                } else if lesson == nil {
                    Button("Generate lesson") { start() }
                        .buttonStyle(.borderedProminent)
                }


                if let error = vm.error, error.topic == topic {
                    Text(error.message)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationTitle("Lesson")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: lesson?.shareText ?? topic)
                    .disabled(lesson == nil)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    start()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(lesson == nil || vm.generating != nil)
            }
        }
        .onAppear {
            if store.lesson(for: topic) == nil {
                start()
            }
        }
    }


    private func block(_ title: String, icon: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.headline)
            Text(text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }


    private func start() {
        vm.start(
            topic: topic,
            provider: settings.makeProvider(),
            system: SystemPrompt.build(length: .normal, language: settings.language),
            store: store
        )
    }
}
