import SwiftUI

enum Natural { case foxSit, foxEat, foxStand, foxStretch, foxPounce, foxSleep, slothHang, slothWave, slothEat, slothSit, slothCrawl, slothSleep }

extension BodyPose {
    static func nat(_ n: Natural) -> BodyPose {
        var b = BodyPose(); b.natural = n
        switch n {
        case .foxSit: b.head = p(100, 104); b.neck = p(100, 134)
        case .foxEat: b.head = p(100, 124); b.neck = p(100, 152); b.tilt = -4
        case .foxStand: b.head = p(58, 124); b.neck = p(64, 154)
        case .foxStretch: b.head = p(56, 180); b.tilt = -6; b.neck = p(68, 208)
        case .foxPounce: b.head = p(64, 108); b.tilt = -8; b.neck = p(74, 136)
        case .foxSleep: b.head = p(66, 188); b.tilt = -8; b.asleep = true; b.neck = p(80, 214)
        case .slothHang, .slothEat, .slothWave: b.head = p(50, 128); b.tilt = -10; b.neck = p(62, 158); b.hanging = true
        case .slothSit: b.head = p(100, 116); b.neck = p(100, 146)
        case .slothCrawl: b.head = p(58, 172); b.tilt = -6; b.neck = p(68, 200)
        case .slothSleep: b.head = p(92, 122); b.tilt = -14; b.asleep = true; b.hanging = true; b.neck = p(98, 152)
        }
        return b
    }
}

extension FullBody {
    // MARK: As the real animal

    /// The awake fox has a small body under its head, as when it sleeps.
    var natK: CGFloat {
        if oldFox { return 1 }
        switch pose.natural { case .foxSit: return 0.72; case .foxEat: return 0.78; case .foxStand: return 0.76; case .foxStretch: return 0.8; case .foxPounce: return 0.76; default: return 1 }
    }
    /// Sitting, it's rounder than it is tall.
    var natKx: CGFloat { natK == 1 ? 1 : pose.natural == .foxSit || pose.natural == .foxEat ? 0.9 : natK + 0.04 }
    var natGrow: CGFloat { natK == 1 ? 1 : 1.14 }
    var natLift: CGFloat { (236 - pose.neck.y) * (1 - natK) }
    func natHead(_ c: inout GraphicsContext) {
        let outer = c, n = pose.neck
        c.translateBy(x: n.x, y: n.y); c.scaleBy(x: 1 / natKx, y: 1 / natK); c.translateBy(x: -n.x, y: -n.y)
        head(&c); c = outer
    }

