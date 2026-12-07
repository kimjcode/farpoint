import AppKit
import FarpointCore

/// Looks for the menu bar eye, in menu order: eyes, then faces, then animals.
enum IconStyle: String, CaseIterable, Sendable {
    case lashes, twoEyes, eyebrow, catEye
    // Big eye with an animal hint (temporary candidates, while some are chosen).
    case eyeCat, eyeBunny, eyeBear, eyeDog, eyeOwl
    case catFace
    // Cat face candidates (temporary, while one is chosen).
    case catWhiskers, catEarsFilled, catChubby, catBlack, catSlit
    case mochi
    case owl, frog, puppy, puppyProfile, snail, eagle, pig

    /// Shown before the preview in the menu: 1, 2, 3… in menu order.
    var number: Int { Self.allCases.firstIndex(of: self)! + 1 }

    var title: String {
        switch self {
        case .lashes: L("style.lashes")
        case .twoEyes: L("style.twoEyes")
        case .eyebrow: L("style.eyebrow")
        case .eyeCat: L("style.eyeCat")
        case .eyeBunny: L("style.eyeBunny")
        case .eyeBear: L("style.eyeBear")
        case .eyeDog: L("style.eyeDog")
        case .eyeOwl: L("style.eyeOwl")
        case .catFace: L("style.catFace")
        case .catWhiskers: L("style.catWhiskers")
        case .catEarsFilled: L("style.catEarsFilled")
        case .catChubby: L("style.catChubby")
        case .catBlack: L("style.catBlack")
        case .catSlit: L("style.catSlit")
        case .catEye: L("style.catEye")
        case .mochi: L("style.mochi")
        case .owl: L("style.owl")
        case .frog: L("style.frog")
        case .puppy: L("style.puppy")
        case .snail: L("style.snail")
        case .eagle: L("style.eagle")
        case .puppyProfile: L("style.puppyProfile")
        case .pig: L("style.pig")
        }
    }
}

/// One drawable frame of the eye.
struct IconPose: Hashable, Sendable {
    enum Mood: Hashable, Sendable { case watching, due, resting, paused }
    var mood: Mood
    /// 1 = fully open, 0 = closed. Quantized so frames can be cached.
    var openness: Double = 1
    /// Pupil offset in points; resting looks up to the right, then up to the left.
    var gazeX: Double = 0
    var gazeY: Double = 0
    /// The far-off star the resting eye looks at: its side (1 right, -1 left) and size (0 hides it).
    var starSide: Double = 1
    var starSize: Double = 0

    /// Resting, held still: looking up to the right at the star.
    static let restingStill = IconPose(mood: .resting, gazeX: 2.8, gazeY: 1.9, starSize: 1)

    /// Maps the engine's icon to a pose at time `t` (seconds, any epoch).
    static func make(for icon: Presentation.Icon, at t: TimeInterval, reduceMotion: Bool) -> IconPose {
        switch icon {
        case .watching:
            return IconPose(mood: .watching, openness: reduceMotion ? 1 : naturalBlinkOpenness(at: t))
        case .blinking:
            // Reduce Motion: a still, half-closed eye instead of blinking.
            return IconPose(mood: .due, openness: reduceMotion ? 0.5 : blinkOpenness(at: t))
        case .waiting:
            return IconPose(mood: .due)
        case .resting:
            guard !reduceMotion else { return restingStill }
            let (side, out) = lookAround(at: t)
            return IconPose(mood: .resting, gazeX: step(2.8 * side * out), gazeY: step(0.6 + 1.3 * out),
                            starSide: side, starSize: (twinkle(at: t) * out * 10).rounded() / 10)
        case .paused:
            return IconPose(mood: .paused, openness: 0)
        }
    }

    static func isAnimated(_ icon: Presentation.Icon, at t: TimeInterval, reduceMotion: Bool) -> Bool {
        guard !reduceMotion else { return false }
        switch icon {
        case .blinking, .resting:
            return true
        case .watching:
            // Only around a natural blink. The 1 s tick checks this, so start
            // a little early; the blink itself is too short to wait for a tick.
            let p = t - naturalBlinkStart(at: t)
            return p > -1.5 && p < naturalBlinkLength + 0.2
        case .waiting, .paused:
            return false
        }
    }

