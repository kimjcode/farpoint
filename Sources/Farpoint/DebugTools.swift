#if DEBUG
import AppKit
import FarpointCore
import SwiftUI

/// Debug-only checks that need no clicks:
///   --dump-strings     print every UI string in the current language
///   --export-settings  render the settings window to a PNG
///   --export-card      render the 20-20-20 card (and its window version) to PNGs
/// Run with `-AppleLanguages '(zh-Hant)'` (or en) to pick the language.
@MainActor
enum DebugTools {
    static func dumpStrings() {
        let now = Date(timeIntervalSinceReferenceDate: 0)
        var lines = [
            Strings.status(.nextBreak(minutes: 12)), Strings.status(.due), Strings.status(.resting),
            Strings.status(.paused(until: now)), Strings.accessibilityLabel(Strings.status(.due)),
            Strings.restNow, Strings.pause, Strings.pauseOneHour, Strings.pauseUntilTomorrow, Strings.resume,
            Strings.iconStyle, Strings.about2020, Strings.about2020Window, Strings.settings, Strings.quit,
            Strings.settingsTitle, Strings.sectionReminders, Strings.sectionGeneral, Strings.workInterval,
            Strings.remindInterval, Strings.idleThreshold, Strings.off, Strings.launchAtLogin,
            Strings.loginNeedsApproval, Strings.loginFailed, Strings.openLoginItems, Strings.minutes(20),
            Strings.knowledgeTitle, Strings.knowledgeRule, Strings.knowledgeWhyTitle, Strings.knowledgeWhy,
            Strings.knowledgeHowTitle, Strings.knowledgeHow, Strings.knowledgeHabit, Strings.knowledgeOrigin,
            Strings.knowledgeSources, Strings.knowledgeDisclaimer,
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

    /// Renders the 20-20-20 card and returns the PNG path.
    static func exportCard() -> String {
        let background = Color(nsColor: .windowBackgroundColor)
        _ = export(KnowledgeView(large: true).background(background), name: "farpoint-card-window.png")
        return export(KnowledgeView().background(background), name: "farpoint-card.png")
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
