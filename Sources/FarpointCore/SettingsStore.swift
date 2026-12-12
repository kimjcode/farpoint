import Foundation

/// Reads and writes user settings in UserDefaults (inside the app's sandbox container).
/// Values are stored in whole minutes; anything unreadable falls back to the default.
public struct SettingsStore {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    enum Key {
        static let workMinutes = "workIntervalMinutes"
        static let dueReminderMinutes = "dueReminderMinutes"  // -1 = keep going, 0 = once
        static let idleMinutes = "idleThresholdMinutes"
        static let naturalBlink = "naturalBlink"
        static let flashWhenDue = "flashWhenDue"
        static let iconStyle = "iconStyle"
        static let hasShownGuide = "hasShownGuide"
    }

    public func load() -> Settings {
        let d = Settings.default
        let due: DueReminder = switch minutes(Key.dueReminderMinutes) {
        case nil: d.dueReminder
        case -1: .continuous
        case 0: .once
        case let m?: .every(m * 60)
        }
        return Settings(
            workInterval: minutes(Key.workMinutes).map { $0 * 60 } ?? d.workInterval,
            dueReminder: due,
            idleThreshold: minutes(Key.idleMinutes).map { $0 * 60 } ?? d.idleThreshold,
            naturalBlink: defaults.string(forKey: Key.naturalBlink).flatMap(NaturalBlink.init) ?? d.naturalBlink,
            flashWhenDue: defaults.object(forKey: Key.flashWhenDue) as? Bool ?? d.flashWhenDue
        ).normalized()
    }

    public func save(_ settings: Settings) {
        let s = settings.normalized()
        defaults.set(Int(s.workInterval / 60), forKey: Key.workMinutes)
        let dueMinutes = switch s.dueReminder {
        case .continuous: -1
        case .once: 0
        case let .every(interval): Int(interval / 60)
        }
        defaults.set(dueMinutes, forKey: Key.dueReminderMinutes)
        defaults.set(Int(s.idleThreshold / 60), forKey: Key.idleMinutes)
        defaults.set(s.naturalBlink.rawValue, forKey: Key.naturalBlink)
        defaults.set(s.flashWhenDue, forKey: Key.flashWhenDue)
    }

    /// The chosen menu bar icon style, as its raw identifier.
    public var iconStyle: String? {
        get { defaults.string(forKey: Key.iconStyle) }
        nonmutating set { defaults.set(newValue, forKey: Key.iconStyle) }
    }

    /// The guide opens by itself only on first launch.
    public var hasShownGuide: Bool {
        get { defaults.bool(forKey: Key.hasShownGuide) }
        nonmutating set { defaults.set(newValue, forKey: Key.hasShownGuide) }
    }

    private func minutes(_ key: String) -> TimeInterval? {
        guard let number = defaults.object(forKey: key) as? NSNumber else { return nil }
        return number.doubleValue
    }
}
