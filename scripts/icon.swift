// Draws the app icon: swift scripts/icon.swift   (writes Resources/icon.icns and site/icon.png)
import AppKit

func draw(_ px: Int) -> Data {
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
    let t = NSAffineTransform(); t.scale(by: CGFloat(px) / 1024); t.concat()
    func c(_ v: Int, _ a: CGFloat = 1) -> NSColor { NSColor(srgbRed: CGFloat(v >> 16) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: a) }
    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ q: CGFloat) -> NSBezierPath { NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: q, yRadius: q) }
    box(100, 100, 824, 824, 186).addClip()
    NSGradient(colors: [c(0x2f5560), c(0x16303a)])!.draw(in: NSRect(x: 100, y: 100, width: 824, height: 824), angle: -90)
    NSGradient(colors: [c(0xffd9a0, 0.5), c(0xffd9a0, 0)])!.draw(fromCenter: NSPoint(x: 512, y: 500), radius: 90, toCenter: NSPoint(x: 512, y: 500), radius: 410, options: [])
    // A paper lantern.
    c(0x10242b).setFill(); box(500, 760, 24, 170, 0).fill(); box(420, 726, 184, 48, 18).fill(); box(420, 238, 184, 48, 18).fill(); box(504, 170, 16, 80, 8).fill()
    let body = NSBezierPath(ovalIn: NSRect(x: 262, y: 268, width: 500, height: 476))
    NSGradient(colors: [c(0xffe9c4), c(0xf58a5a), c(0xd9482b)])!.draw(in: body, relativeCenterPosition: NSPoint(x: 0, y: -0.05))
    NSGraphicsContext.saveGraphicsState(); body.addClip(); c(0xa8321c, 0.4).setStroke()
    for w in [500, 330, 150] as [CGFloat] { let e = NSBezierPath(ovalIn: NSRect(x: 512 - w / 2, y: 268, width: w, height: 476)); e.lineWidth = 9; e.stroke() }
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.restoreGraphicsState(); return r.representation(using: .png, properties: [:])!
}
let set = FileManager.default.temporaryDirectory.appendingPathComponent("lanterna.iconset"); try? FileManager.default.removeItem(at: set); try! FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for s in [16, 32, 128, 256, 512] { try! draw(s).write(to: set.appendingPathComponent("icon_\(s)x\(s).png")); try! draw(s * 2).write(to: set.appendingPathComponent("icon_\(s)x\(s)@2x.png")) }
let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil"); p.arguments = ["-c", "icns", set.path, "-o", "Resources/icon.icns"]; try! p.run(); p.waitUntilExit()
try! draw(256).write(to: URL(fileURLWithPath: "site/icon.png"))
