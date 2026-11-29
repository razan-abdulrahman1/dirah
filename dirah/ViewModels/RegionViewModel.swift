import Foundation
import Observation

/// One region: its stamp and its five challenges split by status.
@MainActor
@Observable
final class RegionViewModel {
    enum Filter: CaseIterable, Hashable { case new, doing, done }

    struct Row: Identifiable, Equatable {
        let challenge: Challenge
        let status: ChallengeStatus
        let doneSteps: Int
        var id: String { challenge.id }
    }

    let region: Region
    var filter: Filter = .new
    private(set) var rows: [Row] = []

    private let catalog: any ChallengeCatalogProviding
    private let progress: any ProgressRepository

    init(region: Region, dependencies: AppDependencies) {
        self.region = region
        catalog = dependencies.catalog
        progress = dependencies.progress
    }

    var visibleRows: [Row] { rows.filter { Self.filter(for: $0.status) == filter } }
    func count(_ filter: Filter) -> Int { rows.filter { Self.filter(for: $0.status) == filter }.count }
    var stamped: Int { min(count(.done), Region.challengesToComplete) }

    func refresh() {
        rows = catalog.challenges(in: region.id).map { challenge in
            let record = progress.record(for: challenge.id)
            return Row(challenge: challenge, status: record?.status ?? .notStarted, doneSteps: record?.doneCount ?? 0)
        }
        // Land on the first tab that has something in it.
        if count(filter) == 0, let first = Filter.allCases.first(where: { count($0) > 0 }) { filter = first }
    }

    private static func filter(for status: ChallengeStatus) -> Filter {
        switch status {
        case .notStarted: .new
        case .inProgress: .doing
        case .stamped: .done
        }
    }
}
