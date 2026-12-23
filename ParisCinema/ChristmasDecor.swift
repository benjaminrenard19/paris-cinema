import SwiftUI

// MARK: - Winter and Christmas on the stage: snow on the boards, a drawn tree, wrapped presents,
// and the Paris night behind the advent calendar.

/// A stable pseudo-random number in 0..<1.
private func rnd(_ i: Int, _ k: Int) -> Double {
    let x = sin(Double(i * 127 + k * 311) * 12.9898) * 43758.5453
    return x - floor(x)
}

/// A layer of snow: a soft, bumpy top edge, deeper at both ends where it piles against the curtains.
struct SnowDrift: Shape {
    /// How high the drifts rise at the ends, as a share of the height.
    var edgePile: CGFloat = 0.45
    var bumps = 9

    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        func top(_ x: CGFloat) -> CGFloat {
            let u = x / w
            // Higher at both ends, a gentle wave in between
            let pile = pow(abs(u - 0.5) * 2, 3) * edgePile
            let wave = sin(u * .pi * CGFloat(bumps)) * 0.06 + sin(u * .pi * CGFloat(bumps) * 2.3 + 1) * 0.03
            return r.minY + h * (edgePile + 0.08 - pile - wave)
        }
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        let steps = 60
        for i in 0...steps {
            let x = w * CGFloat(i) / CGFloat(steps)
            p.addLine(to: CGPoint(x: r.minX + x, y: top(x)))
        }
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// Snow over the boards, with a blue shadow along its edge and a few glints.
struct SnowyBoards: View {
    var edgePile: CGFloat = 0.45

    var body: some View {
        ZStack {
            SnowDrift(edgePile: edgePile)
                .fill(LinearGradient(colors: [.white, Color(hex: 0xE4EDF8), Color(hex: 0xB9C9DE)], startPoint: .top, endPoint: .bottom))
            SnowDrift(edgePile: edgePile)
                .stroke(Color(hex: 0x9FB4D0).opacity(0.6), lineWidth: 1)
                .offset(y: 1.5)
                .mask(SnowDrift(edgePile: edgePile))
            Canvas { ctx, size in
                for i in 0..<18 {
                    let x = rnd(i, 1) * size.width, y = size.height * (0.55 + rnd(i, 2) * 0.4)
                    let d = 1 + rnd(i, 3) * 1.2
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(.white.opacity(0.9)))
                }
            }
            .mask(SnowDrift(edgePile: edgePile))
        }
        .accessibilityHidden(true)
    }
}

