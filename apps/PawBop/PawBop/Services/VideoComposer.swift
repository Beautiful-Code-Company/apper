import AVFoundation
import ImageIO
import Photos
import UIKit
import UniformTypeIdentifiers

/// Edits that are applied on the iPhone, with no AI cost.
struct EditSettings: Codable, Hashable {
    var songID: String
    var trimStart: Double = 0
    var trimEnd: Double = AppConfig.clipSeconds
    var loops: Int = 1
    var speed: Double = 1
    var caption: String = ""
    var captionAtTop = false
    var beatSnap = true
    var format: VideoFormat
    var watermark = true
}

/// Puts the song on the silent clip, applies the edits, and writes the final video.
enum VideoComposer {
    static func export(clip: URL, edits: EditSettings, sign: String?, to output: URL) async throws {
        let asset = AVURLAsset(url: clip)
        guard let sourceVideo = try await asset.loadTracks(withMediaType: .video).first else {
            throw VideoError.server("The clip has no video.")
        }
        let clipDuration = try await asset.load(.duration).seconds
        let naturalSize = try await sourceVideo.load(.naturalSize)

        let start = max(0, min(edits.trimStart, clipDuration - 0.5))
        let end = max(start + 0.5, min(edits.trimEnd, clipDuration))
        let piece = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: 600),
                                end: CMTime(seconds: end, preferredTimescale: 600))

        let composition = AVMutableComposition()
        guard let videoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else {
            throw VideoError.server("Could not edit the video.")
        }
        var cursor = CMTime.zero
        for _ in 0..<max(1, edits.loops) {
            try videoTrack.insertTimeRange(piece, of: sourceVideo, at: cursor)
            cursor = cursor + piece.duration
        }
        if edits.speed != 1 {
            let scaled = CMTimeMultiplyByFloat64(cursor, multiplier: 1 / edits.speed)
            videoTrack.scaleTimeRange(CMTimeRange(start: .zero, duration: cursor), toDuration: scaled)
            cursor = scaled
        }
        let total = cursor

        // Song: start on the first beat (skip the count-in) and loop it to fill the video.
        let song = Song.find(edits.songID)
        if let songURL = song.url {
            let songAsset = AVURLAsset(url: songURL)
            if let songTrack = try await songAsset.loadTracks(withMediaType: .audio).first,
               let audioTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
                let songDuration = try await songAsset.load(.duration)
                // The songs start on the first beat, so "beat snap" starts the video there too.
                // Without it the song starts half a beat later, which some people prefer.
                let offset = edits.beatSnap ? CMTime.zero : CMTime(seconds: 30.0 / Double(song.bpm), preferredTimescale: 600)
                var at = CMTime.zero
                while at < total {
                    let remaining = total - at
                    let available = songDuration - offset
                    let length = CMTimeMinimum(remaining, available)
                    try audioTrack.insertTimeRange(CMTimeRange(start: offset, duration: length), of: songTrack, at: at)
                    at = at + length
                }
            }
        }

        // Frame: fill the chosen format, cropping the middle.
        let render = edits.format.size
        let scale = max(render.width / naturalSize.width, render.height / naturalSize.height)
        let scaledW = naturalSize.width * scale, scaledH = naturalSize.height * scale
        let transform = CGAffineTransform(scaleX: scale, y: scale)
            .concatenating(CGAffineTransform(translationX: (render.width - scaledW) / 2, y: (render.height - scaledH) / 2))
        let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: videoTrack)
        layerInstruction.setTransform(transform, at: .zero)
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: total)
        instruction.layerInstructions = [layerInstruction]

        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = render
        videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
        videoComposition.instructions = [instruction]

        // Text on top: the sign, the caption and the small PawBop mark.
        let parent = CALayer()
        parent.frame = CGRect(origin: .zero, size: render)
        let videoLayer = CALayer()
        videoLayer.frame = parent.frame
        parent.addSublayer(videoLayer)
        // Core Animation's origin is bottom left here.
        if let sign, !sign.isEmpty {
            parent.addSublayer(textLayer(sign, in: render, fontSize: render.width * 0.075, weight: .heavy,
                                         y: render.height * 0.80, plate: true))
        }
        let caption = edits.caption.trimmingCharacters(in: .whitespacesAndNewlines)
        if !caption.isEmpty {
            let y = edits.captionAtTop ? render.height * (sign == nil ? 0.84 : 0.70) : render.height * 0.08
            parent.addSublayer(textLayer(caption, in: render, fontSize: render.width * 0.055, weight: .semibold,
                                         y: y, plate: true))
        }
        if edits.watermark {
            let mark = textLayer("PawBop", in: render, fontSize: render.width * 0.03, weight: .semibold,
                                 y: render.height * 0.02, plate: false, alignRight: true)
            mark.opacity = 0.8
            parent.addSublayer(mark)
        }
        videoComposition.animationTool = AVVideoCompositionCoreAnimationTool(postProcessingAsVideoLayer: videoLayer, in: parent)

        try? FileManager.default.removeItem(at: output)
        guard let session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
            throw VideoError.server("Could not export the video.")
        }
        session.outputURL = output
        session.outputFileType = .mp4
        session.videoComposition = videoComposition
        session.shouldOptimizeForNetworkUse = true
        await session.export()
        if session.status != .completed {
            throw session.error ?? VideoError.server("Could not export the video.")
        }
    }

    private static func textLayer(_ text: String, in render: CGSize, fontSize: CGFloat, weight: UIFont.Weight,
                                  y: CGFloat, plate: Bool, alignRight: Bool = false) -> CALayer {
        let font = UIFont.systemFont(ofSize: fontSize, weight: weight)
        let attributed = NSAttributedString(string: text, attributes: [
            .font: font, .foregroundColor: UIColor.white,
        ])
        let maxWidth = render.width * 0.86
        let bounds = attributed.boundingRect(with: CGSize(width: maxWidth, height: .greatestFiniteMagnitude),
                                             options: [.usesLineFragmentOrigin], context: nil).integral
        let padX = plate ? fontSize * 0.6 : 0, padY = plate ? fontSize * 0.35 : 0
        let w = bounds.width + padX * 2, h = bounds.height + padY * 2
        let x = alignRight ? render.width - w - render.width * 0.04 : (render.width - w) / 2

        let container = CALayer()
        container.frame = CGRect(x: x, y: y, width: w, height: h)
        if plate {
            container.backgroundColor = UIColor.black.withAlphaComponent(0.45).cgColor
            container.cornerRadius = h * 0.3
            container.cornerCurve = .continuous
        }
        let layer = CATextLayer()
        layer.string = attributed
        layer.alignmentMode = .center
        layer.isWrapped = true
        layer.contentsScale = 2
        layer.frame = CGRect(x: padX, y: padY, width: bounds.width, height: bounds.height)
        container.addSublayer(layer)
        return container
    }

    // MARK: - GIF

    /// A silent looping GIF, 480 px wide, 12 frames a second.
    static func exportGIF(from video: URL, to output: URL) async throws {
        let asset = AVURLAsset(url: video)
        let duration = try await asset.load(.duration).seconds
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 480, height: 480 * 2)
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = CMTime(value: 1, timescale: 24)

        let fps = 12.0
        let count = max(1, Int(min(duration, 12) * fps))
        try? FileManager.default.removeItem(at: output)
        guard let destination = CGImageDestinationCreateWithURL(output as CFURL, UTType.gif.identifier as CFString, count, nil) else {
            throw VideoError.server("Could not make the GIF.")
        }
        CGImageDestinationSetProperties(destination, [
            kCGImagePropertyGIFDictionary as String: [kCGImagePropertyGIFLoopCount as String: 0],
        ] as CFDictionary)
        let frameProps = [kCGImagePropertyGIFDictionary as String: [kCGImagePropertyGIFDelayTime as String: 1 / fps]] as CFDictionary
        for i in 0..<count {
            let time = CMTime(seconds: Double(i) / fps, preferredTimescale: 600)
            if let image = try? await generator.image(at: time).image {
                CGImageDestinationAddImage(destination, image, frameProps)
            }
        }
        guard CGImageDestinationFinalize(destination) else { throw VideoError.server("Could not make the GIF.") }
    }

    // MARK: - Photos

    static func saveToPhotos(_ url: URL, isGIF: Bool = false) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw VideoError.server("Allow PawBop to add to Photos in Settings.")
        }
        try await PHPhotoLibrary.shared().performChanges {
            let request = PHAssetCreationRequest.forAsset()
            request.addResource(with: isGIF ? .photo : .video, fileURL: url, options: nil)
        }
    }
}
