import Foundation

/// End times for the pause menu (SPEC §3.1, §5.1).
public enum Pause {
    public static func oneHour(from now: Date) -> Date {
        now.addingTimeInterval(60 * 60)
    }

    /// "Until tomorrow" means the next local midnight.
    public static func untilTomorrow(from now: Date, calendar: Calendar = .current) -> Date {
        let today = calendar.startOfDay(for: now)
        return calendar.date(byAdding: .day, value: 1, to: today)!
    }
}