/// A Christmas tree drawn in three tiers, with a garland, baubles, twinkling lights and a glowing star.
/// In winter its branches carry a little snow.
struct ChristmasTree: View {
    var snowy = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12, paused: reduceMotion || scenePhase != .active)) { timeline in
            Canvas { ctx, size in
                let t = reduceMotion ? 1.0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                draw(&ctx, size, t)
            }
        }
        .accessibilityHidden(true)
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let w = size.width, h = size.height, cx = w / 2
        let gold = Color(hex: 0xE8B931), lightGold = Color(hex: 0xF6D46B)

        // The pot
        var pot = Path()
        pot.move(to: CGPoint(x: cx - w * 0.17, y: h * 0.86))
        pot.addLine(to: CGPoint(x: cx + w * 0.17, y: h * 0.86))
        pot.addLine(to: CGPoint(x: cx + w * 0.13, y: h))
        pot.addLine(to: CGPoint(x: cx - w * 0.13, y: h))
        pot.closeSubpath()
        ctx.fill(Path(CGRect(x: cx - w * 0.05, y: h * 0.78, width: w * 0.1, height: h * 0.1)), with: .color(Color(hex: 0x5A3418)))
        ctx.fill(pot, with: .linearGradient(Gradient(colors: [Color(hex: 0xC8302F), Color(hex: 0x7E1418)]),
                                            startPoint: CGPoint(x: 0, y: h * 0.86), endPoint: CGPoint(x: 0, y: h)))
        ctx.fill(Path(CGRect(x: cx - w * 0.19, y: h * 0.85, width: w * 0.38, height: h * 0.035)), with: .color(gold))

        // Three tiers, bottom to top: a scalloped hem, a darker side for depth
        let tiers: [(top: CGFloat, bottom: CGFloat, half: CGFloat)] = [
            (h * 0.36, h * 0.8, w * 0.48), (h * 0.2, h * 0.58, w * 0.37), (h * 0.08, h * 0.38, w * 0.25),
        ]
        let leaf = Gradient(colors: [Color(hex: 0x3FA463), Color(hex: 0x1E6B3D), Color(hex: 0x0F3F24)])
        for (k, tier) in tiers.enumerated() {
            var p = Path()
            p.move(to: CGPoint(x: cx, y: tier.top))
            p.addQuadCurve(to: CGPoint(x: cx + tier.half, y: tier.bottom), control: CGPoint(x: cx + tier.half * 0.45, y: tier.bottom - (tier.bottom - tier.top) * 0.25))
            let scallops = 4 + (2 - k)
            let step = tier.half * 2 / CGFloat(scallops)
            for s in 0..<scallops {
                let x1 = cx + tier.half - step * CGFloat(s + 1)
                p.addQuadCurve(to: CGPoint(x: x1, y: tier.bottom), control: CGPoint(x: x1 + step / 2, y: tier.bottom + step * 0.45))
            }
            p.addQuadCurve(to: CGPoint(x: cx, y: tier.top), control: CGPoint(x: cx - tier.half * 0.45, y: tier.bottom - (tier.bottom - tier.top) * 0.25))
            ctx.fill(p, with: .linearGradient(leaf, startPoint: CGPoint(x: cx - tier.half, y: tier.top),
                                              endPoint: CGPoint(x: cx + tier.half, y: tier.bottom)))
            // Snow along the hem
            if snowy {
                for s in 0..<scallops {
                    let x = cx - tier.half + step * (CGFloat(s) + 0.5)
                    ctx.fill(Path(ellipseIn: CGRect(x: x - step * 0.32, y: tier.bottom - step * 0.08, width: step * 0.64, height: step * 0.26)),
                             with: .color(.white.opacity(0.92)))
                }
            }
            // A gold garland swooping across the tier
            var g = Path()
            let gy = tier.top + (tier.bottom - tier.top) * 0.62
            g.move(to: CGPoint(x: cx - tier.half * 0.72, y: gy - 2))
            g.addQuadCurve(to: CGPoint(x: cx + tier.half * 0.72, y: gy - 6), control: CGPoint(x: cx, y: gy + 6))
            ctx.stroke(g, with: .color(lightGold.opacity(0.85)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
        }

        // Baubles
        let baubles: [(CGFloat, CGFloat, Color)] = [
            (-0.28, 0.72, Color(hex: 0xD62839)), (0.05, 0.75, gold), (0.33, 0.7, Theme.shared.color),
            (-0.16, 0.5, gold), (0.2, 0.52, Color(hex: 0xD62839)), (-0.05, 0.31, Theme.shared.color), (0.1, 0.3, gold),
        ]
        for (dx, y, c) in baubles {
            let r = w * 0.055, x = cx + w * dx, yy = h * y
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: yy - r, width: r * 2, height: r * 2)), with: .color(c))
            ctx.fill(Path(ellipseIn: CGRect(x: x - r * 0.5, y: yy - r * 0.6, width: r * 0.6, height: r * 0.6)), with: .color(.white.opacity(0.7)))
        }

        // Fairy lights, twinkling
        let lights: [Color] = [Color(hex: 0xFFD60A), Color(hex: 0xFF6B6B), Color(hex: 0x64D2FF), .white]
        for i in 0..<14 {
            let tier = tiers[i % 3]
            let v = 0.25 + rnd(i, 2) * 0.6
            let y = tier.top + (tier.bottom - tier.top) * v
            let spread = tier.half * v * 0.85
            let x = cx + (rnd(i, 1) * 2 - 1) * spread
            let on = 0.35 + 0.65 * max(0, sin(t * (2 + rnd(i, 3) * 2) + rnd(i, 4) * 6))
            let c = lights[i % lights.count]
            ctx.fill(Path(ellipseIn: CGRect(x: x - 2.6, y: y - 2.6, width: 5.2, height: 5.2)), with: .color(c.opacity(0.3 * on)))
            ctx.fill(Path(ellipseIn: CGRect(x: x - 1, y: y - 1, width: 2, height: 2)), with: .color(c.opacity(on)))
        }

        // The star on top, with a soft pulsing glow
        let sy = h * 0.075, sr = w * 0.13
        let pulse = 0.75 + 0.25 * sin(t * 1.6)
        ctx.fill(Path(ellipseIn: CGRect(x: cx - sr * 2, y: sy - sr * 2, width: sr * 4, height: sr * 4)),
                 with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE89A).opacity(0.55 * pulse), .clear]),
                                       center: CGPoint(x: cx, y: sy), startRadius: 0, endRadius: sr * 2))
        var star = Path()
        for i in 0..<10 {
            let a = -Double.pi / 2 + Double(i) * .pi / 5
            let rr = i % 2 == 0 ? sr : sr * 0.45
            let pt = CGPoint(x: cx + rr * cos(a), y: sy + rr * sin(a))
            if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
        }
        star.closeSubpath()
        ctx.fill(star, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF1B0), gold]),
                                             startPoint: CGPoint(x: cx, y: sy - sr), endPoint: CGPoint(x: cx, y: sy + sr)))
    }
}

