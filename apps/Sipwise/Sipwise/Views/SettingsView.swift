import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.openURL) private var openURL
    @State private var showSources = false
    @State private var showPaywall = false
    @State private var showTaste = false
    @State private var showTerms = false
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if purchases.isPro {
                        HStack {
                            Text("Sipwise Pro")
                            Spacer()
                            Text("Active").foregroundStyle(Color.kSecondaryInk)
                        }
                        Button("Manage subscription") {
                            openURL(URL(string: "https://apps.apple.com/account/subscriptions")!)
                        }
                    } else {
                        Button("Try Sipwise Pro free for 7 days") { showPaywall = true }
                            .fontWeight(.semibold)
                    }
                    Button("Restore purchase") { Task { await purchases.restore() } }
                }
                Section {
                    row("Data sources", detail: state.allAvailableOn ? "All" : "\(DataSource.available.filter { state.sources.contains($0.id) }.count) on") { showSources = true }
                    row("Your taste", detail: nil) { showTaste = true }
                    row("What the words mean", detail: nil) { showTerms = true }
                } header: {
                    Text("Wine")
                }
                Section {
                    Toggle("Dark mode", isOn: $state.darkMode).kToggleTint()
                } header: {
                    Text("Look")
                }
                Section {
                    if let url = AppConfig.privacyPolicyURL { Link("Privacy policy", destination: url) }
                    Link("Terms of use", destination: AppConfig.termsURL)
                    Button("Start over", role: .destructive) { confirmReset = true }
                } header: {
                    Text("About")
                } footer: {
                    Text("Sipwise is for adults 18 and older. Your taste, likes and photos stay on your iPhone. Wine data: Vinmonopolet, Open Food Facts, Wikidata, EU eAmbrosia and INAO.")
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showSources) { SourcesView() }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showTaste) { EditTasteView() }
            .sheet(isPresented: $showTerms) { TermsView() }
            .alert("Start over?", isPresented: $confirmReset) {
                Button("Cancel", role: .cancel) {}
                Button("Start over", role: .destructive) { state.resetAll() }
            } message: {
                Text("This clears your taste, likes and sources. Your subscription is not affected.")
            }
        }
    }

    private func row(_ title: String, detail: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(verbatim: title).foregroundStyle(Color.kInk)
                Spacer()
                if let detail { Text(verbatim: detail).foregroundStyle(Color.kSecondaryInk) }
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.kTertiaryInk)
            }
        }
    }
}
