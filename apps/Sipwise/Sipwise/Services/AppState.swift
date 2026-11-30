import Foundation
import SwiftUI

/// Discover filters. Nothing here is saved; filters start fresh each launch.
struct Filters: Equatable {
    enum Sort: String, CaseIterable { case match = "Best match", popular = "Popular now", new = "New" }
    enum Vintage: String, CaseIterable { case thisYear = "This year", lastThree = "Last 3 years", all = "All" }

    var type: WineType = .red
    var prices: Set<PriceLevel> = []
    var vintage: Vintage = .all
    var food: String? = nil
    var sort: Sort = .match
    var grapes: Set<String> = []
    var countries: Set<String> = []
    var styles: Set<String> = []
    var occasions: Set<String> = []
    var madeHow: Set<String> = []
    var alcohol: Set<String> = []
    var sizes: Set<String> = []

    var moreCount: Int {
        grapes.count + countries.count + styles.count + occasions.count + madeHow.count + alcohol.count + sizes.count
    }
    /// Filters that need store data (the AI style list has no such facts).
    var usesStoreOnlyFilters: Bool {
        !(styles.isEmpty && occasions.isEmpty && madeHow.isEmpty && alcohol.isEmpty && sizes.isEmpty)
    }

    mutating func clearMore() {
        grapes = []; countries = []; styles = []; occasions = []; madeHow = []; alcohol = []; sizes = []
    }
    mutating func clearAll() {
        let t = type
        self = Filters()
        type = t
    }

    static let foods = ["Meat", "Fish", "Poultry", "Vegetarian", "Cheese", "Aperitif"]
    static let styleOptions = ["Light & fresh", "Smooth & fruity", "Bold & rich", "Firm & structured", "Sweet"]
    static let occasionOptions = ["Weeknight", "Dinner party", "Barbecue", "Celebration", "Gift", "Aperitif"]
    static let madeHowOptions = ["Organic", "Natural wine", "Vegan"]
    static let alcoholOptions = ["Lighter (under 12%)", "Medium (12–14%)", "Higher (over 14%)"]
    static let sizeOptions = ["Bottle (75 cl)", "Half bottle", "Box (3 l)"]
}

/// A row in Discover: a wine at the store, or a style the AI suggests.
enum Pick: Identifiable {
    case wine(Wine, Int)
    case style(StyleSuggestion, Int)

    var id: String {
        switch self {
        case .wine(let w, _): return "w-" + w.id
        case .style(let s, _): return "s-" + s.id.uuidString
        }
    }
    var match: Int {
        switch self {
        case .wine(_, let m), .style(_, let m): return m
        }
    }
}

