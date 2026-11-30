import Foundation

/// What Sipwise knows about a bottle after reading its label.
struct IdentifyResult: Identifiable {
    let id = UUID()
    var name: String
    var region: String?
    var country: String?
    var grapes: [String]
    var type: WineType
    var vintage: Int?
    var taste: Taste
    var price: PriceLevel?
    var food: String
    var serveAt: String
    var drinkWindow: String
    var about: String?
    var confidence: Confidence
    var storeWine: Wine?
    var barcode: String?

    enum Confidence: String { case high = "High", medium = "Medium", low = "Low" }
}

/// Turns the text on a label into a description of the wine.
/// 1. Look for the bottle in the store range (name or barcode).
/// 2. Otherwise use grape and region facts from open data.
/// When the Sipwise server is connected, the label photo also goes to Sipwise AI for a fuller answer.
enum Identifier {
    static func identify(lines: [String], barcode: String?, catalog: [Wine]) -> IdentifyResult? {
        let all = lines.joined(separator: " ")
        let text = all.lowercased()
        guard text.count >= 3 else { return nil }

        let vintage = findVintage(in: all)

        // 1. A wine in the store range whose name words appear on the label.
        if let wine = bestStoreMatch(text: text, catalog: catalog) {
            return IdentifyResult(
                name: wine.name, region: wine.region, country: wine.country, grapes: wine.grapes,
                type: wine.type, vintage: vintage ?? wine.vintage, taste: wine.taste, price: wine.price,
                food: wine.food.joined(separator: ", "), serveAt: serveAt(wine.type),
                drinkWindow: drinkWindow(wine.type, taste: wine.taste),
                about: WineKnowledge.regions.first { r in r.aliases.contains { text.contains($0) } }?.note,
                confidence: .high, storeWine: wine, barcode: barcode)
        }

        // 2. Grapes and region from the label text.
        let grapes = WineKnowledge.grapes.filter { g in g.aliases.contains { text.contains($0) } }
        let region = WineKnowledge.regions.first { r in r.aliases.contains { text.contains($0) } }
        let grapeNames = !grapes.isEmpty ? grapes.map(\.name) : (region?.grapes ?? [])
        let type = detectType(text) ?? region?.type ?? grapes.first?.type ?? .red

        guard !grapes.isEmpty || region != nil else {
            // We read text but know nothing about it. Still show the name and year we found.
            let name = labelName(lines) ?? "Unknown wine"
            return IdentifyResult(
                name: name, region: nil, country: nil, grapes: [], type: type, vintage: vintage,
                taste: Taste(body: 3, fresh: 3, tannin: type == .red ? 3 : 0, sweet: 1), price: nil,
                food: "", serveAt: serveAt(type), drinkWindow: "", about: nil, confidence: .low,
                storeWine: nil, barcode: barcode)
        }

        var taste = averageTaste(grapes.isEmpty ? WineKnowledge.grapes.filter { grapeNames.contains($0.name) } : grapes)
            ?? Taste(body: 3, fresh: 3, tannin: type == .red ? 3 : 0, sweet: 1)
        if type != .red { taste.tannin = 0 }
        if type == .dessert || text.contains("auslese") || text.contains("spätlese") || text.contains("late harvest") { taste.sweet = max(taste.sweet, 4) }
        if text.contains("brut nature") || text.contains("trocken") || text.contains("extra brut") { taste.sweet = min(taste.sweet, 1) }

        let food = grapes.first?.food
            ?? WineKnowledge.grapes.first { grapeNames.contains($0.name) }?.food
            ?? defaultFood(type)
        return IdentifyResult(
            name: labelName(lines) ?? (region?.name ?? grapeNames.first ?? "This wine"),
            region: region?.name, country: region?.country, grapes: grapeNames, type: type, vintage: vintage,
            taste: taste, price: region?.price, food: food, serveAt: serveAt(type),
            drinkWindow: drinkWindow(type, taste: taste), about: region?.note,
            confidence: (region != nil && !grapes.isEmpty) ? .high : .medium,
            storeWine: nil, barcode: barcode)
    }

    // MARK: Helpers

