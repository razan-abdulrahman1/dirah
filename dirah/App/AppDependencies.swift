import Foundation
import SwiftData

/// The composition root: every service is created once here and handed to
/// view models. Views never create services themselves.
@MainActor
final class AppDependencies {
    let catalog: any ChallengeCatalogProviding
    let progress: any ProgressRepository
    let settings: SettingsStore
    let notifications: any NotificationScheduling
    let location: any Locating

    init(catalog: any ChallengeCatalogProviding,
         progress: any ProgressRepository,
         settings: SettingsStore,
         notifications: any NotificationScheduling,
         location: any Locating) {
        self.catalog = catalog
        self.progress = progress
        self.settings = settings
        self.notifications = notifications
        self.location = location
    }

    static func live(context: ModelContext) -> AppDependencies {
        AppDependencies(catalog: BundledChallengeCatalog(),
                        progress: SwiftDataProgressRepository(context: context),
                        settings: SettingsStore(),
                        notifications: LocalNotificationService(),
                        location: LocationService())
    }

    /// In-memory data with one finished and one started challenge, for previews.
    static func preview() -> AppDependencies {
        let catalog = BundledChallengeCatalog()
        let repo = InMemoryProgressRepository()
        if let done = catalog.challenge(id: "central5") {
            repo.start(done, cityID: "riyadh")
            done.steps.indices.forEach { repo.setStep($0, done: true, challengeID: done.id) }
            repo.stamp(challengeID: done.id, at: .now)
            repo.saveNote("Grandma doesn't measure the ghee. She feels it.", challengeID: done.id)
        }
        if let doing = catalog.challenge(id: "central1") {
            repo.start(doing, cityID: "riyadh")
            repo.setStep(0, done: true, challengeID: doing.id)
        }
        let settings = SettingsStore(defaults: UserDefaults(suiteName: "preview") ?? .standard)
        // Every preview starts from the same place, whatever another preview changed.
        settings.hasOnboarded = true
        settings.appearance = .dark
        settings.language = .arabic
        return AppDependencies(catalog: catalog, progress: repo, settings: settings,
                               notifications: SilentNotificationService(),
                               location: FixedLocation(.failure(LocationError.unavailable)))
    }
}
