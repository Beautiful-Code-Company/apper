import SwiftUI
import PhotosUI
import UIKit

/// Core feature 2: take a photo of a label and understand the bottle.
struct IdentifyView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var purchases: PurchaseManager
    @State private var showCamera = false
    @State private var photoItem: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var reading = false
    @State private var result: IdentifyResult?
    @State private var noText = false
    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.m) {
                    if let result {
                        IdentifyResultView(result: result, image: image) { reset() }
                    } else {
                        start
                    }
                }
                .padding(.horizontal, Kjerne.Space.m)
                .padding(.bottom, Kjerne.Space.xl)
            }
            .background(Color.kBackground)
            .navigationTitle("Identify")
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { img in handle(img) }.ignoresSafeArea()
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) { handle(img) }
                    photoItem = nil
                }
            }
            .alert("No label found", isPresented: $noText) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Sipwise could not read any text. Try again closer to the label, in good light.")
            }
        }
    }

    private var start: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.m) {
            VStack(spacing: Kjerne.Space.m) {
                ZStack {
                    RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
                        .strokeBorder(Color.kHairline, style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                    if reading {
                        VStack(spacing: Kjerne.Space.s) {
                            ProgressView()
                            Text("Reading the label…").font(.subheadline).foregroundStyle(Color.kSecondaryInk)
                        }
                    } else {
                        VStack(spacing: Kjerne.Space.s) {
                            Image(systemName: "camera.viewfinder").font(.system(size: 44, weight: .light))
                            Text("Point at the front label").font(.headline)
                            Text("Name, grape, region and year are enough.")
                                .font(.footnote).foregroundStyle(Color.kSecondaryInk)
                        }
                    }
                }
                .frame(height: 260)
                Button {
                    guard state.canIdentify(isPro: purchases.isPro) else { showPaywall = true; return }
                    if UIImagePickerController.isSourceTypeAvailable(.camera) { showCamera = true }
                } label: { Label("Take a photo", systemImage: "camera") }
                .buttonStyle(.kPrimary)
                .disabled(reading || !UIImagePickerController.isSourceTypeAvailable(.camera))
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label("Choose from Photos", systemImage: "photo")
                }
                .buttonStyle(.kSecondary)
                .disabled(reading || !state.canIdentify(isPro: purchases.isPro))
            }
            .padding(.top, Kjerne.Space.s)
            HStack(spacing: 6) {
                KSignalDot(size: 6)
                Text(verbatim: purchases.isPro
                     ? "The label is read on your iPhone. Photos are not saved."
                     : "\(state.freeIdentifyLeft) free \(state.freeIdentifyLeft == 1 ? "scan" : "scans") left. The label is read on your iPhone.")
                    .font(.footnote)
                    .foregroundStyle(Color.kSecondaryInk)
            }
            if !purchases.isPro && state.freeIdentifyLeft == 0 {
                Button("Try Pro free for 7 days") { showPaywall = true }
                    .buttonStyle(.kSecondaryCompact)
            }
        }
    }

    private func handle(_ img: UIImage) {
        guard state.canIdentify(isPro: purchases.isPro) else { showPaywall = true; return }
        image = img
        reading = true
        Task {
            let read = await LabelReader.read(img)
            let found = Identifier.identify(lines: read.lines, barcode: read.barcode, catalog: state.usesStore ? state.catalog : [])
            reading = false
            if let found {
                state.countIdentify()
                KHaptics.complete()
                result = found
            } else {
                noText = true
            }
        }
    }

    private func reset() {
        result = nil
        image = nil
    }
}

/// What Sipwise found on the label.
struct IdentifyResultView: View {
    @EnvironmentObject private var state: AppState
    let result: IdentifyResult
    let image: UIImage?
    let onAgain: () -> Void
    @State private var openWine: Wine?

    var body: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.m) {
            HStack(alignment: .top, spacing: Kjerne.Space.s) {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 64, height: 84)
                        .clipShape(RoundedRectangle(cornerRadius: Kjerne.Radius.medium, style: .continuous))
                } else {
                    WineGlyph(type: result.type, size: 56)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: result.name).font(KFont.title)
                    Text(verbatim: subtitle).font(.subheadline).foregroundStyle(Color.kSecondaryInk)
                    SourceTag(icon: result.storeWine != nil ? "storefront" : "book",
                              text: result.storeWine != nil ? "Found at Vinmonopolet" : "From grape and region facts · \(result.confidence.rawValue.lowercased()) certainty")
                        .padding(.top, 4)
                }
                Spacer(minLength: 0)
                if result.confidence != .low {
                    VStack(alignment: .trailing, spacing: 6) {
                        MatchLabel(value: state.match(result.taste, type: result.type))
                        if let p = result.price { PriceDots(level: p) }
                    }
                }
            }
            .padding(.top, Kjerne.Space.s)

            if result.confidence == .low {
                Text("Sipwise read the label but does not know this wine yet. Try a photo where the grape or region shows.")
                    .font(.subheadline)
                    .kCard()
            } else {
                VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                    KSectionLabel(verbatim: "How it likely tastes")
                    TasteBars(taste: result.taste, type: result.type, profile: state.profile)
                }
                .kCard()
                VStack(alignment: .leading, spacing: 0) {
                    FactRow(label: "Type", value: result.type.rawValue)
                    FactRow(label: "Grapes", value: result.grapes.joined(separator: ", "))
                    if let p = result.price { FactRow(label: "Price level", value: p.name) }
                    FactRow(label: "Good with", value: result.food)
                    FactRow(label: "Serve at", value: result.serveAt)
                    FactRow(label: "When to drink", value: result.drinkWindow, last: true)
                }
                .kCard(padding: 0)
                if let about = result.about {
                    VStack(alignment: .leading, spacing: Kjerne.Space.xs) {
                        KSectionLabel(verbatim: "About the region")
                        Text(verbatim: about).font(.subheadline)
                    }
                    .kCard()
                }
            }

            if let w = result.storeWine {
                Button { openWine = w } label: { Label("See it in Discover", systemImage: "storefront") }
                    .buttonStyle(.kSecondary)
                HStack(spacing: Kjerne.Space.s) {
                    Button { state.like(w) } label: {
                        Label(state.likes[w.id] == 1 ? "Liked" : "I like it", systemImage: state.likes[w.id] == 1 ? "heart.fill" : "heart")
                    }
                    .buttonStyle(.kSecondary)
                    Button { state.dislike(w) } label: {
                        Label("Not for me", systemImage: state.likes[w.id] == -1 ? "hand.thumbsdown.fill" : "hand.thumbsdown")
                    }
                    .buttonStyle(.kSecondary)
                }
            }
            Button("Identify another bottle", action: onAgain).buttonStyle(.kPrimary)
        }
        .sheet(item: $openWine) { WineDetailView(wine: $0) }
    }

    private var subtitle: String {
        var parts: [String] = []
        if let r = result.region { parts.append(r) }
        if let c = result.country { parts.append(c) }
        parts.append(result.vintage.map(String.init) ?? "Year not found")
        return parts.joined(separator: " · ")
    }
}

/// The system camera, for one photo.
struct CameraPicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    let onImage: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage { parent.onImage(img) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
