import SwiftUI

struct InspirationView: View {
    @State private var filter: InspirationItem.Filter = .all
    @State private var promptItem: InspirationItem?
    @State private var fullScreen: InspirationItem?

    private let columns = [GridItem(.flexible(), spacing: Kjerne.Space.s), GridItem(.flexible(), spacing: Kjerne.Space.s)]

    private var items: [InspirationItem] { InspirationItem.all.filter { $0.matches(filter) } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Kjerne.Space.m) {
                    KSegmented(selection: $filter, options: InspirationItem.Filter.allCases) { Text(verbatim: $0.title) }
                    LazyVGrid(columns: columns, spacing: Kjerne.Space.m) {
                        ForEach(items) { item in
                            InspirationTile(item: item,
                                            onPlay: { fullScreen = item },
                                            onPrompt: { promptItem = item })
                        }
                    }
                }
                .padding(Kjerne.Space.m)
            }
            .kScreenBackground()
            .navigationTitle("Inspiration")
            .sheet(item: $promptItem) { item in PromptSheet(item: item) }
            .fullScreenCover(item: $fullScreen) { item in FullScreenExample(item: item) }
        }
    }
}

struct InspirationTile: View {
    let item: InspirationItem
    let onPlay: () -> Void
    let onPrompt: () -> Void
    @State private var url: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button(action: onPlay) {
                VideoFrame(url: url, aspect: 9 / 16, muted: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: "Play \(item.title)"))

            Text(verbatim: item.title)
                .font(KFont.secondary.weight(.semibold))
                .foregroundStyle(Color.kInk)
                .lineLimit(1)
            Button(action: onPrompt) {
                HStack(spacing: 4) {
                    Text("See prompt")
                    Image(systemName: "chevron.right").font(.caption2.weight(.semibold))
                }
                .font(KFont.footnote)
                .foregroundStyle(Color.kSecondaryInk)
                .frame(minHeight: 28)
            }
            .buttonStyle(.plain)
        }
        .task { url = await InspirationPreviews.shared.url(for: item) }
    }
}

struct FullScreenExample: View {
    let item: InspirationItem
    @Environment(\.dismiss) private var dismiss
    @State private var url: URL?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.ignoresSafeArea()
            if let url {
                LoopingVideo(url: url, muted: false, fill: false).ignoresSafeArea()
            } else {
                ProgressView().tint(.white).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: Kjerne.Size.tapTarget, height: Kjerne.Size.tapTarget)
                    .background(Circle().fill(.black.opacity(0.4)))
            }
            .padding(Kjerne.Space.m)
            .accessibilityLabel("Close")
        }
        .task { url = await InspirationPreviews.shared.url(for: item) }
    }
}

/// "See prompt": the example with its full prompt and choices, editable, then "Use this prompt".
struct PromptSheet: View {
    let item: InspirationItem
    @EnvironmentObject private var maker: MakerModel
    @EnvironmentObject private var myPets: MyPetsStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var preview = SongPreview()

    @State private var recipe: Recipe
    @State private var url: URL?
    @State private var notice: String?

    init(item: InspirationItem) {
        self.item = item
        _recipe = State(initialValue: item.recipe)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                    VideoFrame(url: url, aspect: 9 / 16, muted: false)
                        .frame(maxHeight: 360)
                        .frame(maxWidth: .infinity)

                    PromptCard(recipe: $recipe)

                    CrewPicker(recipe: $recipe, notice: $notice)

                    VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                        SectionTitle(title: "Moment")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: Kjerne.Space.xs) {
                                KChip(title: "Just dance", symbol: "music.note", isSelected: recipe.moment == nil) {
                                    recipe.apply(moment: nil)
                                }
                                ForEach(Moment.all) { m in
                                    KChip(title: m.title, symbol: m.symbol, isSelected: recipe.momentID == m.id) {
                                        recipe.apply(moment: m)
                                    }
                                }
                            }
                        }
                        .scrollClipDisabled()
                    }

                    if recipe.moment == nil {
                        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                            SectionTitle(title: "Move, look and scene")
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: Kjerne.Space.xs) {
                                    ForEach(Move.all) { m in
                                        KChip(title: m.title, isSelected: recipe.moveID == m.id) { recipe.moveID = m.id }
                                    }
                                }
                            }
                            .scrollClipDisabled()
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: Kjerne.Space.xs) {
                                    ForEach(Look.all) { l in
                                        KChip(title: l.title, isSelected: recipe.lookID == l.id) { recipe.lookID = l.id }
                                    }
                                }
                            }
                            .scrollClipDisabled()
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: Kjerne.Space.xs) {
                                    ForEach(DanceScene.all) { s in
                                        KChip(title: s.title, isSelected: recipe.sceneID == s.id) { recipe.sceneID = s.id }
                                    }
                                }
                            }
                            .scrollClipDisabled()
                        }
                    }

                    VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                        SectionTitle(title: "Song")
                        SongList(selection: $recipe.songID, preview: preview)
                    }

                    VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                        SectionTitle(title: "Format")
                        KSegmented(selection: $recipe.format, options: VideoFormat.allCases) { Text(verbatim: $0.title) }
                    }

                    VStack(spacing: Kjerne.Space.s) {
                        Button {
                            preview.stop()
                            maker.use(recipe)
                            dismiss()
                        } label: {
                            Label("Use this prompt", systemImage: "wand.and.stars")
                        }
                        .buttonStyle(.kPrimary)
                        Button("Copy prompt") { UIPasteboard.general.string = recipe.promptText }
                            .buttonStyle(.kQuiet)
                    }
                }
                .padding(Kjerne.Space.m)
            }
            .kScreenBackground()
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { preview.stop(); dismiss() } }
            }
            .alert(notice ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
                Button("OK", role: .cancel) {}
            }
            .task { url = await InspirationPreviews.shared.url(for: item) }
        }
    }
}
