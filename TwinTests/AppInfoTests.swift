import XCTest
@testable import Twin

final class AppInfoTests: XCTestCase {
    func testDisplayContainsVersionAndBuild() {
        XCTAssertTrue(AppInfo.display.hasPrefix("v"))
        XCTAssertTrue(AppInfo.display.contains("("))
    }
}
