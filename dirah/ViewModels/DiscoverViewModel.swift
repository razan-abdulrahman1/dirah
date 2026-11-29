import Foundation
import Observation

/// Drives the Discover tab: the printer, the ticket it prints, and the
/// "continue" card for a challenge that's already started.
@MainActor
@Observable
final class DiscoverViewModel {
    enum PrinterState: Equatable { case idle, printing, ready }

    enum EmptyState: Equatable {
        /// Only this kind is picked and none are left, but the other kind still has tickets.
        case noneOfKind(ChallengeKind)
        /// No ticket at all in reach. Shouldn't happen, since started and finished
        /// ones print again; kept so a broken catalog never shows a blank screen.
        case allStarted
    }

    struct InProgress: Equatable {
        let challenge: Challenge
        let done: Int
        let total: Int
    }

    /// What people picked in the filter. Nothing picked shows every kind.
    private(set) var kinds: Set<ChallengeKind> = []
    /// The kinds the printer prints from right now.
    private var activeKinds: Set<ChallengeKind> { kinds.isEmpty ? Set(ChallengeKind.allCases) : kinds }
    private(set) var printerState: PrinterState = .idle
    private(set) var ticket: Challenge?
    private(set) var inProgress: InProgress?
    private(set) var emptyState: EmptyState?

    private let catalog: any ChallengeCatalogProviding
    private let progress: any ProgressRepository
    private let settings: SettingsStore
    private let notifications: any NotificationScheduling
    private let location: any Locating
    /// GPS runs once per launch at most, the first time Discover appears.
    private var hasLocated = false
    private let printDuration: Duration
    private let history: TicketHistory
    /// Tests can replace the picker. By default Razan's TicketHistory picks.
    private let pickOverride: (([Challenge]) -> Challenge?)?
    /// When the ticket on screen finished printing, to tell a real skip from a mis-tap.
    private var ticketShownAt: Date?

    init(dependencies: AppDependencies,
         printDuration: Duration = .milliseconds(1500),
         history: TicketHistory? = nil,
         pick: (([Challenge]) -> Challenge?)? = nil) {
        catalog = dependencies.catalog
        progress = dependencies.progress
        settings = dependencies.settings
        notifications = dependencies.notifications
        location = dependencies.location
        self.printDuration = printDuration
        self.history = history ?? TicketHistory()
        pickOverride = pick
    }

    // MARK: Read-only values for the view

    var city: City? { catalog.city(id: settings.homeCityID) }
    var cityName: String { city?.name.text ?? "" }
    var canShake: Bool { settings.shakeToPrint && printerState != .printing }

    // MARK: Intents

    /// Turns a kind on or off. Turning both off shows every kind again.
    func toggle(_ kind: ChallengeKind) {
        if kinds.contains(kind) {
            kinds.remove(kind)
        } else {
            kinds.insert(kind)
        }
        reset()
    }

    /// Adds a kind back, e.g. from the empty state's "Show outings" button.
    func include(_ kind: ChallengeKind) {
        guard !kinds.contains(kind) else { return }
        kinds.insert(kind)
        reset()
    }

    /// Call when the screen appears or the city changes.
    func refresh() {
        inProgress = progress.all()
            .filter { $0.status == .inProgress }
            .sorted { $0.startedAt > $1.startedAt }
            .compactMap { record in
                catalog.challenge(id: record.challengeID).map {
                    InProgress(challenge: $0, done: record.doneCount, total: $0.steps.count)
                }
            }
            .first
        if printerState == .idle { emptyState = computeEmptyState() }
    }

    /// Called when Discover appears. If people allowed location, it quietly finds
    /// the closest city once per launch. A city picked by hand wins.
    func locateIfNeeded() async {
        guard !hasLocated, settings.usesLocation, !settings.cityPickedByHand else { return }
        hasLocated = true
        guard case .success(let city) = await CityFinder(catalog: catalog, location: location).closestCity(),
              city.id != settings.homeCityID else { return }
        settings.homeCityID = city.id
        reset()
        refresh()
    }

    func printTicket() async {
        guard printerState != .printing else { return }
        let candidates = availableTickets()
        let next = pickOverride?(candidates.filter { $0.id != ticket?.id })
            ?? history.pick(from: candidates, avoiding: ticket, oneKindPicked: kinds.count == 1)
        guard let next else {
            emptyState = computeEmptyState()
            return
        }
        // Printing again while a ticket is on screen counts as a skip.
        if printerState == .ready, let skipped = ticket {
            history.recordSkip(skipped, after: ticketShownAt.map { Date.now.timeIntervalSince($0) } ?? 0)
        }
        emptyState = nil
        ticket = next
        printerState = .printing
        try? await Task.sleep(for: printDuration)
        printerState = .ready
        ticketShownAt = .now
    }

    /// Saves the ticket as started and returns it so the view can open it.
    func startTicket() -> Challenge? {
        guard let ticket else { return nil }
        let isReplay = isReplayTicket
        let isContinue = isContinueTicket
        progress.start(ticket, cityID: settings.homeCityID)   // a started or finished one keeps its progress
        if isReplay {
            // Untick the steps, so the challenge opens ready to do again.
            ticket.steps.indices.forEach { progress.setStep($0, done: false, challengeID: ticket.id) }
        }
        history.recordStart(ticket)
        if settings.nudges, !isReplay, !isContinue {
            Task { await notifications.scheduleNudge(for: ticket) }
        }
        reset()
        refresh()
        return ticket
    }

    func reset() {
        printerState = .idle
        ticket = nil
        ticketShownAt = nil
        emptyState = computeEmptyState()
    }

    // MARK: Rules

    /// Tickets you can get for the picked kinds, so the printer is never empty:
    /// 1. New ones.
    /// 2. None new? Started ones print again, to pick up where you left off.
    /// 3. Nothing started either? Finished ones print again, to do again.
    func availableTickets(excluding id: String? = nil) -> [Challenge] {
        let order: [ChallengeStatus] = [.notStarted, .inProgress, .stamped]
        let pool = order.lazy.map { self.tickets(of: self.activeKinds, status: $0) }.first { !$0.isEmpty } ?? []
        return pool.filter { $0.id != id }
    }

    /// The ticket on screen was finished before, so it's a replay.
    var isReplayTicket: Bool {
        guard let ticket else { return false }
        return progress.status(of: ticket.id) == .stamped
    }

    /// The ticket on screen was started before, so it continues where it stopped.
    var isContinueTicket: Bool {
        guard let ticket else { return false }
        return progress.status(of: ticket.id) == .inProgress
    }

    func region(for challenge: Challenge) -> Region? { catalog.region(challenge.region) }

    /// Crafts can be done anywhere, so they come from every region.
    /// Outings need you to be there, so they come from your city's region only.
    private func tickets(of kinds: Set<ChallengeKind>, status: ChallengeStatus = .notStarted) -> [Challenge] {
        catalog.challenges.filter { challenge in
            guard kinds.contains(challenge.kind), progress.status(of: challenge.id) == status else { return false }
            switch challenge.kind {
            case .craft: return true
            case .outing: return challenge.region == city?.region
            }
        }
    }

    private func computeEmptyState() -> EmptyState? {
        guard availableTickets().isEmpty else { return nil }
        let missing = Set(ChallengeKind.allCases).subtracting(activeKinds)
        if kinds.count == 1, let only = kinds.first,
           !tickets(of: missing).isEmpty || !tickets(of: missing, status: .stamped).isEmpty {
            return .noneOfKind(only)
        }
        return .allStarted
    }
}
