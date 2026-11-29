import SwiftUI

/// Stamping and writing are one moment: the stamp arrives and settles,
/// the postmark is pressed on it, then the note card slides in.
struct StampingView: View {
    @State private var viewModel: StampingViewModel
    @State private var showsNotificationAsk = false
    @FocusState private var noteFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(viewModel: StampingViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private var stamped: Bool { viewModel.phase == .stamped }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Spacer()
                    GlassCircleButton(systemImage: "arrow.counterclockwise", label: "Play the stamping again") {
                        Task { await viewModel.replay() }
                    }
                    .opacity(stamped ? 1 : 0)
                }
                Text("Ticket finished").font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(viewModel.challenge.title.text).font(.serifTitle(30)).foregroundStyle(Theme.text)
                    .multilineTextAlignment(.center)
                stamp
                    .frame(height: 250)
                caption
                if stamped {
                    // The note and its buttons scroll together, so the field is never hidden behind them.
                    VStack(spacing: 12) {
                        noteCard
                        buttons
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background)
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: viewModel.phase)
        .task { await viewModel.stamp() }
        .sheet(isPresented: $showsNotificationAsk, onDismiss: { dismiss() }) {
            NotificationAskView { allow in
                Task {
                    await viewModel.answerNotifications(allow: allow)
                    showsNotificationAsk = false
                }
            }
            .presentationDetents([.height(360)])
            .followsAppLanguage()
        }
    }

    private var stamp: some View {
        ZStack {
            if let region = viewModel.region {
                // The stamp arrives lifted, then settles flat before the seal is pressed on.
                StampView(region: region, done: viewModel.regionDone, showsCompleteSeal: stamped)
                    .frame(width: 190)
                    .scaleEffect(stamped ? 1 : 1.06)
                    .rotationEffect(.degrees(stamped ? -3 : 4))
                    .offset(y: stamped ? 0 : 24)
                    .shadow(color: .black.opacity(stamped ? 0.15 : 0.35), radius: stamped ? 6 : 18, y: stamped ? 4 : 14)
            }
            if stamped {
                // Appears only once stamped, so replaying the moment stamps it again.
                // The challenge's postmark, pressed onto the region stamp.
                PostmarkBadge(postmark: viewModel.challenge.postmark, isInked: true, size: 130, date: .now, showsWaves: true)
                    .stampImpact()
                    .opacity(0.92)
                    .offset(x: 40, y: 60)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(LocalizedStringKey(stamped ? "Stamped" : "Here comes your stamp…")))
    }

    private var caption: some View {
        VStack(spacing: 8) {
            Text(LocalizedStringKey(stamped ? "Postmarked. One step closer to the full stamp." : "Here comes your stamp…"))
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
            if let region = viewModel.region {
                HStack {
                    Text(region.name.text).font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("\(viewModel.regionDone) of \(Region.challengesToComplete) postmarks").font(.footnote).foregroundStyle(Theme.secondary)
                }
                ProgressView(value: Double(viewModel.regionDone), total: Double(Region.challengesToComplete)).tint(Theme.accent)
            }
        }
        .padding(.horizontal, 20)
    }

    private var noteCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(text: "Your note")
            Text("What will you remember from today?").font(.headline).foregroundStyle(Theme.text)
            TextField("Grandma doesn't measure the ghee. She feels it.", text: $viewModel.note, axis: .vertical)
                .lineLimit(3...6)
                .focused($noteFocused)
                .padding(12)
                .background(Theme.background, in: .rect(cornerRadius: 12))
        }
        .padding(16)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cardRadius))
        .shadow(color: .black.opacity(0.08), radius: 14, y: 8)
    }

    private var buttons: some View {
        VStack(spacing: 4) {
            Button { route(viewModel.saveNote()) } label: { WideLabel(title: "Save note") }
                .primaryAction()
                .disabled(viewModel.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            Button { route(viewModel.skipNote()) } label: { WideLabel(title: "Skip the note") }
                .secondaryAction()
        }
    }

    private func route(_ next: StampingViewModel.Next) {
        noteFocused = false
        switch next {
        case .askNotifications: showsNotificationAsk = true
        case .done: dismiss()
        }
    }
}

/// The lifted bottom corner of a sticker that hasn't been pressed down yet.
/// Asked once, right after the first stamp, when the value is clear.
struct NotificationAskView: View {
    let answer: (Bool) -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "bell").font(.title2).foregroundStyle(Theme.ink)
                .frame(width: 56, height: 56).background(Theme.background, in: .circle)
            Text("A ticket every evening?").font(.serifTitle(26))
            Text("We'll send one small challenge each evening, and a gentle nudge if one is waiting for you.")
                .font(.subheadline).foregroundStyle(Theme.secondary).multilineTextAlignment(.center)
            Button { answer(true) } label: { WideLabel(title: "Turn on reminders") }.primaryAction()
            Button { answer(false) } label: { WideLabel(title: "Not now") }.secondaryAction()
        }
        .padding(Theme.gutter)
    }
}

#Preview("Stamping") {
    let deps = AppDependencies.preview()
    StampingView(viewModel: StampingViewModel(challenge: deps.catalog.challenge(id: "central5")!, dependencies: deps))
}

#Preview("Reminder ask") {
    NotificationAskView { _ in }
}
