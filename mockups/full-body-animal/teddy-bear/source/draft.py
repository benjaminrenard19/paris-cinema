s=open('Fig.swift').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r('    case fox, sloth\n','    case fox, sloth, teddy\n')
r('        case Animal.sloth: self = .sloth\n','        case Animal.sloth: self = .sloth\n        case "🧸": self = .teddy\n')
r('let hello: Double = kind == .fox ? 1.1 : 2.6','let hello: Double = kind == .sloth ? 2.6 : 1.1')
r('return (kind == .fox ? .leap : .wave, tap, hello)','return (kind == .sloth ? .wave : .leap, tap, hello)')
r('slothSit, crawl, nap }','slothSit, crawl, nap, bearSit, bearWalk, bearJump, bearNap }')
r('        case (.sloth, .sleep): return','''        case (.teddy, .sleep): return .bearNap
        case (.teddy, .walk): return .bearWalk
        case (.teddy, .leap): return .bearJump
        case (.teddy, _): return .bearSit
        case (.sloth, .sleep): return''')
r('        case .crawl, .nap: return p(68, 200)\n','''        case .crawl, .nap: return p(68, 200)
        case .bearSit, .bearWalk, .bearJump: return p(100, 146)
        case .bearNap: return p(80, 206)
''')
r('        case .nap: return (p(56, 194','''        case .bearSit: return (p(100, 108 + bob), sway + 5 * propping)
        case .bearWalk: return (p(100, 106), Double(wave(7, 4)))
        case .bearJump: return (p(100, 106), Double(wave(9, 5)))
        case .bearNap: return (p(62, 194 + wave(1.4, 0.8)), -16)
        case .nap: return (p(56, 194''')
