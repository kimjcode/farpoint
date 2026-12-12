import Foundation

/// How often the eye blinks on its own while counting (SPEC §4).
public enum NaturalBlink: String, CaseIterable, Equatable, Sendable {
    case off, occasional, often

    /// Average seconds between blinks; nil when off.
    public var interval: TimeInterval? {
        switch self {
        case .off: nil
        case .occasional: 45
        case .often: 15
        }
    }
}

/// What the eye does while a break is due and hasn't been clicked (SPEC §3).
public enum DueReminder: Hashable, Sendable {
    /// Keeps glancing around until clicked.
    case continuous
    /// Glances for a while, then again after each interval.
    case every(TimeInterval)
    /// Glances once when the break is due, then waits still.
    case once

    /// Keep going, every 5 / 10 / 15 minutes, or just once.
    public static let options: [DueReminder] = [.continuous] + [5, 10, 15].map { .every($0 * 60) } + [.once]
}

/// User-adjustable settings (SPEC §6). Every value is kept inside its
/// allowed range: use `normalized()` before trusting values from storage.
public struct Settings: Equatable, Sendable {
    /// Screen time before a break is due.
    public var workInterval: TimeInterval
    /// How the eye keeps reminding while a break is due.
    public var dueReminder: DueReminder
    /// Idle time that counts as having rested.
    public var idleThreshold: TimeInterval
    /// The eye's own blinking while counting. Drawing only; the engine ignores it.
    public var naturalBlink: NaturalBlink
    /// Experimental: an amber flash the moment a break turns due. Drawing only; the engine ignores it.
    public var flashWhenDue: Bool

    public init(
        workInterval: TimeInterval = 20 * 60,
        dueReminder: DueReminder = .continuous,
        idleThreshold: TimeInterval = 5 * 60,
        naturalBlink: NaturalBlink = .often,
        flashWhenDue: Bool = false
    ) {
        self.workInterval = workInterval
        self.dueReminder = dueReminder
        self.idleThreshold = idleThreshold
        self.naturalBlink = naturalBlink
        self.flashWhenDue = flashWhenDue
    }

    public static let `default` = Settings()

    /// 10–60 minutes in 5-minute steps.
    public static let workIntervalOptions: [TimeInterval] = stride(from: 10, through: 60, by: 5).map { $0 * 60 }
    /// 2 / 5 / 10 minutes.
    public static let idleThresholdOptions: [TimeInterval] = [2, 5, 10].map { $0 * 60 }

    /// Returns a copy with every value snapped to its nearest allowed option.
    public func normalized() -> Settings {
        Settings(
            workInterval: Self.nearest(workInterval, in: Self.workIntervalOptions),
            dueReminder: dueReminder.normalized(),
            idleThreshold: Self.nearest(idleThreshold, in: Self.idleThresholdOptions),
            naturalBlink: naturalBlink,
            flashWhenDue: flashWhenDue
        )
    }

    private static func nearest(_ value: TimeInterval, in options: [TimeInterval]) -> TimeInterval {
        guard value.isFinite else { return options[0] }
        return options.min { abs($0 - value) < abs($1 - value) }!
    }
}

extension DueReminder {
    /// An interval snapped to the nearest of 5 / 10 / 15 minutes.
    func normalized() -> DueReminder {
        guard case let .every(interval) = self else { return self }
        let minutes = Self.options.compactMap { if case let .every(m) = $0 { m } else { nil } }
        guard interval.isFinite else { return .every(minutes[0]) }
        return .every(minutes.min { abs($0 - interval) < abs($1 - interval) }!)
    }
}
