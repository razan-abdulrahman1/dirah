import Foundation

/// Razan's ticket picker from the first version of dirah, moved here unchanged
/// in behaviour. It learns gently from skips, so Discover prints tickets
/// people are more likely to want.
///
/// A *skip* is printing another ticket while one is on screen
/// (tapping Print another, or shaking the phone).
///
/// A skip means "not now", never "never":
/// - A skipped challenge rests for 1 day, then 3, then 7, and always comes back.
/// - A skip within a few seconds is treated as a mis-tap and isn't counted.
/// - The last couple of tickets don't repeat, so Print another feels new.
/// - A kind people skip a lot prints a little less, unless they picked only that kind.
/// - Skips older than a month are forgotten, because tastes change.
/// - If every match is resting, the one closest to coming back prints, so a ticket always prints.
///
/// History is saved on the device, so it works offline and lasts between launches.
@MainActor
final class TicketHistory {
    /// A skip faster than this is a mis-tap, not a choice.
    private static let quickSkipSeconds: TimeInterval = 3
    /// How many recent tickets to keep from repeating.
    private static let recentMemory = 2
    /// How long a challenge rests after its 1st, 2nd and 3rd+ skip.
    private static let restDays = [1, 3, 7]
    /// Skips older than this stop counting.
    private static let forgetAfterDays = 30
    /// How much each skip of a kind lowers that kind's chances.
    private static let kindPenalty = 0.25
    /// Keeps every kind possible, however often it was skipped.
    private static let minimumWeight = 0.05
    /// Versioned, because the saved shape changed from the first version.
    private static let storageKey = "ticketHistory.v2"

    private var record: Record
    private var recent: [String] = []
    private let defaults: UserDefaults
    private let now: () -> Date
    private let random: (Double) -> Double

    /// - Parameters:
    ///   - now: The clock. Tests pass a fixed date.
    ///   - random: Returns a number in `0..<upperBound`. Tests pass a fixed one.
    init(defaults: UserDefaults = .standard,
         now: @escaping () -> Date = { .now },
         random: @escaping (Double) -> Double = { Double.random(in: 0..<$0) }) {
        self.defaults = defaults
        self.now = now
        self.random = random
        record = defaults.data(forKey: Self.storageKey)
            .flatMap { try? JSONDecoder().decode(Record.self, from: $0) }
            ?? Record()
    }

    // MARK: - Recording

    /// Printing another ticket while this one was on screen for `seconds`.
    func recordSkip(_ challenge: Challenge, after seconds: TimeInterval) {
        remember(challenge)
        guard seconds >= Self.quickSkipSeconds else { return }

        var entry = record.challenges[challenge.id] ?? Entry()
        if let last = entry.lastSkippedAt, days(since: last) > Self.forgetAfterDays {
            entry = Entry()
        }
        entry.skips += 1
        entry.lastSkippedAt = now()
        record.challenges[challenge.id] = entry
        record.kindSkips[challenge.kind.rawValue, default: 0] += 1
        save()
    }

    /// Starting a challenge wins back its chance to print again.
    func recordStart(_ challenge: Challenge) {
        remember(challenge)
        record.challenges[challenge.id] = nil
        if let skips = record.kindSkips[challenge.kind.rawValue], skips > 0 {
            record.kindSkips[challenge.kind.rawValue] = skips - 1
        }
        save()
    }

    // MARK: - Picking

    /// Picks the next challenge to print.
    /// - Parameters:
    ///   - current: The ticket on screen, which never prints twice in a row when another matches.
    ///   - oneKindPicked: Whether people picked a single kind. Their choice beats past skips of that kind.
    func pick(from candidates: [Challenge], avoiding current: Challenge?, oneKindPicked: Bool) -> Challenge? {
        guard !candidates.isEmpty else { return nil }

        let notCurrent = candidates.filter { $0.id != current?.id }
        let pool = notCurrent.isEmpty ? candidates : notCurrent

        let notRecent = pool.filter { !recent.contains($0.id) }
        let fresh = notRecent.isEmpty ? pool : notRecent

        let awake = fresh.filter { !isResting($0) }
        guard !awake.isEmpty else { return closestToComingBack(in: fresh) }

        return weightedRandom(from: awake, ignoringKind: oneKindPicked)
    }

    private func weightedRandom(from challenges: [Challenge], ignoringKind: Bool) -> Challenge? {
        let weights = challenges.map { ignoringKind ? 1 : weight(for: $0) }
        var roll = random(weights.reduce(0, +))

        for (challenge, weight) in zip(challenges, weights) {
            if roll < weight { return challenge }
            roll -= weight
        }
        return challenges.last
    }

    private func weight(for challenge: Challenge) -> Double {
        let skips = Double(record.kindSkips[challenge.kind.rawValue, default: 0])
        return max(1 - skips * Self.kindPenalty, Self.minimumWeight)
    }

    // MARK: - Resting

    func isResting(_ challenge: Challenge) -> Bool {
        guard let end = restEnd(for: challenge) else { return false }
        return now() < end
    }

    /// When a skipped challenge can print again, or nil if it isn't resting.
    private func restEnd(for challenge: Challenge) -> Date? {
        guard let entry = record.challenges[challenge.id],
              let last = entry.lastSkippedAt,
              entry.skips > 0,
              days(since: last) <= Self.forgetAfterDays
        else { return nil }

        let rest = Self.restDays[min(entry.skips, Self.restDays.count) - 1]
        return Calendar.current.date(byAdding: .day, value: rest, to: last)
    }

    private func closestToComingBack(in challenges: [Challenge]) -> Challenge? {
        challenges.min { (restEnd(for: $0) ?? .distantPast) < (restEnd(for: $1) ?? .distantPast) }
    }

    // MARK: - Helpers

    private func remember(_ challenge: Challenge) {
        recent.removeAll { $0 == challenge.id }
        recent.append(challenge.id)
        if recent.count > Self.recentMemory { recent.removeFirst() }
    }

    private func days(since date: Date) -> Int {
        Calendar.current.dateComponents([.day], from: date, to: now()).day ?? 0
    }

    // MARK: - Saving

    private func save() {
        guard let data = try? JSONEncoder().encode(record) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    /// What's saved on the device. Keyed by IDs, so editing a challenge's text keeps its history.
    private struct Record: Codable {
        var challenges: [String: Entry] = [:]
        var kindSkips: [String: Int] = [:]
    }

    private struct Entry: Codable {
        var skips = 0
        var lastSkippedAt: Date?
    }
}
