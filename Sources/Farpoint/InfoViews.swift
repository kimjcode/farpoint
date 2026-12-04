import SwiftUI

/// Shared pieces for the read-only windows (guide, 20-20-20).

/// A section with a small symbol and a bold title.
struct InfoSection<Content: View>: View {
    let symbol: String
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text(title).font(.headline)
            } icon: {
                Image(systemName: symbol).foregroundStyle(.secondary)
            }
            content
        }
    }
}

/// Bullet points whose wrapped lines line up with the text, not the bullet.
struct BulletList: View {
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•").foregroundStyle(.secondary)
                    Text(item).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// A short line that stands out, on a soft amber band (the eye's "time's up" color).
struct Highlight: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.title3.weight(.semibold))
            .fixedSize(horizontal: false, vertical: true)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(nsColor: IconRenderer.dueColor).opacity(0.16), in: RoundedRectangle(cornerRadius: 10))
    }
}
