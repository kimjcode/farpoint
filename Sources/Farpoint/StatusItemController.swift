import AppKit

/// The menu bar eye: shows an image, and routes clicks (SPEC §5).
@MainActor
final class StatusItemController: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let onRestClick: () -> Void
    private let makeMenu: () -> NSMenu

    /// When true, a plain left click starts the rest instead of opening the menu.
    var clickStartsRest = false

    init(onRestClick: @escaping () -> Void, makeMenu: @escaping () -> NSMenu) {
        self.onRestClick = onRestClick
        self.makeMenu = makeMenu
        super.init()
        guard let button = item.button else { return }
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    /// The tooltip text. macOS asks for it when it shows the tooltip (see below).
    private var tooltip = ""
    private var tooltipRegistered = false

    func update(image: NSImage, label: String) {
        guard let button = item.button else { return }
        if button.image !== image { button.image = image }
        guard label != tooltip else { return }
        tooltip = label
        button.setAccessibilityLabel(Strings.accessibilityLabel(label))
        // Never set `button.toolTip`: changing a tooltip while macOS still tracks it
        // makes it reappear at the mouse and linger anywhere on screen. Instead the
        // tooltip is registered once and its text is fetched each time it is shown.
        if !tooltipRegistered, !button.bounds.isEmpty {
            button.addToolTip(button.bounds, owner: self, userData: nil)
            tooltipRegistered = true
        }
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        let wantsMenu = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        if clickStartsRest && !wantsMenu {
            onRestClick()
        } else {
            showMenu()
        }
    }

    private func showMenu() {
        item.menu = makeMenu()
        item.button?.performClick(nil)  // opens the menu; returns when it closes
        item.menu = nil                 // so the next click comes back to clicked()
    }
}

extension StatusItemController: NSViewToolTipOwner {
    func view(_ view: NSView, stringForToolTip tag: NSView.ToolTipTag, point: NSPoint,
              userData data: UnsafeMutableRawPointer?) -> String {
        tooltip
    }
}
