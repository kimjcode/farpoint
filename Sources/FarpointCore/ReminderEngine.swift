import Foundation

/// Where the reminder cycle is (SPEC §3).
public enum Phase: Equatable, Sendable {
    /// Counting real screen time.
    case working(activeSeconds: TimeInterval)
    /// A break is due. `lastNudgeAt` is when the eye last started moving.
    case due(since: Date, lastNudgeAt: Date)
    /// Looking into the distance until `endsAt`.
    case resting(endsAt: Date)
    /// Paused by the user until `until`.
    case paused(until: Date)
}

public enum ReminderEvent: Equatable, Sendable {
    /// Sent about once a second with the seconds since the last input event.
    case tick(now: Date, idleSeconds: TimeInterval)
    case iconClicked(now: Date)
    case restNow(now: Date)
    case pause(until: Date)
    case resume
    /// Screen locked, Mac asleep or displays off.
    case sessionInactive
    case sessionActive(now: Date)
    #if DEBUG
    /// Debug only: leave `seconds` of work time (0 makes the break due now).
    case debugSetRemaining(now: Date, seconds: TimeInterval)
    /// Debug only: start a reminder nudge right away.
    case debugNudge(now: Date)
    #endif
}

/// Durations fixed by the spec, kept separate from user settings.
public struct Timing: Equatable, Sendable {
    /// The "20 seconds" of 20-20-20.
    public var restDuration: TimeInterval
    /// How long the eye moves each time it nudges (unless it keeps going).
    public var blinkDuration: TimeInterval

    public init(restDuration: TimeInterval = 20, blinkDuration: TimeInterval = 60) {
        self.restDuration = restDuration
        self.blinkDuration = blinkDuration
    }
}

/// What the app layer should show right now.
public struct Presentation: Equatable, Sendable {
    public enum Icon: Equatable, Sendable {
        case watching   // counting
        case blinking   // break due, nudging
        case waiting    // break due, waiting quietly
        case resting    // looking into the distance
        case paused
    }

    public enum Status: Equatable, Sendable {
        case nextBreak(minutes: Int)
        case due
        case resting
        case paused(until: Date)
    }

    public let icon: Icon
    public let status: Status
    /// A left click starts the rest (instead of opening the menu).
    public let clickStartsRest: Bool
    /// "Rest now" is available.
    public let canRestNow: Bool
}

#if DEBUG
/// Debug only: the count went back to zero on its own, not after a rest, a resume
/// or a launch. Used to find out why a reset felt unexpected.
public struct AutoReset: Equatable, Sendable {
    public enum Cause: Equatable, Sendable {
        /// No keyboard, mouse or trackpad input for this long.
        case idle(seconds: TimeInterval)
        /// No tick for this long: the Mac slept or the timer was held back.
        case gap(seconds: TimeInterval)
        /// Screen locked, Mac asleep or displays off.
        case sessionInactive
    }
    public let cause: Cause
    /// Work time counted before the reset; nil when a break was already due.
    public let lostSeconds: TimeInterval?
}
#endif

/// The whole reminder logic as a value type: feed events in, read state out.
public struct ReminderEngine: Equatable, Sendable {
    public private(set) var phase: Phase = .working(activeSeconds: 0)
    public var settings: Settings
    public var timing: Timing
    private var lastTickAt: Date?
    private var sessionActive = true
    #if DEBUG
    /// The latest automatic reset, until the app takes it.
    private var autoReset: AutoReset?

    /// Debug only: returns the automatic reset since the last call, if any.
    public mutating func takeAutoReset() -> AutoReset? {
        defer { autoReset = nil }
        return autoReset
    }
    #endif

    public init(settings: Settings = .default, timing: Timing = Timing()) {
        self.settings = settings
        self.timing = timing
    }

