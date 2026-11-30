import SwiftUI

/// Share in any format: Story, Post, Square, Wide or GIF.
struct ShareView: View {
    let creation: Creation
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    enum Output: Hashable {
        case video(VideoFormat)
        case gif
    }

    @State private var output: Output
    @State private var preparing = false
    @State private var shareItem: URL?
    @State private var message: String?

    init(creation: Creation) {
        self.creation = creation
        _output = State(initialValue: .video(creation.edits.format))
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                    SectionTitle(title: "Format")
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                              spacing: Kjerne.Space.s) {
                        ForEach(VideoFormat.allCases, id: \.self) { format in
                            formatTile(title: format.title, detail: format.ratioText, aspect: format.aspect,
                                       selected: output == .video(format)) { output = .video(format) }
                        }
                        formatTile(title: "GIF", detail: "No sound", aspect: 9 / 16, selected: output == .gif) {
                            output = .gif
                        }
                    }
                }

                VStack(spacing: Kjerne.Space.s) {
                    Button {
                        Task { await save() }
                    } label: {
                        if preparing { ProgressView().tint(Color.kInkInverse) } else {
                            Label("Save to Photos", systemImage: "square.and.arrow.down")
                        }
                    }
                    .buttonStyle(.kPrimary)
                    .disabled(preparing)

                    HStack(spacing: Kjerne.Space.s) {
                        Button { Task { await share() } } label: { Label("Instagram", systemImage: "camera") }
                            .buttonStyle(.kSecondary)
                        Button { Task { await share() } } label: { Label("TikTok", systemImage: "music.note") }
                            .buttonStyle(.kSecondary)
                    }
                    HStack(spacing: Kjerne.Space.s) {
                        Button { Task { await share() } } label: { Label("Messages", systemImage: "message") }
                            .buttonStyle(.kSecondary)
                        Button { Task { await share() } } label: { Label("More", systemImage: "ellipsis") }
                            .buttonStyle(.kSecondary)
                    }
                    .disabled(preparing)
                }
                Spacer()
            }
            .padding(Kjerne.Space.m)
            .kScreenBackground()
            .navigationTitle("Share")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sheet(item: $shareItem) { url in
                ShareSheet(items: [url]).presentationDetents([.medium, .large])
            }
            .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private func formatTile(title: String, detail: String, aspect: CGFloat, selected: Bool,
                            action: @escaping () -> Void) -> some View {
        Button {
            KHaptics.select()
            action()
        } label: {
            VStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .strokeBorder(selected ? Color.kInk : Color.kTertiaryInk, lineWidth: Kjerne.Stroke.selected)
                    .aspectRatio(aspect, contentMode: .fit)
                    .frame(height: 40)
                HStack(spacing: 4) {
                    if selected { KSignalDot(size: 6) }
                    Text(verbatim: title).font(KFont.secondary.weight(.semibold))
                }
                Text(verbatim: detail).font(KFont.footnote).foregroundStyle(Color.kSecondaryInk)
            }
            .foregroundStyle(Color.kInk)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Kjerne.Space.s)
            .background(RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous).fill(Color.kSurface))
            .overlay(RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
                .strokeBorder(selected ? Color.kInk : Color.kHairline,
                              lineWidth: selected ? Kjerne.Stroke.selected : Kjerne.Stroke.regular))
        }
        .buttonStyle(.plain)
    }

    /// Makes the file for the chosen format.
    private func prepare() async throws -> URL {
        let base = history.url(for: creation.videoFile)
        switch output {
        case .video(let format) where format == creation.edits.format:
            return base
        case .video(let format):
            var edits = creation.edits
            edits.format = format
            let url = Files.cache.appendingPathComponent("share-\(creation.id)-\(format.rawValue).mp4")
            try await VideoComposer.export(clip: history.url(for: creation.clipFile), edits: edits,
                                           sign: creation.recipe.signText, to: url)
            return url
        case .gif:
            let url = Files.cache.appendingPathComponent("PawBop-\(creation.id.prefix(6)).gif")
            try await VideoComposer.exportGIF(from: base, to: url)
            return url
        }
    }

    private func save() async {
        preparing = true
        defer { preparing = false }
        do {
            let url = try await prepare()
            try await VideoComposer.saveToPhotos(url, isGIF: output == .gif)
            KHaptics.success()
            message = "Saved to Photos."
        } catch {
            message = error.localizedDescription
        }
    }

    private func share() async {
        preparing = true
        defer { preparing = false }
        do {
            shareItem = try await prepare()
        } catch {
            message = error.localizedDescription
        }
    }
}
