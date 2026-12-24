import AppKit
// The emoji at 5 px a unit on clear; prints colours on a grid (x,y in emoji units from the centre)
let W = 500, s = 5.0
let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: W, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
let t = NSAttributedString(string: CommandLine.arguments[1], attributes: [.font: NSFont.systemFont(ofSize: 76 * s)]), z = t.size()
t.draw(at: NSPoint(x: (500 - z.width) / 2, y: (500 - z.height) / 2))
for y in stride(from: -36, through: 40, by: 6) { var l = "\(y)\t"; for x in stride(from: -36, through: 36, by: 9) { let c = r.colorAt(x: 250 + Int(Double(x) * s), y: 250 + Int(Double(y) * s))!; l += c.alphaComponent < 0.9 ? "   .   \t" : String(format: "%02X%02X%02X\t", Int(c.redComponent*255), Int(c.greenComponent*255), Int(c.blueComponent*255)) }; print(l) }
