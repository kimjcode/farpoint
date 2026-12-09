import AppKit

/// The menu bar eye: shows an image, and routes clicks (SPEC §5).
///
/// No tooltip: macOS can lose track of the mouse while the menu is open and then
/// leave the tooltip anywhere on screen. The status is the menu's first line, and
/// VoiceOver reads it from the accessibility label.
@MainActor
final class StatusItemController: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let onRestClick: () -> Void
    private let makeMenu: () -> NSMenu
    private var label = ""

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

    /// Colored frames go here instead of `button.image`: swapping the button's image
    /// makes AppKit redraw the status item (about 10 ms each), which adds up to ~5 % CPU
    /// while the due eye keeps glancing; swapping a layer's contents costs next to nothing.
    /// Template frames stay on `button.image`, so they still follow the menu bar's appearance.
    private let frameLayer: CALayer = {
        let layer = CALayer()
        layer.actions = ["contents": NSNull(), "bounds": NSNull(), "position": NSNull()]  // no crossfade
        return layer
    }()
    private weak var shownImage: NSImage?

    func update(image: NSImage, label: String) {
        guard let button = item.button else { return }
        if shownImage !== image {
            shownImage = image
            if image.isTemplate {
                frameLayer.contents = nil
                button.image = image
            } else {
                if frameLayer.superlayer == nil {
                    button.wantsLayer = true
                    button.layer?.addSublayer(frameLayer)
                }
                if button.image != nil { button.image = nil }
                let scale = button.window?.backingScaleFactor ?? 2
                frameLayer.frame = NSRect(x: ((button.bounds.width - image.size.width) / 2).rounded(),
                                          y: ((button.bounds.height - image.size.height) / 2).rounded(),
                                          width: image.size.width, height: image.size.height)
                frameLayer.contentsScale = scale
                frameLayer.contents = image.layerContents(forContentsScale: scale)
            }
        }
        if label != self.label {
            self.label = label
            button.setAccessibilityLabel(Strings.accessibilityLabel(label))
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
