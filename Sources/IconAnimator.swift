// IconAnimator — the slapstick part of the menu bar icon.
//
// Caps Lock on:  the badge crouches, leaps and turns into a screaming face with "!!" around it.
// Caps Lock off: it deflates like a let-go balloon, sighs, and shrinks back into the plain ⇪.
//
// Every frame is drawn in code on a fixed canvas, so the menu bar doesn't jitter.

import AppKit

@MainActor
final class IconAnimator: NSObject {
    static let canvas = NSSize(width: 34, height: 22)
    static let duration: TimeInterval = 1.1

    private var timer: Timer?
    private var started: TimeInterval = 0
    private var on = false
    private weak var button: NSStatusBarButton?
    private var completion: (() -> Void)?

    func play(on: Bool, in button: NSStatusBarButton, completion: @escaping () -> Void) {
        stop()
        self.on = on
        self.button = button
        self.completion = completion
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
        let progress = (ProcessInfo.processInfo.systemUptime - started) / Self.duration
        guard progress < 1 else {
            let done = completion
            stop()
            done?()
            return
        }
        button?.image = Self.frame(on: on, at: CGFloat(progress))
    }

    // MARK: Frames

    /// One frame of the animation; `p` runs from 0 to 1.
    static func frame(on: Bool, at p: CGFloat) -> NSImage {
        let img = NSImage(size: canvas, flipped: false) { _ in
            guard let cg = NSGraphicsContext.current?.cgContext else { return false }
            // A transparency layer lets us punch holes (eyes, mouth) without erasing the menu bar.
            cg.beginTransparencyLayer(auxiliaryInfo: nil)
            if on { drawShout(p, cg) } else { drawDeflate(p, cg) }
            cg.endTransparencyLayer()
            return true
        }
        img.isTemplate = !on // black-and-alpha frames follow the light/dark menu bar
        return img
    }

    private static func drawShout(_ p: CGFloat, _ cg: CGContext) {
        let mid = canvas.width / 2
        var width: CGFloat = 22, height: CGFloat = 18
        var x = mid, bottom: CGFloat = 2
        var tilt: CGFloat = 0

        if p < 0.14 { // crouch: "inhaaale…"
            let k = sin(p / 0.14 * .pi / 2)
            width = 22 + 8 * k
            height = 18 - 9 * k
            bottom = 2 - k
        } else if p < 0.28 { // leap and stretch
            let k = (p - 0.14) / 0.14
            width = 30 - 14 * k
            height = 9 + 12 * k
            bottom = 1
        } else if p < 0.86 { // AAAAA! shaking with rage
            let k = (p - 0.28) / 0.58
            let decay = 1 - k * 0.6
            width = 22 + 3 * sin(k * 38) * decay
            height = 19 - 2 * sin(k * 38) * decay
            x = mid + 1.8 * sin(k * 71) * decay
            tilt = 0.14 * sin(k * 53) * decay
            bottom = 1.5
        } else { // boing back to normal
            let k = (p - 0.86) / 0.14
            let bounce = sin(k * .pi * 2) * (1 - k)
            width = 22 + 5 * bounce
            height = 18 - 4 * bounce
        }

        cg.saveGState()
        cg.translateBy(x: x, y: bottom + height / 2)
        cg.rotate(by: tilt)
        let body = NSRect(x: -width / 2, y: -height / 2, width: width, height: height)
        NSColor.systemGreen.setFill()
        NSBezierPath(roundedRect: body, xRadius: 4, yRadius: 4).fill()

        if p >= 0.2 && p < 0.86 {
            drawScreamingFace(in: body)
        } else {
            drawArrow(in: body, color: .white)
        }
        cg.restoreGState()

        // "!" marks popping out on both sides, taking turns.
        if p >= 0.3 && p < 0.86 {
            let beat = Int((p - 0.3) / 0.09)
            drawBang(x: 2.5, bottom: beat % 2 == 0 ? 7 : 3)
            drawBang(x: canvas.width - 2.5, bottom: beat % 2 == 0 ? 3 : 7)
        }
    }

