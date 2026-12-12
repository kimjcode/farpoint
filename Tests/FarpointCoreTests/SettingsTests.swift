import XCTest
@testable import FarpointCore

final class SettingsTests: XCTestCase {
    func testDefaultsMatchSpec() {
        let s = Settings.default
        XCTAssertEqual(s.workInterval, 20 * 60)
        XCTAssertEqual(s.dueReminder, .continuous)
        XCTAssertEqual(s.idleThreshold, 5 * 60)
        XCTAssertEqual(s.naturalBlink, .often)
        XCTAssertFalse(s.flashWhenDue)
        XCTAssertEqual(s.normalized(), s)
    }

    func testNaturalBlinkIntervals() {
        XCTAssertNil(NaturalBlink.off.interval)
        XCTAssertEqual(NaturalBlink.occasional.interval, 45)
        XCTAssertEqual(NaturalBlink.often.interval, 15)
    }

    func testOutOfRangeValuesAreClamped() {
        let s = Settings(workInterval: 1, dueReminder: .every(9_999), idleThreshold: -5).normalized()
        XCTAssertEqual(s.workInterval, 10 * 60)
        XCTAssertEqual(s.dueReminder, .every(15 * 60))
        XCTAssertEqual(s.idleThreshold, 2 * 60)
    }

    func testValuesSnapToNearestOption() {
        let s = Settings(workInterval: 23 * 60, dueReminder: .every(6 * 60), idleThreshold: 4 * 60).normalized()
        XCTAssertEqual(s.workInterval, 25 * 60)
        XCTAssertEqual(s.dueReminder, .every(5 * 60))
        XCTAssertEqual(s.idleThreshold, 5 * 60)
    }

    func testContinuousAndOnceStayAsTheyAre() {
        XCTAssertEqual(Settings(dueReminder: .continuous).normalized().dueReminder, .continuous)
        XCTAssertEqual(Settings(dueReminder: .once).normalized().dueReminder, .once)
    }

    func testNonFiniteValuesFallBackToMinimum() {
        let s = Settings(workInterval: .nan, dueReminder: .every(.infinity), idleThreshold: .nan).normalized()
        XCTAssertEqual(s.workInterval, 10 * 60)
        XCTAssertEqual(s.dueReminder, .every(5 * 60))
        XCTAssertEqual(s.idleThreshold, 2 * 60)
    }
}
