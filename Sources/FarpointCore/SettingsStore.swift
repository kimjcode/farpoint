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
        static let remindMinutes = "remindIntervalMinutes"  // 0 = off
        static let idleMinutes = "idleThresholdMinutes"
        static let naturalBlink = "naturalBlink"
        static let iconStyle = "iconStyle"
        static let hasShownGuide = "hasShownGuide"
    }

    public func load() -> Settings {
        let d = Settings.default
        let remind: TimeInterval? = switch minutes(Key.remindMinutes) {
        case nil: d.remindInterval
        case 0: nil
        case let m?: m * 60
        }
        return Settings(
            workInterval: minutes(Key.workMinutes).map { $0 * 60 } ?? d.workInterval,
            remindInterval: remind,
            idleThreshold: minutes(Key.idleMinutes).map { $0 * 60 } ?? d.idleThreshold,
            naturalBlink: defaults.string(forKey: Key.naturalBlink).flatMap(NaturalBlink.init) ?? d.naturalBlink
        ).normalized()
    }

    public func save(_ settings: Settings) {
        let s = settings.normalized()
        defaults.set(Int(s.workInterval / 60), forKey: Key.workMinutes)
        defaults.set(Int((s.remindInterval ?? 0) / 60), forKey: Key.remindMinutes)
        defaults.set(Int(s.idleThreshold / 60), forKey: Key.idleMinutes)
        defaults.set(s.naturalBlink.rawValue, forKey: Key.naturalBlink)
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
