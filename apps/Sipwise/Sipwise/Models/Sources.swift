import Foundation

/// Where Sipwise gets wine data. Only sources we are allowed to use can be turned on.
struct DataSource: Identifiable, Hashable {
    enum Status { case available, version2, paid, unavailable }

    let id: String
    let name: String
    let detail: String
    let status: Status

    var badge: String {
        switch status {
        case .available: return ""
        case .version2: return "v2"
        case .paid: return "Paid"
        case .unavailable: return "Not yet"
        }
    }

    static let vinmonopolet = "vmp"
    static let sipwiseAI = "ai"

    static let all: [DataSource] = [
        DataSource(id: vinmonopolet, name: "Vinmonopolet – Norway", detail: "Every wine in the store, with Popular now and New. Updated every night.", status: .available),
        DataSource(id: "off", name: "Open Food Facts", detail: "Barcodes for wines worldwide. Open data, used in Identify.", status: .available),
        DataSource(id: "wd", name: "Wikidata", detail: "Grapes, regions and thousands of wineries worldwide. Free, open data.", status: .available),
        DataSource(id: "eu", name: "EU wine regions (eAmbrosia)", detail: "Every protected wine region in the EU, with its rules and grapes.", status: .available),
        DataSource(id: "inao", name: "France appellations (INAO)", detail: "All French AOC and IGP wine areas. French open data.", status: .available),
        DataSource(id: sipwiseAI, name: "Sipwise AI", detail: "Wine knowledge for any bottle, and suggestions you can find anywhere.", status: .available),
        DataSource(id: "lwin", name: "LWIN wine list (Liv-ex)", detail: "A large free list of wines and producers worldwide. Planned for version 2.", status: .version2),
        DataSource(id: "owat", name: "Open Wine Data – Austria", detail: "Austrian wines and wineries. Public domain, last updated 2014. Planned for version 2.", status: .version2),
        DataSource(id: "ws", name: "Wine-Searcher", detail: "Global wine list and prices. Paid licence.", status: .paid),
        DataSource(id: "critic", name: "Critic scores (Jancis Robinson, Vinous)", detail: "Paid licence. Planned when Sipwise grows.", status: .paid),
        DataSource(id: "sb", name: "Systembolaget – Sweden", detail: "Has stopped sharing wine data with apps.", status: .unavailable),
        DataSource(id: "alko", name: "Alko – Finland", detail: "Does not allow apps to use its wine data.", status: .unavailable),
        DataSource(id: "lcbo", name: "LCBO – Ontario, Canada", detail: "Shares wine data only with its suppliers.", status: .unavailable),
        DataSource(id: "saq", name: "SAQ – Québec, Canada", detail: "No open wine data found.", status: .unavailable),
        DataSource(id: "vinbud", name: "Vínbúðin – Iceland", detail: "No official data feed.", status: .unavailable),
        DataSource(id: "vivino", name: "Vivino", detail: "No public data for apps.", status: .unavailable),
        DataSource(id: "winery", name: "Wineries adding their own wines", detail: "Not allowed in Norway: it counts as alcohol advertising.", status: .unavailable),
    ]

    static var available: [DataSource] { all.filter { $0.status == .available } }
}