    func natural(_ c: inout GraphicsContext) {
        if natK != 1 {
            c.translateBy(x: 100, y: 236); c.scaleBy(x: natGrow, y: natGrow); c.translateBy(x: -100, y: -236 + natLift)
            let n = pose.neck
            c.translateBy(x: n.x, y: n.y); c.scaleBy(x: natKx, y: natK); c.translateBy(x: -n.x, y: -n.y)
        }
        switch pose.natural! {
        case .foxSit, .foxEat:
            brush(&c, [p(oldFox ? 136 : 132, oldFox ? 218 : 214), p(oldFox ? 202 : 196, oldFox ? 232 : 240), p(204, 172), p(oldFox ? 176 : 172, oldFox ? 146 : 132)], oldFox ? 1 : 1.25)
            var b = Path(); b.move(to: p(100, pose.neck.y - 14))
            b.addCurve(to: p(140, 210), control1: p(126, pose.neck.y - 10), control2: p(134, 168)); b.addCurve(to: p(100, 236), control1: p(142, 230), control2: p(126, 236))
            b.addCurve(to: p(60, 210), control1: p(74, 236), control2: p(58, 230)); b.addCurve(to: p(100, pose.neck.y - 14), control1: p(66, 168), control2: p(74, pose.neck.y - 10))
            fur(&c, b, rim: 11)
            bib(&c, b, oval(p(100, 168), 38, 74)); cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 200, height: 196)))
            if wear.jacket {
                // The shirt front, between the lapels
                let y = pose.neck.y
                for (w, h, col) in [(25, 58, wear == .newYear ? 0xE8B931 : wear == .cannes ? 0xD9D2C2 : 0x4B5062), (14, 46, wear == .cannes ? 0x22242E : 0xFFFFFF)] as [(CGFloat, CGFloat, UInt32)] {
                    var v = Path(); v.move(to: p(100 - w, y - 6)); v.addLine(to: p(100, y + h)); v.addLine(to: p(100 + w, y - 6)); v.closeSubpath()
                    c.drawLayer { l in l.clip(to: b); l.fill(v, with: .color(Color(hex: col))) }
                }
            }
            for s in [-1, 1] as [CGFloat] {
                fur(&c, oval(p(100 + s * 32, 212), 34, 44, Double(s) * -12), rim: 8)
                paw(&c, p(100 + s * 36, 231), 30, 14)
            }
            if pose.natural == .foxEat {
                paw(&c, p(80, 230), 20, 15); paw(&c, p(120, 230), 20, 15)
                neckwear(&c); natHead(&c)
                c.draw(Text(verbatim: "🍿").font(.system(size: 50)), at: p(100, 208)); return
            }
            if [.christmas, .valentine, .feteCinema].contains(wear) { chest(&c, p(100, 157)) }
            for x in [89, 111] as [CGFloat] { foreleg(&c, [p(x, 178), p(x, 204), p(x, 228)], 9.5) }
        case .foxStand:
            brush(&c, [p(150, 164), p(196, 176), p(202, 128), p(182, 100)])
            foreleg(&c, [p(82, 180), p(86, 204), p(84, 230)], 9, far: true); foreleg(&c, [p(134, 180), p(144, 206), p(134, 230)], 11, far: true)
            let b = limb([p(76, 172), p(108, 164), p(142, 172)]) { t in 24 - 2 * sin(t * .pi) }
            fur(&c, b, rim: 11); bib(&c, b, oval(p(64, 180), 34, 48, -14)); cloth(&c, b, Path(CGRect(x: 78, y: 0, width: 50, height: 250)))
            foreleg(&c, [p(66, 184), p(65, 206), p(64, 230)], 10)
            foreleg(&c, [p(148, 178), p(160, 206), p(150, 230)], 15)
        case .foxStretch:
            brush(&c, [p(150, 166), p(188, 156), p(200, 112), p(176, 84)])
            foreleg(&c, [p(136, 176), p(146, 204), p(138, 230)], 11, far: true); foreleg(&c, [p(80, 214), p(58, 222), p(40, 230)], 9, far: true)
            let b = limb([p(80, 208), p(108, 190), p(142, 172)]) { t in 21 + 3 * t }
            fur(&c, b, rim: 11); bib(&c, b, oval(p(66, 214), 30, 40)); cloth(&c, b, Path(CGRect(x: 86, y: 0, width: 44, height: 250)))
            foreleg(&c, [p(148, 178), p(160, 206), p(152, 230)], 15)
            foreleg(&c, [p(74, 218), p(50, 230), p(26, 232)], 9.5)
        case .foxPounce:
            brush(&c, [p(148, 160), p(188, 164), p(202, 120), p(182, 88)])
            foreleg(&c, [p(84, 160), p(66, 176), p(56, 198)], 9, far: true); foreleg(&c, [p(136, 172), p(156, 190), p(158, 216)], 11, far: true)
            let b = limb([p(80, 152), p(110, 148), p(140, 164)]) { t in 23 - 1.5 * sin(t * .pi) }
            fur(&c, b, rim: 11); bib(&c, b, oval(p(68, 158), 32, 46, -20)); cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 42, height: 250)))
            foreleg(&c, [p(72, 164), p(48, 172), p(30, 188)], 9.5)
            foreleg(&c, [p(144, 172), p(170, 184), p(182, 208)], 14)
        case .foxSleep:
            let b = oval(p(114, 202), 108, 66); fur(&c, b, rim: 13); cloth(&c, b, oval(p(92, 200), 74, 120))
            fur(&c, oval(p(142, 212), 46, 40, -14), rim: 9)
            brush(&c, [p(162, 206), p(170, 246), p(114, 240), p(56, 224)])
        case .slothHang, .slothWave, .slothEat:
            let hang = pose.natural == .slothHang
            slothLimb(&c, [p(82, 148), p(70, 84), p(78, 24)], far: true); slothLimb(&c, [p(136, 148), p(152, 88), p(142, 24)], far: true)
            // Slung under the rod like a hammock, belly up
            let b = limb([p(82, 154), p(113, 164), p(144, 152)], bend: 0.4) { t in 26 + 6 * sin(t * .pi) }
            fur(&c, b, rim: 12)
            c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 5)); l.fill(oval(p(113, 134), 70, 34), with: .color(Color(hex: 0xD8BC9C))) }
            cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 46, height: 250)))
            slothLimb(&c, [p(148, 152), p(176, 92), p(164, 24)])
            if hang { slothLimb(&c, [p(88, 156), p(108, 92), p(102, 24)]) }
            neckwear(&c); natHead(&c)
            if pose.natural == .slothWave { slothLimb(&c, [p(90, 160), p(86, 208), p(50, 216)]) }
            if pose.natural == .slothEat {
                c.draw(Text(verbatim: "🍿").font(.system(size: 46)), at: p(56, 196)); slothLimb(&c, [p(92, 162), p(104, 204), p(72, 208)])
            }
            return
        case .slothSit:
            for s in [-1, 1] as [CGFloat] { slothLimb(&c, [p(100 + s * 22, 216), p(100 + s * 44, 222), p(100 + s * 62, 226)], up: true) }
            var b = Path(); b.move(to: p(100, 130)); b.addCurve(to: p(138, 206), control1: p(126, 132), control2: p(136, 172)); b.addCurve(to: p(100, 236), control1: p(140, 230), control2: p(124, 236))
            b.addCurve(to: p(62, 206), control1: p(76, 236), control2: p(60, 230)); b.addCurve(to: p(100, 130), control1: p(64, 172), control2: p(74, 132))
            fur(&c, b, rim: 12); tummy(&c, b, oval(p(100, 200), 46, 54)); cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 200, height: 214)))
            for s in [-1, 1] as [CGFloat] { slothLimb(&c, [p(100 + s * 24, 162), p(100 + s * 48, 186), p(100 + s * 30, 212)]) }
        case .slothCrawl:
            slothLimb(&c, [p(86, 208), p(72, 222), p(58, 232)], far: true); slothLimb(&c, [p(142, 208), p(158, 220), p(146, 232)], far: true)
            let b = limb([p(80, 204), p(110, 192), p(146, 204)]) { t in 25 + 3 * sin(t * .pi) }
            fur(&c, b, rim: 12); cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 46, height: 250)))
            slothLimb(&c, [p(152, 208), p(176, 218), p(168, 231)])
            neckwear(&c); natHead(&c); slothLimb(&c, [p(82, 212), p(46, 214), p(22, 230)]); return
        case .slothSleep:
            slothLimb(&c, [p(76, 130), p(58, 78), p(72, 24)], far: true); slothLimb(&c, [p(136, 130), p(152, 80), p(136, 24)], far: true)
            let b = limb([p(88, 140), p(108, 158), p(132, 140)]) { t in 31 + 3 * sin(t * .pi) }
            fur(&c, b, rim: 13); cloth(&c, b, Path(CGRect(x: 0, y: 136, width: 200, height: 100)))
            slothLimb(&c, [p(140, 146), p(172, 88), p(158, 24)]); slothLimb(&c, [p(72, 152), p(36, 94), p(50, 24)])
        }
        neckwear(&c)
        natHead(&c)
    }

    func fur(_ c: inout GraphicsContext, _ path: Path, rim: CGFloat, far: Bool = false) {
        volume(&c, path, far ? coat.base : coat.light, far ? coat.dark : coat.base, coat.dark, rim: rim)
    }
    func paw(_ c: inout GraphicsContext, _ at: P, _ w: CGFloat, _ h: CGFloat) {
        volume(&c, oval(at, w, h), Color(hex: 0x6B4A3E), coat.limb, coat.limbDark, rim: 4)
        var t = Path(); for d in [-3.6, 3.6] as [CGFloat] { t.move(to: p(at.x + d, at.y + h * 0.1)); t.addLine(to: p(at.x + d, at.y + h * 0.36)) }
        c.stroke(t, with: .color(.black.opacity(0.45)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
    }
    func foreleg(_ c: inout GraphicsContext, _ pts: [P], _ r0: CGFloat, far: Bool = false) {
        let r: (CGFloat) -> CGFloat = { t in r0 + (6.5 - r0) * min(1, t * 1.3) }
        let outer = c
        if !far, wear == .none || pose.natural != .foxSit {
            let a = p(pts[0].x + (pts[0].x - pts[1].x) * 0.4, pts[0].y + (pts[0].y - pts[1].y) * 0.4), b = mix(pts[0], pts[1], 0.45)
            c.clipToLayer { $0.fill(Path(CGRect(x: -20, y: 0, width: 260, height: 270)), with: .linearGradient(Gradient(colors: [.clear, .black]), startPoint: a, endPoint: b)) }
        }
        defer { c = outer }
        let all = limb(pts, bend: 0.5, r)
        volume(&c, all, far ? coat.base : coat.light, far ? Color(hex: 0xD4600C) : coat.base, coat.dark, rim: 6, joint: (pts[0], pts[1]))
        c.drawLayer { l in l.clip(to: all); l.addFilter(.blur(radius: 2.4)); l.fill(limb(pts, from: 0.55, to: 1, bend: 0.5) { r($0) + 2 }, with: .linearGradient(Gradient(colors: [coat.limb, coat.limbDark]), startPoint: pts[1], endPoint: pts[2])) }
        paw(&c, p(pts[2].x - 1.5, pts[2].y + 1), 19, 13)
    }
    func slothLimb(_ c: inout GraphicsContext, _ pts: [P], far: Bool = false, up: Bool = false) {
        let all = limb(pts, bend: 0.5) { t in 12.5 - 3 * t }
        volume(&c, all, far ? coat.base : coat.light, far ? Color(hex: 0x6F523B) : coat.base, coat.dark, rim: 7, joint: far ? nil : (pts[0], pts[1]))
        claws(&c, pts[2], up ? -.pi / 2 + (pts[2].x - 100) * 0.006 : atan2(pts[2].y - pts[1].y, pts[2].x - pts[1].x), 9.5)
    }
    func brush(_ c: inout GraphicsContext, _ pts: [P], _ fat: CGFloat = 1) {
        let r: (CGFloat) -> CGFloat = { t in t < 0.6 ? 6 + 12 * sin(t / 0.6 * .pi / 2) : 0.6 + 17.4 * pow(max(0, 1 - pow((t - 0.6) / 0.4, 1.6)), 0.8) }
        let all = limb(pts) { r($0) * fat }
        volume(&c, all, coat.light, coat.base, coat.dark, rim: 10, joint: pose.asleep ? (pts[0], pts[1]) : nil)
        c.drawLayer { l in l.clip(to: all); l.addFilter(.blur(radius: 1.6)); l.fill(limb(pts, from: 0.84, to: 1) { _ in 22 * fat }, with: .color(Color(hex: 0xFAEBD8))) }
    }
    func bib(_ c: inout GraphicsContext, _ body: Path, _ area: Path) {
        c.drawLayer { l in l.clip(to: body); l.addFilter(.blur(radius: 2.4)); l.fill(area, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF3E2), Color(hex: 0xE8D2B8)]), startPoint: p(0, area.boundingRect.minY), endPoint: p(0, area.boundingRect.maxY))) }
    }
    func tummy(_ c: inout GraphicsContext, _ body: Path, _ area: Path) {
        c.drawLayer { l in l.clip(to: body); l.addFilter(.blur(radius: 3)); l.fill(area, with: .color(Color(hex: 0xD2B493))) }
    }
    /// A pet's jumper: a band of cloth round the body, trimmed at both ends.
    func cloth(_ c: inout GraphicsContext, _ body: Path, _ band: Path) {
        guard let w = wear.cloth else { return }
        let outer = c
        c.clip(to: band)
        volume(&c, body, Color(hex: w.0), Color(hex: w.1), Color(hex: w.2), rim: 10)
        pattern(&c, body, sleeve: ![.birthday, .winter].contains(wear))
        c.drawLayer { l in l.clip(to: body); l.stroke(band, with: .color(Color(hex: trim)), lineWidth: 8) }
        c = outer
    }
    func neckwear(_ c: inout GraphicsContext) { if wear != .none, wear != .halloween { collar(&c) } }

    // MARK: A cuter sloth

    func cuteSloth(_ c: inout GraphicsContext) {
        let hair = Color(hex: 0x7B5B42), dark = Color(hex: 0x4A3426)
        // A wide round head, chubby at the cheeks, with a tuft of hair
        var h = Path(); h.move(to: p(0, -33))
        h.addCurve(to: p(39, 6), control1: p(23, -33), control2: p(38, -16)); h.addCurve(to: p(0, 33), control1: p(40, 24), control2: p(20, 33))
        h.addCurve(to: p(-39, 6), control1: p(-20, 33), control2: p(-40, 24)); h.addCurve(to: p(0, -33), control1: p(-38, -16), control2: p(-23, -33))
        for (x, y, r) in [(-7, -40, 5.5), (1, -43, 6.5), (8, -39, 5)] as [(CGFloat, CGFloat, CGFloat)] {
            var t = Path(); t.move(to: p(x * 0.4 - r, -29)); t.addQuadCurve(to: p(x * 1.3, y), control: p(x - r * 0.8, -36)); t.addQuadCurve(to: p(x * 0.4 + r, -29), control: p(x + r, -34)); t.closeSubpath()
            c.fill(t, with: .color(hair))
        }
        volume(&c, h, Color(hex: 0xB08B6B), Color(hex: 0x93715A), Color(hex: 0x5E4431), rim: 8)
        // The pale face, heart-shaped over the brow
        var f = Path(); f.move(to: p(0, -13))
        f.addCurve(to: p(32, 7), control1: p(9, -24), control2: p(31, -18)); f.addCurve(to: p(0, 29), control1: p(33, 21), control2: p(17, 29))
        f.addCurve(to: p(-32, 7), control1: p(-17, 29), control2: p(-33, 21)); f.addCurve(to: p(0, -13), control1: p(-31, -18), control2: p(-9, -24))
        volume(&c, f, Color(hex: 0xFFF6E6), Color(hex: 0xF3E2C8), Color(hex: 0xCDB08E), rim: 4)
        for s in [-1, 1] as [CGFloat] {
            // Soft drooping patches
            var q = Path(); q.move(to: p(s * 7, -1)); q.addCurve(to: p(s * 30, 13), control1: p(s * 11, -14), control2: p(s * 27, -8)); q.addCurve(to: p(s * 7, -1), control1: p(s * 24, 17), control2: p(s * 6, 15))
            c.fill(q, with: .color(Color(hex: 0x7A5A44)))
            // Big shining eyes
            if pose.asleep {
                var l = Path(); l.move(to: p(s * 16 - 6.5, 2)); l.addQuadCurve(to: p(s * 16 + 6.5, 2), control: p(s * 16, 9.5))
                c.stroke(l, with: .color(Color(hex: 0xFFF1DC)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            } else {
                c.fill(oval(p(s * 16, 2), 14, 15.5), with: .color(Color(hex: 0x150D09)))
                c.fill(oval(p(s * 16, 6), 9, 5), with: .color(Color(hex: 0x6B452E).opacity(0.8)))
                c.fill(oval(p(s * 16 - 2.4, -1.6), 5.2, 5.6), with: .color(.white)); c.fill(oval(p(s * 16 + 3, 5), 2.4, 2.4), with: .color(.white.opacity(0.9)))
            }
            c.drawLayer { l in l.addFilter(.blur(radius: 1.8)); l.fill(oval(p(s * 22, 17.5), 11, 6.5), with: .color(Color(hex: 0xF58F86).opacity(0.65))) }
        }
        volume(&c, oval(p(0, 10.5), 12, 8), Color(hex: 0x6A4A3A), dark, Color(hex: 0x24160E), rim: 2.5)
        c.fill(oval(p(-1.6, 8.6), 4, 2), with: .color(.white.opacity(0.55)))
        var m = Path(); m.move(to: p(-7.5, 17)); m.addQuadCurve(to: p(0, 17.5), control: p(-3.5, 22.5)); m.addQuadCurve(to: p(7.5, 17), control: p(3.5, 22.5))
        c.stroke(m, with: .color(dark), style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }
}
