import SwiftUI
import UIKit

struct SettingsView: View {
    @State private var viewModel: SettingsViewModel
    @State private var showsCityPicker = false
    @Environment(\.openURL) private var openURL

    init(viewModel: SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Your journey") {
                    HStack(spacing: 12) {
                        stat(value: "\(viewModel.challengesDone)",
                             label: viewModel.challengesDone == 1 ? "challenge done" : "challenges done")
                        stat(value: "\(viewModel.regionsStarted) / \(viewModel.regionCount)", label: "regions started")
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                Section("Preferences") {
                    Button { showsCityPicker = true } label: {
                        LabeledContent { Text(viewModel.cityName) } label: { Label("Home city", systemImage: "location") }
                    }
                    .foregroundStyle(Theme.text)

                    Picker(selection: Bindable(viewModel.settings).appearance) {
                        Text("System").tag(AppearanceChoice.system)
                        Text("Light").tag(AppearanceChoice.light)
                        Text("Dark").tag(AppearanceChoice.dark)
                    } label: { Label("Appearance", systemImage: "circle.lefthalf.filled") }

                    // Chosen right here, inside the app. Names stay in their own language
                    // so people can always find theirs.
                    Picker(selection: Bindable(viewModel.settings).language) {
                        Text("Phone language").tag(AppLanguage.system)
                        Text(verbatim: "العربية").tag(AppLanguage.arabic)
                        Text(verbatim: "English").tag(AppLanguage.english)
                    } label: { Label("Language", systemImage: "globe") }
                }

                Section {
                    Toggle(isOn: Bindable(viewModel.settings).shakeToPrint) {
                        Label("Shake to print", systemImage: "iphone.radiowaves.left.and.right")
                    }
                    Toggle(isOn: Binding(get: { viewModel.settings.eveningTicket },
                                         set: { on in Task { await viewModel.setEveningTicket(on) } })) {
                        Label("Evening ticket", systemImage: "bell")
                    }
                    Toggle(isOn: Binding(get: { viewModel.settings.nudges },
                                         set: { on in Task { await viewModel.setNudges(on) } })) {
                        Label("Nudge for unfinished ones", systemImage: "text.alignleft")
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    if viewModel.notificationsBlocked {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Notifications are off for dirah. Turn them on in Settings to get your evening ticket.")
                            Button("Open Settings") {
                                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                            }
                        }
                    } else {
                        Text("One ticket arrives each evening. No account. Your progress stays on this phone.")
                    }
                }

                Section {
                    NavigationLink(value: Route.about) { Label("About dirah", systemImage: "info.circle") }
                    Button { viewModel.settings.hasOnboarded = false } label: {
                        Label("Watch the intro again", systemImage: "play.circle")
                    }
                    .foregroundStyle(Theme.text)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .tint(Theme.accent)
            .navigationTitle("Settings")
            .navigationDestination(for: Route.self) { route in
                if route == .about {
                    AboutView(challenges: viewModel.challengeCount, regions: viewModel.regionCount, cities: viewModel.cities.count)
                }
            }
            .sheet(isPresented: $showsCityPicker) { CityPickerView(viewModel: viewModel).followsAppLanguage() }
            .onAppear { viewModel.refresh() }
        }
    }

    private func stat(value: String, label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.serifTitle(30))
            Text(label).font(.footnote).foregroundStyle(Theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.surface, in: .rect(cornerRadius: 18))
    }
}

/// What dirah is, why it exists, and how it works, in the app's own words.
struct AboutView: View {
    var challenges = 30
    var regions = 5
    var cities = 17

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(spacing: 10) {
                    Image("Logo").resizable().scaledToFit().frame(width: 220).rotationEffect(.degrees(-6)).offset(x: 30)
                        .accessibilityLabel(Text("dirah"))
                    Text("Small challenges from home").font(.title3.bold())
                }
                .frame(maxWidth: .infinity)

                section("What does dirah mean?") {
                    Text("In our dialect, dirah is home: the land you belong to, and the people in it.")
                }

                section("Why we made it") {
                    Text("Quality of life lives in small moments. Instead of another evening on the phone, dirah gives you one small thing from our culture to do today, alone or with the people you love.")
                }

                section("How it works") {
                    VStack(alignment: .leading, spacing: 14) {
                        step("iphone.radiowaves.left.and.right", "Shake your phone, and the printer prints a ticket.")
                        step("checklist", "Do the steps, and the ticket gets stamped.")
                        step("seal", "Five stamps from one region fill its stamp.")
                    }
                }

                HStack(spacing: 12) {
                    stat(challenges, "Challenges")
                    stat(regions, "Regions")
                    stat(cities, "Cities")
                }

                VStack(alignment: .leading, spacing: 0) {
                    info("Your data", "No account. Your stamps and notes stay on this phone.")
                    Divider()
                    info("Made by", "Razan, Rawa, Shahad, Shouq and Wateen")
                    Divider()
                    info("Built at", "Apple Developer Academy")
                }
                .background(Theme.surface, in: .rect(cornerRadius: 16))

                Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
                    .font(.footnote).foregroundStyle(Theme.secondary)
                    .frame(maxWidth: .infinity)
            }
            .padding(Theme.gutter)
        }
        .background(Theme.background)
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).foregroundStyle(Theme.ink)
            content().foregroundStyle(Theme.text)
        }
        .accessibilityElement(children: .combine)
    }

    private func step(_ symbol: String, _ text: LocalizedStringKey) -> some View {
        Label { Text(text) } icon: {
            Image(systemName: symbol).foregroundStyle(Theme.ink).frame(width: 28)
        }
    }

    private func stat(_ value: Int, _ label: LocalizedStringKey) -> some View {
        VStack(spacing: 2) {
            Text(value, format: .number).font(.title.bold())
            Text(label).font(.footnote).foregroundStyle(Theme.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Theme.surface, in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private func info(_ label: LocalizedStringKey, _ value: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.footnote).foregroundStyle(Theme.secondary)
            Text(value)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 12)
    }
}

#Preview("Settings") {
    SettingsView(viewModel: SettingsViewModel(dependencies: .preview()))
}

#Preview("About") {
    NavigationStack { AboutView() }
}
