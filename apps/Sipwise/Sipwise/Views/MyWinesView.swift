import SwiftUI

/// Your taste profile and the wines you have rated.
struct MyWinesView: View {
    @EnvironmentObject private var state: AppState
    @State private var tab = Tab.liked
    @State private var editTaste = false
    @State private var openWine: Wine?

    enum Tab: String, CaseIterable { case liked = "Liked", notForMe = "Not for me" }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.m) {
                    profileCard
                    KSegmented(selection: $tab, options: Tab.allCases) { Text(verbatim: $0.rawValue) }
                    let list = state.likes.filter { $0.value == (tab == .liked ? 1 : -1) }
                        .compactMap { state.wine($0.key) }
                        .sorted { $0.name < $1.name }
                    if list.isEmpty {
                        Text(tab == .liked
                             ? "Tap the heart on a wine you liked. Sipwise uses it to find more like it."
                             : "Wines you mark as not for me are hidden from your picks.")
                            .font(.subheadline)
                            .foregroundStyle(Color.kSecondaryInk)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(Kjerne.Space.l)
                    } else {
                        ForEach(list) { w in
                            PickCard(pick: .wine(w, state.match(w.taste, type: w.type))) { openWine = w }
                        }
                    }
                }
                .padding(.horizontal, Kjerne.Space.m)
                .padding(.bottom, Kjerne.Space.xl)
            }
            .background(Color.kBackground)
            .navigationTitle("My wines")
            .sheet(isPresented: $editTaste) { EditTasteView() }
            .sheet(item: $openWine) { WineDetailView(wine: $0) }
        }
    }

    private var profileCard: some View {
        let p = state.profile
        let liked = state.likes.values.filter { $0 > 0 }.count
        return VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            HStack {
                KSectionLabel(verbatim: "Your taste", showsDot: true)
                Spacer()
                Button("Edit") { editTaste = true }.font(.subheadline.weight(.semibold))
            }
            ForEach(TasteKey.allCases) { key in
                HStack(spacing: Kjerne.Space.s) {
                    Text(verbatim: key.name).font(.subheadline).frame(width: 86, alignment: .leading)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.kFill)
                            Capsule().fill(Color.kInk).frame(width: geo.size.width * p[key] / 5)
                        }
                    }
                    .frame(height: 8)
                    Text(verbatim: word(p[key], key)).font(.caption).foregroundStyle(Color.kSecondaryInk)
                        .frame(width: 70, alignment: .trailing)
                }
            }
            Text(verbatim: liked == 0
                 ? "Based on your answers. Like wines to make it sharper."
                 : "Based on your answers and \(liked) \(liked == 1 ? "wine" : "wines") you liked.")
                .font(.footnote)
                .foregroundStyle(Color.kSecondaryInk)
        }
        .kCard()
        .padding(.top, Kjerne.Space.xs)
    }

    private func word(_ v: Double, _ key: TasteKey) -> String {
        v < 1.5 ? key.low : (v > 3.5 ? key.high : "Medium")
    }
}

/// The taste sliders from onboarding, to adjust later.
struct EditTasteView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                    ForEach(TasteKey.allCases) { key in
                        TasteSlider(key: key, value: Binding(get: { state.taste[key] }, set: { state.taste[key] = $0 }))
                    }
                }
                .kCard()
                .padding(Kjerne.Space.m)
            }
            .background(Color.kBackground)
            .navigationTitle("Your taste")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() }
            }
        }
    }
}
