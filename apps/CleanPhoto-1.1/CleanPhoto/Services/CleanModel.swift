import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// One photo in the Privacy tab.
struct CleanItem: Identifiable {
    let id = UUID()
    let data: Data
    let thumbnail: CGImage?
    /// A medium copy, used to show the photo and for Smart Blur detection.
    let preview: CGImage?
    let metadata: PhotoMetadata
    let longestSide: CGFloat
    /// PNG stays PNG (screenshots, graphics). Everything else becomes JPEG, which every app and website can open.
    let outputType: UTType
    /// What Smart Blur found in the picture.
    var findings: [Finding] = []
}

/// How big the clean copies should be.
enum OutputSize: Int, CaseIterable, Identifiable {
    case original = 0
    case large = 2048
    case medium = 1080
    case small = 640

    var id: Int { rawValue }

    var maxPixels: CGFloat {
        self == .original ? 8192 : CGFloat(rawValue)
    }
}

/// Holds the photos chosen in the Privacy tab, finds what they give away, and makes clean copies.
@MainActor
final class CleanModel: ObservableObject {
    @Published private(set) var items: [CleanItem] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isScanning = false
    @Published private(set) var isWorking = false
    @Published private(set) var progress: Double = 0
    @Published var size: OutputSize = .original
    @Published private(set) var failedCount = 0

    /// Which kinds Smart Blur hides. All on by default.
    @Published var blurredKinds: Set<Finding.Kind> = Set(Finding.Kind.allCases)
    /// Single areas the user tapped to keep visible.
    @Published var keptVisible: Set<UUID> = []

    var foundLocationCount: Int { items.filter { $0.metadata.hasLocation }.count }

    func count(of kind: Finding.Kind) -> Int {
        items.reduce(0) { $0 + $1.findings.filter { $0.kind == kind }.count }
    }

    /// The areas that will be blurred in this photo.
    func activeFindings(for item: CleanItem) -> [Finding] {
        item.findings.filter { blurredKinds.contains($0.kind) && !keptVisible.contains($0.id) }
    }

    func isBlurred(_ finding: Finding) -> Bool {
        blurredKinds.contains(finding.kind) && !keptVisible.contains(finding.id)
    }

    func toggle(_ finding: Finding) {
        if keptVisible.contains(finding.id) {
            keptVisible.remove(finding.id)
            // Tapping an area back on also turns its kind back on.
            blurredKinds.insert(finding.kind)
        } else if blurredKinds.contains(finding.kind) {
            keptVisible.insert(finding.id)
        } else {
            blurredKinds.insert(finding.kind)
            // Only this one: keep the others of the same kind visible.
            for item in items {
                for other in item.findings where other.kind == finding.kind && other.id != finding.id {
                    keptVisible.insert(other.id)
                }
            }
        }
    }

    func setKind(_ kind: Finding.Kind, on: Bool) {
        if on {
            blurredKinds.insert(kind)
            for item in items { for f in item.findings where f.kind == kind { keptVisible.remove(f.id) } }
        } else {
            blurredKinds.remove(kind)
        }
    }

    func clear() {
        items = []
        failedCount = 0
        keptVisible = []
        blurredKinds = Set(Finding.Kind.allCases)
    }

    func load(_ files: [Data]) async {
        isLoading = true
        keptVisible = []
        blurredKinds = Set(Finding.Kind.allCases)
        let loaded: [CleanItem] = await Task.detached(priority: .userInitiated) {
            files.compactMap { data -> CleanItem? in
                guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                      let thumbnail = PhotoFile.decode(data, maxPixels: 240)
                else { return nil }
                let sourceType = (CGImageSourceGetType(source) as String?).flatMap { UTType($0) }
                return CleanItem(
                    data: data,
                    thumbnail: thumbnail,
                    preview: files.count == 1 ? PhotoFile.decode(data, maxPixels: SmartBlur.detectionMaxPixels) : nil,
                    metadata: PhotoMetadata.read(from: data),
                    longestSide: PhotoFile.longestSide(data),
                    outputType: sourceType == .png ? .png : .jpeg
                )
            }
        }.value
        failedCount = files.count - loaded.count
        items = loaded
        isLoading = false
        await scan()
    }

    /// Runs Smart Blur on every photo, one at a time to keep memory low.
    private func scan() async {
        isScanning = true
        defer { isScanning = false }
        for index in items.indices {
            let item = items[index]
            let findings: [Finding] = await Task.detached(priority: .userInitiated) {
                guard let image = item.preview ?? PhotoFile.decode(item.data, maxPixels: SmartBlur.detectionMaxPixels)
                else { return [] }
                return SmartBlur.detectNow(in: image)
            }.value
            guard index < items.count, items[index].id == item.id else { return }
            items[index].findings = findings
        }
    }

    /// Makes clean copies of all photos: only the pixels, chosen areas blurred, optionally smaller.
    func makeCleanFiles() async -> [(data: Data, type: UTType)] {
        isWorking = true
        progress = 0
        defer { isWorking = false }
        var results: [(data: Data, type: UTType)] = []
        let maxPixels = size.maxPixels
        for (index, item) in items.enumerated() {
            let blur = activeFindings(for: item)
            let file: (data: Data, type: UTType)? = await Task.detached(priority: .userInitiated) {
                guard let decoded = PhotoFile.decode(item.data, maxPixels: maxPixels) else { return nil }
                let image = SmartBlur.apply(blur, to: decoded)
                guard let data = PhotoFile.encodeClean(image, as: item.outputType, quality: 0.9) else { return nil }
                return (data, item.outputType)
            }.value
            if let file { results.append(file) }
            progress = Double(index + 1) / Double(max(1, items.count))
        }
        return results
    }
}
