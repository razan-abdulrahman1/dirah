import Foundation

/// Text that exists in both app languages. The catalog JSON stores every
/// user-facing string this way, so content and UI switch language together.
struct LocalizedText: Codable, Hashable, Sendable {
    let en: String
    let ar: String

    /// The text for the language the app is running in.
    var text: String { AppLanguage.isArabic ? ar : en }
}

/// The language the app shows. People can pick it inside the app (Settings),
/// or follow the phone's language.
enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system, arabic, english
    var id: String { rawValue }

    static let storageKey = "settings.language"

    /// The choice saved in Settings. Arabic until someone picks another.
    static var current: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? .arabic
    }

    /// What the choice resolves to right now.
    static var isArabic: Bool { current.resolvesToArabic }

    var resolvesToArabic: Bool {
        switch self {
        case .arabic: true
        case .english: false
        case .system: Locale.preferredLanguages.first?.hasPrefix("ar") ?? false
        }
    }

    /// Arabic shows Arabic-Indic digits (٣ من ٥).
    var locale: Locale { Locale(identifier: resolvesToArabic ? "ar@numbers=arab" : "en") }
}

enum RegionID: String, Codable, CaseIterable, Hashable, Sendable {
    case central, eastern, western, northern, southern
}

struct Region: Codable, Identifiable, Hashable, Sendable {
    let id: RegionID
    let stamp: String          // asset name of the region's postage stamp
    let hero: String           // asset name of the wide picture on the region page
    let name: LocalizedText
    let tagline: LocalizedText // the region's motto, e.g. "The Heart of the Arabian Peninsula"
    let summary: LocalizedText

    /// The stamp picture in the app's language: Arabic text on it in Arabic, English in English.
    /// Always the Arabic stamp, like the postmarks, whatever the app's language.
    var stampImage: String { "\(stamp)-ar" }

    /// Five finished challenges complete a region stamp.
    static let challengesToComplete = 5
}

struct City: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let name: LocalizedText
    let region: RegionID
    let latitude: Double
    let longitude: Double
}

enum ChallengeKind: String, Codable, CaseIterable, Hashable, Sendable {
    case craft, outing
}

enum Energy: String, Codable, Hashable, Sendable {
    case low, medium, high
}

struct Challenge: Codable, Identifiable, Hashable, Sendable {
    /// One step of a challenge. Text only: the challenge has one picture, on its ticket.
    struct Step: Codable, Hashable, Sendable {
        let title: LocalizedText
        let text: LocalizedText
        let link: URL?         // an official page for visitor info, e.g. Visit Saudi
    }

    /// The round postmark drawn in code, e.g. "حنيني · نجد" or "HANEENI · NAJD".
    struct Postmark: Codable, Hashable, Sendable {
        let title: LocalizedText
        let place: LocalizedText
    }

    let id: String
    let region: RegionID
    let kind: ChallengeKind
    let minutes: Int
    let energy: Energy
    let image: String          // the challenge's one picture, from the team
    let postmark: Postmark     // drawn in code, lands on the region stamp when it's finished
    let place: LocalizedText?  // where it happens, e.g. "Al-Soudah, Asir"
    let title: LocalizedText
    let summary: LocalizedText
    let steps: [Step]
}

/// The shape of `catalog.json`.
struct CatalogFile: Codable, Sendable {
    let regions: [Region]
    let cities: [City]
    let challenges: [Challenge]
}
