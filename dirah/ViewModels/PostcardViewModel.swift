import Foundation
import Observation

/// The postcard behind a stamp: flip it to read the note, and edit the note.
@MainActor
@Observable
final class PostcardViewModel {
    let challenge: Challenge
    private(set) var record: ProgressRecord?
    var isShowingNote = false   // open on the stamp, so the postmark is seen landing
    private(set) var isEditing = false
    var draft = ""

    private let catalog: any ChallengeCatalogProviding
    private let progress: any ProgressRepository

    init(challenge: Challenge, dependencies: AppDependencies) {
        self.challenge = challenge
        catalog = dependencies.catalog
        progress = dependencies.progress
        record = dependencies.progress.record(for: challenge.id)
    }

    var region: Region? { catalog.region(challenge.region) }
    var cityName: String { record.flatMap { catalog.city(id: $0.cityID)?.name.text } ?? "" }
    var note: String { record?.note ?? "" }

    func flip() { guard !isEditing else { return }; isShowingNote.toggle() }

    func beginEditing() {
        draft = note
        isShowingNote = true
        isEditing = true
    }

    func finishEditing() {
        progress.saveNote(draft, challengeID: challenge.id)
        record = progress.record(for: challenge.id)
        isEditing = false
    }
}
