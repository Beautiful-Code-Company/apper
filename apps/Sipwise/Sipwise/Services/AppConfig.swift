import Foundation

enum AppConfig {
    // Product IDs. They must match exactly what you create in App Store Connect.
    static let yearlyID = "com.beautifulcodecompany.sipwise.pro.yearly"
    static let monthlyID = "com.beautifulcodecompany.sipwise.pro.monthly"
    static let allProductIDs = [yearlyID, monthlyID]

    /// Free plan limits.
    static let freePicks = 3
    static let freeIdentifyTotal = 3
    static let freeAskTotal = 1
    /// Fair use for Pro.
    static let proIdentifyPerDay = 30
    static let proAskPerDay = 20

    /// The Sipwise server (Cloudflare Worker) that serves the nightly catalogue and the AI answers.
    /// While it is nil, the app uses the built-in demo range and answers on the iPhone.
    static let serverURL: URL? = nil

    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let privacyPolicyURL: URL? = URL(string: "https://beautiful-code-company.github.io/apper/privacy.html")
}
