import SwiftUI

// Everything the user can pick on the Make screen. Ids are sent to the server,
// which owns the real prompt text. The app shows a readable version of the prompt.

enum Species: String, Codable, Hashable {
    case cat, dog

    var symbol: String { self == .cat ? "cat" : "dog" }
}

/// A pet in the crew: one of the six built-in characters, or the user's own pet.
struct Pet: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var species: Species
    /// Short look description used in the prompt ("orange tabby cat").
    var look: String
    /// Hex colour used for the placeholder portrait.
    var tint: UInt32
    /// File name of the user's photo (in the app's MyPets folder). Nil for built-in pets.
    var photoFile: String?

    var isBuiltIn: Bool { photoFile == nil }

    static let builtIn: [Pet] = [
        Pet(id: "biscuit", name: "Biscuit", species: .cat, look: "orange tabby cat", tint: 0xE8A25A),
        Pet(id: "noir", name: "Noir", species: .cat, look: "sleek black cat", tint: 0x2B2B2E),
        Pet(id: "mochi", name: "Mochi", species: .cat, look: "fluffy white cat", tint: 0xE9E4DA),
        Pet(id: "waffles", name: "Waffles", species: .dog, look: "corgi", tint: 0xD98E4A),
        Pet(id: "pepper", name: "Pepper", species: .dog, look: "pug", tint: 0xBFA88A),
        Pet(id: "duke", name: "Duke", species: .dog, look: "golden retriever", tint: 0xD9B36C),
    ]

    static func builtIn(_ id: String) -> Pet? { builtIn.first { $0.id == id } }
}

struct Move: Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String
    /// Readable description, shown in "Your prompt".
    let action: String

    static let all: [Move] = [
        Move(id: "hiphop", title: "Hip-hop bounce", symbol: "figure.dance", action: "bouncing to a hip-hop beat"),
        Move(id: "shuffle", title: "Dorky shuffle", symbol: "shoeprints.fill", action: "doing a goofy side-to-side shuffle"),
        Move(id: "dig", title: "Dig dig dig", symbol: "hands.and.sparkles", action: "digging to the beat, paws flying"),
        Move(id: "moonwalk", title: "Moonwalk strut", symbol: "figure.walk", action: "strutting and moonwalking"),
        Move(id: "robot", title: "Robot", symbol: "gearshape.2", action: "doing the robot"),
        Move(id: "victory", title: "Victory dance", symbol: "trophy", action: "doing a victory dance"),
        Move(id: "conga", title: "Conga line", symbol: "person.3", action: "dancing in a conga line"),
        Move(id: "sprinkler", title: "Sprinkler", symbol: "drop", action: "doing the sprinkler"),
        Move(id: "formation", title: "Line-up", symbol: "person.3.sequence", action: "standing in a tight line, dancing in sync"),
        Move(id: "selfie", title: "Selfie", symbol: "camera", action: "taking a selfie, then dancing into the frame"),
    ]

    static func find(_ id: String) -> Move { all.first { $0.id == id } ?? all[0] }
}

struct DanceScene: Identifiable, Hashable {
    let id: String
    let title: String
    let place: String
    let tint: UInt32

    static let all: [DanceScene] = [
        DanceScene(id: "livingroom", title: "Living room", place: "in a cosy living room", tint: 0xE6DCCB),
        DanceScene(id: "bathroom", title: "Bathroom", place: "in a bright bathroom", tint: 0xDCE3E6),
        DanceScene(id: "studio", title: "Studio", place: "in a clean photo studio", tint: 0xEDEDED),
        DanceScene(id: "backyard", title: "Backyard", place: "in a sunny backyard", tint: 0xB9D7A0),
        DanceScene(id: "beach", title: "Beach", place: "on a beach at sunset", tint: 0xF2C98B),
        DanceScene(id: "disco", title: "Disco", place: "on a disco dance floor", tint: 0x6B4BA8),
        DanceScene(id: "kitchen", title: "Kitchen", place: "in a cosy kitchen", tint: 0xE5D2B8),
        DanceScene(id: "snow", title: "Snow", place: "in fresh snow", tint: 0xDDE8F2),
    ]

