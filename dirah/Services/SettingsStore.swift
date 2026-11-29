import Foundation
import Observation

enum AppearanceChoice: String, CaseIterable, Identifiable, Sendable {
    case system, light, dark
    var id: String { rawValue }
}

/// Small preferences that live in UserDefaults. Observable so any screen
/// that reads a value refreshes when it changes.
@MainActor
@Observable
final class SettingsStore {
    private let defaults: UserDefaults

    var hasOnboarded: Bool { didSet { defaults.set(hasOnboarded, forKey: Keys.onboarded) } }
    var homeCityID: String { didSet { defaults.set(homeCityID, forKey: Keys.city) } }
    /// True once someone picks a city from the list. Then Discover stops
    /// following GPS, until they tap "Use my current location" again.
    var cityPickedByHand: Bool { didSet { defaults.set(cityPickedByHand, forKey: Keys.cityByHand) } }
    /// True once someone taps "Allow location" (onboarding) or "Use my current location".
    /// Until then the app never asks iOS for location on its own.
    var usesLocation: Bool { didSet { defaults.set(usesLocation, forKey: Keys.usesLocation) } }
    var appearance: AppearanceChoice { didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) } }
    /// Chosen inside the app. Saved under the same key `AppLanguage.current` reads.
    var language: AppLanguage { didSet { defaults.set(language.rawValue, forKey: AppLanguage.storageKey) } }
    var shakeToPrint: Bool { didSet { defaults.set(shakeToPrint, forKey: Keys.shake) } }
    var eveningTicket: Bool { didSet { defaults.set(eveningTicket, forKey: Keys.evening) } }
    var nudges: Bool { didSet { defaults.set(nudges, forKey: Keys.nudges) } }
    /// We ask for notification permission once, right after the first stamp.
    var hasAskedForNotifications: Bool { didSet { defaults.set(hasAskedForNotifications, forKey: Keys.asked) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hasOnboarded = defaults.bool(forKey: Keys.onboarded)
        homeCityID = defaults.string(forKey: Keys.city) ?? "riyadh"
        cityPickedByHand = defaults.bool(forKey: Keys.cityByHand)
        usesLocation = defaults.bool(forKey: Keys.usesLocation)
        // Dark is the default look of dirah.
        appearance = AppearanceChoice(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .dark
        language = AppLanguage(rawValue: defaults.string(forKey: AppLanguage.storageKey) ?? "") ?? .arabic   // Arabic by default
        shakeToPrint = defaults.object(forKey: Keys.shake) as? Bool ?? true
        eveningTicket = defaults.object(forKey: Keys.evening) as? Bool ?? false
        nudges = defaults.object(forKey: Keys.nudges) as? Bool ?? false
        hasAskedForNotifications = defaults.bool(forKey: Keys.asked)
    }

    private enum Keys {
        static let onboarded = "settings.onboarded"
        static let city = "settings.city"
        static let cityByHand = "settings.cityPickedByHand"
        static let usesLocation = "settings.usesLocation"
        static let appearance = "settings.appearance"
        static let shake = "settings.shakeToPrint"
        static let evening = "settings.eveningTicket"
        static let nudges = "settings.nudges"
        static let asked = "settings.askedNotifications"
    }
}
