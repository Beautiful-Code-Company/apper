import Foundation
import CoreGraphics
import CoreImage
import Vision
import NaturalLanguage

/// Something visible in a photo that can give away who or where you are.
struct Finding: Identifiable, Equatable, Sendable {
    enum Kind: String, CaseIterable, Sendable {
        /// ID cards, passports, bank cards, boarding passes and letters. Hidden as a whole.
        case document
        /// People's faces.
        case face
        /// Text that identifies someone: number plates, house numbers, addresses, phone numbers, emails, names, card numbers.
        case sensitiveText
        /// QR codes and barcodes: tickets, parcels.
        case code
        /// All other text, such as a T-shirt, a poster or a product label. Not blurred unless turned on.
        case otherText

        /// Kinds that Smart Blur hides without being asked.
        static let defaultOn: Set<Kind> = [.document, .face, .sensitiveText, .code]
    }

    let id = UUID()
    let kind: Kind
    /// Where it is, as a fraction of the photo (0...1), origin top left.
    let rect: CGRect
}

/// Smart Blur: Apple's on-device AI (Vision and Natural Language) finds what identifies you, and the app blurs it.
/// Runs fully on the iPhone and works without Apple Intelligence (iOS 17, A12 and later).
enum SmartBlur {
    /// Vision works on a smaller copy. Positions are fractions, so they fit any size.
    static let detectionMaxPixels: CGFloat = 1600

    static func detect(in image: CGImage) async -> [Finding] {
        await Task.detached(priority: .userInitiated) { detectNow(in: image) }.value
    }

    static func detectNow(in image: CGImage) -> [Finding] {
        let handler = VNImageRequestHandler(cgImage: image, orientation: .up, options: [:])
        var found: [Finding] = []

        // Each request runs on its own, so one failure does not hide the others.
        let faces = VNDetectFaceRectanglesRequest()
        if (try? handler.perform([faces])) != nil {
            for face in faces.results ?? [] {
                // Faces are drawn a bit larger, so hair and ears are covered too.
                found.append(Finding(kind: .face, rect: topLeft(face.boundingBox).expanded(by: 0.3)))
            }
        }

        // Text: read every line, then decide if it identifies someone.
        var textLines: [(rect: CGRect, sensitive: Bool)] = []
        let text = VNRecognizeTextRequest()
        text.recognitionLevel = .accurate
        text.usesLanguageCorrection = false
        text.minimumTextHeight = 0.008
        if (try? handler.perform([text])) != nil {
            for line in text.results ?? [] {
                guard let best = line.topCandidates(1).first,
                      best.confidence >= 0.3,
                      best.string.filter({ $0.isLetter || $0.isNumber }).count >= 1
                else { continue }
                let rect = topLeft(line.boundingBox)
                let sensitive = TextCheck.isSensitive(best.string)
                textLines.append((rect, sensitive))
                found.append(Finding(kind: sensitive ? .sensitiveText : .otherText, rect: rect.expanded(by: 0.15)))
            }
        }

        let codes = VNDetectBarcodesRequest()
        if (try? handler.perform([codes])) != nil {
            for code in codes.results ?? [] {
                found.append(Finding(kind: .code, rect: topLeft(code.boundingBox).expanded(by: 0.1)))
            }
        }

        // IDs and cards: card-shaped rectangles with text or a face on them, and paper documents with personal text.
        for document in documents(handler: handler, textLines: textLines, faces: found.filter { $0.kind == .face }) {
            // Whatever lies inside the card is covered by the card itself.
            found.removeAll { $0.kind != .document && document.contains(CGPoint(x: $0.rect.midX, y: $0.rect.midY)) }
            found.append(Finding(kind: .document, rect: document.expanded(by: 0.04)))
        }
        return found
    }

    private static func documents(handler: VNImageRequestHandler,
                                  textLines: [(rect: CGRect, sensitive: Bool)],
                                  faces: [Finding]) -> [CGRect] {
        var result: [CGRect] = []

        func linesInside(_ box: CGRect) -> (all: Int, sensitive: Int) {
            let inside = textLines.filter { box.contains(CGPoint(x: $0.rect.midX, y: $0.rect.midY)) }
            return (inside.count, inside.filter(\.sensitive).count)
        }

        // Bank cards, ID cards and driving licences are 85.6 x 54 mm (ratio 0.63). Passports are 0.70.
        let cards = VNDetectRectanglesRequest()
        cards.minimumAspectRatio = 0.5
        cards.maximumAspectRatio = 0.78
        cards.minimumSize = 0.12
        cards.minimumConfidence = 0.7
        cards.quadratureTolerance = 25
        cards.maximumObservations = 4
        if (try? handler.perform([cards])) != nil {
            for card in cards.results ?? [] {
                let box = topLeft(card.boundingBox)
                guard box.width * box.height < 0.9 else { continue }
                let lines = linesInside(box)
                let hasFace = faces.contains { box.contains(CGPoint(x: $0.rect.midX, y: $0.rect.midY)) }
                if lines.all >= 2 || hasFace {
                    result.append(box)
                }
            }
        }

        // Boarding passes, letters and receipts: a sheet of paper with personal text on it.
        let paper = VNDetectDocumentSegmentationRequest()
        if (try? handler.perform([paper])) != nil, let sheet = paper.results?.first, sheet.confidence >= 0.8 {
            let box = topLeft(sheet.boundingBox)
            let lines = linesInside(box)
            let overlapsCard = result.contains { $0.intersects(box) }
            if !overlapsCard, box.width * box.height < 0.85, lines.all >= 3, lines.sensitive >= 1 {
                result.append(box)
            }
        }
        return result
    }

