import SwiftUI
import StoreKit

/// The Clean & Share screen: preview, Smart Blur switches, what is removed, and two buttons.
struct ShareView: View {
    let loadFiles: () async -> [Data]
    let close: () -> Void

    @StateObject private var model = CleanModel()
    @State private var isPro = false
    @State private var skippedForFree = 0
    @State private var blurredPreview: CGImage?
    @State private var shareBundle: ShareBundle?
    @State private var message: String?

    private var single: CleanItem? { model.items.count == 1 ? model.items.first : nil }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                    if model.isLoading || (model.items.isEmpty && message == nil) {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .frame(height: 240)
                    } else if let single {
                        PreviewWithAreas(item: single, blurred: blurredPreview, model: model)
                    } else {
                        Text("\(model.items.count) photos")
                            .font(KFont.title)
                            .foregroundStyle(Color.kInk)
                    }

                    if !model.items.isEmpty {
                        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                            HStack(spacing: Kjerne.Space.xs) {
                                KSectionLabel("In the picture")
                                KBadge("Smart Blur · AI")
                            }
                            VStack(spacing: 0) {
                                let kinds = Finding.Kind.allCases.filter { model.count(of: $0) > 0 }
                                if model.isScanning {
                                    ProgressView().frame(maxWidth: .infinity).padding(.vertical, Kjerne.Space.s)
                                } else if kinds.isEmpty {
                                    Text("No faces, text or codes found.")
                                        .font(KFont.secondary)
                                        .foregroundStyle(Color.kSecondaryInk)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.vertical, Kjerne.Space.s)
                                } else {
                                    ForEach(Array(kinds.enumerated()), id: \.element) { index, kind in
                                        if index > 0 { KHairline() }
                                        KindToggleRow(kind: kind, model: model)
                                    }
                                }
                            }
                            .kCard(padding: Kjerne.Space.m)
                        }

                        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                            KSectionLabel("Hidden in the file")
                            Group {
                                if let single {
                                    FileInfoRows(metadata: single.metadata)
                                } else {
                                    Text("Location, date and phone. Removed from all.")
                                        .font(KFont.secondary)
                                        .foregroundStyle(Color.kSecondaryInk)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .kCard(padding: Kjerne.Space.m)
                        }

                        if skippedForFree > 0 {
                            Text("Free cleans one photo at a time. Get Pro in Clean Photo to clean more at once.")
                                .kFinePrint()
                        }
                    }
                }
                .padding(Kjerne.Space.m)
            }
            .kScreenBackground()
            .navigationTitle("Clean & Share")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: close)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !model.items.isEmpty { bottomBar }
            }
            .task { await start() }
            .task(id: previewKey) { await updatePreview() }
            .sheet(item: $shareBundle) { bundle in
                ActivityView(items: bundle.urls) { completed in
                    if completed { close() }
                }
                .presentationDetents([.medium, .large])
            }
            .alert(message ?? "", isPresented: Binding(
                get: { message != nil },
                set: { if !$0 { message = nil } }
            )) {
                Button("OK", role: .cancel) {
                    if model.items.isEmpty { close() }
                }
            }
        }
    }

    private var bottomBar: some View {
        HStack(spacing: Kjerne.Space.s) {
            Button {
                Task { await share() }
            } label: {
                if model.isWorking {
                    ProgressView().tint(Color.kInkInverse)
                } else {
                    Text("Share clean copy")
                }
            }
            .buttonStyle(.kPrimary)

            Button {
                Task { await save() }
            } label: {
                Image(systemName: "square.and.arrow.down")
                    .frame(width: 28)
            }
            .buttonStyle(.kSecondaryCompact)
            .frame(height: Kjerne.Size.buttonHeight)
            .accessibilityLabel("Save to Photos")
        }
        .disabled(model.isWorking || model.isScanning)
        .padding(.horizontal, Kjerne.Space.m)
        .padding(.top, Kjerne.Space.s)
        .padding(.bottom, Kjerne.Space.xs)
        .background(.bar)
    }

    // MARK: - Actions

    private func start() async {
        isPro = await Self.hasPro()
        var files = await loadFiles()
        if !isPro && files.count > 1 {
            skippedForFree = files.count - 1
            files = Array(files.prefix(1))
        }
        guard !files.isEmpty else {
            message = String(localized: "This photo could not be opened.")
            return
        }
        // Sized for sharing. Keeps memory low, which share extensions need.
        model.size = .large
        await model.load(files)
    }

    private var previewKey: String {
        guard let single else { return "none" }
        return single.id.uuidString + model.activeFindings(for: single).map(\.id.uuidString).sorted().joined()
    }

    private func updatePreview() async {
        guard let single, let preview = single.preview else { return }
        let active = model.activeFindings(for: single)
        blurredPreview = await Task.detached(priority: .userInitiated) {
            SmartBlur.apply(active, to: preview)
        }.value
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

    private func save() async {
        let files = await model.makeCleanFiles()
        do {
            try await PhotoExport.saveToPhotos(files.map { $0.data })
            KHaptics.success()
            close()
        } catch {
            message = ExportMessage.text(for: error)
        }
    }

    /// Pro is read straight from Apple, the same purchases as in the app.
    private static func hasPro() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               AppConfig.allProductIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                return true
            }
        }
        return false
    }
}