    static func find(_ id: String) -> DanceScene { all.first { $0.id == id } ?? all[0] }
}

/// What the pets wear. Inspired by the user's references: small, funny props, never a brand.
struct Look: Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String
    /// Readable, shown in "Your prompt". Empty for no outfit.
    let wear: String

    static let all: [Look] = [
        Look(id: "none", title: "As they are", symbol: "pawprint", wear: ""),
        Look(id: "cool", title: "Sunglasses & chain", symbol: "sunglasses", wear: "wearing sunglasses and a gold chain"),
        Look(id: "hoodie", title: "Hoodies", symbol: "tshirt", wear: "wearing black hoodies"),
        Look(id: "beanie", title: "Beanies", symbol: "hat.widebrim", wear: "wearing knitted beanies"),
        Look(id: "spa", title: "Shower caps", symbol: "shower", wear: "wearing shower caps and fluffy slippers"),
        Look(id: "party", title: "Party hats", symbol: "party.popper", wear: "wearing party hats"),
    ]

    static func find(_ id: String) -> Look { all.first { $0.id == id } ?? all[0] }
}

/// A fill-in slot in a moment's prompt, like "add favorite team here".
struct PromptSlot: Identifiable, Hashable {
    let id: String
    let placeholder: String
    var isOptional = false
}

struct Moment: Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String
    let songID: String
    let sceneID: String
    /// Readable prompt with slots written as {slotID}. {crew} is replaced with the pets.
    let template: String
    let slots: [PromptSlot]
    /// Big text the app puts on the video (a sign). Slots allowed.
    let signText: String?
    /// When true the user picks two shirt colours.
    let usesTeamColors: Bool

    static let all: [Moment] = [
        Moment(id: "gameday", title: "Game day", symbol: "soccerball", songID: "goal-goal-goal", sceneID: "backyard",
               template: "{crew} in {team} shirts, cheering and jumping because {team} just won. One holds a scarf, one lifts a trophy.",
               slots: [PromptSlot(id: "team", placeholder: "add favorite team here")],
               signText: "WE WON!", usesTeamColors: true),
        Moment(id: "birthday", title: "Happy birthday", symbol: "birthday.cake", songID: "birthday-bop", sceneID: "studio",
               template: "{crew} at a birthday party for {name}. One holds a HAPPY BIRTHDAY sign, one blows a party whistle, one wears birthday glasses and holds a balloon. Confetti.",
               slots: [PromptSlot(id: "name", placeholder: "add name here"),
                       PromptSlot(id: "age", placeholder: "add age", isOptional: true)],
               signText: "HAPPY BIRTHDAY {name}", usesTeamColors: false),
        Moment(id: "congrats", title: "Congrats", symbol: "graduationcap", songID: "paws-up", sceneID: "studio",
               template: "{crew} celebrating {what} with party hats and a big CONGRATS sign.",
               slots: [PromptSlot(id: "what", placeholder: "add what for")],
               signText: "CONGRATS!", usesTeamColors: false),
        Moment(id: "christmas", title: "Merry Christmas", symbol: "snowflake", songID: "jingle-paws", sceneID: "snow",
               template: "{crew} in Christmas sweaters and santa hats, dancing in a conga line.",
               slots: [], signText: "MERRY CHRISTMAS", usesTeamColors: false),
        Moment(id: "newyear", title: "Happy New Year", symbol: "sparkles", songID: "paws-up", sceneID: "disco",
               template: "{crew} in shiny party outfits with fireworks behind them.",
               slots: [], signText: "HAPPY NEW YEAR", usesTeamColors: false),
        Moment(id: "friday", title: "Friday mood", symbol: "sunglasses", songID: "wiggle-wiggle-woof", sceneID: "beach",
               template: "{crew} in sunglasses, dancing like it is Friday.",
               slots: [], signText: "FRIDAY!", usesTeamColors: false),
        Moment(id: "getwell", title: "Get well soon", symbol: "bandage", songID: "snack-snack-dance", sceneID: "kitchen",
               template: "{crew} bringing soup and flowers to {name}, dancing gently.",
               slots: [PromptSlot(id: "name", placeholder: "add name here")],
               signText: "GET WELL SOON", usesTeamColors: false),
        Moment(id: "love", title: "Love you", symbol: "heart", songID: "meow-meow-bounce", sceneID: "studio",
               template: "{crew} dancing with heart balloons for {name}.",
               slots: [PromptSlot(id: "name", placeholder: "add name here")],
               signText: "LOVE YOU {name}", usesTeamColors: false),
    ]

    static func find(_ id: String?) -> Moment? { all.first { $0.id == id } }
}

