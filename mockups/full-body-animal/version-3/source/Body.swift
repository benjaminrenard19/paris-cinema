import SwiftUI

typealias P = CGPoint
func p(_ x: CGFloat, _ y: CGFloat) -> P { P(x: x, y: y) }
func mix(_ a: P, _ b: P, _ t: CGFloat) -> P { p(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t) }

/// A full body in a 200 × 250 box, feet at y = 236.
struct BodyPose {
    var head = p(100, 66), tilt = 0.0
    var neck = p(100, 98), hip = p(100, 176)
    var shoulders = (p(77, 113), p(123, 113))
    var elbows = (p(62, 136), p(138, 136)), hands = (p(66, 164), p(134, 164))
    var armInFront = (true, true)         // in front of the head
    var armBehind = (false, false)        // behind the torso
    var hips = (p(86, 176), p(114, 176))
    var knees = (p(82, 202), p(118, 202)), feet = (p(82, 226), p(118, 226))
    var soles = false                      // sitting: the feet show their soles
    var tail = [p(116, 178), p(168, 190), p(178, 140), p(160, 108)]
    var tailInFront = false
    var asleep = false, curled = false
    var hanging = false
    var prop: String? = nil
    /// Held in the right-hand paw: the emoji, its size, its offset from the paw.
    /// On four legs (or hanging by all four), as the real animal.
    var natural: Natural? = nil
    var held: (String, CGFloat, P)? = nil

    static let stand = BodyPose()
    static let wave: BodyPose = { var b = BodyPose(); b.tilt = 6; b.elbows.1 = p(152, 110); b.hands.1 = p(160, 74)
        b.elbows.0 = p(55, 138); b.hands.0 = p(72, 168); b.tail = [p(112, 180), p(40, 206), p(22, 160), p(38, 122)]; return b }()
    static let hang: BodyPose = { var b = BodyPose(); b.hanging = true; b.head = p(100, 92); b.neck = p(100, 122); b.hip = p(100, 194)
        b.shoulders = (p(78, 136), p(122, 136)); b.elbows = (p(44, 80), p(156, 80)); b.hands = (p(58, 16), p(142, 16)); b.armInFront = (false, false); b.armBehind = (true, true)
        b.hips = (p(87, 192), p(113, 192)); b.knees = (p(80, 214), p(120, 214)); b.feet = (p(86, 236), p(114, 236))
        b.tail = [p(108, 196), p(150, 206), p(172, 214), p(168, 170)]; return b }()
    static let sit: BodyPose = { var b = BodyPose(); b.head = p(100, 90); b.neck = p(100, 122); b.hip = p(100, 206)
        b.shoulders = (p(77, 137), p(123, 137)); b.elbows = (p(60, 162), p(140, 162)); b.hands = (p(84, 190), p(116, 190))
        b.hips = (p(82, 208), p(118, 208)); b.knees = (p(52, 206), p(148, 206)); b.feet = (p(46, 222), p(154, 222)); b.soles = true
        b.tail = [p(120, 214), p(196, 226), p(192, 170), p(174, 140)]; b.prop = "🍿"; return b }()
    static let eat: BodyPose = { var b = sit; b.tilt = -5; b.elbows.1 = p(152, 150); b.hands.1 = p(126, 116); b.held = ("🍿", 0.1, p(0, 0)); return b }()
    static let jump: BodyPose = { var b = BodyPose(); b.head = p(100, 58); b.neck = p(100, 90); b.hip = p(100, 164); b.tilt = -6
        b.shoulders = (p(77, 105), p(123, 105)); b.elbows = (p(48, 100), p(152, 100)); b.hands = (p(30, 60), p(170, 60))
        b.hips = (p(86, 164), p(114, 164)); b.knees = (p(56, 178), p(144, 178)); b.feet = (p(66, 206), p(136, 208))
        b.tail = [p(112, 168), p(140, 222), p(186, 206), p(188, 150)]; return b }()
    /// Hugging itself, shivering
    static let shiver: BodyPose = { var b = BodyPose(); b.elbows = (p(56, 140), p(144, 140)); b.hands = (p(108, 140), p(92, 150)); b.tilt = 4; b.knees = (p(88, 204), p(112, 204)); b.feet = (p(88, 226), p(112, 226))
        b.tail = [p(116, 180), p(174, 206), p(172, 160), p(146, 140)]; return b }()
    /// One paw up, holding something; the other on the hip
    static func holding(_ e: String, _ size: CGFloat, _ d: P, hand: P = p(150, 122), tilt: Double = 5) -> BodyPose { var b = BodyPose.wave; b.held = (e, size, d); b.elbows.1 = p(148, 142); b.hands.1 = hand; b.tilt = tilt; return b }
    static let sleep: BodyPose = { var b = BodyPose(); b.curled = true; b.asleep = true; b.head = p(62, 186); b.tilt = -10
        b.tail = [p(176, 200), p(178, 246), p(116, 240), p(58, 220)]; b.tailInFront = true; return b }()
}