/// A wrapped present: paper, a ribbon both ways and a bow on the lid.
struct Present: View {
    let paper: Color
    let ribbon: Color
    /// Spots or stripes on the paper.
    var pattern = 0

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let bowH = h * 0.26, lidH = h * 0.18
            let box = CGRect(x: w * 0.06, y: bowH + lidH * 0.6, width: w * 0.88, height: h - bowH - lidH * 0.6)
            let lid = CGRect(x: 0, y: bowH, width: w, height: lidH)
            // Paper, with its pattern
            ctx.fill(Path(box), with: .linearGradient(Gradient(colors: [paper, paper.opacity(0.75)]),
                                                     startPoint: CGPoint(x: box.minX, y: 0), endPoint: CGPoint(x: box.maxX, y: 0)))
            var inner = ctx
            inner.clip(to: Path(box))
            if pattern == 1 {
                for i in 0..<10 {
                    let x = box.minX + CGFloat(i) * w * 0.18 - h * 0.4
                    var s = Path()
                    s.move(to: CGPoint(x: x, y: box.maxY))
                    s.addLine(to: CGPoint(x: x + h * 0.6, y: box.minY))
                    inner.stroke(s, with: .color(.white.opacity(0.22)), lineWidth: w * 0.06)
                }
            } else if pattern == 2 {
                for i in 0..<12 {
                    let x = box.minX + rnd(i, 7) * box.width, y = box.minY + rnd(i, 8) * box.height
                    inner.fill(Path(ellipseIn: CGRect(x: x, y: y, width: w * 0.07, height: w * 0.07)), with: .color(.white.opacity(0.35)))
                }
            }
            // A shadow under the lid, then the lid
            ctx.fill(Path(CGRect(x: box.minX, y: lid.maxY, width: box.width, height: 1.5)), with: .color(.black.opacity(0.25)))
            ctx.fill(Path(lid), with: .color(paper))
            ctx.fill(Path(CGRect(x: 0, y: lid.minY, width: w, height: lidH * 0.35)), with: .color(.white.opacity(0.15)))
            // Ribbons
            let rw = w * 0.14
            ctx.fill(Path(CGRect(x: w / 2 - rw / 2, y: lid.minY, width: rw, height: h - lid.minY)), with: .color(ribbon))
            ctx.fill(Path(CGRect(x: box.minX, y: box.minY + box.height * 0.45, width: box.width, height: rw * 0.8)), with: .color(ribbon.opacity(0.9)))
            // The bow: two loops and a knot
            let bx = w / 2, by = bowH * 1.02
            for side in [-1.0, 1.0] {
                var loop = Path(ellipseIn: CGRect(x: -w * 0.17, y: -bowH * 0.42, width: w * 0.34, height: bowH * 0.84))
                loop = loop.applying(CGAffineTransform(rotationAngle: side * 0.45))
                    .applying(CGAffineTransform(translationX: bx + side * w * 0.15, y: by - bowH * 0.45))
                ctx.fill(loop, with: .color(ribbon))
                ctx.stroke(loop, with: .color(.black.opacity(0.18)), lineWidth: 0.6)
            }
            ctx.fill(Path(ellipseIn: CGRect(x: bx - w * 0.07, y: by - bowH * 0.6, width: w * 0.14, height: bowH * 0.55)), with: .color(ribbon))
        }
        .accessibilityHidden(true)
    }
}

/// The presents at the foot of the tree.
struct PresentsPile: View {
    var body: some View {
        let red = Color(hex: 0xC8302F), green = Color(hex: 0x1E6B3D), gold = Color(hex: 0xE8B931), cream = Color(hex: 0xF4F1EA)
        ZStack(alignment: .bottomLeading) {
            Present(paper: red, ribbon: gold, pattern: 2).frame(width: 22, height: 21).offset(x: 0)
            Present(paper: Theme.shared.color, ribbon: cream, pattern: 1).frame(width: 16, height: 17).offset(x: 20)
            Present(paper: green, ribbon: red).frame(width: 13, height: 13).offset(x: 33)
        }
        .frame(width: 46, height: 22, alignment: .bottomLeading)
    }
}

