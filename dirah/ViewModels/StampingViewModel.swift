import Foundation
import Observation

/// The moment a challenge is finished: the stamp arrives, the postmark lands,
/// and the person writes a short note in the same screen.
@MainActor
@Observable
final class StampingViewModel {
    enum Phase: Equatable { case arriving, stamped }
    enum Next: Equatable { case askNotifications, done }

    let challenge: Challenge
    private(set) var phase: Phase = .arriving
    var note: String = ""

    private let catalog: any ChallengeCatalogProviding
    private let progress: any ProgressRepository
    private let settings: SettingsStore
    private let notifications: any NotificationScheduling
    private let arrivalDelay: Duration

    init(challenge: Challenge, dependencies: AppDependencies, arrivalDelay: Duration = .milliseconds(1700)) {
        self.challenge = challenge
        catalog = dependencies.catalog
        progress = dependencies.progress
        settings = dependencies.settings
        notifications = dependencies.notifications
        self.arrivalDelay = arrivalDelay
    }

    var region: Region? { catalog.region(challenge.region) }

    /// Postmarks in this region after this one, capped at the five a stamp holds.
    var regionDone: Int {
        let ids = Set(catalog.challenges(in: challenge.region).map(\.id))
        let stamped = progress.all().filter { ids.contains($0.challengeID) && $0.status == .stamped }.count
        return min(stamped, Region.challengesToComplete)
    }

    /// Saves the stamp, waits so the person sees the stamp arrive, then lands the postmark.
    func stamp() async {
        guard phase == .arriving else { return }
        progress.stamp(challengeID: challenge.id, at: .now)
        await notifications.cancelNudge(for: challenge.id)
        try? await Task.sleep(for: arrivalDelay)
        phase = .stamped
    }

    func replay() async {
        phase = .arriving
        try? await Task.sleep(for: arrivalDelay)
        phase = .stamped
    }

    func saveNote() -> Next {
        progress.saveNote(note, challengeID: challenge.id)
        return nextStep()
    }

    func skipNote() -> Next { nextStep() }

    func answerNotifications(allow: Bool) async {
        settings.hasAskedForNotifications = true
        guard allow else { return }
        let granted = await notifications.requestPermission()
        settings.eveningTicket = granted
        settings.nudges = granted
        await notifications.setEveningTicket(enabled: granted)
    }

    private func nextStep() -> Next {
        settings.hasAskedForNotifications ? .done : .askNotifications
    }
}
