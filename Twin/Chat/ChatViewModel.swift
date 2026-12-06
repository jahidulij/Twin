import Foundation
import UIKit


@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = ChatStore.load()
    @Published var input = ""
    @Published var isSending = false
    @Published var isProcessing = false
    @Published var errorText: String?
    @Published var draft = AttachmentDraft()


    func send(provider: any AIProvider, system: String) async {
        let typed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !isSending, !isProcessing, !(typed.isEmpty && draft.isEmpty) else { return }
        let text = typed.isEmpty ? draft.defaultPrompt : typed
        let attachment = draft
        input = ""
        draft = AttachmentDraft()
        do {
            _ = try await ask(text, attachment: attachment, provider: provider, system: system)
        } catch {
            errorText = error.localizedDescription
        }
    }


    func ask(
        _ text: String,
        attachment: AttachmentDraft = AttachmentDraft(),
        provider: any AIProvider,
        system: String
    ) async throws -> String {
        errorText = nil
        let imageText = attachment.imageText
        messages.append(
            ChatMessage(
                role: .user,
                text: text,
                images: attachment.images.isEmpty ? nil : attachment.images,
                imageText: imageText.isEmpty ? nil : imageText,
                docName: attachment.docName,
                docText: attachment.docName == nil ? nil : attachment.docText
            )
        )
        ChatStore.save(messages)
        isSending = true
        defer { isSending = false }
        let reply = try await provider.reply(to: messages, system: system)
        messages.append(ChatMessage(role: .assistant, text: reply))
        ChatStore.save(messages)
        return reply
    }


    func attachImages(_ images: [UIImage]) async {
        let room = max(0, 4 - draft.images.count)
        let batch = Array(images.prefix(room))
        guard !batch.isEmpty else { return }
        isProcessing = true
        defer { isProcessing = false }
        let results = await Task.detached(priority: .userInitiated) { () -> [(String, String)] in
            var found: [(String, String)] = []
            for image in batch {
                guard let name = AttachmentStore.save(image),
                      let saved = AttachmentStore.image(named: name) else { continue }
                found.append((name, ImageAnalyzer.analyze(saved)))
            }
            return found
        }.value
        for (name, analysis) in results {
            draft.images.append(name)
            draft.analysis[name] = analysis
        }
        if results.isEmpty {
            errorText = "Twin could not read that image."
        }
    }


    func attachFile(url: URL) async {
        isProcessing = true
        errorText = nil
        defer { isProcessing = false }
        let scoped = url.startAccessingSecurityScopedResource()
        let outcome = await Task.detached(priority: .userInitiated) { () -> Result<DocumentReader.Output, Error> in
            defer {
                if scoped { url.stopAccessingSecurityScopedResource() }
            }
            return Result { try DocumentReader.read(url: url) }
        }.value
        switch outcome {
        case .success(let output):
            draft.docName = output.name
            draft.docText = output.text
        case .failure(let error):
            errorText = error.localizedDescription
        }
    }


    func removeImage(_ file: String) {
        draft.images.removeAll { $0 == file }
        draft.analysis[file] = nil
        AttachmentStore.delete([file])
    }


    func removeDoc() {
        draft.docName = nil
        draft.docText = ""
    }


    func clear() {
        AttachmentStore.delete(messages.flatMap { $0.images ?? [] })
        AttachmentStore.delete(draft.images)
        draft = AttachmentDraft()
        messages = []
        errorText = nil
        ChatStore.save(messages)
    }
}
