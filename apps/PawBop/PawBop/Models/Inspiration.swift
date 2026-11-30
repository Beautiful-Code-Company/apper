import Foundation

/// A ready-made example in the Inspiration tab.
struct InspirationItem: Identifiable, Hashable {
    enum Filter: String, CaseIterable, Hashable {
        case all, cats, dogs, moments
        var title: String {
            switch self {
            case .all: "All"
            case .cats: "Cats"
            case .dogs: "Dogs"
            case .moments: "Moments"
            }
        }
    }

    let id: String
    let title: String
    let recipe: Recipe
    /// When the server is live, the 5-second example comes from here. Until then the
    /// app makes a placeholder on the iPhone.
    var remoteURL: URL?

    func matches(_ filter: Filter) -> Bool {
        switch filter {
        case .all: true
        case .cats: recipe.crew.allSatisfy { $0.species == .cat }
        case .dogs: recipe.crew.allSatisfy { $0.species == .dog }
        case .moments: recipe.momentID != nil
        }
    }

    private static func pets(_ ids: String...) -> [Pet] { ids.compactMap { Pet.builtIn($0) } }

    private static func make(_ id: String, _ title: String, crew: [Pet], move: String = "hiphop",
                             scene: String = "studio", moment: String? = nil, song: String? = nil,
                             slots: [String: String] = [:], colors: [String] = ["red", "white"]) -> InspirationItem {
        var r = Recipe()
        r.crew = crew
        r.moveID = move
        r.sceneID = scene
        if let m = Moment.find(moment) { r.apply(moment: m) }
        if let song { r.songID = song }
        r.slots = slots
        r.teamColors = colors
        return InspirationItem(id: id, title: title, recipe: r)
    }

    static let all: [InspirationItem] = [
        make("we-won", "We won!", crew: pets("biscuit", "noir", "mochi"), moment: "gameday",
             slots: ["team": "Your team"], colors: ["red", "white"]),
        make("bday-crew", "Birthday crew", crew: pets("waffles", "biscuit", "pepper"), moment: "birthday",
             slots: ["name": "Anna"]),
        make("dig-party", "Dig dig dig", crew: pets("waffles", "duke"), move: "dig", scene: "backyard", song: "dig-dig-dig"),
        make("disco-cats", "Disco cats", crew: pets("noir", "mochi"), move: "robot", scene: "disco", song: "paws-up"),
        make("game-blue", "Match day", crew: pets("duke", "pepper"), moment: "gameday",
             slots: ["team": "Blues"], colors: ["blue", "white"]),
        make("friday", "Friday mood", crew: pets("pepper"), moment: "friday"),
        make("moonwalk", "Moonwalk strut", crew: pets("noir"), move: "moonwalk", scene: "studio", song: "wiggle-wiggle-woof"),
        make("xmas", "Christmas conga", crew: pets("biscuit", "waffles", "mochi"), moment: "christmas"),
        make("beach", "Beach shuffle", crew: pets("duke", "mochi"), move: "shuffle", scene: "beach", song: "snack-snack-dance"),
        make("bday-cat", "Cat birthday", crew: pets("mochi", "biscuit"), moment: "birthday", slots: ["name": "Max"]),
        make("sprinkler", "Sprinkler", crew: pets("waffles"), move: "sprinkler", scene: "backyard", song: "meow-meow-bounce"),
        make("love", "Love you", crew: pets("pepper", "noir"), moment: "love", slots: ["name": "Mom"]),
        make("newyear", "New Year", crew: pets("duke", "noir", "biscuit"), moment: "newyear"),
        make("congrats", "Congrats", crew: pets("biscuit", "duke"), moment: "congrats", slots: ["what": "the new job"]),
        make("kitchen", "Snack dance", crew: pets("pepper", "waffles"), move: "victory", scene: "kitchen", song: "snack-snack-dance"),
        make("snow", "Snow robot", crew: pets("mochi", "noir", "biscuit"), move: "robot", scene: "snow", song: "jingle-paws"),
    ]
}

/// Makes and caches the 5-second looping examples.
actor InspirationPreviews {
    static let shared = InspirationPreviews()
    private var running: [String: Task<URL?, Never>] = [:]

    func url(for item: InspirationItem) async -> URL? {
        let dest = Files.cache.appendingPathComponent("insp-\(item.id)-v1.mp4")
        if FileManager.default.fileExists(atPath: dest.path) { return dest }
        if let task = running[item.id] { return await task.value }
        let task = Task<URL?, Never> {
            do {
                if let remote = item.remoteURL {
                    let (file, _) = try await URLSession.shared.download(from: remote)
                    try FileManager.default.moveItem(at: file, to: dest)
                    return dest
                }
                let clip = try await PlaceholderRenderer.render(recipe: item.recipe, photos: [:], seconds: 5)
                let edits = EditSettings(songID: item.recipe.songID, trimEnd: 5, format: .story, watermark: false)
                try await VideoComposer.export(clip: clip, edits: edits, sign: item.recipe.signText, to: dest)
                try? FileManager.default.removeItem(at: clip)
                return dest
            } catch {
                return nil
            }
        }
        running[item.id] = task
        let result = await task.value
        running[item.id] = nil
        return result
    }
}
