import AppKit
import SwiftUI

/// About the 20-20-20 rule. Shown two ways while we compare them:
/// a card under the menu bar eye, and a larger standalone window.
/// Sources are named in plain text: Farpoint has no links and no network.
struct KnowledgeView: View {
    /// Larger text and width, for the standalone window.
    var large = false

    static func makePopover() -> NSPopover {
        let popover = NSPopover()
        popover.behavior = .transient  // closes when the user clicks elsewhere
        popover.contentViewController = NSHostingController(rootView: KnowledgeView())
        return popover
    }

    var body: some View {
        VStack(alignment: .leading, spacing: large ? 16 : 12) {
            if !large {
                Text(Strings.knowledgeTitle)
                    .font(.headline)
            }
            Text(Strings.knowledgeRule)
                .font((large ? Font.title3 : .body).weight(.semibold))
            section(Strings.knowledgeWhyTitle, Strings.knowledgeWhy)
            section(Strings.knowledgeHowTitle, Strings.knowledgeHow)
            Text(Strings.knowledgeHabit)
            Text(Strings.knowledgeOrigin)
                .foregroundStyle(.secondary)
            Divider()
            Group {
                Text(Strings.knowledgeSources)
                Text(Strings.knowledgeDisclaimer)
            }
            .font(large ? .callout : .caption)
            .foregroundStyle(.secondary)
        }
        .font(large ? .body : .callout)
        .padding(large ? 24 : 16)
        .frame(width: large ? 440 : 320, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func section(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font((large ? Font.body : .callout).weight(.semibold))
            Text(text)
        }
    }
}

/// Owns the single standalone 20-20-20 window.
@MainActor
final class KnowledgeWindowController {
    private var window: NSWindow?

    func show() {
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: KnowledgeView(large: true)))
            window.title = Strings.knowledgeTitle
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}
