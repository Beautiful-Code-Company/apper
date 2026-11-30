import SwiftUI
import StoreKit

/// Sipwise Pro: 7 days free, then monthly or yearly.
struct PaywallView: View {
    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.dismiss) private var dismiss
    @State private var selected = AppConfig.yearlyID

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.m) {
                    KAppMark("AppMark", size: 64)
                    Text("Sipwise Pro").font(KFont.display)
                    Text("Your wine buddy, without limits.")
                        .font(.title3)
                        .foregroundStyle(Color.kSecondaryInk)
                    KFeatureList {
                        KFeatureRow(icon: "safari", text: "Every pick in Discover, from all your sources")
                        KHairline()
                        KFeatureRow(icon: "camera.viewfinder", text: "Identify any bottle, up to 30 a day")
                        KHairline()
                        KFeatureRow(icon: "sparkles", text: "Ask Sipwise AI, up to 20 questions a day")
                        KHairline()
                        KFeatureRow(icon: "slider.horizontal.3", text: "All filters: grape, country, style and more")
                    }
                    plans
                    Button {
                        guard let p = purchases.products.first(where: { $0.id == selected }) else { return }
                        Task {
                            await purchases.purchase(p)
                            if purchases.isPro { dismiss() }
                        }
                    } label: {
                        Text(buttonTitle)
                    }
                    .buttonStyle(.kPrimary)
                    .disabled(purchases.isBusy || purchases.products.isEmpty)
                    Text("Cancel any time in Settings on your iPhone. The subscription renews automatically until you cancel.")
                        .font(.caption)
                        .foregroundStyle(Color.kSecondaryInk)
                    HStack(spacing: Kjerne.Space.m) {
                        Button("Restore purchase") { Task { await purchases.restore(); if purchases.isPro { dismiss() } } }
                        Link("Terms", destination: AppConfig.termsURL)
                        if let url = AppConfig.privacyPolicyURL { Link("Privacy", destination: url) }
                    }
                    .font(.footnote)
                    .foregroundStyle(Color.kSecondaryInk)
                }
                .padding(Kjerne.Space.m)
            }
            .background(Color.kBackground)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .alert("Purchase", isPresented: Binding(get: { purchases.errorMessage != nil }, set: { if !$0 { purchases.errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(verbatim: purchases.errorMessage ?? "")
            }
        }
    }

    private var buttonTitle: String {
        if let p = purchases.products.first(where: { $0.id == selected }), purchases.trialText(p) != nil {
            return "Start 7 days free"
        }
        return "Continue"
    }

    @ViewBuilder private var plans: some View {
        if purchases.products.isEmpty {
            Text(purchases.didFailToLoad ? "Could not reach the App Store. Check your connection and try again." : "Loading prices…")
                .font(.subheadline)
                .foregroundStyle(Color.kSecondaryInk)
                .kCard()
        } else {
            ForEach(purchases.products, id: \.id) { p in
                KPlanOption(title: p.id == AppConfig.yearlyID ? "Yearly" : "Monthly",
                            detail: purchases.trialText(p),
                            price: p.displayPrice,
                            period: PurchaseManager.periodText(p),
                            badge: p.id == AppConfig.yearlyID ? "Best value" : nil,
                            isSelected: selected == p.id) {
                    KHaptics.select(); selected = p.id
                }
            }
        }
    }
}
