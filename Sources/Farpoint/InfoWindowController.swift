import AppKit

/// Owns one simple read-only window (the guide, the 20-20-20 page).
/// The content is rebuilt each time the window is opened, so it is current.
@MainActor
final class InfoWindowController {
    private var window: NSWindow?
    private let title: String
    private let makeContent: () -> NSViewController

    init(title: String, makeContent: @escaping () -> NSViewController) {
        self.title = title
        self.makeContent = makeContent
    }

    func show() {
        if let window {
            if !window.isVisible { window.contentViewController = makeContent() }
        } else {
            let window = NSWindow(contentViewController: makeContent())
            window.title = title
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.centerOnScreen()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
        // A menu bar app may not get activated (macOS 14 asks the active app to
        // yield), so put the window on top either way.
        window?.orderFrontRegardless()
    }
}

extension NSWindow {
    /// Puts the window in the middle of the screen. `center()` places it a little above the middle.
    func centerOnScreen() {
        guard let area = (screen ?? NSScreen.main)?.visibleFrame else { return center() }
        setFrameOrigin(NSPoint(x: (area.midX - frame.width / 2).rounded(), y: (area.midY - frame.height / 2).rounded()))
    }
}
