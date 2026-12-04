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
        VStack(alignment: .leading, spacing: 20) {
            Text(Strings.guideIntro)
            InfoSection(symbol: "eye", title: Strings.guideStatesTitle) {
                VStack(alignment: .leading, spacing: 10) {
                    state(IconPose(mood: .watching), Strings.guideStateWatching)
                    state(IconPose(mood: .due), Strings.guideStateDue)
                    state(IconPose(mood: .resting, gazeX: 1.7, gazeY: 1.1), Strings.guideStateResting)
                    state(IconPose(mood: .paused, openness: 0), Strings.guideStatePaused)
                }
            }
            InfoSection(symbol: "hand.tap", title: Strings.guideUseTitle) {
                BulletList(items: [Strings.guideUseClick, Strings.guideUseBusy, Strings.guideUseAway, Strings.guideUseMenu])
            }
            Divider()
            Text(Strings.guideTip)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .lineSpacing(3)
        .padding(28)
        .frame(width: 460, alignment: .leading)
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
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}
