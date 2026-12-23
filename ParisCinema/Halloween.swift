import SwiftUI

// MARK: - 31 October on the Films page: the stage becomes a foggy graveyard, with zombies on their way to the cinema

/// What stands behind the curtains: the moon, dead trees, the haunted cinema, graves, and the zombies, who come out
/// from behind one curtain and go off behind the other. Your films this year are carved on the big tombstone.
struct HalloweenGraveyard: View {
    var count: Int? = nil
    /// Films watched at home, on a smaller grave (0: a plain one).
    var home = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || scenePhase != .active)) { tl in
            Canvas { ctx, s in
                let t = reduceMotion ? 12.0 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                let w = s.width, h = s.height
                moon(&ctx, CGPoint(x: w * 0.5, y: h * 0.33), h * 0.19, t, w)
                hauntedCinema(&ctx, w, h, t)
                tree(&ctx, CGPoint(x: w * 0.25, y: h * 0.9), h * 0.15, lean: 0.12)
                tree(&ctx, CGPoint(x: w * 0.76, y: h * 0.9), h * 0.17, lean: -0.14)
                ground(&ctx, w, h)
                // The zombies pass behind the graves, never in front of your numbers
                for z in Zombie.all { z.draw(&ctx, w, h, t) }
                // The home count goes on the left: your animal may be sitting on the right
                if home > 0 { homeGrave(&ctx, CGPoint(x: w * 0.32, y: h * 0.89)) }
                else { grave(&ctx, CGPoint(x: w * 0.335, y: h * 0.885), CGSize(width: 22, height: 27), tilt: -0.1) }
                grave(&ctx, CGPoint(x: w * 0.67, y: h * 0.89), CGSize(width: 20, height: 24), tilt: 0.13)
                carved(&ctx, CGPoint(x: w * 0.5, y: h * 0.9), CGSize(width: 66, height: h * 0.22))
                hand(&ctx, CGPoint(x: w * 0.4, y: h * 0.94), t)
                hand(&ctx, CGPoint(x: w * 0.615, y: h * 0.95), t + 4.3)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func moon(_ ctx: inout GraphicsContext, _ c: CGPoint, _ r: CGFloat, _ t: Double, _ w: CGFloat) {
        let halo = r * 2.6
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - halo, y: c.y - halo, width: halo * 2, height: halo * 2)),
                 with: .radialGradient(Gradient(colors: [Color(hex: 0xFFB347).opacity(0.45), .clear]), center: c, startRadius: r * 0.7, endRadius: halo))
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                 with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE9B0), Color(hex: 0xF2A444)]),
                                       center: CGPoint(x: c.x - r * 0.3, y: c.y - r * 0.3), startRadius: 1, endRadius: r * 1.7))
        for (x, y, k) in [(-0.5, 0.25, 0.2), (0.5, -0.35, 0.15), (0.45, 0.45, 0.24), (-0.4, -0.5, 0.13)] as [(CGFloat, CGFloat, CGFloat)] {
            ctx.fill(Path(ellipseIn: CGRect(x: c.x + (x - k) * r, y: c.y + (y - k) * r, width: k * 2 * r, height: k * 1.8 * r)),
                     with: .color(Color(hex: 0xB8651F).opacity(0.22)))
        }
        // Thin clouds sliding past
        for i in 0..<3 {
            let x = CGFloat((t * (3 + Double(i)) + Double(i) * 130).truncatingRemainder(dividingBy: Double(w) + 160)) - 80
            let y = c.y + r * [0.35, -0.45, 0.85][i]
            ctx.fill(Path(ellipseIn: CGRect(x: x - 55, y: y - 4, width: 110, height: 8)),
                     with: .linearGradient(Gradient(colors: [.clear, Color(hex: 0x2A1235).opacity(0.8), .clear]),
                                           startPoint: CGPoint(x: x - 55, y: y), endPoint: CGPoint(x: x + 55, y: y)))
        }
    }

    /// Far off on its hill: a crooked cinema, two windows flickering.
    private func hauntedCinema(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ t: Double) {
        let dark = GraphicsContext.Shading.color(Color(hex: 0x120718))
        var hill = Path()
        hill.move(to: CGPoint(x: 0, y: h * 0.9))
        hill.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * 0.84), control: CGPoint(x: w * 0.22, y: h * 0.66))
        hill.addQuadCurve(to: CGPoint(x: w, y: h * 0.9), control: CGPoint(x: w * 0.8, y: h * 0.68))
        hill.closeSubpath()
        ctx.fill(hill, with: .color(Color(hex: 0x1D0C26)))
        let x = w * 0.645, y = h * 0.8, u = h * 0.01
        var house = Path()
        house.addLines([CGPoint(x: x, y: y), CGPoint(x: x + u, y: y - 17 * u), CGPoint(x: x - u, y: y - 17 * u), CGPoint(x: x + 5 * u, y: y - 26 * u),
                        CGPoint(x: x + 10 * u, y: y - 16 * u), CGPoint(x: x + 9 * u, y: y - 12 * u), CGPoint(x: x + 22 * u, y: y - 13 * u),
                        CGPoint(x: x + 21 * u, y: y)])
        house.closeSubpath()
        ctx.fill(house, with: dark)
        for (i, p) in [(3.2, 13.0), (12.0, 9.0), (16.5, 9.0)].enumerated() {
            let glow = 0.55 + 0.3 * sin(t * (2.1 + Double(i)) + Double(i) * 2) * sin(t * 0.7 + Double(i))
            ctx.fill(Path(CGRect(x: x + p.0 * u, y: y - p.1 * u, width: 2.8 * u, height: 4 * u)), with: .color(Color(hex: 0xFFC23C).opacity(glow)))
        }
    }

    private func tree(_ ctx: inout GraphicsContext, _ foot: CGPoint, _ length: CGFloat, lean: CGFloat) {
        var strokes: [(Path, CGFloat)] = []
        func grow(_ from: CGPoint, _ angle: CGFloat, _ len: CGFloat, _ width: CGFloat, _ depth: Int) {
            let to = CGPoint(x: from.x + sin(angle) * len, y: from.y - cos(angle) * len)
            var p = Path()
            p.move(to: from)
            p.addQuadCurve(to: to, control: CGPoint(x: (from.x + to.x) / 2 + cos(angle) * len * 0.14, y: (from.y + to.y) / 2))
            strokes.append((p, width))
            guard depth > 0 else { return }
            grow(to, angle - 0.62, len * 0.66, width * 0.6, depth - 1)
            grow(to, angle + 0.48, len * 0.74, width * 0.6, depth - 1)
        }
        grow(foot, lean, length, 5, 4)
        for (p, width) in strokes {
            ctx.stroke(p, with: .color(Color(hex: 0x0D0512)), style: StrokeStyle(lineWidth: width, lineCap: .round))
        }
    }

    private func ground(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat) {
        var earth = Path()
        earth.move(to: CGPoint(x: 0, y: h * 0.885))
        for i in 1...12 {
            let x0 = w * CGFloat(i - 1) / 12, x1 = w * CGFloat(i) / 12
            earth.addQuadCurve(to: CGPoint(x: x1, y: h * 0.885), control: CGPoint(x: (x0 + x1) / 2, y: h * (i % 2 == 0 ? 0.865 : 0.895)))
        }
        earth.addLine(to: CGPoint(x: w, y: h)); earth.addLine(to: CGPoint(x: 0, y: h)); earth.closeSubpath()
        ctx.fill(earth, with: .linearGradient(Gradient(colors: [Color(hex: 0x2C3A22), Color(hex: 0x130E0B)]),
                                              startPoint: CGPoint(x: 0, y: h * 0.87), endPoint: CGPoint(x: 0, y: h)))
    }

    private static func slab(_ size: CGSize) -> Path {
        var p = Path()
        let r = size.width / 2, w = size.width, h = size.height
        p.move(to: CGPoint(x: -r, y: 0)); p.addLine(to: CGPoint(x: -r, y: -h + r * 0.7))
        p.addCurve(to: CGPoint(x: r, y: -h + r * 0.7), control1: CGPoint(x: -r, y: -h - w * 0.1), control2: CGPoint(x: r, y: -h - w * 0.1))
        p.addLine(to: CGPoint(x: r, y: 0)); p.closeSubpath()
        return p
    }

    private static func stone(_ ctx: inout GraphicsContext, _ size: CGSize) {
        ctx.fill(slab(size).applying(CGAffineTransform(translationX: 3, y: 0)), with: .color(Color(hex: 0x2B2833)))
        ctx.fill(slab(size), with: .linearGradient(Gradient(colors: [Color(hex: 0x9A97A6), Color(hex: 0x55515F)]),
                                                   startPoint: CGPoint(x: 0, y: -size.height), endPoint: .zero))
        var crack = Path()
        crack.addLines([CGPoint(x: size.width * 0.3, y: -size.height * 0.98), CGPoint(x: size.width * 0.22, y: -size.height * 0.84),
                        CGPoint(x: size.width * 0.33, y: -size.height * 0.74), CGPoint(x: size.width * 0.27, y: -size.height * 0.62)])
        ctx.stroke(crack, with: .color(.black.opacity(0.45)), lineWidth: 1)
    }

    private func grave(_ ctx: inout GraphicsContext, _ foot: CGPoint, _ size: CGSize, tilt: Double) {
        var c = ctx
        c.translateBy(x: foot.x, y: foot.y); c.rotate(by: .radians(tilt))
        Self.stone(&c, size)
        c.draw(Text("RIP").font(.system(size: 7, weight: .heavy, design: .serif)).foregroundStyle(.black.opacity(0.6)), at: CGPoint(x: 0, y: -size.height * 0.5))
    }

    private func homeGrave(_ ctx: inout GraphicsContext, _ foot: CGPoint) {
        var c = ctx
        let size = CGSize(width: 38, height: 34), ink = Color(hex: 0x1B1822)
        c.translateBy(x: foot.x, y: foot.y); c.rotate(by: .radians(-0.08))
        Self.stone(&c, size)
        c.draw(Text(verbatim: String(home)).font(.system(size: 14, weight: .black, design: .serif)).foregroundStyle(ink), at: CGPoint(x: 0, y: -size.height * 0.62))
        c.draw(Text("Home").font(.system(size: 7, weight: .bold, design: .serif)).foregroundStyle(ink), at: CGPoint(x: 0, y: -size.height * 0.25))
    }

    private func carved(_ ctx: inout GraphicsContext, _ foot: CGPoint, _ size: CGSize) {
        var c = ctx
        c.translateBy(x: foot.x, y: foot.y)
        Self.stone(&c, size)
        let ink = Color(hex: 0x1B1822)
        if let n = count, n > 0 {
            c.draw(Text(verbatim: String(n)).font(.system(size: 22, weight: .black, design: .serif)).foregroundStyle(ink), at: CGPoint(x: 0, y: -size.height * 0.62))
            let line = c.resolve(Text("films in \(String(D.today.prefix(4)))").font(.system(size: 8, weight: .bold, design: .serif)).foregroundStyle(ink))
            let wide = line.measure(in: CGSize(width: 300, height: 40)).width
            let k = min(1, (size.width - 8) / wide)
            c.translateBy(x: 0, y: -size.height * 0.3); c.scaleBy(x: k, y: k)
            c.draw(line, at: .zero)
        } else {
            c.draw(Text("RIP").font(.system(size: 17, weight: .black, design: .serif)).foregroundStyle(ink), at: CGPoint(x: 0, y: -size.height * 0.5))
        }
    }

    /// A green hand pushing up out of the earth, clawing the air, then sinking back.
    private func hand(_ ctx: inout GraphicsContext, _ at: CGPoint, _ t: Double) {
        let cycle = t.truncatingRemainder(dividingBy: 9) / 9
        let up = cycle < 0.12 ? cycle / 0.12 : cycle < 0.6 ? 1 : max(0, 1 - (cycle - 0.6) / 0.12)
        guard up > 0.02 else { return }
        var c = ctx
        c.clip(to: Path(CGRect(x: at.x - 20, y: at.y - 40, width: 40, height: 40)))
        c.translateBy(x: at.x, y: at.y + 22 * (1 - up)); c.rotate(by: .radians(sin(t * 2.2) * 0.13))
        var p = Path()
        p.move(to: CGPoint(x: 0, y: 4)); p.addLine(to: CGPoint(x: 0, y: -10))
        c.stroke(p, with: .color(Color(hex: 0x7FA865)), style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
        var fingers = Path()
        for (i, a) in [-0.75, -0.28, 0.12, 0.5].enumerated() {
            let curl = sin(t * 3 + Double(i)) * 0.14, len = i == 0 ? 6.5 : 9.0
            fingers.move(to: CGPoint(x: Double(i) * 1.5 - 2.2, y: -11))
            fingers.addLine(to: CGPoint(x: Double(i) * 1.5 - 2.2 + sin(a + curl) * len, y: -11 - cos(a + curl) * len))
        }
        c.stroke(fingers, with: .color(Color(hex: 0x8FBC72)), style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
        ctx.fill(Path(ellipseIn: CGRect(x: at.x - 9, y: at.y - 3, width: 18, height: 6)), with: .color(Color(hex: 0x1B130D)))
    }
}

/// A zombie shuffling across the stage, arms out, one leg dragging. `height` is a share of the stage's.
private struct Zombie {
    let height: CGFloat, foot: CGFloat, start: Double, right: Bool
    let shirt: UInt32, trousers: UInt32, skin: UInt32
    let prop: Prop
    enum Prop { case none, popcorn, usher }

    /// The same pace for all, a third of the way apart: there are always two on stage.
    private static let speed = 8.0

    static let all = [
        Zombie(height: 0.22, foot: 0.872, start: 0.62, right: true, shirt: 0x5B6F8F, trousers: 0x2E2A38, skin: 0x86AD6B, prop: .none),
        Zombie(height: 0.25, foot: 0.882, start: 0.95, right: false, shirt: 0x9C2B2B, trousers: 0x23202C, skin: 0x93BC78, prop: .usher),
        Zombie(height: 0.27, foot: 0.89, start: 0.28, right: true, shirt: 0x8A6B3A, trousers: 0x34405A, skin: 0x9CC480, prop: .popcorn),
    ]

    func draw(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ t: Double) {
        // They walk from curtain to curtain, then some way out of sight
        let span = Double(w) * 1.1
        // A lurch: each step drags, then falls forward
        let step = t * Self.speed * 0.42 + start * 9
        let way = (t * Self.speed + sin(step * 2) * 1.6 + start * span).truncatingRemainder(dividingBy: span)
        let x = right ? way - Double(w) * 0.05 : span - way - Double(w) * 0.05
        var c = ctx
        c.translateBy(x: x, y: h * foot)
        let u = h * height
        c.fill(Path(ellipseIn: CGRect(x: -u * 0.24, y: -u * 0.03, width: u * 0.5, height: u * 0.07)), with: .color(.black.opacity(0.4)))
        c.scaleBy(x: right ? u : -u, y: u)
        c.rotate(by: .radians(0.07 + sin(step) * 0.07))

        let skinC = GraphicsContext.Shading.color(Color(hex: skin)), darkSkin = GraphicsContext.Shading.color(Color(hex: skin).opacity(0.75))
        let shirtC = GraphicsContext.Shading.color(Color(hex: shirt)), legC = GraphicsContext.Shading.color(Color(hex: trousers))
        let black = GraphicsContext.Shading.color(Color(hex: 0x15101A))
        func line(_ pts: [CGPoint], _ shade: GraphicsContext.Shading, _ width: CGFloat) {
            var p = Path(); p.addLines(pts)
            c.stroke(p, with: shade, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

        // Legs: one bends and steps, the other drags behind
        let a = CGFloat(sin(step)) * 0.13
        line([pt(-0.04, -0.4), pt(-0.07 - a * 0.5, -0.2), pt(-0.1 - a, -0.03)], legC, 0.1)
        line([pt(-0.1 - a, -0.025), pt(-0.02 - a, -0.02)], skinC, 0.05)
        line([pt(0.05, -0.4), pt(0.1 + a * 0.6, -0.22), pt(0.05 + a, -0.03)], legC, 0.11)
        line([pt(0.05 + a, -0.025), pt(0.14 + a, -0.025)], black, 0.055)
        // The far arm
        let reach = CGFloat(sin(step * 1.3)) * 0.035
        line([pt(0.02, -0.67), pt(0.16, -0.66 + reach), pt(0.31, -0.7 - reach)], darkSkin, 0.06)
        // A torn shirt, its hem in rags
        var body = Path()
        body.addLines([pt(-0.12, -0.72), pt(0.1, -0.74), pt(0.13, -0.5), pt(0.12, -0.36), pt(0.08, -0.41), pt(0.04, -0.34), pt(-0.01, -0.4),
                       pt(-0.06, -0.33), pt(-0.09, -0.4), pt(-0.13, -0.35)])
        body.closeSubpath()
        c.fill(body, with: shirtC)
        line([pt(0.0, -0.56), pt(0.07, -0.53)], skinC, 0.035)
        line([pt(-0.01, -0.5), pt(0.06, -0.47)], skinC, 0.025)
        // The near arm: a sleeve, then the bare forearm and its fingers
        let hand = pt(0.35, -0.6 + reach)
        line([pt(-0.02, -0.66), pt(0.15, -0.61 + reach)], shirtC, 0.085)
        line([pt(0.15, -0.61 + reach), hand], skinC, 0.06)
        for k in [-0.045, 0, 0.04] as [CGFloat] { line([hand, pt(0.42, -0.6 + reach + k)], skinC, 0.022) }
        // The head, lolling
        c.drawLayer { l in
            l.translateBy(x: 0.03, y: -0.75); l.rotate(by: .radians(0.16 + sin(step * 0.5) * 0.16))
            l.fill(Path(roundedRect: CGRect(x: -0.12, y: -0.25, width: 0.25, height: 0.26), cornerRadius: 0.1), with: skinC)
            var hair = Path()
            hair.addLines([pt(-0.13, -0.1), pt(-0.15, -0.23), pt(-0.08, -0.22), pt(-0.07, -0.29), pt(0, -0.24), pt(0.05, -0.29), pt(0.07, -0.23), pt(0.13, -0.2),
                           pt(0.02, -0.2), pt(-0.07, -0.16)])
            hair.closeSubpath()
            l.fill(hair, with: black)
            // Sunken eyes, one wider than the other, and an open mouth with two teeth
            l.fill(Path(ellipseIn: CGRect(x: -0.025, y: -0.175, width: 0.07, height: 0.07)), with: .color(Color(hex: 0xF6F2C8)))
            l.fill(Path(ellipseIn: CGRect(x: 0.065, y: -0.165, width: 0.05, height: 0.05)), with: .color(Color(hex: 0xF6F2C8)))
            l.fill(Path(ellipseIn: CGRect(x: 0.005, y: -0.15, width: 0.025, height: 0.025)), with: .color(Color(hex: 0xB01818)))
            l.fill(Path(ellipseIn: CGRect(x: 0.085, y: -0.15, width: 0.02, height: 0.02)), with: .color(Color(hex: 0xB01818)))
            l.fill(Path(ellipseIn: CGRect(x: 0.005, y: -0.085, width: 0.095, height: 0.06 + 0.02 * sin(step * 2))), with: .color(Color(hex: 0x3A0D12)))
            l.fill(Path(CGRect(x: 0.03, y: -0.083, width: 0.02, height: 0.022)), with: .color(.white))
            l.fill(Path(CGRect(x: 0.065, y: -0.08, width: 0.016, height: 0.018)), with: .color(.white))
            if prop == .usher {
                // The usher kept his cap
                l.fill(Path(roundedRect: CGRect(x: -0.1, y: -0.34, width: 0.2, height: 0.1), cornerRadius: 0.02), with: shirtC)
                l.fill(Path(CGRect(x: -0.1, y: -0.265, width: 0.2, height: 0.025)), with: .color(Color(hex: 0xE8B931)))
            }
        }
        if prop == .usher {
            for y in [-0.64, -0.56, -0.48] as [CGFloat] {
                c.fill(Path(ellipseIn: CGRect(x: 0.045, y: y, width: 0.028, height: 0.028)), with: .color(Color(hex: 0xE8B931)))
            }
        }
        if prop == .popcorn {
            // Drawn at its real size: a glyph one unit tall would be blurred
            c.translateBy(x: 0.42, y: -0.68 + reach); c.scaleBy(x: 1 / u, y: 1 / u)
            c.draw(Text("🍿").font(.system(size: u * 0.3)), at: .zero)
        }
    }
}

/// What comes in front of the curtains: fog creeping over the boards, lit pumpkins, cobwebs and a spider.
/// `bats`: only them, for a layer that passes behind your animal.
struct HalloweenFront: View {
    var bats = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || scenePhase != .active)) { tl in
            Canvas { ctx, s in
                let t = reduceMotion ? 12.0 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                let w = s.width, h = s.height
                if bats {
                    for i in 0..<6 { bat(&ctx, w, h, t, i) }
                    return
                }
                cobweb(&ctx, CGPoint(x: 0, y: h * 0.14), 46, right: false)
                cobweb(&ctx, CGPoint(x: w, y: h * 0.14), 38, right: true)
                spider(&ctx, CGPoint(x: w * 0.27, y: h * 0.16), h, t)
                fog(&ctx, w, h, t, back: true)
                for (i, p) in [(0.075, 0.9, 40.0), (0.185, 0.945, 27.0), (0.93, 0.91, 36.0), (0.825, 0.95, 24.0)].enumerated() {
                    pumpkin(&ctx, CGPoint(x: w * p.0, y: h * p.1 - p.2 * 0.35), p.2, t + Double(i) * 3.7)
                }
                fog(&ctx, w, h, t, back: false)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func fog(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ t: Double, back: Bool) {
        let n = back ? 6 : 5
        for i in 0..<n {
            let wide = w * (back ? 0.62 : 0.5), tall = h * (back ? 0.28 : 0.2)
            let speed = (back ? 5.0 : 9.0) + Double(i % 3) * 2, span = Double(w + wide)
            let run = (t * speed + Double(i) / Double(n) * span).truncatingRemainder(dividingBy: span)
            let x = (i % 2 == 0 ? run : span - run) - Double(wide) / 2
            let y = Double(h) * (back ? 0.87 : 0.975) + sin(t * 0.4 + Double(i) * 1.9) * 4
            var c = ctx
            c.translateBy(x: x, y: y); c.scaleBy(x: wide / 2, y: tall / 2)
            c.fill(Path(ellipseIn: CGRect(x: -1, y: -1, width: 2, height: 2)),
                   with: .radialGradient(Gradient(colors: [Color(hex: back ? 0xB9C9B4 : 0xDAD6E6).opacity(back ? 0.38 : 0.62), .clear]),
                                         center: .zero, startRadius: 0, endRadius: 1))
        }
    }

    private func pumpkin(_ ctx: inout GraphicsContext, _ c: CGPoint, _ size: Double, _ t: Double) {
        let flame = 0.75 + 0.15 * sin(t * 5.3) + 0.1 * sin(t * 8.9 + 1)
        let r = size * 1.25
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                 with: .radialGradient(Gradient(colors: [Color(hex: 0xFF8A1E).opacity(0.55 * flame), .clear]), center: c, startRadius: 2, endRadius: r))
        ctx.draw(Text("🎃").font(.system(size: size)), at: c)
    }

    private func bat(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ t: Double, _ i: Int) {
        let k = Double(i), span = Double(w) + 60
        let run = (t * (17 + k * 4) + k * 97).truncatingRemainder(dividingBy: span) - 30
        let x = i % 2 == 0 ? run : Double(w) - run
        let y = Double(h) * (0.25 + 0.045 * k) + sin(t * 1.5 + k * 2) * 9
        let flap = sin(t * 11 + k * 1.3), s = 6.5 + Double((i * 5) % 4)
        var p = Path()
        for side in [-1.0, 1.0] {
            p.move(to: CGPoint(x: 0, y: -0.25 * s))
            p.addQuadCurve(to: CGPoint(x: side * 1.5 * s, y: -flap * 0.75 * s), control: CGPoint(x: side * 0.7 * s, y: (-0.75 - flap * 0.5) * s))
            p.addQuadCurve(to: CGPoint(x: side * 0.75 * s, y: 0.2 * s), control: CGPoint(x: side * 1.05 * s, y: -0.1 * s))
            p.addQuadCurve(to: CGPoint(x: 0, y: 0.5 * s), control: CGPoint(x: side * 0.35 * s, y: 0.05 * s))
            p.closeSubpath()
            p.addLines([CGPoint(x: side * 0.28 * s, y: -0.25 * s), CGPoint(x: side * 0.24 * s, y: -0.65 * s), CGPoint(x: 0, y: -0.3 * s)])
        }
        p.addEllipse(in: CGRect(x: -0.28 * s, y: -0.4 * s, width: 0.56 * s, height: 0.95 * s))
        var c = ctx
        c.translateBy(x: x, y: y)
        c.stroke(p, with: .color(Color(hex: 0xC99BE0).opacity(0.35)), lineWidth: 1)
        c.fill(p, with: .color(Color(hex: 0x120718)))
    }

    private func cobweb(_ ctx: inout GraphicsContext, _ corner: CGPoint, _ size: CGFloat, right: Bool) {
        var c = ctx
        c.translateBy(x: corner.x, y: corner.y); c.scaleBy(x: right ? -size : size, y: size)
        func at(_ i: Int, _ k: CGFloat) -> CGPoint {
            let a = CGFloat(i) / 4 * .pi / 2
            return CGPoint(x: cos(a) * k, y: sin(a) * k)
        }
        var p = Path()
        for i in 0...4 { p.move(to: .zero); p.addLine(to: at(i, 1)) }
        for k in [0.3, 0.55, 0.8] as [CGFloat] {
            p.move(to: at(0, k))
            for i in 1...4 {
                let a = (CGFloat(i) - 0.5) / 4 * .pi / 2
                p.addQuadCurve(to: at(i, k), control: CGPoint(x: cos(a) * k * 0.82, y: sin(a) * k * 0.82))
            }
        }
        c.stroke(p, with: .color(.white.opacity(0.5)), lineWidth: 0.7 / size)
    }

    private func spider(_ ctx: inout GraphicsContext, _ top: CGPoint, _ h: CGFloat, _ t: Double) {
        let y = top.y + h * (0.12 + 0.08 * CGFloat(sin(t * 0.5)))
        var thread = Path(); thread.move(to: top); thread.addLine(to: CGPoint(x: top.x, y: y))
        ctx.stroke(thread, with: .color(.white.opacity(0.5)), lineWidth: 0.7)
        ctx.draw(Text("🕷️").font(.system(size: 14)), at: CGPoint(x: top.x, y: y + 5))
    }
}
