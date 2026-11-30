import SwiftUI

@main
struct SipwiseApp: App {
    @StateObject private var purchases = PurchaseManager()
    @StateObject private var state = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(purchases)
                .environmentObject(state)
                .kjerneTheme()
                .preferredColorScheme(state.darkMode ? .dark : nil)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                state.refreshDay()
                Task { await purchases.refreshEntitlements() }
            }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var state: AppState
    @State private var tab = 0

    var body: some View {
        if state.onboarded {
            TabView(selection: $tab) {
                DiscoverView()
                    .tabItem { Label("Discover", systemImage: "safari") }
                    .tag(0)
                IdentifyView()
                    .tabItem { Label("Identify", systemImage: "camera.viewfinder") }
                    .tag(1)
                MyWinesView()
                    .tabItem { Label("My wines", systemImage: "heart") }
                    .tag(2)
                AskView()
                    .tabItem { Label("Ask", systemImage: "sparkles") }
                    .tag(3)
                SettingsView()
                    .tabItem { Label("Settings", systemImage: "gearshape") }
                    .tag(4)
            }
        } else {
            OnboardingView()
        }
    }
}
