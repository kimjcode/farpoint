import AppKit
import SwiftUI

/// A short card about the 20-20-20 rule, shown under the menu bar eye.
/// Sources are named in plain text: Farpoint has no links and no network.
struct KnowledgeView: View {
    static func makePopover() -> NSPopover {
        let popover = NSPopover()
        popover.behavior = .transient  // closes when the user clicks elsewhere
        popover.contentViewController = NSHostingController(rootView: KnowledgeView())
        return popover
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(Strings.knowledgeTitle)
                .font(.headline)
            Text(Strings.knowledgeRule)
                .font(.body.weight(.semibold))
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
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .font(.callout)
        .padding(16)
        .frame(width: 320, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func section(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.callout.weight(.semibold))
            Text(text)
        }
    }
}
