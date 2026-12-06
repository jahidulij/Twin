import XCTest
@testable import Twin

@MainActor
final class SportsTests: XCTestCase {
    private func names() -> (String, String) {
        let id = UUID().uuidString
        return ("\(id)-sc.json", "\(id)-sp.json")
    }

    private func cleanup(_ n: (String, String)) {
        try? FileManager.default.removeItem(at: SportsStore.fileURL(n.0))
        try? FileManager.default.removeItem(at: SportsStore.fileURL(n.1))
    }

    private func match(
        _ id: String,
        home: String = "A",
        away: String = "B",
        state: MatchState = .post,
        offset: TimeInterval = 0
    ) -> Match {
        Match(
            id: id,
            series: "S",
            home: home,
            away: away,
            homeScore: "1",
            awayScore: "0",
            homeWinner: true,
            awayWinner: false,
            state: state,
            detail: "FT",
            date: Date().addingTimeInterval(offset)
        )
    }

    func testParseDate() throws {
        let date = try XCTUnwrap(SportsParser.parseDate("2026-12-06T15:00Z"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        XCTAssertEqual(parts.year, 2026)
        XCTAssertEqual(parts.day, 6)
        XCTAssertEqual(parts.hour, 15)
        XCTAssertNotNil(SportsParser.parseDate("2026-12-06T15:00:30Z"))
        XCTAssertNil(SportsParser.parseDate("nope"))
    }

    func testScoreboardParsing() throws {
        let json = #"{"events":[{"id":"1","date":"2026-12-06T15:00Z","status":{"displayClock":"45'","type":{"state":"in","shortDetail":"45'","detail":"45' - 1st Half"}},"competitions":[{"competitors":[{"homeAway":"away","score":"1","team":{"displayName":"Chelsea","abbreviation":"CHE"}},{"homeAway":"home","score":"2","winner":false,"team":{"displayName":"Arsenal","abbreviation":"ARS"}}]}]}]}"#
        let list = try XCTUnwrap(SportsParser.scoreboard(Data(json.utf8), series: "Premier League"))
        XCTAssertEqual(list.count, 1)
        XCTAssertEqual(list[0].home, "Arsenal")
        XCTAssertEqual(list[0].away, "Chelsea")
        XCTAssertEqual(list[0].homeScore, "2")
        XCTAssertEqual(list[0].state, .live)
        XCTAssertEqual(list[0].detail, "45'")
        XCTAssertEqual(list[0].series, "Premier League")
    }

    func testScoreboardEmptyVersusInvalid() {
        XCTAssertEqual(SportsParser.scoreboard(Data(#"{"events":[]}"#.utf8), series: "S")?.count, 0)
        XCTAssertNil(SportsParser.scoreboard(Data("not json".utf8), series: "S"))
        XCTAssertNil(SportsParser.scoreboard(Data(#"{"other":1}"#.utf8), series: "S"))
    }

    func testStandingsParsing() throws {
        let json = #"{"children":[{"standings":{"entries":[{"team":{"displayName":"Arsenal"},"stats":[{"name":"rank","value":1},{"name":"gamesPlayed","value":10},{"name":"wins","value":8},{"name":"ties","value":1},{"name":"losses","value":1},{"name":"pointDifferential","value":15},{"name":"points","value":25}]}]}}]}"#
        let rows = try XCTUnwrap(SportsParser.standings(Data(json.utf8)))
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].team, "Arsenal")
        XCTAssertEqual(rows[0].points, 25)
        XCTAssertEqual(rows[0].drawn, 1)
        XCTAssertEqual(rows[0].diff, 15)
        XCTAssertNil(SportsParser.standings(Data("x".utf8)))
    }

    func testHeaderParsingForCricket() throws {
        let json = #"{"sports":[{"leagues":[{"name":"Test Series","events":[{"id":"9","date":"2026-12-06T04:00Z","fullStatus":{"type":{"state":"post","shortDetail":"Bangladesh won by 5 wickets"}},"competitors":[{"displayName":"India","score":"245/10","winner":false},{"displayName":"Bangladesh","score":"246/5","winner":true}]}]}]}]}"#
        let list = try XCTUnwrap(SportsParser.header(Data(json.utf8)))
        XCTAssertEqual(list.count, 1)
        XCTAssertEqual(list[0].series, "Test Series")
        XCTAssertEqual(list[0].state, .post)
        XCTAssertEqual(list[0].awayScore, "246/5")
        XCTAssertTrue(list[0].awayWinner)
        XCTAssertEqual(list[0].detail, "Bangladesh won by 5 wickets")
    }

    func testFavoritesPersistAndFilter() {
        let n = names()
        defer { cleanup(n) }
        let store = SportsStore(cacheFile: n.0, prefsFile: n.1)
        store.toggleFavorite("Arsenal")
        XCTAssertTrue(store.isFavorite("Arsenal"))
        store.put([match("1", home: "Arsenal", away: "Chelsea"), match("2", home: "X", away: "Y")], key: "premier-scores")
        XCTAssertEqual(store.favoriteMatches().map(\.id), ["1"])
        let reloaded = SportsStore(cacheFile: n.0, prefsFile: n.1)
        XCTAssertTrue(reloaded.isFavorite("Arsenal"))
        XCTAssertEqual(reloaded.list(.premier, .scores).count, 2)
        reloaded.toggleFavorite("Arsenal")
        XCTAssertFalse(reloaded.isFavorite("Arsenal"))
    }

    func testFavoriteMatchOrdering() {
        let n = names()
        defer { cleanup(n) }
        let store = SportsStore(cacheFile: n.0, prefsFile: n.1)
        store.toggleFavorite("A")
        store.put([
            match("done", state: .post, offset: -3600),
            match("later", state: .pre, offset: 7200),
            match("now", state: .live)
        ], key: "premier-scores")
        XCTAssertEqual(store.favoriteMatches().map(\.id), ["now", "later", "done"])
    }

    func testHomeMatchesPutLiveFirstAndSkipUpcoming() {
        let n = names()
        defer { cleanup(n) }
        let store = SportsStore(cacheFile: n.0, prefsFile: n.1)
        store.put([
            match("old", state: .post, offset: -7200),
            match("new", state: .post, offset: -60),
            match("live", state: .live, offset: -1800),
            match("soon", state: .pre, offset: 3600)
        ], key: "cricket-scores")
        XCTAssertEqual(store.homeMatches().map(\.id), ["live", "new", "old"])
    }

    func testUrls() {
        XCTAssertTrue(SportsStore.scoreboardURL(.premier, upcoming: false).contains("eng.1"))
        XCTAssertTrue(SportsStore.scoreboardURL(.premier, upcoming: true).contains("dates="))
        XCTAssertTrue(SportsStore.standingsURL(.laliga).contains("esp.1"))
        XCTAssertTrue(SportsStore.cricketURL().contains("sport=cricket"))
        for league in SportsLeague.allCases where !league.isCricket {
            XCTAssertFalse(league.slug.isEmpty)
            XCTAssertTrue(league.hasTable)
        }
        XCTAssertFalse(SportsLeague.cricket.hasTable)
    }
}
