import SwiftUI

// MARK: - Your animal with its whole body
//
// The fox and the sloth, drawn whole: the fox keeps its emoji head on a drawn body and stays on the boards,
// the sloth hangs from the rod by its four limbs (it's the only animal that hangs). They breathe, eat, stretch,
// sleep, react to a tap and dress for the season or the event. One switch per place, in My profile.
// Small spots (friends, ballots, leaderboards) keep the plain emoji.

/// Where the whole body can show, each with its own switch (on unless you turn it off).
enum BodyPlace: String, CaseIterable, Identifiable {
    case stage, celebrations, calendars, stories
    var id: String { rawValue }
    /// No dot in it: SwiftUI misses changes to dotted keys.
    var key: String { "fullBody" + rawValue.capitalized }
    var isOn: Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }

    var title: String {
        switch self {
        case .stage: return String(localized: "Films page stage")
        case .celebrations: return String(localized: "Celebrations")
        case .calendars: return String(localized: "Advent and awards calendars")
        case .stories: return String(localized: "Stories and shared pictures")
        }
    }
}

enum BodyKind {
    case fox, sloth, teddy

    init?(_ emoji: String) {
        switch emoji {
        case "🦊": self = .fox
        case Animal.sloth: self = .sloth
        case "🧸": self = .teddy
        default: return nil
        }
    }

    /// The body to draw for this animal in that place; nil: its emoji, as before.
    static func at(_ place: BodyPlace, _ emoji: String) -> BodyKind? { place.isOn ? BodyKind(emoji) : nil }
}

/// What it wears on its body, and its accessory.
enum BodyWear {
    case winter, spring, summer, autumn, christmas, halloween, newYear, valentine, bastille, birthday, cannes, awards, feteCinema, pyjamas

    init(_ o: Outfit) {
        switch o {
        case .party: self = .birthday
        case .topHat: self = .newYear
        case .bow: self = .valentine
        case .bowTie: self = .awards
        case .flower: self = .spring
        case .starGlasses: self = .cannes
        case .strawHat, .sunglasses: self = .summer
        case .beret: self = .bastille
        case .cap, .umbrella: self = .autumn
        case .witch: self = .halloween
        case .scarf: self = .winter
        case .santa: self = .christmas
        }
    }

    /// Cloth: light, base, dark, trim.
    fileprivate var cloth: (UInt32, UInt32, UInt32, UInt32) {
        switch self {
        case .winter: return (0x5F9BD8, 0x2F6DB4, 0x173F75, 0xF4F7FC)
        case .spring: return (0xFFE27A, 0xF6C22E, 0xB98508, 0xFFFFFF)
        case .summer: return (0x4FD0C6, 0x17A39B, 0x0A6A68, 0xFFE07A)
        case .autumn: return (0xB5563A, 0x8E3522, 0x571B10, 0xE8B25A)
        case .christmas: return (0x3F9A5C, 0x1F7440, 0x0D4524, 0xF7F2E6)
        case .halloween: return (0x6A44A8, 0x46297C, 0x22113F, 0xFF9A2E)
        case .newYear: return (0x44506E, 0x232C46, 0x0E1322, 0xFFFFFF)
        case .valentine: return (0xFFA6C4, 0xF2749F, 0xB53E6B, 0xFFE3EC)
        case .bastille: return (0xFFFFFF, 0xF0F1F6, 0xB4B9CC, 0x1F3FA0)
        case .birthday: return (0x8C7BFF, 0x5F4BE0, 0x36269A, 0xFFD54A)
        case .cannes: return (0xFFFFFF, 0xF1EDE4, 0xBDB4A2, 0xFFFFFF)
        case .awards: return (0x3B3F4C, 0x1C1E27, 0x07080C, 0xFFFFFF)
        case .feteCinema: return (0xE2434F, 0xB81E2C, 0x6F0C17, 0xE8B931)
        case .pyjamas: return (0xA9C4F2, 0x7B9CDC, 0x4867A8, 0xFFFFFF)
        }
    }
    fileprivate var jacket: Bool { self == .newYear || self == .cannes || self == .awards }

    /// What it holds or finds beside it; in winter it just shivers.
    var prop: String? {
        switch self {
        case .winter, .pyjamas: return nil
        case .spring: return "🌷"
        case .summer: return "🍦"
        case .autumn: return "🍁"
        case .christmas: return "🎁"
        case .halloween: return "🎃"
        case .newYear: return "🥂"
        case .valentine: return "💌"
        case .bastille: return "🇫🇷"
        case .birthday: return "🎈"
        case .cannes: return "📸"
        case .awards: return "🏆"
        case .feteCinema: return "🎟️"
        }
    }
}

/// What it's doing. The sloth's first ones hang from the rod, the others are on the boards.
enum BodyAct: Equatable {
    case idle, eat, stretch, prop, shiver, leap, wave, yawn, sleep, walk
}

// MARK: - Alive

/// The animal living its day on the stage: it stretches in the morning, eats its popcorn, plays with the season,
/// yawns in the evening and sleeps late at night. A tap makes the fox leap and the sloth wave.
struct LivingAnimal: View {
    let kind: BodyKind
    /// The sloth on its rod; the fox never hangs.
    var hanging = false
    var wear: BodyWear? = nil
    var hat: Outfit? = nil
    var hour = 14
    /// A party or a ceremony: nobody sleeps.
    var awake = false
    var crown = false
    var trophy = false
    /// When it was last tapped (the stage's own button lies over it, so the stage tells it).
    var tapped: Date? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    private var night: Bool { !awake && (hour >= 23 || hour < 6) }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 24, paused: reduceMotion)) { tl in
            let t = reduceMotion ? 0 : max(0, tl.date.timeIntervalSince(start))
            let now = moment(t, tap: reduceMotion ? nil : tapped.map { max(0, tl.date.timeIntervalSince($0)) })
            BodyFigure(kind: kind, hanging: hanging, act: now.act, since: now.since, length: now.length, t: t,
                       wear: now.act == .sleep ? .pyjamas : wear, hat: now.act == .sleep ? nil : hat, crown: crown, trophy: trophy)
                .rotationEffect(.degrees(hanging ? sin(t * 1.2) * 2.5 : 0), anchor: UnitPoint(x: 0.5, y: 0.08))
        }
        .accessibilityHidden(true)
    }

    /// Woken by a tap, it stays up this long.
    private static let awakeFor = 7.0

    private func moment(_ t: Double, tap: Double?) -> (act: BodyAct, since: Double, length: Double) {
        let hello: Double = kind == .sloth ? 2.6 : 1.1
        if let tap, tap < hello { return (kind == .sloth ? .wave : .leap, tap, hello) }
        if night {
            if let tap, tap < Self.awakeFor { return (.idle, tap - hello, Self.awakeFor - hello) }
            return (.sleep, t, .infinity)
        }
        // Its little routine, over and over
        let season: BodyAct = wear == .winter ? .shiver : .prop
        let morning = hour < 12, evening = hour >= 19
        let steps: [(BodyAct, Double)] = [(.idle, 4), (morning ? .stretch : .eat, 4.5), (.idle, 5), (season, 5),
                                          (.idle, 4), (evening && kind == .sloth ? .yawn : .eat, evening && kind == .sloth ? 2.2 : 4.5)]
        var left = t.truncatingRemainder(dividingBy: steps.reduce(0) { $0 + $1.1 })
        for s in steps { if left < s.1 { return (s.0, left, s.1) }; left -= s.1 }
        return (.idle, 0, 4)
    }
}

