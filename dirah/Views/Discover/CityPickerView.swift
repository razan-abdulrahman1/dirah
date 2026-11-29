import SwiftUI
import UIKit

/// Choose the city your outings come from: by GPS, or from the list.
struct CityPickerView: View {
    @State private var viewModel: SettingsViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    init(viewModel: SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        Task { if await viewModel.useCurrentLocation() { dismiss() } }
                    } label: {
                        HStack {
                            Label("Use my current location", systemImage: "location.fill")
                            Spacer()
                            if viewModel.isLocating { ProgressView() }
                        }
                        .frame(minHeight: 44)
                    }
                    .disabled(viewModel.isLocating)
                } footer: {
                    locationFooter
                }

                Section {
                    ForEach(viewModel.cities) { city in
                        Button {
                            viewModel.selectCity(city)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(city.name.text).foregroundStyle(Theme.text)
                                    Text(viewModel.regionName(for: city)).font(.footnote).foregroundStyle(Theme.secondary)
                                }
                                Spacer()
                                if city.id == viewModel.settings.homeCityID {
                                    Image(systemName: "checkmark").foregroundStyle(Theme.accent).fontWeight(.semibold)
                                }
                            }
                            .frame(minHeight: 44)
                        }
                        .accessibilityAddTraits(city.id == viewModel.settings.homeCityID ? .isSelected : [])
                    }
                } header: {
                    Text("Saudi cities")
                } footer: {
                    Text("Your city picks your outings. Crafts come from every region.")
                }
            }
            .navigationTitle("Your city")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                }
            }
            .sensoryFeedback(.selection, trigger: viewModel.settings.homeCityID)
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder private var locationFooter: some View {
        switch viewModel.locationError {
        case .denied:
            VStack(alignment: .leading, spacing: 6) {
                Text("Location is off for dirah. You can turn it on in Settings, or pick your city below.")
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
        case .unavailable:
            Text("We couldn't find your location. Pick your city below.")
        case nil:
            Text("Used once to find your city. Your location isn't saved.")
        }
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        CityPickerView(viewModel: SettingsViewModel(dependencies: .preview()))
    }
}
