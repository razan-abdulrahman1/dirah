import SwiftUI

/// The postcard behind a stamp. The note is on the back, the stamp on the front.
struct PostcardView: View {
    @State private var viewModel: PostcardViewModel
    @FocusState private var editorFocused: Bool

    init(viewModel: PostcardViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                front.opacity(viewModel.isShowingNote ? 0 : 1)
                back.opacity(viewModel.isShowingNote ? 1 : 0)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            }
            .rotation3DEffect(.degrees(viewModel.isShowingNote ? 180 : 0), axis: (x: 0, y: 1, z: 0))
            .animation(.spring(response: 0.6, dampingFraction: 0.8), value: viewModel.isShowingNote)
            .frame(maxHeight: 460)

            Spacer(minLength: 0)
            buttons
        }
        .padding(Theme.gutter)
        .background(Theme.background)
        .navigationTitle(Text(viewModel.region?.name.text ?? ""))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var front: some View {
        VStack(spacing: 14) {
            if let region = viewModel.region {
                Image(region.stampImage).resizable().scaledToFit().frame(width: 180)
                    .overlay(alignment: .bottomTrailing) {
                        // The challenge's postmark lands on the region stamp.
                        PostmarkBadge(postmark: viewModel.challenge.postmark, isInked: true, size: 110,
                                      date: viewModel.record?.stampedAt)
                            .stampImpact(delay: .milliseconds(350))
                            .offset(x: 40, y: 30)
                            .accessibilityHidden(true)
                    }
            }
            Text(viewModel.challenge.title.text).font(.serifTitle(26))
            if let date = viewModel.record?.stampedAt {
                Text("Postmarked \(date.formatted(.dateTime.day().month(.wide).year())) · \(viewModel.cityName)")
                    .font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cardRadius))
    }

    private var back: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("DIRAH POST").font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
            if viewModel.isEditing {
                TextField("What will you remember from today?", text: $viewModel.draft, axis: .vertical)
                    .font(.system(.title2, design: .serif).italic())
                    .focused($editorFocused)
                    .padding(8)
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.accent, lineWidth: 1.5))
                    .onAppear { editorFocused = true }
            } else {
                Text(viewModel.note.isEmpty ? String(localized: "No note yet. Tap Edit my note to add one.") : viewModel.note)
                    .font(.system(.title2, design: .serif).italic())
                    .foregroundStyle(viewModel.note.isEmpty ? Theme.secondary : Theme.text)
            }
            Spacer()
            Divider()
            HStack {
                Text(viewModel.challenge.title.text).font(.footnote.weight(.semibold))
                Spacer()
                Text(viewModel.region?.name.text ?? "").font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(red: 1, green: 0.99, blue: 0.97), in: .rect(cornerRadius: Theme.cardRadius))
        .environment(\.colorScheme, .light) // a postcard is paper in both modes
    }

    private var buttons: some View {
        VStack(spacing: 4) {
            Button {
                viewModel.flip()
            } label: {
                WideLabel(title: LocalizedStringKey(viewModel.isShowingNote ? "See the stamp" : "Read my note"), systemImage: "arrow.triangle.2.circlepath")
            }
            .primaryAction()
            .disabled(viewModel.isEditing)

            Button {
                if viewModel.isEditing { viewModel.finishEditing() } else { viewModel.beginEditing() }
            } label: {
                WideLabel(title: LocalizedStringKey(viewModel.isEditing ? "Done" : "Edit my note"), systemImage: viewModel.isEditing ? "checkmark" : "pencil")
            }
            .secondaryAction()
        }
    }
}

#Preview {
    let deps = AppDependencies.preview()
    NavigationStack {
        PostcardView(viewModel: PostcardViewModel(challenge: deps.catalog.challenge(id: "central5")!, dependencies: deps))
    }
}
