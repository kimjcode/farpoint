import AppKit
import FarpointCore

/// Candidate looks for the menu bar eye (T4). One will be chosen; the rest go.
enum IconStyle: String, CaseIterable, Sendable {
    case lashes, sleepyLid, animeEye, roundedSquare, solid, twoEyes
    case eyebrow, boldRing, catFace, catEye, mochi

    var title: String {
        switch self {
        case .lashes: L("style.lashes")
        case .sleepyLid: L("style.sleepyLid")
        case .animeEye: L("style.animeEye")
        case .roundedSquare: L("style.roundedSquare")
        case .solid: L("style.solid")
        case .twoEyes: L("style.twoEyes")
        case .eyebrow: L("style.eyebrow")
        case .boldRing: L("style.boldRing")
        case .catFace: L("style.catFace")
        case .catEye: L("style.catEye")
        case .mochi: L("style.mochi")
        }
    }
}

/// One drawable frame of the eye.
struct IconPose: Hashable, Sendable {
    enum Mood: Hashable, Sendable { case watching, due, resting, paused }
    var mood: Mood
    /// 1 = fully open, 0 = closed. Quantized so frames can be cached.
    var openness: Double = 1
    /// Pupil offset in points; resting looks up and to the right, into the distance.
    var gazeX: Double = 0
    var gazeY: Double = 0

    /// Maps the engine's icon to a pose at time `t` (seconds, any epoch).
    static func make(for icon: Presentation.Icon, at t: TimeInterval, reduceMotion: Bool) -> IconPose {
        switch icon {
        case .watching:
            return IconPose(mood: .watching)
        case .blinking:
            // Reduce Motion: a still, half-closed eye instead of blinking.
            return IconPose(mood: .due, openness: reduceMotion ? 0.5 : blinkOpenness(at: t))
        case .waiting:
            return IconPose(mood: .due)
        case .resting:
            return IconPose(mood: .resting, gazeX: reduceMotion ? 1.7 : gazeDrift(at: t), gazeY: 1.1)
        case .paused:
            return IconPose(mood: .paused, openness: 0)
        }
    }

    static func isAnimated(_ icon: Presentation.Icon, reduceMotion: Bool) -> Bool {
        !reduceMotion && (icon == .blinking || icon == .resting)
    }

    /// One slow blink (0.6 s) every 4 s. Shape change only, never a flash.
    private static func blinkOpenness(at t: TimeInterval) -> Double {
        let p = t.truncatingRemainder(dividingBy: 4)
        guard p < 0.6 else { return 1 }
        let open = 1 - sin(Double.pi * p / 0.6)
        return (open * 10).rounded() / 10
    }

    /// Pupil drifts gently, as if gazing at something far away.
    private static func gazeDrift(at t: TimeInterval) -> Double {
        let g = 1.7 + 0.6 * sin(2 * Double.pi * t / 6)
        return (g * 5).rounded() / 5
    }
}

/// Draws the eye in code: no image assets.
@MainActor
final class IconRenderer {
    var style: IconStyle = .lashes {
        didSet { cache.removeAll() }
    }

    private var cache: [IconPose: NSImage] = [:]

    func image(for pose: IconPose) -> NSImage {
        if let cached = cache[pose] { return cached }
        let image = Self.render(pose, style: style)
        cache[pose] = image
        return image
    }

    /// Soft amber for "a break is due": visible in light and dark menu bars.
    nonisolated static let dueColor = NSColor(srgbRed: 0.96, green: 0.62, blue: 0.22, alpha: 1)

    nonisolated static func render(_ pose: IconPose, style: IconStyle) -> NSImage {
        let colored = pose.mood == .due
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let ink = colored ? dueColor : .black
            ink.setStroke()
            ink.setFill()
            draw(style, Pose(pose))
            return true
        }
        // Template images follow the menu bar's light/dark appearance.
        image.isTemplate = !colored
        return image
    }
}

// MARK: - Drawing (18 × 18 pt canvas, origin bottom-left)

/// Pose values as CGFloat, for drawing.
private struct Pose {
    let open: CGFloat, gx: CGFloat, gy: CGFloat, due: Bool, paused: Bool
    init(_ p: IconPose) {
        open = p.openness
        gx = p.gazeX
        gy = p.gazeY
        due = p.mood == .due
        paused = p.mood == .paused
    }
    /// Below this the eye is drawn as a closed lid.
    var closed: Bool { open < 0.15 }
}

