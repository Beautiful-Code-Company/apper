import AVFoundation
import UIKit

/// Draws a placeholder dance clip on the iPhone: the scene colour, and each pet as a round
/// portrait that bounces and sways on the song's beat. Used until the AI server is live,
/// and for the Inspiration previews in test mode.
enum PlaceholderRenderer {
    static func render(recipe: Recipe, photos: [String: UIImage], seconds: Double,
                       progress: @escaping @Sendable (Double) -> Void = { _ in }) async throws -> URL {
        let fps: Int32 = 24
        let full = recipe.format.size
        let size = CGSize(width: (full.width / 1.5).rounded(), height: (full.height / 1.5).rounded())
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("clip-\(UUID().uuidString).mp4")

        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(size.width),
            AVVideoHeightKey: Int(size.height),
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Int(size.width),
            kCVPixelBufferHeightKey as String: Int(size.height),
        ])
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let portraits = recipe.crew.map { pet in portrait(for: pet, photo: photos[pet.id], diameter: size.width * 0.36) }
        let background = UIColor(hex: recipe.scene.tint)
        let beat = 60.0 / Double(recipe.song.bpm)
        let total = Int(seconds * Double(fps))

        for frame in 0..<total {
            while !input.isReadyForMoreMediaData { try await Task.sleep(nanoseconds: 2_000_000) }
            guard let pool = adaptor.pixelBufferPool else { break }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer else { continue }
            let t = Double(frame) / Double(fps)
            draw(into: buffer, size: size, time: t, beat: beat, background: background,
                 portraits: portraits, moveID: recipe.moveID)
            adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: fps))
            if frame % 12 == 0 { progress(Double(frame) / Double(total)) }
        }
        input.markAsFinished()
        await writer.finishWriting()
        if writer.status != .completed { throw writer.error ?? VideoError.server("Could not make the video.") }
        progress(1)
        return url
    }

    private static func draw(into buffer: CVPixelBuffer, size: CGSize, time t: Double, beat: Double,
                             background: UIColor, portraits: [UIImage], moveID: String) {
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let ctx = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return }
        ctx.translateBy(x: 0, y: size.height)
        ctx.scaleBy(x: 1, y: -1)
        UIGraphicsPushContext(ctx)
        defer { UIGraphicsPopContext() }

        background.setFill()
        ctx.fill(CGRect(origin: .zero, size: size))

        // Floor line.
        UIColor.black.withAlphaComponent(0.08).setFill()
        ctx.fill(CGRect(x: 0, y: size.height * 0.72, width: size.width, height: size.height * 0.28))

        let phase = t / beat * .pi
        let count = max(1, portraits.count)
        let d = portraits.first?.size.width ?? size.width * 0.36
        let spacing = size.width / CGFloat(count + 1)
        for (i, image) in portraits.enumerated() {
            let offset = Double(i) * 0.6
            let bounce = abs(sin(phase + offset)) * Double(d) * 0.35
            let sway: Double
            switch moveID {
            case "shuffle", "moonwalk", "conga": sway = sin((phase + offset) / 2) * Double(d) * 0.35
            case "dig": sway = 0
            default: sway = sin((phase + offset) / 2) * Double(d) * 0.12
            }
            let angle = moveID == "dig" ? sin(phase * 2 + offset) * 0.35 : sin(phase + offset) * 0.18
            let cx = spacing * CGFloat(i + 1) + CGFloat(sway)
            let cy = size.height * 0.62 - CGFloat(bounce)

            // Shadow on the floor.
            UIColor.black.withAlphaComponent(0.12).setFill()
            let shadowW = d * (0.7 - CGFloat(bounce) / d * 0.3)
            ctx.fillEllipse(in: CGRect(x: cx - shadowW / 2, y: size.height * 0.62 + d * 0.48, width: shadowW, height: d * 0.1))

            ctx.saveGState()
            ctx.translateBy(x: cx, y: cy)
            ctx.rotate(by: CGFloat(angle))
            image.draw(in: CGRect(x: -d / 2, y: -d / 2, width: d, height: d))
            ctx.restoreGState()
        }
    }

    /// A round portrait: the user's photo, or the character's colour with a cat or dog symbol.
    static func portrait(for pet: Pet, photo: UIImage?, diameter: CGFloat) -> UIImage {
        let rect = CGRect(x: 0, y: 0, width: diameter, height: diameter)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: rect.size, format: format).image { ctx in
            let circle = UIBezierPath(ovalIn: rect.insetBy(dx: 4, dy: 4))
            circle.addClip()
            if let photo {
                let s = max(diameter / photo.size.width, diameter / photo.size.height)
                let w = photo.size.width * s, h = photo.size.height * s
                photo.draw(in: CGRect(x: (diameter - w) / 2, y: (diameter - h) / 2, width: w, height: h))
            } else {
                UIColor(hex: pet.tint).setFill()
                ctx.fill(rect)
                let isDark = pet.tint < 0x808080
                let config = UIImage.SymbolConfiguration(pointSize: diameter * 0.45, weight: .regular)
                if let symbol = UIImage(systemName: pet.species.symbol + ".fill", withConfiguration: config) ?? UIImage(systemName: pet.species.symbol, withConfiguration: config) {
                    let tinted = symbol.withTintColor(isDark ? .white : UIColor(white: 0.1, alpha: 1), renderingMode: .alwaysOriginal)
                    let s = tinted.size
                    tinted.draw(in: CGRect(x: (diameter - s.width) / 2, y: (diameter - s.height) / 2, width: s.width, height: s.height))
                }
            }
            UIColor.white.setStroke()
            circle.lineWidth = 8
            circle.stroke()
        }
    }
}
