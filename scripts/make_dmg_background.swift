// Draws the background of the DMG installer window (660 × 400 points) at 1x and 2x.
// Usage: swift scripts/make_dmg_background.swift <output-folder>
//   → <output-folder>/background.png and background@2x.png
//
// Warm ivory paper with a blush glow, the name in a serif, a faint staff with a few notes,
// and a soft rose arrow from the app (left) to Applications (right).
// Icon centres must match scripts/dmg_settings.py: (170, 186) and (490, 186), from the top-left.
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
try FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

let width: CGFloat = 660, height: CGFloat = 400

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func serif(_ size: CGFloat, _ weight: NSFont.Weight = .regular, italic: Bool = false) -> NSFont {
    var descriptor = NSFont.systemFont(ofSize: size, weight: weight).fontDescriptor.withDesign(.serif)
        ?? NSFont.systemFont(ofSize: size, weight: weight).fontDescriptor
    if italic { descriptor = descriptor.withSymbolicTraits(.italic) }
    return NSFont(descriptor: descriptor, size: size) ?? .systemFont(ofSize: size, weight: weight)
}

/// y measured from the top, as Finder places icons.
func top(_ y: CGFloat) -> CGFloat { height - y }

func draw() {
    let rect = NSRect(x: 0, y: 0, width: width, height: height)

    // Paper
    NSGradient(colors: [color(0xFFFBF5), color(0xF8EFE5)])!.draw(in: rect, angle: -90)
    for (x, y, r, c, a) in [(0.92, 0.95, 0.75, 0xF2CDD0, 0.85), (0.05, 0.0, 0.6, 0xDCE9DC, 0.6)] as [(CGFloat, CGFloat, CGFloat, UInt32, CGFloat)] {
        let center = NSPoint(x: width * x, y: height * y)
        NSGradient(colors: [color(c, a), color(c, 0)])!
            .draw(fromCenter: center, radius: 0, toCenter: center, radius: width * r, options: [])
    }

    // Title and subtitle
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    NSAttributedString(string: "Fasol", attributes: [
        .font: serif(40, .semibold), .foregroundColor: color(0x3A3140), .paragraphStyle: para,
    ]).draw(in: NSRect(x: 0, y: top(70), width: width, height: 50))
    NSAttributedString(string: "Piano, one note at a time", attributes: [
        .font: serif(14, italic: true), .foregroundColor: color(0x8A7F8C), .paragraphStyle: para,
    ]).draw(in: NSRect(x: 0, y: top(94), width: width, height: 20))

    // A faint staff behind the icons, with a few notes drifting along it.
    let staffTop = top(146)
    color(0xC07F88, 0.16).setStroke()
    for i in 0..<5 {
        let y = staffTop - CGFloat(i) * 11
        let line = NSBezierPath()
        line.move(to: NSPoint(x: 40, y: y))
        line.line(to: NSPoint(x: width - 40, y: y))
        line.lineWidth = 1
        line.stroke()
    }
    for (x, step) in [(268.0, 3), (300.0, 5), (332.0, 4), (364.0, 6), (396.0, 5)] as [(CGFloat, Int)] {
        let y = staffTop - 44 + CGFloat(step) * 5.5
        let head = NSBezierPath(ovalIn: NSRect(x: -6, y: -4.2, width: 12, height: 8.4))
        var t = AffineTransform(translationByX: x, byY: y)
        t.rotate(byDegrees: 20)
        head.transform(using: t)
        color(0xC07F88, 0.28).setFill()
        head.fill()
        let stem = NSBezierPath(rect: NSRect(x: x + 4.6, y: y, width: 1.3, height: 30))
        stem.fill()
    }

    // The arrow: a gentle arc from the app to Applications.
    let arrow = NSBezierPath()
    let from = NSPoint(x: 258, y: top(193)), to = NSPoint(x: 398, y: top(193))
    arrow.move(to: from)
    arrow.curve(to: to, controlPoint1: NSPoint(x: 300, y: top(217)), controlPoint2: NSPoint(x: 356, y: top(217)))
    arrow.lineWidth = 3
    arrow.lineCapStyle = .round
    color(0xC07F88).setStroke()
    arrow.stroke()
    let head = NSBezierPath()
    head.move(to: NSPoint(x: to.x - 13, y: to.y - 2))
    head.line(to: to)
    head.line(to: NSPoint(x: to.x - 6, y: to.y - 12))
    head.lineWidth = 3
    head.lineCapStyle = .round
    head.lineJoinStyle = .round
    head.stroke()

    // Hint and a gold ornament under the icons. The bottom ~60 points stay empty: Finder may
    // overlay its path and status bars there (they follow the user's Finder settings, not the DMG).
    NSAttributedString(string: "Drag Fasol into Applications", attributes: [
        .font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: color(0x8A7F8C), .paragraphStyle: para,
    ]).draw(in: NSRect(x: 0, y: top(292), width: width, height: 18))
    NSAttributedString(string: "❦", attributes: [
        .font: serif(14), .foregroundColor: color(0xB8975A), .paragraphStyle: para,
    ]).draw(in: NSRect(x: 0, y: top(318), width: width, height: 20))
    for side in [-1.0, 1.0] as [CGFloat] {
        let line = NSRect(x: width / 2 + side * 22 - (side < 0 ? 90 : 0), y: top(309), width: 90, height: 1)
        NSGradient(colors: side < 0 ? [color(0xB8975A, 0), color(0xB8975A, 0.5)] : [color(0xB8975A, 0.5), color(0xB8975A, 0)])!
            .draw(in: line, angle: 0)
    }
}

func render(scale: CGFloat, to name: String) throws {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: width, height: height)   // 72 dpi at 1x, 144 dpi at 2x
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outDir).appendingPathComponent(name))
}

try render(scale: 1, to: "background.png")
try render(scale: 2, to: "background@2x.png")
print("✓ DMG background in \(outDir)")
