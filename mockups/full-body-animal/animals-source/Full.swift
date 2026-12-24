import SwiftUI

// MARK: - Your animal with its whole body
//
// The fox, the sloth and the teddy bear, drawn whole: the fox keeps its emoji head on a drawn body and stays on the boards,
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

enum BodyKind: Equatable {
    case fox, sloth, teddy
    /// Its own emoji head on a body from the family: on four legs like the fox, or sitting up like the teddy.
    case beast(Species)

    /// Sits up tall, like the teddy: the words on the stage leave it more room.
    var sitsUp: Bool { if case .beast(let s) = self { return s.upright }; return self == .teddy }

    init?(_ emoji: String) {
        switch emoji {
        case "🦊": self = .fox
        case Animal.sloth: self = .sloth
        case "🧸": self = .teddy
        default:
            guard let s = Species.all[emoji] else { return nil }
            self = .beast(s)
        }
    }

    /// The body to draw for this animal in that place; nil: its emoji, as before.
    static func at(_ place: BodyPlace, _ emoji: String) -> BodyKind? { place.isOn ? BodyKind(emoji) : nil }
}

/// What makes an animal itself, below the head.
struct Species: Equatable {
    enum Tail { case none, bushy, long, tuft, ringed, puff, curl, mane }
    enum Marks { case none, stripes, patches, vest }
    /// What it eats at the cinema.
    enum Snack {
        case popcorn, honey, fish, bone, ball, yarn, carrot, bamboo, eucalyptus
        var emoji: String { self == .honey ? "🍯" : self == .fish ? "🐟" : self == .bone ? "🦴" : self == .ball ? "🎾" : self == .yarn ? "🧶" : self == .carrot ? "🥕" : "🍿" }
        /// Kept in its paws most of the time.
        var plant: Bool { self == .bamboo || self == .eucalyptus }
    }
    var emoji = ""
    /// Sits up like a bear, or on four legs like the fox.
    var upright = false
    /// A big heavy bear, always on its four legs.
    var heavy = false
    /// Light, base, dark, far side.
    var coat: [UInt32]
    /// Its legs, when they aren't the colour of its coat.
    var legs: [UInt32]? = nil
    var belly: UInt32? = 0xFFF3E2
    /// Its feet: light, base, dark.
    var feet: [UInt32]
    var hoof = false
    var tail = Tail.long
    var tailTip: UInt32? = nil
    var marks = Marks.none
    var mark: UInt32 = 0x2A1C14
    /// The emoji's size and how far down it sits.
    var head: CGFloat = 76
    var drop: CGFloat = 0
    /// No body of its own yet: no paws to show.
    var whole = false
    /// Only its head is known, for a mask.
    var face = true
    var snack = Snack.popcorn
    /// Another coat than its emoji's: the head turns grey, then takes this shade.
    var tint: UInt32? = nil
    /// A rabbit: a round back, big haunches on long feet, tiny front paws. It hops.
    var bunny = false

    static let all: [String: Species] = {
        let white: [UInt32] = [0xFFFFFF, 0xEDEDF2, 0xA9ACBC, 0xCDD0DB], black: [UInt32] = [0x55565F, 0x2E2F36, 0x101014, 0x222228]
        let pads: [UInt32] = [0x5A5B64, 0x33343B, 0x121216], cream: [UInt32] = [0xFFF6E6, 0xEFDDC0, 0xB99B73]
        let list: [String: Species] = [
            "🐼": Species(heavy: true, coat: [0xF6F6F6, 0xE4E4E4, 0x7E8081, 0xC0C1C1], legs: [0x505050, 0x323232, 0x121212, 0x262626], belly: nil, feet: [0x9A9A9A, 0x6A6A6A, 0x2A2A2A], tail: .none, marks: .vest, mark: 0x303030, snack: .bamboo),
            "🐨": Species(upright: true, coat: [0xB9A9A8, 0x958482, 0x5A4B4A, 0x7C6C6B], belly: 0xEFE7E5, feet: [0xD8C3C4, 0xB79DA0, 0x74595E], tail: .none, snack: .eucalyptus),
            "🐻": Species(heavy: true, coat: [0x9A6B42, 0x734B27, 0x3A220F, 0x54361B], belly: 0xC79C6C, feet: [0xE4BD91, 0xCB9C6C, 0x86592F], tail: .none, snack: .honey),
            "🐻‍❄️": Species(heavy: true, coat: [0xFFFFFF, 0xE6E8E9, 0x7D8286, 0xC3C6C8], belly: nil, feet: [0x9A9DAA, 0x6F7280, 0x3A3C48], tail: .none, snack: .fish),
            "🐵": Species(upright: true, coat: [0xB47B4E, 0x8D5830, 0x51301A, 0x6E4324], belly: 0xF0CFA4, feet: [0xF6D9B4, 0xE2BA8C, 0xA0713F], tail: .long),
            "🐹": Species(upright: true, coat: [0xF6BE77, 0xE39A48, 0x9C5C1D, 0xC47E32], belly: 0xFFF6E8, feet: [0xFFD9CC, 0xF2B7A8, 0xB4705F], tail: .none),
            "🐯": Species(coat: [0xFFD23A, 0xF8B416, 0xB06E06, 0xDB960D], feet: cream, tail: .ringed, tailTip: 0x2A1C14, marks: .stripes),
            "🦁": Species(coat: [0xFFC247, 0xFBA626, 0xB25A0E, 0xDB8718], belly: 0xFEEBC6, feet: [0xFEEBC6, 0xF3CF95, 0xB5762C], tail: .tuft, tailTip: 0x913310, snack: .bone),
            "🐶": Species(coat: [0xFFFEFD, 0xECEBE9, 0x978D81, 0xCBC6BF], belly: nil, feet: [0xF8F7F5, 0xE4E2DF, 0xA59B90], tail: .long, tailTip: 0xAE690B, marks: .patches, mark: 0xAE690B, snack: .ball),
            "🐱": Species(coat: [0xB3B9C5, 0x99A0AC, 0x4C515B, 0x7E8590], belly: 0xF1F3F7, feet: [0xFFFFFF, 0xE6E9EE, 0x9298A4], tail: .long, tailTip: 0xF1F3F7, snack: .yarn, tint: 0xC8CEDB),
            "🐰": Species(coat: [0xD8CCCC, 0xBDB1B1, 0x7E7373, 0xA09494], belly: 0xFFFFFF, feet: [0xFFFFFF, 0xEDE6E7, 0xA2979A], tail: .puff, drop: -4, snack: .carrot, bunny: true),
            "🐭": Species(coat: [0xD5D8DF, 0xACB1BD, 0x6A7080, 0x9196A5], belly: 0xF7F7FA, feet: [0xFFD2CE, 0xF0AEA9, 0xB26C69], tail: .long, tailTip: 0xF0AEA9),
            "🦝": Species(coat: [0xA9ACB6, 0x7F838F, 0x43464F, 0x676B77], belly: 0xE6E7EC, feet: pads, tail: .bushy, tailTip: 0x2E2F36, marks: .none),
            "🐺": Species(coat: [0xB4BECB, 0x8492A3, 0x48535F, 0x6B7887], belly: 0xEFF3F7, feet: [0xD9E0E8, 0xAFBAC6, 0x66717E], tail: .bushy, tailTip: 0xEFF3F7),
            "🐗": Species(coat: [0x9A6B4B, 0x744A30, 0x3E2416, 0x5C3A25], belly: nil, feet: pads, hoof: true, tail: .tuft, tailTip: 0x3E2416),
            "🐮": Species(coat: [0xFFFFFF, 0xF2F0EE, 0xACA6A2, 0xD2CDC9], belly: nil, feet: pads, hoof: true, tail: .tuft, tailTip: 0x3A2E2A, marks: .patches, mark: 0x3A302C),
            "🐷": Species(coat: [0xFFCAD6, 0xF7A4B8, 0xB85F78, 0xDD869C], belly: nil, feet: [0xD98499, 0xB9627A, 0x7A3449], hoof: true, tail: .curl),
            "🐴": Species(coat: [0xB9A262, 0x958044, 0x554721, 0x786633], belly: nil, feet: pads, hoof: true, tail: .mane, tailTip: 0x4A2A17),
            "🦄": Species(coat: [0xFFFFFF, 0xF1EDF8, 0xB3A6CE, 0xD6CCE8], belly: nil, feet: [0xF7C6EC, 0xDF93D3, 0x9A4F92], hoof: true, tail: .mane, tailTip: 0xD65BD0),
            "🫎": Species(coat: [0xA97A54, 0x80553A, 0x49301F, 0x66432C], belly: 0xC9A883, feet: pads, hoof: true, tail: .puff),
        ]
        return Dictionary(uniqueKeysWithValues: list.map { k, v in var v = v; v.emoji = k; return (k, v) })
    }()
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
    case idle, eat, stretch, prop, shiver, leap, wave, yawn, walk
    /// Three ways to sleep: tucked in at night, curled up late in the evening and early in the morning,
    /// and nodded off with its snack when nobody has touched the app for a while.
    case sleep, curl, nod

