import SwiftUI

/// Core feature 1: find new wines you will like, from every source you have turned on.
struct DiscoverView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var purchases: PurchaseManager
    @State private var sheet: SheetKind?
    @State private var openWine: Wine?

    enum SheetKind: String, Identifiable {
        case sources, filters, price, vintage, food, paywall
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                    KSegmented(selection: $state.filters.type, options: WineType.allCases) { Text(verbatim: $0.shortName) }
                    chips
                    if state.usesStore {
                        KSegmented(selection: $state.filters.sort, options: Filters.Sort.allCases) { Text(verbatim: $0.rawValue) }
                    }
                    results
                }
                .padding(.horizontal, Kjerne.Space.m)
                .padding(.bottom, Kjerne.Space.xl)
            }
            .background(Color.kBackground)
            .navigationTitle("Discover")
            .sheet(item: $sheet) { kind in sheetView(kind) }
            .sheet(item: $openWine) { WineDetailView(wine: $0) }
        }
    }

    // MARK: Filter chips

    private var chips: some View {
        let f = state.filters
        let onCount = DataSource.available.filter { state.sources.contains($0.id) }.count
        let sourceTitle = state.allAvailableOn ? "All sources" : (onCount == 0 ? "No sources" : (onCount == 1 ? "1 source" : "\(onCount) sources"))
        return ScrollView(.horizontal) {
            HStack(spacing: Kjerne.Space.xs) {
                Chip(title: sourceTitle, icon: "tray.full", showsChevron: true) { sheet = .sources }
                Chip(title: f.moreCount > 0 ? "Filters · \(f.moreCount)" : "Filters", icon: "line.3.horizontal.decrease", isOn: f.moreCount > 0, showsChevron: true) { sheet = .filters }
                Chip(title: f.prices.isEmpty ? "Price" : f.prices.sorted().map(\.name).joined(separator: ", "), isOn: !f.prices.isEmpty, showsChevron: true) { sheet = .price }
                Chip(title: f.vintage == .all ? "Vintage: All" : f.vintage.rawValue, isOn: f.vintage != .all, showsChevron: true) { sheet = .vintage }
                Chip(title: f.food ?? "Food", isOn: f.food != nil, showsChevron: true) { sheet = .food }
            }
            .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: Results

    @ViewBuilder private var results: some View {
        if !state.usesStore && !state.usesAI {
            emptyBox("Turn on Vinmonopolet or Sipwise AI to get picks. Wikidata, EU and INAO add facts about grapes and regions, but no wines to pick from.",
                     button: "Choose sources") { sheet = .sources }
        } else {
            let picks = state.picks()
            if picks.isEmpty {
                emptyBox("No wines match these filters.", button: "Clear filters") { state.filters.clearAll() }
            } else {
                let shown = purchases.isPro ? picks : Array(picks.prefix(AppConfig.freePicks))
                let inStore = picks.filter { if case .wine = $0 { return true } else { return false } }.count
                HStack(spacing: 6) {
                    KSignalDot(size: 6)
                    Text(verbatim: "\(picks.count) \(picks.count == 1 ? "pick" : "picks") for you"
                         + (inStore > 0 && inStore < picks.count ? " · \(inStore) at Vinmonopolet, \(picks.count - inStore) from AI" : ""))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.kSecondaryInk)
                }
                .padding(.top, Kjerne.Space.xs)
                ForEach(shown) { pick in
                    PickCard(pick: pick, sort: state.filters.sort) {
                        if case .wine(let w, _) = pick { openWine = w }
                    }
                }
                if !purchases.isPro && picks.count > AppConfig.freePicks {
                    VStack(spacing: Kjerne.Space.s) {
                        Text(verbatim: "\(picks.count - AppConfig.freePicks) more picks with Sipwise Pro")
                            .font(.subheadline).foregroundStyle(Color.kSecondaryInk)
                        Button("Try Pro free for 7 days") { sheet = .paywall }
                            .buttonStyle(.kPrimaryCompact)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(Kjerne.Space.m)
                    .overlay(RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
                        .strokeBorder(Color.kHairline, style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
                }
                Text("Demo range: producers are examples until the live Vinmonopolet catalogue is connected.")
                    .font(.caption2)
                    .foregroundStyle(Color.kTertiaryInk)
                    .padding(.top, Kjerne.Space.s)
            }
        }
    }

    private func emptyBox(_ text: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: Kjerne.Space.s) {
            Text(verbatim: text)
                .font(.subheadline)
                .foregroundStyle(Color.kSecondaryInk)
                .multilineTextAlignment(.center)
            Button(button, action: action).buttonStyle(.kSecondaryCompact)
        }
        .frame(maxWidth: .infinity)
        .padding(Kjerne.Space.l)
        .padding(.top, Kjerne.Space.s)
    }

    // MARK: Sheets

    @ViewBuilder private func sheetView(_ kind: SheetKind) -> some View {
        switch kind {
        case .sources: SourcesView()
        case .filters: FiltersSheet()
        case .paywall: PaywallView()
        case .price:
            OptionSheet(title: "Price level", footer: "Price level compares each wine with similar wines in the store. No prices are shown.",
                        options: PriceLevel.allCases.map { ($0.name, state.filters.prices.contains($0)) }) { i in
                let p = PriceLevel.allCases[i]
                if state.filters.prices.contains(p) { state.filters.prices.remove(p) } else { state.filters.prices.insert(p) }
            } reset: { state.filters.prices = [] }
        case .vintage:
            let year = Calendar.current.component(.year, from: Date())
            OptionSheet(title: "Vintage", footer: "This year: \(year - 1)–\(year). Last 3 years: \(year - 3)–\(year). Wines without a vintage (NV) show under All.",
                        options: Filters.Vintage.allCases.map { ($0.rawValue, state.filters.vintage == $0) }) { i in
                state.filters.vintage = Filters.Vintage.allCases[i]
            } reset: { state.filters.vintage = .all }
        case .food:
            OptionSheet(title: "Food", footer: nil,
                        options: Filters.foods.map { ($0, state.filters.food == $0) }) { i in
                let food = Filters.foods[i]
                state.filters.food = state.filters.food == food ? nil : food
            } reset: { state.filters.food = nil }
        }
    }
}

/// A card in Discover and Ask.
struct PickCard: View {
    @EnvironmentObject private var state: AppState
    let pick: Pick
    var sort: Filters.Sort = .match
    var onTap: () -> Void = {}

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: Kjerne.Space.s) {
                switch pick {
                case .wine(let w, let m):
                    WineGlyph(type: w.type)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: w.name).font(.headline)
                        Text(verbatim: "\(w.region) · \(w.vintageText)").font(.footnote).foregroundStyle(Color.kSecondaryInk)
                        Text(verbatim: state.reason(for: w)).font(.footnote).padding(.top, 2)
                        if sort == .popular {
                            SourceTag(icon: "chart.bar", text: "#\(w.popularRank) most bought this month").padding(.top, 4)
                        } else if sort == .new && w.isNew {
                            SourceTag(icon: "sparkle", text: "New at the store").padding(.top, 4)
                        } else {
                            SourceTag(icon: "storefront", text: "Vinmonopolet" + (w.organic ? " · Organic" : "") + (w.size != "Bottle (75 cl)" ? " · \(w.size)" : "")).padding(.top, 4)
                        }
                    }
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 6) {
                        MatchLabel(value: m)
                        PriceDots(level: w.price)
                    }
                case .style(let s, let m):
                    WineGlyph(type: s.type)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: s.name).font(.headline)
                        Text(verbatim: s.country).font(.footnote).foregroundStyle(Color.kSecondaryInk)
                        Text(verbatim: s.note).font(.footnote).padding(.top, 2)
                        SourceTag(icon: "sparkles", text: "Sipwise AI · find it anywhere").padding(.top, 4)
                    }
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 6) {
                        MatchLabel(value: m)
                        PriceDots(level: s.price)
                    }
                }
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(Color.kInk)
            .kCard()
        }
        .buttonStyle(.plain)
    }
}