struct Song: Identifiable, Hashable {
    let id: String
    let title: String
    let bpm: Int
    var vibe: String { bpm < 115 ? "Chill" : (bpm < 124 ? "Bouncy" : "Hype") }
    var url: URL? { Bundle.main.url(forResource: id, withExtension: "m4a") }

    // Placeholder tracks for now. The 24 final songs with vocals are made with ElevenLabs Music
    // and dropped into the Songs folder with the same names.
    static let all: [Song] = [
        Song(id: "wiggle-wiggle-woof", title: "Wiggle Wiggle Woof", bpm: 124),
        Song(id: "snack-snack-dance", title: "Snack Snack Dance", bpm: 120),
        Song(id: "paws-up", title: "Paws Up!", bpm: 128),
        Song(id: "dig-dig-dig", title: "Dig Dig Dig", bpm: 110),
        Song(id: "meow-meow-bounce", title: "Meow Meow Bounce", bpm: 118),
        Song(id: "birthday-bop", title: "Birthday Bop", bpm: 122),
        Song(id: "goal-goal-goal", title: "Goal Goal Goal", bpm: 126),
        Song(id: "jingle-paws", title: "Jingle Paws", bpm: 116),
    ]

    static func find(_ id: String) -> Song { all.first { $0.id == id } ?? all[0] }
}

enum VideoFormat: String, Codable, CaseIterable, Hashable {
    case story, post, square, wide

    var title: String {
        switch self {
        case .story: "Story"
        case .post: "Post"
        case .square: "Square"
        case .wide: "Wide"
        }
    }

    var ratioText: String {
        switch self {
        case .story: "9:16"
        case .post: "4:5"
        case .square: "1:1"
        case .wide: "16:9"
        }
    }

    var size: CGSize {
        switch self {
        case .story: CGSize(width: 1080, height: 1920)
        case .post: CGSize(width: 1080, height: 1350)
        case .square: CGSize(width: 1080, height: 1080)
        case .wide: CGSize(width: 1920, height: 1080)
        }
    }

    var aspect: CGFloat { size.width / size.height }
}

/// Team shirt colours the user can pick for Game day.
struct TeamColor: Identifiable, Hashable {
    let id: String
    let name: String
    let hex: UInt32

    static let all: [TeamColor] = [
        TeamColor(id: "red", name: "red", hex: 0xC8102E),
        TeamColor(id: "white", name: "white", hex: 0xF5F5F5),
        TeamColor(id: "blue", name: "blue", hex: 0x1C4AA8),
        TeamColor(id: "skyblue", name: "sky blue", hex: 0x6CABDD),
        TeamColor(id: "yellow", name: "yellow", hex: 0xF4C430),
        TeamColor(id: "green", name: "green", hex: 0x1E7B3C),
        TeamColor(id: "black", name: "black", hex: 0x151515),
        TeamColor(id: "orange", name: "orange", hex: 0xF0782D),
        TeamColor(id: "purple", name: "purple", hex: 0x5B2A86),
        TeamColor(id: "claret", name: "claret", hex: 0x7A263A),
    ]

    static func find(_ id: String) -> TeamColor { all.first { $0.id == id } ?? all[0] }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
