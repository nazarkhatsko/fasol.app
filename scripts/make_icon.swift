// Generates AppIcon.iconset (all sizes); iconutil then turns it into an .icns file.
// Usage: swift scripts/make_icon.swift <output-folder.iconset>
//
// The icon: an ivory tile with a blush glow, a row of piano keys along the bottom
// and a pair of beamed eighth notes in dusty rose, edged with antique gold.
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset"
try FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    let s = CGFloat(px)

    // macOS icon grid: the body takes ~80% of the canvas.
    let inset = s * 0.098
    let body = NSRect(x: inset, y: inset + s * 0.01, width: s - inset * 2, height: s - inset * 2)
    let radius = body.width * 0.225
    let shape = NSBezierPath(roundedRect: body, xRadius: radius, yRadius: radius)

    // Shadow under the tile
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.012), blur: s * 0.035, color: color(0x5A3340, 0.35).cgColor)
    color(0xFAF4EC).setFill()
    shape.fill()
    ctx.restoreGState()

    // Ivory paper with a blush glow from the top-right
    ctx.saveGState()
    shape.addClip()
    NSGradient(colors: [color(0xFFFBF5), color(0xF7EEE4)])!.draw(in: body, angle: -90)
    let glowCenter = NSPoint(x: body.maxX - body.width * 0.15, y: body.maxY - body.height * 0.1)
    NSGradient(colors: [color(0xF2CDD0, 0.95), color(0xF2CDD0, 0)])!
        .draw(fromCenter: glowCenter, radius: 0, toCenter: glowCenter, radius: body.width * 0.85, options: [])

    // Piano keys along the bottom
    let keysHeight = body.height * 0.27
    let keysRect = NSRect(x: body.minX, y: body.minY, width: body.width, height: keysHeight)
    color(0xFFFEFB).setFill()
    keysRect.fill()
    let whiteCount = 7
    let keyW = body.width / CGFloat(whiteCount)
    color(0x3A3140, 0.18).setStroke()
    for i in 1..<whiteCount {
        let x = body.minX + CGFloat(i) * keyW
        let line = NSBezierPath()
        line.move(to: NSPoint(x: x, y: body.minY))
        line.line(to: NSPoint(x: x, y: keysRect.maxY))
        line.lineWidth = max(1, s * 0.004)
        line.stroke()
    }
    for i in [1, 2, 4, 5, 6] {
        let x = body.minX + CGFloat(i) * keyW - keyW * 0.3
        let black = NSRect(x: x, y: keysRect.maxY - keysHeight * 0.6, width: keyW * 0.6, height: keysHeight * 0.6)
        NSGradient(colors: [color(0x3A3140), color(0x2A222E)])!.draw(in: NSBezierPath(roundedRect: black, xRadius: s * 0.008, yRadius: s * 0.008), angle: -90)
    }
    // The felt strip above the keys
    color(0xB86D79).setFill()
    NSRect(x: body.minX, y: keysRect.maxY, width: body.width, height: s * 0.014).fill()
    ctx.restoreGState()

    // Gold hairline border
    color(0xC2A161, 0.7).setStroke()
    let border = NSBezierPath(roundedRect: body.insetBy(dx: s * 0.004, dy: s * 0.004), xRadius: radius, yRadius: radius)
    border.lineWidth = max(1, s * 0.007)
    border.stroke()

    // Two beamed eighth notes (♫) in dusty rose
    let rose = NSGradient(colors: [color(0xCF8D96), color(0xA65E6A)])!
    let headW = s * 0.15, headH = s * 0.11
    let baseY = keysRect.maxY + s * 0.09
    let heads = [NSPoint(x: s * 0.36, y: baseY), NSPoint(x: s * 0.62, y: baseY + s * 0.07)]
    let stemW = s * 0.028
    let stemTop = baseY + s * 0.38

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.01), blur: s * 0.025, color: color(0x7A3B48, 0.35).cgColor)
    let glyph = NSBezierPath()
    for head in heads {
        let oval = NSBezierPath(ovalIn: NSRect(x: -headW / 2, y: -headH / 2, width: headW, height: headH))
        var t = AffineTransform(translationByX: head.x, byY: head.y)
        t.rotate(byDegrees: 22)
        oval.transform(using: t)
        glyph.append(oval)
        // Stem on the right side of the head
        let stemX = head.x + headW * 0.42 - stemW
        glyph.append(NSBezierPath(rect: NSRect(x: stemX, y: head.y, width: stemW, height: stemTop + (head.x > s * 0.5 ? s * 0.07 : 0) - head.y)))
    }
    // Beam joining the stems
    let beam = NSBezierPath()
    let x1 = heads[0].x + headW * 0.42 - stemW, x2 = heads[1].x + headW * 0.42
    let beamH = s * 0.065
    beam.move(to: NSPoint(x: x1, y: stemTop))
    beam.line(to: NSPoint(x: x2, y: stemTop + s * 0.07))
    beam.line(to: NSPoint(x: x2, y: stemTop + s * 0.07 - beamH))
    beam.line(to: NSPoint(x: x1, y: stemTop - beamH))
    beam.close()
    glyph.append(beam)
    ctx.saveGState()
    glyph.addClip()
    rose.draw(in: glyph.bounds, angle: -60)
    ctx.restoreGState()
    ctx.restoreGState()

    // A small gold sparkle
    let sparkle = NSPoint(x: s * 0.26, y: s * 0.72)
    let r = s * 0.035
    let star = NSBezierPath()
    star.move(to: NSPoint(x: sparkle.x, y: sparkle.y + r))
    star.curve(to: NSPoint(x: sparkle.x + r, y: sparkle.y), controlPoint1: NSPoint(x: sparkle.x + r * 0.15, y: sparkle.y + r * 0.15), controlPoint2: NSPoint(x: sparkle.x + r * 0.15, y: sparkle.y + r * 0.15))
    star.curve(to: NSPoint(x: sparkle.x, y: sparkle.y - r), controlPoint1: NSPoint(x: sparkle.x + r * 0.15, y: sparkle.y - r * 0.15), controlPoint2: NSPoint(x: sparkle.x + r * 0.15, y: sparkle.y - r * 0.15))
    star.curve(to: NSPoint(x: sparkle.x - r, y: sparkle.y), controlPoint1: NSPoint(x: sparkle.x - r * 0.15, y: sparkle.y - r * 0.15), controlPoint2: NSPoint(x: sparkle.x - r * 0.15, y: sparkle.y - r * 0.15))
    star.curve(to: NSPoint(x: sparkle.x, y: sparkle.y + r), controlPoint1: NSPoint(x: sparkle.x - r * 0.15, y: sparkle.y + r * 0.15), controlPoint2: NSPoint(x: sparkle.x - r * 0.15, y: sparkle.y + r * 0.15))
    color(0xC9A45E).setFill()
    star.fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try render(base * scale).write(to: URL(fileURLWithPath: outDir).appendingPathComponent(name))
    }
}
print("✓ Icons generated in \(outDir)")
