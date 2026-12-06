import UIKit
import Vision


enum ImageAnalyzer {
    static func recognizeText(_ image: UIImage) -> String {
        guard let cgImage = image.cgImage else { return "" }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([request])
        let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        return lines.joined(separator: "\n")
    }


    static func analyze(_ image: UIImage) -> String {
        guard let cgImage = image.cgImage else { return "" }
        let textRequest = VNRecognizeTextRequest()
        textRequest.recognitionLevel = .accurate
        textRequest.usesLanguageCorrection = true
        textRequest.automaticallyDetectsLanguage = true
        let classifyRequest = VNClassifyImageRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([textRequest, classifyRequest])


        let lines = (textRequest.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        let labels = (classifyRequest.results ?? [])
            .filter { $0.confidence > 0.35 }
            .prefix(5)
            .map { $0.identifier.replacingOccurrences(of: "_", with: " ") }


        var parts: [String] = []
        if !labels.isEmpty {
            parts.append("Scene labels: " + labels.joined(separator: ", "))
        }
        if !lines.isEmpty {
            parts.append("Text in image:\n" + String(lines.joined(separator: "\n").prefix(6000)))
        }
        if parts.isEmpty {
            parts.append("No text or recognizable objects were found.")
        }
        return parts.joined(separator: "\n")
    }
}
