import XCTest
@testable import FarpointCore

final class SettingsStoreTests: XCTestCase {
    /// One fixed suite, emptied before and after each test, so test runs
    /// don't leave a new preferences file behind every time.
    private let suiteName = "io.github.kimjcode.farpoint.tests"
    private var defaults: UserDefaults!

    override func setUp() {
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testEmptyStoreGivesDefaults() {
        XCTAssertEqual(SettingsStore(defaults: defaults).load(), .default)
    }

    func testRoundTrip() {
        let store = SettingsStore(defaults: defaults)
        let custom = Settings(workInterval: 30 * 60, dueReminder: .every(5 * 60), idleThreshold: 10 * 60, naturalBlink: .off,
                              flashWhenDue: true)
        store.save(custom)
        XCTAssertEqual(store.load(), custom)
    }

    func testDueReminderRoundTrip() {
        let store = SettingsStore(defaults: defaults)
        for due in DueReminder.options {
            store.save(Settings(dueReminder: due))
            XCTAssertEqual(store.load().dueReminder, due)
        }
    }

    func testStoredInWholeMinutes() {
        SettingsStore(defaults: defaults).save(Settings(workInterval: 25 * 60))
        XCTAssertEqual(defaults.integer(forKey: SettingsStore.Key.workMinutes), 25)
    }

    func testTamperedValuesAreNormalized() {
        defaults.set(999, forKey: SettingsStore.Key.workMinutes)
        defaults.set(-3, forKey: SettingsStore.Key.idleMinutes)
        defaults.set("garbage", forKey: SettingsStore.Key.dueReminderMinutes)
        defaults.set("sometimes", forKey: SettingsStore.Key.naturalBlink)
        defaults.set("yes", forKey: SettingsStore.Key.flashWhenDue)
        let s = SettingsStore(defaults: defaults).load()
        XCTAssertEqual(s.workInterval, 60 * 60)
        XCTAssertEqual(s.idleThreshold, 2 * 60)
        XCTAssertEqual(s.dueReminder, Settings.default.dueReminder)
        XCTAssertEqual(s.naturalBlink, Settings.default.naturalBlink)
        XCTAssertEqual(s.flashWhenDue, Settings.default.flashWhenDue)
    }

    func testIconStyle() {
        let store = SettingsStore(defaults: defaults)
        XCTAssertNil(store.iconStyle)
        store.iconStyle = "catFace"
        XCTAssertEqual(store.iconStyle, "catFace")
    }

    func testGuideShownOnlyOnce() {
        let store = SettingsStore(defaults: defaults)
        XCTAssertFalse(store.hasShownGuide)
        store.hasShownGuide = true
        XCTAssertTrue(SettingsStore(defaults: defaults).hasShownGuide)
    }
}
