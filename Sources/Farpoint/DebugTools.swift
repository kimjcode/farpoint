#if DEBUG
import AppKit
import FarpointCore
import SwiftUI

/// Debug-only checks that need no clicks:
///   --dump-strings     print every UI string in the current language
///   --export-settings  render the settings window to a PNG
///   --export-card      render the 20-20-20 window to a PNG
///   --export-guide     render the guide window to a PNG
/// Run with `-AppleLanguages '(zh-Hant)'` (or en) to pick the language.
@MainActor
enum DebugTools {
    static func dumpStrings() {
        let now = Date(timeIntervalSinceReferenceDate: 0)
        var lines = [
            Strings.status(.nextBreak(minutes: 12)), Strings.status(.due), Strings.status(.resting),
            Strings.status(.paused(until: now)), Strings.accessibilityLabel(Strings.status(.due)),
            Strings.restNow, Strings.pause, Strings.pauseOneHour, Strings.pauseUntilTomorrow, Strings.resume,
            Strings.iconStyle, Strings.iconStyleRandom, Strings.guide, Strings.about2020, Strings.settings, Strings.quit,
            Strings.settingsTitle, Strings.sectionReminders, Strings.sectionGeneral, Strings.workInterval,
            Strings.dueReminder, Strings.dueReminder(.continuous), Strings.dueReminder(.every(5 * 60)),
            Strings.dueReminder(.once), Strings.idleThreshold, Strings.naturalBlink,
            Strings.naturalBlink(.often), Strings.naturalBlink(.occasional), Strings.off, Strings.launchAtLogin,
            Strings.sectionExperimental, Strings.flashWhenDue,
            Strings.loginNeedsApproval, Strings.loginFailed, Strings.openLoginItems, Strings.minutes(20),
            Strings.knowledgeTitle, Strings.knowledgeRule, Strings.knowledgeWhyTitle, Strings.knowledgeWhy,
            Strings.knowledgeHowTitle, Strings.knowledgeHow, Strings.knowledgeOfficeTitle,
            Strings.knowledgeOfficeNoWindow, Strings.knowledgeOfficeDiscreet, Strings.knowledgeOfficeBreaks, Strings.knowledgeHabit, Strings.knowledgeOrigin,
            Strings.knowledgeSources, Strings.knowledgeDisclaimer,
            Strings.guideTitle, Strings.guideIntro, Strings.guideStatesTitle, Strings.guideStateWatching,
            Strings.guideStateDue, Strings.guideStateResting, Strings.guideStatePaused, Strings.guideUseTitle,
            Strings.guideUseClick, Strings.guideUseBusy, Strings.guideUseAway, Strings.guideUseMenu, Strings.guideTip,
        ]
        lines += IconStyle.allCases.map(\.title)
        print(lines.joined(separator: "\n"))
    }

    /// Renders the settings form (with a login note showing) and returns the PNG path.
    static func exportSettings() -> String {
        let model = SettingsModel(settings: .default) { _ in }
        model.debugShowLoginNote(Strings.loginFailed)
        return export(SettingsView(model: model), name: "farpoint-settings.png")
    }

    /// Renders the 20-20-20 window and returns the PNG path.
    static func exportCard() -> String {
        export(KnowledgeView().background(Color(nsColor: .windowBackgroundColor)), name: "farpoint-card.png")
    }

    /// Renders the guide (in the default icon style) and returns the PNG path.
    static func exportGuide() -> String {
        export(GuideView(style: .lashes).background(Color(nsColor: .windowBackgroundColor)), name: "farpoint-guide.png")
    }

    private static func export(_ root: some View, name: String) -> String {
        let view = NSHostingView(rootView: root)
        view.frame.size = view.fittingSize
        view.layoutSubtreeIfNeeded()
        let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
        view.cacheDisplay(in: view.bounds, to: rep)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        return url.path
    }
}
#endif
