import Foundation

/// Answers questions like "something fresh for salmon, mid price".
/// Works on the iPhone by reading the question for type, price and food.
/// When the Sipwise server is connected, the question goes to Sipwise AI instead, which picks from the same range.
struct AskAnswer: Identifiable {
    let id = UUID()
    let question: String
    let text: String
    let picks: [Pick]
}

@MainActor
enum AskEngine {
    static func answer(_ question: String, state: AppState) -> AskAnswer {
        let q = question.lowercased()
        let type: WineType = has(q, ["red", "pizza", "steak", "lamb", "beef", "burger", "barbecue", "bbq"]) ? .red
            : has(q, ["bubbl", "sparkl", "champ", "cava", "prosecco", "party", "celebrat"]) ? .sparkling
            : has(q, ["rosé", "rose"]) ? .rose
            : has(q, ["dessert", "sweet", "cheese board"]) ? .dessert
            : .white
        let price: PriceLevel? = has(q, ["budget", "cheap", "under", "weeknight"]) ? .budget
            : has(q, ["luxury", "splurge"]) ? .luxury
            : has(q, ["premium", "gift", "special"]) ? .premium
            : has(q, ["mid"]) ? .mid
            : nil
        let food: String? = has(q, ["salmon", "fish", "sushi", "shellfish", "seafood", "cod"]) ? "Fish"
            : has(q, ["chicken", "turkey", "poultry"]) ? "Poultry"
            : has(q, ["pizza", "veg", "pasta"]) ? "Vegetarian"
            : has(q, ["steak", "lamb", "beef", "meat", "burger"]) ? "Meat"
            : has(q, ["cheese"]) ? "Cheese"
            : nil

        var picks: [Pick] = []
        if state.usesStore {
            var c = state.catalog.filter { $0.type == type && state.likes[$0.id] != -1 }
            if let price { c = c.filter { abs($0.price.rawValue - price.rawValue) <= (price == .budget ? 0 : 1) } }
            if let food {
                let withFood = c.filter { $0.food.contains(food) }
                if !withFood.isEmpty { c = withFood }
            }
            picks = c.map { Pick.wine($0, state.match($0.taste, type: $0.type)) }
                .sorted { $0.match > $1.match }
            picks = Array(picks.prefix(3))
        }
        if picks.isEmpty && state.usesAI {
            var s = state.styles.filter { $0.type == type }
            if let price { s = s.filter { $0.price == price || $0.price.rawValue == price.rawValue + 1 } }
            picks = Array(s.map { Pick.style($0, state.match($0.taste, type: $0.type)) }.sorted { $0.match > $1.match }.prefix(3))
        }

        let kind = type == .sparkling ? "sparkling wines" : type.rawValue.lowercased() + " wines"
        let text: String
        if picks.isEmpty {
            text = state.usesStore || state.usesAI
                ? "Nothing fits that right now. Try another price level."
                : "Turn on Vinmonopolet or Sipwise AI in Settings to get picks."
        } else if case .wine = picks[0] {
            var t = "\(picks.count) \(kind) from Vinmonopolet"
            if let food { t += " that go with \(food.lowercased())" }
            if let price { t += ", \(price.name.lowercased()) price level" }
            text = t + ":"
        } else {
            text = "Here are \(picks.count) \(kind) that fit, easy to find in most wine shops:"
        }
        return AskAnswer(question: question, text: text, picks: picks)
    }

    private static func has(_ q: String, _ words: [String]) -> Bool { words.contains { q.contains($0) } }
}