    private static func drawScreamingFace(in body: NSRect) {
        let w = body.width, h = body.height
        NSColor.white.setFill()
        // Squeezed-shut angry eyes: > <
        let eyes = NSBezierPath()
        eyes.lineWidth = 1.6
        eyes.lineCapStyle = .round
        eyes.lineJoinStyle = .round
        for side: CGFloat in [-1, 1] {
            let cx = side * w * 0.22, cy = h * 0.2
            eyes.move(to: NSPoint(x: cx + side * 2, y: cy + 2))
            eyes.line(to: NSPoint(x: cx - side * 1.5, y: cy))
            eyes.line(to: NSPoint(x: cx + side * 2, y: cy - 2))
        }
        NSColor.white.setStroke()
        eyes.stroke()
        // Huge open mouth with a tongue.
        let mouth = NSBezierPath(ovalIn: NSRect(x: -w * 0.23, y: -h * 0.43,
                                                width: w * 0.46, height: h * 0.46))
        NSColor.black.withAlphaComponent(0.85).setFill()
        mouth.fill()
        NSGraphicsContext.saveGraphicsState()
        mouth.addClip()
        NSColor.systemPink.setFill()
        NSBezierPath(ovalIn: NSRect(x: -w * 0.16, y: -h * 0.54,
                                    width: w * 0.32, height: h * 0.28)).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    private static func drawBang(x: CGFloat, bottom: CGFloat) {
        NSColor.systemGreen.setFill()
        NSBezierPath(roundedRect: NSRect(x: x - 1.25, y: bottom + 4, width: 2.5, height: 7),
                     xRadius: 1.25, yRadius: 1.25).fill()
        NSBezierPath(ovalIn: NSRect(x: x - 1.4, y: bottom, width: 2.8, height: 2.8)).fill()
    }

    private static func drawDeflate(_ p: CGFloat, _ cg: CGContext) {
        let mid = canvas.width / 2
        var width: CGFloat = 22, height: CGFloat = 18
        var x = mid, y = canvas.height / 2
        var tilt: CGFloat = 0

        if p < 0.55 { // pffffrrrt — zooming around like a released balloon
            let k = p / 0.55
            width = 22 - 9 * k
            height = 18 - 8 * k
            x = mid + sin(k * 19) * 9 * sin(k * .pi)
            y = 11 + sin(k * 27) * 4.5 * sin(k * .pi)
            tilt = sin(k * 23) * 0.8
        } else if p < 0.8 { // flops to the floor, flat and exhausted
            let k = min((p - 0.55) / 0.1, 1)
            width = 13 + 13 * k
            height = 10 - 3 * k
            y = 11 - 6.5 * k
        } else { // shrivels away
            let k = (p - 0.8) / 0.2
            width = 26 * (1 - k)
            height = 7 * (1 - k)
            y = 4.5 + 6.5 * k
        }

        if p < 0.82 {
            cg.saveGState()
            cg.translateBy(x: x, y: y)
            cg.rotate(by: tilt)
            let body = NSRect(x: -width / 2, y: -height / 2, width: width, height: height)
            NSColor.black.setFill()
            NSBezierPath(roundedRect: body, xRadius: height / 2.5, yRadius: height / 2.5).fill()
            cg.setBlendMode(.clear)
            drawDizzyFace(in: body, flat: p >= 0.55)
            cg.restoreGState()
        } else { // and the plain ⇪ pops up in its place
            let k = (p - 0.82) / 0.18
            let scale = k + 0.35 * sin(k * .pi)
            cg.saveGState()
            cg.translateBy(x: mid, y: canvas.height / 2)
            cg.scaleBy(x: scale, y: scale)
            drawArrow(in: NSRect(x: -11, y: -9, width: 22, height: 18), color: .black, weight: .regular)
            cg.restoreGState()
        }

        // A little "z" floating away from the exhausted puddle.
        if p >= 0.66 && p < 0.92 {
            let k = (p - 0.66) / 0.26
            let z = NSAttributedString(string: "z", attributes: [
                .font: NSFont.systemFont(ofSize: 8 + 2 * k, weight: .heavy),
                .foregroundColor: NSColor.black.withAlphaComponent(1 - k * 0.7),
            ])
            z.draw(at: NSPoint(x: 26 + 2 * k, y: 7 + 5 * k))
        }
    }

    private static func drawDizzyFace(in body: NSRect, flat: Bool) {
        let w = body.width, h = body.height
        let path = NSBezierPath()
        path.lineWidth = 1.3
        path.lineCapStyle = .round
        for side: CGFloat in [-1, 1] {
            let cx = side * w * 0.2, cy = h * 0.14
            if flat { // closed eyes
                path.move(to: NSPoint(x: cx - 2, y: cy))
                path.line(to: NSPoint(x: cx + 2, y: cy))
            } else { // x x
                path.move(to: NSPoint(x: cx - 1.6, y: cy - 1.6))
                path.line(to: NSPoint(x: cx + 1.6, y: cy + 1.6))
                path.move(to: NSPoint(x: cx - 1.6, y: cy + 1.6))
                path.line(to: NSPoint(x: cx + 1.6, y: cy - 1.6))
            }
        }
        path.stroke()
        NSBezierPath(ovalIn: NSRect(x: -1.6, y: -h * 0.34, width: 3.2, height: max(1.5, h * 0.2))).fill()
    }

    private static func drawArrow(in rect: NSRect, color: NSColor, weight: NSFont.Weight = .bold) {
        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: weight)
            .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
        guard let symbol = NSImage(systemSymbolName: "capslock", accessibilityDescription: nil)?
            .withSymbolConfiguration(config) else { return }
        // Squash and stretch together with the badge.
        let sx = rect.width / 22, sy = rect.height / 18
        let size = NSSize(width: symbol.size.width * sx, height: symbol.size.height * sy)
        symbol.draw(in: NSRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2,
                               width: size.width, height: size.height))
    }
}
