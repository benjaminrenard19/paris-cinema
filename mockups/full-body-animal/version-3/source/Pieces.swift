import SwiftUI
enum Outfit {
    case party, topHat, bow, bowTie, flower, starGlasses, strawHat, beret, sunglasses, cap, witch, scarf, santa, umbrella

    static func of(month: Int?, birthday: Bool) -> Outfit {
        guard let month, !birthday else { return .party }
        return [.topHat, .bow, .bowTie, .flower, .starGlasses, .strawHat, .beret, .sunglasses, .cap, .witch, .scarf, .santa][(month - 1) % 12]
    }

    /// Where it goes: on the head, over the eyes or round the neck.
    enum Spot { case head, eyes, neck, side }
    var spot: Spot {
        switch self {
        case .starGlasses, .sunglasses: return .eyes
        case .bowTie, .scarf: return .neck
        case .umbrella: return .side
        default: return .head
        }
    }
}

struct OutfitPiece: View {
    let outfit: Outfit
    let s: CGFloat

    var body: some View {
        switch outfit {
        case .umbrella: Text("☂️").font(.system(size: s * 0.8)).fixedSize().rotationEffect(.degrees(-16))
        case .party: PartyHat().frame(width: s * 0.4, height: s * 0.5).rotationEffect(.degrees(8)).offset(y: -s * 0.16)
        case .santa: SantaHat().frame(width: s * 0.56, height: s * 0.42).rotationEffect(.degrees(-10)).offset(x: s * 0.05, y: -s * 0.08)
        case .topHat: Text("🎩").font(.system(size: s * 0.52)).fixedSize().rotationEffect(.degrees(8)).offset(y: -s * 0.14)
        case .bow: Text("🎀").font(.system(size: s * 0.42)).fixedSize().rotationEffect(.degrees(14)).offset(x: s * 0.2, y: s * 0.06)
        case .flower: Text("🌺").font(.system(size: s * 0.36)).fixedSize().offset(x: -s * 0.24, y: s * 0.1)
        case .strawHat: Text("👒").font(.system(size: s * 0.66)).fixedSize().offset(y: -s * 0.06)
        case .cap: Text("🎓").font(.system(size: s * 0.6)).fixedSize().rotationEffect(.degrees(-6)).offset(y: -s * 0.06)
        case .beret: Beret().frame(width: s * 0.66, height: s * 0.34).rotationEffect(.degrees(-10)).offset(x: -s * 0.04)
        case .witch: WitchHat().frame(width: s * 0.74, height: s * 0.62).rotationEffect(.degrees(6)).offset(y: -s * 0.16)
        case .bowTie: BowTie().frame(width: s * 0.44, height: s * 0.24)
        case .scarf: Scarf().frame(width: s * 0.74, height: s * 0.48).offset(y: s * 0.1)
        case .sunglasses: Glasses(stars: false).frame(width: s * 0.72, height: s * 0.26)
        case .starGlasses: Glasses(stars: true).frame(width: s * 0.84, height: s * 0.36)
        }
    }
}

private struct Beret: View {
    var body: some View {
        Canvas { ctx, s in
            let w = s.width, h = s.height
            var stalk = Path()
            stalk.move(to: CGPoint(x: w * 0.5, y: h * 0.2)); stalk.addLine(to: CGPoint(x: w * 0.54, y: 0))
            ctx.stroke(stalk, with: .color(Color(hex: 0x16255E)), style: StrokeStyle(lineWidth: h * 0.12, lineCap: .round))
            ctx.fill(Path(ellipseIn: CGRect(x: 0, y: h * 0.12, width: w, height: h * 0.66)),
                     with: .linearGradient(Gradient(colors: [Color(hex: 0x3D5CC4), Color(hex: 0x1B2E78)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.2, y: h * 0.66, width: w * 0.62, height: h * 0.24), cornerRadius: h * 0.12), with: .color(Color(hex: 0x16255E)))
        }
    }
}

struct WitchHat: View {
    var body: some View {
        Canvas { ctx, s in
            let w = s.width, h = s.height
            var cone = Path()
            cone.move(to: CGPoint(x: w * 0.24, y: h * 0.84))
            cone.addQuadCurve(to: CGPoint(x: w * 0.68, y: h * 0.04), control: CGPoint(x: w * 0.42, y: h * 0.3))
            cone.addQuadCurve(to: CGPoint(x: w * 0.76, y: h * 0.84), control: CGPoint(x: w * 0.6, y: h * 0.36))
            cone.closeSubpath()
            let cloth = GraphicsContext.Shading.linearGradient(Gradient(colors: [Color(hex: 0x6A44A8), Color(hex: 0x2E1A56)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h))
            ctx.fill(Path(ellipseIn: CGRect(x: 0, y: h * 0.72, width: w, height: h * 0.26)), with: cloth)
            ctx.fill(cone, with: cloth)
            ctx.drawLayer { l in
                l.clip(to: cone)
                l.fill(Path(CGRect(x: 0, y: h * 0.66, width: w, height: h * 0.14)), with: .color(Color(hex: 0xFF9A2E)))
            }
        }
    }
}

private struct BowTie: View {
    var body: some View {
        Canvas { ctx, s in
            let w = s.width, h = s.height, red = GraphicsContext.Shading.color(Color(hex: 0xC8202F))
            for m in [CGFloat(0), 1] {
                var wing = Path()
                wing.move(to: CGPoint(x: w / 2, y: h / 2))
                wing.addQuadCurve(to: CGPoint(x: w * m, y: 0), control: CGPoint(x: w * (0.5 + (m - 0.5) * 0.5), y: h * 0.1))
                wing.addQuadCurve(to: CGPoint(x: w * m, y: h), control: CGPoint(x: w * (0.5 + (m - 0.5) * 0.86), y: h / 2))
                wing.addQuadCurve(to: CGPoint(x: w / 2, y: h / 2), control: CGPoint(x: w * (0.5 + (m - 0.5) * 0.5), y: h * 0.9))
                ctx.fill(wing, with: red)
                ctx.stroke(wing, with: .color(Color(hex: 0xE8B931)), lineWidth: max(0.8, h * 0.07))
            }
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.41, y: h * 0.26, width: w * 0.18, height: h * 0.48), cornerRadius: h * 0.12), with: .color(Color(hex: 0xE8B931)))
        }
    }
}

