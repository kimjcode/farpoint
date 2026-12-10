#if DEBUG
import AppKit
import ImageIO
import UniformTypeIdentifiers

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

    /// The README animation: counting (one natural blink) → due (one slow blink, one glance)
    /// → a click → looking far (one full look around) → counting again. Real speeds, but
    /// the due and resting parts are cut short. Light menu bar on the left, dark on the right.
    static func exportGIF(style: IconStyle = .lashes, scale: CGFloat = 5, fps: Double = 12) -> String {
        enum Part { case counting, due, resting }
        let parts: [(Part, TimeInterval)] = [(.counting, 3), (.due, 9.75), (.resting, 6), (.counting, 1.5)]
        let total = parts.reduce(0) { $0 + $1.1 }

        func frame(at t: TimeInterval) -> (pose: IconPose, cursor: CGFloat?) {
            var start: TimeInterval = 0
            for (i, (part, length)) in parts.enumerated() {
                guard t < start + length || i == parts.count - 1 else { start += length; continue }
                let p = t - start
                switch part {
                case .counting:
                    // One quick natural blink (0.35 s) a second in, only in the first counting part.
                    let b = p - 1.2
                    let open = i == 0 && b >= 0 && b < 0.35 ? ((1 - sin(.pi * b / 0.35)) * 10).rounded() / 10 : 1
                    return (IconPose(mood: .watching, openness: open), nil)
                case .due:
                    // The pointer comes in for the last second; pressed for the final 0.25 s.
                    let cursor: CGFloat? = p < length - 1 ? nil : (p < length - 0.25 ? 1 : 0.85)
                    return (IconPose.make(for: .blinking, at: p, reduceMotion: false, blinkEvery: nil), cursor)
                case .resting:
                    return (IconPose.make(for: .resting, at: p, reduceMotion: false, blinkEvery: nil), nil)
                }
            }
            return (IconPose(mood: .watching), nil)
        }

        let cell = 18 * scale, margin = 9 * scale
        let side = cell + 2 * margin
        let width = Int(side * 2), height = Int(side)
        let strips: [(NSColor, NSColor)] = [(NSColor(white: 0.93, alpha: 1), .black), (NSColor(white: 0.16, alpha: 1), .white)]

        func render(_ f: (pose: IconPose, cursor: CGFloat?)) -> CGImage {
            let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                       bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                       colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            for (i, (bg, ink)) in strips.enumerated() {
                let x0 = CGFloat(i) * side
                bg.setFill()
                NSRect(x: x0, y: 0, width: side, height: side).fill()
                draw(IconRenderer.render(f.pose, style: style), in: NSRect(x: x0 + margin, y: margin, width: cell, height: cell), ink: ink)
                if let size = f.cursor { drawPointer(tip: NSPoint(x: x0 + margin + cell * 0.7, y: margin + cell * 0.32), size: size * scale) }
            }
            NSGraphicsContext.restoreGraphicsState()
            return rep.cgImage!
        }

        // Merge runs of identical frames into one longer frame.
        var frames: [(image: CGImage, delay: Double)] = []
        var last: (pose: IconPose, cursor: CGFloat?)?
        for n in 0..<Int(total * fps) {
            let f = frame(at: Double(n) / fps)
            if let last, last.pose == f.pose, last.cursor == f.cursor {
                frames[frames.count - 1].delay += 1 / fps
            } else {
                frames.append((render(f), 1 / fps))
            }
            last = f
        }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("farpoint-flow-\(style.rawValue).gif")
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frames.count, nil)!
        CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for f in frames {
            let props = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: f.delay,
                                                         kCGImagePropertyGIFUnclampedDelayTime: f.delay]]
            CGImageDestinationAddImage(dest, f.image, props as CFDictionary)
        }
        CGImageDestinationFinalize(dest)
        return url.path
    }

    /// A plain arrow pointer, black with a white edge, tip at `tip`; `size` points per unit.
    private static func drawPointer(tip: NSPoint, size: CGFloat) {
        let points: [(CGFloat, CGFloat)] = [(0, 0), (0, -16), (4, -12.2), (6.8, -18.6), (9.2, -17.6), (6.5, -11.4), (11.5, -11.4)]
        let path = NSBezierPath()
        for (i, (x, y)) in points.enumerated() {
            let p = NSPoint(x: tip.x + x * size / 4, y: tip.y + y * size / 4)
            i == 0 ? path.move(to: p) : path.line(to: p)
        }
        path.close()
        path.lineJoinStyle = .round
        path.lineWidth = size / 2.5
        NSColor.white.setStroke()
        path.stroke()
        NSColor.black.setFill()
        path.fill()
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