/// Your animal on a card or a picture: its whole body when that place's switch is on, its emoji otherwise.
struct AnimalPicture: View {
    let emoji: String
    let place: BodyPlace
    /// The emoji's size; the body takes about twice that height.
    let size: CGFloat
    var outfit: Outfit? = nil
    var act = BodyAct.idle
    /// A picture to share: no movement.
    var still = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let kind = BodyKind.at(place, emoji) {
            if still || reduceMotion { figure(kind, 0) } else {
                TimelineView(.animation(minimumInterval: 1 / 24)) { tl in figure(kind, tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)) }
            }
        } else {
            Text(emoji).font(.system(size: size))
        }
    }

    private func figure(_ kind: BodyKind, _ t: Double) -> some View {
        BodyFigure(kind: kind, act: act, length: .infinity, t: t, wear: outfit.map(BodyWear.init), hat: outfit)
            // The box is empty above its ears
            .frame(width: size * 1.75, height: size * 2.1875).padding(.top, -size * 0.45)
    }
}

// MARK: - The drawing

private typealias P = CGPoint
private func p(_ x: CGFloat, _ y: CGFloat) -> P { P(x: x, y: y) }
private func mix(_ a: P, _ b: P, _ t: CGFloat) -> P { p(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t) }

/// One picture of the animal, in a box 4 wide by 5 high (200 × 250 inside): paws on the ground at the bottom,
/// or claws on a rod 8% down. Left alone it's still, for stories and shared pictures.
struct BodyFigure: View {
    let kind: BodyKind
    var hanging = false
    var act = BodyAct.idle
    /// Seconds since this act began, how long it lasts, and the time that breathing follows.
    var since = 1.0
    var length = 2.0
    var t = 0.0
    var wear: BodyWear? = nil
    var hat: Outfit? = nil
    var crown = false
    var trophy = false

    private var asleep: Bool { act == .sleep }
    /// 0 → 1 → 0 over the act, with soft ends.
    private var ease: CGFloat {
        let a = min(1, max(0, since / 0.45)), b = length.isFinite ? min(1, max(0, (length - since) / 0.45)) : 1
        let k = min(a, b)
        return CGFloat(k * k * (3 - 2 * k))
    }
    private func wave(_ speed: Double, _ by: CGFloat, _ phase: Double = 0) -> CGFloat { CGFloat(sin(t * speed + phase)) * by }

