import XCTest
@testable import FarpointCore

/// Drives a ReminderEngine with a fake clock. Each test maps to a T3 acceptance criterion.
private struct Harness {
    var engine = ReminderEngine()
    var now = Date(timeIntervalSinceReferenceDate: 0)

    init(settings: Settings = .default) {
        engine = ReminderEngine(settings: settings)
        engine.handle(.tick(now: now, idleSeconds: 0))
    }

    /// Advance the clock in 10-second ticks with the given idle time.
    mutating func run(_ seconds: TimeInterval, idle: TimeInterval = 0) {
        var left = seconds
        while left > 0 {
            let step = min(10, left)
            now += step
            left -= step
            engine.handle(.tick(now: now, idleSeconds: idle))
        }
    }

    mutating func send(_ event: ReminderEvent) { engine.handle(event) }
    var icon: Presentation.Icon { engine.presentation(at: now).icon }
    var status: Presentation.Status { engine.presentation(at: now).status }

    var isWorkingFromZero: Bool { engine.phase == .working(activeSeconds: 0) }
    var isDue: Bool { if case .due = engine.phase { true } else { false } }
    var isResting: Bool { if case .resting = engine.phase { true } else { false } }
    var isPaused: Bool { if case .paused = engine.phase { true } else { false } }
}

final class ReminderEngineTests: XCTestCase {
    // MARK: Counting

    func testTwentyMinutesOfUseMakesBreakDue() {
        var h = Harness()
        h.run(19 * 60 + 50)
        XCTAssertFalse(h.isDue)
        XCTAssertEqual(h.status, .nextBreak(minutes: 1))
        h.run(10)
        XCTAssertTrue(h.isDue)
    }

    func testShortIdleStillCounts() {
        var h = Harness()
        h.run(20 * 60, idle: 4 * 60) // reading or watching, no input for 4 minutes
        XCTAssertTrue(h.isDue)
    }

    func testIdleAtThresholdResets() {
        var h = Harness()
        h.run(15 * 60)
        h.run(10, idle: 5 * 60)
        XCTAssertTrue(h.isWorkingFromZero)
        XCTAssertEqual(h.status, .nextBreak(minutes: 20))
    }

    func testRemainingMinutesRoundUp() {
        var h = Harness()
        h.run(30)
        XCTAssertEqual(h.status, .nextBreak(minutes: 20))
        h.run(60)
        XCTAssertEqual(h.status, .nextBreak(minutes: 19))
    }

    // MARK: Away while due

    func testStepAwayWhileDueCountsAsRest() {
        var h = Harness()
        h.run(20 * 60)
        XCTAssertTrue(h.isDue)
        h.run(10, idle: 5 * 60)
        XCTAssertTrue(h.isWorkingFromZero)
    }

    // MARK: Lock / sleep

    func testLockResetsAndPausesCounting() {
        var h = Harness()
        h.run(15 * 60)
        h.send(.sessionInactive)
        XCTAssertTrue(h.isWorkingFromZero)
        h.run(30 * 60) // ticks while locked must not count
        XCTAssertTrue(h.isWorkingFromZero)
        h.send(.sessionActive(now: h.now))
        h.run(60)
        XCTAssertEqual(h.engine.phase, .working(activeSeconds: 60))
    }

    func testLockWhileDueCountsAsRest() {
        var h = Harness()
        h.run(20 * 60)
        h.send(.sessionInactive)
        XCTAssertTrue(h.isWorkingFromZero)
    }

    func testLockKeepsPause() {
        var h = Harness()
        h.send(.pause(until: h.now + 3600))
        h.send(.sessionInactive)
        XCTAssertTrue(h.isPaused)
    }

    func testLongGapBetweenTicksCountsAsRestNotDue() {
        var h = Harness()
        h.run(19 * 60)
        h.now += 2 * 3600 // asleep without a sleep notification
        h.send(.tick(now: h.now, idleSeconds: 0))
        XCTAssertTrue(h.isWorkingFromZero)
    }

    func testClockSetBackwardNeverCountsNegative() {
        var h = Harness()
        h.run(5 * 60)
        h.now -= 3600
        h.send(.tick(now: h.now, idleSeconds: 0))
        XCTAssertEqual(h.engine.phase, .working(activeSeconds: 5 * 60))
    }

    // MARK: Nudging

    func testKeepsGoingUntilClickedByDefault() {
        var h = Harness()
        h.run(20 * 60)
        XCTAssertEqual(h.icon, .blinking)
        h.run(3 * 60 * 60)
        XCTAssertEqual(h.icon, .blinking)
        h.send(.iconClicked(now: h.now))
        XCTAssertTrue(h.isResting)
    }

    func testBlinksForOneMinuteThenWaits() {
        var h = Harness(settings: Settings(dueReminder: .every(10 * 60)))
        h.run(20 * 60)
        XCTAssertEqual(h.icon, .blinking)
        h.run(50)
        XCTAssertEqual(h.icon, .blinking)
        h.run(10)
        XCTAssertEqual(h.icon, .waiting)
    }

    func testNudgesAgainEveryRemindInterval() {
        var h = Harness(settings: Settings(dueReminder: .every(10 * 60)))
        h.run(20 * 60)
        h.run(9 * 60 + 50)
        XCTAssertEqual(h.icon, .waiting)
        h.run(10)
        XCTAssertEqual(h.icon, .blinking)
        h.run(60)
        XCTAssertEqual(h.icon, .waiting)
        h.run(9 * 60)
        XCTAssertEqual(h.icon, .blinking)
    }

