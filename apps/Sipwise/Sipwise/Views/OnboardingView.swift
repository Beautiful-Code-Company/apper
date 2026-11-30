import SwiftUI

/// Four short steps: age, what you drink, how you like it, where your data comes from.
struct OnboardingView: View {
    @EnvironmentObject private var state: AppState
    @State private var step = 0
    @State private var showUnderAge = false
    @State private var showAllSources = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if step > 0 {
                HStack(spacing: 6) {
                    ForEach(1...3, id: \.self) { i in
                        Capsule().fill(i <= step ? Color.kInk : Color.kHairline).frame(height: 3)
                    }
                }
                .padding(.bottom, Kjerne.Space.l)
            }
            switch step {
            case 0: welcome
            case 1: drinks
            case 2: tasteStep
            default: sourcesStep
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, Kjerne.Space.l)
        .padding(.bottom, Kjerne.Space.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.kBackground.ignoresSafeArea())
        .animation(.snappy, value: step)
        .alert("Sipwise is for adults", isPresented: $showUnderAge) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("You need to be 18 or older to use Sipwise.")
        }
        .sheet(isPresented: $showAllSources) { SourcesView() }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            KAppMark("AppMark", size: 64)
                .padding(.top, Kjerne.Space.xl)
            Text("Your wine buddy.")
                .font(KFont.display)
                .padding(.top, Kjerne.Space.m)
            Text("Find wines you will like, and understand any bottle with one photo.")
                .font(.title3)
                .foregroundStyle(Color.kSecondaryInk)
            Spacer()
            Text("Sipwise is for adults. Are you 18 or older?")
                .font(.subheadline)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
            Button("Yes, I'm 18 or older") { step = 1 }
                .buttonStyle(.kPrimary)
            Button("No") { showUnderAge = true }
                .buttonStyle(.kQuiet)
                .frame(maxWidth: .infinity)
        }
    }

    private var drinks: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            Text("What do you usually drink?").font(KFont.display)
            Text("Pick all that apply.").foregroundStyle(Color.kSecondaryInk)
                .padding(.bottom, Kjerne.Space.s)
            ForEach(WineType.allCases) { t in
                let on = state.drinks.contains(t)
                Button {
                    KHaptics.select()
                    if on { state.drinks.remove(t) } else { state.drinks.insert(t) }
                } label: {
                    HStack(spacing: Kjerne.Space.s) {
                        WineGlyph(type: t, size: 32)
                        Text(verbatim: t.rawValue).font(.body.weight(on ? .semibold : .regular))
                        Spacer()
                        if on { KSignalDot() }
                    }
                    .padding(.horizontal, Kjerne.Space.m)
                    .frame(minHeight: 56)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.kSurface))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(on ? Color.kInk : Color.kHairline, lineWidth: on ? 1.5 : 0.5))
                }
                .buttonStyle(.plain)
            }
            Spacer()
            Button("Continue") {
                if let first = WineType.allCases.first(where: { state.drinks.contains($0) }) { state.filters.type = first }
                step = 2
            }
            .buttonStyle(.kPrimary)
            .disabled(state.drinks.isEmpty)
        }
    }

    private var tasteStep: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            Text("How do you like it?").font(KFont.display)
            Text("A rough guess is fine. Sipwise learns as you go.").foregroundStyle(Color.kSecondaryInk)
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                    ForEach(TasteKey.allCases) { key in
                        TasteSlider(key: key, value: Binding(get: { state.taste[key] }, set: { state.taste[key] = $0 }))
                    }
                }
                .kCard()
            }
            .scrollIndicators(.hidden)
            Button("Continue") { step = 3 }
                .buttonStyle(.kPrimary)
        }
    }

    private var sourcesStep: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            Text("Where should your wine data come from?").font(KFont.display)
            Text("Pick one, several or all. You can change this later in Settings.").foregroundStyle(Color.kSecondaryInk)
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.s) {
                    SourceToggles()
                    Button("See all \(DataSource.all.count) sources, including those not available yet") { showAllSources = true }
                        .font(.footnote)
                        .foregroundStyle(Color.kSecondaryInk)
                        .underline()
                        .padding(.horizontal, 4)
                }
            }
            .scrollIndicators(.hidden)
            Button("Start discovering") {
                KHaptics.complete()
                state.onboarded = true
            }
            .buttonStyle(.kPrimary)
        }
    }
}

/// The available sources as switches, with "Use all available" on top.
struct SourceToggles: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(spacing: 0) {
            Toggle(isOn: Binding(get: { state.allAvailableOn }, set: { state.setAllSources($0) })) {
                Text("Use all available").font(.headline)
            }
            .kToggleTint()
            .padding(.vertical, 12)
            ForEach(DataSource.available) { s in
                Divider()
                Toggle(isOn: Binding(get: { state.sources.contains(s.id) }, set: { _ in state.toggleSource(s.id) })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: s.name)
                        Text(verbatim: s.detail).font(.footnote).foregroundStyle(Color.kSecondaryInk)
                    }
                }
                .kToggleTint()
                .padding(.vertical, 10)
            }
        }
        .padding(.horizontal, Kjerne.Space.m)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.kSurface))
    }
}
