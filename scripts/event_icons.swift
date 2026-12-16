// The calendar icons (seasons, Paris moments, awards): renders each design in scripts/event_icons/<Name>.svg
// to ParisCinema/Assets.xcassets/AppIcon-<Name>.appiconset (1024 px, the alternate icon) and
// IconPreview-<Name>.imageset (a small copy the app shows in Settings › App icon).
//
// The sloth is the app icon's own: it's cut out of AppIcon.png (the ticket's yellow made transparent)
// each run, so the calendar icons always carry the same sloth as the main icon.
//
//     swift scripts/event_icons.swift

import AppKit
import WebKit

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let designs = root.appendingPathComponent("scripts/event_icons")
let assets = root.appendingPathComponent("ParisCinema/Assets.xcassets")
let work = FileManager.default.temporaryDirectory.appendingPathComponent("event-icons-\(getpid())")
try? FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)

// MARK: The sloth, cut out of the main icon

func cutSloth() throws {
    let src = assets.appendingPathComponent("AppIcon.appiconset/AppIcon.png")
    let img = NSBitmapImageRep(data: try Data(contentsOf: src))!.cgImage!
    let W = img.width, H = img.height
    var buf = [UInt8](repeating: 0, count: W * H * 4)
    let cs = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: &buf, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
    let yellow: [Double] = [255, 210, 63]
    func dist(_ i: Int) -> Double {
        sqrt((0..<3).map { pow(Double(buf[i + $0]) - yellow[$0], 2) }.reduce(0, +))
    }
    // The sloth and its branch sit in the ticket's left part; the box the designs place it in is (236, 348, 368 × 339)
    let x0 = 236, y0 = 348, w = 368, h = 339
    var out = [UInt8](repeating: 0, count: w * h * 4)
    for y in 0..<h { for x in 0..<w {
        let i = ((y + y0) * W + (x + x0)) * 4, o = (y * w + x) * 4
        let a = min(1, dist(i) / 90)
        if a < 0.04 { continue }
        for c in 0..<3 {
            let f = (Double(buf[i + c]) - (1 - a) * yellow[c]) / a      // un-blend the soft edge from the yellow
            out[o + c] = UInt8(max(0, min(255, f * a)))
        }
        out[o + 3] = UInt8(a * 255)
    }}
    let octx = CGContext(data: &out, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
                         bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let rep = NSBitmapImageRep(cgImage: octx.makeImage()!)
    try rep.representation(using: .png, properties: [:])!.write(to: work.appendingPathComponent("sloth.png"))
}

// MARK: Rendering, one design after the other

func png(_ image: NSImage, size: Int) -> Data {
    // Opaque, as App Store icons must be: drawn into a context without alpha
    var rect = CGRect(x: 0, y: 0, width: image.size.width, height: image.size.height)
    let cg = image.cgImage(forProposedRect: &rect, context: nil, hints: nil)!
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: size, height: size))
    return NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
}

func write(_ data: Data, set: String, file: String, json: String) throws {
    let folder = assets.appendingPathComponent(set)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try data.write(to: folder.appendingPathComponent(file))
    try json.write(to: folder.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
}

final class Renderer: NSObject, WKNavigationDelegate {
    let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 1024, height: 1024))
    var names: [String]
    var current = ""

    // A web view only draws inside a window: an off-screen one
    let window = NSWindow(contentRect: NSRect(x: -3000, y: -3000, width: 1024, height: 1024),
                          styleMask: .borderless, backing: .buffered, defer: false)

    init(names: [String]) {
        self.names = names
        super.init()
        web.navigationDelegate = self
        window.contentView = web
        window.orderBack(nil)
    }

    func next() {
        guard !names.isEmpty else { try! whatsNewPicture(); NSApp.terminate(nil); return }
        current = names.removeFirst()
        let svg = try! String(contentsOf: designs.appendingPathComponent("\(current).svg"), encoding: .utf8)
        let page = work.appendingPathComponent("\(current).html")
        try! "<!doctype html><html><head><meta charset=\"utf-8\"></head><body style=\"margin:0;background:#000\">\(svg)</body></html>"
            .write(to: page, atomically: true, encoding: .utf8)
        web.loadFileURL(page, allowingReadAccessTo: work)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // A moment for the sloth picture to decode
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            let config = WKSnapshotConfiguration()
            config.rect = CGRect(x: 0, y: 0, width: 1024, height: 1024)
            webView.takeSnapshot(with: config) { image, error in
                guard let image else { print("failed:", self.current, error ?? ""); exit(1) }
                let n = self.current
                try! write(png(image, size: 1024), set: "AppIcon-\(n).appiconset", file: "AppIcon.png", json: """
                {"images":[{"filename":"AppIcon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}
                """)
                try! write(png(image, size: 240), set: "IconPreview-\(n).imageset", file: "preview.png", json: """
                {"images":[{"filename":"preview.png","idiom":"universal"}],"info":{"author":"xcode","version":1}}
                """)
                print("wrote", n)
                self.next()
            }
        }
    }
}

/// The What's new note's picture: every calendar icon, rounded, on the app's dark background.
func whatsNewPicture() throws {
    let order = ["Winter", "Spring", "Summer", "Autumn", "Christmas", "Valentine", "FeteCinema", "Halloween",
                 "Nominations", "Ballot", "Cesar", "Oscars"]
    let cols = 4, cell = 240, gap = 48, pad = 64
    let w = pad * 2 + cols * cell + (cols - 1) * gap, rows = (order.count + cols - 1) / cols
    let h = pad * 2 + rows * cell + (rows - 1) * gap
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.setFillColor(CGColor(red: 0.08, green: 0.063, blue: 0.07, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
    for (i, n) in order.enumerated() {
        let url = assets.appendingPathComponent("IconPreview-\(n).imageset/preview.png")
        guard let img = NSBitmapImageRep(data: try Data(contentsOf: url))?.cgImage else { continue }
        let x = pad + (i % cols) * (cell + gap), y = h - pad - cell - (i / cols) * (cell + gap)
        let r = CGRect(x: x, y: y, width: cell, height: cell)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: r, cornerWidth: CGFloat(cell) * 0.225, cornerHeight: CGFloat(cell) * 0.225, transform: nil))
        ctx.clip()
        ctx.draw(img, in: r)
        ctx.restoreGState()
    }
    let data = NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
    try write(data, set: "WhatsNew-icons.imageset", file: "icons.png", json: """
    {"images":[{"filename":"icons.png","idiom":"universal"}],"info":{"author":"xcode","version":1}}
    """)
    print("wrote the What's new picture")
}

try cutSloth()
let names = try FileManager.default.contentsOfDirectory(atPath: designs.path)
    .filter { $0.hasSuffix(".svg") }.map { String($0.dropLast(4)) }.sorted()
for n in names {
    let svg = try String(contentsOf: designs.appendingPathComponent("\(n).svg"), encoding: .utf8)
    try svg.write(to: work.appendingPathComponent("\(n).svg"), atomically: true, encoding: .utf8)
}
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let renderer = Renderer(names: names)
renderer.next()
app.run()
