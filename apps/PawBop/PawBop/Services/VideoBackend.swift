import Foundation
import UIKit

/// Makes the silent dance clip. The song is added on the iPhone afterwards.
protocol VideoBackend {
    /// Returns a local file URL of a silent .mp4 clip.
    func makeClip(recipe: Recipe, photos: [String: Data], progress: @escaping @Sendable (Double) -> Void) async throws -> URL
}

enum VideoError: LocalizedError {
    case server(String)
    case noCredits
    case timedOut

    var errorDescription: String? {
        switch self {
        case .server(let message): message
        case .noCredits: "You have no videos left."
        case .timedOut: "The video took too long."
        }
    }
}

enum Backend {
    static var current: VideoBackend {
        if let url = AppConfig.serverURL { return RemoteBackend(baseURL: url) }
        return MockBackend()
    }
}

// MARK: - Placeholder backend

/// Makes a simple placeholder animation on the iPhone: the pets bounce on the beat.
/// Lets the whole app be tested before the AI accounts exist.
struct MockBackend: VideoBackend {
    var seconds: Double = AppConfig.clipSeconds
    var simulatedWait: Double = 3

    func makeClip(recipe: Recipe, photos: [String: Data], progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        let steps = 10
        for i in 0..<steps {
            try await Task.sleep(nanoseconds: UInt64(simulatedWait / Double(steps) * 1_000_000_000))
            progress(Double(i + 1) / Double(steps) * 0.5)
        }
        let images = photos.compactMapValues { UIImage(data: $0) }
        return try await PlaceholderRenderer.render(recipe: recipe, photos: images, seconds: seconds) { p in
            progress(0.5 + p * 0.5)
        }
    }
}

// MARK: - Real backend (Cloudflare Worker)

/// Talks to the PawBop server. The server holds the AI keys; the app never does.
struct RemoteBackend: VideoBackend {
    let baseURL: URL

    struct JobRequest: Encodable {
        let crew: [CrewMember]
        let moveID: String
        let sceneID: String
        let lookID: String
        let momentID: String?
        let format: String
        let slots: [String: String]
        let teamColors: [String]
        let transactions: [String]
        let appAccountToken: String
    }

    struct CrewMember: Encodable {
        let id: String
        let species: String
        let look: String
        /// Base64 JPEG, only for the user's own pets.
        let photo: String?
    }

    struct JobResponse: Decodable {
        let id: String?
        let status: String
        let videoURL: URL?
        let remaining: Int?
        let error: String?
    }

    func makeClip(recipe: Recipe, photos: [String: Data], progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        let transactions = await MainActor.run { Session.shared.purchases?.signedTransactions ?? [] }
        let body = JobRequest(
            crew: recipe.crew.map { pet in
                CrewMember(id: pet.id, species: pet.species.rawValue, look: pet.look,
                           photo: photos[pet.id]?.base64EncodedString())
            },
            moveID: recipe.moveID, sceneID: recipe.sceneID, lookID: recipe.lookID, momentID: recipe.momentID,
            format: recipe.format.rawValue, slots: recipe.slots, teamColors: recipe.teamColors,
            transactions: transactions, appAccountToken: Session.installID
        )
        var request = URLRequest(url: baseURL.appendingPathComponent("jobs"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        let (data, _) = try await URLSession.shared.data(for: request)
        let job = try JSONDecoder().decode(JobResponse.self, from: data)
        if let remaining = job.remaining { await MainActor.run { Session.shared.credits?.setFromServer(remaining) } }
        if job.status == "no_credits" { throw VideoError.noCredits }
        guard let id = job.id else { throw VideoError.server(job.error ?? "Something went wrong.") }
        progress(0.1)

        // Poll every 4 seconds for up to 5 minutes.
        for attempt in 0..<75 {
            try await Task.sleep(nanoseconds: 4_000_000_000)
            progress(min(0.95, 0.1 + Double(attempt) * 0.012))
            let (pollData, _) = try await URLSession.shared.data(from: baseURL.appendingPathComponent("jobs/\(id)"))
            let status = try JSONDecoder().decode(JobResponse.self, from: pollData)
            switch status.status {
            case "done":
                guard let videoURL = status.videoURL else { throw VideoError.server("Missing video.") }
                let (file, _) = try await URLSession.shared.download(from: videoURL)
                let dest = FileManager.default.temporaryDirectory.appendingPathComponent("\(id).mp4")
                try? FileManager.default.removeItem(at: dest)
                try FileManager.default.moveItem(at: file, to: dest)
                if let remaining = status.remaining { await MainActor.run { Session.shared.credits?.setFromServer(remaining) } }
                progress(1)
                return dest
            case "failed":
                if let remaining = status.remaining { await MainActor.run { Session.shared.credits?.setFromServer(remaining) } }
                throw VideoError.server(status.error ?? "Something went wrong.")
            default:
                continue
            }
        }
        throw VideoError.timedOut
    }
}

/// Small shared handles so the backend can reach the stores.
@MainActor
final class Session {
    static let shared = Session()
    weak var purchases: PurchaseManager?
    weak var credits: CreditStore?

    /// A random id for this install. Not tied to the person. Used to limit abuse on the server.
    nonisolated static var installID: String {
        let key = "installID"
        if let id = UserDefaults.standard.string(forKey: key) { return id }
        let id = UUID().uuidString
        UserDefaults.standard.set(id, forKey: key)
        return id
    }
}
