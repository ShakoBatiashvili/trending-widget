import AppKit

// Draws the app icon (graphite squircle with an orange flame) into an .iconset folder.
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

func draw(_ px: Int) -> Data {
    let size = CGFloat(px)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    let inset = size * 0.055
    let rect = NSRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
    let path = NSBezierPath(roundedRect: rect, xRadius: size * 0.225, yRadius: size * 0.225)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.012), blur: size * 0.03, color: NSColor.black.withAlphaComponent(0.4).cgColor)
    NSColor.black.setFill(); path.fill()
    ctx.restoreGState()

    path.addClip()
    NSGradient(colors: [NSColor(calibratedRed: 0.16, green: 0.17, blue: 0.21, alpha: 1),
                        NSColor(calibratedRed: 0.07, green: 0.07, blue: 0.09, alpha: 1)])!.draw(in: rect, angle: -60)
    NSGradient(colors: [NSColor.clear, NSColor.white.withAlphaComponent(0.10)])!.draw(in: rect, angle: 90)

    // The flame: an SF Symbol drawn in a warm orange-to-red gradient.
    let config = NSImage.SymbolConfiguration(pointSize: size * 0.56, weight: .bold)
    if let symbol = NSImage(systemSymbolName: "flame.fill", accessibilityDescription: nil)?.withSymbolConfiguration(config) {
        let s = symbol.size
        let target = NSRect(x: (size - s.width) / 2, y: (size - s.height) / 2 - size * 0.01, width: s.width, height: s.height)
        let mask = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
            symbol.draw(in: target); return true
        }
        ctx.saveGState()
        var proposed = NSRect(x: 0, y: 0, width: size, height: size)
        if let cg = mask.cgImage(forProposedRect: &proposed, context: nil, hints: nil) {
            ctx.clip(to: proposed, mask: cg)
            NSGradient(colors: [NSColor(calibratedRed: 1.0, green: 0.80, blue: 0.22, alpha: 1),
                                NSColor(calibratedRed: 1.0, green: 0.45, blue: 0.10, alpha: 1),
                                NSColor(calibratedRed: 0.93, green: 0.22, blue: 0.22, alpha: 1)])!
                .draw(in: target, angle: -90)
        }
        ctx.restoreGState()
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for (name, px) in [("icon_16x16", 16), ("icon_16x16@2x", 32), ("icon_32x32", 32), ("icon_32x32@2x", 64), ("icon_128x128", 128),
                   ("icon_128x128@2x", 256), ("icon_256x256", 256), ("icon_256x256@2x", 512), ("icon_512x512", 512), ("icon_512x512@2x", 1024)] {
    try! draw(px).write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
}