    /// While counting, a quick natural blink every 30–60 s at uneven times, like a
    /// real eye. Short and plain, unlike the slow amber blink of a due break.
    private static let naturalBlinkLength: TimeInterval = 0.35

    /// When the blink in t's 45 s slot starts: 2–17 s into the slot, so blinks
    /// are 30–60 s apart. The same t always gives the same answer.
    private static func naturalBlinkStart(at t: TimeInterval) -> TimeInterval {
        let slot = (t / 45).rounded(.down)
        let noise = abs((sin(slot * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1))
        return slot * 45 + 2 + 15 * noise
    }

    private static func naturalBlinkOpenness(at t: TimeInterval) -> Double {
        let p = t - naturalBlinkStart(at: t)
        guard p >= 0, p < naturalBlinkLength else { return 1 }
        return ((1 - sin(Double.pi * p / naturalBlinkLength)) * 10).rounded() / 10
    }

    /// One slow blink (0.6 s) every 4 s. Shape change only, never a flash.
    private static func blinkOpenness(at t: TimeInterval) -> Double {
        let p = t.truncatingRemainder(dividingBy: 4)
        guard p < 0.6 else { return 1 }
        let open = 1 - sin(Double.pi * p / 0.6)
        return (open * 10).rounded() / 10
    }

    /// Center → up right → center → up left → center, 1.5 s each, eased: which side
    /// it looks to (1 right, -1 left) and how far out (0–1).
    private static func lookAround(at t: TimeInterval) -> (side: Double, out: Double) {
        let p = t.truncatingRemainder(dividingBy: 6)
        let leg = Int(p / 1.5)
        let k = (1 - cos(Double.pi * p.truncatingRemainder(dividingBy: 1.5) / 1.5)) / 2
        return (leg < 2 ? 1 : -1, leg % 2 == 0 ? k : 1 - k)
    }

    /// The star slowly grows and shrinks instead of flashing; full size whenever the eye
    /// arrives at a side (1.5 s, 4.5 s).
    private static func twinkle(at t: TimeInterval) -> Double {
        0.75 + 0.25 * cos(2 * Double.pi * (t - 1.5) / 1.5)
    }

    /// 0.2 pt steps, so frames can be cached.
    private static func step(_ v: Double) -> Double { (v * 5).rounded() / 5 }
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
    /// Calm teal for "looking far": apart from amber and from the system's accent blue.
    nonisolated static let restColor = NSColor(srgbRed: 0.16, green: 0.70, blue: 0.66, alpha: 1)

    nonisolated static func render(_ pose: IconPose, style: IconStyle) -> NSImage {
        let color: NSColor? = switch pose.mood {
        case .due: dueColor
        case .resting: restColor
        case .watching, .paused: nil
        }
        let colored = color != nil
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let ink = color ?? .black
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
    let starSide: CGFloat, starSize: CGFloat
    init(_ p: IconPose) {
        open = p.openness
        gx = p.gazeX
        gy = p.gazeY
        starSide = p.starSide
        starSize = p.starSize
        due = p.mood == .due
        paused = p.mood == .paused
    }
    /// Below this the eye is drawn as a closed lid.
    var closed: Bool { open < 0.15 }
}

private func draw(_ style: IconStyle, _ p: Pose) {
    switch style {
    case .lashes: drawLashes(p)
    case .twoEyes: drawTwoEyes(p)
    case .eyebrow: drawEyebrow(p)
    case .eyeCat: drawEyeCat(p)
    case .eyeBunny: drawEyeBunny(p)
    case .eyeBear: drawEyeBear(p)
    case .eyeDog: drawEyeDog(p)
    case .eyeOwl: drawEyeOwl(p)
    case .catFace: drawCatFace(p)
    case .catWhiskers: drawCatWhiskers(p, filledEars: false)
    case .catEarsFilled: drawCatWhiskers(p, filledEars: true)
    case .catChubby: drawCatChubby(p)
    case .catBlack: drawCatBlack(p)
    case .catSlit: drawCatSlit(p)
    case .catEye: drawCatEye(p)
    case .mochi: drawMochi(p)
    case .owl: drawOwl(p)
    case .frog: drawFrog(p)
    case .puppy: drawPuppy(p)
    case .snail: drawSnail(p)
    case .eagle: drawEagle(p)
    case .puppyProfile: drawPuppyProfile(p)
    case .pig: drawPig(p)
    }
    // Faces and animals place their own "z" where it fits.
    let ownZ: Set<IconStyle> = [.eyeCat, .eyeBunny, .eyeBear, .eyeDog, .eyeOwl, .catFace, .catWhiskers, .catEarsFilled, .catChubby, .catBlack, .catSlit, .mochi, .owl, .frog, .puppy, .snail, .eagle, .pig, .puppyProfile]
    if p.paused, !ownZ.contains(style) { z(13.3, 13.2) }
    if p.starSize > 0.05 {
        let spot = starSpot(style)
        star(9 + (spot.x - 9) * p.starSide, spot.y, spot.r * p.starSize)
    }
}

/// Where the star sits when the eye looks up to the right (mirrored for the left),
/// and its full radius: a top corner, unless ears, eyes or brows are there.
private func starSpot(_ style: IconStyle) -> (x: CGFloat, y: CGFloat, r: CGFloat) {
    switch style {
    case .catFace, .catWhiskers, .catEarsFilled, .catBlack, .catSlit, .pig: (10.6, 16.7, 1.4)  // between the ears
    case .snail: (9.8, 16.4, 1.4)     // between the eye stalks
    case .owl: (13.0, 16.4, 1.7)      // above the eye, clear of the brow tip
    case .frog: (16.5, 16.6, 1.5)
    case .eagle: (16.4, 16.6, 1.6)
    default: (16.4, 16.4, 1.7)
    }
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

private func drawTwoEyes(_ p: Pose) {
    for cx in [4.4, 13.6] as [CGFloat] {
        let cy: CGFloat = 9
        if p.closed { lid(cx, cy, 2.8, 1.8, 1.3); continue }
        squashed(cx, cy, p.open) {
            let e = oval(cx, cy, 3.1, 4.6)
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

// MARK: Animals

/// One big eye, like style 1, sized `r`: the subject of the "big eye" styles.
private func bigEye(_ p: Pose, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
    if p.closed {
        lid(cx, cy, r, r * 0.45, 1.4)
        return
    }
    squashed(cx, cy, p.open) {
        let e = oval(cx, cy, r, r)
        stroke(e, 1.4)
        pupil(clip: e, cx + p.gx * r / 5.8, cy + p.gy * r / 5.8, r * 0.5, highlight: r * 0.17)
    }
}

private func drawEyeCat(_ p: Pose) {
    for side in [-1, 1] as [CGFloat] {
        stroke(poly([(9 + side * 3.4, 11.6), (9 + side * 4.6, 16.4), (9 + side * 1.0, 12.9)]), 1.3)
    }
    bigEye(p, 9, 7.4, 5.6)
    if p.paused { z(14.4, 9.0, 2.6) }
}

private func drawEyeBunny(_ p: Pose) {
    for (x, a) in [(6.8, 12), (11.2, -12)] as [(CGFloat, CGFloat)] {
        stroke(rotated(oval(x, 14.2, 1.3, 3.0), x, 14.2, a), 1.2)
    }
    clear(oval(9, 6.8, 5.9, 5.9))
    bigEye(p, 9, 6.8, 5.2)
    if p.paused { z(14.4, 8.6, 2.6) }
}

private func drawEyeBear(_ p: Pose) {
    for x in [4.5, 13.5] as [CGFloat] { stroke(oval(x, 11.9, 2.0, 2.0), 1.2) }
    clear(oval(9, 7.4, 6.1, 6.1))
    bigEye(p, 9, 7.4, 5.4)
    if p.paused { z(7.7, 14.0, 2.6) }
}

private func drawEyeDog(_ p: Pose) {
    bigEye(p, 9, 7.6, 5.2)
    for (x, a) in [(3.4, -32), (14.6, 32)] as [(CGFloat, CGFloat)] {
        rotated(oval(x, 11.0, 1.7, 3.9), x, 11.0, a).fill()
    }
    if p.paused { z(7.7, 14.4, 2.6) }
}

private func drawEyeOwl(_ p: Pose) {
    stroke(poly([(2.8, 14.4), (9, 12.6), (15.2, 14.4)]), 1.4)
    bigEye(p, 9, 6.6, 4.9)
    if p.paused { z(13.4, 1.0, 2.8) }
}

/// The cat head of style 5: pointed ears, round cheeks.
private func catHead() -> NSBezierPath {
    let h = NSBezierPath()
    h.move(to: NSPoint(x: 2.8, y: 10.5))
    h.line(to: NSPoint(x: 3.4, y: 16.4))
    h.line(to: NSPoint(x: 7.0, y: 13.6))
    h.curve(to: NSPoint(x: 11.0, y: 13.6), controlPoint1: NSPoint(x: 8.2, y: 14.1), controlPoint2: NSPoint(x: 9.8, y: 14.1))
    h.line(to: NSPoint(x: 14.6, y: 16.4))
    h.line(to: NSPoint(x: 15.2, y: 10.5))
    h.curve(to: NSPoint(x: 9, y: 2.2), controlPoint1: NSPoint(x: 16.0, y: 5.6), controlPoint2: NSPoint(x: 13.2, y: 2.2))
    h.curve(to: NSPoint(x: 2.8, y: 10.5), controlPoint1: NSPoint(x: 4.8, y: 2.2), controlPoint2: NSPoint(x: 2.0, y: 5.6))
    h.close()
    return h
}

/// A small nose and a "ω" mouth under it.
private func catMouth(y: CGFloat) {
    let nose = poly([(8.2, y + 1.0), (9.8, y + 1.0), (9, y + 0.1)])
    nose.close()
    nose.fill()
    lid(8.3, y - 0.2, 0.75, 0.7, 1.0)
    lid(9.7, y - 0.2, 0.75, 0.7, 1.0)
}

/// Strokes `path` as transparent: lines inside a filled shape.
private func clearStroke(_ path: NSBezierPath, _ width: CGFloat) {
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current?.compositingOperation = .clear
    stroke(path, width)
    NSGraphicsContext.restoreGraphicsState()
}

private func drawCatWhiskers(_ p: Pose, filledEars: Bool) {
    let h = NSBezierPath()
    h.move(to: NSPoint(x: 3.6, y: 10.0))
    h.line(to: NSPoint(x: 4.2, y: 16.0))
    h.line(to: NSPoint(x: 7.4, y: 13.4))
    h.curve(to: NSPoint(x: 10.6, y: 13.4), controlPoint1: NSPoint(x: 8.4, y: 13.9), controlPoint2: NSPoint(x: 9.6, y: 13.9))
    h.line(to: NSPoint(x: 13.8, y: 16.0))
    h.line(to: NSPoint(x: 14.4, y: 10.0))
    h.curve(to: NSPoint(x: 9, y: 2.6), controlPoint1: NSPoint(x: 15.0, y: 5.4), controlPoint2: NSPoint(x: 12.6, y: 2.6))
    h.curve(to: NSPoint(x: 3.6, y: 10.0), controlPoint1: NSPoint(x: 5.4, y: 2.6), controlPoint2: NSPoint(x: 3.0, y: 5.4))
    h.close()
    stroke(h, 1.2)
    if filledEars {
        for ear in [[(3.8, 12.0), (4.2, 16.0), (7.4, 13.4)], [(14.2, 12.0), (13.8, 16.0), (10.6, 13.4)]] as [[(CGFloat, CGFloat)]] {
            let e = poly(ear)
            e.close()
            e.fill()
        }
    }
    dotEyes(p, xs: [6.6, 11.4], y: 8.8, rx: 1.2, ry: 1.4, lidHalfWidth: 1.4)
    catMouth(y: 6.0)
    for side in [-1, 1] as [CGFloat] {
        line(9 + side * 4.6, 6.4, 9 + side * 8.2, 7.2, 0.9)
        line(9 + side * 4.6, 5.4, 9 + side * 8.2, 4.8, 0.9)
    }
    if p.paused { z(7.7, 14.4, 2.6) }
}

private func drawCatChubby(_ p: Pose) {
    let body = CGPath(roundedRect: CGRect(x: 1.8, y: 2.4, width: 14.4, height: 10.2),
                      cornerWidth: 5.0, cornerHeight: 5.0, transform: nil)
    let ears = CGMutablePath()
    ears.addLines(between: [CGPoint(x: 3.0, y: 10.0), CGPoint(x: 3.8, y: 15.0), CGPoint(x: 7.4, y: 12.4)])
    ears.closeSubpath()
    ears.addLines(between: [CGPoint(x: 15.0, y: 10.0), CGPoint(x: 14.2, y: 15.0), CGPoint(x: 10.6, y: 12.4)])
    ears.closeSubpath()
    stroke(NSBezierPath(cgPath: body.union(ears)), 1.2)
    dotEyes(p, xs: [5.8, 12.2], y: 8.0, rx: 1.15, ry: 1.3, lidHalfWidth: 1.3)
    catMouth(y: 6.0)
    for side in [-1, 1] as [CGFloat] {
        line(9 + side * 3.4, 5.6, 9 + side * 5.6, 6.0, 0.8)
        line(9 + side * 3.4, 4.8, 9 + side * 5.6, 4.4, 0.8)
    }
    if p.paused { z(7.7, 13.4, 2.6) }
}

private func drawCatBlack(_ p: Pose) {
    catHead().fill()
    for x in [6.2, 11.8] as [CGFloat] {
        if p.closed { clearStroke(lidPath(x, 8.8, 1.5, 0.9), 1.0); continue }
        squashed(x, 8.6, p.open) {
            let eye = oval(x, 8.6, 1.8, 1.9)
            clear(eye)
            NSGraphicsContext.saveGraphicsState()
            eye.addClip()
            oval(x + p.gx * 0.4, 8.6 + p.gy * 0.35, 0.45, 1.5).fill()
            NSGraphicsContext.restoreGraphicsState()
        }
    }
    let nose = poly([(8.3, 6.2), (9.7, 6.2), (9, 5.4)])
    nose.close()
    clear(nose)
    if p.paused { z(7.7, 14.6, 2.6) }
}

private func drawCatSlit(_ p: Pose) {
    stroke(catHead(), 1.2)
    for x in [6.1, 11.9] as [CGFloat] {
        if p.closed { lid(x, 8.7, 1.8, 1.0, 1.1); continue }
        squashed(x, 8.6, p.open) {
            let eye = NSBezierPath()
            eye.move(to: NSPoint(x: x - 2.0, y: 8.6))
            eye.curve(to: NSPoint(x: x + 2.0, y: 8.6), controlPoint1: NSPoint(x: x - 1.0, y: 10.6), controlPoint2: NSPoint(x: x + 1.0, y: 10.6))
            eye.curve(to: NSPoint(x: x - 2.0, y: 8.6), controlPoint1: NSPoint(x: x + 1.0, y: 6.6), controlPoint2: NSPoint(x: x - 1.0, y: 6.6))
            eye.close()
            stroke(eye, 1.0)
            NSGraphicsContext.saveGraphicsState()
            eye.addClip()
            oval(x + p.gx * 0.4, 8.6 + p.gy * 0.4, 0.45, 1.4).fill()
            NSGraphicsContext.restoreGraphicsState()
        }
    }
    let nose = poly([(8.4, 5.9), (9.6, 5.9), (9, 5.1)])
    nose.close()
    nose.fill()
    if p.paused { z(7.7, 14.6, 2.6) }
}

/// The downward curve `lid` draws, as a path.
private func lidPath(_ cx: CGFloat, _ cy: CGFloat, _ halfWidth: CGFloat, _ depth: CGFloat) -> NSBezierPath {
    let path = NSBezierPath()
    path.move(to: NSPoint(x: cx - halfWidth, y: cy))
    path.curve(to: NSPoint(x: cx + halfWidth, y: cy),
               controlPoint1: NSPoint(x: cx - halfWidth * 0.45, y: cy - depth),
               controlPoint2: NSPoint(x: cx + halfWidth * 0.45, y: cy - depth))
    return path
}

private func drawOwl(_ p: Pose) {
    for x in [5.2, 12.8] as [CGFloat] {
        if p.closed { lid(x, 8.2, 3.1, 1.6, 1.3); continue }
        squashed(x, 8.2, p.open) {
            let e = oval(x, 8.2, 3.6, 3.6)
            stroke(e, 1.3)
            pupil(clip: e, x + p.gx * 0.8, 8.2 + p.gy * 0.8, 1.9, highlight: 0.7)
        }
    }
    stroke(poly([(1.8, 15.4), (4.6, 12.9), (9, 13.6), (13.4, 12.9), (16.2, 15.4)]), 1.2)
    let beak = poly([(8.0, 5.0), (9, 3.2), (10.0, 5.0)])
    beak.close()
    beak.fill()
    if p.paused { z(13.6, 1.0, 3.0) }
}

private func drawFrog(_ p: Pose) {
    for x in [5.0, 13.0] as [CGFloat] {
        let e = oval(x, 11.8, 3.3, 3.3)
        stroke(e, 1.3)
        if p.closed {
            lid(x, 11.9, 2.2, 1.2, 1.2)
        } else {
            squashed(x, 11.8, p.open) { pupil(clip: e, x + p.gx * 0.7, 11.8 + p.gy * 0.7, 1.7, highlight: 0.6) }
        }
    }
    let head = NSBezierPath()
    head.move(to: NSPoint(x: 1.8, y: 10.6))
    head.curve(to: NSPoint(x: 9, y: 2.6), controlPoint1: NSPoint(x: 1.2, y: 4.8), controlPoint2: NSPoint(x: 4.6, y: 2.6))
    head.curve(to: NSPoint(x: 16.2, y: 10.6), controlPoint1: NSPoint(x: 13.4, y: 2.6), controlPoint2: NSPoint(x: 16.8, y: 4.8))
    stroke(head, 1.3)
    lid(9, 6.6, 3.4, 1.5, 1.1)  // smile
    if p.paused { z(7.6, 14.4, 2.8) }
}

private func drawPuppy(_ p: Pose) {
    stroke(oval(9, 8, 6, 6.2), 1.3)
    rotated(oval(3.0, 9.4, 1.9, 3.8), 3.0, 9.4, -18).fill()
    rotated(oval(15.0, 9.4, 1.9, 3.8), 15.0, 9.4, 18).fill()
    for x in [6.7, 11.3] as [CGFloat] {
        if p.closed { lid(x, 9.4, 1.5, 0.9, 1.2); continue }
        squashed(x, 9.2, p.open) { ball(x + p.gx * 0.4, 9.2 + p.gy * 0.4, 1.35, highlight: 0.45) }
    }
    oval(9, 6.3, 1.5, 1.0).fill()
    lid(8.2, 4.9, 0.8, 0.7, 1.0)
    lid(9.8, 4.9, 0.8, 0.7, 1.0)
    if p.paused { z(13.4, 13.8, 3.0) }
}

/// Eyes on stalks: they stretch out to look far, and pull in to blink.
private func drawSnail(_ p: Pose) {
    stroke(oval(9, 3.6, 5.6, 2.8), 1.3)
    lid(9, 3.8, 1.8, 0.9, 1.0)  // smile
    let lookingFar = p.gy > 0
    let reach: CGFloat = p.closed ? -2.4 : (lookingFar ? 1.6 : 0)
    for (x0, x1) in [(6.6, 5.0), (11.4, 13.0)] as [(CGFloat, CGFloat)] {
        let top = 11.4 + reach
        line(x0, 6.2, x1, top, 1.2)
        if p.closed { lid(x1, top + 0.6, 1.6, 0.9, 1.2); continue }
        squashed(x1, top + 1.4, p.open) { ball(x1 + p.gx * 0.25, top + 1.4, 2.0, highlight: 0.65) }
    }
    if p.paused { z(13.8, 12.6, 3.0) }
}

private func drawEagle(_ p: Pose) {
    let cx: CGFloat = 8, cy: CGFloat = 8
    if p.closed {
        lid(cx, cy, 3.8, 1.8, 1.3)
    } else {
        squashed(cx, cy, p.open) {
            let e = oval(cx, cy, 4.4, 4.4)
            stroke(e, 1.3)
            pupil(clip: e, cx + 0.4 + p.gx * 0.7, cy + p.gy * 0.7, 2.3, highlight: 0.75)
        }
    }
    line(2.8, 14.0, 12.8, 12.6, 1.8)  // brow
    let beak = poly([(13.4, 10.0), (16.2, 9.2), (17.0, 6.4), (15.4, 7.2), (13.4, 6.8)])
    beak.close()
    beak.fill()
    if p.paused { z(1.4, 1.2, 3.0) }
}

/// Round eyes with a highlight that follow the gaze a little.
private func dogEyes(_ p: Pose, xs: [CGFloat], y: CGFloat, r: CGFloat, follow: CGFloat = 0.3) {
    for x in xs {
        if p.closed { lid(x, y + 0.2, r + 0.3, 0.9, 1.2); continue }
        squashed(x, y, p.open) { ball(x + p.gx * follow, y + p.gy * follow, r, highlight: r * 0.36) }
    }
}

/// A dog seen from the side, facing right: round skull, a step down to a long
/// muzzle, a big nose and a floppy ear.
private func drawPuppyProfile(_ p: Pose) {
    let skull = CGPath(ellipseIn: CGRect(x: 2.4, y: 5.2, width: 9.6, height: 9.4), transform: nil)
    let muzzle = CGPath(roundedRect: CGRect(x: 8.6, y: 4.8, width: 7.8, height: 4.2),
                        cornerWidth: 2.0, cornerHeight: 2.0, transform: nil)
    stroke(NSBezierPath(cgPath: skull.union(muzzle)), 1.3)
    oval(16.0, 8.5, 1.4, 1.15).fill()  // nose
    let mouth = NSBezierPath()
    mouth.move(to: NSPoint(x: 15.6, y: 6.6))
    mouth.curve(to: NSPoint(x: 11.8, y: 6.9), controlPoint1: NSPoint(x: 14.4, y: 5.9), controlPoint2: NSPoint(x: 12.8, y: 6.0))
    stroke(mouth, 1.0)
    rotated(oval(5.2, 10.0, 1.8, 3.8), 5.2, 10.0, 22).fill()  // ear, hanging from the top of the head
    dogEyes(p, xs: [9.4], y: 11.2, r: 1.45, follow: 0.4)
    if p.paused { z(12.4, 13.6, 3.0) }
}

private func drawPig(_ p: Pose) {
    for ear in [[(3.4, 12.0), (2.8, 16.4), (7.2, 13.8)], [(14.6, 12.0), (15.2, 16.4), (10.8, 13.8)]] as [[(CGFloat, CGFloat)]] {
        let e = poly(ear)
        e.close()
        stroke(e, 1.2)
    }
    clear(oval(9, 8.0, 6.6, 5.8))
    stroke(oval(9, 8.0, 6.6, 5.8), 1.3)
    dotEyes(p, xs: [5.9, 12.1], y: 9.8, rx: 1.0, ry: 1.1, lidHalfWidth: 1.2)
    stroke(oval(9, 5.6, 3.3, 2.3), 1.2)  // snout
    for x in [7.9, 10.1] as [CGFloat] { oval(x, 5.6, 0.55, 0.85).fill() }
    if p.paused { z(7.7, 14.6, 2.6) }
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

/// A solid round eye with a highlight, not clipped by an outline.
private func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, highlight: CGFloat) {
    oval(x, y, r, r).fill()
    clear(oval(x + r * 0.38, y + r * 0.38, highlight, highlight))
}

private func poly(_ points: [(CGFloat, CGFloat)]) -> NSBezierPath {
    let path = NSBezierPath()
    path.move(to: NSPoint(x: points[0].0, y: points[0].1))
    for point in points.dropFirst() { path.line(to: NSPoint(x: point.0, y: point.1)) }
    return path
}

/// A copy of `path` turned by `degrees` around (cx, cy).
private func rotated(_ path: NSBezierPath, _ cx: CGFloat, _ cy: CGFloat, _ degrees: CGFloat) -> NSBezierPath {
    var t = AffineTransform(translationByX: cx, byY: cy)
    t.rotate(byDegrees: degrees)
    t.translate(x: -cx, y: -cy)
    let copy = path.copy() as! NSBezierPath
    copy.transform(using: t)
    return copy
}

/// A small four-point star, far away for the resting eye to look at. A clear gap
/// around it keeps it apart from the face it overlaps.
private func star(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
    let path = NSBezierPath()
    for i in 0..<8 {
        let a = CGFloat(i) * .pi / 4 + .pi / 2
        let d = i % 2 == 0 ? r : r * 0.32
        let point = NSPoint(x: cx + cos(a) * d, y: cy + sin(a) * d)
        i == 0 ? path.move(to: point) : path.line(to: point)
    }
    path.close()
    let gap = path.copy() as! NSBezierPath
    gap.lineWidth = 1.4
    gap.lineJoinStyle = .round
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current?.compositingOperation = .clear
    gap.stroke()
    gap.fill()
    NSGraphicsContext.restoreGraphicsState()
    path.fill()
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
