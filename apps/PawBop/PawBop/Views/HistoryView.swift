import AVFoundation
import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var maker: MakerModel

    var body: some View {
        NavigationStack {
            Group {
                if history.items.isEmpty {
                    ContentUnavailableView {
                        Label("No videos yet", systemImage: "film.stack")
                    } description: {
                        Text("Your videos are saved here, only on this iPhone.")
                    } actions: {
                        Button("Make your first video") { maker.selectedTab = .make }
                            .buttonStyle(.kPrimaryCompact)
                    }
                } else {
                    List {
                        ForEach(history.items) { item in
                            NavigationLink(value: item.id) {
                                HistoryRow(item: item)
                            }
                        }
                        .onDelete { offsets in
                            offsets.map { history.items[$0] }.forEach { history.delete($0) }
                        }
                    }
                }
            }
            .navigationTitle("History")
            .navigationDestination(for: String.self) { id in
                ResultView(creationID: id)
            }
        }
    }
}

struct HistoryRow: View {
    let item: Creation
    @EnvironmentObject private var history: HistoryStore
    @State private var thumb: UIImage?

    var body: some View {
        HStack(spacing: Kjerne.Space.s) {
            ZStack {
                RoundedRectangle(cornerRadius: Kjerne.Radius.small, style: .continuous).fill(Color.kFill)
                if let thumb {
                    Image(uiImage: thumb).resizable().scaledToFill()
                }
            }
            .frame(width: 48, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: Kjerne.Radius.small, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: item.title).font(KFont.headline)
                Text(verbatim: item.recipe.crewText).font(KFont.secondary).foregroundStyle(Color.kSecondaryInk)
                Text(item.date, format: .dateTime.day().month().hour().minute())
                    .font(KFont.footnote).foregroundStyle(Color.kTertiaryInk)
            }
        }
        .padding(.vertical, 2)
        .task(id: item.videoFile) {
            let generator = AVAssetImageGenerator(asset: AVURLAsset(url: history.url(for: item.videoFile)))
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 200, height: 200)
            if let image = try? await generator.image(at: CMTime(seconds: 1, preferredTimescale: 600)).image {
                thumb = UIImage(cgImage: image)
            }
        }
    }
}