private func draw(_ style: IconStyle, _ p: Pose) {
    switch style {
    case .lashes: drawLashes(p)
    case .sleepyLid: drawSleepyLid(p)
    case .animeEye: drawAnimeEye(p)
    case .roundedSquare: drawRoundedSquare(p)
    case .solid: drawSolid(p)
    case .twoEyes: drawTwoEyes(p)
    case .eyebrow: drawEyebrow(p)
    case .boldRing: drawBoldRing(p)
    case .catFace: drawCatFace(p)
    case .catEye: drawCatEye(p)
    case .mochi: drawMochi(p)
    }
    if p.paused, style != .catFace, style != .mochi { z(13.3, 13.2) }
}

private func drawLashes(_ p: Pose) {
    let cx: CGFloat = 9, cy: CGFloat = 8
    if p.closed {
        lid(cx, cy, 5.8, 2.6, 1.4)
        for dx in [-3.2, 0, 3.2] as [CGFloat] {
            line(cx + dx, cy - 2.0 + abs(dx) * 0.25, cx + dx * 1.15, cy - 3.9 + abs(dx) * 0.25, 1.1)
        }
        return
    }
    squashed(cx, cy, p.open) {
        let e = oval(cx, cy, 5.8, 5.8)
        stroke(e, 1.4)
        pupil(clip: e, cx + p.gx, cy + p.gy, 2.9, highlight: 1.0)
        for a in [60, 90, 120] as [CGFloat] {
            let r = a * .pi / 180
            line(cx + cos(r) * 6.6, cy + sin(r) * 6.6, cx + cos(r) * 8.6, cy + sin(r) * 8.6, 1.2)
        }
    }
}

private func drawSleepyLid(_ p: Pose) {
    let cx: CGFloat = 9, cy: CGFloat = 9
    if p.closed { lid(cx, cy, 6.2, 2.8, 1.4); return }
    squashed(cx, cy, p.open) {
        let e = oval(cx, cy, 6.2, 6.2)
        stroke(e, 1.4)
        pupil(clip: e, cx + p.gx, cy - 0.8 + p.gy, 2.9, highlight: 1.0)
        NSGraphicsContext.saveGraphicsState()
        e.addClip()
        NSRect(x: 0, y: cy + 2.2, width: 18, height: 10).fill()  // heavy upper lid
        NSGraphicsContext.restoreGraphicsState()
    }
}

private func drawAnimeEye(_ p: Pose) {
    let cx: CGFloat = 9, cy: CGFloat = 9
    if p.closed { lid(cx, cy, 5.2, 2.8, 1.4); return }
    squashed(cx, cy, p.open) {
        let e = oval(cx, cy, 5.0, 6.8)
        stroke(e, 1.3)
        NSGraphicsContext.saveGraphicsState()
        e.addClip()
        let px = cx + p.gx * 0.8, py = cy - 0.6 + p.gy
        oval(px, py, 3.1, 4.4).fill()
        clear(oval(px + 0.9, py + 1.8, 1.2, 1.4))
        clear(oval(px - 1.1, py - 1.8, 0.6, 0.6))
        NSGraphicsContext.restoreGraphicsState()
    }
}

private func drawRoundedSquare(_ p: Pose) {
    let cx: CGFloat = 9, cy: CGFloat = 9
    if p.closed { lid(cx, cy, 6.2, 2.6, 1.4); return }
    squashed(cx, cy, p.open) {
        let e = NSBezierPath(roundedRect: NSRect(x: 2.4, y: 3.6, width: 13.2, height: 10.8), xRadius: 4.2, yRadius: 4.2)
        stroke(e, 1.4)
        pupil(clip: e, cx + p.gx, cy + p.gy, 2.8, highlight: 1.0)
    }
}

private func drawSolid(_ p: Pose) {
    let cx: CGFloat = 9, cy: CGFloat = 9
    if p.closed { lid(cx, cy, 6.3, 3.0, 2.0); return }
    squashed(cx, cy, p.open) {
        oval(cx, cy, 6.6, 6.6).fill()
        clear(oval(cx + p.gx, cy + p.gy, 3.2, 3.2))
        oval(cx + p.gx, cy + p.gy, 1.6, 1.6).fill()
    }
}