    public mutating func handle(_ event: ReminderEvent) {
        switch event {
        case let .tick(now, idleSeconds):
            tick(now: now, idleSeconds: idleSeconds)

        case let .iconClicked(now):
            if case .due = phase { startRest(now: now) }

        case let .restNow(now):
            switch phase {
            case .working, .due: startRest(now: now)
            case .resting, .paused: break
            }

        case let .pause(until):
            phase = .paused(until: until)

        case .resume:
            if case .paused = phase { phase = .working(activeSeconds: 0) }

        case .sessionInactive:
            sessionActive = false
            if case .paused = phase { break }
            #if DEBUG
            noteAutoReset(.sessionInactive)
            #endif
            phase = .working(activeSeconds: 0)

        case let .sessionActive(now):
            sessionActive = true
            lastTickAt = now

        #if DEBUG
        case let .debugSetRemaining(now, seconds):
            lastTickAt = now
            phase = seconds <= 0
                ? .due(since: now, lastNudgeAt: now)
                : .working(activeSeconds: max(0, settings.workInterval - seconds))

        case let .debugNudge(now):
            if case let .due(since, _) = phase { phase = .due(since: since, lastNudgeAt: now) }
        #endif
        }
    }

    public func presentation(at now: Date) -> Presentation {
        switch phase {
        case let .working(active):
            let remaining = max(0, settings.workInterval - active)
            let minutes = max(1, Int((remaining / 60).rounded(.up)))
            return Presentation(icon: .watching, status: .nextBreak(minutes: minutes),
                                clickStartsRest: false, canRestNow: true)
        case let .due(_, lastNudgeAt):
            let sinceNudge = now.timeIntervalSince(lastNudgeAt)
            let blinking = settings.dueReminder == .continuous
                || (sinceNudge >= 0 && sinceNudge < timing.blinkDuration)
            return Presentation(icon: blinking ? .blinking : .waiting, status: .due,
                                clickStartsRest: true, canRestNow: true)
        case .resting:
            return Presentation(icon: .resting, status: .resting,
                                clickStartsRest: false, canRestNow: false)
        case let .paused(until):
            return Presentation(icon: .paused, status: .paused(until: until),
                                clickStartsRest: false, canRestNow: false)
        }
    }

    #if DEBUG
    /// Records a reset only when it throws away counted time or a due break.
    private mutating func noteAutoReset(_ cause: AutoReset.Cause) {
        switch phase {
        case let .working(active) where active > 0:
            autoReset = AutoReset(cause: cause, lostSeconds: active)
        case .due:
            autoReset = AutoReset(cause: cause, lostSeconds: nil)
        default:
            break
        }
    }
    #endif

    private mutating func startRest(now: Date) {
        phase = .resting(endsAt: now.addingTimeInterval(timing.restDuration))
    }

    private mutating func tick(now: Date, idleSeconds: TimeInterval) {
        // Real time since the last tick. Never negative (clock set back); a long
        // gap (sleep, stalled timer) counts as time away from the screen.
        let elapsed = lastTickAt.map { max(0, now.timeIntervalSince($0)) } ?? 0
        lastTickAt = now
        guard sessionActive else { return }

        let rested = idleSeconds >= settings.idleThreshold || elapsed >= settings.idleThreshold
        #if DEBUG
        if rested {
            noteAutoReset(idleSeconds >= settings.idleThreshold ? .idle(seconds: idleSeconds) : .gap(seconds: elapsed))
        }
        #endif

        switch phase {
        case let .working(active):
            if rested {
                phase = .working(activeSeconds: 0)
                return
            }
            let total = active + elapsed
            phase = total >= settings.workInterval
                ? .due(since: now, lastNudgeAt: now)
                : .working(activeSeconds: total)

        case let .due(since, lastNudgeAt):
            if rested {
                phase = .working(activeSeconds: 0)
            } else if case let .every(remind) = settings.dueReminder,
                      now.timeIntervalSince(lastNudgeAt) >= remind {
                phase = .due(since: since, lastNudgeAt: now)
            }

        case let .resting(endsAt):
            if now >= endsAt { phase = .working(activeSeconds: 0) }

        case let .paused(until):
            if now >= until { phase = .working(activeSeconds: 0) }
        }
    }
}
