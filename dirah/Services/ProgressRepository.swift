import Foundation
import SwiftData

/// Saves what the person has started, finished and written.
/// View models depend on this protocol, not on SwiftData, so tests can use
/// `InMemoryProgressRepository`.
@MainActor
protocol ProgressRepository: AnyObject {
    func all() -> [ProgressRecord]
    func record(for challengeID: String) -> ProgressRecord?
    @discardableResult func start(_ challenge: Challenge, cityID: String) -> ProgressRecord
    func setStep(_ index: Int, done: Bool, challengeID: String)
    func stamp(challengeID: String, at date: Date)
    func saveNote(_ note: String, challengeID: String)
}

extension ProgressRepository {
    func status(of challengeID: String) -> ChallengeStatus {
        record(for: challengeID)?.status ?? .notStarted
    }
}

// MARK: - SwiftData

@MainActor
final class SwiftDataProgressRepository: ProgressRepository {
    private let context: ModelContext

    init(context: ModelContext) { self.context = context }

    func all() -> [ProgressRecord] {
        let items = (try? context.fetch(FetchDescriptor<ChallengeProgressEntity>())) ?? []
        return items.map(\.record)
    }

    func record(for challengeID: String) -> ProgressRecord? { entity(challengeID)?.record }

    @discardableResult
    func start(_ challenge: Challenge, cityID: String) -> ProgressRecord {
        if let existing = entity(challenge.id) { return existing.record }
        let new = ChallengeProgressEntity(challengeID: challenge.id, stepCount: challenge.steps.count, cityID: cityID)
        context.insert(new)
        save()
        return new.record
    }

    func setStep(_ index: Int, done: Bool, challengeID: String) {
        guard let item = entity(challengeID), index >= 0 else { return }
        if index >= item.stepsDone.count {   // the ticket gained steps in an update
            item.stepsDone += Array(repeating: false, count: index - item.stepsDone.count + 1)
        }
        item.stepsDone[index] = done
        save()
    }

    func stamp(challengeID: String, at date: Date) {
        guard let item = entity(challengeID), item.stampedAt == nil else { return }
        item.stampedAt = date
        save()
    }

    func saveNote(_ note: String, challengeID: String) {
        guard let item = entity(challengeID) else { return }
        item.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        save()
    }

    private func entity(_ id: String) -> ChallengeProgressEntity? {
        var descriptor = FetchDescriptor<ChallengeProgressEntity>(predicate: #Predicate { $0.challengeID == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    private func save() {
        do { try context.save() } catch { assertionFailure("Could not save progress: \(error)") }
    }
}

// MARK: - In memory (previews and tests)

@MainActor
final class InMemoryProgressRepository: ProgressRepository {
    private(set) var records: [String: ProgressRecord]

    init(records: [ProgressRecord] = []) {
        self.records = Dictionary(uniqueKeysWithValues: records.map { ($0.challengeID, $0) })
    }

    func all() -> [ProgressRecord] { Array(records.values) }
    func record(for challengeID: String) -> ProgressRecord? { records[challengeID] }

    @discardableResult
    func start(_ challenge: Challenge, cityID: String) -> ProgressRecord {
        if let existing = records[challenge.id] { return existing }
        let new = ProgressRecord(challengeID: challenge.id,
                                 stepsDone: Array(repeating: false, count: challenge.steps.count),
                                 startedAt: .now, stampedAt: nil, note: "", cityID: cityID)
        records[challenge.id] = new
        return new
    }

    func setStep(_ index: Int, done: Bool, challengeID: String) {
        guard var item = records[challengeID], index >= 0 else { return }
        if index >= item.stepsDone.count {
            item.stepsDone += Array(repeating: false, count: index - item.stepsDone.count + 1)
        }
        item.stepsDone[index] = done
        records[challengeID] = item
    }

    func stamp(challengeID: String, at date: Date) {
        guard var item = records[challengeID], item.stampedAt == nil else { return }
        item.stampedAt = date
        records[challengeID] = item
    }

    func saveNote(_ note: String, challengeID: String) {
        guard var item = records[challengeID] else { return }
        item.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        records[challengeID] = item
    }
}