private func drawTwoEyes(_ p: Pose) {
    for cx in [5.0, 13.0] as [CGFloat] {
        let cy: CGFloat = 9
        if p.closed { lid(cx, cy, 2.9, 1.8, 1.3); continue }
        squashed(cx, cy, p.open) {
            let e = oval(cx, cy, 3.2, 4.6)
            stroke(e, 1.2)
            pupil(clip: e, cx + p.gx * 0.6, cy - 0.6 + p.gy, 1.9, highlight: 0.6)
        }
    }
}

private func drawEyebrow(_ p: Pose) {
    let cx: CGFloat = 9, cy: CGFloat = 7.6
    if p.closed {
        lid(cx, cy, 5.6, 2.6, 1.4)
    } else {
        squashed(cx, cy, p.open) {
            let e = oval(cx, cy, 5.5, 5.5)
            stroke(e, 1.4)
            pupil(clip: e, cx + p.gx, cy + p.gy, 2.7, highlight: 0.9)
        }
    }
    guard !p.paused else { return }
    let lift: CGFloat = p.due ? 1.2 : 0  // raised brow when it's time
    let b = NSBezierPath()
    b.move(to: NSPoint(x: 4.2, y: 14.6 + lift))
    b.curve(to: NSPoint(x: 13.8, y: 14.6 + lift),
            controlPoint1: NSPoint(x: 6.5, y: 16.6 + lift), controlPoint2: NSPoint(x: 11.5, y: 16.6 + lift))
    stroke(b, 1.3)
}

private func drawBoldRing(_ p: Pose) {
    let cx: CGFloat = 9, cy: CGFloat = 9
    if p.closed { lid(cx, cy, 6.0, 2.8, 2.0); return }
    squashed(cx, cy, p.open) {
        stroke(oval(cx, cy, 5.9, 5.9), 2.2)
        oval(cx + p.gx, cy + p.gy, 2.2, 2.2).fill()
    }
}

private func drawCatFace(_ p: Pose) {
    let h = NSBezierPath()
    h.move(to: NSPoint(x: 2.8, y: 10.5))
    h.line(to: NSPoint(x: 3.4, y: 16.4))
    h.line(to: NSPoint(x: 7.0, y: 13.6))
    h.curve(to: NSPoint(x: 11.0, y: 13.6), controlPoint1: NSPoint(x: 8.2, y: 14.1), controlPoint2: NSPoint(x: 9.8, y: 14.1))
    h.line(to: NSPoint(x: 14.6, y: 16.4))
    h.line(to: NSPoint(x: 15.2, y: 10.5))
    h.curve(to: NSPoint(x: 9, y: 2.2), controlPoint1: NSPoint(x: 16.0, y: 5.6), controlPoint2: NSPoint(x: 13.2, y: 2.2))
    h.curve(to: NSPoint(x: 2.8, y: 10.5), controlPoint1: NSPoint(x: 4.8, y: 2.2), controlPoint2: NSPoint(x: 2.0, y: 5.6))
    stroke(h, 1.2)
    dotEyes(p, xs: [6.3, 11.7], y: 8.5, rx: 1.35, ry: 1.55, lidHalfWidth: 1.6)
    let nose = NSBezierPath()
    nose.move(to: NSPoint(x: 8.2, y: 6.4))
    nose.line(to: NSPoint(x: 9.8, y: 6.4))
    nose.line(to: NSPoint(x: 9, y: 5.5))
    nose.close()
    nose.fill()
    if p.paused { z(7.7, 14.6, 2.6) }
}

private func drawCatEye(_ p: Pose) {
    let cx: CGFloat = 9, cy: CGFloat = 9
    if p.closed { lid(cx, cy, 7, 2.6, 1.4); return }
    squashed(cx, cy, p.open) {
        let e = NSBezierPath()
        e.move(to: NSPoint(x: 2, y: cy))
        e.curve(to: NSPoint(x: 16, y: cy), controlPoint1: NSPoint(x: 5.5, y: cy + 6.2), controlPoint2: NSPoint(x: 12.5, y: cy + 6.2))
        e.curve(to: NSPoint(x: 2, y: cy), controlPoint1: NSPoint(x: 12.5, y: cy - 6.2), controlPoint2: NSPoint(x: 5.5, y: cy - 6.2))
        e.close()
        stroke(e, 1.3)
        NSGraphicsContext.saveGraphicsState()
        e.addClip()
        oval(cx + p.gx, cy + p.gy * 0.5, 1.15, 4.2).fill()
        NSGraphicsContext.restoreGraphicsState()
    }
}