/// A short list of choices in a sheet.
struct OptionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let footer: String?
    let options: [(String, Bool)]
    let toggle: (Int) -> Void
    let reset: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Array(options.enumerated()), id: \.offset) { i, option in
                        Button { KHaptics.select(); toggle(i) } label: {
                            HStack {
                                Text(verbatim: option.0).foregroundStyle(Color.kInk)
                                Spacer()
                                if option.1 { Image(systemName: "checkmark").fontWeight(.semibold) }
                            }
                        }
                    }
                } footer: {
                    if let footer { Text(verbatim: footer) }
                }
            }
            .navigationTitle(Text(verbatim: title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Reset", action: reset) }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() }
            }
        }
        .presentationDetents([.medium])
    }
}

/// All the extra filters, as chips.
struct FiltersSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                    group("Grape", state.allGrapes, \.grapes)
                    group("Country", state.allCountries, \.countries)
                    group("Taste style", Filters.styleOptions, \.styles)
                    group("Occasion", Filters.occasionOptions, \.occasions)
                    group("Made how", Filters.madeHowOptions, \.madeHow)
                    group("Alcohol", Filters.alcoholOptions, \.alcohol)
                    group("Bottle size", Filters.sizeOptions, \.sizes)
                    Text("Taste style, occasion, how it's made, alcohol and bottle size use store data, so they apply to wines at Vinmonopolet.")
                        .font(.footnote)
                        .foregroundStyle(Color.kSecondaryInk)
                }
                .padding(Kjerne.Space.m)
            }
            .background(Color.kBackground)
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Reset") { state.filters.clearMore() } }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() }
            }
        }
    }

    private func group(_ title: String, _ options: [String], _ path: WritableKeyPath<Filters, Set<String>>) -> some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.xs) {
            Text(verbatim: title).font(.footnote.weight(.semibold)).foregroundStyle(Color.kSecondaryInk)
            FlowLayout {
                ForEach(options, id: \.self) { o in
                    let on = state.filters[keyPath: path].contains(o)
                    Chip(title: o, isOn: on) {
                        if on { state.filters[keyPath: path].remove(o) } else { state.filters[keyPath: path].insert(o) }
                    }
                }
            }
        }
    }
}
