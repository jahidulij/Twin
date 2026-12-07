import Foundation

@MainActor
final class WeatherStore: ObservableObject {
    struct Saved: Codable {
        var city: WeatherCity?
        var snapshot: WeatherSnapshot?
    }

    @Published private(set) var city: WeatherCity?
    @Published private(set) var snapshot: WeatherSnapshot?
    @Published private(set) var loading = false
    @Published private(set) var failed = false
    @Published var useFahrenheit: Bool {
        didSet { UserDefaults.standard.set(useFahrenheit, forKey: "weatherFahrenheit") }
    }

    private let file: String

    init(file: String = "weather.json") {
        self.file = file
        useFahrenheit = UserDefaults.standard.bool(forKey: "weatherFahrenheit")
        if let data = try? Data(contentsOf: Self.fileURL(file)),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            city = saved.city
            snapshot = saved.snapshot
        }
    }

    static func fileURL(_ name: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
    }

    private func persist() {
        let saved = Saved(city: city, snapshot: snapshot)
        guard let data = try? JSONEncoder().encode(saved) else { return }
        try? data.write(to: Self.fileURL(file), options: .atomic)
    }

    static func forecastURL(_ city: WeatherCity) -> URL? {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(city.latitude)),
            URLQueryItem(name: "longitude", value: String(city.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,weather_code,wind_speed_10m"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min,precipitation_probability_max"),
            URLQueryItem(name: "forecast_days", value: "1"),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        return components?.url
    }

    static func searchURL(_ query: String) -> URL? {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [
            URLQueryItem(name: "name", value: query),
            URLQueryItem(name: "count", value: "6"),
            URLQueryItem(name: "language", value: "en"),
            URLQueryItem(name: "format", value: "json")
        ]
        return components?.url
    }

    nonisolated private static func download(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    func put(_ new: WeatherSnapshot) {
        snapshot = new
        persist()
    }

    func setCity(_ new: WeatherCity, refresh shouldRefresh: Bool = true) {
        city = new
        snapshot = nil
        failed = false
        persist()
        if shouldRefresh {
            Task { await refresh(force: true) }
        }
    }

    func clearCity() {
        city = nil
        snapshot = nil
        failed = false
        persist()
    }

    func refresh(force: Bool = false) async {
        guard let current = city, !loading else { return }
        if !force,
           let last = snapshot?.updated,
           snapshot?.cityName == current.name,
           Date().timeIntervalSince(last) < 600 {
            return
        }
        guard let url = Self.forecastURL(current) else { return }
        loading = true
        failed = false
        defer { loading = false }
        do {
            let data = try await Self.download(url)
            let name = current.name
            let parsed = await Task.detached { WeatherParser.forecast(data, cityName: name) }.value
            guard let result = parsed else { throw URLError(.cannotParseResponse) }
            guard city == current else { return }
            snapshot = result
            persist()
        } catch {
            failed = true
        }
    }

    func search(_ query: String) async -> [WeatherCity] {
        guard let url = Self.searchURL(query),
              let data = try? await Self.download(url) else { return [] }
        return await Task.detached { WeatherParser.cities(data) }.value
    }
}
