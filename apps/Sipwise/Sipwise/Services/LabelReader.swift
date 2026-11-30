import Foundation
import UIKit
import Vision

/// Reads a wine label on the iPhone: the text with Apple's text recognition, and any barcode.
/// Nothing leaves the phone here.
enum LabelReader {
    struct Result {
        var lines: [String]
        var barcode: String?
    }

    static func read(_ image: UIImage) async -> Result {
        let scaled = image.scaledForReading()
        guard let cg = scaled.cgImage else { return Result(lines: [], barcode: nil) }
        let orientation = CGImagePropertyOrientation(scaled.imageOrientation)
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let text = VNRecognizeTextRequest()
                text.recognitionLevel = .accurate
                text.usesLanguageCorrection = false
                text.recognitionLanguages = ["en-US", "fr-FR", "it-IT", "es-ES", "de-DE", "pt-BR"]
                let codes = VNDetectBarcodesRequest()
                let handler = VNImageRequestHandler(cgImage: cg, orientation: orientation)
                try? handler.perform([text, codes])
                let observations = (text.results ?? []).sorted {
                    // Biggest text first: the name is usually the largest print on a label.
                    $0.boundingBox.height > $1.boundingBox.height
                }
                let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                let barcode = codes.results?.first?.payloadStringValue
                continuation.resume(returning: Result(lines: lines, barcode: barcode))
            }
        }
    }
}

private extension UIImage {
    /// At most 2000 px on the longest side, which is plenty for text and keeps memory low.
    func scaledForReading() -> UIImage {
        let maxSide: CGFloat = 2000
        let longest = max(size.width, size.height) * scale
        guard longest > maxSide else { return self }
        let factor = maxSide / longest
        let newSize = CGSize(width: size.width * scale * factor, height: size.height * scale * factor)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

extension CGImagePropertyOrientation {
    init(_ o: UIImage.Orientation) {
        switch o {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
