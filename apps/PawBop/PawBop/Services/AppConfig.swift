import Foundation

enum AppConfig {
    // Product ids. They must match exactly what is created in App Store Connect.
    static let weeklyID = "com.beautifulcodecompany.pawbop.weekly"
    static let yearlyID = "com.beautifulcodecompany.pawbop.yearly"
    static let packID = "com.beautifulcodecompany.pawbop.pack8"
    static let subscriptionIDs = [weeklyID, yearlyID]
    static let allProductIDs = [weeklyID, yearlyID, packID]

    /// Videos included per plan. The server is the source of truth once it is live.
    static let weeklyVideos = 5
    static let yearlyVideosPerMonth = 8
    static let packVideos = 8
    static let trialVideos = 2

    /// The video service. While it is nil the app makes placeholder videos on the iPhone,
    /// so the whole app can be tested before the AI accounts exist.
    /// Set it to the Cloudflare Worker address when the server is deployed.
    static let serverURL: URL? = nil

    /// Test mode: placeholder videos and free test credits. Turned off automatically
    /// in App Store builds, and when the server is set.
    static var isTestMode: Bool {
        #if DEBUG
        return serverURL == nil
        #else
        return false
        #endif
    }
    static let testCredits = 50

    /// Length of a generated clip, in seconds.
    static let clipSeconds: Double = 8
    /// Name of the AI service, shown in the consent sheet (Apple rule 5.1.2(i)).
    static let aiProviderName = "Kling AI"
    /// Photos and videos are deleted from the server after this many hours.
    static let deleteAfterHours = 24

    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let privacyURL = URL(string: "https://beautiful-code-company.github.io/apper/pawbop/privacy.html")!
    static let supportURL = URL(string: "https://beautiful-code-company.github.io/apper/pawbop/support.html")!
}
