import AVFoundation

/// The only app sound is "video ready". Song previews use their own player.
enum Sounds {
    private static var player: AVAudioPlayer?

    static func playDone() {
        guard let url = Bundle.main.url(forResource: "done", withExtension: "m4a") else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.play()
    }
}

/// Plays a short preview of a song on the Make screen.
@MainActor
final class SongPreview: ObservableObject {
    @Published private(set) var playingID: String?
    private var player: AVAudioPlayer?
    private var stopTask: Task<Void, Never>?

    func toggle(_ song: Song) {
        if playingID == song.id { stop(); return }
        guard let url = song.url else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.play()
        playingID = song.id
        stopTask?.cancel()
        stopTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    func stop() {
        player?.stop()
        player = nil
        playingID = nil
        stopTask?.cancel()
    }
}
