import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import UIKit


struct ChatView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var vm: ChatViewModel


    @State private var showPhotos = false
    @State private var showCamera = false
    @State private var showFiles = false
    @State private var photoItems: [PhotosPickerItem] = []
    @FocusState private var inputFocused: Bool


    private var canSend: Bool {
        let typed = vm.input.trimmingCharacters(in: .whitespacesAndNewlines)
        return !vm.isSending && !vm.isProcessing && !(typed.isEmpty && vm.draft.isEmpty)
    }


    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(vm.messages) { message in
                                MessageBubble(message: message)
                                    .id(message.id)
                            }
                            if vm.isSending {
                                ProgressView()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 8)
                            }
                        }
                        .padding()
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: vm.messages.count) { _, _ in
                        if let last = vm.messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                    .onAppear { focus(proxy) }
                    .onChange(of: router.focusMessage) { _, _ in focus(proxy) }
                }


                if let error = vm.errorText {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                        .padding(.vertical, 6)
                }


                draftStrip
                inputBar
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { image in
                    Task { await vm.attachImages([image]) }
                }
                .ignoresSafeArea()
            }
            .photosPicker(isPresented: $showPhotos, selection: $photoItems, maxSelectionCount: 4, matching: .images)
            .onChange(of: photoItems) { _, items in
                guard !items.isEmpty else { return }
                let picked = items
                photoItems = []
                Task {
                    var images: [UIImage] = []
                    for item in picked {
                        if let data = try? await item.loadTransferable(type: Data.self),
                           let image = UIImage(data: data) {
                            images.append(image)
                        }
                    }
                    await vm.attachImages(images)
                }
            }
            .navigationTitle(settings.provider.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        inputFocused = false
                        router.tab = .home
                    } label: {
                        Label("Back", systemImage: "chevron.left")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        inputFocused = false
                        router.showVoice = true
                    } label: {
                        Image(systemName: "waveform")
                    }
                    Button {
                        vm.clear()
                    } label: {
                        Image(systemName: "trash")
                    }
                    .disabled(vm.messages.isEmpty)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { inputFocused = false }
                }
            }
            .onAppear { consumePending() }
            .onChange(of: router.pending) { _, _ in consumePending() }
        }
        .fileImporter(
            isPresented: $showFiles,
            allowedContentTypes: [.pdf, .plainText, .json, .commaSeparatedText],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    Task { await vm.attachFile(url: url) }
                }
            case .failure(let error):
                vm.errorText = error.localizedDescription
            }
        }
    }


    @ViewBuilder
    private var draftStrip: some View {
        if vm.isProcessing || !vm.draft.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(vm.draft.images, id: \.self) { file in
                            ZStack(alignment: .topTrailing) {
                                AttachmentThumb(file: file, size: 64)
                                Button {
                                    vm.removeImage(file)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .symbolRenderingMode(.palette)
                                        .foregroundStyle(.white, .black.opacity(0.6))
                                }
                                .offset(x: 6, y: -6)
                            }
                        }
                        if let name = vm.draft.docName {
                            HStack(spacing: 6) {
                                Image(systemName: "doc.text")
                                Text(name)
                                    .lineLimit(1)
                                    .frame(maxWidth: 160)
                                Button {
                                    vm.removeDoc()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .font(.footnote)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(Color(.tertiarySystemFill), in: Capsule())
                        }
                        if vm.isProcessing {
                            ProgressView()
                        }
                    }
                    .padding(.top, 8)
                    .padding(.trailing, 8)
                }
                if settings.provider == .apple && !vm.draft.images.isEmpty {
                    Text("The on-device model reads text and labels from images. For full image understanding, switch to Claude, OpenAI or Gemini in Settings.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)
        }
    }


    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Menu {
                Button {
                    showPhotos = true
                } label: {
                    Label("Photo Library", systemImage: "photo")
                }
                Button {
                    showCamera = true
                } label: {
                    Label("Take Photo", systemImage: "camera")
                }
                .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
                Button {
                    showFiles = true
                } label: {
                    Label("File or PDF", systemImage: "doc")
                }
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(.secondary)
            }


            TextField("Message", text: $vm.input, axis: .vertical)
                .focused($inputFocused)
                .lineLimit(1...5)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))


            Button {
                send()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 34))
            }
            .disabled(!canSend)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }


    private func focus(_ proxy: ScrollViewProxy) {
        guard router.focusMessage != nil else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            guard let id = router.focusMessage else { return }
            withAnimation { proxy.scrollTo(id, anchor: .center) }
            router.focusMessage = nil
        }
    }


    private func consumePending() {
        guard let pending = router.pending else { return }
        router.pending = nil
        vm.input = pending.text
        if pending.autoSend { send() }
    }


    private func send() {
        inputFocused = false
        let provider = settings.makeProvider()
        let system = settings.systemPrompt(memory: library.memoryContext())
        Task { await vm.send(provider: provider, system: system) }
    }
}
