import SwiftUI

/// The team's onboarding, three pages:
/// 1. The printer: shake and print a real first ticket.
/// 2. The stamps. 3. Location: the map, then the location ask.
struct OnboardingView: View {
    @State private var viewModel: OnboardingViewModel

    init(viewModel: OnboardingViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar

            TabView(selection: $viewModel.page) {
                ShakePage(viewModel: viewModel).tag(0)
                PageLayout(title: "Collect the postmarks",
                           message: "Every challenge you finish adds a postmark. Five bring the whole stamp to colour.") {
                    StampCollage()
                }
                .tag(1)
                PageLayout(title: "Where do you live?",
                           message: "Your city picks your outings. Crafts come from every region.") {
                    // Only the map: no labels, no dots.
                    Image("OnboardingMap").resizable().scaledToFit()
                        .padding(.horizontal, 36)
                }
                .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            PageIndicator(count: OnboardingViewModel.pageCount, current: viewModel.page) { index in
                withAnimation { viewModel.page = index }
            }

            Button { withAnimation { viewModel.next() } } label: {
                WideLabel(title: LocalizedStringKey(viewModel.isLastPage ? "Let's start" : "Next"))
            }
            .primaryAction()
            .padding(.horizontal, Theme.gutter)
            .padding(.bottom, 12)
        }
        .background(Theme.background)
        .sensoryFeedback(.selection, trigger: viewModel.page)
        .onShake(isEnabled: viewModel.page == 0) { Task { await viewModel.tryShake() } }
        .sheet(isPresented: $viewModel.showsLocationAsk) {
            LocationAskView(isLocating: viewModel.isLocating,
                            allow: { Task { await viewModel.allowLocation() } },
                            later: { viewModel.later() })
                .presentationDetents([.height(380)])
                .followsAppLanguage()
        }
    }

    /// Back on the leading side, Skip on the trailing side. Each hides where it has
    /// no use, but stays laid out so the bar doesn't shift.
    private var topBar: some View {
        HStack {
            Button { withAnimation { viewModel.back() } } label: {
                Label("Back", systemImage: "chevron.backward").labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
            }
            .opacity(viewModel.isFirstPage ? 0 : 1)
            .disabled(viewModel.isFirstPage)
            Spacer()
            Button("Skip") { viewModel.finish() }
                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                .opacity(viewModel.isLastPage ? 0 : 1)
                .disabled(viewModel.isLastPage)
        }
        .font(.body.weight(.semibold))
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, Theme.gutter)
    }
}

/// The layout every page shares: an illustration, then a title and message, centred.
private struct PageLayout<Illustration: View, Footer: View>: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    @ViewBuilder var illustration: Illustration
    @ViewBuilder var footer: Footer

    init(title: LocalizedStringKey, message: LocalizedStringKey,
         @ViewBuilder illustration: () -> Illustration,
         @ViewBuilder footer: () -> Footer) {
        self.title = title
        self.message = message
        self.illustration = illustration()
        self.footer = footer()
    }

    var body: some View {
        VStack(spacing: 0) {
            illustration
                .frame(maxWidth: .infinity)
                .frame(height: 390)
                .accessibilityHidden(true)
            Spacer(minLength: 20)
            VStack(spacing: 12) {
                Text(title).font(.serifTitle(28)).foregroundStyle(Theme.text)
                Text(message).foregroundStyle(Theme.secondary)
                footer
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 32)
            Spacer(minLength: 20)
        }
    }
}

extension PageLayout where Footer == EmptyView {
    init(title: LocalizedStringKey, message: LocalizedStringKey,
         @ViewBuilder illustration: () -> Illustration) {
        self.init(title: title, message: message, illustration: illustration, footer: { EmptyView() })
    }
}

/// Page one: shake (or tap) and the printer really prints a first ticket out of its slot.
private struct ShakePage: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        PageLayout(title: LocalizedStringKey(viewModel.demo == .done ? "There it is" : "Shake your phone"),
                   message: LocalizedStringKey(viewModel.demo == .done
                       ? "Your first ticket. Every shake prints a small challenge from Saudi culture that fits your day."
                       : "Give it a try. Shake your phone now and the printer hands you a challenge.")) {
            // The same printer and ticket as Discover, with a real ticket picked for this person.
            TicketPrinter(ticket: viewModel.demoTicket, region: viewModel.demoRegion,
                          state: viewModel.printerState)
                .padding(.horizontal, Theme.gutter)
        } footer: {
            if viewModel.demo == .idle {
                Button { Task { await viewModel.tryShake() } } label: {
                    Label("Shake to try", systemImage: "iphone.gen3.radiowaves.left.and.right")
                }
                .buttonStyle(.glass)
                .padding(.top, 4)
            }
        }
        .sensoryFeedback(.success, trigger: viewModel.demo) { _, new in new == .done }
    }
}

/// The five region stamps, with the Western stamp on top in the middle.
private struct StampCollage: View {
    var body: some View {
        ZStack {
            stamp("Eastern", width: 120, x: -100, y: -95, angle: -10)
            stamp("Southern", width: 112, x: 100, y: -100, angle: 10)
            stamp("Northern", width: 116, x: -95, y: 95, angle: -6)
            stamp("Central", width: 124, x: 95, y: 92, angle: 4)
            stamp("Western", width: 176, x: 0, y: 0, angle: 0)
        }
    }

    /// The stamp in the app's language: Arabic text on it in Arabic, English in English.
    private func stamp(_ name: String, width: CGFloat, x: CGFloat, y: CGFloat, angle: Double) -> some View {
        Image(AppLanguage.isArabic ? "\(name)-ar" : name)
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .rotationEffect(.degrees(angle))
            .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
            .offset(x: x, y: y)
    }
}

/// The current page's dot is wider. Tapping a dot opens its page.
private struct PageIndicator: View {
    let count: Int
    let current: Int
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { index in
                Button { onSelect(index) } label: {
                    Capsule()
                        .fill(index == current ? Theme.ink : Theme.ink.opacity(0.25))
                        .frame(width: index == current ? 32 : 8, height: 8)
                        .padding(.horizontal, 6)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .animation(.spring(duration: 0.3), value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Page \(current + 1) of \(count)"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onSelect(min(current + 1, count - 1))
            case .decrement: onSelect(max(current - 1, 0))
            @unknown default: break
            }
        }
    }
}

/// The team's location popup, asked before iOS does, so people know why.
struct LocationAskView: View {
    let isLocating: Bool
    let allow: () -> Void
    let later: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "location.circle.fill")
                .font(.system(size: 52))
                .foregroundStyle(Theme.ink)
                .accessibilityHidden(true)
            Text("Let's find your city").font(.title2.weight(.bold)).foregroundStyle(Theme.text)
            Text("We use your location once to pick the closest city, so its outings print for you. It stays on your phone and isn't saved.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
                .multilineTextAlignment(.center)
            Spacer(minLength: 4)
            Button(action: allow) {
                if isLocating { ProgressView().frame(maxWidth: .infinity) } else { WideLabel(title: "Allow location") }
            }
            .primaryAction()
            .disabled(isLocating)
            Button(action: later) { WideLabel(title: "Later, I'll pick my city") }
                .secondaryAction()
        }
        .padding(Theme.gutter)
        .padding(.top, 8)
    }
}

#Preview("Onboarding") {
    OnboardingView(viewModel: OnboardingViewModel(dependencies: .preview()))
}

#Preview("Location ask") {
    Color.clear.sheet(isPresented: .constant(true)) {
        LocationAskView(isLocating: false, allow: {}, later: {})
            .presentationDetents([.height(380)])
    }
}
