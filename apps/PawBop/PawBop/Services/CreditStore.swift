import Foundation
import StoreKit

/// How many videos the user can still make.
/// Until the server is live this is counted on the iPhone. When the server is live,
/// the server's number wins (it is sent back with every job) and this is only a display.
@MainActor
final class CreditStore: ObservableObject {
    @Published private(set) var remaining: Int = 0

    private let defaults = UserDefaults.standard
    private let packKey = "packCredits"
    private let usageKey = "usageByPeriod"
    private let countedPacksKey = "countedPackTransactions"
    private let testUsedKey = "testCreditsUsed"
    private let serverKey = "serverRemaining"

    private weak var purchases: PurchaseManager?

    func attach(_ purchases: PurchaseManager) {
        self.purchases = purchases
        purchases.onPackPurchased = { [weak self] transaction in
            self?.addPack(transactionID: transaction.id)
        }
        refresh()
    }

    var canMake: Bool { remaining > 0 }

    /// Text such as "5 videos left this week".
    var remainingText: String {
        if AppConfig.isTestMode { return "Test mode · \(remaining) videos left" }
        guard let plan = purchases?.activePlanID else {
            return remaining > 0 ? "\(remaining) videos left" : "No videos left"
        }
        let unit = plan == AppConfig.weeklyID ? "this week" : "this month"
        return "\(remaining) \(remaining == 1 ? "video" : "videos") left \(unit)"
    }

    func refresh() {
        if AppConfig.isTestMode {
            remaining = max(0, AppConfig.testCredits - defaults.integer(forKey: testUsedKey))
            return
        }
        if AppConfig.serverURL != nil, defaults.object(forKey: serverKey) != nil {
            remaining = defaults.integer(forKey: serverKey)
            return
        }
        remaining = planLeft + defaults.integer(forKey: packKey)
    }

    /// Called when a job is accepted. Plan videos are used before pack videos.
    func spend() {
        if AppConfig.isTestMode {
            defaults.set(defaults.integer(forKey: testUsedKey) + 1, forKey: testUsedKey)
        } else if planLeft > 0, let key = periodKey {
            var usage = defaults.dictionary(forKey: usageKey) as? [String: Int] ?? [:]
            usage[key, default: 0] += 1
            defaults.set(usage, forKey: usageKey)
        } else {
            defaults.set(max(0, defaults.integer(forKey: packKey) - 1), forKey: packKey)
        }
        refresh()
    }

    /// A failed video gives the credit back.
    func refund() {
        if AppConfig.isTestMode {
            defaults.set(max(0, defaults.integer(forKey: testUsedKey) - 1), forKey: testUsedKey)
        } else if let key = periodKey, var usage = defaults.dictionary(forKey: usageKey) as? [String: Int],
                  let used = usage[key], used > 0 {
            usage[key] = used - 1
            defaults.set(usage, forKey: usageKey)
        } else {
            defaults.set(defaults.integer(forKey: packKey) + 1, forKey: packKey)
        }
        refresh()
    }

    /// The server tells us the real number after each job.
    func setFromServer(_ value: Int) {
        defaults.set(value, forKey: serverKey)
        refresh()
    }

    private func addPack(transactionID: UInt64) {
        var counted = defaults.array(forKey: countedPacksKey) as? [String] ?? []
        let id = String(transactionID)
        guard !counted.contains(id) else { return }
        counted.append(id)
        defaults.set(counted, forKey: countedPacksKey)
        defaults.set(defaults.integer(forKey: packKey) + AppConfig.packVideos, forKey: packKey)
        refresh()
    }

    // MARK: - Plan allowance

    private var allowance: Int {
        guard let plan = purchases?.activePlanID else { return 0 }
        if purchases?.isInTrial == true { return AppConfig.trialVideos }
        return plan == AppConfig.weeklyID ? AppConfig.weeklyVideos : AppConfig.yearlyVideosPerMonth
    }

    private var periodKey: String? {
        guard let plan = purchases?.activePlanID else { return nil }
        let cal = Calendar(identifier: .iso8601)
        let now = Date()
        if purchases?.isInTrial == true { return "trial-\(plan)" }
        if plan == AppConfig.weeklyID {
            return "w-\(cal.component(.yearForWeekOfYear, from: now))-\(cal.component(.weekOfYear, from: now))"
        }
        return "m-\(cal.component(.year, from: now))-\(cal.component(.month, from: now))"
    }

    private var planLeft: Int {
        guard let key = periodKey else { return 0 }
        let usage = defaults.dictionary(forKey: usageKey) as? [String: Int] ?? [:]
        return max(0, allowance - (usage[key] ?? 0))
    }
}
