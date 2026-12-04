import XCTest

final class ScaffoldTests: XCTestCase {
    func testDefaultSettings() {
        let settings = UnlockleSettings()
        XCTAssertEqual(settings.rule, .all)
        XCTAssertFalse(settings.hasOnboarded)
    }
}
