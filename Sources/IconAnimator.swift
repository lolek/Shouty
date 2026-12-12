// IconAnimator — a short, geometric transition for the menu bar icon.
//
// Caps Lock on:  a green dot opens into a line, the badge fills upward behind a bright scan line
//                and a light sweep glints across it.
// Caps Lock off: the reverse; the badge drains down to a line, the line closes to a dot,
//                and the plain ⇪ outline rises back into place.
//
// Every frame, the resting icons included, uses the same canvas, so the menu bar never shifts.

import AppKit

@MainActor
final class IconAnimator: NSObject {
    static let canvas = NSSize(width: 24, height: 18)

    private var timer: Timer?
    private var started: TimeInterval = 0
    private var duration: TimeInterval = 0
    private var on = false
    private weak var button: NSStatusBarButton?
    private var completion: (() -> Void)?

    static func duration(on: Bool) -> TimeInterval { on ? 0.85 : 0.6 }

    func play(on: Bool, in button: NSStatusBarButton, completion: @escaping () -> Void) {
        stop()
        self.on = on
        self.button = button
        self.completion = completion
        duration = Self.duration(on: on)
        started = ProcessInfo.processInfo.systemUptime

        let t = Timer(timeInterval: 1.0 / 60, target: self, selector: #selector(tick),
                      userInfo: nil, repeats: true)
        RunLoop.main.add(t, forMode: .common) // keeps going while the menu is open
        timer = t
        tick()
    }

    /// Cancels a running animation without calling its completion.
    func stop() {
        timer?.invalidate()
        timer = nil
        completion = nil
    }

    @objc private func tick() {
        let progress = (ProcessInfo.processInfo.systemUptime - started) / duration
        guard progress < 1 else {
            let done = completion
            stop()
            done?()
            return
        }
        button?.image = Self.frame(on: on, at: CGFloat(progress))
    }

    // MARK: Resting icons

    /// The icon shown when no animation runs.
    static func restingImage(on: Bool) -> NSImage {
        frame(on: on, at: 1)
    }

    // MARK: Frames

    private static let badge = NSRect(origin: .zero, size: canvas)
    private static let radius: CGFloat = 4

    /// One frame of the animation; `p` runs from 0 to 1, and 1 is the resting icon.
    static func frame(on: Bool, at p: CGFloat) -> NSImage {
        let p = min(max(p, 0), 1)
        // The off animation shows only the outline arrow at the end: a template image
        // follows the light or dark menu bar. Frames with green are drawn in colour.
        let template = on ? p < onArrowEnd : p >= offArrowStart
        let img = NSImage(size: canvas, flipped: false) { _ in
            if on { drawOn(p) } else { drawOff(p) }
            return true
        }
        img.isTemplate = template
        img.accessibilityDescription = on ? "Caps Lock on" : "Caps Lock off"
        return img
    }

    private static let onArrowEnd: CGFloat = 0.14

    // Caps Lock on: outline arrow sinks away → dot → line → rising fill → glint.
    private static func drawOn(_ p: CGFloat) {
        if p < onArrowEnd {
            let k = easeIn(seg(p, 0, onArrowEnd))
            drawOutlineArrow(alpha: 1 - k, offset: -4 * k)
            return
        }
        let p = seg(p, onArrowEnd, 1)
        let open = ease(seg(p, 0, 0.22))      // dot opens into a line
        let rise = easeInOut(seg(p, 0.18, 0.62)) // fill rises
        let glint = seg(p, 0.6, 0.95)          // light sweep

        let width = 3 + (badge.width - 3) * open
        let lineHeight: CGFloat = 3
        let height = lineHeight + (badge.height - lineHeight) * rise
        drawFill(width: width, height: height)

        if glint > 0 && glint < 1 {
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(roundedRect: badge, xRadius: radius, yRadius: radius).addClip()
            let x = -10 + (badge.width + 20) * easeInOut(glint)
            let band = NSBezierPath()
            band.move(to: NSPoint(x: x - 3, y: 0))
            band.line(to: NSPoint(x: x + 3, y: 0))
            band.line(to: NSPoint(x: x + 9, y: badge.height))
            band.line(to: NSPoint(x: x + 3, y: badge.height))
            band.close()
            NSColor.white.withAlphaComponent(0.45 * sin(glint * .pi)).setFill()
            band.fill()
            NSGraphicsContext.restoreGraphicsState()
        }
    }

    private static let offArrowStart: CGFloat = 0.55

    // Caps Lock off: fill drains → line closes to a dot → outline arrow rises in.
    private static func drawOff(_ p: CGFloat) {
        if p < offArrowStart {
            let drain = easeInOut(seg(p, 0, 0.38))
            let close = easeIn(seg(p, 0.34, offArrowStart))
            let lineHeight: CGFloat = 3
            let height = badge.height - (badge.height - lineHeight) * drain
            let width = badge.width - (badge.width - 3) * close
            drawFill(width: width, height: height)
        } else {
            let k = ease(seg(p, offArrowStart, 1))
            drawOutlineArrow(alpha: k, offset: -4 * (1 - k))
        }
    }

    /// The green badge, bottom-anchored and centred, `height` tall, with the white arrow cut in.
    private static func drawFill(width: CGFloat, height: CGFloat) {
        // The arrow and the scan line only show once the badge is tall enough to hold them.
        let arrowAlpha = seg(height, 7, 15)
        let scan = height > 5 && height < badge.height - 0.5
        let rect = NSRect(x: (badge.width - width) / 2, y: 0, width: width, height: height)
        let r = min(radius, width / 2, height / 2)
        NSGraphicsContext.saveGraphicsState()
        let shape = NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r)
        shape.addClip()
        NSColor.systemGreen.setFill()
        rect.fill()
        if arrowAlpha > 0 { drawSymbol(color: .white, weight: .bold, alpha: arrowAlpha) }
        if scan { // a bright edge on the moving top of the fill
            NSColor.white.withAlphaComponent(0.7).setFill()
            NSRect(x: rect.minX, y: rect.maxY - 1, width: rect.width, height: 1).fill()
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    private static func drawOutlineArrow(alpha: CGFloat, offset: CGFloat) {
        NSGraphicsContext.saveGraphicsState()
        let t = NSAffineTransform()
        t.translateX(by: 0, yBy: offset)
        t.concat()
        drawSymbol(color: .black, weight: .regular, alpha: alpha)
        NSGraphicsContext.restoreGraphicsState()
    }

    /// The ⇪ symbol, centred on the canvas, exactly as the system draws it in the menu bar.
    private static func drawSymbol(color: NSColor, weight: NSFont.Weight, alpha: CGFloat) {
        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: weight)
            .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
        guard let symbol = NSImage(systemSymbolName: "capslock", accessibilityDescription: nil)?
            .withSymbolConfiguration(config) else { return }
        let s = symbol.size
        symbol.draw(in: NSRect(x: (badge.width - s.width) / 2, y: (badge.height - s.height) / 2,
                               width: s.width, height: s.height),
                    from: .zero, operation: .sourceOver, fraction: alpha)
    }

    // MARK: Timing

    /// Progress of a sub-step running from `a` to `b`, clamped to 0…1.
    private static func seg(_ p: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat {
        min(max((p - a) / (b - a), 0), 1)
    }
    private static func ease(_ x: CGFloat) -> CGFloat { 1 - pow(1 - x, 3) }
    private static func easeIn(_ x: CGFloat) -> CGFloat { x * x * x }
    private static func easeInOut(_ x: CGFloat) -> CGFloat {
        x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
    }
}
