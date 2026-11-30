import Foundation
import StoreKit

/// Sipwise Pro with StoreKit 2: a yearly or monthly subscription with a 7-day free trial.
/// Apple handles payment, renewals, cancellations and refunds. Purchases are verified on the iPhone.
@MainActor
final class PurchaseManager: ObservableObject {
    private static let cacheKey = "isProCached"

    @Published private(set) var isPro: Bool
    @Published private(set) var activeProductID: String?
    @Published private(set) var products: [Product] = []
    @Published private(set) var isEligibleForTrial = false
    @Published private(set) var isBusy = false
    @Published private(set) var didFailToLoad = false
    @Published var errorMessage: String?

    private var updatesTask: Task<Void, Never>?

    var yearly: Product? { products.first { $0.id == AppConfig.yearlyID } }
    var monthly: Product? { products.first { $0.id == AppConfig.monthlyID } }

    init() {
        isPro = UserDefaults.standard.bool(forKey: Self.cacheKey)
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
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
        if let subscription = yearly?.subscription {
            isEligibleForTrial = await subscription.isEligibleForIntroOffer
        }
    }

    func refreshEntitlements() async {
        var active: String?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  AppConfig.allProductIDs.contains(transaction.productID),
                  transaction.revocationDate == nil
            else { continue }
            if let expiry = transaction.expirationDate, expiry < Date() { continue }
            active = transaction.productID
        }
        activeProductID = active
        isPro = active != nil
        UserDefaults.standard.set(isPro, forKey: Self.cacheKey)
    }

    func purchase(_ product: Product) async {
        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    await refreshEntitlements()
                    KHaptics.success()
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
    }

    func restore() async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await AppStore.sync()
        } catch {
            // The user may have cancelled the Apple ID sign-in. We still check what we have.
        }
        await refreshEntitlements()
        if !isPro {
            errorMessage = "No active purchase was found for this Apple ID."
        }
    }

    static func periodText(_ product: Product) -> String {
        guard let period = product.subscription?.subscriptionPeriod else { return "" }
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
        let p = offer.period
        switch p.unit {
        case .day: return "\(p.value * offer.periodCount) days free"
        case .week: return "\(p.value * 7 * offer.periodCount) days free"
        case .month: return "\(p.value * offer.periodCount) months free"
        default: return "Free trial"
        }
    }
}
