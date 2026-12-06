import Foundation
import PDFKit
import UIKit


enum DocumentReader {
    struct Output {
        let name: String
        let text: String
    }


    enum ReadError: LocalizedError {
        case tooLarge
        case unreadable
        case empty


        var errorDescription: String? {
            switch self {
            case .tooLarge: return "That file is larger than 25 MB."
            case .unreadable: return "Twin could not read that file."
            case .empty: return "No readable text was found in that file."
            }
        }
    }


    static let maxChars = 30000
    static let maxBytes = 25_000_000


    static func truncate(_ text: String) -> String {
        guard text.count > maxChars else { return text }
        return String(text.prefix(maxChars)) + "\n[Truncated]"
    }


    static func read(url: URL) throws -> Output {
        let data = try Data(contentsOf: url)
        guard data.count <= maxBytes else { throw ReadError.tooLarge }


        let text: String
        if url.pathExtension.lowercased() == "pdf" {
            guard let document = PDFDocument(data: data) else { throw ReadError.unreadable }
            text = extract(document)
        } else if let decoded = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) {
            text = decoded
        } else {
            throw ReadError.unreadable
        }


        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { throw ReadError.empty }
        return Output(name: url.lastPathComponent, text: truncate(clean))
    }


    private static func extract(_ document: PDFDocument) -> String {
        var output = ""
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            if let pageText = page.string {
                output += pageText + "\n"
            }
            if output.count > maxChars { break }
        }
        if output.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20 {
            return output
        }


        var scanned = ""
        for index in 0..<min(document.pageCount, 5) {
            guard let page = document.page(at: index) else { continue }
            let box = page.bounds(for: .mediaBox)
            let longest = max(box.width, box.height)
            guard longest > 0 else { continue }
            let scale = 1600 / longest
            let size = CGSize(width: box.width * scale, height: box.height * scale)
            let image = page.thumbnail(of: size, for: .mediaBox)
            scanned += ImageAnalyzer.recognizeText(image) + "\n"
        }
        return scanned
    }
}