    var asleep: Bool { self == .sleep || self == .curl || self == .nod }
    /// In its pyjamas (it nods off in its day clothes).
    var inPyjamas: Bool { self == .sleep || self == .curl }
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
    /// Halloween, even in its pyjamas.
    private var spooky: Bool { hat == .witch }
    /// When it was last tapped (the stage's own button lies over it, so the stage tells it).
    var tapped: Date? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    /// Tucked in from 23:00 to 6:00, curled up from 21:00 and until 9:00.
    private var bedtime: BodyAct? {
        if awake { return nil }
        return hour >= 23 || hour < 6 ? .sleep : hour >= 21 || hour < 9 ? .curl : nil
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 24, paused: reduceMotion)) { tl in
            let t = reduceMotion ? 0 : max(0, tl.date.timeIntervalSince(start))
            let now = moment(t, tap: reduceMotion ? nil : tapped.map { max(0, tl.date.timeIntervalSince($0)) },
                             quiet: tl.date.timeIntervalSince(LastTouch.at))
            BodyFigure(kind: kind, hanging: hanging, act: now.act, since: now.since, length: now.length, t: t,
                       wear: now.act.inPyjamas ? .pyjamas : wear, hat: now.act.inPyjamas ? nil : hat, crown: crown, trophy: trophy, spooky: spooky)
                .rotationEffect(.degrees(hanging ? sin(t * 1.2) * 2.5 : 0), anchor: UnitPoint(x: 0.5, y: 0.08))
        }
        .accessibilityHidden(true)
        .onAppear { LastTouch.watch() }
    }

    /// Woken by a tap, it stays up this long.
    private static let awakeFor = 7.0

    private func moment(_ t: Double, tap: Double?, quiet: Double) -> (act: BodyAct, since: Double, length: Double) {
        let hello: Double = kind == .sloth ? 2.6 : 1.1
        if let tap, tap < hello { return (kind == .sloth ? .wave : .leap, tap, hello) }
        if let bedtime {
            if let tap, tap < Self.awakeFor { return (.idle, tap - hello, Self.awakeFor - hello) }
            return (bedtime, t, .infinity)
        }
        if !awake, quiet > LastTouch.patience { return (.nod, quiet - LastTouch.patience, .infinity) }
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

/// The animals that don't have their own body yet, tucked in at night all the same.
struct TuckedIn: View {
    let emoji: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The emojis that show just a face.
    private static let faces: Set = ["🐼", "🐨", "🐯", "🦁", "🐸", "🐵", "🐶", "🐱", "🐰", "🦄", "🐻", "🐻‍❄️", "🐹", "🐭", "🐺", "🫎", "🐗", "🐮", "🐷", "🐔", "🐴", "🐲"]

    var body: some View {
        let kind = BodyKind.beast(Species(emoji: emoji, coat: [0xD8C4A8, 0xB79C7A, 0x7A6248, 0x9A8060], feet: [0xE9D8BE, 0xCBB08C, 0x86704F], whole: true, face: Self.faces.contains(emoji)))
        TimelineView(.animation(minimumInterval: 1 / 24, paused: reduceMotion)) { tl in
            BodyFigure(kind: kind, act: .sleep, length: .infinity, t: reduceMotion ? 0 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000))
        }
        .accessibilityHidden(true)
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
    /// The week of Halloween, whatever it wears: the cat is a black one.
    var spooky = false

    private var asleep: Bool { act.asleep }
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

    private enum Stance { case sit, eat, stand, stretch, leap, foxSleep, hang, hangSleep, slothSit, crawl, nap, bearSit, bearWalk, bearJump, bearNap, bearNod, bed, hammock, heavy, heavyEat, heavyStretch, heavyLeap, heavyNod, bun, bunNod, bunStretch, bunHop, bunSleep }

    private var species: Species? {
        guard case .beast(var s) = kind else { return nil }
        if s.emoji == "🐱", spooky || hat == .witch {
            // Black from head to tail, for Halloween
            s.coat = [0x5A5768, 0x34323F, 0x100E16, 0x262430]; s.feet = [0x625F72, 0x3A3846, 0x15131C]
            s.belly = nil; s.tailTip = nil; s.tint = 0x67647A
        }
        return s
    }
    private var black: Bool { species?.emoji == "🐱" && species?.belly == nil }
    private var foxLike: Bool { kind == .fox || species?.upright == false }

    private var stance: Stance {
        // The others stand like the fox or sit like the teddy
        let like: BodyKind = foxLike ? .fox : species != nil ? .teddy : kind
        if act == .sleep { return hanging && kind == .sloth ? .hammock : .bed }
        if species?.heavy == true {
            switch act {
            case .curl: return .bearNap
            case .nod: return .heavyNod
            case .eat: return .heavyEat
            case .stretch: return .heavyStretch
            case .leap, .wave: return .heavyLeap
            default: return .heavy
            }
        }
        if species?.bunny == true {
            switch act {
            case .curl: return .bunSleep
            case .nod: return .bunNod
            case .stretch: return .bunStretch
            case .leap, .wave: return .bunHop
            default: return .bun
            }
        }
        switch (like, act) {
        case (.beast, _): return .sit   // never: they borrow the fox's or the teddy's
        case (.fox, .eat) where [.bone, .ball, .yarn, .carrot].contains(species?.snack): return .sit
        case (.fox, .eat), (.fox, .nod): return .eat
        case (.fox, .stretch): return .stretch
        case (.fox, .leap), (.fox, .wave): return .leap
        case (.fox, .curl): return .foxSleep
        case (.fox, .walk), (.fox, .shiver): return .stand
        case (.fox, _): return .sit
        case (.teddy, .curl): return .bearNap
        case (.teddy, .nod): return .bearNod
        case (.teddy, .walk): return .bearWalk
        case (.teddy, .leap): return .bearJump
        case (.teddy, _): return .bearSit
        case (.sloth, .curl): return hanging ? .hangSleep : .nap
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
        case .bearSit, .bearWalk, .bearJump, .bearNod: return p(100, 146)
        case .bed, .hammock: return p(80, 206)
        case .bearNap: return p(80, 206)
        case .heavy, .heavyEat: return p(74, 170)
        case .heavyStretch: return p(70, 206)
        case .heavyLeap: return p(74, 156)
        case .heavyNod: return p(70, 206)
        case .bun: return p(76, 172)
        case .bunNod: return p(74, 184)
        case .bunStretch: return p(70, 204)
        case .bunHop: return p(76, 152)
        case .bunSleep: return p(78, 210)
        }
    }

    private var head: (at: P, tilt: Double) {
        let bob = wave(2, 0.8), sway = Double(wave(0.7, 3))
        let propping = act == .prop ? Double(ease) : 0
        switch stance {
        // It looks at what's beside it, and sniffs
        case .sit: return (p(100 - 6 * propping, 104 + bob + CGFloat(propping) * (3 + wave(5, 1.5))), sway - 9 * propping)
        case .eat where act == .nod: return (p(98, 132 + wave(1.4, 1.4)), 11)
        case .eat: return (p(100, 124 + max(0, wave(3.2, 9)) * ease), -4 + sway * 0.4)
        case .stand: return (p(58, 124 + bob), sway * 0.6)
        case .stretch: return (p(56, 180 + bob * 2), -6)
        case .leap: return (p(64, 108), -8)
        case .foxSleep: return (p(66, 188 + wave(1.4, 0.8)), -8)
        case .hang where act == .nod: return (p(50, 134 + wave(1.4, 1.2)), -20)
        case .hang: return (p(50, 128 + bob), -10 + sway)
        case .hangSleep: return (p(92, 122 + wave(1.4, 1)), -14)
        case .slothSit where act == .nod: return (p(98, 122 + wave(1.4, 1.4)), 11)
        case .slothSit: return (p(100, 116 + bob), sway)
        case .crawl: return (p(58, 172 + bob), -6)
        case .bearSit: return (p(100, 108 + bob), sway + 5 * propping)
        case .bearWalk: return (p(100, 106), Double(wave(7, 4)))
        case .bearJump: return (p(100, 106), Double(wave(9, 5)))
        case .bearNap: return (p(70, 187 + wave(1.4, 0.9)), -7)
        case .bearNod: return (p(98, 121 + wave(1.4, 1.4)), 11)
        case .bed: return (p(58, (tall ? 186 : 184) + wave(1.4, 0.9)), -9)
        case .hammock: return (p(66, 100 + wave(1.4, 0.8)), -12)
        case .heavy: return (p(48 - 4 * CGFloat(propping), 138 + bob + CGFloat(propping) * (8 + wave(5, 1.5))), sway * 0.6 - 6 * propping)
        case .heavyEat: 
            // The fish is in its mouth; the honey pot is on the floor, and in goes its nose
            if species?.snack != .honey { return (p(48, 138 + bob + wave(3.2, 3) * ease), sway * 0.6 - 4 * Double(ease)) }
            return (p(48 - 8 * ease, 138 + (22 + wave(3.2, 3)) * ease), -5 * Double(ease))
        case .heavyStretch: return (p(50, 184 + bob * 2), -6)
        case .heavyLeap: return (p(50, 122), -8)
        case .heavyNod: return (p(56, 180 + wave(1.4, 1.4)), 9)
        case .bun: return (p(66 - 4 * CGFloat(propping), 142 + bob + CGFloat(propping) * (9 + wave(6, 1.5)) + (act == .eat ? wave(13, 0.7) * ease : 0)), sway - 6 * propping)
        case .bunNod: return (p(64, 160 + wave(1.4, 1.4)), 8)
        case .bunStretch: return (p(56, 178 + bob * 2), -6)
        case .bunHop: return (p(62, 122), -8)
        case .bunSleep: return (p(66, 187 + wave(1.4, 0.8)), -7)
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
    private var jump: CGFloat { if species?.bunny == true, act == .walk { return -abs(wave(5, 11)) }; return stance == .bunHop || stance == .leap || stance == .bearJump || stance == .heavyLeap ? -CGFloat(sin(.pi * min(1, max(0, since / length)))) * 26 : 0 }
    private func stagger(_ c: inout GraphicsContext) {
        if act == .shiver { c.translateBy(x: CGFloat(sin(since * 42)) * 1.1 * ease * CGFloat(max(0, sin(since * 2.5))), y: 0) }
        c.translateBy(x: 0, y: jump)
        if foxLike || !hanging, !asleep, t > 0, since < 0.28 {
            let k = 1 - 0.09 * CGFloat(sin(.pi * since / 0.28))
            c.translateBy(x: 100, y: 236); c.scaleBy(x: 2 - k, y: k); c.translateBy(x: -100, y: -236)
        }
    }

    private func figure(_ c: inout GraphicsContext) {
        let ground = c
        if foxLike, act == .prop, let e = wear?.prop { floorProp(&c, e) }
        if small {
            c.translateBy(x: 100, y: 236); c.scaleBy(x: grow, y: grow); c.translateBy(x: -100, y: -236 + lift)
            c.translateBy(x: neck.x, y: neck.y); c.scaleBy(x: shrink.x, y: shrink.y); c.translateBy(x: -neck.x, y: -neck.y)
        }
        parts(&c)
        c = ground
        if species?.snack == .yarn, mouthful { c.drawLayer { l in l.opacity = act == .nod ? 1 : Double(ease); wool(&l) } }
        if trophy, !asleep { c.draw(Text(verbatim: "🏆").font(.system(size: 34)), at: hanging ? p(152, 196) : p(150, 218)) }
        if asleep { snore(&c) }
    }

    /// Beside the fox: the season's treat on the boards, a leaf coming down in autumn, a balloon tugging at its string.
    private func floorProp(_ c: inout GraphicsContext, _ e: String) {
        var at = p(species?.heavy == true || species?.bunny == true ? 8 : 24, 214)
        if e == "🍁" { let k = CGFloat(min(1, since / 2.6)); at = p(26 + CGFloat(sin(since * 3)) * 12 * (1 - k), 120 + 96 * k) }
        if e == "🎈" { at = p((species?.heavy == true || species?.bunny == true ? -12 : 26) + wave(1.3, 3), 176 + wave(1.9, 3)) }
        c.drawLayer { l in l.opacity = Double(ease); l.draw(Text(verbatim: e).font(.system(size: 40)), at: at) }
    }

    /// Clear of its face, whatever way it sleeps.
    private var snoreFrom: P {
        switch stance {
        case .hammock: return p(116, 74)
        case .bed, .bearNap: return p(112, 146)
        case .bearNod, .slothSit: return p(152, 96)
        case .heavyNod: return p(108, 142)
        case .bunNod: return p(116, 118)
        case .bunSleep: return p(114, 146)
        case .eat: return p(146, 104)
        default: return hanging ? p(118, 96) : p(96, 150)
        }
    }

    private func snore(_ c: inout GraphicsContext) {
        for i in 0..<3 {
            let k = (t * 0.28 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
            let from = snoreFrom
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
            fur(&c, b, 11); marks(&c, b)
            bib(&c, b, oval(p(100, 168), 38, 74))
            cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 200, height: 196)))
            shirtFront(&c, b)
            for s in [-1, 1] as [CGFloat] {
                fur(&c, oval(p(100 + s * 32, 212), 34, 44, Double(s) * -12), 8)
                paw(&c, p(100 + s * 36, 231), 30, 14)
            }
            if stance == .eat {
                if mouthful { for x in [89, 111] as [CGFloat] { foreleg(&c, [p(x, 184), p(x, 207), p(x, 228)], 9.5) } }
                else { paw(&c, p(80, 230), 20, 15); paw(&c, p(120, 230), 20, 15) }
                collar(&c); drawHead(&c)
                if mouthful { return }
                c.draw(Text(verbatim: "🍿").font(.system(size: 50)), at: p(100, 208))
                // A piece hops up to its mouth
                let k = CGFloat((since * 0.51 + 0.2).truncatingRemainder(dividingBy: 1))
                if t > 0, k < 0.5, act != .nod { c.fill(oval(p(100 + sin(k * 9) * 8, 190 - sin(k * 2 * .pi) * 30), 7, 6), with: .color(Color(hex: 0xFFF1C4))) }
                return
            }
            badge(&c, p(100, 157))
            for x in [89, 111] as [CGFloat] { foreleg(&c, [p(x, 178), p(x, 204), p(x, 228)], 9.5) }
        case .stand:
            let step = act == .walk ? wave(7, 7) : 0, wag = wave(2, 5)
            brush(&c, [p(150, 164), p(196, 176), p(202 + wag * 0.5, 128), p(182 + wag, 100)])
            foreleg(&c, [p(82, 180), p(86, 204), p(84 - step, 230)], 9, far: true); foreleg(&c, [p(134, 180), p(144, 206), p(134 + step, 230)], 11, far: true)
            let b = limb([p(76, 172), p(108, 164), p(142, 172)]) { t in 24 - 2 * sin(t * .pi) }
            fur(&c, b, 11); marks(&c, b); bib(&c, b, oval(p(64, 180), 34, 48, -14)); cloth(&c, b, Path(CGRect(x: 78, y: 0, width: 50, height: 250)))
            foreleg(&c, [p(66, 184), p(65, 206), p(64 + step, 230)], 10)
            foreleg(&c, [p(148, 178), p(160, 206), p(150 - step, 230)], 15)
        case .stretch:
            let wag = wave(3, 6), reach = wave(1.6, 4)
            brush(&c, [p(150, 166), p(188, 156), p(200 + wag * 0.5, 112), p(176 + wag, 84)])
            foreleg(&c, [p(136, 176), p(146, 204), p(138, 230)], 11, far: true); foreleg(&c, [p(80, 214), p(58, 222), p(40 - reach, 230)], 9, far: true)
            let b = limb([p(80, 208), p(108, 190), p(142, 172)]) { t in 21 + 3 * t }
            fur(&c, b, 11); marks(&c, b); bib(&c, b, oval(p(66, 214), 30, 40)); cloth(&c, b, Path(CGRect(x: 86, y: 0, width: 44, height: 250)))
            foreleg(&c, [p(148, 178), p(160, 206), p(152, 230)], 15)
            foreleg(&c, [p(74, 218), p(50, 230), p(26 - reach, 232)], 9.5)
        case .leap:
            brush(&c, [p(148, 160), p(188, 164), p(202, 120), p(182, 88)])
            foreleg(&c, [p(84, 160), p(66, 176), p(56, 198)], 9, far: true); foreleg(&c, [p(136, 172), p(156, 190), p(158, 216)], 11, far: true)
            let b = limb([p(80, 152), p(110, 148), p(140, 164)]) { t in 23 - 1.5 * sin(t * .pi) }
            fur(&c, b, 11); marks(&c, b); bib(&c, b, oval(p(68, 158), 32, 46, -20)); cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 42, height: 250)))
            foreleg(&c, [p(72, 164), p(48, 172), p(30, 188)], 9.5)
            foreleg(&c, [p(144, 172), p(170, 184), p(182, 208)], 14)
        case .foxSleep:
            let puff = wave(1.4, 1.6)
            let b = oval(p(114, 202 - puff / 2), 108, 66 + puff); fur(&c, b, 13); marks(&c, b); cloth(&c, b, oval(p(92, 200), 74, 120))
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
            curledUp(&c); return
        case .bearNod:
            noddedOff(&c); return
        case .bed:
            tuckedIn(&c); return
        case .hammock:
            inHammock(&c); return
        case .heavy, .heavyEat, .heavyStretch, .heavyLeap, .heavyNod:
            heavyBear(&c)
        case .bun, .bunNod, .bunStretch, .bunHop, .bunSleep:
            rabbit(&c)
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
        if let species, species.heavy, species.snack == .honey, stance == .heavyEat || stance == .heavyNod {
            c.drawLayer { l in l.opacity = act == .nod ? 1 : Double(ease); l.draw(Text(verbatim: species.snack.emoji).font(.system(size: 46)), at: p(act == .nod ? 0 : 34, 214)) }
        }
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
        case .eat, .nod: let up = act == .nod ? 0 : max(0, wave(1.7, 18)); (hand, elbow, holds) = (p(72, 208 - up), p(104, 204 - up * 0.4), "🍿")
        case .prop: (hand, elbow, holds) = (p(70, 208 + wave(2, 3)), p(104, 204), wear?.prop)
        default: (hand, elbow, holds) = (p(102, 24), p(108, 92), nil)
        }
        let down = [.wave, .leap, .stretch, .eat, .prop, .nod].contains(act) ? ease : 0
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
        case .eat, .prop, .nod:
            let up = act == .eat ? max(0, wave(1.7, 16)) : 0
            if let e = act != .prop ? "🍿" : wear?.prop { c.drawLayer { l in l.opacity = Double(ease); l.draw(Text(verbatim: e).font(.system(size: 44)), at: p(100, 198 - up)) } }
            slothLimb(&c, to(rest, [p(76, 162), p(52, 186), p(80, 206 - up)])); slothLimb(&c, to(restR, [p(124, 162), p(148, 186), p(120, 206 - up)]))
        default:
            slothLimb(&c, rest); slothLimb(&c, restR)
        }
    }

    // MARK: The teddy bear, a soft toy with a satin bow and velvet soles

    private static let felt = Color(hex: 0xF8EBD3), feltBase = Color(hex: 0xEBD6B4), feltDark = Color(hex: 0xBF9C70)

    /// Soft plush: a smooth volume whose edge melts into short fluff, with a velvety glow where the light catches the pile.
    private func soft(_ c: inout GraphicsContext, _ path: Path, _ rim: CGFloat, joint: (P, P)? = nil, leg: Bool = false) {
        let coat = joint == nil && !leg ? self.coat : legs
        if joint == nil {
            c.drawLayer { l in l.addFilter(.blur(radius: 0.8)); l.stroke(path, with: .color(coat.dark.opacity(0.55)), lineWidth: 1.8) }
        }
        volume(&c, path, coat.light, coat.base, coat.dark.opacity(0.85), rim: rim, joint: joint)
        c.drawLayer { l in
            l.clip(to: path); l.addFilter(.blur(radius: 2.2))
            let glow: GraphicsContext.Shading = joint.map {
                .linearGradient(Gradient(colors: [.clear, (kind == .teddy ? Color(hex: 0xFFE0B0) : legsGlow).opacity(kind == .teddy ? 0.42 : 0.2)]), startPoint: $0.0, endPoint: $0.1)
            } ?? .color((kind == .teddy ? Color(hex: 0xFFE0B0) : legsGlow).opacity(kind == .teddy ? 0.42 : 0.2))
            l.stroke(path, with: glow, lineWidth: 3.4)
        }
    }

    /// A stubby plush limb with a round end.
    private func plush(_ c: inout GraphicsContext, _ pts: [P], _ r0: CGFloat, _ r1: CGFloat) {
        soft(&c, limb(pts, bend: 0.4) { t in r0 + (r1 - r0) * t }, 7, joint: (pts[0], pts[1]))
    }

    /// The velvet sole of a foot, with its big round toe.
    private func sole(_ c: inout GraphicsContext, _ at: P, _ w: CGFloat, _ h: CGFloat, _ deg: Double) {
        volume(&c, oval(at, w, h, deg), species == nil ? Self.felt : feet.light, species == nil ? Self.feltBase : feet.base, species == nil ? Self.feltDark : feet.dark, rim: 4)
        let a = deg * .pi / 180, up = p(at.x + sin(a) * h * 0.2, at.y - cos(a) * h * 0.2)
        volume(&c, oval(up, w * 0.46, h * 0.44, deg), species == nil ? Self.felt : feet.light, species == nil ? Self.felt : feet.light, (species == nil ? Self.feltDark : feet.dark).opacity(0.6), rim: 2.4)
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
                soft(&c, oval(p(100 + s * (25 + out), y), 38, 18), 5, leg: true)
            }
        }
        let b = oval(p(100, up ? 178 : 188), 88 + breath, up ? 80 : 92)
        if species?.tail == .long { brush(&c, [p(134, 214), p(186, 226), p(190, 176), p(168, 150)]) }
        soft(&c, b, 12)
        if let species, let belly = species.belly {
            c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 3)); l.fill(oval(p(100, up ? 188 : 200), 56, 66), with: .color(Color(hex: belly))) }
        }
        marks(&c, b)
        cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 200, height: up ? 204 : 212)))
        shirtFront(&c, b); badge(&c, p(100, up ? 178 : 182))
        if !up {
            for s in [-1, 1] as [CGFloat] {
                soft(&c, oval(p(100 + s * 40, 214), 50, 46, Double(s) * 14), 8, leg: true)
                sole(&c, p(100 + s * 44, 215), 35, 37, Double(s) * 14)
            }
        }
        if wear != nil { collar(&c) }
        // The panda and the koala rarely let go of their plant: it only leaves their paws for a stretch, a jump or the season's prop
        let plant = species?.snack.plant == true && !up && !trophy ? species?.snack : nil
        func arm(_ s: CGFloat, _ elbow: P, _ hand: P, _ k: CGFloat) {
            let a = p(100 + s * 33, up ? 156 : 160)
            let rest = up ? [p(100 + s * 52, 170), p(100 + s * 51, 188 - s * step * 0.6)] : plant != nil ? [p(100 + s * 52, 176), p(100 + s * 29, 202)] : [p(100 + s * 55, 174), p(100 + s * 56, 192)]
            plush(&c, [a, mix(rest[0], p(100 + s * elbow.x, elbow.y), k), mix(rest[1], p(100 + s * hand.x, hand.y), k)], 15, 14)
        }
        let raised = act == .leap || act == .stretch
        // Arms in the air go behind its big head
        if act == .leap { for s in [-1, 1] as [CGFloat] { arm(s, p(60, 146), p(72, 116 + wave(12, 4)), ease) } }
        if act == .stretch { for s in [-1, 1] as [CGFloat] { arm(s, p(62, 142), p(68, 106 + wave(1.6, 4)), ease) } }
        if act == .wave { arm(1, p(60, 146), p(70 + wave(9, 6), 116), ease) }
        drawHead(&c)
        if raised {
            if let plant, ease < 1 { c.drawLayer { l in l.opacity = Double(1 - ease); stalk(&l, plant, 0) } }
            if wear == nil, kind == .teddy { satinBow(&c, p(100, 153)) }
            return
        }
        if let plant, act != .wave {
            let lift = act == .eat ? max(0, wave(1.7, 14)) * ease : wave(2, 1.2), e = act == .prop ? wear?.prop : nil
            c.drawLayer { l in l.opacity = e == nil ? 1 : Double(1 - ease); stalk(&l, plant, lift) }
            if let e { c.drawLayer { l in l.opacity = Double(ease); l.draw(Text(verbatim: e).font(.system(size: 46)), at: p(100, 200 - lift)) } }
            for s in [-1, 1] as [CGFloat] { arm(s, p(52, 176), p(29, 202 - lift), 1) }
            return
        }
        if act == .eat, wear == nil, kind == .teddy { satinBow(&c, p(100, 153)) }
        if act == .eat || act == .prop {
            let lift = act == .eat ? max(0, wave(1.7, 14)) : wave(2, 2)
            if let e = act == .eat ? (species?.snack.emoji ?? "🍿") : wear?.prop { c.drawLayer { l in l.opacity = Double(ease); l.draw(Text(verbatim: e).font(.system(size: 46)), at: p(100, 200 - lift)) } }
            for s in [-1, 1] as [CGFloat] { arm(s, p(52, 176), p(29, 202 - lift), ease) }
        } else {
            arm(-1, .zero, .zero, 0); if act != .wave { arm(1, .zero, .zero, 0) }
        }
        if wear == nil, kind == .teddy, act != .eat { satinBow(&c, p(100, 153)) }
    }

    /// The panda's bamboo, the koala's eucalyptus: held across its tummy, the top going up to its mouth.
    private func stalk(_ c: inout GraphicsContext, _ snack: Species.Snack, _ lift: CGFloat) {
        let bamboo = snack == .bamboo
        c.translateBy(x: 101, y: 196 - lift); c.rotate(by: .degrees(20 + Double(lift) * 0.5))
        func leaf(_ at: P, _ deg: Double, _ long: CGFloat, _ wide: CGFloat) {
            var l = c; l.translateBy(x: at.x, y: at.y); l.rotate(by: .degrees(deg))
            var f = Path(); f.move(to: .zero); f.addQuadCurve(to: p(long, 0), control: p(long * 0.4, -wide)); f.addQuadCurve(to: .zero, control: p(long * 0.4, wide))
            volume(&l, f, Color(hex: bamboo ? 0x8FD65A : 0xA9CDB4), Color(hex: bamboo ? 0x4FA52F : 0x6E9F80), Color(hex: bamboo ? 0x246B1C : 0x3B6A50), rim: 2)
            var v = Path(); v.move(to: p(2, 0)); v.addLine(to: p(long * 0.86, 0)); l.stroke(v, with: .color(.white.opacity(0.35)), lineWidth: 0.8)
        }
        if bamboo {
            for (y, d) in [(-30, -35), (-30, 205), (12, -20), (12, 200)] as [(CGFloat, Double)] { leaf(p(0, y), d, 30, 8); leaf(p(0, y), d + (d > 90 ? -28 : 28), 23, 7) }
            for i in 0..<4 {
                let y = -52 + CGFloat(i) * 22
                volume(&c, Path(roundedRect: CGRect(x: -5.5, y: y, width: 11, height: 21.5), cornerRadius: 3.5), Color(hex: 0xC3E57A), Color(hex: 0x86BE45), Color(hex: 0x457F22), rim: 3)
                c.fill(Path(roundedRect: CGRect(x: -7, y: y + 19.5, width: 14, height: 4), cornerRadius: 2), with: .color(Color(hex: 0x5E9A2E)))
            }
        } else {
            var b = Path(); b.move(to: p(0, 38)); b.addQuadCurve(to: p(0, -46), control: p(5, 0))
            c.stroke(b, with: .color(Color(hex: 0x7D5A3C)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            for (y, d) in [(-44, -90), (-34, -30), (-34, 215), (-16, -20), (-16, 200), (4, -10), (4, 190), (22, 20), (22, 160)] as [(CGFloat, Double)] { leaf(p(1.5, y), d, 25, 10) }
        }
    }

    // MARK: The big bear on four legs

    private func heavyBear(_ c: inout GraphicsContext) {
        let breath = wave(2, 0.8), step = act == .walk ? wave(5, 9) : 0
        switch stance {
        case .heavyStretch:
            let reach = wave(1.6, 4)
            heavyLeg(&c, [p(138, 176), p(142, 206), p(138, 227)], 20, far: true); heavyLeg(&c, [p(92, 208), p(64, 220), p(44 - reach, 228)], 15, far: true)
            let b = limb([p(80, 200), p(112, 184), p(148, 160)]) { t in 30 + 8 * t }
            heavyBody(&c, b, 88, 50, stub: p(184, 146)) { c in heavyLeg(&c, [p(158, 176), p(166, 206), p(162, 227)], 24); heavyLeg(&c, [p(84, 212), p(50, 226), p(20 - reach, 229)], 16) }
        case .heavyLeap:
            heavyLeg(&c, [p(92, 160), p(78, 188), p(62, 208)], 17, far: true); heavyLeg(&c, [p(140, 164), p(160, 190), p(170, 212)], 19, far: true)
            heavyBody(&c, heavyBack(-14, breath), 88, 56, stub: p(184, 124)) { c in heavyLeg(&c, [p(80, 160), p(52, 180), p(28, 194)], 18); heavyLeg(&c, [p(154, 160), p(182, 182), p(198, 202)], 24) }
        case .heavyNod:
            // Lying down, its fish still in its mouth
            let puff = wave(1.4, 1.6)
            let b = oval(p(124, 194 - puff / 2), 136, 82 + puff)
            heavyBody(&c, b, 92, 54, stub: p(190, 190)) { _ in }
            softPaw(&c, p(160, 211), 58, 50, 8); softPaw(&c, p(144, 228), 46, 19, -3)
            softPaw(&c, p(98, 225), 48, 22, 4); softPaw(&c, p(62, 227), 48, 21, -3)
        default:
            heavyLeg(&c, [p(100, 176), p(101, 206), p(101 - step, 227)], 17, far: true); heavyLeg(&c, [p(136, 176), p(140, 206), p(136 + step, 227)], 19, far: true)
            heavyBody(&c, heavyBack(0, breath), 90, 54, stub: p(186, 140)) { c in heavyLeg(&c, [p(78, 172), p(76, 204), p(75 + step, 227)], 19); heavyLeg(&c, [p(158, 170), p(167, 204), p(163 - step, 227)], 26) }
        }
    }

    /// Its long back, a little higher at the rump than at the shoulders.
    private func heavyBack(_ dy: CGFloat, _ breath: CGFloat) -> Path {
        var b = Path(); b.move(to: p(50, 156 + dy))
        b.addCurve(to: p(104, 122 + dy), control1: p(54, 130 + dy), control2: p(80, 121 + dy)); b.addCurve(to: p(152, 118 + dy), control1: p(120, 122 + dy), control2: p(134, 117 + dy))
        b.addCurve(to: p(188, 162 + dy), control1: p(176, 119 + dy), control2: p(190, 138 + dy)); b.addCurve(to: p(146, 198 + dy + breath), control1: p(186, 190 + dy), control2: p(168, 198 + dy + breath))
        b.addCurve(to: p(82, 198 + dy + breath), control1: p(124, 202 + dy + breath), control2: p(104, 202 + dy + breath)); b.addCurve(to: p(50, 156 + dy), control1: p(60, 196 + dy), control2: p(48, 178 + dy))
        b.closeSubpath()
        return b
    }

    private func heavyBody(_ c: inout GraphicsContext, _ b: Path, _ x: CGFloat, _ w: CGFloat, stub: P, near legs: (inout GraphicsContext) -> Void) {
        soft(&c, oval(stub, 20, 16, 30), 5)
        soft(&c, b, 14); marks(&c, b)
        legs(&c)
        cloth(&c, b, Path(CGRect(x: x, y: 0, width: w, height: 260)))
    }

    /// A thick leg on a broad paw with its dark claws; its top melts into the body.
    private func heavyLeg(_ c: inout GraphicsContext, _ pts: [P], _ r0: CGFloat, far: Bool = false) {
        let outer = c, coat = legs
        if !far {
            c.clipToLayer { $0.fill(Path(CGRect(x: -40, y: -20, width: 300, height: 300)), with: .linearGradient(Gradient(colors: [.clear, .black]), startPoint: pts[0], endPoint: mix(pts[0], pts[1], 0.7))) }
        }
        volume(&c, limb(pts, bend: 0.5) { t in r0 + (13.5 - r0) * min(1, t * 1.2) }, far ? coat.base : coat.light, far ? coat.far : coat.base, coat.dark, rim: 7, joint: (pts[0], pts[1]))
        let at = p(pts[2].x - 4, pts[2].y)
        volume(&c, oval(at, 38, 18), far ? coat.base : coat.light, far ? coat.far : coat.base, coat.dark, rim: 5)
        if far { c = outer; return }
        var claws = Path()
        for d in [-12, -5, 2] as [CGFloat] { claws.move(to: p(at.x + d, at.y + 2)); claws.addLine(to: p(at.x + d - 1.5, at.y + 6)) }
        c.stroke(claws, with: .color((species?.emoji == "🐻‍❄️" ? feet.dark : feet.light).opacity(0.8)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        c = outer
    }

    // MARK: The rabbit

    private func rabbit(_ c: inout GraphicsContext) {
        let breath = wave(asleep ? 1.4 : 2.6, 1)
        func puff(_ at: P) { volume(&c, oval(at, 30, 28), .white, Color(hex: 0xF1EAEB), feet.dark, rim: 6) }
        // A long hind foot, flat on the ground or kicking
        func hindFoot(_ at: P, _ deg: Double = 0, long: CGFloat = 58, far: Bool = false) {
            volume(&c, oval(at, long, 16, deg), far ? feet.base : feet.light, far ? feet.dark : feet.base, feet.dark, rim: 5)
            if far { return }
            let a = deg * .pi / 180; var toes = Path()
            for d in [-0.40, -0.32] as [CGFloat] { let o = p(at.x + cos(a) * long * d, at.y + sin(a) * long * d); toes.move(to: p(o.x, o.y + 1)); toes.addLine(to: p(o.x - 1, o.y + 5)) }
            c.stroke(toes, with: .color(.black.opacity(0.4)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
        /// A short thin front leg on its little paw.
        func hand(_ pts: [P], far: Bool = false) {
            volume(&c, limb(pts, bend: 0.4) { t in 9.5 - 2.5 * t }, far ? coat.base : coat.light, far ? coat.far : coat.base, coat.dark, rim: 5, joint: far ? nil : (pts[0], pts[1]))
            paw(&c, p(pts[2].x - 2, pts[2].y), 21, 13)
        }
        func chest(_ b: Path, _ area: Path) { bib(&c, b, area) }
        // Its big thigh: the front edge shows, the rest melts into the fur
        func haunch(_ at: P, _ w: CGFloat, _ h: CGFloat, _ deg: Double) {
            soft(&c, oval(at, w, h, deg), 9, joint: (p(at.x + w * 0.42, at.y - h * 0.38), p(at.x - w * 0.42, at.y + h * 0.1)))
        }
        switch stance {
        case .bunStretch:
            // Front down, bottom up, then a big yawn of a stretch
            let reach = wave(1.6, 4)
            puff(p(177, 162))
            hindFoot(p(136, 229), long: 52, far: true); hand([p(88, 210), p(64, 222), p(46 - reach, 230)], far: true)
            let b = limb([p(78, 208), p(116, 196), p(152, 176)]) { t in 20 + 8 * t }
            soft(&c, b, 13); chest(b, oval(p(66, 218), 34, 44)); cloth(&c, b, Path(CGRect(x: 86, y: 0, width: 42, height: 260)))
            haunch(p(154, 198), 52, 54, -20); hindFoot(p(146, 230))
            hand([p(74, 216), p(46, 228), p(22 - reach, 231)])
        case .bunHop:
            puff(p(174, 144))
            hindFoot(p(184, 190), 48, long: 52, far: true); hand([p(88, 162), p(72, 178), p(60, 186)], far: true)
            let b = limb([p(80, 154), p(114, 138), p(150, 156)]) { t in 20 + 5 * t }
            soft(&c, b, 13); chest(b, oval(p(68, 164), 34, 50, -20)); cloth(&c, b, Path(CGRect(x: 86, y: 0, width: 42, height: 260)))
            haunch(p(152, 166), 58, 44, 35); hindFoot(p(172, 198), 52, long: 60)
            hand([p(76, 168), p(54, 178), p(38, 180)])
        case .bunSleep:
            puff(p(178, 206))
            let b = oval(p(122, 205 - breath / 2), 114, 62 + breath)
            soft(&c, b, 13); cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 46, height: 260)))
            haunch(p(148, 211), 54, 46, -6); hindFoot(p(138, 230), long: 54)
            paw(&c, p(98, 230), 26, 13)
        default:
            // Crouched like a loaf, its back a round arch; nodding off it sinks a little
            let d: CGFloat = stance == .bunNod ? 8 : 0
            puff(p(174, 206))
            hindFoot(p(122, 229), long: 42, far: true)
            hand([p(96, 200), p(95, 214), p(93, 230)], far: true)
            var b = Path(); b.move(to: p(56, 184 + d / 2))
            b.addCurve(to: p(124, 156 + d - breath), control1: p(64, 164 + d), control2: p(90, 158 + d - breath)); b.addCurve(to: p(172, 206), control1: p(154, 154 + d - breath), control2: p(172, 178 + d))
            b.addCurve(to: p(146, 233), control1: p(172, 224), control2: p(164, 233)); b.addCurve(to: p(84, 221), control1: p(122, 230), control2: p(102, 226))
            b.addCurve(to: p(56, 184 + d / 2), control1: p(64, 220), control2: p(53, 202)); b.closeSubpath()
            soft(&c, b, 14); chest(b, oval(p(66, 204), 38, 60, -10))
            cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 46, height: 260)))
            badge(&c, p(108, 186))
            haunch(p(144, 206), 54, 52, -8); hindFoot(p(132, 230), long: 54)
            hand([p(76, 202), p(74, 216), p(71, 230)])
        }
    }

    // MARK: Asleep

    /// Curled up in a ball, its chin on its paws.
    private func curledUp(_ c: inout GraphicsContext) {
        let puff = wave(1.4, 1.6)
        if species?.tail == .long { brush(&c, [p(158, 214), p(190, 226), p(194, 190), p(168, 170)]) }
        let b = oval(p(122, 195 - puff / 2), 124, 80 + puff); soft(&c, b, 14); marks(&c, b)
        cloth(&c, b, Path(CGRect(x: 84, y: 0, width: 56, height: 250)))
        softPaw(&c, p(156, 211), 56, 50, 8); softPaw(&c, p(138, 227), 44, 19, -3)
        drawHead(&c)
        softPaw(&c, p(97, 225), 44, 21, 6); softPaw(&c, p(46, 226), 44, 21, -6)
    }

    private func softPaw(_ c: inout GraphicsContext, _ at: P, _ w: CGFloat, _ h: CGFloat, _ deg: Double) { soft(&c, oval(at, w, h, deg), 5, leg: true) }

    /// Nodded off where it sat, in its day clothes, hugging its snack.
    private func noddedOff(_ c: inout GraphicsContext) {
        let b = oval(p(100, 188), 88, 92 + wave(1.4, 1.6))
        if species?.tail == .long { brush(&c, [p(134, 214), p(186, 226), p(190, 176), p(168, 150)]) }
        soft(&c, b, 12)
        if let belly = species?.belly { c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 3)); l.fill(oval(p(100, 200), 56, 66), with: .color(Color(hex: belly))) } }
        marks(&c, b); cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 200, height: 212))); shirtFront(&c, b)
        for s in [-1, 1] as [CGFloat] {
            soft(&c, oval(p(100 + s * 40, 214), 50, 46, Double(s) * 14), 8, leg: true)
            sole(&c, p(100 + s * 44, 215), 35, 37, Double(s) * 14)
        }
        if wear != nil { collar(&c) }
        drawHead(&c)
        if wear == nil, kind == .teddy { satinBow(&c, p(100, 153)) }
        if let snack = species?.snack, snack.plant { c.drawLayer { l in stalk(&l, snack, -4) } }
        else { c.draw(Text(verbatim: species?.snack.emoji ?? "🍿").font(.system(size: 42)), at: p(100, 207)) }
        for s in [-1, 1] as [CGFloat] { plush(&c, [p(100 + s * 33, 162), p(100 + s * 52, 180), p(100 + s * 27, 208)], 15, 14) }
    }

    /// Tucked in on the boards: its head on a pillow, two paws over the blanket.
    private func tuckedIn(_ c: inout GraphicsContext) {
        let puff = wave(1.4, 1.6)
        pillow(&c, CGRect(x: 2, y: 200, width: 112, height: 36))
        drawHead(&c)
        var m = Path(); m.move(to: p(74, 236)); m.addCurve(to: p(124, 174 - puff), control1: p(72, 196), control2: p(90, 176 - puff))
        m.addCurve(to: p(204, 236), control1: p(176, 168 - puff), control2: p(220, 212)); m.closeSubpath()
        blanket(&c, m, stars: [(134, 192), (164, 194), (148, 212), (180, 216), (118, 218), (196, 226), (160, 230)])
        var h = Path(); h.move(to: p(81, 229)); h.addCurve(to: p(122, 177 - puff), control1: p(80, 204), control2: p(96, 182 - puff))
        hem(&c, h)
        overBlanket(&c, p(104, 199), -40); overBlanket(&c, p(86, 219), -50)
    }

    /// The sloth's bed hangs too: a hammock slung from the rod.
    private func inHammock(_ c: inout GraphicsContext) {
        let puff = wave(1.4, 1.4), rope = Color(hex: 0xE9D9B4)
        var ropes = Path()
        for (from, to) in [(p(26, 20), p(4, 92)), (p(174, 20), p(196, 92))] {
            for d in [-7, 0, 7] as [CGFloat] { ropes.move(to: from); ropes.addLine(to: p(to.x + d, to.y + 4 - abs(d) * 0.3)) }
        }
        c.stroke(ropes, with: .color(Color(hex: 0x8A7448)), lineWidth: 3); c.stroke(ropes, with: .color(rope), lineWidth: 1.8)
        for x in [26, 174] as [CGFloat] { c.stroke(oval(p(x, 20), 13, 15), with: .color(rope), lineWidth: 3) }
        var back = Path(); back.move(to: p(-3, 94)); back.addQuadCurve(to: p(203, 94), control: p(100, 150)); back.addQuadCurve(to: p(-3, 94), control: p(100, 214)); back.closeSubpath()
        c.fill(back, with: .color(Color(hex: 0x2F6E78)))
        c.drawLayer { l in l.translateBy(x: 46, y: 124); l.rotate(by: .degrees(14)); pillow(&l, CGRect(x: -44, y: -14, width: 92, height: 30)) }
        drawHead(&c)
        var m = Path(); m.move(to: p(92, 176)); m.addCurve(to: p(128, 104 - puff), control1: p(88, 128), control2: p(100, 106 - puff))
        m.addCurve(to: p(196, 104), control1: p(158, 100 - puff), control2: p(182, 100)); m.addQuadCurve(to: p(92, 176), control: p(150, 176)); m.closeSubpath()
        blanket(&c, m, stars: [(134, 120), (160, 118), (146, 134), (178, 114)])
        var h = Path(); h.move(to: p(94, 150)); h.addCurve(to: p(126, 107 - puff), control1: p(92, 128), control2: p(104, 110 - puff))
        hem(&c, h)
        overBlanket(&c, p(104, 126), -50)
        // The striped cloth, in front
        var sling = Path(); sling.move(to: p(-3, 92)); sling.addQuadCurve(to: p(203, 92), control: p(100, 196)); sling.addQuadCurve(to: p(-3, 92), control: p(100, 262)); sling.closeSubpath()
        volume(&c, sling, Color(hex: 0x6FC3C8), Color(hex: 0x3E98A3), Color(hex: 0x1C5560), rim: 9)
        c.drawLayer { l in
            l.clip(to: sling)
            for d in [12, 26] as [CGFloat] {
                var k = Path(); k.move(to: p(-3, 92 + d * 0.2)); k.addQuadCurve(to: p(203, 92 + d * 0.2), control: p(100, 200 + d * 1.8))
                l.stroke(k, with: .color(Color(hex: 0xFFF1CF).opacity(0.9)), lineWidth: 3.4)
            }
        }
    }

    private func pillow(_ c: inout GraphicsContext, _ r: CGRect) {
        volume(&c, Path(roundedRect: r, cornerRadius: r.height * 0.47), .white, Color(hex: 0xE9ECF8), Color(hex: 0x9FA8CC), rim: 7)
    }

    private func blanket(_ c: inout GraphicsContext, _ m: Path, stars: [(CGFloat, CGFloat)]) {
        volume(&c, m, Color(hex: 0xE0485A), Color(hex: 0xB82238), Color(hex: 0x6A0E1E), rim: 12)
        c.drawLayer { l in
            l.clip(to: m)
            for (x, y) in stars { l.draw(Text(verbatim: "★").font(.system(size: 11)).foregroundStyle(Color(hex: 0xF7CF6B)), at: p(x, y)) }
        }
    }

    private func hem(_ c: inout GraphicsContext, _ h: Path) {
        c.stroke(h, with: .color(Color(hex: 0xC9BFA8)), style: StrokeStyle(lineWidth: 14, lineCap: .round))
        c.stroke(h, with: .color(Color(hex: 0xFFF6E4)), style: StrokeStyle(lineWidth: 11.5, lineCap: .round))
    }

    /// A paw holding the blanket (none for an animal without its body yet).
    private func overBlanket(_ c: inout GraphicsContext, _ at: P, _ deg: Double) {
        if species?.whole == true { return }
        if tall { softPaw(&c, at, 27, 20, deg); return }
        if kind == .sloth { volume(&c, oval(at, 26, 19, deg), coat.light, coat.base, coat.dark, rim: 5) }
        else { volume(&c, oval(at, 25, 19, deg), feet.light, feet.base, feet.dark, rim: 5) }
    }

    /// The emojis' eyes: where they are, their size, the fur around them and the closed lid.
    private static let eyes: [String: (x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, fur: UInt32, lid: UInt32)] = [
        "🐼": (12, 7, 10, 15.5, 0x333335, 0xE9E9EE), "🐻": (12, 7, 11, 16, 0x65421F, 0x20120A), "🐻‍❄️": (12, 5, 13, 21, 0xE6E7EB, 0x2A2C36),
        "🐨": (15.8, 6, 12.5, 16.5, 0x8E7E78, 0x2A2020), "🦊": (12, 4, 11, 16, 0xD8781F, 0x3A1606),
        "🦁": (9.6, -3, 12.5, 21, 0xFEAA22, 0x3A1606),
        "🐶": (11.8, 7.5, 12, 19, 0xE6E5E4, 0x2A1A10),
        "🐱": (11.8, 7.5, 12, 20, 0xA8AEBA, 0x24262C),
        "🐰": (11.8, 5, 12, 19, 0xB9ADAD, 0x33262A),
        "🐯": (12.7, 8, 11, 16, 0xF6BC12, 0x2A1A06),
    ]

    /// Its own eyes, closed: the emoji's are painted over with the fur around them.
    private func closedEyes(_ c: inout GraphicsContext, _ emoji: String) {
        guard var e = Self.eyes[emoji] else { return }
        if black { e.fur = 0x5A5768; e.lid = 0xE6E1F5 }
        for s in [-1, 1] as [CGFloat] {
            c.drawLayer { l in l.addFilter(.blur(radius: emoji == "🐼" ? 0.9 : 1.5)); l.fill(oval(p(s * e.x, e.y), e.w, e.h), with: .color(Color(hex: emoji == "🐶" && s > 0 ? 0xA86508 : e.fur))) }
            var a = Path(); a.move(to: p(s * e.x - 5.6, e.y)); a.addQuadCurve(to: p(s * e.x + 5.6, e.y), control: p(s * e.x, e.y + 7))
            c.stroke(a, with: .color(Color(hex: e.lid)), style: StrokeStyle(lineWidth: 2.1, lineCap: .round))
        }
    }

    /// The black cat's green eyes: the emoji's black ones would be lost in its fur. Big, round and gentle, with no black in them.
    private func catEyes(_ c: inout GraphicsContext) {
        for s in [-1, 1] as [CGFloat] {
            let o = p(s * 11.8, 7.5)
            c.fill(oval(o, 16, 17), with: .linearGradient(Gradient(colors: [Color(hex: 0x5DB56F), Color(hex: 0xA9E8A4)]), startPoint: p(o.x, o.y - 8), endPoint: p(o.x, o.y + 8)))
            // A big round pupil, deep green
            c.fill(oval(p(o.x - s * 0.6, o.y + 0.2), 11.8, 13.3), with: .linearGradient(Gradient(colors: [Color(hex: 0x0F4A2C), Color(hex: 0x2C7D4A)]), startPoint: p(o.x, o.y - 6), endPoint: p(o.x, o.y + 6)))
            c.fill(oval(p(o.x - 2.2, o.y - 3.2), 5, 5.4), with: .color(.white))
            c.fill(oval(p(o.x + 2.4, o.y + 3.6), 2.6, 2.6), with: .color(.white.opacity(0.9)))
            // Rosy cheeks
            c.drawLayer { l in l.addFilter(.blur(radius: 2)); l.fill(oval(p(s * 19.5, 18.5), 9, 5.5), with: .color(Color(hex: 0xFF8FA8).opacity(0.5))) }
        }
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

    /// A big head: the bears and the teddy.
    private var tall: Bool { species?.upright == true || species?.heavy == true || kind == .teddy }
    private var headGrow: CGFloat { species?.upright == true ? 1.24 : species?.heavy == true ? 1.1 : species?.bunny == true ? 1.1 : 1 }
    private var legsGlow: Color { .white }
    private var legs: (light: Color, base: Color, dark: Color, far: Color) {
        species?.legs.map { (Color(hex: $0[0]), Color(hex: $0[1]), Color(hex: $0[2]), Color(hex: $0[3])) } ?? coat
    }
    private var feet: (light: Color, base: Color, dark: Color) {
        species.map { (Color(hex: $0.feet[0]), Color(hex: $0.feet[1]), Color(hex: $0.feet[2])) } ?? (Color(hex: 0x6B4A3E), Self.sock, Self.sockDark)
    }

    private var coat: (light: Color, base: Color, dark: Color, far: Color) {
        if let c = species?.coat { return (Color(hex: c[0]), Color(hex: c[1]), Color(hex: c[2]), Color(hex: c[3])) }
        return kind == .teddy ? (Color(hex: 0xDDA465), Color(hex: 0xC07E40), Color(hex: 0x7F4719), Color(hex: 0x9C5F2C))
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
        let end = (1..<24).map { off(at(1), heading(1) + .pi / 2 - .pi * CGFloat($0) / 24, radius(1)) }
        let start = (1..<24).map { off(at(from), heading(from) - .pi / 2 - .pi * CGFloat($0) / 24, radius(from)) }
        var path = Path()
        path.addLines(left + end + right.reversed() + start); path.closeSubpath()
        return path
    }

    private func fur(_ c: inout GraphicsContext, _ path: Path, _ rim: CGFloat) { volume(&c, path, coat.light, coat.base, coat.dark, rim: rim) }

    private func paw(_ c: inout GraphicsContext, _ at: P, _ w: CGFloat, _ h: CGFloat) {
        if species?.hoof == true {
            var k = Path(); k.move(to: p(at.x - w * 0.36, at.y - h * 0.55)); k.addLine(to: p(at.x + w * 0.36, at.y - h * 0.55)); k.addLine(to: p(at.x + w * 0.46, at.y + h * 0.45)); k.addLine(to: p(at.x - w * 0.46, at.y + h * 0.45)); k.closeSubpath()
            volume(&c, k, feet.light, feet.base, feet.dark, rim: 3)
            var cleft = Path(); cleft.move(to: p(at.x, at.y)); cleft.addLine(to: p(at.x, at.y + h * 0.42))
            c.stroke(cleft, with: .color(.black.opacity(0.35)), lineWidth: 1.4)
            return
        }
        volume(&c, oval(at, w, h), feet.light, feet.base, feet.dark, rim: 4)
        var toes = Path()
        for d in [-3.6, 3.6] as [CGFloat] { toes.move(to: p(at.x + d, at.y + h * 0.1)); toes.addLine(to: p(at.x + d, at.y + h * 0.36)) }
        c.stroke(toes, with: .color(.black.opacity(0.45)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
    }

    /// One of the fox's legs, in its dark sock. Its top melts into the body, except over the front of a jumper.
    private func foreleg(_ c: inout GraphicsContext, _ pts: [P], _ r0: CGFloat, far: Bool = false) {
        let r: (CGFloat) -> CGFloat = { t in r0 + (6.5 - r0) * min(1, t * 1.3) }
        let outer = c
        if !far, wear == nil || (stance != .sit && stance != .eat) {
            let a = p(pts[0].x + (pts[0].x - pts[1].x) * 0.4, pts[0].y + (pts[0].y - pts[1].y) * 0.4), b = mix(pts[0], pts[1], 0.45)
            c.clipToLayer { $0.fill(Path(CGRect(x: -40, y: -20, width: 300, height: 300)), with: .linearGradient(Gradient(colors: [.clear, .black]), startPoint: a, endPoint: b)) }
        }
        let all = limb(pts, bend: 0.5, r)
        volume(&c, all, far ? coat.base : coat.light, far ? coat.far : coat.base, coat.dark, rim: 6, joint: (pts[0], pts[1]))
        c.drawLayer { l in
            l.clip(to: all); l.addFilter(.blur(radius: 2.4))
            l.fill(limb(pts, from: 0.55, bend: 0.5) { r($0) + 2 }, with: .linearGradient(Gradient(colors: [feet.base, species == nil ? Self.sockDark : feet.base]), startPoint: pts[1], endPoint: pts[2]))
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
        if let species, species.tail != .bushy { tail(&c, pts, species); return }
        let all = limb(pts) { t in fat * (t < 0.6 ? 6 + 12 * sin(t / 0.6 * .pi / 2) : 0.6 + 17.4 * pow(max(0, 1 - pow((t - 0.6) / 0.4, 1.6)), 0.8)) }
        volume(&c, all, coat.light, coat.base, coat.dark, rim: 10, joint: asleep ? (pts[0], pts[1]) : nil)
        c.drawLayer { l in l.clip(to: all); l.addFilter(.blur(radius: 1.6)); l.fill(limb(pts, from: 0.84) { _ in 22 * fat }, with: .color(Color(hex: species?.tailTip ?? 0xFAEBD8))) }
        if species?.emoji == "🦝" {
            c.drawLayer { l in l.clip(to: all); l.addFilter(.blur(radius: 1.2))
                for u in [0.3, 0.5, 0.7] as [CGFloat] { l.fill(limb([mix4(pts, u), mix4(pts, u + 0.03), mix4(pts, u + 0.06)]) { _ in 22 }, with: .color(Color(hex: 0x2E2F36))) } }
        }
    }

    private func mix4(_ q: [P], _ t: CGFloat) -> P { mix(mix(mix(q[0], q[1], t), mix(q[1], q[2], t), t), mix(mix(q[1], q[2], t), mix(q[2], q[3], t), t), t) }

    /// Every other tail, along the same line as the fox's.
    private func tail(_ c: inout GraphicsContext, _ q: [P], _ s: Species) {
        // Asleep, the fox's tail wraps its nose: a thin one just curls round behind
        let pts = act == .curl ? [p(158, 198), p(184, 186), p(194, 224), p(150, 233)] : q
        let tip = s.tailTip.map { Color(hex: $0) } ?? coat.dark
        switch s.tail {
        case .none, .bushy: return
        case .puff: volume(&c, oval(p(pts[0].x + 10, pts[0].y - 2), 26, 24), .white, coat.light, coat.base, rim: 5)
        case .curl:
            var k = Path(); let o = p(pts[0].x + 4, pts[0].y - 4)
            k.move(to: o); k.addCurve(to: p(o.x + 14, o.y - 8), control1: p(o.x + 12, o.y + 10), control2: p(o.x + 22, o.y + 2)); k.addCurve(to: p(o.x + 20, o.y - 2), control1: p(o.x + 4, o.y - 20), control2: p(o.x + 8, o.y + 8))
            c.stroke(k, with: .color(coat.dark), style: StrokeStyle(lineWidth: 6.5, lineCap: .round)); c.stroke(k, with: .color(coat.base), style: StrokeStyle(lineWidth: 4.6, lineCap: .round))
        case .mane:
            let all = limb(pts) { t in 7 + 10 * sin(min(1, t * 1.15) * .pi * 0.85) * (1 - t * 0.3) }
            volume(&c, all, tip.opacity(0.8), tip, tip, rim: 6)
            for d in [-5, 0, 5] as [CGFloat] { var l = Path(); l.addLines((2...18).map { let a = mix4(pts, CGFloat($0) / 20); return p(a.x + d, a.y + d * 0.4) }); c.stroke(l, with: .color(.white.opacity(0.22)), lineWidth: 1.4) }
        case .long, .tuft, .ringed:
            let all = limb(pts) { t in 7.5 - 1.5 * t }
            volume(&c, all, coat.light, coat.base, coat.dark, rim: 5)
            c.drawLayer { l in
                l.clip(to: all)
                if s.tail == .ringed { for u in stride(from: 0.24, to: 0.86, by: 0.17) { l.fill(limb([mix4(pts, u), mix4(pts, u + 0.01), mix4(pts, u + 0.02)]) { _ in 4.2 }, with: .color(tip)) } }
                if s.tail != .tuft, s.tailTip != nil { l.fill(limb([mix4(pts, 0.88), mix4(pts, 0.95), mix4(pts, 1)]) { _ in 9 }, with: .color(tip)) }
            }
            if s.tail == .tuft { volume(&c, oval(mix4(pts, 1), 21, 26, -20), tip.opacity(0.85), tip, tip, rim: 4) }
        }
    }

    /// Stripes, patches, the panda's black shoulders.
    private func marks(_ c: inout GraphicsContext, _ body: Path) {
        guard let species, species.marks != .none else { return }
        let r = body.boundingRect, ink = Color(hex: species.mark)
        c.drawLayer { l in
            l.clip(to: body)
            switch species.marks {
            case .stripes:
                let across = r.width > r.height
                for i in 0..<5 {
                    for side in [-1, 1] as [CGFloat] {
                        let u = 0.2 + 0.15 * CGFloat(i)
                        var k = Path()
                        if across {
                            if side < 0 { continue }
                            let x = r.minX + r.width * (u + 0.04)
                            k.move(to: p(x - 4, r.minY - 2)); k.addQuadCurve(to: p(x + 3, r.minY + r.height * 0.55), control: p(x + 5, r.minY + r.height * 0.2)); k.addQuadCurve(to: p(x + 4, r.minY - 2), control: p(x + 9, r.minY + r.height * 0.2))
                        } else {
                            let y = r.minY + r.height * u, x = side < 0 ? r.minX : r.maxX
                            k.move(to: p(x, y - 4)); k.addQuadCurve(to: p(x - side * r.width * 0.3, y + 5), control: p(x - side * r.width * 0.15, y - 2)); k.addQuadCurve(to: p(x, y + 4), control: p(x - side * r.width * 0.15, y + 5))
                        }
                        k.closeSubpath(); l.fill(k, with: .color(ink))
                    }
                }
            case .patches:
                l.addFilter(.blur(radius: 0.7))
                for (x, y, w, h) in [(0.16, 0.42, 0.42, 0.34), (0.86, 0.3, 0.4, 0.42), (0.62, 0.9, 0.36, 0.3)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                    l.fill(oval(p(r.minX + r.width * x, r.minY + r.height * y), max(r.width, r.height) * w, max(r.width, r.height) * h, Double(x) * 40), with: .color(ink))
                }
            case .vest:
                l.addFilter(.blur(radius: 3.5))
                if act == .curl { l.fill(Path(CGRect(x: 60, y: 0, width: 46, height: 250)), with: .color(ink)) }
                else if species.heavy {
                    // A black band over the shoulders, down into the front legs
                    let x: CGFloat = stance == .heavyStretch ? 84 : stance == .heavyNod ? 92 : 80
                    l.fill(limb([p(x + 6, r.minY - 10), p(x + 2, r.midY), p(x - 4, r.maxY + 10)]) { t in 15 + 7 * t }, with: .color(ink))
                    // and black hips
                    if stance != .heavyNod { l.fill(oval(stance == .heavyLeap ? p(164, 172) : p(162, 184), 62, 58, stance == .heavyLeap ? 40 : 0), with: .color(ink)) }
                }
                else { l.fill(Path(CGRect(x: 0, y: 0, width: 200, height: r.minY + r.height * 0.36)), with: .color(ink)) }
            case .none: break
            }
        }
    }

    private func bib(_ c: inout GraphicsContext, _ body: Path, _ area: Path) {
        if species != nil, species?.belly == nil { return }
        let r = area.boundingRect
        let tint = species?.belly.map { Color(hex: $0) }
        c.drawLayer { l in
            l.clip(to: body); l.addFilter(.blur(radius: 2.4))
            l.fill(area, with: .linearGradient(Gradient(colors: [tint ?? Color(hex: 0xFFF3E2), tint?.opacity(0.85) ?? Color(hex: 0xE8D2B8)]), startPoint: p(0, r.minY), endPoint: p(0, r.maxY)))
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
        if let species {
            c.translateBy(x: 0, y: 30 * (1 - headGrow)); c.scaleBy(x: headGrow, y: headGrow)
            c.drawLayer { l in
                if let tint = species.tint { l.addFilter(.colorMultiply(Color(hex: tint))); l.addFilter(.grayscale(1)) }
                l.draw(Text(verbatim: species.emoji).font(.system(size: species.head)), at: p(0, -2 + species.drop))
            }
            if species.emoji == "🐱" {
                // White inside its ears, within their grey rim
                c.drawLayer { l in
                    l.addFilter(.blur(radius: 0.5))
                    for s in [-1, 1] as [CGFloat] {
                        var e = Path(); e.move(to: p(s * 22, -32.5))
                        e.addQuadCurve(to: p(s * 10.5, -24), control: p(s * 14.5, -29.5))
                        e.addQuadCurve(to: p(s * 22, -14.5), control: p(s * 18, -21))
                        e.addQuadCurve(to: p(s * 22, -32.5), control: p(s * 23.5, -23)); e.closeSubpath()
                        l.fill(e, with: .linearGradient(Gradient(colors: black ? [Color(hex: 0x8A6A8E), Color(hex: 0x5A4562)] : [.white, Color(hex: 0xDDE1E8)]), startPoint: p(s * 21, -31), endPoint: p(s * 17, -17)))
                    }
                }
                // White cheeks, inside its face, and the whiskers over them
                if !black { c.drawLayer { l in
                    l.clipToLayer { $0.draw(Text(verbatim: species.emoji).font(.system(size: species.head)), at: p(0, -2 + species.drop)) }
                    l.addFilter(.blur(radius: 0.9))
                    for s in [-1, 1] as [CGFloat] { l.fill(oval(p(s * 13, 22.5), 22, 15, Double(s) * -14), with: .linearGradient(Gradient(colors: [.white, Color(hex: 0xE3E6EC)]), startPoint: p(0, 15), endPoint: p(0, 31))) }
                    l.fill(oval(p(0, 29), 17, 9), with: .color(Color(hex: 0xEDEFF4)))
                } } else if !asleep { catEyes(&c) }
                let line = black ? Color(hex: 0xC9C4DA) : Color(hex: 0x4A4E58)
                var w = Path()
                for s in [-1, 1] as [CGFloat] { for (y0, y1) in [(21.5, 18.5), (23.5, 23), (25.5, 27.5)] as [(CGFloat, CGFloat)] { w.move(to: p(s * 13, y0)); w.addQuadCurve(to: p(s * 33, y1 + 2), control: p(s * 23, y1 - 1)) } }
                c.stroke(w, with: .color(line.opacity(0.75)), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
                var m = Path(); m.move(to: p(0, 23.5)); m.addLine(to: p(0, 26)); m.move(to: p(-5.5, 27.8)); m.addQuadCurve(to: p(0, 26), control: p(-2, 29.2)); m.addQuadCurve(to: p(5.5, 27.8), control: p(2, 29.2))
                c.stroke(m, with: .color(line), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                // A pink nose, which the grey would have lost
                var n = Path(); n.move(to: p(-4.6, 19.6)); n.addQuadCurve(to: p(4.6, 19.6), control: p(0, 17.6)); n.addQuadCurve(to: p(0, 24.4), control: p(4.2, 23.4)); n.addQuadCurve(to: p(-4.6, 19.6), control: p(-4.2, 23.4))
                volume(&c, n, Color(hex: 0xFFB9C4), Color(hex: 0xEE8A9C), Color(hex: 0x9C4256), rim: 1.8)
            }
            if asleep, species.face { if Self.eyes[species.emoji] != nil { closedEyes(&c, species.emoji) } else { sleepMask(&c) } }
            if mouthful { catchInMouth(&c, species.snack) }
        } else if kind == .fox {
            c.draw(Text(verbatim: "🦊").font(.system(size: 76)), at: p(0, -2))
            if act == .curl { sleepMask(&c) } else if asleep { closedEyes(&c, "🦊") }
        } else if kind == .teddy { teddyHead(&c) } else { slothHead(&c) }
        c = outer
    }

    /// The fish at snack time; the panda's bamboo nearly always: only a stretch, a jump or its bed takes it away.
    private var mouthful: Bool {
        guard let snack = species?.snack else { return false }
        if snack.plant { return !trophy && [.heavy, .heavyEat, .heavyNod].contains(stance) }
        if snack == .bone { return !trophy && [.sit, .eat, .stand].contains(stance) }
        if snack == .carrot { return !trophy && [.bun, .bunNod].contains(stance) }
        return [.fish, .ball, .yarn].contains(snack) && (act == .eat || act == .nod)
    }

    /// Its fish, held across its mouth: the lip closes over it, and it still wriggles a little.
    private func catchInMouth(_ c: inout GraphicsContext, _ snack: Species.Snack) {
        if snack == .yarn { return }   // drawn with its ball, on the boards
        if snack == .carrot { c.drawLayer { l in l.opacity = act == .prop ? Double(1 - ease) : 1; carrotInMouth(&l) }; return }
        if snack == .ball { c.drawLayer { l in l.opacity = act == .nod ? 1 : Double(ease); ballInMouth(&l) }; return }
        if snack == .bone { c.drawLayer { l in l.opacity = act == .prop ? Double(1 - ease) : 1; boneInTeeth(&l) }; return }
        c.drawLayer { l in
            // The bamboo gives way to the season's treat
            l.opacity = act == .nod ? 1 : snack.plant ? (act == .prop ? Double(1 - ease) : 1) : Double(ease)
            l.translateBy(x: 0, y: snack.plant ? 31 : 30); l.rotate(by: .degrees(act == .eat ? Double(wave(9, 5)) : -4))
            if snack.plant { l.rotate(by: .degrees(64)); l.scaleBy(x: 0.5, y: 0.66); l.translateBy(x: -101, y: -196); stalk(&l, snack, 0); return }
            l.draw(Text(verbatim: snack.emoji).font(.system(size: 40)), at: .zero)
        }
        // The upper lip and the nose, over the fish
        c.drawLayer { l in
            l.clipToLayer { $0.addFilter(.blur(radius: 1)); $0.fill(oval(p(0, 17.5), 20, 16), with: .color(.black)) }
            l.draw(Text(verbatim: species?.emoji ?? "").font(.system(size: species?.head ?? 76)), at: p(0, -2 + (species?.drop ?? 0)))
        }
    }

    /// The lion's bone, a big ivory one, gripped between its teeth; it gnaws on it at snack time.
    private func boneInTeeth(_ c: inout GraphicsContext) {
        let gnaw = act == .eat ? ease : 0
        // The open mouth behind it
        volume(&c, oval(p(0, 16), 25, 15 + max(0, wave(5, 2.5)) * gnaw), Color(hex: 0x7A2A1C), Color(hex: 0x4A140C), Color(hex: 0x240703), rim: 3)
        c.drawLayer { l in
            l.translateBy(x: wave(5, 1.5) * gnaw, y: 18.5); l.rotate(by: .degrees(-7 + Double(wave(5, 5) * gnaw)))
            var b = Path(roundedRect: CGRect(x: -24, y: -5, width: 48, height: 10), cornerRadius: 4)
            for s in [-1, 1] as [CGFloat] { b = b.union(oval(p(s * 26, -5.2), 13.5, 13)).union(oval(p(s * 26, 5.2), 13.5, 13)) }
            l.drawLayer { k in k.addFilter(.blur(radius: 1.6)); k.fill(b.offsetBy(dx: 0, dy: 2.4), with: .color(Color(hex: 0x3A1006).opacity(0.55))) }
            volume(&l, b, Color(hex: 0xFFFEF8), Color(hex: 0xF7ECD4), Color(hex: 0xB08D5C), rim: 4.5)
            l.stroke(b, with: .color(Color(hex: 0x8A6638).opacity(0.7)), lineWidth: 0.9)
            var shine = Path(); shine.move(to: p(-17, -2.2)); shine.addLine(to: p(15, -2.2))
            l.stroke(shine, with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
        // Its muzzle and two fangs close over the top
        for s in [-1, 1] as [CGFloat] {
            var f = Path(); f.move(to: p(s * 5.2, 11)); f.addQuadCurve(to: p(s * 7.8, 17.6), control: p(s * 5.8, 15.6)); f.addQuadCurve(to: p(s * 10.4, 11), control: p(s * 10.2, 16)); f.closeSubpath()
            c.fill(f, with: .color(.white)); c.stroke(f, with: .color(Color(hex: 0x7A5A3A).opacity(0.7)), lineWidth: 0.8)
        }
        c.drawLayer { l in
            l.clipToLayer { $0.addFilter(.blur(radius: 0.7)); $0.fill(oval(p(0, 7.5), 34, 12), with: .color(.black)) }
            l.draw(Text(verbatim: species?.emoji ?? "").font(.system(size: species?.head ?? 76)), at: p(0, -2 + (species?.drop ?? 0)))
        }
        if asleep { closedEyes(&c, species?.emoji ?? "") }
    }

    /// The dog's ball, instead of its tongue: it chews on it.
    private func ballInMouth(_ c: inout GraphicsContext) {
        let chew = act == .eat ? wave(6, 1.6) * ease : 0
        volume(&c, oval(p(0, 28), 19, 14 + chew), Color(hex: 0x7A2A1C), Color(hex: 0x4A140C), Color(hex: 0x240703), rim: 3)
        c.drawLayer { l in l.translateBy(x: 0, y: 35 + chew); l.rotate(by: .degrees(-12)); l.draw(Text(verbatim: "🎾").font(.system(size: 25)), at: .zero) }
        c.drawLayer { l in
            l.clipToLayer { $0.addFilter(.blur(radius: 0.7)); $0.fill(oval(p(0, 18), 34, 16), with: .color(.black)) }
            l.draw(Text(verbatim: species?.emoji ?? "").font(.system(size: species?.head ?? 76)), at: p(0, -2 + (species?.drop ?? 0)))
        }
        if asleep { closedEyes(&c, species?.emoji ?? "") }
    }

    /// The rabbit's carrot, across its mouth under its two teeth: quick little nibbles.
    private func carrotInMouth(_ c: inout GraphicsContext) {
        let nibble = act == .eat ? ease : 0
        c.drawLayer { l in
            l.translateBy(x: 1, y: 28.5 + wave(13, 0.9) * nibble); l.rotate(by: .degrees(-9 + Double(wave(13, 1.6) * nibble)))
            // The leaves
            for (turn, len) in [(-34.0, 17.0), (-12, 21), (10, 20), (32, 15)] as [(Double, CGFloat)] {
                var k = l; k.translateBy(x: 23, y: 0); k.rotate(by: .degrees(turn))
                var f = Path(); f.move(to: .zero); f.addQuadCurve(to: p(len, 0), control: p(len * 0.6, -6)); f.addQuadCurve(to: .zero, control: p(len * 0.6, 6))
                volume(&k, f, Color(hex: 0x9BDB5A), Color(hex: 0x57A82C), Color(hex: 0x2A6214), rim: 2)
            }
            var b = Path(); b.move(to: p(-30, 0.5))
            b.addCurve(to: p(20, -8), control1: p(-18, -4.5), control2: p(4, -9)); b.addCurve(to: p(20, 8), control1: p(28, -7), control2: p(28, 7)); b.addCurve(to: p(-30, 0.5), control1: p(4, 9), control2: p(-18, 5)); b.closeSubpath()
            volume(&l, b, Color(hex: 0xFFB04A), Color(hex: 0xF77F1A), Color(hex: 0xA8430A), rim: 4)
            for (x, h) in [(-15, 3.2), (-6, 4.4), (12, 6), (18, 5)] as [(CGFloat, CGFloat)] {
                var g = Path(); g.move(to: p(x, -h)); g.addQuadCurve(to: p(x + 0.6, -h * 0.1), control: p(x + 1.8, -h * 0.5))
                l.stroke(g, with: .color(Color(hex: 0xA8430A).opacity(0.7)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            }
        }
        // Its muzzle and teeth close over the top
        c.drawLayer { l in
            l.clipToLayer { $0.addFilter(.blur(radius: 0.6)); $0.fill(oval(p(0, 18), 27, 14), with: .color(.black)) }
            l.draw(Text(verbatim: species?.emoji ?? "").font(.system(size: species?.head ?? 76)), at: p(0, -2 + (species?.drop ?? 0)))
        }
    }

    /// The cat's ball of wool on the boards, its strand between its teeth: a tug makes it roll.
    private func wool(_ c: inout GraphicsContext) {
        let a = head.tilt * .pi / 180, y: CGFloat = 26, hx = head.at.x - y * sin(a), hy = head.at.y + y * cos(a)
        let mouth = p(100 + (hx - 100) * grow, 236 + (hy + lift - 236) * grow)
        let roll = act == .eat ? wave(2.4, 5) * ease : 0, o = p(26 + roll, 217), r: CGFloat = 19
        let light = Color(hex: 0xFF9DB4), base = Color(hex: 0xE9557C), dark = Color(hex: 0x8E1F43)
        var s = Path(); s.move(to: p(mouth.x + 7, mouth.y + 1)); s.addQuadCurve(to: p(mouth.x - 7, mouth.y + 1), control: p(mouth.x, mouth.y + 2.5))
        s.addCurve(to: p(o.x + 6, o.y - r + 2), control1: p(mouth.x - 24, mouth.y + 4), control2: p(o.x + 26, o.y - 62))
        var tail = Path(); tail.move(to: p(mouth.x + 7, mouth.y + 1)); tail.addQuadCurve(to: p(mouth.x + 13, mouth.y + 15), control: p(mouth.x + 14, mouth.y + 4))
        for t in [s, tail] { c.stroke(t, with: .color(dark), style: StrokeStyle(lineWidth: 4.2, lineCap: .round)); c.stroke(t, with: .color(base), style: StrokeStyle(lineWidth: 2.8, lineCap: .round)) }
        let ball = oval(o, r * 2, r * 2)
        volume(&c, ball, light, base, dark, rim: 7)
        c.drawLayer { l in
            l.clip(to: ball); l.translateBy(x: o.x, y: o.y); l.rotate(by: .degrees(Double(roll) * 3))
            for (turn, from) in [(-35.0, -14.0), (40, -12), (95, 2)] as [(Double, CGFloat)] {
                var k = l; k.rotate(by: .degrees(turn))
                for i in 0..<4 {
                    var w = Path(); let q = from + CGFloat(i) * 4.4
                    w.move(to: p(-r, q)); w.addQuadCurve(to: p(r * 0.7, q), control: p(0, q - 9))
                    k.stroke(w, with: .color(dark.opacity(0.55)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                    k.stroke(w.offsetBy(dx: 0, dy: 1.4), with: .color(.white.opacity(0.28)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                }
            }
        }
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
        let fox = kind == .fox || species != nil, a = head.tilt * .pi / 180
        let spot: (CGFloat) -> P = { up in
            let y = 33.6 + (up - 33.6) * headGrow
            let x = head.at.x - y * sin(a), down = head.at.y + y * cos(a)
            return p((100 + (x - 100) * grow) * k, (236 + (down + lift - 236) * grow + jump) * k)
        }
        if let o = hat, o.spot == .eyes || (o.spot == .head && (!crown || o == .flower || o == .bow)) {
            OutfitPiece(outfit: o, s: (o.spot == .eyes ? (fox ? 62 : kind == .teddy ? 80 : 78) : 70) * 1.12 * grow * k * headGrow)
                .rotationEffect(.degrees(head.tilt))
                .position(spot(o.spot == .eyes ? (["🐼", "🐨", "🐻"].contains(species?.emoji ?? "") ? 9 : species?.emoji == "🦁" ? -6.5 : species?.emoji == "🐶" ? 6.5 : species?.emoji == "🐱" ? 7.5 : species?.emoji == "🐰" ? 4.5 : fox ? 3.4 : 1) : -28))
        }
        if crown, !asleep {
            Text(verbatim: "👑").font(.system(size: 34 * grow * k * headGrow)).fixedSize().rotationEffect(.degrees(head.tilt - 8)).position(spot(-44))
        }
    }
}
