import SwiftUI

/// One wine at Vinmonopolet: why it fits, how it tastes, and plain facts.
struct WineDetailView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    let wine: Wine
    @State private var openWine: Wine?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.m) {
                    header
                    VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                        KSectionLabel(verbatim: "Why it fits you")
                        Text(verbatim: state.reason(for: wine))
                    }
                    .kCard()
                    VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                        KSectionLabel(verbatim: "How it tastes")
                        TasteBars(taste: wine.taste, type: wine.type, profile: state.profile)
                    }
                    .kCard()
                    facts
                    likeButtons
                    similar
                    Text("Demo range: producers are examples until the live Vinmonopolet catalogue is connected.")
                        .font(.caption2)
                        .foregroundStyle(Color.kTertiaryInk)
                }
                .padding(.horizontal, Kjerne.Space.m)
                .padding(.bottom, Kjerne.Space.xl)
            }
            .background(Color.kBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() }
            }
            .sheet(item: $openWine) { WineDetailView(wine: $0) }
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Kjerne.Space.s) {
            WineGlyph(type: wine.type, size: 56)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: wine.name).font(KFont.title)
                Text(verbatim: "\(wine.region), \(wine.country) · \(wine.vintageText)")
                    .font(.subheadline)
                    .foregroundStyle(Color.kSecondaryInk)
                SourceTag(icon: "storefront", text: "Vinmonopolet · item \(wine.itemNumber)").padding(.top, 4)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 6) {
                MatchLabel(value: state.match(wine.taste, type: wine.type))
                PriceDots(level: wine.price)
            }
        }
        .padding(.top, Kjerne.Space.s)
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 0) {
            FactRow(label: "Grapes", value: wine.grapes.joined(separator: ", "))
            FactRow(label: "Good with", value: wine.food.joined(separator: ", "))
            FactRow(label: "Price level", value: wine.price.name)
            FactRow(label: "Serve at", value: Identifier.serveAt(wine.type))
            FactRow(label: "When to drink", value: Identifier.drinkWindow(wine.type, taste: wine.taste))
            FactRow(label: "Alcohol", value: String(format: "%.1f%%", wine.abv))
            FactRow(label: "Size", value: wine.size)
            if wine.organic || wine.natural || wine.vegan {
                FactRow(label: "Made how", value: [wine.organic ? "Organic" : nil, wine.natural ? "Natural wine" : nil, wine.vegan ? "Vegan" : nil]
                    .compactMap { $0 }.joined(separator: ", "), last: true)
            }
        }
        .kCard(padding: 0)
    }

    private var likeButtons: some View {
        HStack(spacing: Kjerne.Space.s) {
            Button { state.like(wine) } label: {
                Label(state.likes[wine.id] == 1 ? "Liked" : "I like it", systemImage: state.likes[wine.id] == 1 ? "heart.fill" : "heart")
            }
            .buttonStyle(.kSecondary)
            Button { state.dislike(wine) } label: {
                Label("Not for me", systemImage: state.likes[wine.id] == -1 ? "hand.thumbsdown.fill" : "hand.thumbsdown")
            }
            .buttonStyle(.kSecondary)
        }
    }

    @ViewBuilder private var similar: some View {
        let list = state.catalog
            .filter { $0.type == wine.type && $0.id != wine.id && state.likes[$0.id] != -1 }
            .map { ($0, state.match($0.taste, type: $0.type)) }
            .sorted { $0.1 > $1.1 }
            .prefix(3)
        if !list.isEmpty {
            KSectionLabel(verbatim: "Similar wines")
                .padding(.top, Kjerne.Space.s)
            ForEach(Array(list), id: \.0.id) { item in
                PickCard(pick: .wine(item.0, item.1)) { openWine = item.0 }
            }
        }
    }
}

/// A label and a value on one line, with a hairline under it.
struct FactRow: View {
    let label: String
    let value: String
    var last = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: label).foregroundStyle(Color.kSecondaryInk)
                Spacer(minLength: Kjerne.Space.m)
                Text(verbatim: value.isEmpty ? "–" : value).multilineTextAlignment(.trailing)
            }
            .font(.subheadline)
            .padding(.horizontal, Kjerne.Space.m)
            .padding(.vertical, 12)
            if !last { Divider().padding(.leading, Kjerne.Space.m) }
        }
    }
}
