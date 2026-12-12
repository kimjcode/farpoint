import AppKit
import FarpointCore
#if DEBUG
import os
#endif

/// Wires system events into the ReminderEngine and draws its state.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = SettingsStore()
    private lazy var engine = ReminderEngine(settings: store.load())
    private lazy var settingsWindow = SettingsWindowController(
        model: SettingsModel(settings: store.load()) { [weak self] in self?.applySettings($0) }
    )
    private let knowledgeWindow = KnowledgeView.makeWindow()
    private lazy var guideWindow = GuideView.makeWindow { [unowned self] in renderer.style }
    private let activity = ActivityMonitor()
    private let renderer = IconRenderer()
    private var statusItem: StatusItemController!
    private var tickTimer: Timer?
    private var animationTimer: Timer?
    private var sessionInactive = false
    /// "Random" icon style: switch to another style after each break.
    private var randomStyle = false
    /// Stored in place of a style's raw value when "Random" is chosen.
    private static let randomStyleKey = "random"

    #if DEBUG
    private var previewIcon: Presentation.Icon?
    private var fastTime = false
    private var fastBlink = false
    /// "Random" always picks a hidden style.
    private var alwaysHidden = false
    /// Why the count went back to zero on its own, newest last.
    private var resetLog: [(at: Date, text: String)] = []
    #endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        if store.iconStyle == Self.randomStyleKey {
            randomStyle = true
            renderer.style = IconStyle.menuCases.randomElement()!
        } else if let saved = store.iconStyle, let style = IconStyle(rawValue: saved) {
            renderer.style = style
        }
        statusItem = StatusItemController(
            onRestClick: { [weak self] in self?.send(.iconClicked(now: Date())) },
            makeMenu: { [weak self] in self?.makeMenu() ?? NSMenu() }
        )
        activity.start { [weak self] in self?.syncSession() }
        #if DEBUG
        logReset("App 啟動，從頭開始倒數")
        #endif
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }

        if !store.hasShownGuide {
            store.hasShownGuide = true
            guideWindow.show()
        }

        tick()
        tickTimer = Self.repeatingTimer(interval: 1, tolerance: 0.3) { [weak self] in self?.tick() }
    }

    // MARK: Engine

    private func tick() {
        syncSession()
        send(.tick(now: Date(), idleSeconds: activity.idleSeconds()))
    }

    private func syncSession() {
        let inactive = activity.isSessionInactive
        guard inactive != sessionInactive else { return }
        sessionInactive = inactive
        send(inactive ? .sessionInactive : .sessionActive(now: Date()))
    }

    /// From the settings window: save, then apply right away.
    private func applySettings(_ settings: Settings) {
        store.save(settings)
        engine.settings.naturalBlink = settings.naturalBlink  // drawing only: applies even in fast time
        engine.settings.flashWhenDue = settings.flashWhenDue
        #if DEBUG
        if fastTime {  // fast time keeps its own intervals until turned off
            engine.settings.dueReminder = Self.fast(settings.dueReminder)
            refresh()
            return
        }
        #endif
        engine.settings = settings
        refresh()
    }

    private func send(_ event: ReminderEvent) {
        let wasResting = isResting
        engine.handle(event)
        if randomStyle, wasResting, case .working = engine.phase {
            renderer.style = randomOther()  // the break is over: a new eye
        }
        #if DEBUG
        if let reset = engine.takeAutoReset() { logReset(describe(reset)) }
        #endif
        refresh()
    }

    private var isResting: Bool {
        if case .resting = engine.phase { return true }
        return false
    }

    // MARK: Drawing

    private var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    private func refresh() {
        let now = Date()
        let presentation = engine.presentation(at: now)
        var icon = presentation.icon
        #if DEBUG
        if let previewIcon { icon = previewIcon }
        #endif
        var blinkEvery = engine.settings.naturalBlink.interval
        #if DEBUG
        if fastBlink { blinkEvery = 3 }
        #endif
        let t = now.timeIntervalSinceReferenceDate
        var sinceDue: TimeInterval?
        if engine.settings.flashWhenDue, case let .due(since, _) = engine.phase {
            sinceDue = max(0, now.timeIntervalSince(since))
        }
        let pose = IconPose.make(for: icon, at: t, reduceMotion: reduceMotion, blinkEvery: blinkEvery,
                                 sinceDue: sinceDue)
        statusItem.update(image: renderer.image(for: pose), label: Strings.status(presentation.status))
        statusItem.clickStartsRest = presentation.clickStartsRest
        setAnimating(IconPose.isAnimated(icon, at: t, reduceMotion: reduceMotion, blinkEvery: blinkEvery))
    }

    /// Redraws ~12 times a second only while the eye is moving.
    private func setAnimating(_ on: Bool) {
        if on, animationTimer == nil {
            animationTimer = Self.repeatingTimer(interval: 1.0 / 12, tolerance: 0.02) { [weak self] in self?.refresh() }
        } else if !on {
            animationTimer?.invalidate()
            animationTimer = nil
        }
    }

    private static func repeatingTimer(interval: TimeInterval, tolerance: TimeInterval,
                                       _ body: @escaping @MainActor () -> Void) -> Timer {
        let timer = Timer(timeInterval: interval, repeats: true) { _ in MainActor.assumeIsolated { body() } }
        timer.tolerance = tolerance
        RunLoop.main.add(timer, forMode: .common)  // keeps running while the menu is open
        return timer
    }

    // MARK: Menu (SPEC §5.1)

    private func makeMenu() -> NSMenu {
        let now = Date()
        let presentation = engine.presentation(at: now)
        let menu = NSMenu()
        menu.autoenablesItems = false

        let status = NSMenuItem(title: Strings.status(presentation.status), action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(.separator())

        let rest = item(Strings.restNow) { $0.send(.restNow(now: Date())) }
        rest.isEnabled = presentation.canRestNow
        menu.addItem(rest)

        if case .paused = engine.phase {
            menu.addItem(item(Strings.resume) { $0.send(.resume) })
        } else {
            let pause = NSMenuItem(title: Strings.pause, action: nil, keyEquivalent: "")
            let sub = NSMenu()
            sub.addItem(item(Strings.pauseOneHour) { $0.send(.pause(until: Pause.oneHour(from: Date()))) })
            sub.addItem(item(Strings.pauseUntilTomorrow) { $0.send(.pause(until: Pause.untilTomorrow(from: Date()))) })
            pause.submenu = sub
            menu.addItem(pause)
        }

        menu.addItem(.separator())
        menu.addItem(makeIconStyleMenu())

        #if DEBUG
        menu.addItem(.separator())
        menu.addItem(makeDebugMenu())
        #endif

        menu.addItem(.separator())
        menu.addItem(item(Strings.guide) { $0.guideWindow.show() })
        menu.addItem(item(Strings.about2020) { $0.knowledgeWindow.show() })
        let settings = item(Strings.settings) { $0.settingsWindow.show() }
        settings.keyEquivalent = ","
        menu.addItem(settings)
        let quit = item(Strings.quit) { _ in NSApp.terminate(nil) }
        quit.keyEquivalent = "q"
        menu.addItem(quit)
        return menu
    }

    /// Lets the user pick the eye: number, preview, then name.
    private func makeIconStyleMenu() -> NSMenuItem {
        let root = NSMenuItem(title: Strings.iconStyle, action: nil, keyEquivalent: "")
        let menu = NSMenu()
        for style in IconStyle.menuCases {
            let option = item(style.title) { $0.setIconStyle(style) }
            option.image = Self.numberedPreview(style)
            option.state = !randomStyle && renderer.style == style ? .on : .off
            menu.addItem(option)
        }
        menu.addItem(.separator())
        let random = item(Strings.iconStyleRandom) { $0.setRandomStyle() }
        random.image = Self.randomPreview()
        random.state = randomStyle ? .on : .off
        menu.addItem(random)
        #if DEBUG
        // Debug only: the hidden styles, to try them without waiting for Random.
        menu.addItem(.separator())
        let header = NSMenuItem(title: "隱藏款（Debug）", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for style in IconStyle.allCases where IconStyle.hidden.contains(style) {
            let option = item(style.title) { $0.setIconStyle(style) }
            option.image = Self.numberedPreview(style)
            option.state = !randomStyle && renderer.style == style ? .on : .off
            menu.addItem(option)
        }
        #endif
        root.submenu = menu
        return root
    }

    /// The style's number (none for a hidden style), right-aligned so the previews line up, then its eye:
    /// one template image, so both follow the menu's light or dark text color.
    private static func numberedPreview(_ style: IconStyle) -> NSImage {
        let widest = widestNumber
        let font = NSFont.menuFont(ofSize: 0)
        let number = NSAttributedString(string: style.number.map(String.init) ?? "", attributes: [.font: font, .foregroundColor: NSColor.black])
        let eye = IconRenderer.render(IconPose(mood: .watching), style: style)
        let gap: CGFloat = 6
        let width = ceil(widest) + gap + 18
        let image = NSImage(size: NSSize(width: width, height: 18), flipped: false) { _ in
            let size = number.size()
            number.draw(at: NSPoint(x: ceil(widest) - size.width, y: (18 - size.height) / 2))
            eye.draw(in: NSRect(x: width - 18, y: 0, width: 18, height: 18))
            return true
        }
        image.isTemplate = true
        return image
    }

    /// A shuffle symbol where the eye goes, so "Random" lines up with the styles.
    private static func randomPreview() -> NSImage {
        let width = ceil(widestNumber) + 6 + 18
        let symbol = NSImage(systemSymbolName: "shuffle", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .regular))
        let image = NSImage(size: NSSize(width: width, height: 18), flipped: false) { _ in
            guard let symbol else { return true }
            let s = symbol.size
            symbol.draw(in: NSRect(x: width - 9 - s.width / 2, y: 9 - s.height / 2, width: s.width, height: s.height))
            return true
        }
        image.isTemplate = true
        return image
    }

    private static var widestNumber: CGFloat {
        NSAttributedString(string: "\(IconStyle.menuCases.count)", attributes: [.font: NSFont.menuFont(ofSize: 0)]).size().width
    }

    private func setRandomStyle() {
        randomStyle = true
        renderer.style = randomOther()
        store.iconStyle = Self.randomStyleKey
        refresh()
    }

    private func randomOther() -> IconStyle {
        #if DEBUG
        if alwaysHidden { return renderer.style.randomOther(hiddenChance: 1) }
        #endif
        return renderer.style.randomOther()
    }

    private func setIconStyle(_ style: IconStyle) {
        randomStyle = false
        renderer.style = style
        store.iconStyle = style.rawValue
        refresh()
    }

    private func item(_ title: String, _ action: @escaping (AppDelegate) -> Void) -> NSMenuItem {
        let item = ClosureMenuItem(title: title) { [weak self] in
            guard let self else { return }
            action(self)
        }
        return item
    }

    // MARK: Debug menu (debug builds only)

    #if DEBUG
    private func makeDebugMenu() -> NSMenuItem {
        let root = NSMenuItem(title: "🛠 Debug", action: nil, keyEquivalent: "")
        let menu = NSMenu()
        menu.autoenablesItems = false

        let phase = NSMenuItem(title: "phase: \(engine.phase)", action: nil, keyEquivalent: "")
        phase.isEnabled = false
        menu.addItem(phase)
        menu.addItem(.separator())

        menu.addItem(item("跳到「時間到」") { $0.send(.debugSetRemaining(now: Date(), seconds: 0)) })
        menu.addItem(item("只剩 10 秒") { $0.send(.debugSetRemaining(now: Date(), seconds: 10)) })
        menu.addItem(item("立刻再提醒（再張望一次）") { $0.send(.debugNudge(now: Date())) })

        let fast = item("時間加速（20 分 → 20 秒、再提醒 30 秒）") { $0.toggleFastTime() }
        fast.state = fastTime ? .on : .off
        menu.addItem(fast)

        let blink = item("計時中眨眼加速（約每 3 秒）") { $0.fastBlink.toggle(); $0.refresh() }
        blink.state = fastBlink ? .on : .off
        menu.addItem(blink)

        let hidden = item("隨機一定出隱藏款") { $0.alwaysHidden.toggle() }
        hidden.state = alwaysHidden ? .on : .off
        menu.addItem(hidden)
        menu.addItem(.separator())

        let preview = NSMenuItem(title: "預覽圖示狀態", action: nil, keyEquivalent: "")
        let previewMenu = NSMenu()
        let options: [(String, Presentation.Icon?)] = [
            ("自動（跟隨狀態）", nil), ("計時中", .watching), ("提醒中（張望）", .blinking),
            ("等待中", .waiting), ("看遠中", .resting), ("暫停中", .paused),
        ]
        for (title, icon) in options {
            let p = item(title) { $0.previewIcon = icon; $0.refresh() }
            p.state = previewIcon == icon ? .on : .off
            previewMenu.addItem(p)
        }
        preview.submenu = previewMenu
        menu.addItem(preview)

        let log = NSMenuItem(title: "重新倒數紀錄（\(resetLog.count)）", action: nil, keyEquivalent: "")
        let logMenu = NSMenu()
        logMenu.autoenablesItems = false
        let time = DateFormatter()
        time.dateFormat = "HH:mm:ss"
        for entry in resetLog.reversed() {
            let line = NSMenuItem(title: "\(time.string(from: entry.at))　\(entry.text)", action: nil, keyEquivalent: "")
            line.isEnabled = false
            logMenu.addItem(line)
        }
        log.submenu = logMenu
        menu.addItem(log)

        root.submenu = menu
        return root
    }

    private func logReset(_ text: String) {
        // Also to the unified log, so it outlives a relaunch:
        // log show --predicate 'subsystem == "io.github.kimjcode.farpoint"' --info --last 1d
        Logger(subsystem: "io.github.kimjcode.farpoint", category: "reset").notice("\(text, privacy: .public)")
        resetLog.append((Date(), text))
        if resetLog.count > 30 { resetLog.removeFirst() }
    }

    private func describe(_ reset: AutoReset) -> String {
        let cause = switch reset.cause {
        case let .idle(seconds): "閒置 \(duration(seconds))（門檻 \(duration(engine.settings.idleThreshold))）"
        case let .gap(seconds): "計時中斷 \(duration(seconds))（睡眠或計時被延遲）"
        case .sessionInactive: activity.inactiveCause.isEmpty ? "鎖定／睡眠／螢幕關閉" : activity.inactiveCause
        }
        let lost = reset.lostSeconds.map { "，已累積 \(duration($0))" } ?? "，時間到後離開"
        return cause + lost
    }

    private func duration(_ seconds: TimeInterval) -> String {
        let s = Int(seconds.rounded())
        return s >= 60 ? "\(s / 60) 分 \(s % 60) 秒" : "\(s) 秒"
    }

    /// In fast time, "every N minutes" becomes every 30 seconds.
    private static func fast(_ due: DueReminder) -> DueReminder {
        if case .every = due { .every(30) } else { due }
    }

    private func toggleFastTime() {
        fastTime.toggle()
        let saved = store.load()
        engine.settings.workInterval = fastTime ? 20 : saved.workInterval
        engine.settings.dueReminder = fastTime ? Self.fast(saved.dueReminder) : saved.dueReminder
        engine.timing.blinkDuration = fastTime ? 20 : Timing().blinkDuration  // one full glance cycle
        refresh()
    }
    #endif
}

/// A menu item that runs a closure, so menus don't need selectors.
private final class ClosureMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(title: String, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: "")
        target = self
    }

    required init(coder: NSCoder) { fatalError("not used") }

    @objc private func run() { handler() }
}