private func drawMochi(_ p: Pose) {
    let body = NSBezierPath(roundedRect: NSRect(x: 2.2, y: 3.0, width: 13.6, height: 11.2), xRadius: 5.6, yRadius: 5.2)
    stroke(body, 1.3)
    dotEyes(p, xs: [6.6, 11.4], y: 9.3, rx: 1.25, ry: 1.45, lidHalfWidth: 1.5)
    let mouth = NSBezierPath()
    mouth.move(to: NSPoint(x: 8.1, y: 6.4))
    mouth.curve(to: NSPoint(x: 9.9, y: 6.4), controlPoint1: NSPoint(x: 8.5, y: 5.5), controlPoint2: NSPoint(x: 9.5, y: 5.5))
    stroke(mouth, 1.0)
    if p.paused { z(14.4, 14.9, 2.6) }
}

// MARK: - Parts

/// Small solid eyes for the face characters.
private func dotEyes(_ p: Pose, xs: [CGFloat], y: CGFloat, rx: CGFloat, ry: CGFloat, lidHalfWidth: CGFloat) {
    for x in xs {
        if p.closed {
            lid(x, y + 0.1, lidHalfWidth, 1.0, 1.1)
        } else {
            squashed(x, y, p.open) { oval(x + p.gx * 0.5, y + p.gy * 0.6, rx, ry).fill() }
        }
    }
}

/// Draws `body` squeezed vertically around (cx, cy): the eye mid-blink.
private func squashed(_ cx: CGFloat, _ cy: CGFloat, _ open: CGFloat, _ body: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let t = NSAffineTransform()
    t.translateX(by: cx, yBy: cy)
    t.scaleX(by: 1, yBy: max(open, 0.15))
    t.translateX(by: -cx, yBy: -cy)
    t.concat()
    body()
    NSGraphicsContext.restoreGraphicsState()
}

private func oval(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> NSBezierPath {
    NSBezierPath(ovalIn: NSRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
}

private func stroke(_ path: NSBezierPath, _ width: CGFloat) {
    path.lineWidth = width
    path.lineCapStyle = .round
    path.lineJoinStyle = .round
    path.stroke()
}

private func line(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ width: CGFloat) {
    let path = NSBezierPath()
    path.move(to: NSPoint(x: x0, y: y0))
    path.line(to: NSPoint(x: x1, y: y1))
    stroke(path, width)
}

/// A relaxed closed eye: a soft downward curve.
private func lid(_ cx: CGFloat, _ cy: CGFloat, _ halfWidth: CGFloat, _ depth: CGFloat, _ width: CGFloat) {
    let path = NSBezierPath()
    path.move(to: NSPoint(x: cx - halfWidth, y: cy))
    path.curve(to: NSPoint(x: cx + halfWidth, y: cy),
               controlPoint1: NSPoint(x: cx - halfWidth * 0.45, y: cy - depth),
               controlPoint2: NSPoint(x: cx + halfWidth * 0.45, y: cy - depth))
    stroke(path, width)
}

/// Punches a transparent hole (highlights in template images).
private func clear(_ path: NSBezierPath) {
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current?.compositingOperation = .clear
    path.fill()
    NSGraphicsContext.restoreGraphicsState()
}

/// Pupil clipped by the eye outline, with a small highlight.
private func pupil(clip: NSBezierPath, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, highlight: CGFloat) {
    NSGraphicsContext.saveGraphicsState()
    clip.addClip()
    oval(x, y, r, r).fill()
    clear(oval(x + r * 0.38, y + r * 0.38, highlight, highlight))
    NSGraphicsContext.restoreGraphicsState()
}

/// A small "z" for sleeping.
private func z(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat = 3.4) {
    let path = NSBezierPath()
    path.move(to: NSPoint(x: x, y: y + size))
    path.line(to: NSPoint(x: x + size, y: y + size))
    path.line(to: NSPoint(x: x, y: y))
    path.line(to: NSPoint(x: x + size, y: y))
    stroke(path, 1.1)
}
