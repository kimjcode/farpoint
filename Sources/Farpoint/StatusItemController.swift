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

    func update(image: NSImage, label: String) {
        guard let button = item.button else { return }
        if button.image !== image { button.image = image }
        button.toolTip = label
        button.setAccessibilityLabel(Strings.accessibilityLabel(label))
    }

    /// Shows a card under the eye. Waits for the menu to finish closing first.
    func showPopover(_ popover: NSPopover) {
        DispatchQueue.main.async { [weak self] in
            guard let button = self?.item.button else { return }
            NSApp.activate()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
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