    /// Returns a copy with the given areas blurred so they can't be read or recognised.
    static func apply(_ findings: [Finding], to image: CGImage) -> CGImage {
        guard !findings.isEmpty else { return image }
        let width = image.width
        let height = image.height
        let original = CIImage(cgImage: image)
        let extent = original.extent
        let longest = CGFloat(max(width, height))

        // Large pixel blocks first, then a soft blur on top: unreadable, and calm to look at.
        let hidden = original
            .clampedToExtent()
            .applyingFilter("CIPixellate", parameters: [
                kCIInputScaleKey: max(8, longest / 50),
                kCIInputCenterKey: CIVector(x: 0, y: 0)
            ])
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: max(4, longest / 150)])
            .cropped(to: extent)

        guard let mask = makeMask(findings, width: width, height: height) else { return image }
        let result = hidden.applyingFilter("CIBlendWithMask", parameters: [
            kCIInputBackgroundImageKey: original,
            kCIInputMaskImageKey: CIImage(cgImage: mask)
        ])
        let context = CIContext(options: [.useSoftwareRenderer: false])
        return context.createCGImage(result, from: extent, format: .RGBA8,
                                     colorSpace: image.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!) ?? image
    }

    /// White where the photo is blurred, black elsewhere.
    private static func makeMask(_ findings: [Finding], width: Int, height: Int) -> CGImage? {
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { return nil }
        context.setFillColor(gray: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setFillColor(gray: 1, alpha: 1)
        let w = CGFloat(width)
        let h = CGFloat(height)
        for finding in findings {
            let r = finding.rect
            // CoreGraphics counts from the bottom; findings count from the top.
            let box = CGRect(x: r.minX * w, y: (1 - r.maxY) * h, width: r.width * w, height: r.height * h)
            if finding.kind == .face {
                context.fillEllipse(in: box)
            } else {
                let radius = min(box.width, box.height) * (finding.kind == .document ? 0.06 : 0.2)
                context.addPath(CGPath(roundedRect: box, cornerWidth: radius, cornerHeight: radius, transform: nil))
                context.fillPath()
            }
        }
        return context.makeImage()
    }

    /// Vision counts from the bottom left. The app counts from the top left, like SwiftUI.
    private static func topLeft(_ box: CGRect) -> CGRect {
        CGRect(x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height)
    }
}

/// Decides if a line of text identifies a person or a place. All on the iPhone.
enum TextCheck {
    private static let detector = try? NSDataDetector(
        types: NSTextCheckingResult.CheckingType.phoneNumber.rawValue
            | NSTextCheckingResult.CheckingType.address.rawValue
            | NSTextCheckingResult.CheckingType.link.rawValue
    )

    /// Street words in common languages. Together with a number they make an address.
    private static let streetWords = [
        "street", "st.", "road", "rd.", "avenue", "ave", "lane", "drive", "way", "court", "place",
        "gate", "gata", "gaten", "vei", "veien", "vegen", "allé", "plass", "gatan", "vägen", "vej", "vejen",
        "straße", "strasse", "str.", "weg", "platz", "rue", "avenida", "calle", "via", "straat", "laan"
    ]

    static func isSensitive(_ raw: String) -> Bool {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return false }
        let compact = text.filter { !$0.isWhitespace && $0 != "-" && $0 != "." }
        let digits = compact.filter(\.isNumber)

        // Email addresses.
        if text.contains("@") { return true }

        // Card and account numbers: 12 to 19 digits.
        if (12...19).contains(digits.count), Double(digits.count) / Double(max(1, compact.count)) > 0.8 { return true }

        // Number plates: 4 to 9 letters and digits, mixed, in capitals. "EL 12345", "AB12 CDE".
        if (4...9).contains(compact.count),
           compact.allSatisfy({ $0.isLetter || $0.isNumber }),
           compact.contains(where: \.isLetter), compact.contains(where: \.isNumber),
           compact == compact.uppercased() {
            return true
        }

        // House numbers and postcodes on their own: "12", "12B", "0150".
        if compact.count <= 6, compact.range(of: #"^\d{1,5}[A-Za-z]?$"#, options: .regularExpression) != nil {
            return true
        }

        // Street names with a number.
        let lower = text.lowercased()
        if !digits.isEmpty, streetWords.contains(where: { lower.contains($0) }) { return true }

        // Phone numbers, addresses and links.
        if let detector, detector.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil {
            return true
        }

        // People's names, as on a parcel or an envelope.
        let tagger = NLTagger(tagSchemes: [.nameType])
        tagger.string = text
        var hasName = false
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .nameType,
                             options: [.omitPunctuation, .omitWhitespace, .joinNames]) { tag, _ in
            if tag == .personalName { hasName = true }
            return !hasName
        }
        return hasName
    }
}

private extension CGRect {
    /// Grows the rectangle by a fraction of its size on every side, kept inside 0...1.
    func expanded(by fraction: CGFloat) -> CGRect {
        let grown = insetBy(dx: -width * fraction / 2, dy: -height * fraction / 2)
        return grown.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
    }
}
