import Foundation

/// Everything that describes one video. Shared by Make, Inspiration and History.
struct Recipe: Codable, Hashable {
    var crew: [Pet] = [Pet.builtIn[0], Pet.builtIn[5]]
    var moveID: String = Move.all[0].id
    var sceneID: String = DanceScene.all[0].id
    var lookID: String = "none"
    var momentID: String?
    var songID: String = Song.all[0].id
    var format: VideoFormat = .story
    /// Text the user typed into the prompt slots, by slot id.
    var slots: [String: String] = [:]
    /// Two team colour ids for Game day.
    var teamColors: [String] = ["red", "white"]

    init() {}

    enum CodingKeys: String, CodingKey {
        case crew, moveID, sceneID, lookID, momentID, songID, format, slots, teamColors
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        crew = try c.decode([Pet].self, forKey: .crew)
        moveID = try c.decode(String.self, forKey: .moveID)
        sceneID = try c.decode(String.self, forKey: .sceneID)
        lookID = try c.decodeIfPresent(String.self, forKey: .lookID) ?? "none"
        momentID = try c.decodeIfPresent(String.self, forKey: .momentID)
        songID = try c.decode(String.self, forKey: .songID)
        format = try c.decode(VideoFormat.self, forKey: .format)
        slots = try c.decodeIfPresent([String: String].self, forKey: .slots) ?? [:]
        teamColors = try c.decodeIfPresent([String].self, forKey: .teamColors) ?? ["red", "white"]
    }

    static let maxCrew = 3
    static let maxSlotLength = 20

    var move: Move { Move.find(moveID) }
    var scene: DanceScene { DanceScene.find(sceneID) }
    var look: Look { Look.find(lookID) }
    var moment: Moment? { Moment.find(momentID) }
    var song: Song { Song.find(songID) }

    mutating func apply(moment: Moment?) {
        momentID = moment?.id
        if let moment {
            songID = moment.songID
            sceneID = moment.sceneID
        }
    }

    func value(for slot: String) -> String? {
        let v = slots[slot]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return v.isEmpty ? nil : v
    }

    /// Slots that must be filled before the video can be made.
    var missingSlots: [PromptSlot] {
        (moment?.slots ?? []).filter { !$0.isOptional && value(for: $0.id) == nil }
    }

    var crewText: String {
        let names = crew.map(\.name)
        switch names.count {
        case 0: return "Your pets"
        case 1: return names[0]
        default: return names.dropLast().joined(separator: ", ") + " and " + names.last!
        }
    }

    /// The prompt as pieces, so the prompt card can show slots as tappable chips.
    var promptPieces: [PromptPiece] {
        var pieces: [PromptPiece] = []
        let template: String
        if let moment {
            template = moment.template
        } else {
            let wear = look.wear.isEmpty ? "" : " \(look.wear),"
            template = "{crew} standing on their hind legs,\(wear) \(move.action) \(scene.place). Cool and a little dorky, full body in view."
        }
        var rest = Substring(template)
        while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}") {
            if open > rest.startIndex { pieces.append(.text(String(rest[rest.startIndex..<open]))) }
            let key = String(rest[rest.index(after: open)..<close])
            if key == "crew" {
                pieces.append(.text(crewText))
            } else if let slot = moment?.slots.first(where: { $0.id == key }) {
                pieces.append(.slot(slot, value(for: key)))
            }
            rest = rest[rest.index(after: close)...]
        }
        if !rest.isEmpty { pieces.append(.text(String(rest))) }
        if moment?.usesTeamColors == true {
            let names = teamColors.map { TeamColor.find($0).name }.joined(separator: " and ")
            pieces.append(.text(" Shirts: \(names), plain, no logo."))
        }
        return pieces
    }

    var promptText: String {
        promptPieces.map { piece in
            switch piece {
            case .text(let t): t
            case .slot(let s, let v): v ?? "[\(s.placeholder)]"
            }
        }.joined()
    }

    /// Text the app draws on the finished video, with slots filled in.
    var signText: String? {
        guard var text = moment?.signText else { return nil }
        for slot in moment?.slots ?? [] {
            text = text.replacingOccurrences(of: "{\(slot.id)}", with: value(for: slot.id)?.uppercased() ?? "")
        }
        if let age = value(for: "age"), moment?.id == "birthday" { text += " \(age)" }
        return text.trimmingCharacters(in: .whitespaces)
    }
}

enum PromptPiece: Hashable {
    case text(String)
    case slot(PromptSlot, String?)
}
