import FarpointCore
import Foundation

/// All user-facing text, looked up in Contents/Resources/<lang>.lproj/Localizable.strings.
/// Every key must exist in every language: scripts/build-app.sh checks this.
enum Strings {
    // MARK: Status (SPEC §5.1)

    static func status(_ status: Presentation.Status) -> String {
        switch status {
        case let .nextBreak(minutes): String(format: L("status.nextBreak"), minutes)
        case .due: L("status.due")
        case .resting: L("status.resting")
        case let .paused(until): String(format: L("status.paused"), time.string(from: until))
        }
    }

    static func accessibilityLabel(_ status: String) -> String {
        String(format: L("accessibility.label"), status)
    }

    // MARK: Menu

    static var restNow: String { L("menu.restNow") }
    static var pause: String { L("menu.pause") }
    static var pauseOneHour: String { L("menu.pauseOneHour") }
    static var pauseUntilTomorrow: String { L("menu.pauseUntilTomorrow") }
    static var resume: String { L("menu.resume") }
    static var iconStyle: String { L("menu.iconStyle") }
    static var settings: String { L("menu.settings") }
    static var quit: String { L("menu.quit") }

    // MARK: Settings window (SPEC §6)

    static var settingsTitle: String { L("settings.title") }
    static var sectionReminders: String { L("settings.section.reminders") }
    static var sectionGeneral: String { L("settings.section.general") }
    static var workInterval: String { L("settings.workInterval") }
    static var remindInterval: String { L("settings.remindInterval") }
    static var idleThreshold: String { L("settings.idleThreshold") }
    static var off: String { L("settings.off") }
    static var launchAtLogin: String { L("settings.launchAtLogin") }
    static var loginNeedsApproval: String { L("settings.login.needsApproval") }
    static var loginFailed: String { L("settings.login.failed") }
    static var openLoginItems: String { L("settings.login.openSystemSettings") }

    static func minutes(_ n: Int) -> String {
        String(format: L("unit.minutes"), n)
    }

    private static let time: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()
}

/// Looks up a localized string by key. Use string literals so the build check can find them.
func L(_ key: String) -> String {
    NSLocalizedString(key, comment: "")
}
