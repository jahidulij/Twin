import Foundation
import UIKit


struct AttachmentDraft: Equatable {
    var images: [String] = []
    var analysis: [String: String] = [:]
    var docName: String?
    var docText = ""


    var isEmpty: Bool {
        images.isEmpty && docName == nil
    }


    var imageText: String {
        var blocks: [String] = []
        for (offset, file) in images.enumerated() {
            if let text = analysis[file], !text.isEmpty {
                blocks.append("Image \(offset + 1):\n\(text)")
            }
        }
        return blocks.joined(separator: "\n\n")
    }


    var defaultPrompt: String {
        docName != nil ? "Summarize this document briefly." : "Describe this image. Read any text in it."
    }
}


enum AttachmentStore {
    private static let cache = NSCache<NSString, UIImage>()


    static var directory: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("attachments", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }


    static func url(_ name: String) -> URL {
        directory.appendingPathComponent(name)
    }


    static func downscaled(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let pixels = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let longest = max(pixels.width, pixels.height)
        guard longest > 0 else { return image }
        let ratio = min(1, maxSide / longest)
        let target = CGSize(
            width: max(1, (pixels.width * ratio).rounded()),
            height: max(1, (pixels.height * ratio).rounded())
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let rect = CGRect(origin: .zero, size: target)
        return UIGraphicsImageRenderer(size: target, format: format).image { context in
            UIColor.white.setFill()
            context.fill(rect)
            image.draw(in: rect)
        }
    }


    static func save(_ image: UIImage, maxSide: CGFloat = 1568) -> String? {
        let scaled = downscaled(image, maxSide: maxSide)
        guard let data = scaled.jpegData(compressionQuality: 0.8) else { return nil }
        let name = UUID().uuidString + ".jpg"
        do {
            try data.write(to: url(name), options: .atomic)
        } catch {
            return nil
        }
        cache.setObject(scaled, forKey: name as NSString)
        return name
    }


    static func image(named name: String) -> UIImage? {
        if let cached = cache.object(forKey: name as NSString) { return cached }
        guard let image = UIImage(contentsOfFile: url(name).path) else { return nil }
        cache.setObject(image, forKey: name as NSString)
        return image
    }


    static func data(_ name: String) -> Data? {
        try? Data(contentsOf: url(name))
    }


    static func delete(_ names: [String]) {
        for name in names {
            try? FileManager.default.removeItem(at: url(name))
            cache.removeObject(forKey: name as NSString)
        }
    }
}


enum VisionPayload {
    static let window = 6


    /// Base64 JPEGs for a message, or an empty list when it has none or is too old to resend.
    static func images(for message: ChatMessage, index: Int, total: Int) -> [String] {
        guard index >= total - window, let files = message.images else { return [] }
        return files.compactMap { AttachmentStore.data($0)?.base64EncodedString() }
    }
}
