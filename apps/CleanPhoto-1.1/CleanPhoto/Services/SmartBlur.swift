import Foundation
import CoreGraphics
import CoreImage
import Vision

/// Something visible in a photo that can give away who or where you are.
struct Finding: Identifiable, Equatable, Sendable {
    enum Kind: String, CaseIterable, Sendable {
        /// People's faces.
        case face
        /// Text: number plates, house numbers, street signs, names on mail, screens.
        case text
        /// QR codes and barcodes: tickets, boarding passes, parcels.
        case code
    }

    let id = UUID()
    let kind: Kind
    /// Where it is, as a fraction of the photo (0...1), origin top left.
    let rect: CGRect
}

/// Smart Blur: Apple's on-device AI (Vision) finds faces, text and codes, and the app blurs them.
/// Runs fully on the iPhone, works without Apple Intelligence (iOS 17, A12 and later).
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

        let text = VNRecognizeTextRequest()
        text.recognitionLevel = .accurate
        text.usesLanguageCorrection = false
        text.minimumTextHeight = 0.008
        if (try? handler.perform([text])) != nil {
            for line in text.results ?? [] {
                guard let best = line.topCandidates(1).first,
                      best.confidence >= 0.3,
                      best.string.filter({ $0.isLetter || $0.isNumber }).count >= 2
                else { continue }
                found.append(Finding(kind: .text, rect: topLeft(line.boundingBox).expanded(by: 0.15)))
            }
        }

        let codes = VNDetectBarcodesRequest()
        if (try? handler.perform([codes])) != nil {
            for code in codes.results ?? [] {
                found.append(Finding(kind: .code, rect: topLeft(code.boundingBox).expanded(by: 0.1)))
            }
        }
        return found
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
                let radius = min(box.width, box.height) * 0.2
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

private extension CGRect {
    /// Grows the rectangle by a fraction of its size on every side, kept inside 0...1.
    func expanded(by fraction: CGFloat) -> CGRect {
        let grown = insetBy(dx: -width * fraction / 2, dy: -height * fraction / 2)
        return grown.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
    }
}