    private static func bestStoreMatch(text: String, catalog: [Wine]) -> Wine? {
        let ignore: Set<String> = ["domaine", "château", "chateau", "bodega", "bodegas", "weingut", "tenuta", "cantina", "quinta", "casa", "finca", "the", "de", "des", "du", "la", "le", "di", "do", "da", "&", "and", "box", "half", "bottle", "(3", "l)"]
        var best: (Wine, Double)?
        for w in catalog {
            let words = w.name.lowercased().split(separator: " ").map(String.init).filter { $0.count > 2 && !ignore.contains($0) }
            guard !words.isEmpty else { continue }
            let hits = words.filter { text.contains($0) }.count
            let share = Double(hits) / Double(words.count)
            if share >= 0.6, share > (best?.1 ?? 0) { best = (w, share) }
        }
        return best?.0
    }

    private static func findVintage(in text: String) -> Int? {
        let year = Calendar.current.component(.year, from: Date())
        let pattern = try? NSRegularExpression(pattern: "\\b(19[5-9][0-9]|20[0-9][0-9])\\b")
        let range = NSRange(text.startIndex..., in: text)
        let years = pattern?.matches(in: text, range: range).compactMap { m -> Int? in
            guard let r = Range(m.range, in: text) else { return nil }
            return Int(text[r])
        } ?? []
        return years.filter { $0 <= year }.max()
    }

    private static func detectType(_ t: String) -> WineType? {
        // Whole words only, so "imported" does not count as "port".
        let words = Set(t.split { !$0.isLetter }.map(String.init))
        func any(_ list: [String]) -> Bool {
            list.contains { $0.contains(" ") ? t.contains($0) : words.contains($0) }
        }
        if any(["champagne", "crémant", "cremant", "cava", "prosecco", "spumante", "sekt", "brut", "méthode traditionnelle"]) { return .sparkling }
        if any(["rosé", "rosato", "rosado"]) { return .rose }
        if any(["port", "porto", "auslese", "sauternes", "late harvest", "tokaji", "vin santo", "tawny"]) { return .dessert }
        if any(["blanc", "bianco", "blanco", "white", "weiss", "weisswein", "branco"]) { return .white }
        if any(["rouge", "rosso", "tinto", "red", "rotwein"]) { return .red }
        return nil
    }

    /// The label's biggest line that is not a year, a volume or an alcohol number.
    private static func labelName(_ lines: [String]) -> String? {
        lines.first { line in
            let l = line.lowercased()
            let letters = line.filter(\.isLetter).count
            return letters >= 3 && !l.contains("%") && !l.contains(" ml") && !l.contains(" cl") && !l.contains("vol")
                && !l.contains("contains") && !l.contains("product of") && line.count <= 40
        }?.capitalized
    }

    private static func averageTaste(_ g: [WineKnowledge.Grape]) -> Taste? {
        guard !g.isEmpty else { return nil }
        let n = Double(g.count)
        return Taste(body: (g.map(\.taste.body).reduce(0, +) / n).rounded(),
                     fresh: (g.map(\.taste.fresh).reduce(0, +) / n).rounded(),
                     tannin: (g.map(\.taste.tannin).reduce(0, +) / n).rounded(),
                     sweet: (g.map(\.taste.sweet).reduce(0, +) / n).rounded())
    }

    static func serveAt(_ t: WineType) -> String {
        switch t {
        case .red: return "15–18 °C"
        case .white: return "8–11 °C"
        case .rose: return "8–10 °C"
        case .sparkling: return "6–8 °C"
        case .dessert: return "10–14 °C"
        }
    }

    static func drinkWindow(_ t: WineType, taste: Taste) -> String {
        if t == .red && taste.tannin >= 4 { return "Drink now, or keep 5+ years" }
        if t == .white && taste.fresh >= 5 { return "Drink now, or keep a few years" }
        if t == .dessert { return "Drink now, or keep for many years" }
        return "Drink now"
    }

    private static func defaultFood(_ t: WineType) -> String {
        switch t {
        case .red: return "Meat, pasta, cheese"
        case .white: return "Fish, chicken, salads"
        case .rose: return "Aperitif, salads, fish"
        case .sparkling: return "Aperitif, seafood"
        case .dessert: return "Cheese, desserts"
        }
    }
}
