import AppKit
import SwiftUI

/// A page about the 20-20-20 rule, in its own window.
/// Sources are named in plain text: Farpoint has no links and no network.
struct KnowledgeView: View {
    static func makeWindow() -> InfoWindowController {
        InfoWindowController(title: Strings.knowledgeTitle) { NSHostingController(rootView: KnowledgeView()) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(Strings.knowledgeRule)
                .font(.title3.weight(.semibold))
            section(Strings.knowledgeWhyTitle, Strings.knowledgeWhy)
            section(Strings.knowledgeHowTitle, Strings.knowledgeHow)
            VStack(alignment: .leading, spacing: 6) {
                Text(Strings.knowledgeOfficeTitle).font(.body.weight(.semibold))
                ForEach([Strings.knowledgeOfficeNoWindow, Strings.knowledgeOfficeDiscreet, Strings.knowledgeOfficeBreaks], id: \.self) {
                    Text("• " + $0)
                }
            }
            Text(Strings.knowledgeHabit)
            Text(Strings.knowledgeOrigin)
                .foregroundStyle(.secondary)
            Divider()
            Group {
                Text(Strings.knowledgeSources)
                Text(Strings.knowledgeDisclaimer)
            }
            .font(.callout)
            .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 440, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func section(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.body.weight(.semibold))
            Text(text)
        }
    }
}
