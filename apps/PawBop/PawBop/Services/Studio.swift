import Foundation
import UIKit
import UserNotifications

/// Runs one video job at a time and tells the screens how it is going.
@MainActor
final class Studio: ObservableObject {
    enum State: Equatable {
        case idle
        case making(progress: Double)
        case done(creationID: String)
        case failed(message: String)
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var recipe: Recipe?

    private var task: Task<Void, Never>?

    var isBusy: Bool {
        if case .making = state { return true }
        return false
    }

    func start(recipe: Recipe, myPets: MyPetsStore, credits: CreditStore, history: HistoryStore) {
        guard !isBusy else { return }
        guard credits.canMake else { state = .failed(message: VideoError.noCredits.localizedDescription); return }
        self.recipe = recipe
        state = .making(progress: 0)
        credits.spend()
        Notifier.askOnce()

        var photos: [String: Data] = [:]
        for pet in recipe.crew where !pet.isBuiltIn {
            if let data = myPets.photoData(for: pet) { photos[pet.id] = data }
        }

        task = Task {
            do {
                let clip = try await Backend.current.makeClip(recipe: recipe, photos: photos) { value in
                    Task { @MainActor [weak self] in
                        guard let self, case .making = self.state else { return }
                        self.state = .making(progress: value)
                    }
                }
                let creation = try await history.add(recipe: recipe, clip: clip)
                state = .done(creationID: creation.id)
                KHaptics.success()
                Sounds.playDone()
                Notifier.videoReady()
            } catch {
                if AppConfig.serverURL == nil { credits.refund() } else { credits.refresh() }
                state = .failed(message: "Something went wrong. Your video credit was returned.")
            }
        }
    }

    func reset() {
        if !isBusy { state = .idle }
    }
}

enum Notifier {
    static func askOnce() {
        let key = "askedNotifications"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    @MainActor
    static func videoReady() {
        guard UIApplication.shared.applicationState != .active else { return }
        let content = UNMutableNotificationContent()
        content.title = "Your video is ready"
        content.body = "Tap to watch your pets dance."
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