// MARK: - Behind the advent calendar: Paris at night, in the snow

/// A starry winter sky with a moon, the rooftops and the Eiffel Tower lit up, and snow on the ground.
struct AdventNight: View {
    /// Once you've watched your year on the 25th: the tower lit up, sparkling, its beacon turning.
    var beacon = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0x050816), Color(hex: 0x0E1838), Theme.shared.deep.opacity(0.9), Color(hex: 0x1B2450)],
                               startPoint: .top, endPoint: .bottom)
                // Stars
                TimelineView(.animation(minimumInterval: 1.0 / 8, paused: reduceMotion)) { tl in
                    Canvas { ctx, size in
                        let t = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                        for i in 0..<70 {
                            let x = rnd(i, 11) * size.width, y = rnd(i, 12) * size.height * 0.7
                            let d = 0.8 + rnd(i, 13) * 1.6
                            let a = reduceMotion ? 0.7 : 0.35 + 0.6 * max(0, sin(t * (0.6 + rnd(i, 14)) + rnd(i, 15) * 6))
                            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(.white.opacity(a)))
                        }
                    }
                }
                // The moon
                Circle()
                    .fill(RadialGradient(colors: [Color(hex: 0xFFF6DA).opacity(0.16), .clear], center: .center, startRadius: 14, endRadius: 46))
                    .frame(width: 100, height: 100).position(x: w * 0.13, y: h * 0.075)
                Circle().fill(Color(hex: 0xFFF4D6)).frame(width: 34, height: 34)
                    .overlay(Circle().fill(Color(hex: 0x0A1230)).frame(width: 30, height: 30).offset(x: 9, y: -5))
                    .position(x: w * 0.13, y: h * 0.075)
                // The skyline
                let roof = Color(hex: 0x070B1C), windows = Color(hex: 0xFFD27A).opacity(0.75)
                HStack(alignment: .bottom, spacing: -4) {
                    LandmarkView(landmark: .rooftops, color: roof, detail: windows).frame(width: w * 0.42, height: w * 0.17)
                    LandmarkView(landmark: .eiffel, color: roof, detail: Color(hex: beacon ? 0xFFDE7A : 0xFFC94D).opacity(beacon ? 1 : 0.9))
                        .frame(width: w * 0.22, height: w * 0.37)
                        .shadow(color: Color(hex: 0xFFC94D).opacity(beacon ? 0.9 : 0.45), radius: beacon ? 18 : 10)
                    LandmarkView(landmark: .rooftops, color: roof, detail: windows).frame(width: w * 0.42, height: w * 0.17)
                }
                .frame(width: w)
                .position(x: w / 2, y: h - w * 0.07 - w * 0.37 / 2 + 2)
                if beacon { EiffelBeacon().ignoresSafeArea() }
                SnowDrift(edgePile: 0.3, bumps: 7)
                    .fill(LinearGradient(colors: [.white, Color(hex: 0xC9D6EA)], startPoint: .top, endPoint: .bottom))
                    .frame(height: w * 0.1)
                    .position(x: w / 2, y: h - w * 0.05)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// The face of a calendar door: the paper lit from above, an inner panel, a small motif and a gold knob.
struct AdventDoorFace: View {
    let color: Color
    let motif: String
    var corner: CGFloat = 10
    var small = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: corner).fill(color)
            RoundedRectangle(cornerRadius: corner)
                .fill(LinearGradient(colors: [.white.opacity(0.22), .clear, .black.opacity(0.3)], startPoint: .top, endPoint: .bottom))
            if !small {
                RoundedRectangle(cornerRadius: corner * 0.6)
                    .strokeBorder(Color(hex: 0xF6D46B).opacity(0.35), style: StrokeStyle(lineWidth: 0.8, dash: [2, 2]))
                    .padding(5)
                Image(systemName: motif).font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.35))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).padding(8)
                Circle().fill(Color(hex: 0xE8B931)).frame(width: 5, height: 5)
                    .shadow(color: .black.opacity(0.4), radius: 0.5, y: 0.5)
                    .frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 9)
            }
        }
    }

    static let motifs = ["snowflake", "star.fill", "sparkle", "bell.fill", "gift.fill", "moon.stars.fill"]
}

/// Behind an opened door: a warm, lit little room.
struct AdventDoorInside: View {
    var corner: CGFloat = 10