r('private var jump: CGFloat { stance == .leap ?','private var jump: CGFloat { stance == .leap || stance == .bearJump ?')
r('''        case .slothSit:
            sittingSloth(&c); return
''','''        case .slothSit:
            sittingSloth(&c); return
        case .bearSit, .bearWalk, .bearJump:
            teddy(&c); return
        case .bearNap:
            teddyAsleep(&c); return
''')
r('''    // MARK: Drawing tools
''','''    // MARK: The teddy bear, a soft toy with a satin bow and velvet soles

    private static let felt = Color(hex: 0xF8EBD3), feltBase = Color(hex: 0xEBD6B4), feltDark = Color(hex: 0xBF9C70)

    /// Soft plush: a smooth volume whose edge melts into short fluff, with a velvety glow where the light catches the pile.
    private func soft(_ c: inout GraphicsContext, _ path: Path, _ rim: CGFloat, joint: (P, P)? = nil) {
        if joint == nil {
            c.drawLayer { l in l.addFilter(.blur(radius: 0.8)); l.stroke(path, with: .color(coat.dark.opacity(0.55)), lineWidth: 1.8) }
        }
        volume(&c, path, coat.light, coat.base, coat.dark.opacity(0.85), rim: rim, joint: joint)
        c.drawLayer { l in
            l.clip(to: path); l.addFilter(.blur(radius: 2.2))
            let glow: GraphicsContext.Shading = joint.map {
                .linearGradient(Gradient(colors: [.clear, Color(hex: 0xFFE0B0).opacity(0.42)]), startPoint: $0.0, endPoint: $0.1)
            } ?? .color(Color(hex: 0xFFE0B0).opacity(0.42))
            l.stroke(path, with: glow, lineWidth: 3.4)
        }
    }

    /// A stubby plush limb with a round end.
    private func plush(_ c: inout GraphicsContext, _ pts: [P], _ r0: CGFloat, _ r1: CGFloat) {
        soft(&c, limb(pts, bend: 0.4) { t in r0 + (r1 - r0) * t }, 7, joint: (pts[0], pts[1]))
    }

    /// The velvet sole of a foot, with its big round toe.
    private func sole(_ c: inout GraphicsContext, _ at: P, _ w: CGFloat, _ h: CGFloat, _ deg: Double) {
        volume(&c, oval(at, w, h, deg), Self.felt, Self.feltBase, Self.feltDark, rim: 4)
        let a = deg * .pi / 180, up = p(at.x + sin(a) * h * 0.2, at.y - cos(a) * h * 0.2)
        volume(&c, oval(up, w * 0.46, h * 0.44, deg), Self.felt, Self.felt, Self.feltDark.opacity(0.6), rim: 2.4)
    }

    /// Its satin bow, when it isn't dressed.
    private func satinBow(_ c: inout GraphicsContext, _ o: P) {
        let l = Color(hex: 0xD9764A), b = Color(hex: 0xA5441F), d = Color(hex: 0x5C1F0A)
        for s in [-1, 1] as [CGFloat] {
            var t = Path(); t.move(to: p(o.x, o.y)); t.addQuadCurve(to: p(o.x + s * 9, o.y + 32), control: p(o.x + s * 1, o.y + 18))
            t.addLine(to: p(o.x + s * 14, o.y + 27)); t.addLine(to: p(o.x + s * 20, o.y + 28)); t.addQuadCurve(to: p(o.x + s * 3, o.y), control: p(o.x + s * 14, o.y + 12)); t.closeSubpath()
            volume(&c, t, l, b, d, rim: 3)
            var w = Path(); w.move(to: p(o.x, o.y))
            w.addCurve(to: p(o.x + s * 27, o.y - 8), control1: p(o.x + s * 8, o.y - 10), control2: p(o.x + s * 20, o.y - 13))
            w.addCurve(to: p(o.x + s * 25, o.y + 9), control1: p(o.x + s * 30, o.y - 2), control2: p(o.x + s * 29, o.y + 5))
            w.addCurve(to: p(o.x, o.y), control1: p(o.x + s * 17, o.y + 11), control2: p(o.x + s * 8, o.y + 7))
            volume(&c, w, l, b, d, rim: 3.5)
            var f = Path(); f.move(to: p(o.x + s * 5, o.y)); f.addQuadCurve(to: p(o.x + s * 19, o.y - 3), control: p(o.x + s * 12, o.y - 3))
            c.stroke(f, with: .color(d.opacity(0.55)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }
        volume(&c, Path(roundedRect: CGRect(x: o.x - 5, y: o.y - 5.5, width: 10, height: 11), cornerRadius: 3.5), l, b, d, rim: 2.5)
    }

    private func teddy(_ c: inout GraphicsContext) {
        let up = stance != .bearSit, step = stance == .bearWalk ? wave(7, 6) : 0, breath = wave(2, 0.8)
        if up {
            for s in [-1, 1] as [CGFloat] {
                let out: CGFloat = stance == .bearJump ? 12 : 0, y = 228 - max(0, s * step)
                plush(&c, [p(100 + s * 19, 198), p(100 + s * (21 + out / 2), 212), p(100 + s * (23 + out), y - 5)], 18, 16)
                soft(&c, oval(p(100 + s * (25 + out), y), 38, 18), 5)
            }
        }
        let b = oval(p(100, up ? 178 : 188), 88 + breath, up ? 80 : 92)
        soft(&c, b, 12)
        cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 200, height: up ? 204 : 212)))
        shirtFront(&c, b); badge(&c, p(100, up ? 178 : 182))
        if !up {
            for s in [-1, 1] as [CGFloat] {
                soft(&c, oval(p(100 + s * 40, 214), 50, 46, Double(s) * 14), 8)
                sole(&c, p(100 + s * 44, 215), 35, 37, Double(s) * 14)
            }
        }
        if wear != nil { collar(&c) }
        func arm(_ s: CGFloat, _ elbow: P, _ hand: P, _ k: CGFloat) {
            let a = p(100 + s * 33, up ? 156 : 160)
            let rest = up ? [p(100 + s * 52, 170), p(100 + s * 51, 188 - s * step * 0.6)] : [p(100 + s * 55, 174), p(100 + s * 56, 192)]
            plush(&c, [a, mix(rest[0], p(100 + s * elbow.x, elbow.y), k), mix(rest[1], p(100 + s * hand.x, hand.y), k)], 15, 14)
        }
        let raised = act == .leap || act == .stretch
        // Arms in the air go behind its big head
        if act == .leap { for s in [-1, 1] as [CGFloat] { arm(s, p(60, 146), p(72, 116 + wave(12, 4)), ease) } }
        if act == .stretch { for s in [-1, 1] as [CGFloat] { arm(s, p(62, 142), p(68, 106 + wave(1.6, 4)), ease) } }
        if act == .wave { arm(1, p(60, 146), p(70 + wave(9, 6), 116), ease) }
        drawHead(&c)
        if raised { if wear == nil { satinBow(&c, p(100, 153)) }; return }
        if act == .eat, wear == nil { satinBow(&c, p(100, 153)) }
        if act == .eat || act == .prop {
            let lift = act == .eat ? max(0, wave(1.7, 14)) : wave(2, 2)
            if let e = act == .eat ? "🍿" : wear?.prop { c.drawLayer { l in l.opacity = Double(ease); l.draw(Text(verbatim: e).font(.system(size: 46)), at: p(100, 200 - lift)) } }
            for s in [-1, 1] as [CGFloat] { arm(s, p(52, 176), p(29, 202 - lift), ease) }
        } else {
            arm(-1, .zero, .zero, 0); if act != .wave { arm(1, .zero, .zero, 0) }
        }
        if wear == nil, act != .eat { satinBow(&c, p(100, 153)) }
    }

    /// Flat on its tummy, soles out behind.
    private func teddyAsleep(_ c: inout GraphicsContext) {
        let puff = wave(1.4, 1.4)
        plush(&c, [p(150, 206), p(166, 208), p(178, 212)], 19, 19); sole(&c, p(186, 212), 22, 33, 6)
        let b = oval(p(120, 205 - puff / 2), 106, 62 + puff); soft(&c, b, 12)
        cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 56, height: 250)))
        plush(&c, [p(144, 212), p(158, 219), p(168, 220)], 19, 16); sole(&c, p(177, 220), 20, 30, 4)
        plush(&c, [p(88, 212), p(58, 225), p(28, 225)], 14, 12)
        drawHead(&c)
    }

    private func teddyHead(_ c: inout GraphicsContext) {
        for s in [-1, 1] as [CGFloat] {
            soft(&c, oval(p(s * 33, -27), 33, 33), 6)
            c.drawLayer { l in l.addFilter(.blur(radius: 1.2)); l.fill(oval(p(s * 32, -25), 18, 18), with: .color(Color(hex: 0xF3CFA0).opacity(0.9))) }
        }
        var h = Path(); h.move(to: p(0, -39))
        h.addCurve(to: p(46, 5), control1: p(27, -39), control2: p(44, -19)); h.addCurve(to: p(0, 38), control1: p(48, 27), control2: p(26, 38))
        h.addCurve(to: p(-46, 5), control1: p(-26, 38), control2: p(-48, 27)); h.addCurve(to: p(0, -39), control1: p(-44, -19), control2: p(-27, -39))
        soft(&c, h, 9)
        volume(&c, oval(p(0, 18), 42, 31), Color(hex: 0xFFFAF0), Color(hex: 0xF7E8CF), Self.feltDark.opacity(0.8), rim: 4)
        for s in [-1, 1] as [CGFloat] {
            if asleep {
                var l = Path(); l.move(to: p(s * 22 - 6.5, 1)); l.addQuadCurve(to: p(s * 22 + 6.5, 1), control: p(s * 22, 8.5))
                c.stroke(l, with: .color(Color(hex: 0x2B160C)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            } else {
                c.fill(oval(p(s * 22, 1), 13.5, 15), with: .color(Color(hex: 0x1C0F09)))
                c.fill(oval(p(s * 22, 5), 8.5, 5), with: .color(Color(hex: 0x7A4526).opacity(0.75)))
                c.fill(oval(p(s * 22 - 2.2, -2.4), 5.4, 5.8), with: .color(.white)); c.fill(oval(p(s * 22 + 2.9, 4), 2.4, 2.4), with: .color(.white.opacity(0.9)))
            }
            c.drawLayer { l in l.addFilter(.blur(radius: 2.4)); l.fill(oval(p(s * 32, 16), 14, 9), with: .color(Color(hex: 0xFF8D78).opacity(0.6))) }
        }
        var m = Path(); m.move(to: p(0, 15)); m.addLine(to: p(0, 20)); m.move(to: p(-7.5, 20)); m.addQuadCurve(to: p(0, 20.5), control: p(-3.5, 26.5)); m.addQuadCurve(to: p(7.5, 20), control: p(3.5, 26.5))
        c.stroke(m, with: .color(Color(hex: 0x6A3A25)), style: StrokeStyle(lineWidth: 1.9, lineCap: .round))
        volume(&c, oval(p(0, 11), 14, 9.5), Color(hex: 0xA2583C), Color(hex: 0x74351F), Color(hex: 0x3F180B), rim: 2.6)
        c.fill(oval(p(-2, 8.7), 5, 2.4), with: .color(.white.opacity(0.5)))
    }

    // MARK: Drawing tools
''')
r('''        kind == .fox ? (Color(hex: 0xFFA02A)''','''        kind == .teddy ? (Color(hex: 0xDDA465), Color(hex: 0xC07E40), Color(hex: 0x7F4719), Color(hex: 0x9C5F2C))
            : kind == .fox ? (Color(hex: 0xFFA02A)''')
r('        } else { slothHead(&c) }','        } else if kind == .teddy { teddyHead(&c) } else { slothHead(&c) }')
r('(fox ? 62 : 78)','(fox ? 62 : kind == .teddy ? 80 : 78)'); r('(fox ? 3.4 : 1)','(fox ? 3.4 : 1)')
open('Fig.swift','w').write(s)
