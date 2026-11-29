import Foundation
import Observation

/// The Stamps tab: one stamp per region, plus the notes written so far.
@MainActor
@Observable
final class StampsViewModel {
    enum Section: Hashable { case stamps, notes }

    struct RegionItem: Identifiable, Equatable {
        let region: Region
        let done: Int
        var id: RegionID { region.id }
        var isComplete: Bool { done >= Region.challengesToComplete }
    }

    struct NoteItem: Identifiable, Equatable {
        let challenge: Challenge
        let record: ProgressRecord
        var id: String { challenge.id }
    }

    var section: Section = .stamps
    private(set) var regions: [RegionItem] = []
    private(set) var notes: [NoteItem] = []

    private let catalog: any ChallengeCatalogProviding
    private let progress: any ProgressRepository

    init(dependencies: AppDependencies) {
        catalog = dependencies.catalog
        progress = dependencies.progress
    }

    var totalPostmarks: Int { regions.reduce(0) { $0 + $1.done } }
    var maxPostmarks: Int { regions.count * Region.challengesToComplete }

    func refresh() {
        let stamped = progress.all().filter { $0.status == .stamped }
        let stampedIDs = Set(stamped.map(\.challengeID))
        regions = catalog.regions
            .map { region in
                let count = catalog.challenges(in: region.id).filter { stampedIDs.contains($0.id) }.count
                return RegionItem(region: region, done: min(count, Region.challengesToComplete))
            }
            // Finished stamps rise to the top, then the ones with most progress.
            .sorted { ($0.isComplete ? 1 : 0, $0.done) > ($1.isComplete ? 1 : 0, $1.done) }
        notes = stamped
            .filter { !$0.note.isEmpty }
            .sorted { ($0.stampedAt ?? .distantPast) > ($1.stampedAt ?? .distantPast) }
            .compactMap { record in catalog.challenge(id: record.challengeID).map { NoteItem(challenge: $0, record: record) } }
    }
}
