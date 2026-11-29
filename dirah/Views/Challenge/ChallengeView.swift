import SwiftUI

/// A challenge ticket with its steps. When every step is ticked, it can be stamped.
struct ChallengeView: View {
    @State private var viewModel: ChallengeViewModel
    @State private var showsStamping = false
    @Environment(\.dismiss) private var dismiss
    private let dependencies: AppDependencies

    init(viewModel: ChallengeViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    private var challenge: Challenge { viewModel.challenge }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                hero
                Label(challenge.place?.text ?? viewModel.region?.name.text ?? "", systemImage: "mappin")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .padding(.top, 10)
                Text(challenge.title.text).font(.serifTitle(30)).foregroundStyle(Theme.text)
                MetaRow(challenge: challenge)
                Text(challenge.summary.text).font(.body).foregroundStyle(Theme.secondary)
                steps.padding(.top, 8)
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(viewModel.stepsAreLocked ? Text("Postmarked") : Text("\(viewModel.doneCount) of \(viewModel.total) done"))
        .navigationBarTitleDisplayMode(.inline)
        // A bar that blurs the steps scrolling under it (iOS 26 scroll edge effect).
        .safeAreaBar(edge: .bottom) { bottomBar }
        .sensoryFeedback(.selection, trigger: viewModel.doneCount)
        .sensoryFeedback(.success, trigger: viewModel.isReplaying) { old, new in old && !new }
        .fullScreenCover(isPresented: $showsStamping, onDismiss: {
            viewModel.refresh()
            if viewModel.isStamped { dismiss() }
        }) {
            StampingView(viewModel: StampingViewModel(challenge: challenge, dependencies: dependencies))
                .followsAppLanguage()
        }
    }

    private var hero: some View {
        ChallengeCover(challenge: challenge)
            .frame(height: 180)
            .frame(maxWidth: .infinity)
            .clipShape(.rect(cornerRadius: Theme.cardRadius))
            .overlay(alignment: .bottomTrailing) {
                // The postmark this challenge earns, inside the picture so it never covers the text below.
                PostmarkBadge(postmark: challenge.postmark, isInked: true, size: 62)
                    .background(Theme.surface.opacity(0.92), in: .circle)
                    .padding(12)
            }
            .accessibilityHidden(true)
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel(text: "Steps")
            ProgressView(value: viewModel.fraction)
                .tint(Theme.accent)
                .padding(.vertical, 10)
                .accessibilityLabel(Text("Steps done"))
            ForEach(Array(challenge.steps.enumerated()), id: \.offset) { index, step in
                StepRow(number: index + 1, step: step,
                        isDone: viewModel.stepsDone[index], isLocked: viewModel.stepsAreLocked) {
                    withAnimation(.snappy) { viewModel.toggleStep(index) }
                }
            }
        }
    }

    @ViewBuilder private var bottomBar: some View {
        VStack(spacing: 4) {
            if viewModel.isReplaying {
                Button {
                    withAnimation { viewModel.finishReplay() }
                } label: {
                    WideLabel(title: LocalizedStringKey(viewModel.canFinishReplay ? "Finish" : "Finish the steps"), systemImage: "checkmark")
                }
                .primaryAction()
                .disabled(!viewModel.canFinishReplay)
                Text("Replays don’t add to your stamp.").font(.footnote).foregroundStyle(Theme.secondary)
            } else if viewModel.isStamped {
                Button {
                    withAnimation { viewModel.replay() }
                } label: { WideLabel(title: "Do it again", systemImage: "arrow.counterclockwise") }
                    .secondaryAction()
            } else {
                Button {
                    showsStamping = true
                } label: {
                    WideLabel(title: LocalizedStringKey(viewModel.canStamp ? "Stamp it" : "Finish the steps to stamp it"), systemImage: "checkmark.seal")
                }
                .primaryAction()
                .disabled(!viewModel.canStamp)
                Button {
                    viewModel.saveForLater()
                    dismiss()
                } label: { WideLabel(title: "Save for later") }
                    .secondaryAction()
            }
        }
        .padding(.horizontal, Theme.gutter)
        .padding(.vertical, 8)
    }
}

/// One step: a tick, its title and text, and an official link when it has one.
struct StepRow: View {
    let number: Int
    let step: Challenge.Step
    let isDone: Bool
    let isLocked: Bool
    let toggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: toggle) {
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        Circle().strokeBorder(isDone ? Color.clear : Theme.secondary, lineWidth: 2)
                        if isDone {
                            Circle().fill(Theme.accent)
                            Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(.white)
                        }
                    }
                    .frame(width: 26, height: 26)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(step.title.text)
                            .font(.headline)
                            .foregroundStyle(isDone ? Theme.secondary : Theme.text)
                        Text(step.text.text)
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondary)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(isLocked)
            .accessibilityLabel(Text("Step \(number): \(step.title.text)"))
            .accessibilityHint(Text(step.text.text))
            .accessibilityAddTraits(isDone ? .isSelected : [])

            if let link = step.link {
                Link(destination: link) {
                    Label("Visitor info", systemImage: "arrow.up.right.square")
                        .font(.subheadline.weight(.semibold))
                }
                .tint(Theme.ink)
                .padding(.leading, 40)
            }
        }
        .padding(.vertical, 16)
        .overlay(alignment: .top) { Rectangle().fill(Theme.separator).frame(height: 1) }
    }
}

#Preview("In progress") {
    let deps = AppDependencies.preview()
    NavigationStack {
        ChallengeView(viewModel: ChallengeViewModel(challenge: deps.catalog.challenge(id: "central1")!, dependencies: deps),
                      dependencies: deps)
    }
}

#Preview("Stamped, replay") {
    let deps = AppDependencies.preview()
    NavigationStack {
        ChallengeView(viewModel: ChallengeViewModel(challenge: deps.catalog.challenge(id: "central5")!, dependencies: deps),
                      dependencies: deps)
    }
}

#Preview("New") {
    let deps = AppDependencies.preview()
    NavigationStack {
        ChallengeView(viewModel: ChallengeViewModel(challenge: deps.catalog.challenge(id: "central2")!, dependencies: deps),
                      dependencies: deps)
    }
}
