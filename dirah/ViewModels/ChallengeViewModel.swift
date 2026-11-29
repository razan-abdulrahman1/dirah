import Foundation
import Observation

/// One challenge ticket: its steps and whether it can be stamped.
@MainActor
@Observable
final class ChallengeViewModel {
    let challenge: Challenge
    private(set) var stepsDone: [Bool]
    private(set) var isStamped: Bool
    /// Doing a stamped challenge again. Replays never add to the region's stamp.
    private(set) var isReplaying = false

    private let progress: any ProgressRepository
    private let settings: SettingsStore
    private let catalog: any ChallengeCatalogProviding
    private let notifications: any NotificationScheduling

    init(challenge: Challenge, dependencies: AppDependencies) {
        self.challenge = challenge
        progress = dependencies.progress
        settings = dependencies.settings
        catalog = dependencies.catalog
        notifications = dependencies.notifications
        let record = dependencies.progress.record(for: challenge.id)
        stepsDone = Self.fit(record?.stepsDone, to: challenge.steps.count)
        isStamped = record?.status == .stamped
        // A stamped challenge with unticked steps is a replay that was left halfway.
        isReplaying = isStamped && stepsDone.contains(false)
    }

    /// Saved steps can be shorter or longer than the ticket if the catalog changes
    /// in an update. Always one tick per step, so the screen never reads past the end.
    private static func fit(_ saved: [Bool]?, to count: Int) -> [Bool] {
        let saved = saved ?? []
        return (0..<count).map { saved.indices.contains($0) ? saved[$0] : false }
    }

    /// Re-reads saved progress, e.g. after coming back from the stamping screen.
    func refresh() {
        let record = progress.record(for: challenge.id)
        stepsDone = Self.fit(record?.stepsDone, to: total)
        isStamped = record?.status == .stamped
        isReplaying = isStamped && stepsDone.contains(false)
    }

    var region: Region? { catalog.region(challenge.region) }
    var doneCount: Int { stepsDone.filter { $0 }.count }
    var total: Int { challenge.steps.count }
    var fraction: Double { total == 0 ? 0 : Double(doneCount) / Double(total) }
    var canStamp: Bool { total > 0 && doneCount == total && !isStamped }
    /// Steps can be ticked before the stamp, or again during a replay.
    var stepsAreLocked: Bool { isStamped && !isReplaying }
    var canFinishReplay: Bool { isReplaying && total > 0 && doneCount == total }

    func toggleStep(_ index: Int) {
        guard stepsDone.indices.contains(index), !stepsAreLocked else { return }
        // Ticking the first step counts as starting the challenge.
        if progress.record(for: challenge.id) == nil { start() }
        stepsDone[index].toggle()
        progress.setStep(index, done: stepsDone[index], challengeID: challenge.id)
    }

    /// "Save for later" keeps the ticket in progress, even if no step is ticked yet.
    func saveForLater() {
        guard progress.record(for: challenge.id) == nil else { return }
        start()
    }

    /// Starting from here (not from Discover's ticket) gets the same reminder.
    private func start() {
        progress.start(challenge, cityID: settings.homeCityID)
        if settings.nudges {
            let challenge = challenge
            Task { await notifications.scheduleNudge(for: challenge) }
        }
    }

    // MARK: Replay

    /// Starts a stamped challenge again with every step unticked.
    /// The stamp, its date and the note stay as they are.
    func replay() {
        guard isStamped, !isReplaying else { return }
        for index in stepsDone.indices where stepsDone[index] {
            progress.setStep(index, done: false, challengeID: challenge.id)
        }
        stepsDone = Array(repeating: false, count: total)
        isReplaying = true
    }

    /// Ends a replay. Nothing is added to the region, because it's already stamped.
    func finishReplay() {
        guard canFinishReplay else { return }
        isReplaying = false
    }
}
