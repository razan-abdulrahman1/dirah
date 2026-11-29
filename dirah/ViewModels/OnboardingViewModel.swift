import Foundation
import Observation

/// Three pages, the team's onboarding: the printer (shake and print a real
/// first ticket), the stamps, and location.
/// "Let's start" on the last page explains location before iOS asks.
@MainActor
@Observable
final class OnboardingViewModel {
    enum Demo: Equatable { case idle, printing, done }

    static let pageCount = 3
    var page = 0
    private(set) var demo: Demo = .idle
    /// The "Let's find your city" sheet, shown before the iOS location prompt.
    var showsLocationAsk = false
    private(set) var isLocating = false

    private let settings: SettingsStore
    private let catalog: any ChallengeCatalogProviding
    private let location: any Locating
    private let printDuration: Duration

    /// The demo prints a real ticket from the catalog, different for each person.
    /// A craft, because it works wherever they are.
    let demoTicket: Challenge?

    init(dependencies: AppDependencies,
         printDuration: Duration = .milliseconds(1500),
         pick: ([Challenge]) -> Challenge? = { $0.randomElement() }) {
        settings = dependencies.settings
        catalog = dependencies.catalog
        location = dependencies.location
        self.printDuration = printDuration
        let crafts = dependencies.catalog.challenges.filter { $0.kind == .craft }
        demoTicket = pick(crafts.isEmpty ? dependencies.catalog.challenges : crafts)
    }

    var isFirstPage: Bool { page == 0 }
    var isLastPage: Bool { page == Self.pageCount - 1 }

    var demoRegion: Region? { demoTicket.flatMap { catalog.region($0.region) } }

    /// The demo printer, in the same states as Discover's.
    var printerState: DiscoverViewModel.PrinterState {
        switch demo {
        case .idle: .idle
        case .printing: .printing
        case .done: .ready
        }
    }

    func tryShake() async {
        guard demo == .idle else { return }
        demo = .printing
        try? await Task.sleep(for: printDuration)
        demo = .done
    }

    func next() {
        if isLastPage { showsLocationAsk = true } else { page += 1 }
    }

    func back() {
        if page > 0 { page -= 1 }
    }

    /// "Allow location": iOS asks now, and the closest city is picked.
    func allowLocation() async {
        settings.usesLocation = true
        isLocating = true
        if case .success(let city) = await CityFinder(catalog: catalog, location: location).closestCity() {
            settings.homeCityID = city.id
        }
        isLocating = false
        showsLocationAsk = false
        finish()
    }

    /// "Later": no iOS prompt. People can pick their city in Settings anytime.
    func later() {
        showsLocationAsk = false
        finish()
    }

    func finish() { settings.hasOnboarded = true }
}
