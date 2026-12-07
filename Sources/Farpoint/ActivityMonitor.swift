import AppKit
import CoreGraphics

/// Reads idle time and whether the user's session is active (T6).
/// Only reads *how long since the last input*, never the input itself.
@MainActor
final class ActivityMonitor {
    private var systemAsleep = false
    private var displaysAsleep = false
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []

    /// Seconds since the last keyboard, mouse or trackpad event.
    func idleSeconds() -> TimeInterval {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
    }

    /// Locked, asleep or displays off.
    var isSessionInactive: Bool {
        systemAsleep || displaysAsleep || Self.isScreenLocked()
    }

    #if DEBUG
    /// Debug only: which of locked, asleep or displays off is true right now.
    var inactiveCause: String {
        let causes = [(Self.isScreenLocked(), "鎖定螢幕"), (systemAsleep, "電腦睡眠"), (displaysAsleep, "螢幕關閉")]
        return causes.filter(\.0).map(\.1).joined(separator: "、")
    }
    #endif

    /// Calls `onChange` whenever a lock, sleep or display event arrives.
    func start(onChange: @escaping @MainActor () -> Void) {
        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.willSleepNotification) { $0.systemAsleep = true }
        observe(workspace, NSWorkspace.didWakeNotification) { $0.systemAsleep = false }
        observe(workspace, NSWorkspace.screensDidSleepNotification) { $0.displaysAsleep = true }
        observe(workspace, NSWorkspace.screensDidWakeNotification) { $0.displaysAsleep = false }

        let distributed = DistributedNotificationCenter.default()
        observe(distributed, .init("com.apple.screenIsLocked")) { _ in }
        observe(distributed, .init("com.apple.screenIsUnlocked")) { _ in }

        self.onChange = onChange
    }

    private var onChange: (@MainActor () -> Void)?

    private func observe(_ center: NotificationCenter, _ name: Notification.Name,
                         update: @escaping @MainActor (ActivityMonitor) -> Void) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                update(self)
                self.onChange?()
            }
        }
        observers.append((center, token))
    }

    private static func isScreenLocked() -> Bool {
        guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return (session["CGSSessionScreenIsLocked"] as? Bool) ?? false
    }
}