private struct Scarf: View {
    var body: some View {
        Canvas { ctx, s in
            let w = s.width, h = s.height, wool = Color(hex: 0xD8423A), stripe = Color(hex: 0xFFE6C2)
            let tail = CGRect(x: w * 0.6, y: h * 0.2, width: w * 0.2, height: h * 0.76)
            ctx.fill(Path(roundedRect: tail, cornerRadius: w * 0.03), with: .color(Color(hex: 0xB4322C)))
            ctx.fill(Path(CGRect(x: tail.minX, y: h * 0.66, width: tail.width, height: h * 0.09)), with: .color(stripe))
            var band = Path()
            band.move(to: CGPoint(x: w * 0.07, y: h * 0.14))
            band.addQuadCurve(to: CGPoint(x: w * 0.93, y: h * 0.14), control: CGPoint(x: w / 2, y: h * 0.5))
            ctx.stroke(band, with: .color(wool), style: StrokeStyle(lineWidth: h * 0.28, lineCap: .round))
            ctx.stroke(band, with: .color(stripe), style: StrokeStyle(lineWidth: h * 0.28, dash: [w * 0.05, w * 0.13], dashPhase: w * 0.04))
        }
    }
}

private struct Glasses: View {
    let stars: Bool
    var body: some View {
        Canvas { ctx, s in
            let w = s.width, h = s.height, frame = Color(hex: stars ? 0xFFC933 : 0x111116)
            var bridge = Path()
            bridge.move(to: CGPoint(x: w * 0.36, y: h * 0.4)); bridge.addLine(to: CGPoint(x: w * 0.64, y: h * 0.4))
            ctx.stroke(bridge, with: .color(frame), lineWidth: h * 0.12)
            for x in [0.24, 0.76] {
                let c = CGPoint(x: w * x, y: h * 0.5)
                var lens = Path()
                if stars {
                    for i in 0..<10 {
                        let a = Double(i) / 10 * 2 * .pi - .pi / 2, r = i % 2 == 0 ? h * 0.52 : h * 0.27
                        let p = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
                        i == 0 ? lens.move(to: p) : lens.addLine(to: p)
                    }
                    lens.closeSubpath()
                } else {
                    lens = Path(roundedRect: CGRect(x: c.x - w * 0.2, y: h * 0.12, width: w * 0.4, height: h * 0.8), cornerSize: CGSize(width: w * 0.12, height: h * 0.4))
                }
                ctx.fill(lens, with: .linearGradient(Gradient(colors: stars ? [Color(hex: 0x7A3FA0), Color(hex: 0x2A1440)] : [Color(hex: 0x3A3A48), Color(hex: 0x08080C)]),
                                                     startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: h)))
                ctx.stroke(lens, with: .color(frame), style: StrokeStyle(lineWidth: h * 0.1, lineJoin: .round))
                var shine = Path()
                shine.move(to: CGPoint(x: c.x - w * 0.07, y: h * 0.36)); shine.addLine(to: CGPoint(x: c.x - w * 0.02, y: h * 0.28))
                ctx.stroke(shine, with: .color(.white.opacity(0.8)), style: StrokeStyle(lineWidth: h * 0.07, lineCap: .round))
            }
        }
    }
}

