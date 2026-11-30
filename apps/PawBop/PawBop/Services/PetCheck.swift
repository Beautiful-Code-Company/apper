import UIKit
import Vision

/// Checks a photo on the iPhone before anything is uploaded:
/// it must show a cat or a dog, and no people.
enum PetCheck {
    enum Result: Equatable {
        case ok(Species)
        case noPet
        case hasPeople
    }

    static func check(_ image: UIImage) async -> Result {
        guard let cgImage = image.cgImage else { return .noPet }
        return await Task.detached(priority: .userInitiated) {
            let animals = VNRecognizeAnimalsRequest()
            let humans = VNDetectHumanRectanglesRequest()
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: image.cgOrientation)
            try? handler.perform([animals, humans])

            let people = (humans.results ?? []).filter { $0.confidence > 0.6 }
            if !people.isEmpty { return .hasPeople }

            var best: (Species, Float)?
            for observation in animals.results ?? [] {
                for label in observation.labels where label.confidence > 0.5 {
                    let species: Species? = label.identifier == VNAnimalIdentifier.cat.rawValue ? .cat
                        : (label.identifier == VNAnimalIdentifier.dog.rawValue ? .dog : nil)
                    if let species, label.confidence > (best?.1 ?? 0) { best = (species, label.confidence) }
                }
            }
            if let best { return .ok(best.0) }
            return .noPet
        }.value
    }
}

extension UIImage {
    var cgOrientation: CGImagePropertyOrientation {
        switch imageOrientation {
        case .up: .up
        case .down: .down
        case .left: .left
        case .right: .right
        case .upMirrored: .upMirrored
        case .downMirrored: .downMirrored
        case .leftMirrored: .leftMirrored
        case .rightMirrored: .rightMirrored
        @unknown default: .up
        }
    }

    /// Scaled so the longest side is at most `maxSide`, drawn upright. Re-encoding drops
    /// all photo metadata (location, camera), so nothing extra leaves the phone.
    func preparedForUpload(maxSide: CGFloat = 1024) -> UIImage {
        let longest = max(size.width, size.height)
        let scale = min(1, maxSide / longest)
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
