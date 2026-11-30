import AVFoundation
import SwiftUI

/// Edits on the iPhone: song, trim, loop, speed, text, format. No new AI cost.
struct EditView: View {
    let creation: Creation
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var preview = SongPreview()

    @State private var edits: EditSettings
    @State private var clipLength: Double = AppConfig.clipSeconds
    @State private var saving = false
    @State private var error: String?

    init(creation: Creation) {
        self.creation = creation
        _edits = State(initialValue: creation.edits)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Song") {
                    Picker("Song", selection: $edits.songID) {
                        ForEach(Song.all) { song in Text(verbatim: song.title).tag(song.id) }
                    }
                    Toggle("Start on the beat", isOn: $edits.beatSnap).kToggleTint()
                }

                Section {
                    LabeledContent("Start") {
                        Text(verbatim: String(format: "%.1f s", edits.trimStart)).monospacedDigit()
                    }
                    Slider(value: $edits.trimStart, in: 0...max(0.1, clipLength - 1), step: 0.1)
                        .onChange(of: edits.trimStart) { _, v in
                            if edits.trimEnd < v + 1 { edits.trimEnd = min(clipLength, v + 1) }
                        }
                    LabeledContent("End") {
                        Text(verbatim: String(format: "%.1f s", edits.trimEnd)).monospacedDigit()
                    }
                    Slider(value: $edits.trimEnd, in: 1...clipLength, step: 0.1)
                        .onChange(of: edits.trimEnd) { _, v in
                            if edits.trimStart > v - 1 { edits.trimStart = max(0, v - 1) }
                        }
                } header: {
                    Text("Trim")
                }

                Section("Loop and speed") {
                    VStack(alignment: .leading, spacing: Kjerne.Space.xs) {
                        Text("Loop").font(KFont.footnote).foregroundStyle(Color.kSecondaryInk)
                        KSegmented(selection: $edits.loops, options: [1, 2, 3]) { Text(verbatim: "\($0)×") }
                    }
                    .padding(.vertical, 4)
                    VStack(alignment: .leading, spacing: Kjerne.Space.xs) {
                        Text("Speed").font(KFont.footnote).foregroundStyle(Color.kSecondaryInk)
                        KSegmented(selection: $edits.speed, options: [0.75, 1, 1.25]) { value in
                            Text(verbatim: value == 1 ? "1×" : (value < 1 ? "0.75×" : "1.25×"))
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    TextField("Add a line of text", text: $edits.caption)
                        .onChange(of: edits.caption) { _, v in
                            if v.count > 40 { edits.caption = String(v.prefix(40)) }
                        }
                    Picker("Position", selection: $edits.captionAtTop) {
                        Text("Bottom").tag(false)
                        Text("Top").tag(true)
                    }
                } header: {
                    Text("Text")
                } footer: {
                    Text("Tip: put a name or a team here.")
                }

                Section("Format") {
                    KSegmented(selection: $edits.format, options: VideoFormat.allCases) { Text(verbatim: $0.title) }
                        .padding(.vertical, 4)
                    Toggle("PawBop mark", isOn: $edits.watermark).kToggleTint()
                }
            }
            .navigationTitle("Edit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if saving {
                        ProgressView()
                    } else {
                        Button("Done") { save() }.fontWeight(.semibold)
                    }
                }
            }
            .alert(error ?? "", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) {}
            }
            .task {
                let asset = AVURLAsset(url: history.url(for: creation.clipFile))
                if let d = try? await asset.load(.duration).seconds, d > 1 {
                    clipLength = d
                    if edits.trimEnd > d { edits.trimEnd = d }
                }
            }
            .interactiveDismissDisabled(saving)
        }
    }

    private func save() {
        guard edits != creation.edits else { dismiss(); return }
        saving = true
        Task {
            do {
                _ = try await history.update(creation, edits: edits)
                KHaptics.complete()
                dismiss()
            } catch {
                self.error = "Could not save the changes."
            }
            saving = false
        }
    }
}
