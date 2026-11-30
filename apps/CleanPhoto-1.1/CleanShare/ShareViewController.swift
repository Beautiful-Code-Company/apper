import UIKit
import SwiftUI
import UniformTypeIdentifiers

/// "Clean & Share": shows up when you share photos from Photos, Messages or Files.
/// Removes hidden info, blurs faces and text with Smart Blur, and passes on a clean copy.
/// Everything happens on the iPhone.
final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let root = ShareView(
            loadFiles: { [weak self] in await self?.loadImages() ?? [] },
            close: { [weak self] in
                self?.extensionContext?.completeRequest(returningItems: nil)
            }
        )
        .kjerneTheme()
        let host = UIHostingController(rootView: root)
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        host.didMove(toParent: self)
    }

    /// Reads the shared photos as files. Photos from iCloud are downloaded by the system first.
    private func loadImages() async -> [Data] {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? [])
            .flatMap { $0.attachments ?? [] }
            .filter { $0.hasItemConformingToTypeIdentifier(UTType.image.identifier) }
            .prefix(ShareLimits.maxPhotos)
        var files: [Data] = []
        for provider in providers {
            if let data = await Self.data(from: provider) {
                files.append(data)
            }
        }
        return files
    }

    private static func data(from provider: NSItemProvider) async -> Data? {
        await withCheckedContinuation { continuation in
            provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, _ in
                continuation.resume(returning: data)
            }
        }
    }
}

enum ShareLimits {
    /// Share extensions get little memory from iOS, so batches here are smaller than in the app.
    static let maxPhotos = 10
}
