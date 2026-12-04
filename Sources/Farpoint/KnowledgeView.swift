import AppKit
import SwiftUI

/// A page about the 20-20-20 rule, in its own window.
/// Sources are named in plain text: Farpoint has no links and no network.
struct KnowledgeView: View {
    static func makeWindow() -> InfoWindowController {
        InfoWindowController(title: Strings.knowledgeTitle) { NSHostingController(rootView: KnowledgeView()) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Highlight(text: Strings.knowledgeRule)
            InfoSection(symbol: "eye", title: Strings.knowledgeWhyTitle) {
                Text(Strings.knowledgeWhy)
            }
            InfoSection(symbol: "binoculars", title: Strings.knowledgeHowTitle) {
                Text(Strings.knowledgeHow)
            }
            InfoSection(symbol: "building.2", title: Strings.knowledgeOfficeTitle) {
                BulletList(items: [Strings.knowledgeOfficeNoWindow, Strings.knowledgeOfficeDiscreet, Strings.knowledgeOfficeBreaks])
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(Strings.knowledgeHabit)
                Text(Strings.knowledgeOrigin).foregroundStyle(.secondary)
            }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                Text(Strings.knowledgeSources)
                Text(Strings.knowledgeDisclaimer)
            }
            .font(.callout)
            .foregroundStyle(.secondary)
        }
        .lineSpacing(3)
        .padding(28)
        .frame(width: 460, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}
