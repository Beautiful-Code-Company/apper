import SwiftUI
import PhotosUI

/// "Privacy": shows what a photo gives away, both hidden in the file and visible in the picture,
/// and makes a clean copy. Replaces the old "Hidden info" tab.
struct PrivacyTab: View {
    @EnvironmentObject private var purchases: PurchaseManager
    @StateObject private var model = CleanModel()

    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var showPaywall = false
    @State private var shareBundle: ShareBundle?
    @State private var message: String?
    @State private var blurredPreview: CGImage?

    private var selectionLimit: Int { purchases.isPro ? AppConfig.proBatchLimit : 1 }
    private var single: CleanItem? { model.items.count == 1 ? model.items.first : nil }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                    if model.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .frame(height: 200)
                    } else if model.items.isEmpty {
                        emptyState
                    } else {
                        if let single {
                            PreviewWithAreas(item: single, blurred: blurredPreview, model: model)
                        } else {
                            photoList
                        }
                        pictureCard
                        fileCard
                        sizePicker
                        if !purchases.isPro {
                            batchUpsell
                        }
                    }
                }
                .padding(Kjerne.Space.m)
            }
            .kScreenBackground()
            .navigationTitle("Privacy")
            .toolbar {
                if !model.items.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        picker { Image(systemName: "photo.badge.plus") }
                            .accessibilityLabel("Choose other photos")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !model.items.isEmpty && !model.isLoading {
                    bottomBar
                }
            }
            .onChange(of: pickerItems) { _, items in
                guard !items.isEmpty else { return }
                Task { await load(items) }
            }
            .task(id: previewKey) { await updatePreview() }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(item: $shareBundle) { bundle in
                ActivityView(items: bundle.urls)
                    .presentationDetents([.medium, .large])
            }
            .messageAlert($message)
        }
    }

    private func picker<Content: View>(@ViewBuilder label: () -> Content) -> some View {
        PhotosPicker(
            selection: $pickerItems,
            maxSelectionCount: selectionLimit,
            selectionBehavior: .ordered,
            matching: .images
        ) {
            label()
        }
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.l) {
            VStack(alignment: .leading, spacing: Kjerne.Space.xs) {
                Text("Clean a photo before you share it.")
                    .font(KFont.title)
                    .foregroundStyle(Color.kInk)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Removes where and when it was taken. Blurs faces, number plates and other text.")
                    .font(KFont.secondary)
                    .foregroundStyle(Color.kSecondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }

            picker {
                VStack(spacing: Kjerne.Space.s) {
                    Image(systemName: "eye.slash")
                        .font(.system(size: 40, weight: .regular))
                    Text(purchases.isPro ? LocalizedStringKey("Choose photos") : LocalizedStringKey("Choose a photo"))
                        .font(KFont.headline)
                }
                .foregroundStyle(Color.kInk)
                .frame(maxWidth: .infinity)
                .frame(height: 200)
                .background(
                    RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
                        .fill(Color.kSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
                        .strokeBorder(Color.kHairline, style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
                )
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 0) {
                stepRow(icon: "location.slash", title: "Hidden in the file", text: "Location, date and phone model. Removed.")
                KHairline().padding(.leading, 36)
                stepRow(icon: "sparkles", title: "Visible in the picture", text: "Smart Blur finds faces, text and codes.")
                KHairline().padding(.leading, 36)
                stepRow(icon: "iphone", title: "On your iPhone", text: "Nothing is uploaded. The original stays.")
            }
            .kCard()

            Text("Tip: share any photo from Photos and pick Clean Photo.")
                .kFinePrint()
        }
    }

    private func stepRow(icon: String, title: LocalizedStringKey, text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Kjerne.Space.s) {
            Image(systemName: icon)
                .foregroundStyle(Color.kInk)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(KFont.headline).foregroundStyle(Color.kInk)
                Text(text).font(KFont.secondary).foregroundStyle(Color.kSecondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Kjerne.Space.s)
    }

    // MARK: - In the picture (Smart Blur)

    private var pictureCard: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            HStack(spacing: Kjerne.Space.xs) {
                KSectionLabel("In the picture", showsDot: totalFound > 0)
                KBadge("Smart Blur · AI")
                Spacer(minLength: 0)
            }
            VStack(spacing: 0) {
                if model.isScanning {
                    HStack(spacing: Kjerne.Space.s) {
                        ProgressView()
                        Text("Looking for faces and text…")
                            .font(KFont.secondary)
                            .foregroundStyle(Color.kSecondaryInk)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, Kjerne.Space.s)
                } else if totalFound == 0 {
                    Text("No faces, text or codes found.")
                        .font(KFont.secondary)
                        .foregroundStyle(Color.kSecondaryInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, Kjerne.Space.s)
                } else {
                    let kinds = Finding.Kind.allCases.filter { model.count(of: $0) > 0 }
                    ForEach(Array(kinds.enumerated()), id: \.element) { index, kind in
                        if index > 0 { KHairline() }
                        KindToggleRow(kind: kind, model: model)
                    }
                }
            }
            .kCard(padding: Kjerne.Space.m)
            if single != nil && totalFound > 0 {
                Text("Tap an area in the photo to keep it visible.")
                    .kFinePrint()
            }
        }
    }

    private var totalFound: Int {
        Finding.Kind.allCases.reduce(0) { $0 + model.count(of: $1) }
    }

    // MARK: - Hidden in the file

    private var fileCard: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            KSectionLabel("Hidden in the file", showsDot: model.foundLocationCount > 0)
            VStack(spacing: 0) {
                if let single {
                    FileInfoRows(metadata: single.metadata)
                } else {
                    summaryRow(icon: "location", title: "Location", value: "\(model.foundLocationCount) of \(model.items.count)")
                    KHairline()
                    summaryRow(icon: "clock", title: "Date, phone and settings", value: nil)
                }
            }
            .kCard(padding: Kjerne.Space.m)
            Text("All of this is removed from the copy. The original stays in Photos.")
                .kFinePrint()
            if model.failedCount > 0 {
                Text("\(model.failedCount) photos could not be read and were skipped.")
                    .kFinePrint()
            }
        }
    }

    private func summaryRow(icon: String, title: LocalizedStringKey, value: String?) -> some View {
        HStack(spacing: Kjerne.Space.s) {
            Image(systemName: icon).foregroundStyle(Color.kInk).frame(width: 24)
            Text(title).font(KFont.body).foregroundStyle(Color.kInk)
            if let value {
                Text(verbatim: value).font(KFont.secondary).foregroundStyle(Color.kSecondaryInk)
            }
            Spacer(minLength: Kjerne.Space.xs)
            RemovedTag()
        }
        .padding(.vertical, Kjerne.Space.xs)
    }

    // MARK: - Many photos

    private var photoList: some View {
        VStack(spacing: 0) {
            ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                if index > 0 { KHairline().padding(.leading, 76) }
                BatchRow(item: item, blurCount: model.activeFindings(for: item).count)
            }
        }
        .padding(.horizontal, Kjerne.Space.m)
        .background(
            RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
                .fill(Color.kSurface)
        )
    }

    private var sizePicker: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            KSectionLabel("Size")
            KSegmented(selection: $model.size, options: [.original, .large, .medium, .small]) { size in
                switch size {
                case .original: Text("Original")
                case .large: Text(verbatim: "2048")
                case .medium: Text(verbatim: "1080")
                case .small: Text(verbatim: "640")
                }
            }
            Text("Longest side in pixels. Smaller is quicker to send.")
                .kFinePrint()
        }
    }

    private var batchUpsell: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Clean up to \(AppConfig.proBatchLimit) photos at once with Pro.")
                .kFinePrint()
            Spacer()
            Button("Get Pro") { showPaywall = true }
                .buttonStyle(.kQuiet)
        }
    }

    private var bottomBar: some View {
        HStack(spacing: Kjerne.Space.s) {
            Button {
                Task { await save() }
            } label: {
                if model.isWorking {
                    ProgressView(value: model.progress)
                        .progressViewStyle(.linear)
                        .tint(Color.kInkInverse)
                        .padding(.horizontal, Kjerne.Space.l)
                } else {
                    Text(model.items.count == 1 ? LocalizedStringKey("Save clean copy") : LocalizedStringKey("Save clean copies"))
                }
            }
            .buttonStyle(.kPrimary)

            Button {
                Task { await share() }
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .frame(width: 28)
            }
            .buttonStyle(.kSecondaryCompact)
            .frame(height: Kjerne.Size.buttonHeight)
            .accessibilityLabel("Share")
        }
        .disabled(model.isWorking || model.isScanning)
        .padding(.horizontal, Kjerne.Space.m)
        .padding(.top, Kjerne.Space.s)
        .padding(.bottom, Kjerne.Space.xs)
        .background(.bar)
    }

    // MARK: - Actions

    /// Changes whenever the blurred preview must be redrawn.
    private var previewKey: String {
        guard let single else { return "none" }
        let active = model.activeFindings(for: single).map(\.id.uuidString).sorted().joined()
        return single.id.uuidString + active
    }

    private func updatePreview() async {
        guard let single, let preview = single.preview else {
            blurredPreview = nil
            return
        }
        let active = model.activeFindings(for: single)
        blurredPreview = await Task.detached(priority: .userInitiated) {
            SmartBlur.apply(active, to: preview)
        }.value
    }

    private func load(_ items: [PhotosPickerItem]) async {
        pickerItems = []
        blurredPreview = nil
        var files: [Data] = []
        var missing = 0
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self) {
                files.append(data)
            } else {
                missing += 1
            }
        }
        await model.load(files)
        if missing > 0 {
            message = String(localized: "Some photos could not be opened. If they are stored in iCloud, check your internet connection.")
        }
    }

    private func save() async {
        let files = await model.makeCleanFiles()
        guard !files.isEmpty else {
            message = String(localized: "The photo could not be saved. Try again.")
            return
        }
        do {
            try await PhotoExport.saveToPhotos(files.map { $0.data })
            KHaptics.success()
            message = files.count == 1
                ? String(localized: "Clean copy saved in Photos.")
                : String(localized: "\(files.count) clean copies saved in Photos.")
        } catch {
            message = ExportMessage.text(for: error)
        }
    }

    private func share() async {
        let files = await model.makeCleanFiles()
        let urls = PhotoExport.shareFiles(files, baseName: String(localized: "Photo"))
        guard !urls.isEmpty else {
            message = String(localized: "The photo could not be saved. Try again.")
            return
        }
        shareBundle = ShareBundle(urls: urls)
    }
}

/// One photo in a batch, with a short summary.
private struct BatchRow: View {
    let item: CleanItem
    let blurCount: Int

    var body: some View {
        HStack(spacing: Kjerne.Space.s) {
            Group {
                if let thumbnail = item.thumbnail {
                    Image(decorative: thumbnail, scale: 1).resizable().scaledToFill()
                } else {
                    Color.kFill
                }
            }
            .frame(width: 60, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: Kjerne.Radius.small, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                if item.metadata.hasLocation {
                    Label("Location", systemImage: "location")
                        .font(KFont.secondary)
                        .foregroundStyle(Color.kInk)
                }
                Text(blurCount == 0 ? LocalizedStringKey("Nothing to blur") : LocalizedStringKey("\(blurCount) areas blurred"))
                    .font(KFont.secondary)
                    .foregroundStyle(Color.kSecondaryInk)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Kjerne.Space.s)
        .accessibilityElement(children: .combine)
    }
}
