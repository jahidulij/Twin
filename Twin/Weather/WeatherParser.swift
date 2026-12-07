import Foundation

enum WeatherParser {
    private static func number(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        if let string = value as? String { return Double(string) }
        return nil
    }

    private static func first(_ value: Any?) -> Double? {
        number((value as? [Any])?.first)
    }

    static func forecast(_ data: Data, cityName: String, now: Date = Date()) -> WeatherSnapshot? {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let current = root["current"] as? [String: Any],
              let temp = number(current["temperature_2m"]) else { return nil }
        let daily = root["daily"] as? [String: Any]
        return WeatherSnapshot(
            cityName: cityName,
            tempC: temp,
            feelsC: number(current["apparent_temperature"]) ?? temp,
            highC: first(daily?["temperature_2m_max"]) ?? temp,
            lowC: first(daily?["temperature_2m_min"]) ?? temp,
            rainChance: Int((first(daily?["precipitation_probability_max"]) ?? 0).rounded()),
            code: Int(number(current["weather_code"]) ?? 0),
            windKmh: number(current["wind_speed_10m"]) ?? 0,
            updated: now
        )
    }

    static func cities(_ data: Data) -> [WeatherCity] {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let results = root["results"] as? [[String: Any]] else { return [] }
        var seen = Set<String>()
        var found: [WeatherCity] = []
        for item in results {
            guard let name = item["name"] as? String,
                  let latitude = number(item["latitude"]),
                  let longitude = number(item["longitude"]) else { continue }
            let city = WeatherCity(
                name: name,
                region: (item["admin1"] as? String) ?? "",
                country: (item["country"] as? String) ?? "",
                latitude: latitude,
                longitude: longitude
            )
            if seen.insert(city.id).inserted {
                found.append(city)
            }
        }
        return found
    }
}
