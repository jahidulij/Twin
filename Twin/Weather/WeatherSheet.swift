import SwiftUI

struct WeatherSheet: View {
    @EnvironmentObject var weather: WeatherStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [WeatherCity] = []
    @State private var searching = false
    @State private var searched = false

    var body: some View {
        NavigationStack {
            List {
                Section("Units") {
                    Picker("Temperature", selection: $weather.useFahrenheit) {
                        Text("°C").tag(false)
                        Text("°F").tag(true)
                    }
                    .pickerStyle(.segmented)
                }

                if let city = weather.city {
                    Section("Your city") {
                        Label(city.label, systemImage: "mappin.and.ellipse")
                        Button("Remove city", role: .destructive) {
                            weather.clearCity()
                        }
                    }
                }

                Section {
                    TextField("Search for a city", text: $query)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                    if searching {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Searching")
                                .foregroundStyle(.secondary)
                        }
                    }
                    ForEach(results) { city in
                        Button {
                            weather.setCity(city)
                            dismiss()
                        } label: {
                            Label(city.label, systemImage: "mappin")
                                .foregroundStyle(.primary)
                        }
                    }
                    if searched && !searching && results.isEmpty {
                        Text("No cities found.")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Find your city")
                } footer: {
                    Text("Weather comes from Open-Meteo. Only the city's coordinates are sent. Your own location is never used.")
                }
            }
            .navigationTitle("Weather")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task(id: query) {
                let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
                guard text.count >= 2 else {
                    results = []
                    searched = false
                    return
                }
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled else { return }
                searching = true
                let found = await weather.search(text)
                guard !Task.isCancelled else { return }
                results = found
                searching = false
                searched = true
            }
        }
    }
}
