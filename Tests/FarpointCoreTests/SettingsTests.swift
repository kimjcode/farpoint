import XCTest
@testable import FarpointCore

final class SettingsTests: XCTestCase {
    func testDefaultsMatchSpec() {
        let s = Settings.default
        XCTAssertEqual(s.workInterval, 20 * 60)
        XCTAssertEqual(s.remindInterval, 10 * 60)
        XCTAssertEqual(s.idleThreshold, 5 * 60)
        XCTAssertEqual(s.naturalBlink, .often)
        XCTAssertEqual(s.normalized(), s)
    }

    func testNaturalBlinkIntervals() {
        XCTAssertNil(NaturalBlink.off.interval)
        XCTAssertEqual(NaturalBlink.occasional.interval, 45)
        XCTAssertEqual(NaturalBlink.often.interval, 15)
    }

    func testOutOfRangeValuesAreClamped() {
        let s = Settings(workInterval: 1, remindInterval: 9_999, idleThreshold: -5).normalized()
        XCTAssertEqual(s.workInterval, 10 * 60)
        XCTAssertEqual(s.remindInterval, 15 * 60)
        XCTAssertEqual(s.idleThreshold, 2 * 60)
    }

    func testValuesSnapToNearestOption() {
        let s = Settings(workInterval: 23 * 60, remindInterval: 6 * 60, idleThreshold: 4 * 60).normalized()
        XCTAssertEqual(s.workInterval, 25 * 60)
        XCTAssertEqual(s.remindInterval, 5 * 60)
        XCTAssertEqual(s.idleThreshold, 5 * 60)
    }

    func testRemindOffStaysOff() {
        XCTAssertNil(Settings(remindInterval: nil).normalized().remindInterval)
    }

    func testNonFiniteValuesFallBackToMinimum() {
        let s = Settings(workInterval: .nan, remindInterval: .infinity, idleThreshold: .nan).normalized()
        XCTAssertEqual(s.workInterval, 10 * 60)
        XCTAssertEqual(s.remindInterval, 5 * 60)
        XCTAssertEqual(s.idleThreshold, 2 * 60)
    }
}