    var body: some View {
        RoundedRectangle(cornerRadius: corner)
            .fill(RadialGradient(colors: [Color(hex: 0xFFD27A).opacity(0.55), Color(hex: 0x3A1E08), Color(hex: 0x140A03)],
                                 center: .center, startRadius: 1, endRadius: 50))
            .overlay(RoundedRectangle(cornerRadius: corner).strokeBorder(.black.opacity(0.5), lineWidth: 1))
    }
}

// MARK: - Santa's sleigh

/// Santa's sleigh flying to the right: Rudolph and his red nose in front of two reindeer,
/// Santa holding the reins in one hand and waving with the other, a sack of presents behind him.
/// Drawn in a 200 × 70 box; `t` makes the legs gallop and Rudolph's nose glow.
struct SantaSleighShape {
    static func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        var c = ctx
        let k = min(size.width / 200, size.height / 70)
        c.scaleBy(x: k, y: k)
        let fur = Color(hex: 0x8B5A2B), furLight = Color(hex: 0xC48A55), antler = Color(hex: 0xE9D3A8)
        let red = Color(hex: 0xD62839), darkRed = Color(hex: 0x8E1520), gold = Color(hex: 0xE8B931)
        func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h))
        }

        // One reindeer, body centred at (x, y), facing right
        func reindeer(_ x: CGFloat, _ y: CGFloat, phase: Double, rudolph: Bool) {
            let g = CGFloat(sin(t * 7 + phase))
            // Legs: front ones stretched forward, back ones back, galloping
            var legs = Path()
            legs.move(to: CGPoint(x: x + 6, y: y + 3)); legs.addLine(to: CGPoint(x: x + 13 + g * 3, y: y + 11 - g))
            legs.move(to: CGPoint(x: x + 4, y: y + 3)); legs.addLine(to: CGPoint(x: x + 9 + g * 2, y: y + 12))
            legs.move(to: CGPoint(x: x - 6, y: y + 3)); legs.addLine(to: CGPoint(x: x - 13 - g * 3, y: y + 10 + g))
            legs.move(to: CGPoint(x: x - 4, y: y + 3)); legs.addLine(to: CGPoint(x: x - 9 - g * 2, y: y + 12))
            c.stroke(legs, with: .color(fur), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            // Body, white tail, belly
            c.fill(oval(x - 10, y - 2, 5, 4), with: .color(.white))
            c.fill(oval(x, y, 22, 11), with: .color(fur))
            c.fill(oval(x, y + 2.5, 14, 5), with: .color(furLight))
            // Neck and head
            var neck = Path()
            neck.move(to: CGPoint(x: x + 6, y: y - 2)); neck.addLine(to: CGPoint(x: x + 12, y: y - 10))
            c.stroke(neck, with: .color(fur), style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
            c.fill(oval(x + 14, y - 12, 9, 7), with: .color(fur))
            c.fill(oval(x + 18, y - 11, 5, 4), with: .color(furLight))
            // Antlers
            var a = Path()
            a.move(to: CGPoint(x: x + 12, y: y - 15)); a.addLine(to: CGPoint(x: x + 9, y: y - 23))
            a.move(to: CGPoint(x: x + 10.5, y: y - 19)); a.addLine(to: CGPoint(x: x + 6, y: y - 21))
            a.move(to: CGPoint(x: x + 14, y: y - 15)); a.addLine(to: CGPoint(x: x + 15, y: y - 24))
            a.move(to: CGPoint(x: x + 14.5, y: y - 20)); a.addLine(to: CGPoint(x: x + 19, y: y - 22))
            c.stroke(a, with: .color(antler), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            // Eye, and a harness with a gold bell
            c.fill(oval(x + 15, y - 13.5, 1.6, 1.6), with: .color(.black))
            c.stroke(Path(CGRect(x: x - 1, y: y - 5, width: 2.5, height: 10)), with: .color(red), lineWidth: 2)
            c.fill(oval(x + 1, y + 6, 3, 3), with: .color(gold))
            // The nose: Rudolph's glows red
            if rudolph {
                let glow = 0.6 + 0.4 * sin(t * 3)
                c.fill(oval(x + 21, y - 11, 12, 12), with: .radialGradient(Gradient(colors: [Color(hex: 0xFF3B30).opacity(0.7 * glow), .clear]),
                                                                           center: CGPoint(x: x + 21, y: y - 11), startRadius: 0, endRadius: 6))
                c.fill(oval(x + 21, y - 11, 4, 4), with: .color(Color(hex: 0xFF2D2D)))
            } else {
                c.fill(oval(x + 20.5, y - 11, 2.6, 2.6), with: .color(.black))
            }
        }

        // The reins, from Santa's hand to each reindeer's harness
        let hand = CGPoint(x: 52, y: 30)
        let deer: [(CGFloat, CGFloat, Double, Bool)] = [(96, 44, 0, false), (130, 38, 1.2, false), (166, 31, 2.4, true)]
        var reins = Path()
        for d in deer {
            reins.move(to: hand)
            reins.addQuadCurve(to: CGPoint(x: d.0, y: d.1 - 3), control: CGPoint(x: (hand.x + d.0) / 2, y: max(hand.y, d.1) + 6))
        }
        c.stroke(reins, with: .color(Color(hex: 0x5A3418)), lineWidth: 0.9)
        for d in deer { reindeer(d.0, d.1, phase: d.2, rudolph: d.3) }

        // The sack of presents behind Santa
        c.fill(oval(18, 34, 20, 20), with: .color(Color(hex: 0x7A5230)))
        c.fill(Path(CGRect(x: 13, y: 20, width: 7, height: 7)), with: .color(Color(hex: 0x1E6B3D)))
        c.fill(Path(CGRect(x: 20, y: 22, width: 6, height: 6)), with: .color(gold))
        // Santa: body, belt, beard, face, hat
        c.fill(oval(40, 34, 20, 20), with: .color(red))
        c.fill(Path(CGRect(x: 31, y: 35, width: 18, height: 3)), with: .color(.black))
        c.fill(Path(CGRect(x: 38, y: 34.5, width: 4, height: 4)), with: .color(gold))
        // The waving arm, raised
        var wave = Path()
        wave.move(to: CGPoint(x: 35, y: 28))
        let wv = CGFloat(sin(t * 4)) * 3
        wave.addQuadCurve(to: CGPoint(x: 29 + wv, y: 12), control: CGPoint(x: 28, y: 22))
        c.stroke(wave, with: .color(red), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        c.fill(oval(29 + wv, 11, 4.5, 4.5), with: .color(.white))
        // The arm holding the reins, forward
        var arm = Path()
        arm.move(to: CGPoint(x: 44, y: 29)); arm.addLine(to: hand)
        c.stroke(arm, with: .color(red), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        c.fill(oval(hand.x, hand.y, 4.5, 4.5), with: .color(.black))
        c.fill(oval(41, 18, 10, 10), with: .color(Color(hex: 0xF5C9A6)))
        c.fill(oval(42, 24, 11, 9), with: .color(.white))
        c.fill(oval(43, 17, 1.5, 1.5), with: .color(.black))
        var hat = Path()
        hat.move(to: CGPoint(x: 35, y: 15)); hat.addLine(to: CGPoint(x: 47, y: 15))
        hat.addQuadCurve(to: CGPoint(x: 33, y: 5), control: CGPoint(x: 44, y: 4))
        hat.closeSubpath()
        c.fill(hat, with: .color(red))
        c.fill(Path(roundedRect: CGRect(x: 34, y: 13.5, width: 14, height: 3.5), cornerRadius: 1.7), with: .color(.white))
        c.fill(oval(33, 5.5, 4, 4), with: .color(.white))

        // The sleigh, in front of Santa: a curled red body on gold runners
        var body = Path()
        body.move(to: CGPoint(x: 8, y: 34))
        body.addLine(to: CGPoint(x: 58, y: 36))
        body.addQuadCurve(to: CGPoint(x: 70, y: 26), control: CGPoint(x: 70, y: 36))
        body.addQuadCurve(to: CGPoint(x: 62, y: 50), control: CGPoint(x: 74, y: 48))
        body.addLine(to: CGPoint(x: 14, y: 50))
        body.addQuadCurve(to: CGPoint(x: 8, y: 34), control: CGPoint(x: 6, y: 46))
        c.fill(body, with: .linearGradient(Gradient(colors: [red, darkRed]), startPoint: CGPoint(x: 0, y: 30), endPoint: CGPoint(x: 0, y: 50)))
        c.stroke(body, with: .color(gold), lineWidth: 1.2)
        var runner = Path()
        runner.move(to: CGPoint(x: 6, y: 56))
        runner.addLine(to: CGPoint(x: 70, y: 56))
        runner.addQuadCurve(to: CGPoint(x: 76, y: 46), control: CGPoint(x: 80, y: 56))
        runner.move(to: CGPoint(x: 20, y: 50)); runner.addLine(to: CGPoint(x: 20, y: 56))
        runner.move(to: CGPoint(x: 52, y: 50)); runner.addLine(to: CGPoint(x: 52, y: 56))
        c.stroke(runner, with: .color(gold), style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }
}

/// The sleigh crossing the sky every so often, bobbing a little, leaving a trail of sparkles.
struct FlyingSleigh: View {
    /// Seconds for one crossing, then a pause before the next.
    var crossing = 12.0, pause = 6.0
    /// A fixed place along the way (0…1) for a still picture, instead of flying.
    var still: Double? = nil
    /// The sleigh's size: 1 is 170 × 60 points.
    var scale: CGFloat = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || scenePhase != .active)) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                let sw: CGFloat = 170 * scale, sh: CGFloat = 60 * scale
                let u = still ?? (reduceMotion ? 0.55 : t.truncatingRemainder(dividingBy: crossing + pause) / crossing)
                guard u <= 1 else { return }
                let x = -sw + (size.width + sw) * CGFloat(u)
                let y = size.height * 0.5 - CGFloat(u) * size.height * 0.25 + CGFloat(sin(t * 1.5)) * 4
                // Sparkles left behind
                for i in 0..<14 {
                    let back = CGFloat(i) * 9 * scale
                    let a = max(0, 1 - Double(i) / 14) * (0.5 + 0.5 * sin(t * 8 + Double(i)))
                    ctx.fill(Path(ellipseIn: CGRect(x: x + 6 - back, y: y + sh * 0.85 + CGFloat(i) * 1.6 + CGFloat(sin(Double(i) * 2)) * 3, width: 2, height: 2)),
                             with: .color(Color(hex: 0xFFE89A).opacity(a)))
                }
                var c = ctx
                c.translateBy(x: x, y: y)
                SantaSleighShape.draw(&c, CGSize(width: sw, height: sh), t)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Your films, on a little cinema marquee

/// Two lit signs on a post: the films seen this year at the cinema, large, with a star for each step of the year
/// (10, 25, 50, 75, 100, 150), and under it, smaller, the films watched at home.
struct FilmMarquee: View {
    let count: Int
    /// Films watched at home (0: no second sign).
    var home = 0
    /// Your colour; pine green in December.
    var tint = FilmMarquee.lit(Theme.shared.color)
    /// A shade of your colour, or your second colour; Santa's red in December.
    var homeTint = FilmMarquee.shade(Theme.shared.color)
    var year = Int(D.today.prefix(4)) ?? 2026
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let pine = Color(hex: 0x2F9E62), santa = Color(hex: 0xF0394A)

    /// A colour bright enough to glow on the dark sign.
    static func lit(_ color: Color) -> Color {
        var h: CGFloat = 0, s: CGFloat = 0, v: CGFloat = 0, a: CGFloat = 0
        guard UIColor(color).getHue(&h, saturation: &s, brightness: &v, alpha: &a) else { return color }
        return Color(hue: h, saturation: min(s, 0.82), brightness: max(v, 0.9))
    }

    /// A paler shade of a colour, for the smaller sign (a darker one for the greys).
    static func shade(_ color: Color) -> Color {
        var h: CGFloat = 0, s: CGFloat = 0, v: CGFloat = 0, a: CGFloat = 0
        guard UIColor(color).getHue(&h, saturation: &s, brightness: &v, alpha: &a) else { return color }
        return s < 0.25 ? Color(hue: h, saturation: s, brightness: 0.62) : Color(hue: h, saturation: min(s, 0.82) * 0.5, brightness: 0.98)
    }

    /// The year reads dark on a pale sign, white on the others.
    private var paleTint: Bool {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(tint).getRed(&r, green: &g, blue: &b, alpha: &a)
        return 0.299 * r + 0.587 * g + 0.114 * b > 0.62
    }

    var body: some View {
        let stars = StageTier.steps.filter { count >= $0 }.count
        VStack(spacing: 0) {
            VStack(spacing: 1) {
                Text(verbatim: String(count))
                    .font(.system(size: 23, weight: .black, design: .serif)).monospacedDigit()
                    .foregroundStyle(.white)
                    .shadow(color: tint.opacity(0.9), radius: 4)
                    .padding(.top, 2)
                Text("films").font(.system(size: 6.5, weight: .bold)).textCase(.uppercase).tracking(1.6)
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.top, -4)
                if stars > 0 {
                    Text(verbatim: String(repeating: "★", count: stars)).font(.system(size: 6)).tracking(1)
                        .foregroundStyle(Color(hex: 0xFFD978))
                }
                Text(verbatim: String(year)).font(.system(size: 8.5, weight: .heavy, design: .rounded)).tracking(1)
                    .foregroundStyle(paleTint ? Color(hex: 0x1C1208) : .white)
                    .shadow(color: .black.opacity(paleTint ? 0 : 0.6), radius: 1)
                    .padding(.horizontal, 10).padding(.vertical, 1.5)
                    .background(Capsule().fill(LinearGradient(colors: [tint, tint.opacity(0.7)], startPoint: .top, endPoint: .bottom)))
                    .padding(.bottom, 4)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            .frame(width: 66, height: stars > 0 ? 60 : 53)
            .background {
                RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x10080C))
                RoundedRectangle(cornerRadius: 6).fill(LinearGradient(colors: [tint.opacity(0.38), tint.opacity(0.08)], startPoint: .top, endPoint: .bottom))
            }
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(tint, lineWidth: 1.6))
            .overlay(bulbs)
            .shadow(color: tint.opacity(0.55), radius: 6)
            if home > 0 {
                post.frame(width: 3, height: 4)
                homeSign
            }
            // The post
            post.frame(width: 3, height: 10)
        }
        .accessibilityHidden(true)
    }

    private var post: some View {
        Rectangle().fill(LinearGradient(colors: [Color(hex: 0xB8871A), Color(hex: 0x6B4E10)], startPoint: .leading, endPoint: .trailing))
    }

    /// A sofa and the films watched at home.
    private var homeSign: some View {
        HStack(spacing: 3) {
            Image(systemName: "sofa.fill").font(.system(size: 7.5)).foregroundStyle(homeTint)
            VStack(spacing: -1) {
                Text(verbatim: String(home))
                    .font(.system(size: 10.5, weight: .black, design: .serif)).monospacedDigit()
                    .foregroundStyle(.white)
                Text("Home").font(.system(size: 4.8, weight: .bold)).textCase(.uppercase).tracking(0.6)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .frame(width: 46, height: 21)
        .background {
            RoundedRectangle(cornerRadius: 4).fill(Color(hex: 0x14090A))
            RoundedRectangle(cornerRadius: 4).fill(homeTint.opacity(0.26))
        }
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(homeTint, lineWidth: 1.2))
        .shadow(color: homeTint.opacity(0.45), radius: 4)
    }

    private var bulbs: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 6, paused: reduceMotion)) { tl in
            Canvas { ctx, size in
                let t = reduceMotion ? 0 : tl.date.timeIntervalSinceReferenceDate
                let step = Int(t * 3)
                var pts: [CGPoint] = []
                for i in 0..<6 { pts.append(CGPoint(x: 4 + CGFloat(i) * (size.width - 8) / 5, y: 0)) }
                for i in 1..<4 { pts.append(CGPoint(x: size.width, y: CGFloat(i) * size.height / 4)) }
                for i in (0..<6).reversed() { pts.append(CGPoint(x: 4 + CGFloat(i) * (size.width - 8) / 5, y: size.height)) }
                for i in (1..<4).reversed() { pts.append(CGPoint(x: 0, y: CGFloat(i) * size.height / 4)) }
                for (i, p) in pts.enumerated() {
                    let on = (i + step) % 3 != 0
                    let c = Color(hex: 0xFFE89A).opacity(on ? 1 : 0.35)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - 3, y: p.y - 3, width: 6, height: 6)), with: .color(Color(hex: 0xFFD27A).opacity(on ? 0.35 : 0)))
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - 1.3, y: p.y - 1.3, width: 2.6, height: 2.6)), with: .color(c))
                }
            }
        }
    }
}

/// A Santa hat: a red cone flopping to the side, a white fur band and a pompom.
struct SantaHat: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            var cone = Path()
            cone.move(to: CGPoint(x: w * 0.08, y: h * 0.78))
            cone.addQuadCurve(to: CGPoint(x: w * 0.9, y: h * 0.22), control: CGPoint(x: w * 0.3, y: -h * 0.1))
            cone.addQuadCurve(to: CGPoint(x: w * 0.92, y: h * 0.78), control: CGPoint(x: w * 0.75, y: h * 0.45))
            cone.closeSubpath()
            ctx.fill(cone, with: .linearGradient(Gradient(colors: [Color(hex: 0xE5323F), Color(hex: 0x9E1520)]),
                                                 startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: w, y: h)))
            ctx.fill(Path(roundedRect: CGRect(x: 0, y: h * 0.7, width: w, height: h * 0.3), cornerRadius: h * 0.15), with: .color(.white))
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.8, y: h * 0.14, width: w * 0.2, height: w * 0.2)), with: .color(.white))
        }
        .accessibilityHidden(true)
    }
}
