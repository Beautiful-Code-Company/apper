import Foundation

enum WineType: String, Codable, CaseIterable, Identifiable {
    case red = "Red", white = "White", rose = "Rosé", sparkling = "Sparkling", dessert = "Dessert"
    var id: String { rawValue }
    var shortName: String { self == .sparkling ? "Bubbly" : rawValue }
}

/// Four taste scales, 0 to 5. Same scales for the user's profile and for every wine.
struct Taste: Codable, Equatable {
    var body: Double
    var fresh: Double
    var tannin: Double
    var sweet: Double

    static let start = Taste(body: 3, fresh: 4, tannin: 3, sweet: 1)

    subscript(_ key: TasteKey) -> Double {
        get {
            switch key {
            case .body: return body
            case .fresh: return fresh
            case .tannin: return tannin
            case .sweet: return sweet
            }
        }
        set {
            switch key {
            case .body: body = newValue
            case .fresh: fresh = newValue
            case .tannin: tannin = newValue
            case .sweet: sweet = newValue
            }
        }
    }
}

enum TasteKey: String, CaseIterable, Identifiable {
    case body, fresh, tannin, sweet
    var id: String { rawValue }

    var name: String {
        switch self {
        case .body: return "Body"
        case .fresh: return "Freshness"
        case .tannin: return "Tannin"
        case .sweet: return "Sweetness"
        }
    }
    /// What the word means, in everyday language.
    var plain: String {
        switch self {
        case .body: return "How heavy the wine feels in your mouth."
        case .fresh: return "How zesty and mouth-watering it tastes. Wine people call this acidity."
        case .tannin: return "The drying feeling on your gums and tongue. Only in red wine."
        case .sweet: return "How much sugar you can taste."
        }
    }
    var example: String {
        switch self {
        case .body: return "Light is like skimmed milk. Full is like cream."
        case .fresh: return "Soft is like a ripe pear. Crisp is like a green apple."
        case .tannin: return "Smooth is like milk chocolate. Grippy is like strong black tea."
        case .sweet: return "Most table wines are dry. Dessert wines are sweet."
        }
    }
    var low: String {
        switch self {
        case .body: return "Light"
        case .fresh: return "Soft"
        case .tannin: return "Smooth"
        case .sweet: return "Dry"
        }
    }
    var high: String {
        switch self {
        case .body: return "Full"
        case .fresh: return "Crisp"
        case .tannin: return "Grippy"
        case .sweet: return "Sweet"
        }
    }
    static func keys(for type: WineType) -> [TasteKey] {
        type == .red ? [.body, .fresh, .tannin, .sweet] : [.body, .fresh, .sweet]
    }
}

enum PriceLevel: Int, Codable, CaseIterable, Identifiable, Comparable {
    case budget = 1, mid, premium, luxury
    var id: Int { rawValue }
    var name: String {
        switch self {
        case .budget: return "Budget"
        case .mid: return "Mid"
        case .premium: return "Premium"
        case .luxury: return "Luxury"
        }
    }
    static func < (a: PriceLevel, b: PriceLevel) -> Bool { a.rawValue < b.rawValue }
}

/// A wine in a store's range.
struct Wine: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let type: WineType
    let region: String
    let country: String
    let vintage: Int?
    let grapes: [String]
    let price: PriceLevel
    let taste: Taste
    let food: [String]
    let popularRank: Int
    let isNew: Bool
    let abv: Double
    let size: String
    let organic: Bool
    let natural: Bool
    let vegan: Bool
    let itemNumber: String

    static func == (a: Wine, b: Wine) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }

    var vintageText: String { vintage.map(String.init) ?? "NV" }

    var styles: [String] {
        var s: [String] = []
        if taste.body <= 2 && taste.fresh >= 4 { s.append("Light & fresh") }
        if (type == .red && taste.tannin <= 2) || (type != .red && taste.fresh <= 3) { s.append("Smooth & fruity") }
        if taste.body >= 4 { s.append("Bold & rich") }
        if type == .red && taste.tannin >= 4 { s.append("Firm & structured") }
        if taste.sweet >= 3 { s.append("Sweet") }
        return s
    }

    var occasions: [String] {
        var o: [String] = []
        if price <= .budget { o.append("Weeknight") }
        if price == .mid || price == .premium { o.append("Dinner party") }
        if (type == .red && taste.body >= 4) || type == .rose { o.append("Barbecue") }
        if type == .sparkling { o.append("Celebration") }
        if price >= .premium { o.append("Gift") }
        if food.contains("Aperitif") { o.append("Aperitif") }
        return o
    }

    var alcoholBand: String {
        abv < 12 ? "Lighter (under 12%)" : (abv <= 14 ? "Medium (12–14%)" : "Higher (over 14%)")
    }
}

/// A wine style the AI suggests when no store is used. Can be found in most wine shops.
struct StyleSuggestion: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let country: String
    let note: String
    let type: WineType
    let price: PriceLevel
    let taste: Taste

    static func == (a: StyleSuggestion, b: StyleSuggestion) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}
