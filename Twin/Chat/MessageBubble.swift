import SwiftUI
import UIKit


struct MessageBubble: View {
    @EnvironmentObject var library: LibraryStore
    let message: ChatMessage


    var body: some View {
        let isUser = message.role == .user
        let saved = library.isSaved(message.text)
        HStack(alignment: .bottom, spacing: 4) {
            if isUser { Spacer(minLength: 48) }
            if isUser && saved { marker }
            VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                if let files = message.images, !files.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(files, id: \.self) { file in
                            AttachmentThumb(file: file, size: files.count == 1 ? 180 : 100)
                        }
                    }
                }
                if let name = message.docName {
                    Label(name, systemImage: "doc.text")
                        .font(.footnote)
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(.tertiarySystemFill), in: Capsule())
                }
                Text(message.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .foregroundStyle(isUser ? Color.white : Color.primary)
                    .background(isUser ? Color.accentColor : Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .contextMenu {
                        Button {
                            UIPasteboard.general.string = message.text
                        } label: {
                            Label("Copy", systemImage: "doc.on.doc")
                        }
                        ShareLink(item: message.text)
                        Button {
                            library.toggleSaved(text: message.text, isPrompt: isUser)
                            haptic()
                        } label: {
                            Label(saved ? "Remove Bookmark" : "Bookmark",
                                  systemImage: saved ? "bookmark.slash" : "bookmark")
                        }
                        Button {
                            library.addMemory(kind: .note, text: message.text)
                            haptic()
                        } label: {
                            Label("Remember", systemImage: "brain")
                        }
                    }
            }
            if !isUser && saved { marker }
            if !isUser { Spacer(minLength: 48) }
        }
    }


    private var marker: some View {
        Image(systemName: "bookmark.fill")
            .font(.caption)
            .foregroundStyle(.secondary)
    }


    private func haptic() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
