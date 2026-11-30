import SwiftUI

@main
struct PawBopApp: App {
    @StateObject private var purchases = PurchaseManager()
    @StateObject private var credits = CreditStore()
    @StateObject private var history = HistoryStore()
    @StateObject private var myPets = MyPetsStore()
    @StateObject private var studio = Studio()
    @StateObject private var maker = MakerModel()
    @AppStorage("darkMode") private var darkMode = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(purchases)
                .environmentObject(credits)
                .environmentObject(history)
                .environmentObject(myPets)
                .environmentObject(studio)
                .environmentObject(maker)
                .kjerneTheme()
                .preferredColorScheme(darkMode ? .dark : .light)
                .onAppear {
                    Session.shared.purchases = purchases
                    Session.shared.credits = credits
                    credits.attach(purchases)
                }
                .onReceive(purchases.$activePlanID) { _ in credits.refresh() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await purchases.refreshEntitlements()
                    credits.refresh()
                }
            }
        }
    }
}

/// The recipe being built on the Make screen. Inspiration fills it with "Use this prompt".
@MainActor
final class MakerModel: ObservableObject {
    @Published var recipe = Recipe()
    @Published var selectedTab: Tab = .make

    enum Tab: Hashable { case make, inspiration, history }

    func use(_ recipe: Recipe) {
        self.recipe = recipe
        selectedTab = .make
    }
}

struct RootView: View {
    @EnvironmentObject private var maker: MakerModel

    var body: some View {
        TabView(selection: $maker.selectedTab) {
            MakeView()
                .tabItem { Label("Make", systemImage: "wand.and.stars") }
                .tag(MakerModel.Tab.make)
            InspirationView()
                .tabItem { Label("Inspiration", systemImage: "sparkles.tv") }
                .tag(MakerModel.Tab.inspiration)
            HistoryView()
                .tabItem { Label("History", systemImage: "clock") }
                .tag(MakerModel.Tab.history)
        }
    }
}
