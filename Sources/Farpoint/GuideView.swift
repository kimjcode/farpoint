import AppKit
import SwiftUI

/// How to use Farpoint. Shown once on first launch, then from the menu.
/// The icons are drawn in the user's current style.
struct GuideView: View {
    let style: IconStyle

    static func makeWindow(style: @escaping () -> IconStyle) -> InfoWindowController {
        InfoWindowController(title: Strings.guideTitle) { NSHostingController(rootView: GuideView(style: style())) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(Strings.guideIntro)
            VStack(alignment: .leading, spacing: 10) {
                Text(Strings.guideStatesTitle).font(.body.weight(.semibold))
                state(IconPose(mood: .watching), Strings.guideStateWatching)
                state(IconPose(mood: .due), Strings.guideStateDue)
                state(IconPose(mood: .resting, gazeX: 1.7, gazeY: 1.1), Strings.guideStateResting)
                state(IconPose(mood: .paused, openness: 0), Strings.guideStatePaused)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(Strings.guideUseTitle).font(.body.weight(.semibold))
                ForEach([Strings.guideUseClick, Strings.guideUseBusy, Strings.guideUseAway, Strings.guideUseMenu], id: \.self) {
                    Text("• " + $0)
                }
            }
            Divider()
            Text(Strings.guideTip)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 440, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func state(_ pose: IconPose, _ text: String) -> some View {
        let image = IconRenderer.render(pose, style: style)
        return HStack(alignment: .center, spacing: 12) {
            Image(nsImage: image)
                .renderingMode(image.isTemplate ? .template : .original)
                .resizable()
                .frame(width: 28, height: 28)
                .accessibilityHidden(true)  // the text says the same
            Text(text)
        }
    }
}
