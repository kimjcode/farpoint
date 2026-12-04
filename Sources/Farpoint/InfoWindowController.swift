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
            window.center()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}