@MainActor
final class AppState: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var onboarded: Bool { didSet { defaults.set(onboarded, forKey: "onboarded") } }
    @Published var drinks: Set<WineType> { didSet { saveJSON(drinks.map(\.rawValue), "drinks") } }
    @Published var taste: Taste { didSet { saveJSON(taste, "taste") } }
    /// Wine id → 1 (liked) or -1 (not for me).
    @Published var likes: [String: Int] { didSet { saveJSON(likes, "likes") } }
    @Published var sources: Set<String> { didSet { saveJSON(Array(sources), "sources") } }
    @Published var darkMode: Bool { didSet { defaults.set(darkMode, forKey: "darkMode") } }
    @Published var filters = Filters()

    @Published private(set) var identifyUsed: Int
    @Published private(set) var askUsed: Int
    @Published private(set) var identifyToday: Int
    @Published private(set) var askToday: Int

    let catalog: [Wine] = DemoCatalog.wines
    let styles: [StyleSuggestion] = DemoCatalog.styles

    init() {
        onboarded = defaults.bool(forKey: "onboarded")
        darkMode = defaults.bool(forKey: "darkMode")
        drinks = Set((Self.loadJSON([String].self, "drinks") ?? ["Red", "White"]).compactMap(WineType.init(rawValue:)))
        taste = Self.loadJSON(Taste.self, "taste") ?? .start
        likes = Self.loadJSON([String: Int].self, "likes") ?? [:]
        sources = Set(Self.loadJSON([String].self, "sources") ?? DataSource.available.map(\.id))
        identifyUsed = defaults.integer(forKey: "identifyUsed")
        askUsed = defaults.integer(forKey: "askUsed")
        identifyToday = 0
        askToday = 0
        refreshDay()
        if let first = WineType.allCases.first(where: { drinks.contains($0) }) { filters.type = first }
    }

    // MARK: Sources

    var usesStore: Bool { sources.contains(DataSource.vinmonopolet) }
    var usesAI: Bool { sources.contains(DataSource.sipwiseAI) }
    var allAvailableOn: Bool { DataSource.available.allSatisfy { sources.contains($0.id) } }

    func toggleSource(_ id: String) {
        if sources.contains(id) { sources.remove(id) } else { sources.insert(id) }
    }
    func setAllSources(_ on: Bool) {
        sources = on ? Set(DataSource.available.map(\.id)) : []
    }

    // MARK: Taste

    /// The user's taste: their own sliders, pulled towards the wines they liked.
    var profile: Taste {
        var p = taste
        var n = 1.0
        for (id, v) in likes where v > 0 {
            guard let w = wine(id) else { continue }
            p.body += w.taste.body; p.fresh += w.taste.fresh; p.tannin += w.taste.tannin; p.sweet += w.taste.sweet
            n += 1
        }
        return Taste(body: p.body / n, fresh: p.fresh / n, tannin: p.tannin / n, sweet: p.sweet / n)
    }

    func match(_ t: Taste, type: WineType) -> Int {
        let p = profile
        var d = abs(p.body - t.body) + abs(p.fresh - t.fresh) + abs(p.sweet - t.sweet) * 1.4
        if type == .red { d += abs(p.tannin - t.tannin) }
        return max(38, min(98, Int((98 - d * 7.5).rounded())))
    }

    func reason(for w: Wine) -> String {
        let p = profile
        var parts: [String] = []
        if abs(p.fresh - w.taste.fresh) < 1 { parts.append("freshness") }
        if abs(p.body - w.taste.body) < 1 { parts.append("body") }
        if w.type == .red && abs(p.tannin - w.taste.tannin) < 1 { parts.append("tannin") }
        let what = parts.prefix(2).joined(separator: " and ")
        if !parts.isEmpty,
           let liked = likes.filter({ $0.value > 0 }).compactMap({ wine($0.key) }).first(where: { $0.type == w.type && $0.id != w.id }) {
            return "Similar \(what) to \(liked.name), which you liked."
        }
        if !parts.isEmpty { return "Matches the \(what) in your taste profile." }
        return "A step outside your usual style."
    }

    func wine(_ id: String) -> Wine? { catalog.first { $0.id == id } }

    func like(_ w: Wine) { likes[w.id] = likes[w.id] == 1 ? nil : 1; KHaptics.select() }
    func dislike(_ w: Wine) { likes[w.id] = likes[w.id] == -1 ? nil : -1; KHaptics.select() }

    // MARK: Discover

    func picks() -> [Pick] {
        let f = filters
        var list: [Pick] = []
        if usesStore {
            for w in catalog where w.type == f.type && likes[w.id] != -1 && passes(w, f) {
                list.append(.wine(w, match(w.taste, type: w.type)))
            }
        }
        if usesAI && (!usesStore || (f.sort == .match && !f.usesStoreOnlyFilters)) {
            for s in styles where s.type == f.type && (f.prices.isEmpty || f.prices.contains(s.price)) && passesText(s, f) {
                list.append(.style(s, match(s.taste, type: s.type) - (usesStore ? 6 : 0)))
            }
        }
        switch (usesStore, f.sort) {
        case (true, .popular):
            let pairs: [(Wine, Pick)] = list.compactMap { pick -> (Wine, Pick)? in
                if case .wine(let w, _) = pick { return (w, pick) }
                return nil
            }
            return pairs.sorted { $0.0.popularRank < $1.0.popularRank }.map { $0.1 }
        case (true, .new):
            return list.filter { pick -> Bool in
                if case .wine(let w, _) = pick { return w.isNew }
                return false
            }
            .sorted { $0.match > $1.match }
        default:
            return list.sorted { $0.match > $1.match }
        }
    }

    private func passes(_ w: Wine, _ f: Filters) -> Bool {
        if !f.prices.isEmpty && !f.prices.contains(w.price) { return false }
        let year = Calendar.current.component(.year, from: Date())
        switch f.vintage {
        case .all: break
        case .thisYear: guard let v = w.vintage, v >= year - 1 else { return false }
        case .lastThree: guard let v = w.vintage, v >= year - 3 else { return false }
        }
        if let food = f.food, !w.food.contains(food) { return false }
        if !f.grapes.isEmpty && !w.grapes.contains(where: { f.grapes.contains($0) }) { return false }
        if !f.countries.isEmpty && !f.countries.contains(w.country) { return false }
        if !f.styles.isEmpty && !w.styles.contains(where: { f.styles.contains($0) }) { return false }
        if !f.occasions.isEmpty && !w.occasions.contains(where: { f.occasions.contains($0) }) { return false }
        if f.madeHow.contains("Organic") && !w.organic { return false }
        if f.madeHow.contains("Natural wine") && !w.natural { return false }
        if f.madeHow.contains("Vegan") && !w.vegan { return false }
        if !f.alcohol.isEmpty && !f.alcohol.contains(w.alcoholBand) { return false }
        if !f.sizes.isEmpty && !f.sizes.contains(w.size) { return false }
        return true
    }

    private func passesText(_ s: StyleSuggestion, _ f: Filters) -> Bool {
        let text = (s.name + " " + s.country + " " + s.note).lowercased()
        if !f.grapes.isEmpty && !f.grapes.contains(where: { text.contains($0.lowercased()) }) { return false }
        if !f.countries.isEmpty && !f.countries.contains(where: { text.contains($0.lowercased()) }) { return false }
        if let food = f.food, food == "Aperitif", s.type == .red { return false }
        return true
    }

    var allGrapes: [String] { Array(Set(catalog.flatMap(\.grapes))).sorted() }
    var allCountries: [String] { Array(Set(catalog.map(\.country))).sorted() }

    // MARK: Usage limits

    func refreshDay() {
        let today = Self.dayKey()
        if defaults.string(forKey: "usageDay") != today {
            defaults.set(today, forKey: "usageDay")
            defaults.set(0, forKey: "identifyToday")
            defaults.set(0, forKey: "askToday")
        }
        identifyToday = defaults.integer(forKey: "identifyToday")
        askToday = defaults.integer(forKey: "askToday")
    }

    func canIdentify(isPro: Bool) -> Bool {
        refreshDay()
        return isPro ? identifyToday < AppConfig.proIdentifyPerDay : identifyUsed < AppConfig.freeIdentifyTotal
    }
    func canAsk(isPro: Bool) -> Bool {
        refreshDay()
        return isPro ? askToday < AppConfig.proAskPerDay : askUsed < AppConfig.freeAskTotal
    }
    func countIdentify() {
        identifyUsed += 1; identifyToday += 1
        defaults.set(identifyUsed, forKey: "identifyUsed"); defaults.set(identifyToday, forKey: "identifyToday")
    }
    func countAsk() {
        askUsed += 1; askToday += 1
        defaults.set(askUsed, forKey: "askUsed"); defaults.set(askToday, forKey: "askToday")
    }
    var freeIdentifyLeft: Int { max(0, AppConfig.freeIdentifyTotal - identifyUsed) }

    func resetAll() {
        for key in ["onboarded", "drinks", "taste", "likes", "sources"] { defaults.removeObject(forKey: key) }
        onboarded = false
        taste = .start
        likes = [:]
        sources = Set(DataSource.available.map(\.id))
        drinks = [.red, .white]
    }

    // MARK: Storage helpers

    private func saveJSON<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }
    private static func loadJSON<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
    private static func dayKey() -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }
}
