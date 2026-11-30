import StoreKit
import SwiftUI

/// The plan screen, built the same way as in all Kjerne apps.
struct PaywallView: View {
    @EnvironmentObject private var purchases: PurchaseManager
    @EnvironmentObject private var credits: CreditStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var selectedID = AppConfig.weeklyID

    private var selected: Product? { purchases.products.first { $0.id == selectedID } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                    KScreenHeader(eyebrow: "Pro", title: "Make your pets dance",
                                  subtitle: "Original songs. Up to 3 pets.")

                    KFeatureList {
                        KFeatureRow(icon: "sparkles.tv", text: "HD 1080p dance videos")
                        KHairline()
                        KFeatureRow(icon: "music.note", text: "Original catchy songs")
                        KHairline()
                        KFeatureRow(icon: "pawprint", text: "Up to 3 pets together, yours too")
                        KHairline()
                        KFeatureRow(icon: "rectangle.portrait.on.rectangle.portrait", text: "Story, Post, Square, Wide and GIF")
                    }

                    if purchases.products.isEmpty {
                        VStack(spacing: Kjerne.Space.s) {
                            if purchases.didFailToLoad {
                                Text("Plans could not be loaded. Check your connection.")
                                    .kFinePrint()
                                Button("Try again") { Task { await purchases.loadProducts() } }
                                    .buttonStyle(.kSecondary)
                            } else {
                                ProgressView()
                            }
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        VStack(spacing: Kjerne.Space.s) {
                            if let weekly = purchases.weekly {
                                KPlanOption(title: "Weekly", detail: purchases.trialText(weekly) ?? "\(AppConfig.weeklyVideos) videos every week",
                                            price: weekly.displayPrice, period: PurchaseManager.periodText(weekly),
                                            isSelected: selectedID == weekly.id) { selectedID = weekly.id }
                            }
                            if let yearly = purchases.yearly {
                                KPlanOption(title: "Yearly", detail: "\(AppConfig.yearlyVideosPerMonth) videos every month",
                                            price: yearly.displayPrice, period: PurchaseManager.periodText(yearly),
                                            badge: "Best value",
                                            isSelected: selectedID == yearly.id) { selectedID = yearly.id }
                            }
                            if let pack = purchases.pack {
                                KPlanOption(title: "Video pack", detail: "\(AppConfig.packVideos) videos, never expire",
                                            price: pack.displayPrice, period: PurchaseManager.periodText(pack),
                                            isSelected: selectedID == pack.id) { selectedID = pack.id }
                            }
                        }
                    }

                    VStack(spacing: Kjerne.Space.s) {
                        Button {
                            guard let selected else { return }
                            Task {
                                if await purchases.purchase(selected) {
                                    credits.refresh()
                                    dismiss()
                                }
                            }
                        } label: {
                            if purchases.isBusy { ProgressView().tint(Color.kInkInverse) } else { Text(buttonTitle) }
                        }
                        .buttonStyle(.kPrimary)
                        .disabled(selected == nil || purchases.isBusy)

                        Text(finePrint).kFinePrint().multilineTextAlignment(.center)

                        HStack(spacing: Kjerne.Space.l) {
                            Button("Restore") { Task { await purchases.restore(); credits.refresh() } }
                            Button("Terms") { openURL(AppConfig.termsURL) }
                            Button("Privacy") { openURL(AppConfig.privacyURL) }
                        }
                        .buttonStyle(.kQuiet)
                        .font(KFont.footnote)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(Kjerne.Space.m)
            }
            .kScreenBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }.accessibilityLabel("Close")
                }
            }
            .alert(purchases.errorMessage ?? "", isPresented: Binding(
                get: { purchases.errorMessage != nil }, set: { if !$0 { purchases.errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private var buttonTitle: String {
        guard let selected else { return "Continue" }
        if selected.id == AppConfig.packID { return "Buy \(AppConfig.packVideos) videos" }
        return purchases.trialText(selected) != nil ? "Start free trial" : "Continue"
    }

    private var finePrint: String {
        guard let selected else { return "" }
        if selected.id == AppConfig.packID {
            return "One payment of \(selected.displayPrice). Videos never expire."
        }
        let period = PurchaseManager.periodText(selected)
        let videos = selected.id == AppConfig.weeklyID
            ? "\(AppConfig.weeklyVideos) videos a week" : "\(AppConfig.yearlyVideosPerMonth) videos a month"
        let trial = purchases.trialText(selected).map { "\($0), then " } ?? ""
        return "\(trial)\(selected.displayPrice) \(period), \(videos). Renews automatically. Cancel anytime in Settings."
    }
}
