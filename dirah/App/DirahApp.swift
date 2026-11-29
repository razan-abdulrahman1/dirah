import SwiftUI
import SwiftData

@main
struct DirahApp: App {
    private let container: ModelContainer
    @State private var dependencies: AppDependencies

    init() {
        // Progress is saved on the phone with SwiftData, after every tick, stamp and note.
        do {
            container = try ModelContainer(for: ChallengeProgressEntity.self)
        } catch {
            // Never crash on launch: if the saved file can't be opened, the app still
            // works for this session, and the file on disk is left untouched.
            assertionFailure("Could not open the progress store: \(error)")
            container = try! ModelContainer(for: ChallengeProgressEntity.self,
                                            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        }
        _dependencies = State(initialValue: AppDependencies.live(context: container.mainContext))
    }

    var body: some Scene {
        WindowGroup {
            ContentView(dependencies: dependencies)
        }
        .modelContainer(container)
    }
}
