import SwiftUI

/// The greeting and "Sloth Cinema" on the stage, lettered for the season: projected like an old film on the
/// summer's open-air screen, in dancing colours in spring, icy in winter, golden for the ceremonies…
struct StageTitle: View {
    enum Look {
        case plain, projected, spring, winter, autumn, christmas, halloween, valentine, gold, bastille, party
    }

    let greeting: String
    let subtitle: String
    let look: Look
    /// How wide each line may be.
    let width: CGFloat
    let subWidth: CGFloat

    var body: some View {
        VStack(spacing: 2) {
            title
                .lineLimit(1).minimumScaleFactor(0.3)
                .shadow(color: .black.opacity(look == .projected ? 0 : 0.9), radius: 4)
                .frame(maxWidth: width)
            Text(subtitle)
                .font(.caption2.weight(.semibold)).textCase(.uppercase).tracking(2.5)
                .foregroundStyle(subColor)
                .shadow(color: .black.opacity(look == .projected ? 0 : 0.9), radius: 3)
                .lineLimit(1).minimumScaleFactor(0.5)
                .frame(maxWidth: subWidth)
        }
    }

    @ViewBuilder private var title: some View {
        switch look {
        case .plain: Text(greeting).font(serif).foregroundStyle(.white)
        case .projected: Text(greeting).font(.system(.title3, design: .serif).weight(.bold)).foregroundStyle(Color(hex: 0xF4EAD2))
        case .spring: letters([0xFFB3D1, 0xFFE27A, 0xB9F0A8, 0xA8E4FF, 0xFFFFFF], font: round, dance: 2.5)
        case .party: letters([0xFF8FC0, 0xFFD54A, 0x7DEBD2, 0xBBA8FF, 0xFFFFFF], font: round, dance: 2.5)
        case .bastille: flag
        case .winter: Text(greeting).font(serif).foregroundStyle(shine([0xFFFFFF, 0xE3F3FF, 0x9CCDF5]))
        case .autumn: Text(greeting).font(serif.italic()).foregroundStyle(shine([0xFFE9B8, 0xFFC163, 0xF08A3C]))
        case .christmas: Text(greeting).font(.custom("SnellRoundhand-Black", size: 22, relativeTo: .title2)).foregroundStyle(shine([0xFFFBEA, 0xFFE9A8, 0xF2C14E]))
        case .halloween: Text(greeting).font(.custom("Chalkduster", size: 21, relativeTo: .title2)).foregroundStyle(shine([0xFFD98A, 0xFF9A2E, 0xF2661B]))
        case .valentine: Text(greeting).font(script).foregroundStyle(shine([0xFFFFFF, 0xFFD3E2, 0xFF9DBF]))
        case .gold: Text(greeting).font(.custom("Didot-Bold", size: 23, relativeTo: .title2)).foregroundStyle(shine([0xFFF6D2, 0xF6CF55, 0xD9A02B]))
        }
    }

    private var serif: Font { .system(.title2, design: .serif).weight(.bold) }
    private var round: Font { .system(.title2, design: .rounded).weight(.black) }
    private var script: Font { .custom("SnellRoundhand-Black", size: 27, relativeTo: .title2) }

    private var subColor: Color {
        switch look {
        case .projected: return Color(hex: 0xD9C9A3)
        case .winter: return Color(hex: 0xD6ECFF)
        case .valentine: return Color(hex: 0xFFC9DB)
        default: return Color(hex: 0xF6CF55)
        }
    }

    private func shine(_ c: [UInt32]) -> LinearGradient {
        LinearGradient(colors: c.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)
    }

    /// Each letter its own colour, a little up or down (one text, so that a long name still shrinks to fit).
    private func letters(_ colors: [UInt32], font: Font, dance: CGFloat) -> Text {
        var all = AttributedString()
        for (i, ch) in greeting.enumerated() {
            var a = AttributedString(String(ch))
            a.foregroundColor = Color(hex: colors[i % colors.count])
            a.baselineOffset = i % 2 == 0 ? dance / 2 : -dance / 2
            all += a
        }
        return Text(all).font(font)
    }

    /// Blue, white, red, a third each (a light blue: it's on a night sky).
    private var flag: Text {
        let n = max(1, greeting.count)
        var all = AttributedString()
        for (i, ch) in greeting.enumerated() {
            var a = AttributedString(String(ch))
            a.foregroundColor = Color(hex: [0x8DB6FF, 0xFFFFFF, 0xFF7B7B][min(2, i * 3 / n)])
            all += a
        }
        return Text(all).font(serif)
    }
}

/// An old silent film's title card, flickering on the summer's open-air screen.
struct OldFilm: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 10, paused: reduceMotion)) { tl in
            let n = reduceMotion ? 3 : Int(tl.date.timeIntervalSinceReferenceDate * 10) % 100_000
            Canvas { ctx, s in
                func rnd(_ k: Int) -> CGFloat { let x = sin(Double(n * 37 + k * 311) * 12.9898) * 43758.5453; return CGFloat(x - floor(x)) }
                let all = Path(CGRect(origin: .zero, size: s))
                ctx.fill(all, with: .radialGradient(Gradient(colors: [Color(hex: 0x4A4032), Color(hex: 0x14100B)]), center: CGPoint(x: s.width / 2, y: s.height / 2),
                                                    startRadius: 4, endRadius: s.width * 0.62))
                // The lamp isn't steady
                ctx.fill(all, with: .color(Color(hex: 0xFFE9BE).opacity(0.03 + 0.05 * rnd(1))))
                // A fine double frame, with a curl in each corner
                let gold = Color(hex: 0xE9DBB8).opacity(0.75), dy = (rnd(2) - 0.5) * 0.8
                for (inset, wide) in [(5, 1.2), (8, 0.6)] as [(CGFloat, CGFloat)] {
                    ctx.stroke(Path(roundedRect: CGRect(x: inset, y: inset + dy, width: s.width - inset * 2, height: s.height - inset * 2), cornerRadius: 3), with: .color(gold), lineWidth: wide)
                }
                for x in [12, s.width - 12] { for y in [12, s.height - 12] {
                    ctx.stroke(Path(ellipseIn: CGRect(x: x - 2.5, y: y - 2.5 + dy, width: 5, height: 5)), with: .color(gold), lineWidth: 0.8)
                } }
                // Scratches and dust
                for k in 0..<2 where rnd(10 + k) > 0.45 {
                    let x = s.width * rnd(20 + k)
                    var l = Path(); l.move(to: CGPoint(x: x, y: 0)); l.addLine(to: CGPoint(x: x + 1.5, y: s.height))
                    ctx.stroke(l, with: .color(.white.opacity(0.22)), lineWidth: 0.6)
                }
                for k in 0..<7 {
                    let r = 0.5 + rnd(30 + k) * 0.9
                    ctx.fill(Path(ellipseIn: CGRect(x: s.width * rnd(40 + k), y: s.height * rnd(50 + k), width: r * 2, height: r * 2)), with: .color(.white.opacity(0.35)))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
