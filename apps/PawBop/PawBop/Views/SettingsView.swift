import StoreKit
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var purchases: PurchaseManager
    @EnvironmentObject private var credits: CreditStore
    @EnvironmentObject private var myPets: MyPetsStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage("darkMode") private var darkMode = false
    @AppStorage("watermark") private var watermark = true
    @AppStorage("aiConsent") private var aiConsent = false
    @State private var showPaywall = false
    @State private var showManage = false
    @State private var renaming: Pet?
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Plan", value: planName)
                    LabeledContent("Videos", value: credits.remainingText)
                    if purchases.hasPlan {
                        Button("Manage plan") { showManage = true }
                    } else {
                        Button("See plans") { showPaywall = true }
                    }
                    Button("Restore purchases") { Task { await purchases.restore(); credits.refresh() } }
                }

                Section {
                    if myPets.pets.isEmpty {
                        Text("Add your own pet on the Make screen.").foregroundStyle(Color.kSecondaryInk)
                    }
                    ForEach(myPets.pets) { pet in
                        HStack(spacing: Kjerne.Space.s) {
                            PetAvatar(pet: pet, size: 40)
                            Text(verbatim: pet.name)
                            Spacer()
                            Button("Rename") { newName = pet.name; renaming = pet }
                                .buttonStyle(.borderless)
                                .font(KFont.footnote)
                        }
                    }
                    .onDelete { offsets in offsets.map { myPets.pets[$0] }.forEach { myPets.delete($0) } }
                } header: {
                    Text("My pets")
                } footer: {
                    Text("Photos of your pets stay on this iPhone. They are only sent when you make a video.")
                }

                Section {
                    Toggle("Dark mode", isOn: $darkMode).kToggleTint()
                    Toggle("PawBop mark on videos", isOn: $watermark).kToggleTint()
                    Button("Notifications") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                    }
                }

                Section {
                    Button("Privacy") { openURL(AppConfig.privacyURL) }
                    Button("Terms") { openURL(AppConfig.termsURL) }
                    Button("Support") { openURL(AppConfig.supportURL) }
                    if aiConsent {
                        Button("Withdraw AI consent") { aiConsent = false }
                    }
                } footer: {
                    Text(verbatim: "PawBop \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")\(AppConfig.isTestMode ? " · Test mode" : "")")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .manageSubscriptionsSheet(isPresented: $showManage)
            .alert("Rename", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("Name", text: $newName)
                Button("Save") {
                    if let pet = renaming { myPets.rename(pet, to: newName) }
                    renaming = nil
                }
                Button("Cancel", role: .cancel) { renaming = nil }
            }
        }
    }

    private var planName: String {
        switch purchases.activePlanID ?? "" {
        case AppConfig.weeklyID: purchases.isInTrial ? "Weekly (trial)" : "Weekly"
        case AppConfig.yearlyID: purchases.isInTrial ? "Yearly (trial)" : "Yearly"
        default: AppConfig.isTestMode ? "Test mode" : "None"
        }
    }
}