    var body: some View {
        Color.clear
        .aspectRatio(200 / 250, contentMode: .fit)
        .overlay {
            GeometryReader { g in
                let k = g.size.width / 200
                // Drawn a little past its box on every side: a tail, a leap or a balloon isn't cut at the edge
                Canvas { ctx, _ in
                    var c = ctx
                    c.scaleBy(x: k, y: k)
                    c.translateBy(x: 40, y: 40)
                    stagger(&c)
                    figure(&c)
                }
                .frame(width: 280 * k, height: 330 * k)
                .offset(x: -40 * k, y: -40 * k)
                accessory(k)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: Pose

    private enum Stance { case sit, eat, stand, stretch, leap, foxSleep, hang, hangSleep, slothSit, crawl, nap, bearSit, bearWalk, bearJump, bearNap }

    private var stance: Stance {
        switch (kind, act) {
        case (.fox, .eat): return .eat
        case (.fox, .stretch): return .stretch
        case (.fox, .leap), (.fox, .wave): return .leap
        case (.fox, .sleep): return .foxSleep
        case (.fox, .walk), (.fox, .shiver): return .stand
        case (.fox, _): return .sit
        case (.teddy, .sleep): return .bearNap
        case (.teddy, .walk): return .bearWalk
        case (.teddy, .leap): return .bearJump
        case (.teddy, _): return .bearSit
        case (.sloth, .sleep): return hanging ? .hangSleep : .nap
        case (.sloth, .walk): return .crawl
        case (.sloth, _): return hanging ? .hang : .slothSit
        }
    }

    private var neck: P {
        switch stance {
        case .sit: return p(100, 134)
        case .eat: return p(100, 152)
        case .stand: return p(64, 154)
        case .stretch: return p(68, 208)
        case .leap: return p(74, 136)
        case .foxSleep: return p(80, 214)
        case .hang: return p(62, 158)
        case .hangSleep: return p(98, 152)
        case .slothSit: return p(100, 146)
        case .crawl, .nap: return p(68, 200)
        case .bearSit, .bearWalk, .bearJump: return p(100, 146)
        case .bearNap: return p(80, 206)
        }
    }

    private var head: (at: P, tilt: Double) {
        let bob = wave(2, 0.8), sway = Double(wave(0.7, 3))
        let propping = act == .prop ? Double(ease) : 0
        switch stance {
        // It looks at what's beside it, and sniffs
        case .sit: return (p(100 - 6 * propping, 104 + bob + CGFloat(propping) * (3 + wave(5, 1.5))), sway - 9 * propping)
        case .eat: return (p(100, 124 + max(0, wave(3.2, 9)) * ease), -4 + sway * 0.4)
        case .stand: return (p(58, 124 + bob), sway * 0.6)
        case .stretch: return (p(56, 180 + bob * 2), -6)
        case .leap: return (p(64, 108), -8)
        case .foxSleep: return (p(66, 188 + wave(1.4, 0.8)), -8)
        case .hang: return (p(50, 128 + bob), -10 + sway)
        case .hangSleep: return (p(92, 122 + wave(1.4, 1)), -14)
        case .slothSit: return (p(100, 116 + bob), sway)
        case .crawl: return (p(58, 172 + bob), -6)
        case .bearSit: return (p(100, 108 + bob), sway + 5 * propping)
        case .bearWalk: return (p(100, 106), Double(wave(7, 4)))
        case .bearJump: return (p(100, 106), Double(wave(9, 5)))
        case .bearNap: return (p(62, 194 + wave(1.4, 0.8)), -16)
        case .nap: return (p(56, 194 + wave(1.4, 0.8)), -12)
        }
    }

    /// The awake fox has a small body under its head, as when it sleeps; sitting, it's rounder than it is tall.
    private var shrink: (x: CGFloat, y: CGFloat) {
        let breath = 1 + wave(2.2, 0.014)
        switch stance {
        case .sit: return (0.9, 0.72 * breath)
        case .eat: return (0.9, 0.78 * breath)
        case .stand, .leap: return (0.8, 0.76)
        case .stretch: return (0.84, 0.8)
        default: return (1, 1)
        }
    }
    private var small: Bool { shrink.x != 1 }
    private var grow: CGFloat { small ? 1.14 : 1 }
    private var lift: CGFloat { small ? (236 - neck.y) * (1 - shrink.y) : 0 }

    /// The whole figure's own movements: the leap, the shiver, and a little squash when it changes pose.
    private var jump: CGFloat { stance == .leap || stance == .bearJump ? -CGFloat(sin(.pi * min(1, max(0, since / length)))) * 26 : 0 }
    private func stagger(_ c: inout GraphicsContext) {
        if act == .shiver { c.translateBy(x: CGFloat(sin(since * 42)) * 1.1 * ease * CGFloat(max(0, sin(since * 2.5))), y: 0) }
        c.translateBy(x: 0, y: jump)
        if kind == .fox || !hanging, !asleep, t > 0, since < 0.28 {
            let k = 1 - 0.09 * CGFloat(sin(.pi * since / 0.28))
            c.translateBy(x: 100, y: 236); c.scaleBy(x: 2 - k, y: k); c.translateBy(x: -100, y: -236)
        }
    }

    private func figure(_ c: inout GraphicsContext) {
        let ground = c
        if kind == .fox, act == .prop, let e = wear?.prop { floorProp(&c, e) }
        if small {
            c.translateBy(x: 100, y: 236); c.scaleBy(x: grow, y: grow); c.translateBy(x: -100, y: -236 + lift)
            c.translateBy(x: neck.x, y: neck.y); c.scaleBy(x: shrink.x, y: shrink.y); c.translateBy(x: -neck.x, y: -neck.y)
        }
        parts(&c)
        c = ground
        if trophy, !asleep { c.draw(Text(verbatim: "🏆").font(.system(size: 34)), at: hanging ? p(152, 196) : p(150, 218)) }
        if asleep { snore(&c) }
    }

    /// Beside the fox: the season's treat on the boards, a leaf coming down in autumn, a balloon tugging at its string.
    private func floorProp(_ c: inout GraphicsContext, _ e: String) {
        var at = p(24, 214)
        if e == "🍁" { let k = CGFloat(min(1, since / 2.6)); at = p(26 + CGFloat(sin(since * 3)) * 12 * (1 - k), 120 + 96 * k) }
        if e == "🎈" { at = p(26 + wave(1.3, 3), 176 + wave(1.9, 3)) }
        c.drawLayer { l in l.opacity = Double(ease); l.draw(Text(verbatim: e).font(.system(size: 40)), at: at) }
    }

    private func snore(_ c: inout GraphicsContext) {
        for i in 0..<3 {
            let k = (t * 0.28 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
            let from = hanging ? p(118, 96) : p(96, 150)
            c.drawLayer { l in
                l.opacity = sin(k * .pi) * 0.9
                l.draw(Text(verbatim: "z").font(.system(size: 13 + 9 * k, weight: .heavy, design: .rounded)).foregroundStyle(.white),
                       at: p(from.x + CGFloat(k) * 26 + CGFloat(sin(k * 7)) * 4, from.y - CGFloat(k) * 40))
            }
        }
    }

    // MARK: Parts, back to front

    private func parts(_ c: inout GraphicsContext) {
        switch stance {
        case .sit, .eat:
            let wag = wave(act == .prop ? 5 : 1.6, act == .prop ? 8 : 5)
            brush(&c, [p(132, 214), p(196, 240), p(204 + wag * 0.5, 172), p(172 + wag, 132 + abs(wag) * 0.4)], 1.25)
            let n = neck.y
            var b = Path()
            b.move(to: p(100, n - 14))
            b.addCurve(to: p(140, 210), control1: p(126, n - 10), control2: p(134, 168)); b.addCurve(to: p(100, 236), control1: p(142, 230), control2: p(126, 236))
            b.addCurve(to: p(60, 210), control1: p(74, 236), control2: p(58, 230)); b.addCurve(to: p(100, n - 14), control1: p(66, 168), control2: p(74, n - 10))
            fur(&c, b, 11)
            bib(&c, b, oval(p(100, 168), 38, 74))
            cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 200, height: 196)))
            shirtFront(&c, b)
            for s in [-1, 1] as [CGFloat] {
                fur(&c, oval(p(100 + s * 32, 212), 34, 44, Double(s) * -12), 8)
                paw(&c, p(100 + s * 36, 231), 30, 14)
            }
            if stance == .eat {
                paw(&c, p(80, 230), 20, 15); paw(&c, p(120, 230), 20, 15)
                collar(&c); drawHead(&c)
                c.draw(Text(verbatim: "🍿").font(.system(size: 50)), at: p(100, 208))
                // A piece hops up to its mouth
                let k = CGFloat((since * 0.51 + 0.2).truncatingRemainder(dividingBy: 1))
                if t > 0, k < 0.5 { c.fill(oval(p(100 + sin(k * 9) * 8, 190 - sin(k * 2 * .pi) * 30), 7, 6), with: .color(Color(hex: 0xFFF1C4))) }
                return
            }
            badge(&c, p(100, 157))
            for x in [89, 111] as [CGFloat] { foreleg(&c, [p(x, 178), p(x, 204), p(x, 228)], 9.5) }
        case .stand:
            let step = act == .walk ? wave(7, 7) : 0, wag = wave(2, 5)
            brush(&c, [p(150, 164), p(196, 176), p(202 + wag * 0.5, 128), p(182 + wag, 100)])
            foreleg(&c, [p(82, 180), p(86, 204), p(84 - step, 230)], 9, far: true); foreleg(&c, [p(134, 180), p(144, 206), p(134 + step, 230)], 11, far: true)
            let b = limb([p(76, 172), p(108, 164), p(142, 172)]) { t in 24 - 2 * sin(t * .pi) }
            fur(&c, b, 11); bib(&c, b, oval(p(64, 180), 34, 48, -14)); cloth(&c, b, Path(CGRect(x: 78, y: 0, width: 50, height: 250)))
            foreleg(&c, [p(66, 184), p(65, 206), p(64 + step, 230)], 10)
            foreleg(&c, [p(148, 178), p(160, 206), p(150 - step, 230)], 15)
        case .stretch:
            let wag = wave(3, 6), reach = wave(1.6, 4)
            brush(&c, [p(150, 166), p(188, 156), p(200 + wag * 0.5, 112), p(176 + wag, 84)])
            foreleg(&c, [p(136, 176), p(146, 204), p(138, 230)], 11, far: true); foreleg(&c, [p(80, 214), p(58, 222), p(40 - reach, 230)], 9, far: true)
            let b = limb([p(80, 208), p(108, 190), p(142, 172)]) { t in 21 + 3 * t }
            fur(&c, b, 11); bib(&c, b, oval(p(66, 214), 30, 40)); cloth(&c, b, Path(CGRect(x: 86, y: 0, width: 44, height: 250)))
            foreleg(&c, [p(148, 178), p(160, 206), p(152, 230)], 15)
            foreleg(&c, [p(74, 218), p(50, 230), p(26 - reach, 232)], 9.5)
        case .leap:
            brush(&c, [p(148, 160), p(188, 164), p(202, 120), p(182, 88)])
            foreleg(&c, [p(84, 160), p(66, 176), p(56, 198)], 9, far: true); foreleg(&c, [p(136, 172), p(156, 190), p(158, 216)], 11, far: true)
            let b = limb([p(80, 152), p(110, 148), p(140, 164)]) { t in 23 - 1.5 * sin(t * .pi) }
            fur(&c, b, 11); bib(&c, b, oval(p(68, 158), 32, 46, -20)); cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 42, height: 250)))
            foreleg(&c, [p(72, 164), p(48, 172), p(30, 188)], 9.5)
            foreleg(&c, [p(144, 172), p(170, 184), p(182, 208)], 14)
        case .foxSleep:
            let puff = wave(1.4, 1.6)
            let b = oval(p(114, 202 - puff / 2), 108, 66 + puff); fur(&c, b, 13); cloth(&c, b, oval(p(92, 200), 74, 120))
            fur(&c, oval(p(142, 212), 46, 40, -14), 9)
            brush(&c, [p(162, 206), p(170, 246), p(114, 240), p(56, 224)])
        case .hang:
            hangingSloth(&c); return
        case .hangSleep:
            slothLimb(&c, [p(76, 130), p(58, 78), p(72, 24)], far: true); slothLimb(&c, [p(136, 130), p(152, 80), p(136, 24)], far: true)
            let puff = wave(1.4, 1)
            let b = limb([p(88, 140), p(108, 158), p(132, 140)]) { t in 31 + puff + 3 * sin(t * .pi) }
            fur(&c, b, 13); cloth(&c, b, Path(CGRect(x: 0, y: 136, width: 200, height: 100)))
            slothLimb(&c, [p(140, 146), p(172, 88), p(158, 24)]); slothLimb(&c, [p(72, 152), p(36, 94), p(50, 24)])
        case .slothSit:
            sittingSloth(&c); return
        case .bearSit, .bearWalk, .bearJump:
            teddy(&c); return
        case .bearNap:
            teddyAsleep(&c); return
        case .crawl, .nap:
            let step = act == .walk ? wave(3, 8) : 0
            slothLimb(&c, [p(86, 208), p(72, 222), p(58 - step, 232)], far: true); slothLimb(&c, [p(142, 208), p(158, 220), p(146 + step, 232)], far: true)
            let puff = asleep ? wave(1.4, 1) : 0
            let b = limb([p(80, 204), p(110, 192 - puff), p(146, 204)]) { t in 25 + puff + 3 * sin(t * .pi) }
            fur(&c, b, 12); cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 46, height: 250)))
            slothLimb(&c, [p(152, 208), p(176, 218), p(168 - step, 231)])
            collar(&c)
            if asleep { slothLimb(&c, [p(88, 216), p(56, 230), p(24, 230)]); drawHead(&c) }
            else { drawHead(&c); slothLimb(&c, [p(82, 212), p(46, 214), p(22 + step, 230)]) }
            return
        }
        collar(&c)
        drawHead(&c)
    }

    /// Slung under the rod like a hammock; one arm lets go to wave, stretch, or hold something.
    private func hangingSloth(_ c: inout GraphicsContext) {
        slothLimb(&c, [p(82, 148), p(70, 84), p(78, 24)], far: true); slothLimb(&c, [p(136, 148), p(152, 88), p(142, 24)], far: true)
        let breath = wave(2, 0.7)
        let b = limb([p(82, 154), p(113, 164), p(144, 152)], bend: 0.4) { t in 26 + breath + 6 * sin(t * .pi) }
        fur(&c, b, 12)
        c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 5)); l.fill(oval(p(113, 134), 70, 34), with: .color(Color(hex: 0xD8BC9C))) }
        cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 46, height: 250)))
        slothLimb(&c, [p(148, 152), p(176, 92), p(164, 24)])
        // The free arm, from the rod (0) to where it's going (1)
        let hand: P, elbow: P, holds: String?
        switch act {
        case .wave, .leap: (hand, elbow, holds) = (p(46 + wave(9, 14), 210 - abs(wave(9, 6))), p(88, 206), nil)
        case .stretch: (hand, elbow, holds) = (p(72, 232 + wave(1.6, 4)), p(92, 200), nil)
        case .eat: let up = max(0, wave(1.7, 18)); (hand, elbow, holds) = (p(72, 208 - up), p(104, 204 - up * 0.4), "🍿")
        case .prop: (hand, elbow, holds) = (p(70, 208 + wave(2, 3)), p(104, 204), wear?.prop)
        default: (hand, elbow, holds) = (p(102, 24), p(108, 92), nil)
        }
        let down = [.wave, .leap, .stretch, .eat, .prop].contains(act) ? ease : 0
        let arm = [mix(p(88, 156), p(92, 161), down), mix(p(108, 92), elbow, down), mix(p(102, 24), hand, down)]
        if down < 0.5 { slothLimb(&c, arm) }
        collar(&c); drawHead(&c)
        if down >= 0.5 {
            if let e = holds { c.drawLayer { l in l.opacity = Double(down * 2 - 1); l.draw(Text(verbatim: e).font(.system(size: e == "🍿" ? 46 : 42)), at: p(arm[2].x - 16, arm[2].y - 12)) } }
            slothLimb(&c, arm)
        }
    }

    private func sittingSloth(_ c: inout GraphicsContext) {
        for s in [-1, 1] as [CGFloat] { slothLimb(&c, [p(100 + s * 22, 216), p(100 + s * 44, 222), p(100 + s * 62, 226)], toesUp: true) }
        let breath = wave(2, 0.8)
        var b = Path()
        b.move(to: p(100, 130)); b.addCurve(to: p(138 + breath, 206), control1: p(126, 132), control2: p(136, 172)); b.addCurve(to: p(100, 236), control1: p(140, 230), control2: p(124, 236))
        b.addCurve(to: p(62 - breath, 206), control1: p(76, 236), control2: p(60, 230)); b.addCurve(to: p(100, 130), control1: p(64, 172), control2: p(74, 132))
        fur(&c, b, 12)
        c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 3)); l.fill(oval(p(100, 200), 46, 54), with: .color(Color(hex: 0xD2B493))) }
        cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 200, height: 214)))
        shirtFront(&c, b); badge(&c, p(100, 178))
        collar(&c); drawHead(&c)
        let rest = [p(76, 162), p(52, 186), p(70, 212)], restR = [p(124, 162), p(148, 186), p(130, 212)]
        func to(_ a: [P], _ b: [P]) -> [P] { zip(a, b).map { mix($0, $1, ease) } }
        switch act {
        case .wave, .leap:
            slothLimb(&c, to(rest, act == .leap ? [p(76, 162), p(38, 150), p(26 - wave(9, 5), 104)] : rest))
            slothLimb(&c, to(restR, [p(124, 162), p(162, 150), p(174 + wave(9, act == .leap ? 5 : 12), 104)]))
        case .stretch:
            slothLimb(&c, to(rest, [p(76, 162), p(34, 134), p(34, 80 + wave(1.6, 4))])); slothLimb(&c, to(restR, [p(124, 162), p(166, 134), p(166, 80 + wave(1.6, 4))]))
        case .eat, .prop:
            let up = act == .eat ? max(0, wave(1.7, 16)) : 0
            if let e = act == .eat ? "🍿" : wear?.prop { c.drawLayer { l in l.opacity = Double(ease); l.draw(Text(verbatim: e).font(.system(size: 44)), at: p(100, 198 - up)) } }
            slothLimb(&c, to(rest, [p(76, 162), p(52, 186), p(80, 206 - up)])); slothLimb(&c, to(restR, [p(124, 162), p(148, 186), p(120, 206 - up)]))
        default:
            slothLimb(&c, rest); slothLimb(&c, restR)
        }
    }

    // MARK: The teddy bear, a soft toy with a satin bow and velvet soles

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

    private var coat: (light: Color, base: Color, dark: Color, far: Color) {
        kind == .teddy ? (Color(hex: 0xDDA465), Color(hex: 0xC07E40), Color(hex: 0x7F4719), Color(hex: 0x9C5F2C))
            : kind == .fox ? (Color(hex: 0xFFA02A), Color(hex: 0xF27A12), Color(hex: 0xB9430A), Color(hex: 0xD4600C))
            : (Color(hex: 0xA98566), Color(hex: 0x8A6A4F), Color(hex: 0x553C2A), Color(hex: 0x6F523B))
    }
    private static let sock = Color(hex: 0x4A332B), sockDark = Color(hex: 0x1F1512)

    /// A soft, rounded volume, like the emojis: light from the top left, a darker rim (that melts away at `joint`).
    private func volume(_ c: inout GraphicsContext, _ path: Path, _ l: Color, _ b: Color, _ d: Color, rim: CGFloat, joint: (P, P)? = nil) {
        let r = path.boundingRect
        c.fill(path, with: .radialGradient(Gradient(colors: [l, b]), center: p(r.minX + r.width * 0.4, r.minY + r.height * 0.3), startRadius: 0, endRadius: max(r.width, r.height) * 0.7))
        c.drawLayer { layer in
            layer.clip(to: path)
            layer.addFilter(.blur(radius: rim * 0.42))
            let shade: GraphicsContext.Shading = joint.map {
                .linearGradient(Gradient(stops: [.init(color: d.opacity(0), location: 0.12), .init(color: d.opacity(0.75), location: 0.6)]), startPoint: $0.0, endPoint: $0.1)
            } ?? .color(d.opacity(0.75))
            layer.stroke(path.offsetBy(dx: -1, dy: -1.5), with: shade, lineWidth: rim)
        }
    }

    private func oval(_ c: P, _ w: CGFloat, _ h: CGFloat, _ deg: Double = 0) -> Path {
        Path(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
            .applying(CGAffineTransform(rotationAngle: deg * .pi / 180)).applying(CGAffineTransform(translationX: c.x, y: c.y))
    }

    /// A limb through its joint (or a curve of four points), its thickness given along the way, with round ends.
    private func limb(_ pts: [P], from: CGFloat = 0, bend: CGFloat = 0.62, _ radius: (CGFloat) -> CGFloat) -> Path {
        func at(_ t: CGFloat) -> P {
            if pts.count == 4 { return mix(mix(mix(pts[0], pts[1], t), mix(pts[1], pts[2], t), t), mix(mix(pts[1], pts[2], t), mix(pts[2], pts[3], t), t), t) }
            let m = mix(pts[0], pts[2], 0.5), q = p(pts[1].x + (pts[1].x - m.x) * bend, pts[1].y + (pts[1].y - m.y) * bend)
            return mix(mix(pts[0], q, t), mix(q, pts[2], t), t)
        }
        func heading(_ t: CGFloat) -> CGFloat { let a = at(max(0, t - 0.01)), b = at(min(1, t + 0.01)); return atan2(b.y - a.y, b.x - a.x) }
        func off(_ o: P, _ a: CGFloat, _ r: CGFloat) -> P { p(o.x + cos(a) * r, o.y + sin(a) * r) }
        let n = 20
        var left: [P] = [], right: [P] = []
        for i in 0...n {
            let t = from + (1 - from) * CGFloat(i) / CGFloat(n), a = heading(t), o = at(t), r = radius(t)
            left.append(off(o, a + .pi / 2, r)); right.append(off(o, a - .pi / 2, r))
        }
        let end = (1..<8).map { off(at(1), heading(1) + .pi / 2 - .pi * CGFloat($0) / 8, radius(1)) }
        let start = (1..<8).map { off(at(from), heading(from) - .pi / 2 - .pi * CGFloat($0) / 8, radius(from)) }
        var path = Path()
        path.addLines(left + end + right.reversed() + start); path.closeSubpath()
        return path
    }

    private func fur(_ c: inout GraphicsContext, _ path: Path, _ rim: CGFloat) { volume(&c, path, coat.light, coat.base, coat.dark, rim: rim) }

    private func paw(_ c: inout GraphicsContext, _ at: P, _ w: CGFloat, _ h: CGFloat) {
        volume(&c, oval(at, w, h), Color(hex: 0x6B4A3E), Self.sock, Self.sockDark, rim: 4)
        var toes = Path()
        for d in [-3.6, 3.6] as [CGFloat] { toes.move(to: p(at.x + d, at.y + h * 0.1)); toes.addLine(to: p(at.x + d, at.y + h * 0.36)) }
        c.stroke(toes, with: .color(.black.opacity(0.45)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
    }

    /// One of the fox's legs, in its dark sock. Its top melts into the body, except over the front of a jumper.
    private func foreleg(_ c: inout GraphicsContext, _ pts: [P], _ r0: CGFloat, far: Bool = false) {
        let r: (CGFloat) -> CGFloat = { t in r0 + (6.5 - r0) * min(1, t * 1.3) }
        let outer = c
        if !far, wear == nil || stance != .sit {
            let a = p(pts[0].x + (pts[0].x - pts[1].x) * 0.4, pts[0].y + (pts[0].y - pts[1].y) * 0.4), b = mix(pts[0], pts[1], 0.45)
            c.clipToLayer { $0.fill(Path(CGRect(x: -40, y: -20, width: 300, height: 300)), with: .linearGradient(Gradient(colors: [.clear, .black]), startPoint: a, endPoint: b)) }
        }
        let all = limb(pts, bend: 0.5, r)
        volume(&c, all, far ? coat.base : coat.light, far ? coat.far : coat.base, coat.dark, rim: 6, joint: (pts[0], pts[1]))
        c.drawLayer { l in
            l.clip(to: all); l.addFilter(.blur(radius: 2.4))
            l.fill(limb(pts, from: 0.55, bend: 0.5) { r($0) + 2 }, with: .linearGradient(Gradient(colors: [Self.sock, Self.sockDark]), startPoint: pts[1], endPoint: pts[2]))
        }
        paw(&c, p(pts[2].x - 1.5, pts[2].y + 1), 19, 13)
        c = outer
    }

    private func slothLimb(_ c: inout GraphicsContext, _ pts: [P], far: Bool = false, toesUp: Bool = false) {
        volume(&c, limb(pts, bend: 0.5) { t in 12.5 - 3 * t }, far ? coat.base : coat.light, far ? coat.far : coat.base, coat.dark, rim: 7, joint: far ? nil : (pts[0], pts[1]))
        // Three long claws
        let at = pts[2], r: CGFloat = 9.5, ang = toesUp ? -.pi / 2 + (at.x - 100) * 0.006 : atan2(at.y - pts[1].y, at.x - pts[1].x)
        var k = Path()
        for s in [-0.55, 0, 0.55] as [CGFloat] {
            let o = p(at.x + cos(ang) * r * 0.55 + cos(ang + .pi / 2) * r * s, at.y + sin(ang) * r * 0.55 + sin(ang + .pi / 2) * r * s)
            k.move(to: o)
            k.addQuadCurve(to: p(o.x + cos(ang) * 11, o.y + sin(ang) * 11), control: p(o.x + cos(ang - 0.5) * 7, o.y + sin(ang - 0.5) * 7))
        }
        c.stroke(k, with: .color(Color(hex: 0xA58C6E)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        c.stroke(k, with: .color(Color(hex: 0xEDE0CA)), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
    }

    /// The fox's tail, bushy, with its white tip.
    private func brush(_ c: inout GraphicsContext, _ pts: [P], _ fat: CGFloat = 1) {
        let all = limb(pts) { t in fat * (t < 0.6 ? 6 + 12 * sin(t / 0.6 * .pi / 2) : 0.6 + 17.4 * pow(max(0, 1 - pow((t - 0.6) / 0.4, 1.6)), 0.8)) }
        volume(&c, all, coat.light, coat.base, coat.dark, rim: 10, joint: asleep ? (pts[0], pts[1]) : nil)
        c.drawLayer { l in l.clip(to: all); l.addFilter(.blur(radius: 1.6)); l.fill(limb(pts, from: 0.84) { _ in 22 * fat }, with: .color(Color(hex: 0xFAEBD8))) }
    }

    private func bib(_ c: inout GraphicsContext, _ body: Path, _ area: Path) {
        let r = area.boundingRect
        c.drawLayer { l in
            l.clip(to: body); l.addFilter(.blur(radius: 2.4))
            l.fill(area, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF3E2), Color(hex: 0xE8D2B8)]), startPoint: p(0, r.minY), endPoint: p(0, r.maxY)))
        }
    }

    // MARK: Clothes

    /// A pet's jumper: a band of cloth round the body, trimmed at both ends.
    private func cloth(_ c: inout GraphicsContext, _ body: Path, _ band: Path) {
        guard let w = wear?.cloth else { return }
        let outer = c
        c.clip(to: band)
        volume(&c, body, Color(hex: w.0), Color(hex: w.1), Color(hex: w.2), rim: 10)
        pattern(&c, body)
        c.drawLayer { l in l.clip(to: body); l.stroke(band, with: .color(Color(hex: w.3)), lineWidth: 8) }
        c = outer
    }

    private func pattern(_ c: inout GraphicsContext, _ g: Path) {
        let r = g.boundingRect
        func scattered(_ n: Int, _ draw: (Int, P) -> Void) {
            for i in 0..<n { draw(i, p(r.minX + r.width * CGFloat((i * 37) % 100) / 100, r.minY + r.height * CGFloat((i * 61 + 13) % 100) / 100)) }
        }
        c.drawLayer { l in
            l.clip(to: g)
            switch wear {
            case .winter:
                // Nordic knit: two zigzags and a row of dots
                let y = r.midY
                var z = Path(), x = r.minX - 4, up = true
                z.move(to: p(x, y))
                while x < r.maxX + 6 { x += 6; z.addLine(to: p(x, y + (up ? -7 : 0))); up.toggle() }
                for dy in [0, 13] as [CGFloat] { l.stroke(z.offsetBy(dx: 0, dy: dy), with: .color(.white), style: StrokeStyle(lineWidth: 2.6, lineJoin: .round)) }
                x = r.minX
                while x < r.maxX { l.fill(oval(p(x, y + 2.6), 3, 3), with: .color(Color(hex: 0xFFB7B0))); x += 6 }
            case .bastille:
                var y = r.minY + 6
                while y < r.maxY { l.fill(Path(CGRect(x: r.minX, y: y, width: r.width, height: 3.4)), with: .color(Color(hex: 0x1F3FA0))); y += 9 }
            case .autumn:
                let gold = Color(hex: 0xE8B25A).opacity(0.8)
                var x = r.minX + 3, y = r.minY + 4
                while x < r.maxX { l.fill(Path(CGRect(x: x, y: r.minY, width: 5, height: r.height)), with: .color(.black.opacity(0.22))); l.fill(Path(CGRect(x: x + 7.5, y: r.minY, width: 1.2, height: r.height)), with: .color(gold)); x += 14 }
                while y < r.maxY { l.fill(Path(CGRect(x: r.minX, y: y, width: r.width, height: 5)), with: .color(.black.opacity(0.22))); l.fill(Path(CGRect(x: r.minX, y: y + 7.5, width: r.width, height: 1.2)), with: .color(gold)); y += 14 }
            case .summer:
                scattered(9) { i, o in l.draw(Text(verbatim: i % 2 == 0 ? "🌺" : "🌴").font(.system(size: 12)), at: o) }
            case .pyjamas:
                var y = r.minY + 6, odd = false
                while y < r.maxY {
                    var x = r.minX + (odd ? 4 : 10)
                    while x < r.maxX { l.fill(star(p(x, y), 2.8), with: .color(Color(hex: 0xFFF0A8))); x += 13 }
                    y += 10; odd.toggle()
                }
            case .birthday:
                let cs: [UInt32] = [0xFF7DB8, 0xFFD54A, 0x5FE0C8, 0xFFFFFF]
                scattered(34) { i, o in l.fill(oval(o, 3.4, 3.4), with: .color(Color(hex: cs[i % 4]))) }
            case .christmas:
                scattered(16) { _, o in l.fill(oval(o, 2.8, 2.8), with: .color(.white.opacity(0.85))) }
            default: break
            }
        }
    }

    private func star(_ o: P, _ r: CGFloat) -> Path {
        var s = Path()
        s.addLines((0..<10).map { i in
            let a = CGFloat(i) / 10 * 2 * .pi - .pi / 2, k = i % 2 == 0 ? r : r * 0.45
            return p(o.x + cos(a) * k, o.y + sin(a) * k)
        })
        s.closeSubpath()
        return s
    }

    /// Under a dinner jacket, seen from the front: the shirt between the lapels.
    private func shirtFront(_ c: inout GraphicsContext, _ body: Path) {
        guard let wear, wear.jacket else { return }
        let y = neck.y
        let lapel: UInt32 = wear == .newYear ? 0xE8B931 : wear == .cannes ? 0xD9D2C2 : 0x4B5062
        for (w, h, col) in [(25, 58, lapel), (14, 46, wear == .cannes ? 0x22242E : 0xFFFFFF)] as [(CGFloat, CGFloat, UInt32)] {
            var v = Path()
            v.addLines([p(100 - w, y - 6), p(100, y + h), p(100 + w, y - 6)]); v.closeSubpath()
            c.drawLayer { l in l.clip(to: body); l.fill(v, with: .color(Color(hex: col))) }
        }
    }

    /// Knitted on the front of the jumper.
    private func badge(_ c: inout GraphicsContext, _ o: P) {
        switch wear {
        case .christmas: c.draw(Text(verbatim: "🎄").font(.system(size: 27)), at: o)
        case .valentine:
            let w: CGFloat = 24
            var h = Path(); h.move(to: p(o.x, o.y + w * 0.45))
            h.addCurve(to: p(o.x, o.y - w * 0.2), control1: p(o.x - w * 0.8, o.y - w * 0.1), control2: p(o.x - w * 0.35, o.y - w * 0.65))
            h.addCurve(to: p(o.x, o.y + w * 0.45), control1: p(o.x + w * 0.35, o.y - w * 0.65), control2: p(o.x + w * 0.8, o.y - w * 0.1))
            c.fill(h, with: .color(Color(hex: 0xD61F4F)))
        case .birthday: c.fill(star(o, 12), with: .color(Color(hex: 0xFFD54A)))
        case .feteCinema:
            for dx in [-9, 9] as [CGFloat] { for dy in [-14, 0, 14] as [CGFloat] { c.fill(oval(p(o.x + dx, o.y + dy), 5.5, 5.5), with: .color(Color(hex: 0xF3CB55))) } }
        default: break
        }
    }

    /// Round the neck: a scarf, a bow tie.
    private func collar(_ c: inout GraphicsContext) {
        let a = neck
        switch wear {
        case .winter, .autumn:
            let wool = Color(hex: wear == .winter ? 0xD8423A : 0xD98A1F), dark = Color(hex: wear == .winter ? 0x8E211C : 0x8A5208)
            let flap = wave(1.8, 1.5)
            volume(&c, limb([p(a.x + 13, a.y + 8), p(a.x + 18, a.y + 24), p(a.x + 16 + flap, a.y + 42)]) { _ in 6.5 }, wool, wool, dark, rim: 5)
            var f = Path()
            for d in [-4, 0, 4] as [CGFloat] { f.move(to: p(a.x + 16 + flap + d, a.y + 46)); f.addLine(to: p(a.x + 16 + flap + d, a.y + 52)) }
            c.stroke(f, with: .color(wool), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            volume(&c, limb([p(a.x - 23, a.y + 2), p(a.x, a.y + 11), p(a.x + 23, a.y + 2)]) { _ in 8 }, wool, wool, dark, rim: 6)
        case .awards, .newYear, .cannes:
            let col = Color(hex: wear == .newYear ? 0xE8B931 : 0xC8202F), y = a.y + 9
            for s in [-1, 1] as [CGFloat] {
                var w = Path(); w.move(to: p(a.x, y))
                w.addQuadCurve(to: p(a.x + s * 15, y - 8), control: p(a.x + s * 8, y - 7)); w.addQuadCurve(to: p(a.x + s * 15, y + 8), control: p(a.x + s * 12, y)); w.addQuadCurve(to: p(a.x, y), control: p(a.x + s * 8, y + 7))
                c.fill(w, with: .color(col)); c.stroke(w, with: .color(.black.opacity(0.3)), lineWidth: 0.8)
            }
            let knot = Path(roundedRect: CGRect(x: a.x - 3.5, y: y - 4.5, width: 7, height: 9), cornerRadius: 2.5)
            c.fill(knot, with: .color(col)); c.stroke(knot, with: .color(.black.opacity(0.35)), lineWidth: 0.8)
        default: break
        }
    }

    // MARK: Heads

    /// At its own size, whatever the body's.
    private func drawHead(_ c: inout GraphicsContext) {
        let outer = c, n = neck
        if small { c.translateBy(x: n.x, y: n.y); c.scaleBy(x: 1 / shrink.x, y: 1 / shrink.y); c.translateBy(x: -n.x, y: -n.y) }
        c.translateBy(x: head.at.x, y: head.at.y); c.rotate(by: .degrees(head.tilt)); c.scaleBy(x: 1.12, y: 1.12)
        if kind == .fox {
            c.draw(Text(verbatim: "🦊").font(.system(size: 76)), at: p(0, -2))
            if asleep { sleepMask(&c) }
        } else if kind == .teddy { teddyHead(&c) } else { slothHead(&c) }
        c = outer
    }

    /// The emoji can't close its eyes: a sleep mask does it.
    private func sleepMask(_ c: inout GraphicsContext) {
        var strap = Path(); strap.move(to: p(-30, 0)); strap.addQuadCurve(to: p(30, 0), control: p(0, 6))
        c.stroke(strap, with: .color(Color(hex: 0x2B2560)), lineWidth: 3)
        var m = Path(); m.move(to: p(0, -8))
        m.addCurve(to: p(26, 0), control1: p(12, -13), control2: p(26, -11)); m.addCurve(to: p(0, 6), control1: p(26, 17), control2: p(6, 17))
        m.addCurve(to: p(-26, 0), control1: p(-6, 17), control2: p(-26, 17)); m.addCurve(to: p(0, -8), control1: p(-26, -11), control2: p(-12, -13))
        volume(&c, m, Color(hex: 0x7767D8), Color(hex: 0x4B3FA8), Color(hex: 0x241C62), rim: 4)
        for x in [-11.5, 11.5] as [CGFloat] {
            var l = Path(); l.move(to: p(x - 6, 1)); l.addQuadCurve(to: p(x + 6, 1), control: p(x, 8))
            c.stroke(l, with: .color(.white), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }

    private func slothHead(_ c: inout GraphicsContext) {
        let dark = Color(hex: 0x4A3426)
        let yawn = act == .yawn ? ease : 0
        let shut = asleep || yawn > 0.5 || (t > 0 && t.truncatingRemainder(dividingBy: 4.3) < 0.15)
        // A wide round head, chubby at the cheeks, with a tuft of hair
        for (x, y, r) in [(-7, -40, 5.5), (1, -43, 6.5), (8, -39, 5)] as [(CGFloat, CGFloat, CGFloat)] {
            var h = Path(); h.move(to: p(x * 0.4 - r, -29))
            h.addQuadCurve(to: p(x * 1.3, y), control: p(x - r * 0.8, -36)); h.addQuadCurve(to: p(x * 0.4 + r, -29), control: p(x + r, -34))
            c.fill(h, with: .color(Color(hex: 0x7B5B42)))
        }
        var h = Path(); h.move(to: p(0, -33))
        h.addCurve(to: p(39, 6), control1: p(23, -33), control2: p(38, -16)); h.addCurve(to: p(0, 33), control1: p(40, 24), control2: p(20, 33))
        h.addCurve(to: p(-39, 6), control1: p(-20, 33), control2: p(-40, 24)); h.addCurve(to: p(0, -33), control1: p(-38, -16), control2: p(-23, -33))
        volume(&c, h, Color(hex: 0xB08B6B), Color(hex: 0x93715A), Color(hex: 0x5E4431), rim: 8)
        // The pale face, heart-shaped over the brow
        var f = Path(); f.move(to: p(0, -13))
        f.addCurve(to: p(32, 7), control1: p(9, -24), control2: p(31, -18)); f.addCurve(to: p(0, 29), control1: p(33, 21), control2: p(17, 29))
        f.addCurve(to: p(-32, 7), control1: p(-17, 29), control2: p(-33, 21)); f.addCurve(to: p(0, -13), control1: p(-31, -18), control2: p(-9, -24))
        volume(&c, f, Color(hex: 0xFFF6E6), Color(hex: 0xF3E2C8), Color(hex: 0xCDB08E), rim: 4)
        for s in [-1, 1] as [CGFloat] {
            var q = Path(); q.move(to: p(s * 7, -1))
            q.addCurve(to: p(s * 30, 13), control1: p(s * 11, -14), control2: p(s * 27, -8)); q.addCurve(to: p(s * 7, -1), control1: p(s * 24, 17), control2: p(s * 6, 15))
            c.fill(q, with: .color(Color(hex: 0x7A5A44)))
            if shut {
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
        if yawn > 0.15 {
            c.fill(oval(p(0, 20.5), 9 + 2 * yawn, 11 * yawn), with: .color(Color(hex: 0x5A2A26)))
            c.fill(oval(p(0, 20.5 + 3 * yawn), 6 * yawn, 4 * yawn), with: .color(Color(hex: 0xE58A86)))
        } else {
            var m = Path(); m.move(to: p(-7.5, 17)); m.addQuadCurve(to: p(0, 17.5), control: p(-3.5, 22.5)); m.addQuadCurve(to: p(7.5, 17), control: p(3.5, 22.5))
            c.stroke(m, with: .color(dark), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }

    /// The hat or glasses already in the app, on this head; the month leader's crown takes a hat's place.
    @ViewBuilder private func accessory(_ k: CGFloat) -> some View {
        let fox = kind == .fox, a = head.tilt * .pi / 180
        let spot: (CGFloat) -> P = { y in
            let x = head.at.x - y * sin(a), y = head.at.y + y * cos(a)
            return p((100 + (x - 100) * grow) * k, (236 + (y + lift - 236) * grow + jump) * k)
        }
        if let o = hat, o.spot == .eyes || (o.spot == .head && (!crown || o == .flower || o == .bow)) {
            OutfitPiece(outfit: o, s: (o.spot == .eyes ? (fox ? 62 : kind == .teddy ? 80 : 78) : 70) * 1.12 * grow * k)
                .rotationEffect(.degrees(head.tilt))
                .position(spot(o.spot == .eyes ? (fox ? 3.4 : 1) : -28))
        }
        if crown, !asleep {
            Text(verbatim: "👑").font(.system(size: 34 * grow * k)).fixedSize().rotationEffect(.degrees(head.tilt - 8)).position(spot(-44))
        }
    }
}
