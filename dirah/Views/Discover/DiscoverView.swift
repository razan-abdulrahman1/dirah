import SwiftUI

struct DiscoverView: View {
    @State private var viewModel: DiscoverViewModel
    @State private var path: [Route] = []
    @State private var showsCityPicker = false
    @State private var isOnScreen = false   // the tab stays alive behind other tabs
    private let dependencies: AppDependencies

    init(viewModel: DiscoverViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: 16) {
                KindPicker(kinds: viewModel.kinds) { viewModel.toggle($0) }
                    .disabled(viewModel.printerState == .printing)
                stage
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, Theme.gutter)
            .background(Theme.background)
            .safeAreaInset(edge: .bottom) { actions }
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: viewModel.printerState)
            .navigationTitle("Discover")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showsCityPicker = true } label: {
                        Label(viewModel.cityName, systemImage: "location")
                            .labelStyle(.titleAndIcon)
                    }
                    .accessibilityLabel(Text("Change city, currently \(viewModel.cityName)"))
                }
            }
            .navigationDestination(for: Route.self) { RouteDestination(route: $0, dependencies: dependencies) }
            .sheet(isPresented: $showsCityPicker, onDismiss: { viewModel.reset(); viewModel.refresh() }) {
                CityPickerView(viewModel: SettingsViewModel(dependencies: dependencies))
                    .followsAppLanguage()
            }
            .onShake(isEnabled: viewModel.canShake && path.isEmpty && isOnScreen && !showsCityPicker) {
                Task { await viewModel.printTicket() }
            }
            // Native haptics: a soft tap when printing starts, success when the ticket is out.
            .sensoryFeedback(.impact(weight: .light), trigger: viewModel.printerState) { _, new in new == .printing }
            .sensoryFeedback(.success, trigger: viewModel.printerState) { _, new in new == .ready }
            .onAppear { isOnScreen = true; viewModel.refresh() }
            // If people allowed location, the closest city is picked quietly.
            .task { await viewModel.locateIfNeeded() }
            .onDisappear { isOnScreen = false }
        }
    }

    // MARK: Parts

    private var stage: some View {
        VStack(spacing: 14) {
            if viewModel.printerState == .idle, let item = viewModel.inProgress {
                ContinueCard(item: item) { path.append(.challenge(item.challenge.id)) }
            }
            if let empty = viewModel.emptyState, viewModel.printerState == .idle {
                EmptyStateView(state: empty, cityName: viewModel.cityName,
                               showKind: { viewModel.include($0) },
                               changeCity: { showsCityPicker = true })
            }
            TicketPrinter(ticket: viewModel.ticket,
                          region: viewModel.ticket.flatMap { viewModel.region(for: $0) },
                          state: viewModel.printerState)
        }
    }

    @ViewBuilder private var actions: some View {
        VStack(spacing: 8) {
            switch viewModel.printerState {
            case .ready:
                Button {
                    if let challenge = viewModel.startTicket() { path.append(.challenge(challenge.id)) }
                } label: { WideLabel(title: LocalizedStringKey(viewModel.isReplayTicket ? "Do it again" : viewModel.isContinueTicket ? "Pick up where you left off" : "Start challenge")) }
                .primaryAction()
                Button { Task { await viewModel.printTicket() } } label: {
                    WideLabel(title: "Print another", systemImage: "arrow.2.squarepath")
                }
                .secondaryAction()
            case .idle, .printing:
                Button { Task { await viewModel.printTicket() } } label: {
                    WideLabel(title: LocalizedStringKey(viewModel.printerState == .printing ? "Printing…" : "Print a ticket"),
                              systemImage: "printer")
                }
                .primaryAction()
                .disabled(viewModel.printerState == .printing || viewModel.emptyState != nil)
                if dependencies.settings.shakeToPrint {
                    Label("or shake your phone", systemImage: "iphone.gen3.radiowaves.left.and.right")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                        .symbolEffect(.wiggle, options: .repeat(.periodic(delay: 3)))
                }
            }
        }
        .padding(.horizontal, Theme.gutter)
        .padding(.vertical, 8)
    }
}


/// Craft, outing, or both. Two Liquid Glass toggles that melt together.
private struct KindPicker: View {
    let kinds: Set<ChallengeKind>
    let toggle: (ChallengeKind) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What fits your day?").font(.system(.title3, design: .serif)).foregroundStyle(Theme.text)
            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    chip(.craft, title: "Craft", symbol: "hand.raised")
                    chip(.outing, title: "Outing", symbol: "figure.walk")
                }
            }
            Text(caption).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }

    private var caption: LocalizedStringKey {
        switch (kinds.contains(.craft), kinds.contains(.outing)) {
        case (true, false): "Crafts work anywhere."
        case (false, true): "Outings are near your city."
        default: "Crafts from everywhere, outings near you."   // nothing picked shows all
        }
    }

    @ViewBuilder
    private func chip(_ value: ChallengeKind, title: LocalizedStringKey, symbol: String) -> some View {
        let on = kinds.contains(value)
        let button = Button { toggle(value) } label: {
            Label(title, systemImage: symbol).font(.subheadline.weight(.semibold))
        }
        if on {
            button.buttonStyle(.glassProminent).tint(Theme.accent).accessibilityAddTraits(.isSelected)
        } else {
            button.buttonStyle(.glass)
        }
    }
}

private struct ContinueCard: View {
    let item: DiscoverViewModel.InProgress
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: 12) {
                ChallengeCover(challenge: item.challenge)
                    .frame(width: 52, height: 52).clipShape(.rect(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text("In progress · \(item.done) of \(item.total)")
                        .font(.caption.weight(.semibold)).foregroundStyle(Theme.ink)
                    Text(item.challenge.title.text).font(.headline).foregroundStyle(Theme.text)
                    ProgressView(value: Double(item.done), total: Double(item.total)).tint(Theme.accent)
                }
                Image(systemName: "chevron.forward").foregroundStyle(Theme.secondary)
            }
            .padding(14)
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Continue \(item.challenge.title.text), \(item.done) of \(item.total) steps done"))
    }
}

private struct EmptyStateView: View {
    let state: DiscoverViewModel.EmptyState
    let cityName: String
    let showKind: (ChallengeKind) -> Void
    let changeCity: () -> Void

    var body: some View {
        switch state {
        case .noneOfKind(let kind):
            ContentUnavailableView {
                Label(LocalizedStringKey(kind == .outing ? "No outings here yet" : "No crafts left"),
                      systemImage: kind == .outing ? "figure.walk" : "hand.raised")
            } actions: {
                Button(LocalizedStringKey(kind == .outing ? "Show crafts too" : "Show outings too")) {
                    showKind(kind == .outing ? .craft : .outing)
                }
                .buttonStyle(.glass)
            }
        case .allStarted:
            // Never a dead end: say what to do next, and offer a way out.
            ContentUnavailableView {
                Label("All your tickets are started", systemImage: "ticket")
            } description: {
                Text("Finish one you started and the printer is ready again, or pick another city for new outings.")
            } actions: {
                Button("Change city", action: changeCity).buttonStyle(.glass)
            }
        }
    }
}

#Preview("Discover") {
    let deps = AppDependencies.preview()
    DiscoverView(viewModel: DiscoverViewModel(dependencies: deps), dependencies: deps)
}

#Preview("Discover · Light") {
    let deps = AppDependencies.preview()
    DiscoverView(viewModel: DiscoverViewModel(dependencies: deps), dependencies: deps)
        .preferredColorScheme(.light)
}
