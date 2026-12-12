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
    static var iconStyleRandom: String { L("style.random") }
    static var about2020: String { L("menu.about2020") }
    static var guide: String { L("menu.guide") }
    static var settings: String { L("menu.settings") }
    static var quit: String { L("menu.quit") }

    // MARK: Settings window (SPEC §6)

    static var settingsTitle: String { L("settings.title") }
    static var sectionReminders: String { L("settings.section.reminders") }
    static var sectionGeneral: String { L("settings.section.general") }
    static var sectionExperimental: String { L("settings.section.experimental") }
    static var flashWhenDue: String { L("settings.flashWhenDue") }
    static var workInterval: String { L("settings.workInterval") }
    static var dueReminder: String { L("settings.dueReminder") }
    static func dueReminder(_ option: DueReminder) -> String {
        switch option {
        case .continuous: L("settings.dueReminder.continuous")
        case let .every(interval): String(format: L("settings.dueReminder.every"), Int(interval / 60))
        case .once: L("settings.dueReminder.once")
        }
    }
    static var idleThreshold: String { L("settings.idleThreshold") }
    static var off: String { L("settings.off") }
    static var naturalBlink: String { L("settings.naturalBlink") }
    static func naturalBlink(_ option: NaturalBlink) -> String {
        switch option {
        case .off: off
        case .occasional: L("settings.naturalBlink.occasional")
        case .often: L("settings.naturalBlink.often")
        }
    }
    static var launchAtLogin: String { L("settings.launchAtLogin") }
    static var loginNeedsApproval: String { L("settings.login.needsApproval") }
    static var loginFailed: String { L("settings.login.failed") }
    static var openLoginItems: String { L("settings.login.openSystemSettings") }

    // MARK: Guide window

    static var guideTitle: String { L("guide.title") }
    static var guideIntro: String { L("guide.intro") }
    static var guideStatesTitle: String { L("guide.states.title") }
    static var guideStateWatching: String { L("guide.state.watching") }
    static var guideStateDue: String { L("guide.state.due") }
    static var guideStateResting: String { L("guide.state.resting") }
    static var guideStatePaused: String { L("guide.state.paused") }
    static var guideUseTitle: String { L("guide.use.title") }
    static var guideUseClick: String { L("guide.use.click") }
    static var guideUseBusy: String { L("guide.use.busy") }
    static var guideUseAway: String { L("guide.use.away") }
    static var guideUseMenu: String { L("guide.use.menu") }
    static var guideTip: String { L("guide.tip") }

    // MARK: 20-20-20 window

    static var knowledgeTitle: String { L("knowledge.title") }
    static var knowledgeRule: String { L("knowledge.rule") }
    static var knowledgeWhyTitle: String { L("knowledge.why.title") }
    static var knowledgeWhy: String { L("knowledge.why") }
    static var knowledgeHowTitle: String { L("knowledge.how.title") }
    static var knowledgeHow: String { L("knowledge.how") }
    static var knowledgeOfficeTitle: String { L("knowledge.office.title") }
    static var knowledgeOfficeNoWindow: String { L("knowledge.office.noWindow") }
    static var knowledgeOfficeDiscreet: String { L("knowledge.office.discreet") }
    static var knowledgeOfficeBreaks: String { L("knowledge.office.breaks") }
    static var knowledgeHabit: String { L("knowledge.habit") }
    static var knowledgeOrigin: String { L("knowledge.origin") }
    static var knowledgeSources: String { L("knowledge.sources") }
    static var knowledgeDisclaimer: String { L("knowledge.disclaimer") }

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