    func testRemindOffBlinksOnlyOnce() {
        var h = Harness(settings: Settings(dueReminder: .once))
        h.run(20 * 60)
        XCTAssertEqual(h.icon, .blinking)
        h.run(60 * 60)
        XCTAssertEqual(h.icon, .waiting)
        XCTAssertTrue(h.isDue)
    }

    // MARK: Clicking and resting

    func testClickWhileDueStartsRestThenAutoResets() {
        var h = Harness()
        h.run(20 * 60)
        XCTAssertTrue(h.engine.presentation(at: h.now).clickStartsRest)
        h.send(.iconClicked(now: h.now))
        XCTAssertTrue(h.isResting)
        XCTAssertEqual(h.icon, .resting)
        h.run(10)
        XCTAssertTrue(h.isResting)
        h.run(10)
        XCTAssertTrue(h.isWorkingFromZero)
    }

    func testClickWhileWorkingDoesNothing() {
        var h = Harness()
        h.run(60)
        let before = h.engine.phase
        XCTAssertFalse(h.engine.presentation(at: h.now).clickStartsRest)
        h.send(.iconClicked(now: h.now))
        XCTAssertEqual(h.engine.phase, before)
    }

    func testRestNowFromWorking() {
        var h = Harness()
        h.run(5 * 60)
        h.send(.restNow(now: h.now))
        XCTAssertTrue(h.isResting)
        h.run(20)
        XCTAssertTrue(h.isWorkingFromZero)
    }

    func testRestNowIgnoredWhilePaused() {
        var h = Harness()
        h.send(.pause(until: h.now + 3600))
        XCTAssertFalse(h.engine.presentation(at: h.now).canRestNow)
        h.send(.restNow(now: h.now))
        XCTAssertTrue(h.isPaused)
    }

    // MARK: Pause

    func testPauseExpiresAndStartsFromZero() {
        var h = Harness()
        h.run(10 * 60)
        h.send(.pause(until: Pause.oneHour(from: h.now)))
        XCTAssertEqual(h.icon, .paused)
        h.run(59 * 60)
        XCTAssertTrue(h.isPaused)
        h.run(60)
        XCTAssertTrue(h.isWorkingFromZero)
    }

    func testResumeStartsFromZero() {
        var h = Harness()
        h.run(10 * 60)
        h.send(.pause(until: h.now + 3600))
        h.send(.resume)
        XCTAssertTrue(h.isWorkingFromZero)
    }

    func testUntilTomorrowIsNextLocalMidnight() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Taipei")!
        let afternoon = cal.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 17, minute: 30))!
        let midnight = cal.date(from: DateComponents(year: 2026, month: 12, day: 5))!
        XCTAssertEqual(Pause.untilTomorrow(from: afternoon, calendar: cal), midnight)
    }

    // MARK: Settings changes

    func testShorterWorkIntervalTakesEffect() {
        var h = Harness()
        h.run(12 * 60)
        h.engine.settings.workInterval = 10 * 60
        h.run(10)
        XCTAssertTrue(h.isDue)
    }

    // MARK: Debug mode

    #if DEBUG
    func testDebugSetRemainingJumpsAhead() {
        var h = Harness()
        h.send(.debugSetRemaining(now: h.now, seconds: 10))
        XCTAssertEqual(h.status, .nextBreak(minutes: 1))
        h.run(10)
        XCTAssertTrue(h.isDue)
    }

    func testDebugSetRemainingZeroIsDueNow() {
        var h = Harness()
        h.send(.debugSetRemaining(now: h.now, seconds: 0))
        XCTAssertTrue(h.isDue)
        XCTAssertEqual(h.icon, .blinking)
    }

    func testDebugNudgeBlinksAgain() {
        var h = Harness(settings: Settings(dueReminder: .once))
        h.run(20 * 60)
        h.run(2 * 60)
        XCTAssertEqual(h.icon, .waiting)
        h.send(.debugNudge(now: h.now))
        XCTAssertEqual(h.icon, .blinking)
    }

    func testIdleResetIsRecordedOnce() {
        var h = Harness()
        h.run(3 * 60)
        h.run(10, idle: 5 * 60)
        XCTAssertEqual(h.engine.takeAutoReset(), AutoReset(cause: .idle(seconds: 5 * 60), lostSeconds: 3 * 60))
        h.run(60, idle: 6 * 60)
        XCTAssertNil(h.engine.takeAutoReset(), "still away: nothing more was lost")
    }

    func testLongGapResetIsRecorded() {
        var h = Harness()
        h.run(60)
        h.now += 6 * 60
        h.send(.tick(now: h.now, idleSeconds: 0))
        XCTAssertEqual(h.engine.takeAutoReset(), AutoReset(cause: .gap(seconds: 6 * 60), lostSeconds: 60))
    }

    func testLockResetIsRecordedOnlyWhenTimeWasLost() {
        var h = Harness()
        h.run(60)
        h.send(.sessionInactive)
        XCTAssertEqual(h.engine.takeAutoReset(), AutoReset(cause: .sessionInactive, lostSeconds: 60))
        h.send(.sessionActive(now: h.now))
        h.send(.sessionInactive)
        XCTAssertNil(h.engine.takeAutoReset())
    }

    func testStepAwayWhileDueIsRecordedWithoutLostTime() {
        var h = Harness()
        h.run(20 * 60)
        h.run(10, idle: 5 * 60)
        XCTAssertEqual(h.engine.takeAutoReset(), AutoReset(cause: .idle(seconds: 5 * 60), lostSeconds: nil))
    }

    func testRestIsNotAnAutoReset() {
        var h = Harness()
        h.run(20 * 60)
        h.send(.iconClicked(now: h.now))
        h.run(20)
        XCTAssertTrue(h.isWorkingFromZero, "the rest is over")
        XCTAssertNil(h.engine.takeAutoReset())
    }
    #endif
}
