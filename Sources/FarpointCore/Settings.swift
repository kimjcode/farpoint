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

/// User-adjustable settings (SPEC §6). Every value is kept inside its
/// allowed range: use `normalized()` before trusting values from storage.
public struct Settings: Equatable, Sendable {
    /// Screen time before a break is due.
    public var workInterval: TimeInterval
    /// Time between repeated nudges while a break is due. `nil` means off.
    public var remindInterval: TimeInterval?
    /// Idle time that counts as having rested.
    public var idleThreshold: TimeInterval
    /// The eye's own blinking while counting. Drawing only; the engine ignores it.
    public var naturalBlink: NaturalBlink

    public init(
        workInterval: TimeInterval = 20 * 60,
        remindInterval: TimeInterval? = 10 * 60,
        idleThreshold: TimeInterval = 5 * 60,
        naturalBlink: NaturalBlink = .often
    ) {
        self.workInterval = workInterval
        self.remindInterval = remindInterval
        self.idleThreshold = idleThreshold
        self.naturalBlink = naturalBlink
    }

    public static let `default` = Settings()

    /// 10–60 minutes in 5-minute steps.
    public static let workIntervalOptions: [TimeInterval] = stride(from: 10, through: 60, by: 5).map { $0 * 60 }
    /// 5 / 10 / 15 minutes (or off).
    public static let remindIntervalOptions: [TimeInterval] = [5, 10, 15].map { $0 * 60 }
    /// 2 / 5 / 10 minutes.
    public static let idleThresholdOptions: [TimeInterval] = [2, 5, 10].map { $0 * 60 }

    /// Returns a copy with every value snapped to its nearest allowed option.
    public func normalized() -> Settings {
        Settings(
            workInterval: Self.nearest(workInterval, in: Self.workIntervalOptions),
            remindInterval: remindInterval.map { Self.nearest($0, in: Self.remindIntervalOptions) },
            idleThreshold: Self.nearest(idleThreshold, in: Self.idleThresholdOptions),
            naturalBlink: naturalBlink
        )
    }

    private static func nearest(_ value: TimeInterval, in options: [TimeInterval]) -> TimeInterval {
        guard value.isFinite else { return options[0] }
        return options.min { abs($0 - value) < abs($1 - value) }!
    }
}
