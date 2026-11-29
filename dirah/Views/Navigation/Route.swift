import SwiftUI

/// Every screen you can push onto a tab's navigation stack.
enum Route: Hashable {
    case challenge(String)
    case region(RegionID)
    case postcard(String)
    case about
}

/// Builds the screen for a route. Keeping this in one place means a screen is
/// always created with its view model the same way, whichever tab opens it.
struct RouteDestination: View {
    let route: Route
    let dependencies: AppDependencies

    var body: some View {
        switch route {
        case .challenge(let id):
            if let challenge = dependencies.catalog.challenge(id: id) {
                ChallengeView(viewModel: ChallengeViewModel(challenge: challenge, dependencies: dependencies),
                              dependencies: dependencies)
            }
        case .region(let id):
            if let region = dependencies.catalog.region(id) {
                RegionView(viewModel: RegionViewModel(region: region, dependencies: dependencies))
            }
        case .postcard(let id):
            if let challenge = dependencies.catalog.challenge(id: id) {
                PostcardView(viewModel: PostcardViewModel(challenge: challenge, dependencies: dependencies))
            }
        case .about:
            AboutView()
        }
    }
}
