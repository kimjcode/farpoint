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

    /// The README picture: the default eye's four states, in the order of the README
    /// table, on a light and a dark menu bar strip. No text, so one image serves every language.
    static func exportStates(scale: CGFloat = 4) -> String {
        let states: [IconPose] = [
            IconPose(mood: .watching),
            IconPose(mood: .due, gazeX: -2.8),  // caught mid-glance
            .restingStill,
            IconPose(mood: .paused, openness: 0),
        ]
        let cell = 18 * scale, gap = 10 * scale, inset = 7 * scale, between = 4 * scale
        let stripWidth = inset * 2 + CGFloat(states.count) * cell + CGFloat(states.count - 1) * gap
        let stripHeight = cell + 2 * 3 * scale
        let width = Int(stripWidth), height = Int(stripHeight * 2 + between)

        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let strips: [(NSColor, NSColor)] = [
            (NSColor(white: 0.93, alpha: 1), .black),  // light menu bar, on top
            (NSColor(white: 0.16, alpha: 1), .white),  // dark menu bar
        ]
        for (i, (bg, ink)) in strips.enumerated() {
            let y = CGFloat(height) - CGFloat(i + 1) * stripHeight - CGFloat(i) * between
            bg.setFill()
            NSBezierPath(roundedRect: NSRect(x: 0, y: y, width: stripWidth, height: stripHeight),
                         xRadius: 3 * scale, yRadius: 3 * scale).fill()
            for (col, pose) in states.enumerated() {
                let x = inset + CGFloat(col) * (cell + gap)
                draw(IconRenderer.render(pose, style: .lashes), in: NSRect(x: x, y: y + 3 * scale, width: cell, height: cell), ink: ink)
            }
        }
        NSGraphicsContext.restoreGraphicsState()

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("farpoint-states.png")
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
