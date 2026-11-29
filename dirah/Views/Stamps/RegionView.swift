import SwiftUI

/// One region: its picture, its stamp, its story, and its challenges.
struct RegionView: View {
    @State private var viewModel: RegionViewModel

    init(viewModel: RegionViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // The team's picture of the region, with its stamp filling up beside the name.
                Image(viewModel.region.hero)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 190)
                    .frame(maxWidth: .infinity)
                    .clipShape(.rect(cornerRadius: Theme.cardRadius))
                    .accessibilityHidden(true)
                HStack(alignment: .center, spacing: 16) {
                    StampView(region: viewModel.region, done: viewModel.stamped)
                        .frame(width: 96, height: 104)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(viewModel.region.name.text).font(.serifTitle(28)).foregroundStyle(Theme.text)
                        Text(viewModel.region.tagline.text)
                            .font(.system(.subheadline, design: .serif).italic())
                            .foregroundStyle(Theme.ink)
                        Text("\(min(viewModel.stamped, Region.challengesToComplete)) of \(Region.challengesToComplete) postmarks")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.secondary)
                        // Some regions have more than five challenges: say that any five count.
                        if viewModel.rows.count > Region.challengesToComplete {
                            Text("Any five fill the stamp")
                                .font(.caption)
                                .foregroundStyle(Theme.secondary)
                        }
                    }
                }
                .padding(.top, 6)
                Text(viewModel.region.summary.text).font(.subheadline).foregroundStyle(Theme.secondary)

                Picker("Filter", selection: $viewModel.filter) {
                    Text("New · \(viewModel.count(.new))").tag(RegionViewModel.Filter.new)
                    Text("Doing · \(viewModel.count(.doing))").tag(RegionViewModel.Filter.doing)
                    Text("Done · \(viewModel.count(.done))").tag(RegionViewModel.Filter.done)
                }
                .pickerStyle(.segmented)
                .padding(.top, 6)

                ForEach(viewModel.visibleRows) { row in
                    NavigationLink(value: row.status == .stamped ? Route.postcard(row.id) : Route.challenge(row.id)) {
                        RegionRow(row: row)
                    }
                    .buttonStyle(.plain)
                }
                // An empty tab still says what's next, never a blank space.
                if viewModel.visibleRows.isEmpty {
                    Text(LocalizedStringKey(emptyMessage))
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 28)
                }
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { viewModel.refresh() }
    }

    private var emptyMessage: String {
        switch viewModel.filter {
        case .new: "You started every challenge here. Keep going in Doing."
        case .doing: "Nothing in progress here. Pick one from New."
        case .done: "Finish a challenge here and its seal shows up."
        }
    }
}

private struct RegionRow: View {
    let row: RegionViewModel.Row

    var body: some View {
        HStack(spacing: 14) {
            // Each challenge shows its own postmark: grey until it's stamped.
            if row.status == .stamped {
                PostmarkBadge(postmark: row.challenge.postmark, isInked: true).stampImpact(delay: .milliseconds(200))
            } else {
                PostmarkBadge(postmark: row.challenge.postmark)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(row.challenge.title.text).font(.headline).foregroundStyle(Theme.text)
                HStack(spacing: 12) {
                    Label(row.challenge.kindName, systemImage: row.challenge.kindSymbol)
                    switch row.status {
                    case .notStarted: Label(row.challenge.durationText, systemImage: "clock")
                    case .inProgress: Text("\(row.doneSteps) of \(row.challenge.steps.count)")
                    case .stamped: Label("Postmarked", systemImage: "checkmark")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(Theme.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.forward").foregroundStyle(Theme.secondary)
        }
        .frame(minHeight: 74)
        .overlay(alignment: .top) { Rectangle().fill(Theme.separator).frame(height: 1) }
        .contentShape(.rect)
    }
}

#Preview {
    let deps = AppDependencies.preview()
    NavigationStack {
        RegionView(viewModel: RegionViewModel(region: deps.catalog.region(.central)!, dependencies: deps))
    }
}
