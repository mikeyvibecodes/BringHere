// Draws the BringHere app icon and logo.
// Usage: swift scripts/make-icon.swift <output-dir>
// Produces: <out>/logo-1024.png (and the build script turns it into AppIcon.icns)
//
// Idea: a small, dark (switched-off) laptop sends its window along a curved
// arrow to a big, bright external monitor.

import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let S: CGFloat = 1024

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

let img = NSImage(size: NSSize(width: S, height: S), flipped: true) { _ in
    let ctx = NSGraphicsContext.current!.cgContext

    // --- Background squircle (Apple icon grid: 824pt body, 100pt margin)
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let bg = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 12), blur: 28, color: NSColor.black.withAlphaComponent(0.35).cgColor)
    color(0x1E1B4B).setFill(); bg.fill()
    ctx.restoreGState()
    ctx.saveGState(); bg.addClip()
    NSGradient(colors: [color(0x312E81), color(0x1E1B4B), color(0x0F0B2E)])!.draw(in: body, angle: 90)
    // soft glow behind the monitor
    NSGradient(colors: [color(0x60A5FA, 0.45), color(0x60A5FA, 0)])!
        .draw(fromCenter: NSPoint(x: 600, y: 420), radius: 0, toCenter: NSPoint(x: 600, y: 420), radius: 420, options: [])
    ctx.restoreGState()

    ctx.translateBy(x: 22, y: 8)

    // --- Big external monitor (top right)
    let mon = NSRect(x: 330, y: 230, width: 500, height: 330)
    let bezel = NSBezierPath(roundedRect: mon, xRadius: 34, yRadius: 34)
    color(0xE5E7EB).setFill(); bezel.fill()
    let screen = mon.insetBy(dx: 20, dy: 20)
    let scr = NSBezierPath(roundedRect: screen, xRadius: 18, yRadius: 18)
    ctx.saveGState(); scr.addClip()
    NSGradient(colors: [color(0x38BDF8), color(0x6366F1)])!.draw(in: screen, angle: -60)
    // a little window arriving on the screen
    let win = NSRect(x: screen.minX + 70, y: screen.minY + 55, width: 230, height: 160)
    color(0xFFFFFF, 0.95).setFill(); NSBezierPath(roundedRect: win, xRadius: 14, yRadius: 14).fill()
    color(0xE0E7FF).setFill(); NSBezierPath(roundedRect: NSRect(x: win.minX, y: win.minY, width: win.width, height: 34), xRadius: 14, yRadius: 14).fill()
    NSRect(x: win.minX, y: win.minY + 20, width: win.width, height: 14).fill()
    for (i, c) in [0xF87171, 0xFBBF24, 0x34D399].enumerated() {
        color(UInt32(c)).setFill()
        NSBezierPath(ovalIn: NSRect(x: win.minX + 16 + CGFloat(i) * 22, y: win.minY + 11, width: 13, height: 13)).fill()
    }
    color(0xC7D2FE).setFill()
    NSBezierPath(roundedRect: NSRect(x: win.minX + 20, y: win.minY + 58, width: 150, height: 14), xRadius: 7, yRadius: 7).fill()
    NSBezierPath(roundedRect: NSRect(x: win.minX + 20, y: win.minY + 88, width: 110, height: 14), xRadius: 7, yRadius: 7).fill()
    ctx.restoreGState()
    // stand
    color(0xD1D5DB).setFill()
    NSRect(x: mon.midX - 30, y: mon.maxY, width: 60, height: 62).fill()
    NSBezierPath(roundedRect: NSRect(x: mon.midX - 110, y: mon.maxY + 56, width: 220, height: 22), xRadius: 11, yRadius: 11).fill()

    // --- Small laptop, screen switched off (bottom left)
    let lid = NSRect(x: 175, y: 590, width: 230, height: 150)
    color(0x9CA3AF).setFill(); NSBezierPath(roundedRect: lid, xRadius: 18, yRadius: 18).fill()
    color(0x111827).setFill(); NSBezierPath(roundedRect: lid.insetBy(dx: 11, dy: 11), xRadius: 9, yRadius: 9).fill()
    let base = NSBezierPath()
    base.move(to: NSPoint(x: lid.minX - 35, y: lid.maxY))
    base.line(to: NSPoint(x: lid.maxX + 35, y: lid.maxY))
    base.line(to: NSPoint(x: lid.maxX + 20, y: lid.maxY + 26))
    base.line(to: NSPoint(x: lid.minX - 20, y: lid.maxY + 26))
    base.close()
    color(0xD1D5DB).setFill(); base.fill()

    // --- Curved arrow: laptop -> monitor
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 300, y: 560))
    arrow.curve(to: NSPoint(x: 395, y: 400), controlPoint1: NSPoint(x: 280, y: 470), controlPoint2: NSPoint(x: 310, y: 410))
    arrow.lineWidth = 34; arrow.lineCapStyle = .round
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 18, color: color(0xFDE68A, 0.8).cgColor)
    color(0xFCD34D).setStroke(); arrow.stroke()
    let head = NSBezierPath()
    head.move(to: NSPoint(x: 455, y: 392))
    head.line(to: NSPoint(x: 370, y: 350))
    head.line(to: NSPoint(x: 385, y: 450))
    head.close()
    head.lineJoinStyle = .round; head.lineWidth = 14
    color(0xFCD34D).setFill(); head.fill(); head.stroke()
    ctx.restoreGState()
    return true
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(S), pixelsHigh: Int(S), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
img.draw(in: NSRect(x: 0, y: 0, width: S, height: S))
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/logo-1024.png"))
print("wrote \(out)/logo-1024.png")
