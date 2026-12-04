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
        ("resting", IconPose(mood: .resting, openness: 0.85, gaze: 1.8)),
        ("paused", IconPose(mood: .paused, openness: 0)),
    ]

    /// Writes the sheet to the app's temporary directory and returns its path.
    static func exportContactSheet(scale: CGFloat = 6) -> String {
        let cell = 18 * scale, pad = 3 * scale
        let backgrounds: [(NSColor, NSColor)] = [
            (NSColor(white: 0.93, alpha: 1), .black),  // light menu bar
            (NSColor(white: 0.16, alpha: 1), .white),  // dark menu bar
        ]
        let rows = IconStyle.allCases.count * backgrounds.count
        let width = Int(CGFloat(poses.count) * (cell + pad) + pad)
        let height = Int(CGFloat(rows) * (cell + pad) + pad)

        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

        var row = 0
        for style in IconStyle.allCases {
            for (bg, ink) in backgrounds {
                let y = CGFloat(height) - CGFloat(row + 1) * (cell + pad)
                bg.setFill()
                NSRect(x: 0, y: y - pad / 2, width: CGFloat(width), height: cell + pad).fill()
                for (col, (_, pose)) in poses.enumerated() {
                    let x = pad + CGFloat(col) * (cell + pad)
                    let image = IconRenderer.render(pose, style: style)
                    draw(image, in: NSRect(x: x, y: y, width: cell, height: cell), ink: ink)
                }
                row += 1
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