enum Wear: String, CaseIterable {
    case none, winter, spring, summer, autumn, christmas, halloween, newYear, valentine, bastille, birthday, cannes, awards, feteCinema, pyjamas
    var hat: Outfit? {
        switch self {
        case .none, .winter, .pyjamas, .autumn: nil
        case .spring: .flower
        case .summer: .sunglasses
        case .christmas: .santa
        case .halloween: .witch
        case .newYear: .topHat
        case .valentine: .bow
        case .bastille: .beret
        case .birthday: .party
        case .cannes: .starGlasses
        case .awards: nil
        case .feteCinema: nil
        }
    }
    /// Cloth colours: light, base, dark.
    var cloth: (UInt32, UInt32, UInt32)? {
        switch self {
        case .none: nil
        case .winter: (0x5F9BD8, 0x2F6DB4, 0x173F75)
        case .spring: (0xFFE27A, 0xF6C22E, 0xB98508)
        case .summer: (0x4FD0C6, 0x17A39B, 0x0A6A68)
        case .autumn: (0xB5563A, 0x8E3522, 0x571B10)
        case .christmas: (0x3F9A5C, 0x1F7440, 0x0D4524)
        case .halloween: (0x6A44A8, 0x46297C, 0x22113F)
        case .newYear: (0x44506E, 0x232C46, 0x0E1322)
        case .valentine: (0xFFA6C4, 0xF2749F, 0xB53E6B)
        case .bastille: (0xFFFFFF, 0xF0F1F6, 0xB4B9CC)
        case .birthday: (0x8C7BFF, 0x5F4BE0, 0x36269A)
        case .cannes: (0xFFFFFF, 0xF1EDE4, 0xBDB4A2)
        case .awards: (0x3B3F4C, 0x1C1E27, 0x07080C)
        case .feteCinema: (0xE2434F, 0xB81E2C, 0x6F0C17)
        case .pyjamas: (0xA9C4F2, 0x7B9CDC, 0x4867A8)
        }
    }
    var jacket: Bool { [.newYear, .cannes, .awards].contains(self) }
    var shortSleeves: Bool { [.summer, .birthday].contains(self) }
}

struct FullBody: View {
    enum Kind { case fox, sloth }
    let kind: Kind
    var pose = BodyPose.stand
    var wear = Wear.none
    var popcorn = true
    var bodyScale: CGFloat = 0.76
    var oldHead = false
    var oldFox = false

