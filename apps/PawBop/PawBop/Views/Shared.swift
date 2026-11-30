import AVFoundation
import SwiftUI

/// Round portrait of a pet: photo for the user's own pets, colour and symbol for built-in ones.
struct PetAvatar: View {
    let pet: Pet
    var size: CGFloat = 64
    @EnvironmentObject private var myPets: MyPetsStore

    var body: some View {
        ZStack {
            if let image = pet.isBuiltIn ? nil : myPets.photo(for: pet) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Circle().fill(Color(hex: pet.tint))
                Image(systemName: pet.species.symbol + ".fill")
                    .font(.system(size: size * 0.42))
                    .foregroundStyle(pet.tint < 0x808080 ? Color.white : Color(white: 0.1))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color.kHairline, lineWidth: Kjerne.Stroke.hairline))
        .accessibilityLabel(Text(verbatim: pet.name))
    }
}

/// A selectable chip (tag). Selected chips are filled with ink and get the red dot.
struct KChip: View {
    let title: String
    var symbol: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button {
            KHaptics.select()
            action()
        } label: {
            HStack(spacing: 6) {
                if isSelected { KSignalDot(size: 6) }
                if let symbol { Image(systemName: symbol).font(.subheadline) }
                Text(verbatim: title).font(KFont.secondary.weight(isSelected ? .semibold : .regular))
            }
            .foregroundStyle(isSelected ? Color.kInkInverse : Color.kInk)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(Capsule().fill(isSelected ? Color.kInk : Color.kSurface))
            .overlay(Capsule().strokeBorder(isSelected ? Color.clear : Color.kHairline, lineWidth: Kjerne.Stroke.regular))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A section title on custom screens.
struct SectionTitle: View {
    let title: String
    var detail: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: title).font(KFont.headline).foregroundStyle(Color.kInk)
            Spacer()
            if let detail {
                Text(verbatim: detail).font(KFont.footnote).foregroundStyle(Color.kSecondaryInk)
            }
        }
    }
}

// MARK: - Video

/// A looping video. Muted by default (grids), with sound for full screen.
struct LoopingVideo: UIViewRepresentable {
    let url: URL
    var muted = true
    var fill = true

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.configure(url: url, muted: muted, fill: fill)
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {
        view.configure(url: url, muted: muted, fill: fill)
    }

    static func dismantleUIView(_ view: PlayerView, coordinator: ()) {
        view.stop()
    }

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        private var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
        private var player: AVQueuePlayer?
        private var looper: AVPlayerLooper?
        private var currentURL: URL?

        func configure(url: URL, muted: Bool, fill: Bool) {
            playerLayer.videoGravity = fill ? .resizeAspectFill : .resizeAspect
            if currentURL != url {
                currentURL = url
                let item = AVPlayerItem(url: url)
                let player = AVQueuePlayer()
                looper = AVPlayerLooper(player: player, templateItem: item)
                self.player = player
                playerLayer.player = player
                if !muted { try? AVAudioSession.sharedInstance().setCategory(.playback) }
                player.play()
            }
            player?.isMuted = muted
        }

        func stop() {
            player?.pause()
            player = nil
            looper = nil
        }
    }
}

/// A rounded video frame in the given aspect ratio.
struct VideoFrame: View {
    let url: URL?
    var aspect: CGFloat = 9 / 16
    var muted = true

    var body: some View {
        RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
            .fill(Color.kFill)
            .aspectRatio(aspect, contentMode: .fit)
            .overlay {
                if let url {
                    LoopingVideo(url: url, muted: muted)
                } else {
                    ProgressView()
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous))
    }
}

/// System share sheet.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

extension URL: Identifiable {
    public var id: String { absoluteString }
}
