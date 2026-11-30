import Foundation
import StoreKit

/// StoreKit 2: a weekly or yearly plan with videos included, and a one-time video pack.
/// Apple handles payment, renewals, cancellations and refunds.
@MainActor
final class PurchaseManager: ObservableObject {
    @Published private(set) var products: [Product] = []
    /// The subscription that is active right now, if any.
    @Published private(set) var activePlanID: String?
    /// True while the active plan is in its free trial.
    @Published private(set) var isInTrial = false
    @Published private(set) var isEligibleForTrial = false
    @Published private(set) var isBusy = false
    @Published private(set) var didFailToLoad = false
    @Published var errorMessage: String?
    /// Signed transactions (JWS) the server uses to check what the user has bought.
    private(set) var signedTransactions: [String] = []

    /// Called with each new video pack purchase, so credits can be added.
    var onPackPurchased: ((Transaction) -> Void)?

    private var updatesTask: Task<Void, Never>?

    var weekly: Product? { products.first { $0.id == AppConfig.weeklyID } }
    var yearly: Product? { products.first { $0.id == AppConfig.yearlyID } }
    var pack: Product? { products.first { $0.id == AppConfig.packID } }
    var hasPlan: Bool { activePlanID != nil }

    init() {
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await self?.handle(transaction)
                    await transaction.finish()
                }
                await self?.refreshEntitlements()
            }
        }
        Task { [weak self] in
            await self?.refreshEntitlements()
            await self?.loadProducts()
        }
    }

    func loadProducts() async {
        do {
            let loaded = try await Product.products(for: AppConfig.allProductIDs)
            products = AppConfig.allProductIDs.compactMap { id in loaded.first { $0.id == id } }
            didFailToLoad = products.isEmpty
        } catch {
            didFailToLoad = true
        }
        if let subscription = weekly?.subscription ?? yearly?.subscription {
            isEligibleForTrial = await subscription.isEligibleForIntroOffer
        }
    }

    func refreshEntitlements() async {
        var active: String?
        var signed: [String] = []
        var trial = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  AppConfig.subscriptionIDs.contains(transaction.productID),
                  transaction.revocationDate == nil
            else { continue }
            if let expiry = transaction.expirationDate, expiry < Date() { continue }
            // Yearly wins if both are somehow active.
            if active != AppConfig.yearlyID { active = transaction.productID }
            if transaction.offerType == .introductory { trial = true }
            signed.append(result.jwsRepresentation)
        }
        activePlanID = active
        isInTrial = trial
        signedTransactions = signed
    }

    private func handle(_ transaction: Transaction) async {
        if transaction.productID == AppConfig.packID, transaction.revocationDate == nil {
            onPackPurchased?(transaction)
        }
    }

    func purchase(_ product: Product) async -> Bool {
        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await handle(transaction)
                    if transaction.productID == AppConfig.packID {
                        signedTransactions.append(verification.jwsRepresentation)
                    }
                    await transaction.finish()
                    await refreshEntitlements()
                    KHaptics.success()
                    return true
                case .unverified:
                    errorMessage = "The purchase could not be verified."
                }
            case .pending:
                errorMessage = "The purchase is waiting for approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        return false
    }

    func restore() async {
        isBusy = true
        defer { isBusy = false }
        try? await AppStore.sync()
        await refreshEntitlements()
        if !hasPlan {
            errorMessage = "No active plan was found for this Apple ID."
        }
    }

    // MARK: - Text for the plan screen

    static func periodText(_ product: Product) -> String {
        guard let period = product.subscription?.subscriptionPeriod else { return "one time" }
        switch period.unit {
        case .year: return "per year"
        case .month: return "per month"
        case .week: return "per week"
        case .day: return "per day"
        @unknown default: return ""
        }
    }

    func trialText(_ product: Product) -> String? {
        guard isEligibleForTrial,
              let offer = product.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial
        else { return nil }
        let days = offer.period.unit == .week ? offer.period.value * 7 : offer.period.value
        return "\(days * offer.periodCount) days free, \(AppConfig.trialVideos) videos"
    }
}
