import SwiftUI

/// Asked once, before the first video. Required by Apple (guideline 5.1.2(i)):
/// says what is sent, to whom, and for how long.
struct ConsentSheet: View {
    let onAgree: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                    KScreenHeader(eyebrow: "AI", title: "Before your first video",
                                  subtitle: "Videos are made by AI in the cloud.")

                    KFeatureList {
                        KFeatureRow(icon: "arrow.up.circle", text: "We send the photos of your pets and your choices to \(AppConfig.aiProviderName) to make the video.")
                        KHairline()
                        KFeatureRow(icon: "trash", text: "Photos and videos are deleted from the server after \(AppConfig.deleteAfterHours) hours.")
                        KHairline()
                        KFeatureRow(icon: "hand.raised", text: "Your photos are never used to train AI. No account, no ads, no tracking.")
                        KHairline()
                        KFeatureRow(icon: "iphone", text: "Your pets and videos are kept only on this iPhone.")
                    }

                    VStack(spacing: Kjerne.Space.s) {
                        Button("Agree and continue", action: onAgree)
                            .buttonStyle(.kPrimary)
                        Button("Not now") { dismiss() }
                            .buttonStyle(.kSecondary)
                        Button("Privacy policy") { openURL(AppConfig.privacyURL) }
                            .buttonStyle(.kQuiet)
                            .font(KFont.footnote)
                    }
                }
                .padding(Kjerne.Space.m)
            }
            .kScreenBackground()
        }
    }
}
