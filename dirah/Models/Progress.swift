import Foundation
import SwiftData

/// Where the person is with one challenge.
enum ChallengeStatus: Equatable, Sendable {
    case notStarted
    case inProgress
    case stamped
}

/// A plain value copy of saved progress. Views and view models only ever see
/// this type, never the SwiftData object, so they stay easy to test.
struct ProgressRecord: Equatable, Sendable {
    let challengeID: String
    var stepsDone: [Bool]
    var startedAt: Date
    var stampedAt: Date?
    var note: String
    var cityID: String

    var status: ChallengeStatus { stampedAt == nil ? .inProgress : .stamped }
    var doneCount: Int { stepsDone.filter { $0 }.count }
    var allStepsDone: Bool { !stepsDone.isEmpty && stepsDone.allSatisfy { $0 } }
}

/// What SwiftData writes to disk.
@Model
final class ChallengeProgressEntity {
    @Attribute(.unique) var challengeID: String
    var stepsDone: [Bool]
    var startedAt: Date
    var stampedAt: Date?
    var note: String
    var cityID: String

    init(challengeID: String, stepCount: Int, cityID: String, startedAt: Date = .now) {
        self.challengeID = challengeID
        self.stepsDone = Array(repeating: false, count: stepCount)
        self.startedAt = startedAt
        self.stampedAt = nil
        self.note = ""
        self.cityID = cityID
    }

    var record: ProgressRecord {
        ProgressRecord(challengeID: challengeID, stepsDone: stepsDone, startedAt: startedAt,
                       stampedAt: stampedAt, note: note, cityID: cityID)
    }
}
