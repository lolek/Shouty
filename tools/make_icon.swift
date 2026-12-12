// Generates Resources/AppIcon.png (1024 px) and Resources/AppIcon.icns.
// Run: swift tools/make_icon.swift   (from the project folder)
//
// A Caps Lock keycap with its green LED lit, glowing on a dark squircle,
// with the same diagonal glint as the menu bar animation.

import AppKit

let size: CGFloat = 1024
let green = NSColor(srgbRed: 0.20, green: 0.84, blue: 0.42, alpha: 1)
let deepGreen = NSColor(srgbRed: 0.07, green: 0.55, blue: 0.27, alpha: 1)

func caps(in r: NSRect) -> NSBezierPath {
    // The ⇪ glyph: arrow head, stem, and the bar below — built from straight lines.
    let p = NSBezierPath()
    let w = r.width, h = r.height, x = r.minX, y = r.minY
    let stemW = w * 0.40, headTop = y + h, headBase = y + h * 0.52, stemBase = y + h * 0.24
    p.move(to: NSPoint(x: x + w / 2, y: headTop))
    p.line(to: NSPoint(x: x + w, y: headBase))
    p.line(to: NSPoint(x: x + (w + stemW) / 2, y: headBase))
    p.line(to: NSPoint(x: x + (w + stemW) / 2, y: stemBase))
    p.line(to: NSPoint(x: x + (w - stemW) / 2, y: stemBase))
    p.line(to: NSPoint(x: x + (w - stemW) / 2, y: headBase))
    p.line(to: NSPoint(x: x, y: headBase))
    p.close()
    p.append(NSBezierPath(roundedRect: NSRect(x: x + (w - stemW) / 2, y: y, width: stemW, height: h * 0.13),
                          xRadius: h * 0.03, yRadius: h * 0.03))
    p.lineJoinStyle = .round
    return p
}

func drawIcon(_ s: CGFloat) {
    let k = s / size
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: k, y: k)

    // Squircle background (Apple icon grid: 824 px body, 100 px margin).
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let bg = NSBezierPath(roundedRect: body, xRadius: 186, yRadius: 186)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowBlurRadius = 24
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.set()
    NSColor.black.setFill(); bg.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    bg.addClip()
    NSGradient(starting: NSColor(srgbRed: 0.17, green: 0.19, blue: 0.21, alpha: 1),
               ending: NSColor(srgbRed: 0.06, green: 0.07, blue: 0.08, alpha: 1))!.draw(in: body, angle: -90)
    // Green glow behind the key.
    NSGradient(colors: [green.withAlphaComponent(0.75), green.withAlphaComponent(0)])!
        .draw(fromCenter: NSPoint(x: 512, y: 470), radius: 0,
              toCenter: NSPoint(x: 512, y: 470), radius: 470, options: [])
    // Thin top highlight on the squircle edge.
    NSColor.white.withAlphaComponent(0.10).setStroke()
    let rim = NSBezierPath(roundedRect: body.insetBy(dx: 2, dy: 2), xRadius: 184, yRadius: 184)
    rim.lineWidth = 4; rim.stroke()

    // Keycap: a darker skirt below, a lighter top face.
    let face = NSRect(x: 262, y: 300, width: 500, height: 470)
    let skirt = NSBezierPath(roundedRect: face.offsetBy(dx: 0, dy: -46).insetBy(dx: -18, dy: 0),
                             xRadius: 96, yRadius: 96)
    NSGraphicsContext.saveGraphicsState()
    let keyShadow = NSShadow()
    keyShadow.shadowColor = NSColor.black.withAlphaComponent(0.55)
    keyShadow.shadowBlurRadius = 40
    keyShadow.shadowOffset = NSSize(width: 0, height: -24)
    keyShadow.set()
    NSColor(srgbRed: 0.74, green: 0.77, blue: 0.80, alpha: 1).setFill(); skirt.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: NSColor(srgbRed: 0.70, green: 0.73, blue: 0.76, alpha: 1),
               ending: NSColor(srgbRed: 0.84, green: 0.86, blue: 0.88, alpha: 1))!
        .draw(in: skirt, angle: 90)

    let top = NSBezierPath(roundedRect: face, xRadius: 84, yRadius: 84)
    NSGraphicsContext.saveGraphicsState()
    top.addClip()
    NSGradient(starting: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1),
               ending: NSColor(srgbRed: 0.90, green: 0.92, blue: 0.93, alpha: 1))!.draw(in: face, angle: -90)
    // Diagonal glint, as in the menu bar animation.
    let glint = NSBezierPath()
    glint.move(to: NSPoint(x: 540, y: 300)); glint.line(to: NSPoint(x: 610, y: 300))
    glint.line(to: NSPoint(x: 760, y: 770)); glint.line(to: NSPoint(x: 690, y: 770)); glint.close()
    NSColor.white.withAlphaComponent(0.55).setFill(); glint.fill()
    NSGraphicsContext.restoreGraphicsState()

    // The ⇪ glyph in green.
    let glyph = caps(in: NSRect(x: 412, y: 380, width: 200, height: 250))
    NSGraphicsContext.saveGraphicsState()
    glyph.addClip()
    NSGradient(starting: deepGreen, ending: green)!.draw(in: glyph.bounds, angle: 90)
    NSGraphicsContext.restoreGraphicsState()

    // The lit LED, top left of the key.
    let led = NSRect(x: 318, y: 672, width: 46, height: 46)
    NSGradient(colors: [green.withAlphaComponent(0.7), green.withAlphaComponent(0)])!
        .draw(fromCenter: NSPoint(x: led.midX, y: led.midY), radius: 0,
              toCenter: NSPoint(x: led.midX, y: led.midY), radius: 70, options: [])
    green.setFill(); NSBezierPath(ovalIn: led).fill()
    NSColor.white.withAlphaComponent(0.7).setFill()
    NSBezierPath(ovalIn: NSRect(x: led.minX + 10, y: led.midY + 2, width: 14, height: 10)).fill()

    NSGraphicsContext.restoreGraphicsState()
}

func png(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    drawIcon(CGFloat(px))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let fm = FileManager.default
let iconset = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("AppIcon.iconset")
try? fm.removeItem(at: iconset)
try! fm.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    try! png(base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try! png(base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
try! png(1024).write(to: URL(fileURLWithPath: "Resources/AppIcon.png"))
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", "Resources/AppIcon.icns"]
try! p.run(); p.waitUntilExit()
print(p.terminationStatus == 0 ? "Wrote Resources/AppIcon.png and Resources/AppIcon.icns" : "iconutil failed")
