import SwiftUI

/// My stamps and my notes, side by side under one tab.
struct StampsView: View {
    @State private var viewModel: StampsViewModel
    @State private var path: [Route] = []
    private let dependencies: AppDependencies

    init(viewModel: StampsViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Picker("Section", selection: $viewModel.section) {
                        Text("My stamps").tag(StampsViewModel.Section.stamps)
                        Text("Notes").tag(StampsViewModel.Section.notes)
                    }
                    .pickerStyle(.segmented)

                    switch viewModel.section {
                    case .stamps: stamps
                    case .notes: notes
                    }
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            .navigationTitle("Stamps")
            .navigationDestination(for: Route.self) { RouteDestination(route: $0, dependencies: dependencies) }
            .onAppear { viewModel.refresh() }
        }
    }

    private var stamps: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("\(viewModel.totalPostmarks) of \(viewModel.maxPostmarks) postmarks")
                .font(.subheadline).foregroundStyle(Theme.secondary)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 18) {
                ForEach(viewModel.regions) { item in
                    NavigationLink(value: Route.region(item.id)) {
                        VStack(spacing: 8) {
                            StampView(region: item.region, done: item.done)
                                .frame(height: 150)
                            Text(item.region.name.text).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                            Text("\(item.done) of \(Region.challengesToComplete)").font(.caption).foregroundStyle(Theme.secondary)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity)
                        .background(Theme.surface, in: .rect(cornerRadius: Theme.cardRadius))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder private var notes: some View {
        if viewModel.notes.isEmpty {
            ContentUnavailableView("No notes yet", systemImage: "text.quote",
                                   description: Text("Finish a challenge and write what you'll remember. Your notes live here, behind their stamps."))
        } else {
            ForEach(viewModel.notes) { item in
                NavigationLink(value: Route.postcard(item.id)) {
                    NoteRow(item: item, regionName: dependencies.catalog.region(item.challenge.region)?.name.text ?? "")
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct NoteRow: View {
    let item: StampsViewModel.NoteItem
    let regionName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let date = item.record.stampedAt {
                Text(date, format: .dateTime.day().month(.wide)).font(.caption).foregroundStyle(Theme.secondary)
            }
            Text(item.record.note)
                .font(.system(.title3, design: .serif).italic())
                .foregroundStyle(Theme.text)
                .lineLimit(4)
            Divider()
            HStack {
                Text(item.challenge.title.text).font(.footnote.weight(.semibold))
                Spacer()
                Text(regionName).font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .padding(16)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cardRadius))
    }
}

#Preview {
    let deps = AppDependencies.preview()
    StampsView(viewModel: StampsViewModel(dependencies: deps), dependencies: deps)
}
