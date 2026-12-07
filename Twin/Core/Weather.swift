import Foundation

struct WeatherCity: Codable, Equatable, Identifiable, Sendable {
    var name: String
    var region: String
    var country: String
    var latitude: Double
    var longitude: Double

    var id: String { "\(latitude),\(longitude)" }

    var label: String {
        var parts: [String] = [name]
        for extra in [region, country] where !extra.isEmpty && !parts.contains(extra) {
            parts.append(extra)
        }
        return parts.joined(separator: ", ")
    }
}

struct WeatherSnapshot: Codable, Equatable, Sendable {
    var cityName: String
    var tempC: Double
    var feelsC: Double
    var highC: Double
    var lowC: Double
    var rainChance: Int
    var code: Int
    var windKmh: Double
    var updated: Date
}

enum WeatherFormat {
    static func degrees(_ celsius: Double, fahrenheit: Bool) -> String {
        let value = fahrenheit ? celsius * 9 / 5 + 32 : celsius
        return "\(Int(value.rounded()))°"
    }
}

enum WeatherCodes {
    static func text(_ code: Int) -> String {
        switch code {
        case 0: return "Clear"
        case 1: return "Mostly clear"
        case 2: return "Partly cloudy"
        case 3: return "Overcast"
        case 45, 48: return "Fog"
        case 51, 53, 55, 56, 57: return "Drizzle"
        case 61, 63, 65, 66, 67: return "Rain"
        case 71, 73, 75, 77: return "Snow"
        case 80, 81, 82: return "Rain showers"
        case 85, 86: return "Snow showers"
        case 95: return "Thunderstorm"
        case 96, 99: return "Thunderstorm with hail"
        default: return "Unknown"
        }
    }

    static func symbol(_ code: Int) -> String {
        switch code {
        case 0: return "sun.max"
        case 1: return "sun.max"
        case 2: return "cloud.sun"
        case 3: return "cloud"
        case 45, 48: return "cloud.fog"
        case 51, 53, 55, 56, 57: return "cloud.drizzle"
        case 61, 63, 65, 66, 67: return "cloud.rain"
        case 71, 73, 75, 77, 85, 86: return "cloud.snow"
        case 80, 81, 82: return "cloud.heavyrain"
        case 95, 96, 99: return "cloud.bolt.rain"
        default: return "cloud"
        }
    }

    static func isRain(_ code: Int) -> Bool {
        [51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82].contains(code)
    }

    static func isSnow(_ code: Int) -> Bool {
        [71, 73, 75, 77, 85, 86].contains(code)
    }

    static func isThunder(_ code: Int) -> Bool {
        [95, 96, 99].contains(code)
    }

    static func advice(_ snapshot: WeatherSnapshot) -> String? {
        if isThunder(snapshot.code) { return "Thunderstorms expected. Stay indoors." }
        if isRain(snapshot.code) || snapshot.rainChance >= 50 { return "Bring an umbrella." }
        if isSnow(snapshot.code) { return "Snow expected. Dress warm." }
        if snapshot.feelsC <= -10 { return "Very cold. Wear a heavy coat." }
        if snapshot.feelsC <= 0 { return "Cold. Wear a coat." }
        if snapshot.tempC >= 30 { return "Hot. Drink water." }
        return nil
    }
}
