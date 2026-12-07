#if DEBUG
import AppKit

/// Debug only: renders every style × pose on light and dark backgrounds
/// into one PNG, so icon candidates can be compared side by side.
enum IconPreview {
    static let poses: [(String, IconPose)] = [
        ("watching", IconPose(mood: .watching)),
        ("blink 50%", IconPose(mood: .due, openness: 0.5)),
        ("blink closed", IconPose(mood: .due, openness: 0)),
        ("due waiting", IconPose(mood: .due)),
        ("resting", .restingStill),
        ("paused", IconPose(mood: .paused, openness: 0)),
    ]

    /// Writes the sheet to the app's temporary directory and returns its path.
    static func exportContactSheet(scale: CGFloat = 6) -> String {
        let cell = 18 * scale, pad = 3 * scale
        let backgrounds: [(NSColor, NSColor)] = [
            (NSColor(white: 0.93, alpha: 1), .black),  // light menu bar
            (NSColor(white: 0.16, alpha: 1), .white),  // dark menu bar
        ]
        // One row per style: label, then all poses on light, then on dark.
        let label = 34 * scale, block = CGFloat(poses.count) * (cell + pad)
        let width = Int(label + block * CGFloat(backgrounds.count) + pad)
        let height = Int(CGFloat(IconStyle.allCases.count) * (cell + pad) + pad)

        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: width, height: height).fill()
        for (row, style) in IconStyle.allCases.enumerated() {
            let y = CGFloat(height) - CGFloat(row + 1) * (cell + pad)
            NSAttributedString(string: "\(style.number.map(String.init) ?? "隱藏") \(style.title)", attributes: [.font: NSFont.boldSystemFont(ofSize: 4 * scale)])
                .draw(at: NSPoint(x: pad, y: y + cell / 2 - 2.5 * scale))
            for (side, (bg, ink)) in backgrounds.enumerated() {
                let x0 = label + CGFloat(side) * block
                bg.setFill()
                NSRect(x: x0, y: y - pad / 2, width: block, height: cell + pad).fill()
                for (col, (_, pose)) in poses.enumerated() {
                    let x = x0 + pad / 2 + CGFloat(col) * (cell + pad)
                    draw(IconRenderer.render(pose, style: style), in: NSRect(x: x, y: y, width: cell, height: cell), ink: ink)
                }
            }
        }
        NSGraphicsContext.restoreGraphicsState()

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("farpoint-icons.png")
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        return url.path
    }

    /// Template images take the menu bar's ink color, like macOS does.
    private static func draw(_ image: NSImage, in rect: NSRect, ink: NSColor) {
        guard image.isTemplate else {
            image.draw(in: rect)
            return
        }
        let tinted = NSImage(size: image.size, flipped: false) { r in
            image.draw(in: r)
            ink.setFill()
            r.fill(using: .sourceAtop)
            return true
        }
        tinted.draw(in: rect)
    }
}
#endif
