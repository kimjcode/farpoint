import AppKit
import FarpointCore

/// Candidate looks for the menu bar eye (T4). One will be chosen.
enum IconStyle: String, CaseIterable, Sendable {
    case line      // A: thin almond eye
    case round     // B: big round eye with a highlight
    case horizon   // C: eye above a horizon with a far mountain

    var title: String {
        switch self {
        case .line: "A 線條"
        case .round: "B 圓圓"
        case .horizon: "C 遠山"
        }
    }
}

/// One drawable frame of the eye.
struct IconPose: Hashable, Sendable {
    enum Mood: Hashable, Sendable { case watching, due, resting, paused }
    var mood: Mood
    /// 1 = fully open, 0 = closed. Quantized so frames can be cached.
    var openness: Double = 1
    /// Horizontal pupil offset in points.
    var gaze: Double = 0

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
            return IconPose(mood: .resting, openness: 0.85, gaze: reduceMotion ? 1.8 : gazeDrift(at: t))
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

    /// Pupil drifts gently, as if gazing at the horizon.
    private static func gazeDrift(at t: TimeInterval) -> Double {
        let g = 1.8 + 0.7 * sin(2 * Double.pi * t / 6)
        return (g * 5).rounded() / 5
    }
}

/// Draws the eye in code: no image assets.
@MainActor
final class IconRenderer {
    var style: IconStyle = .line {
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
            (colored ? dueColor : .black).setStroke()
            (colored ? dueColor : .black).setFill()
            switch style {
            case .line: drawLine(pose)
            case .round: drawRound(pose)
            case .horizon: drawHorizon(pose)
            }
            return true
        }
        // Template images follow the menu bar's light/dark appearance.
        image.isTemplate = !colored
        return image
    }

    // MARK: Styles

    private nonisolated static func drawLine(_ pose: IconPose) {
        let center = NSPoint(x: 9, y: pose.mood == .resting ? 10 : 9)
        drawAlmondEye(pose, center: center, halfWidth: 7, height: 5, pupil: 2.7, lineWidth: 1.3)
        if pose.mood == .resting { drawHorizonLine(y: 2, from: 3.5, to: 14.5) }
        if pose.mood == .paused { drawZ() }
    }

    private nonisolated static func drawRound(_ pose: IconPose) {
        let radius = 6.3
        let center = NSPoint(x: 9, y: pose.mood == .resting ? 9.8 : 9)
        if pose.openness < 0.15 {
            drawClosedLid(center: center, halfWidth: 6, depth: 2.8, lineWidth: 1.4)
        } else {
            let h = radius * pose.openness
            let eye = NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - h,
                                                  width: radius * 2, height: h * 2))
            eye.lineWidth = 1.4
            eye.stroke()
            drawPupil(in: eye, at: NSPoint(x: center.x + pose.gaze, y: center.y), radius: 3.2, highlight: 1.1)
        }
        if pose.mood == .resting { drawHorizonLine(y: 1.4, from: 4, to: 14) }
        if pose.mood == .paused { drawZ() }
    }

    private nonisolated static func drawHorizon(_ pose: IconPose) {
        drawAlmondEye(pose, center: NSPoint(x: 9, y: 11.5), halfWidth: 6.5, height: 4.3, pupil: 2.3, lineWidth: 1.2)
        // Horizon with a small far-away mountain: the "far point".
        let ground = NSBezierPath()
        ground.move(to: NSPoint(x: 1.5, y: 2.6))
        ground.line(to: NSPoint(x: 10.5, y: 2.6))
        ground.line(to: NSPoint(x: 13, y: 5.2))
        ground.line(to: NSPoint(x: 15.5, y: 2.6))
        ground.line(to: NSPoint(x: 16.5, y: 2.6))
        ground.lineWidth = 1.1
        ground.lineJoinStyle = .round
        ground.lineCapStyle = .round
        ground.stroke()
        if pose.mood == .resting {
            // A small sun on the horizon while looking far away.
            NSBezierPath(ovalIn: NSRect(x: 4.2, y: 3.6, width: 2.6, height: 2.6)).fill()
        }
        if pose.mood == .paused { drawZ() }
    }

    // MARK: Parts

    private nonisolated static func drawAlmondEye(_ pose: IconPose, center c: NSPoint, halfWidth w: Double,
                                                  height: Double, pupil: Double, lineWidth: Double) {
        if pose.openness < 0.15 {
            drawClosedLid(center: c, halfWidth: w, depth: 2.5, lineWidth: lineWidth)
            return
        }
        let h = height * pose.openness
        let eye = NSBezierPath()
        eye.move(to: NSPoint(x: c.x - w, y: c.y))
        eye.curve(to: NSPoint(x: c.x + w, y: c.y),
                  controlPoint1: NSPoint(x: c.x - w * 0.5, y: c.y + h),
                  controlPoint2: NSPoint(x: c.x + w * 0.5, y: c.y + h))
        eye.curve(to: NSPoint(x: c.x - w, y: c.y),
                  controlPoint1: NSPoint(x: c.x + w * 0.5, y: c.y - h * 0.9),
                  controlPoint2: NSPoint(x: c.x - w * 0.5, y: c.y - h * 0.9))
        eye.close()
        eye.lineWidth = lineWidth
        eye.lineJoinStyle = .round
        eye.stroke()
        drawPupil(in: eye, at: NSPoint(x: c.x + pose.gaze, y: c.y), radius: pupil, highlight: pupil * 0.35)
    }

    /// A relaxed closed eye: a soft downward curve.
    private nonisolated static func drawClosedLid(center c: NSPoint, halfWidth w: Double, depth: Double, lineWidth: Double) {
        let lid = NSBezierPath()
        lid.move(to: NSPoint(x: c.x - w, y: c.y))
        lid.curve(to: NSPoint(x: c.x + w, y: c.y),
                  controlPoint1: NSPoint(x: c.x - w * 0.45, y: c.y - depth),
                  controlPoint2: NSPoint(x: c.x + w * 0.45, y: c.y - depth))
        lid.lineWidth = lineWidth
        lid.lineCapStyle = .round
        lid.stroke()
    }

    /// Pupil clipped by the eyelids, with a small punched-out highlight.
    private nonisolated static func drawPupil(in eye: NSBezierPath, at p: NSPoint, radius r: Double, highlight: Double) {
        NSGraphicsContext.saveGraphicsState()
        eye.addClip()
        NSBezierPath(ovalIn: NSRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)).fill()
        NSGraphicsContext.current?.compositingOperation = .clear
        let hx = p.x + r * 0.35, hy = p.y + r * 0.35
        NSBezierPath(ovalIn: NSRect(x: hx - highlight, y: hy - highlight,
                                    width: highlight * 2, height: highlight * 2)).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    private nonisolated static func drawHorizonLine(y: Double, from x0: Double, to x1: Double) {
        let line = NSBezierPath()
        line.move(to: NSPoint(x: x0, y: y))
        line.line(to: NSPoint(x: x1, y: y))
        line.lineWidth = 1.1
        line.lineCapStyle = .round
        line.stroke()
    }

    /// A small "z" for sleeping.
    private nonisolated static func drawZ() {
        let z = NSBezierPath()
        z.move(to: NSPoint(x: 12.8, y: 16.6))
        z.line(to: NSPoint(x: 16.4, y: 16.6))
        z.line(to: NSPoint(x: 12.8, y: 13.2))
        z.line(to: NSPoint(x: 16.4, y: 13.2))
        z.lineWidth = 1.1
        z.lineJoinStyle = .round
        z.lineCapStyle = .round
        z.stroke()
    }
}
