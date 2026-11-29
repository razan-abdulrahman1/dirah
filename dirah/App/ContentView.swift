import SwiftUI

/// The whole app wired together, in one place.
///
///     ContentView
///     ├── SplashView            the logo is stamped on (1.4 s)
///     ├── OnboardingView        first launch only: shake demo · one small thing · collect
///     └── MainTabView
///         ├── Discover          printer → ticket → ChallengeView → StampingView
///         ├── Stamps            regions → RegionView → ChallengeView / PostcardView
///         └── Settings          city · appearance · language · reminders → AboutView
///
/// Screens pushed inside a tab are built in `Views/Navigation/Route.swift`.
/// Every screen gets its data from `AppDependencies`, so the previews below
/// run the real app on sample progress, without touching your saved data.
struct ContentView: View {
    let dependencies: AppDependencies
    @State private var showsSplash = true
    @Environment(\.scenePhase) private var scenePhase

    private var settings: SettingsStore { dependencies.settings }

    var body: some View {
        ZStack {
            if showsSplash {
                SplashView()
                    .transition(.opacity)
            } else if settings.hasOnboarded {
                MainTabView(dependencies: dependencies)
                    .transition(.opacity)
            } else {
                OnboardingView(viewModel: OnboardingViewModel(dependencies: dependencies))
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: showsSplash)
        .animation(.easeInOut(duration: 0.35), value: settings.hasOnboarded)
        // The language picked inside the app: strings, numbers and right-to-left layout follow it.
        .environment(\.locale, settings.language.locale)
        .environment(\.layoutDirection, settings.language.resolvesToArabic ? .rightToLeft : .leftToRight)
        .id(settings.language)   // rebuild every screen so catalog text switches too
        .preferredColorScheme(colorScheme)
        .tint(Theme.accent)
        .task {
            try? await Task.sleep(for: .seconds(1.4))
            showsSplash = false
        }
        // Opening the app skips tonight's ticket; a new language rewrites waiting reminders.
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { refreshReminders() }
        }
        .onChange(of: settings.language) { refreshReminders() }
    }

    private func refreshReminders() {
        let inProgress = dependencies.progress.all()
            .filter { $0.status == .inProgress }
            .compactMap { dependencies.catalog.challenge(id: $0.challengeID) }
        Task { await dependencies.notifications.refresh(eveningTicket: settings.eveningTicket, inProgress: inProgress) }
    }

    private var colorScheme: ColorScheme? {
        switch settings.appearance {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

struct MainTabView: View {
    let dependencies: AppDependencies
    /// Kept per window, so switching the language doesn't throw you back to Discover.
    @SceneStorage("selectedTab") private var selectedTab = "discover"

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Discover", systemImage: "safari", value: "discover") {
                DiscoverView(viewModel: DiscoverViewModel(dependencies: dependencies), dependencies: dependencies)
            }
            Tab("Stamps", systemImage: "checkmark.seal", value: "stamps") {
                StampsView(viewModel: StampsViewModel(dependencies: dependencies), dependencies: dependencies)
            }
            Tab("Settings", systemImage: "gearshape", value: "settings") {
                SettingsView(viewModel: SettingsViewModel(dependencies: dependencies))
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)   // the Liquid Glass tab bar shrinks while scrolling
    }
}

/// The postmark logo is stamped onto the screen, like a hand pressing it down.
struct SplashView: View {
    @State private var showsLine = false

    var body: some View {
        VStack(spacing: 32) {
            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(width: 280)
                .stampImpact(delay: .milliseconds(250))
                .rotationEffect(.degrees(-6))
                .accessibilityLabel(Text("dirah"))
            Text("Small challenges from home")
                .font(.callout)
                .foregroundStyle(Theme.secondary)
                .opacity(showsLine ? 1 : 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .task {
            try? await Task.sleep(for: .milliseconds(700))
            withAnimation(.easeOut(duration: 0.4)) { showsLine = true }
        }
    }
}

extension View {
    /// Sheets and full-screen covers get the app's language and direction too.
    func followsAppLanguage() -> some View {
        environment(\.locale, AppLanguage.current.locale)
            .environment(\.layoutDirection, AppLanguage.current.resolvesToArabic ? .rightToLeft : .leftToRight)
    }
}

#Preview("Whole app") {
    ContentView(dependencies: .preview())
}

#Preview("First launch") {
    let deps = AppDependencies.preview()
    deps.settings.hasOnboarded = false
    return ContentView(dependencies: deps)
}

#Preview("Light") {
    let deps = AppDependencies.preview()
    deps.settings.appearance = .light
    return ContentView(dependencies: deps)
}

#Preview("Tabs") {
    MainTabView(dependencies: .preview())
}

#Preview("Splash") {
    SplashView()
}