    struct Coat { let light, base, dark, belly, limb, limbDark: Color }
    var coat: Coat {
        kind == .fox
            ? Coat(light: Color(hex: 0xFFA02A), base: Color(hex: 0xF27A12), dark: Color(hex: 0xB9430A), belly: Color(hex: 0xF0DDC6), limb: Color(hex: 0x4A332B), limbDark: Color(hex: 0x1F1512))
            : Coat(light: Color(hex: 0xA98566), base: Color(hex: 0x8A6A4F), dark: Color(hex: 0x553C2A), belly: Color(hex: 0xC2A283), limb: Color(hex: 0x7A5B43), limbDark: Color(hex: 0x4A3323))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { ctx, size in
                var c = ctx
                c.scaleBy(x: size.width / 200, y: size.width / 200)
                if pose.natural != nil { natural(&c); return }
                place(&c); draw(&c)
            }
        }
        .aspectRatio(200 / 250, contentMode: .fit)
        .overlay { GeometryReader { g in hat(g.size.width / 200) } }
        .overlay {
            // Hands that pass in front of the face
            Canvas { ctx, size in
                var c = ctx
                c.scaleBy(x: size.width / 200, y: size.width / 200)
                guard pose.natural == nil else { return }
                place(&c); shrink(&c); front(&c)
            }
        }
        .accessibilityHidden(true)
    }

    /// Where the smaller body leaves the whole figure: back on the ground, or up to the rod, and a little larger.
    var pivot: P { pose.curled ? p(66, 214) : pose.neck }
    var anchor: P { pose.hanging ? p(100, 16) : p(100, 236) }
    var grow: CGFloat { bodyScale == 1 ? 1 : 1.12 }
    var lift: CGFloat { (anchor.y - pivot.y) * (1 - bodyScale) }
    func place(_ c: inout GraphicsContext) {
        c.translateBy(x: anchor.x, y: anchor.y); c.scaleBy(x: grow, y: grow); c.translateBy(x: -anchor.x, y: -anchor.y + lift)
    }
    func shrink(_ c: inout GraphicsContext) {
        c.translateBy(x: pivot.x, y: pivot.y); c.scaleBy(x: bodyScale, y: bodyScale); c.translateBy(x: -pivot.x, y: -pivot.y)
    }

    // MARK: Drawing tools

    /// A soft, rounded volume, like the emojis: light from the top left, a darker rim.
    func volume(_ c: inout GraphicsContext, _ path: Path, _ l: Color, _ b: Color, _ d: Color, rim: CGFloat = 9, joint: (P, P)? = nil) {
        let r = path.boundingRect
        c.fill(path, with: .radialGradient(Gradient(colors: [l, b]), center: p(r.minX + r.width * 0.4, r.minY + r.height * 0.3), startRadius: 0, endRadius: max(r.width, r.height) * 0.7))
        c.drawLayer { layer in
            layer.clip(to: path)
            layer.addFilter(.blur(radius: rim * 0.42))
            let shade: GraphicsContext.Shading = joint.map { .linearGradient(Gradient(stops: [.init(color: d.opacity(0), location: 0.12), .init(color: d.opacity(0.75), location: 0.6)]), startPoint: $0.0, endPoint: $0.1) } ?? .color(d.opacity(0.75))
            layer.stroke(path.offsetBy(dx: -1, dy: -1.5), with: shade, lineWidth: rim)
        }
    }

    func oval(_ c: P, _ w: CGFloat, _ h: CGFloat, _ deg: Double = 0) -> Path {
        Path(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
            .applying(CGAffineTransform(rotationAngle: deg * .pi / 180)).applying(CGAffineTransform(translationX: c.x, y: c.y))
    }

    /// A limb through its joint, from `from` to `to` (0…1), its thickness given along the way.
    func limb(_ pts: [P], from: CGFloat = 0, to: CGFloat = 1, bend: CGFloat = 0.62, flat: Bool = false, _ radius: (CGFloat) -> CGFloat) -> Path {
        func at(_ t: CGFloat) -> P {
            if pts.count == 4 {
                let u = 1 - t, a = u * u * u, b = 3 * u * u * t, d = 3 * u * t * t, e = t * t * t
                return p(a * pts[0].x + b * pts[1].x + d * pts[2].x + e * pts[3].x, a * pts[0].y + b * pts[1].y + d * pts[2].y + e * pts[3].y)
            }
            let m = mix(pts[0], pts[2], 0.5), q = p(pts[1].x + (pts[1].x - m.x) * bend, pts[1].y + (pts[1].y - m.y) * bend)
            return mix(mix(pts[0], q, t), mix(q, pts[2], t), t)
        }
        var left: [P] = [], right: [P] = []
        let n = 22
        for i in 0...n {
            let t = from + (to - from) * CGFloat(i) / CGFloat(n), o = at(t), a = at(max(0, t - 0.01)), b = at(min(1, t + 0.01))
            let dx = b.x - a.x, dy = b.y - a.y, len = max(0.001, hypot(dx, dy)), r = radius(t)
            left.append(p(o.x - dy / len * r, o.y + dx / len * r)); right.append(p(o.x + dy / len * r, o.y - dx / len * r))
        }
        var path = Path()
        path.addLines(left + right.reversed()); path.closeSubpath()
        if flat { return from > 0 ? path : path.union(oval(at(from), radius(from) * 2, radius(from) * 2)) }
        let a = at(from), b = at(to), ra = radius(from), rb = radius(to)
        return path.union(oval(a, ra * 2, ra * 2)).union(oval(b, rb * 2, rb * 2))
    }

    var torso: Path { torso(0) }
    func torso(_ g: CGFloat) -> Path {
        let a = pose.neck, b = pose.hip, fox = kind == .fox
        let ws: CGFloat = (fox ? 25 : 28) + g, wb: CGFloat = (fox ? 29 : 34) + g, y = b.y - a.y, bottom = b.y + 14
        var t = Path()
        t.move(to: p(a.x, a.y - 6))
        t.addCurve(to: p(b.x + wb, a.y + y * 0.74), control1: p(a.x + ws + 8, a.y - 6), control2: p(b.x + wb - 1, a.y + y * 0.34))
        t.addCurve(to: p(b.x, bottom), control1: p(b.x + wb + 1, bottom - 8), control2: p(b.x + wb * 0.6, bottom))
        t.addCurve(to: p(b.x - wb, a.y + y * 0.74), control1: p(b.x - wb * 0.6, bottom), control2: p(b.x - wb - 1, bottom - 8))
        t.addCurve(to: p(a.x, a.y - 6), control1: p(b.x - wb + 1, a.y + y * 0.34), control2: p(a.x - ws - 8, a.y - 6))
        return t
    }

    // MARK: The parts, back to front

    func draw(_ c: inout GraphicsContext) {
        let whole = c
        shrink(&c)
        if pose.curled { curled(&c); c = whole; head(&c); return }
        if !pose.tailInFront { tail(&c) }
        if wear == .halloween { cape(&c) }
        if pose.armBehind.0 { arm(&c, 0) }
        if pose.armBehind.1 { arm(&c, 1) }
        if !pose.soles { leg(&c, 0); leg(&c, 1) }
        let t = torso
        volume(&c, t, coat.light, coat.base, coat.dark, rim: 11)
        belly(&c, t)
        clothes(&c, t)
        if pose.soles { leg(&c, 0); leg(&c, 1) }
        // The head's shadow on the chest
        c.drawLayer { l in
            l.clip(to: t); l.addFilter(.blur(radius: 5))
            l.fill(oval(p(pose.head.x, pose.head.y + 25), 60, 26), with: .color(.black.opacity(0.35)))
        }
        collar(&c)
        if pose.prop != nil, popcorn { c.draw(Text(verbatim: "🍿").font(.system(size: 46)), at: p(pose.hip.x, pose.hip.y - 10)) }
        if !pose.armInFront.0, !pose.armBehind.0 { arm(&c, 0) }
        if !pose.armInFront.1, !pose.armBehind.1 { arm(&c, 1) }
        if !handOverFace(0), pose.armInFront.0 { arm(&c, 0) }
        if !handOverFace(1), pose.armInFront.1 { arm(&c, 1) }
        c = whole
        head(&c)
    }

    func handOverFace(_ i: Int) -> Bool {
        let h = i == 0 ? pose.hands.0 : pose.hands.1
        return !pose.curled && !pose.armBehind.0 && hypot(h.x - pose.head.x, h.y - pose.head.y) < 56
    }
    func front(_ c: inout GraphicsContext) {
        if handOverFace(0) { arm(&c, 0) }
        if handOverFace(1) { arm(&c, 1) }
    }

    func belly(_ c: inout GraphicsContext, _ t: Path) {
        let a = pose.neck, b = pose.hip, y = b.y - a.y
        c.drawLayer { l in
            l.clip(to: t); l.addFilter(.blur(radius: 1.4))
            if kind == .fox {
                // The white bib, down to the belly
                var bib = Path()
                bib.move(to: p(a.x - 13, a.y - 4))
                bib.addCurve(to: p(b.x, b.y + 10), control1: p(a.x - 22, a.y + y * 0.5), control2: p(b.x - 20, b.y + 6))
                bib.addCurve(to: p(a.x + 13, a.y - 4), control1: p(b.x + 20, b.y + 6), control2: p(a.x + 22, a.y + y * 0.5))
                l.fill(bib, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF3E2), Color(hex: 0xE3CBB0)]), startPoint: a, endPoint: b))
            } else {
                l.fill(oval(p(b.x, a.y + y * 0.66), 42, y * 0.86), with: .radialGradient(Gradient(colors: [Color(hex: 0xC9AA8B), Color(hex: 0xAD8B6D)]), center: p(b.x - 4, a.y + y * 0.5), startRadius: 0, endRadius: 40))
            }
        }
    }

    func tail(_ c: inout GraphicsContext) {
        guard kind == .fox else { return }
        let r: (CGFloat) -> CGFloat = { t in t < 0.62 ? 6 + 13 * sin(t / 0.62 * .pi / 2) : 0.6 + 18.4 * pow(max(0, 1 - pow((t - 0.62) / 0.38, 1.6)), 0.8) }
        let all = limb(pose.tail, r)
        volume(&c, all, coat.light, coat.base, coat.dark, rim: 10, joint: pose.curled ? (pose.tail[0], p(150, 240)) : nil)
        c.drawLayer { l in
            l.clip(to: all); l.addFilter(.blur(radius: 1.2))
            let tip = limb(pose.tail, from: 0.84, to: 1) { _ in 22 }
            l.fill(tip, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF6E8), Color(hex: 0xDCC3A6)]), startPoint: p(tip.boundingRect.minX, tip.boundingRect.minY), endPoint: p(tip.boundingRect.maxX, tip.boundingRect.maxY)))
        }
    }

    func arm(_ c: inout GraphicsContext, _ i: Int) {
        let pts = i == 0 ? [pose.shoulders.0, pose.elbows.0, pose.hands.0] : [pose.shoulders.1, pose.elbows.1, pose.hands.1]
        let k: CGFloat = kind == .fox ? 1 : 1.12
        if i == 1, let h = pose.held { c.draw(Text(verbatim: h.0).font(.system(size: h.1)), at: p(pts[2].x + h.2.x, pts[2].y + h.2.y - (kind == .fox ? 5 : 13))) }
        let r: (CGFloat) -> CGFloat = { t in (10.5 - 2 * t + (t > 0.86 ? (t - 0.86) * 9 : 0)) * k }
        let whole = limb(pts, r)
        volume(&c, whole, coat.light, coat.base, coat.dark, rim: 6, joint: (pts[0], pts[1]))
        let hand = pts[2], q = pts[1], ang = atan2(hand.y - q.y, hand.x - q.x)
        if kind == .fox {
            c.drawLayer { l in
                l.clip(to: whole); l.addFilter(.blur(radius: 2.6))
                l.fill(limb(pts, from: 0.72, to: 1) { r($0) + 2 }, with: .linearGradient(Gradient(colors: [coat.limb, coat.limbDark]), startPoint: mix(pts[0], hand, 0.5), endPoint: hand))
            }
            volume(&c, oval(p(hand.x, hand.y), 23, 20, Double(ang) * 180 / .pi), Color(hex: 0x6B4A3E), coat.limb, coat.limbDark, rim: 5)
            var toes = Path()
            for s in [-4, 4] as [CGFloat] {
                let o = p(hand.x + cos(ang) * 5 - sin(ang) * s, hand.y + sin(ang) * 5 + cos(ang) * s)
                toes.move(to: o); toes.addLine(to: p(o.x + cos(ang) * 5, o.y + sin(ang) * 5))
            }
            c.stroke(toes, with: .color(.black.opacity(0.5)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        } else { claws(&c, hand, ang, r(1)) }
        if let w = wear.cloth {
            let end: CGFloat = wear.shortSleeves ? 0.42 : 0.74
            let sleeve = limb(pts, from: 0, to: end, flat: true) { r($0) + 2.4 }
            volume(&c, sleeve, Color(hex: w.0), Color(hex: w.1), Color(hex: w.2), rim: 6, joint: (pts[0], pts[1]))
            pattern(&c, sleeve, sleeve: true)
            if !wear.jacket {
                let cuff = limb(pts, from: end - 0.08, to: end + 0.01, flat: true) { r($0) + 3 }
                c.fill(cuff, with: .color(Color(hex: trim)))
            } else {
                c.fill(limb(pts, from: end - 0.01, to: end + 0.055, flat: true) { r($0) + 1.4 }, with: .color(.white))
            }
        }
    }

    /// Three long claws, curled over the rod when it hangs.
    func claws(_ c: inout GraphicsContext, _ at: P, _ ang: CGFloat, _ r: CGFloat) {
        var k = Path()
        for s in [-0.55, 0, 0.55] as [CGFloat] {
            let o = p(at.x + cos(ang) * r * 0.55 + cos(ang + .pi / 2) * r * s, at.y + sin(ang) * r * 0.55 + sin(ang + .pi / 2) * r * s)
            k.move(to: o)
            k.addQuadCurve(to: p(o.x + cos(ang) * 11, o.y + sin(ang) * 11), control: p(o.x + cos(ang - 0.5) * 7, o.y + sin(ang - 0.5) * 7))
        }
        c.stroke(k, with: .color(Color(hex: 0xA58C6E)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        c.stroke(k, with: .color(Color(hex: 0xEDE0CA)), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
    }

    func leg(_ c: inout GraphicsContext, _ i: Int) {
        let pts = i == 0 ? [pose.hips.0, pose.knees.0, pose.feet.0] : [pose.hips.1, pose.knees.1, pose.feet.1]
        let r: (CGFloat) -> CGFloat = { t in 15 - 5.5 * t }
        let whole = limb(pts, r), foot = pts[2], out: CGFloat = i == 0 ? -1 : 1
        volume(&c, whole, coat.light, coat.base, coat.dark, rim: 7, joint: (pts[0], pts[1]))
        if kind == .fox {
            c.drawLayer { l in
                l.clip(to: whole); l.addFilter(.blur(radius: 2.6))
                l.fill(limb(pts, from: 0.68, to: 1) { r($0) + 2 }, with: .linearGradient(Gradient(colors: [coat.limb, coat.limbDark]), startPoint: mix(pts[0], foot, 0.55), endPoint: foot))
            }
        }
        if wear == .pyjamas || wear.jacket, let w = wear.cloth {
            let trouser = limb(pts, from: 0, to: wear.jacket ? 0.9 : 0.72, flat: true) { r($0) + 2.4 }
            volume(&c, trouser, Color(hex: w.0), Color(hex: w.1), Color(hex: w.2), rim: 6)
            pattern(&c, trouser, sleeve: true)
        }
        let fl = kind == .fox ? Color(hex: 0x5C4036) : coat.light, fb = kind == .fox ? coat.limb : coat.base, fd = kind == .fox ? coat.limbDark : coat.dark
        if kind == .sloth {
            let ang: CGFloat = pose.soles ? -.pi / 2 + out * 0.3 : pose.hanging ? .pi / 2 : .pi / 2 - out * 0.35
            let f = pose.soles ? oval(p(foot.x + out, foot.y - 2), 25, 29, Double(out) * 14) : oval(p(foot.x + out * 1.5, foot.y), 22, 18)
            claws(&c, p(foot.x + out * (pose.soles ? 3 : 2), foot.y + (pose.soles ? -9 : 2)), ang, 9)
            volume(&c, f, pose.soles ? fl : fb, fb, fd, rim: 4)
            if pose.soles { c.fill(oval(p(foot.x + out, foot.y - 1), 13, 17, Double(out) * 14), with: .color(Color(hex: 0x6A4E3A))) }
        } else if pose.soles {
            // Seen from below: the pads
            let sole = oval(p(foot.x + out * 1, foot.y - 2), 27, 31, Double(out) * 14)
            volume(&c, sole, fl, fb, fd, rim: 6)
            let pad = kind == .fox ? Color(hex: 0xD9A08C) : Color(hex: 0x5A4232)
            c.fill(oval(p(foot.x + out, foot.y + 3), 13, 11), with: .color(pad))
            for d in [-7.5, 0, 7.5] as [CGFloat] { c.fill(oval(p(foot.x + out * 2 + d, foot.y - 8 - (d == 0 ? 2.5 : 0)), 5.4, 6.4), with: .color(pad)) }
        } else {
            let f = pose.hanging ? oval(p(foot.x, foot.y - 1), 19, 22) : oval(p(foot.x + out * 3, foot.y + 2), 27, 17)
            volume(&c, f, fl, fb, fd, rim: 5)
            var toes = Path()
            for d in [-4, 4] as [CGFloat] {
                let x = foot.x + (pose.hanging ? 0 : out * 4) + d, y = foot.y + (pose.hanging ? 4 : 3)
                toes.move(to: p(x, y)); toes.addLine(to: p(x, y + 5))
            }
            c.stroke(toes, with: .color(.black.opacity(0.4)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
    }

    // MARK: Clothes

    var trim: UInt32 {
        switch wear {
        case .winter: 0xF4F7FC
        case .spring: 0xFFFFFF
        case .summer: 0xFFE07A
        case .autumn: 0xE8B25A
        case .christmas: 0xF7F2E6
        case .halloween: 0xFF9A2E
        case .valentine: 0xFFE3EC
        case .bastille: 0x1F3FA0
        case .birthday: 0xFFD54A
        case .feteCinema: 0xE8B931
        case .pyjamas: 0xFFFFFF
        default: 0xFFFFFF
        }
    }

    func clothes(_ c: inout GraphicsContext, _ t: Path) {
        guard let w = wear.cloth else { return }
        let a = pose.neck, b = pose.hip, y = b.y - a.y, hem = a.y + y * 1.13
        // The garment follows the torso, slightly wider, down to its hem
        let g = torso(2.6)
        var below = Path()
        below.move(to: p(0, 0)); below.addLine(to: p(200, 0)); below.addLine(to: p(200, hem - 5))
        below.addQuadCurve(to: p(0, hem - 5), control: p(100, hem + 13)); below.closeSubpath()
        let outer = c
        c.clip(to: below)
        volume(&c, g, Color(hex: w.0), Color(hex: w.1), Color(hex: w.2), rim: 9)
        pattern(&c, g, sleeve: false)
        c.drawLayer { l in
            l.clip(to: g)
            var h = Path(); h.move(to: p(0, hem - 7)); h.addQuadCurve(to: p(200, hem - 7), control: p(100, hem + 11))
            if !wear.jacket { l.stroke(h, with: .color(Color(hex: trim)), lineWidth: 5) }
            if wear.jacket {
                // Shirt front, lapels and a button
                var v = Path(); v.move(to: p(a.x - 13, a.y - 6)); v.addLine(to: p(a.x, a.y + y * 0.62)); v.addLine(to: p(a.x + 13, a.y - 6)); v.closeSubpath()
                l.fill(v, with: .color(wear == .cannes ? Color(hex: 0x22242E) : .white))
                for s in [-1, 1] as [CGFloat] {
                    var lap = Path()
                    lap.move(to: p(a.x + s * 11, a.y - 6)); lap.addLine(to: p(a.x + s * 24, a.y + y * 0.2)); lap.addLine(to: p(a.x + s * 16, a.y + y * 0.27))
                    lap.addLine(to: p(a.x, a.y + y * 0.64)); lap.closeSubpath()
                    l.fill(lap, with: .color(wear == .newYear ? Color(hex: 0xE8B931) : wear == .cannes ? Color(hex: 0xD9D2C2) : Color(hex: 0x4B5062)))
                }
                var split = Path(); split.move(to: p(a.x, a.y + y * 0.62)); split.addLine(to: p(a.x, hem + 6))
                l.stroke(split, with: .color(.black.opacity(0.35)), lineWidth: 1.4)
                l.fill(oval(p(a.x + 4, a.y + y * 0.72), 4.5, 4.5), with: .color(wear == .cannes ? Color(hex: 0x22242E) : Color(hex: 0xE8B931)))
                // A white pocket square
                var sq = Path(); sq.addLines([p(a.x + 17, a.y + y * 0.42), p(a.x + 20, a.y + y * 0.33), p(a.x + 24, a.y + y * 0.42)]); sq.closeSubpath()
                l.fill(sq, with: .color(wear == .cannes ? Color(hex: 0xC8202F) : .white))
            }
        }
        c = outer
        chest(&c, p(b.x, a.y + y * (pose.prop == nil ? 0.55 : 0.42)))
    }

    /// What's knitted or printed on the front.
    func chest(_ c: inout GraphicsContext, _ o: P) {
        switch wear {
        case .christmas: c.draw(Text(verbatim: "🎄").font(.system(size: 27)), at: o)
        case .valentine: c.fill(heart(o, 24), with: .color(Color(hex: 0xD61F4F)))
        case .birthday: c.fill(star(o, 14), with: .color(Color(hex: 0xFFD54A)))
        case .feteCinema:
            for dx in [-9, 9] as [CGFloat] { for dy in [-14, 0, 14] as [CGFloat] { c.fill(oval(p(o.x + dx, o.y + dy), 5.5, 5.5), with: .color(Color(hex: 0xF3CB55))) } }
        case .pyjamas, .spring, .autumn:
            var l = Path(); l.move(to: p(o.x, o.y - 26)); l.addLine(to: p(o.x, o.y + 32))
            c.stroke(l, with: .color(.black.opacity(0.25)), lineWidth: 1.4)
            for dy in [-10, 5, 20] as [CGFloat] { c.fill(oval(p(o.x + (wear == .spring ? 5 : 0), o.y + dy), 5, 5), with: .color(wear == .spring ? Color(hex: 0x8A5A12) : Color(hex: trim))) }
        default: break
        }
    }

    func pattern(_ c: inout GraphicsContext, _ g: Path, sleeve: Bool) {
        let r = g.boundingRect
        c.drawLayer { l in
            l.clip(to: g)
            switch wear {
            case .winter:
                // Nordic knit: a white band with dots
                guard !sleeve else { return }
                let y = pose.neck.y + (pose.hip.y - pose.neck.y) * 0.48
                var z = Path(); z.move(to: p(r.minX - 4, y))
                var x = r.minX - 4, up = true
                while x < r.maxX + 6 { x += 6; z.addLine(to: p(x, y + (up ? -7 : 0))); up.toggle() }
                l.stroke(z, with: .color(.white), style: StrokeStyle(lineWidth: 2.6, lineJoin: .round))
                l.stroke(z.offsetBy(dx: 0, dy: 13), with: .color(.white), style: StrokeStyle(lineWidth: 2.6, lineJoin: .round))
                var xx = r.minX; while xx < r.maxX { l.fill(oval(p(xx, y + 2.6), 3, 3), with: .color(Color(hex: 0xFFB7B0))); xx += 6 }
            case .bastille:
                var y = r.minY + 6
                while y < r.maxY { var s = Path(); s.move(to: p(r.minX, y)); s.addQuadCurve(to: p(r.maxX, y), control: p(r.midX, y + (sleeve ? 2 : 7))); l.stroke(s, with: .color(Color(hex: 0x1F3FA0)), lineWidth: 3.2); y += 9 }
            case .autumn:
                var x = r.minX + 3
                while x < r.maxX { l.fill(Path(CGRect(x: x, y: r.minY, width: 5, height: r.height)), with: .color(.black.opacity(0.22))); l.fill(Path(CGRect(x: x + 7.5, y: r.minY, width: 1.2, height: r.height)), with: .color(Color(hex: 0xE8B25A).opacity(0.8))); x += 14 }
                var y = r.minY + 4
                while y < r.maxY { l.fill(Path(CGRect(x: r.minX, y: y, width: r.width, height: 5)), with: .color(.black.opacity(0.22))); l.fill(Path(CGRect(x: r.minX, y: y + 7.5, width: r.width, height: 1.2)), with: .color(Color(hex: 0xE8B25A).opacity(0.8))); y += 14 }
            case .summer:
                for (i, q) in [p(0.2, 0.3), p(0.78, 0.24), p(0.5, 0.52), p(0.16, 0.7), p(0.82, 0.68), p(0.5, 0.86)].enumerated() where !sleeve || i < 3 {
                    l.draw(Text(verbatim: i % 2 == 0 ? "🌺" : "🌴").font(.system(size: sleeve ? 8 : 13)), at: p(r.minX + r.width * q.x, r.minY + r.height * q.y))
                }
            case .pyjamas:
                var y = r.minY + 6, odd = false
                while y < r.maxY { var x = r.minX + (odd ? 4 : 10); while x < r.maxX { l.fill(star(p(x, y), 2.8), with: .color(Color(hex: 0xFFF0A8))); x += 13 }; y += 10; odd.toggle() }
            case .birthday:
                let cs: [UInt32] = [0xFF7DB8, 0xFFD54A, 0x5FE0C8, 0xFFFFFF]
                for i in 0..<(sleeve ? 7 : 34) { let x = r.minX + r.width * CGFloat((i * 37) % 100) / 100, y = r.minY + r.height * CGFloat((i * 61 + 13) % 100) / 100
                    l.fill(oval(p(x, y), 3.4, 3.4), with: .color(Color(hex: cs[i % 4]))) }
            case .christmas:
                guard !sleeve else { return }
                for i in 0..<16 { let x = r.minX + r.width * CGFloat((i * 37) % 100) / 100, y = r.minY + r.height * CGFloat((i * 61 + 13) % 100) / 100; l.fill(oval(p(x, y), 2.8, 2.8), with: .color(.white.opacity(0.85))) }
            default: break
            }
        }
    }

    func star(_ o: P, _ r: CGFloat) -> Path {
        var s = Path()
        for i in 0..<10 { let a = CGFloat(i) / 10 * 2 * .pi - .pi / 2, k = i % 2 == 0 ? r : r * 0.45; let q = p(o.x + cos(a) * k, o.y + sin(a) * k); i == 0 ? s.move(to: q) : s.addLine(to: q) }
        s.closeSubpath(); return s
    }
    func heart(_ o: P, _ w: CGFloat) -> Path {
        var h = Path(); h.move(to: p(o.x, o.y + w * 0.45))
        h.addCurve(to: p(o.x, o.y - w * 0.2), control1: p(o.x - w * 0.8, o.y - w * 0.1), control2: p(o.x - w * 0.35, o.y - w * 0.65))
        h.addCurve(to: p(o.x, o.y + w * 0.45), control1: p(o.x + w * 0.35, o.y - w * 0.65), control2: p(o.x + w * 0.8, o.y - w * 0.1)); return h
    }

    /// Round the neck: a scarf, a bow tie.
    func collar(_ c: inout GraphicsContext) {
        let a = pose.neck
        switch wear {
        case .winter, .autumn:
            let wool = Color(hex: wear == .winter ? 0xD8423A : 0xD98A1F), dk = Color(hex: wear == .winter ? 0x8E211C : 0x8A5208)
            let end = limb([p(a.x + 13, a.y + 8), p(a.x + 18, a.y + 24), p(a.x + 16, a.y + 42)]) { _ in 6.5 }
            volume(&c, end, wool, wool, dk, rim: 5)
            var f = Path(); for d in [-4, 0, 4] as [CGFloat] { f.move(to: p(a.x + 16 + d, a.y + 46)); f.addLine(to: p(a.x + 16 + d, a.y + 52)) }
            c.stroke(f, with: .color(wool), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            let band = limb([p(a.x - 23, a.y + 2), p(a.x, a.y + 11), p(a.x + 23, a.y + 2)]) { _ in 8 }
            volume(&c, band, wool, wool, dk, rim: 6)
        case .awards, .newYear, .cannes:
            let col = Color(hex: wear == .awards ? 0xC8202F : wear == .newYear ? 0xE8B931 : 0xC8202F), y = a.y + 9
            for s in [-1, 1] as [CGFloat] {
                var w = Path(); w.move(to: p(a.x, y)); w.addQuadCurve(to: p(a.x + s * 15, y - 8), control: p(a.x + s * 8, y - 7)); w.addQuadCurve(to: p(a.x + s * 15, y + 8), control: p(a.x + s * 12, y)); w.addQuadCurve(to: p(a.x, y), control: p(a.x + s * 8, y + 7))
                c.fill(w, with: .color(col)); c.stroke(w, with: .color(.black.opacity(0.3)), lineWidth: 0.8)
            }
            c.fill(Path(roundedRect: CGRect(x: a.x - 3.5, y: y - 4.5, width: 7, height: 9), cornerRadius: 2.5), with: .color(col)); c.stroke(Path(roundedRect: CGRect(x: a.x - 3.5, y: y - 4.5, width: 7, height: 9), cornerRadius: 2.5), with: .color(.black.opacity(0.35)), lineWidth: 0.8)
        case .halloween:
            c.fill(oval(p(a.x, a.y + 10), 9, 9), with: .color(Color(hex: 0xFF9A2E)))
        default: break
        }
    }

    func cape(_ c: inout GraphicsContext) {
        let a = pose.neck, b = pose.hip
        var k = Path(); k.move(to: p(a.x - 18, a.y - 4))
        k.addQuadCurve(to: p(b.x - 54, b.y + 26), control: p(a.x - 46, a.y + 30))
        let n = 5; for i in 0..<n { let x0 = b.x - 54 + 108 * CGFloat(i) / CGFloat(n), x1 = b.x - 54 + 108 * CGFloat(i + 1) / CGFloat(n); k.addQuadCurve(to: p(x1, b.y + 26), control: p((x0 + x1) / 2, b.y + 12)) }
        k.addQuadCurve(to: p(a.x + 18, a.y - 4), control: p(a.x + 46, a.y + 30)); k.closeSubpath()
        volume(&c, k, Color(hex: 0xFF9A2E), Color(hex: 0xD96A10), Color(hex: 0x7A3206), rim: 10)
    }

    // MARK: Asleep, curled up

    func curled(_ c: inout GraphicsContext) {
        let fox = kind == .fox
        let back = oval(p(118, 196), 128, 78)
        volume(&c, back, coat.light, coat.base, coat.dark, rim: 14)
        if let w = wear.cloth {
            let g = oval(p(118, 196), 132, 82), outer = c
            c.clip(to: oval(p(92, 196), 104, 130))
            volume(&c, g, Color(hex: w.0), Color(hex: w.1), Color(hex: w.2), rim: 9); pattern(&c, g, sleeve: false)
            c = outer
        }
        // The thigh and its foot
        let thigh = oval(p(150, 208), 54, 48, -14)
        volume(&c, thigh, coat.light, coat.base, coat.dark, rim: 9)
        volume(&c, oval(p(132, 230), 32, 14), fox ? coat.limb : coat.light, fox ? coat.limb : coat.base, fox ? coat.limbDark : coat.dark, rim: 5)
        if fox { tail(&c) } else {
            let arm = limb([p(100, 214), p(76, 232), p(46, 228)]) { _ in 11 }
            volume(&c, arm, coat.light, coat.base, coat.dark, rim: 6); claws(&c, p(46, 228), .pi, 11)
        }
    }

    // MARK: Heads

    func head(_ ctx: inout GraphicsContext) {
        ctx.drawLayer { c in
            c.translateBy(x: pose.head.x, y: pose.head.y); c.rotate(by: .degrees(pose.tilt))
            if pose.natural != nil { c.scaleBy(x: 1.12, y: 1.12) }
            if kind == .fox {
                c.draw(Text(verbatim: "🦊").font(.system(size: 76)), at: p(0, -2))
                if pose.asleep { mask(&c) }
            } else if oldHead { slothHead(&c) } else { cuteSloth(&c) }
        }
    }

    /// The emoji can't close its eyes: a sleep mask does it.
    func mask(_ c: inout GraphicsContext) {
        var strap = Path(); strap.move(to: p(-30, 0)); strap.addQuadCurve(to: p(30, 0), control: p(0, 6))
        c.stroke(strap, with: .color(Color(hex: 0x2B2560)), lineWidth: 3)
        var m = Path(); m.move(to: p(0, -8)); m.addCurve(to: p(26, 0), control1: p(12, -13), control2: p(26, -11)); m.addCurve(to: p(0, 6), control1: p(26, 17), control2: p(6, 17))
        m.addCurve(to: p(-26, 0), control1: p(-6, 17), control2: p(-26, 17)); m.addCurve(to: p(0, -8), control1: p(-26, -11), control2: p(-12, -13)); m.closeSubpath()
        volume(&c, m, Color(hex: 0x7767D8), Color(hex: 0x4B3FA8), Color(hex: 0x241C62), rim: 4)
        for x in [-11.5, 11.5] as [CGFloat] {
            var l = Path(); l.move(to: p(x - 6, 1)); l.addQuadCurve(to: p(x + 6, 1), control: p(x, 8))
            c.stroke(l, with: .color(.white), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }

    /// The app's own sloth, as it hangs from the rod today.
    func slothHead(_ c: inout GraphicsContext) {
        let s: CGFloat = 146, dy = -s * 0.5
        func o(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ d: Double = 0) -> Path { oval(p((x - 0.5) * s, y * s + dy), w * s, h * s, d) }
        let dark = Color(hex: 0x38281D)
        volume(&c, o(0.5, 0.5, 0.48, 0.41), Color(hex: 0xBE9C7D), Color(hex: 0xAD8B6D), Color(hex: 0x7A5B43), rim: 6)
        c.fill(o(0.5, 0.53, 0.37, 0.27), with: .linearGradient(Gradient(colors: [Color(hex: 0xF6ECDA), Color(hex: 0xE2D0B4)]), startPoint: p(0, -18), endPoint: p(0, 26)))
        c.fill(o(0.405, 0.515, 0.15, 0.075, -21.8), with: .color(dark)); c.fill(o(0.595, 0.515, 0.15, 0.075, 21.8), with: .color(dark))
        for ex in [0.425, 0.575] as [CGFloat] {
            if pose.asleep {
                var l = Path(); let x = (ex - 0.5) * s, y = 0.508 * s + dy
                l.move(to: p(x - 5, y)); l.addQuadCurve(to: p(x + 5, y), control: p(x, y + 5)); c.stroke(l, with: .color(Color(hex: 0xEDE0CA)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            } else {
                c.fill(o(ex, 0.508, 0.045, 0.045), with: .color(.black)); c.fill(o(ex + 0.008, 0.5, 0.016, 0.016), with: .color(.white))
            }
        }
        c.fill(o(0.5, 0.572, 0.075, 0.048), with: .color(dark))
        var sm = Path(); sm.move(to: p(-0.04 * s, 0.608 * s + dy)); sm.addQuadCurve(to: p(0.04 * s, 0.608 * s + dy), control: p(0, 0.645 * s + dy))
        c.stroke(sm, with: .color(dark), style: StrokeStyle(lineWidth: 0.02 * s, lineCap: .round))
    }

    func at(_ x: CGFloat, _ y: CGFloat) -> P {
        pose.natural != nil ? p(100 + (x - 100) * natGrow, 236 + (y + (natK == 1 ? 0 : natLift) - 236) * natGrow) : p(anchor.x + (x - anchor.x) * grow, anchor.y + (y + lift - anchor.y) * grow)
    }

    /// Today's hats and glasses, on the new head.
    @ViewBuilder private func hat(_ k: CGFloat) -> some View {
        if let o = wear.hat {
            let fox = kind == .fox
            let y: CGFloat = (pose.natural == nil ? 1 : 1.12) * (o.spot == .eyes ? (fox ? 3 : 1) : (fox ? -25 : -24))
            let a = pose.tilt * .pi / 180
            OutfitPiece(outfit: o, s: (o.spot == .eyes ? (fox ? 62 : 78) : 70) * k * 1.12 * (pose.natural == nil ? 1 : natGrow))
                .rotationEffect(.degrees(pose.tilt))
                .position(x: at(pose.head.x - y * sin(a), pose.head.y + y * cos(a)).x * k, y: at(pose.head.x - y * sin(a), pose.head.y + y * cos(a)).y * k)
        }
    }
}
