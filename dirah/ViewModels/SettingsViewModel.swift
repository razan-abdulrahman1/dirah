import Foundation
import Observation

@MainActor
@Observable
final class SettingsViewModel {
    let settings: SettingsStore
    private let catalog: any ChallengeCatalogProviding
    private let progress: any ProgressRepository
    private let notifications: any NotificationScheduling
    private let location: any Locating

    private(set) var challengesDone = 0
    private(set) var regionsStarted = 0

    init(dependencies: AppDependencies) {
        settings = dependencies.settings
        catalog = dependencies.catalog
        progress = dependencies.progress
        notifications = dependencies.notifications
        location = dependencies.location
    }

    /// True when someone turned a reminder on but the phone blocks notifications for dirah.
    private(set) var notificationsBlocked = false

    private(set) var isLocating = false
    private(set) var locationError: LocationError?

    var cities: [City] { catalog.cities }
    var cityName: String { catalog.city(id: settings.homeCityID)?.name.text ?? "" }
    var regionCount: Int { catalog.regions.count }
    var challengeCount: Int { catalog.challenges.count }

    func refresh() {
        let stamped = progress.all().filter { $0.status == .stamped }.map(\.challengeID)
        challengesDone = stamped.count
        regionsStarted = Set(progress.all().compactMap { catalog.challenge(id: $0.challengeID)?.region }).count
    }

    func setEveningTicket(_ on: Bool) async {
        let allowed = on ? await notifications.requestPermission() : false
        notificationsBlocked = on && !allowed
        settings.eveningTicket = on && allowed
        await notifications.setEveningTicket(enabled: settings.eveningTicket)
    }

    func setNudges(_ on: Bool) async {
        let allowed = on ? await notifications.requestPermission() : false
        notificationsBlocked = on && !allowed
        settings.nudges = on && allowed
    }

    func selectCity(_ city: City) {
        settings.homeCityID = city.id
        settings.cityPickedByHand = true
    }

    /// Uses GPS once to pick the closest city. Returns true when a city was set.
    @discardableResult
    func useCurrentLocation() async -> Bool {
        settings.usesLocation = true
        isLocating = true
        locationError = nil
        defer { isLocating = false }
        switch await CityFinder(catalog: catalog, location: location).closestCity() {
        case .success(let city):
            settings.homeCityID = city.id
            settings.cityPickedByHand = false
            return true
        case .failure(let error):
            locationError = error
            return false
        }
    }

    func regionName(for city: City) -> String { catalog.region(city.region)?.name.text ?? "" }
}
