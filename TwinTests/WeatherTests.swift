import XCTest
@testable import Twin

@MainActor
final class WeatherTests: XCTestCase {
    private let toronto = WeatherCity(name: "Toronto", region: "Ontario", country: "Canada", latitude: 43.7, longitude: -79.4)

    func testForecastParsing() throws {
        let json = #"{"current":{"temperature_2m":3.4,"apparent_temperature":-1.2,"weather_code":61,"wind_speed_10m":14.0},"daily":{"temperature_2m_max":[5.1],"temperature_2m_min":[-2.0],"precipitation_probability_max":[70]}}"#
        let snapshot = try XCTUnwrap(WeatherParser.forecast(Data(json.utf8), cityName: "Toronto"))
        XCTAssertEqual(snapshot.tempC, 3.4, accuracy: 0.01)
        XCTAssertEqual(snapshot.feelsC, -1.2, accuracy: 0.01)
        XCTAssertEqual(snapshot.highC, 5.1, accuracy: 0.01)
        XCTAssertEqual(snapshot.lowC, -2.0, accuracy: 0.01)
        XCTAssertEqual(snapshot.rainChance, 70)
        XCTAssertEqual(snapshot.code, 61)
        XCTAssertEqual(WeatherCodes.text(snapshot.code), "Rain")
        XCTAssertEqual(WeatherCodes.advice(snapshot), "Bring an umbrella.")
    }

    func testForecastToleratesMissingDailyAndRejectsGarbage() throws {
        let json = #"{"current":{"temperature_2m":10}}"#
        let snapshot = try XCTUnwrap(WeatherParser.forecast(Data(json.utf8), cityName: "X"))
        XCTAssertEqual(snapshot.highC, 10, accuracy: 0.01)
        XCTAssertEqual(snapshot.rainChance, 0)
        XCTAssertEqual(snapshot.code, 0)
        XCTAssertNil(WeatherParser.forecast(Data("nope".utf8), cityName: "X"))
        XCTAssertNil(WeatherParser.forecast(Data("{}".utf8), cityName: "X"))
    }

    func testCityParsing() {
        let json = #"{"results":[{"name":"Toronto","latitude":43.7,"longitude":-79.4,"country":"Canada","admin1":"Ontario"},{"name":"Dhaka","latitude":23.7,"longitude":90.4,"country":"Bangladesh"},{"name":"Broken"}]}"#
        let cities = WeatherParser.cities(Data(json.utf8))
        XCTAssertEqual(cities.count, 2)
        XCTAssertEqual(cities[0].label, "Toronto, Ontario, Canada")
        XCTAssertEqual(cities[1].label, "Dhaka, Bangladesh")
        XCTAssertTrue(WeatherParser.cities(Data("{}".utf8)).isEmpty)
    }

    func testDegreesAndCodes() {
        XCTAssertEqual(WeatherFormat.degrees(3.4, fahrenheit: false), "3°")
        XCTAssertEqual(WeatherFormat.degrees(0, fahrenheit: true), "32°")
        XCTAssertEqual(WeatherFormat.degrees(-40, fahrenheit: true), "-40°")
        XCTAssertEqual(WeatherCodes.text(0), "Clear")
        XCTAssertEqual(WeatherCodes.symbol(95), "cloud.bolt.rain")
        XCTAssertTrue(WeatherCodes.isSnow(73))
        XCTAssertFalse(WeatherCodes.isRain(0))
    }

    func testAdviceBands() {
        func snap(feels: Double, temp: Double, rain: Int = 0, code: Int = 0) -> WeatherSnapshot {
            WeatherSnapshot(cityName: "X", tempC: temp, feelsC: feels, highC: temp, lowC: temp, rainChance: rain, code: code, windKmh: 0, updated: Date())
        }
        XCTAssertEqual(WeatherCodes.advice(snap(feels: -15, temp: -10)), "Very cold. Wear a heavy coat.")
        XCTAssertEqual(WeatherCodes.advice(snap(feels: -3, temp: 0)), "Cold. Wear a coat.")
        XCTAssertEqual(WeatherCodes.advice(snap(feels: 33, temp: 32)), "Hot. Drink water.")
        XCTAssertEqual(WeatherCodes.advice(snap(feels: 15, temp: 15, rain: 60)), "Bring an umbrella.")
        XCTAssertEqual(WeatherCodes.advice(snap(feels: 5, temp: 5, code: 95)), "Thunderstorms expected. Stay indoors.")
        XCTAssertNil(WeatherCodes.advice(snap(feels: 18, temp: 18)))
    }

    func testStorePersistsCityAndSnapshot() {
        let name = "\(UUID().uuidString)-weather.json"
        defer { try? FileManager.default.removeItem(at: WeatherStore.fileURL(name)) }
        let store = WeatherStore(file: name)
        store.setCity(toronto, refresh: false)
        store.put(WeatherSnapshot(cityName: "Toronto", tempC: 1, feelsC: 0, highC: 2, lowC: -1, rainChance: 10, code: 3, windKmh: 5, updated: Date()))
        let reloaded = WeatherStore(file: name)
        XCTAssertEqual(reloaded.city, toronto)
        XCTAssertEqual(reloaded.snapshot?.cityName, "Toronto")
        reloaded.clearCity()
        XCTAssertNil(WeatherStore(file: name).city)
    }

    func testUrls() {
        let forecast = WeatherStore.forecastURL(toronto)?.absoluteString ?? ""
        XCTAssertTrue(forecast.contains("api.open-meteo.com"))
        XCTAssertTrue(forecast.contains("latitude=43.7"))
        XCTAssertTrue(forecast.contains("forecast_days=1"))
        let search = WeatherStore.searchURL("New York")?.absoluteString ?? ""
        XCTAssertTrue(search.contains("geocoding-api.open-meteo.com"))
        XCTAssertTrue(search.contains("name=New%20York"))
        XCTAssertTrue(DataTransfer.files.contains("weather.json"))
    }
}
