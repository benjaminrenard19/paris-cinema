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

    var isCorgi: Bool { if case .beast(let s) = self { return s.corgi }; return false }
    /// The hamster, for the joyful days.
    var hasWheel: Bool { if case .beast(let s) = self { return s.ball }; return false }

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
        case popcorn, honey, fish, bone, ball, yarn, carrot, seed, cheese, banana, ham, daisy, stick, bamboo, eucalyptus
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
    /// A hamster: a little ball of fur on tiny feet.
    var ball = false
    /// A mouse: small and pear-shaped, a long thin bare tail.
    var mouse = false
    /// A monkey: long arms and legs, high shoulders, a long tail with a curl at the end.
    var monkey = false
    /// A wolf: lean, deep in the chest, a thick ruff and a bushy tail; its face is seen from the side.
    var wolf = false
    /// A cow: a big barrel on four sturdy legs, brown patches, a tufted tail and a bell round its neck.
    var cow = false
    /// A corgi: long and low on very short legs, a white bib and socks, big ears and a fluffy rump.
    var corgi = false
    /// The little ones, low on the boards.
    var small: Bool { bunny || ball || mouse }

    static let all: [String: Species] = {
        let white: [UInt32] = [0xFFFFFF, 0xEDEDF2, 0xA9ACBC, 0xCDD0DB], black: [UInt32] = [0x55565F, 0x2E2F36, 0x101014, 0x222228]
        let pads: [UInt32] = [0x5A5B64, 0x33343B, 0x121216], cream: [UInt32] = [0xFFF6E6, 0xEFDDC0, 0xB99B73]
        let list: [String: Species] = [
            "🐼": Species(heavy: true, coat: [0xF6F6F6, 0xE4E4E4, 0x7E8081, 0xC0C1C1], legs: [0x505050, 0x323232, 0x121212, 0x262626], belly: nil, feet: [0x9A9A9A, 0x6A6A6A, 0x2A2A2A], tail: .none, marks: .vest, mark: 0x303030, snack: .bamboo),
            "🐨": Species(upright: true, coat: [0xB9A9A8, 0x958482, 0x5A4B4A, 0x7C6C6B], belly: 0xEFE7E5, feet: [0xD8C3C4, 0xB79DA0, 0x74595E], tail: .none, snack: .eucalyptus),
            "🐻": Species(heavy: true, coat: [0x9A6B42, 0x734B27, 0x3A220F, 0x54361B], belly: 0xC79C6C, feet: [0xE4BD91, 0xCB9C6C, 0x86592F], tail: .none, snack: .honey),
            "🐻‍❄️": Species(heavy: true, coat: [0xFFFFFF, 0xE6E8E9, 0x7D8286, 0xC3C6C8], belly: nil, feet: [0x9A9DAA, 0x6F7280, 0x3A3C48], tail: .none, snack: .fish),
            "🐵": Species(coat: [0xD9B27C, 0xB88D53, 0x6B4720, 0x936A35], belly: 0xF3DAB4, feet: [0xFBE5C1, 0xE6C698, 0xA0713F], tail: .none, snack: .banana, monkey: true),
            "🐹": Species(coat: [0xFFFFFF, 0xF4F0F1, 0xA79C9E, 0xD8D0D1], belly: nil, feet: [0xFFC4CC, 0xEE93A0, 0xB0505F], tail: .none, mark: 0xFFA44E, snack: .seed, ball: true),
            "🐯": Species(coat: [0xFFD23A, 0xF8B416, 0xB06E06, 0xDB960D], feet: cream, tail: .ringed, tailTip: 0x2A1C14, marks: .stripes),
            "🦁": Species(coat: [0xFFC247, 0xFBA626, 0xB25A0E, 0xDB8718], belly: 0xFEEBC6, feet: [0xFEEBC6, 0xF3CF95, 0xB5762C], tail: .tuft, tailTip: 0x913310, snack: .bone),
            "🐕": Species(coat: [0xF9BE74, 0xE8963F, 0x94501A, 0xC47A30], belly: nil, feet: [0xFFFFFF, 0xEFEAE3, 0x9C9186], tail: .none, snack: .stick, corgi: true),
            "🐶": Species(coat: [0xFFFEFD, 0xECEBE9, 0x978D81, 0xCBC6BF], belly: nil, feet: [0xF8F7F5, 0xE4E2DF, 0xA59B90], tail: .long, tailTip: 0xAE690B, marks: .patches, mark: 0xAE690B, snack: .ball),
            "🐱": Species(coat: [0xB3B9C5, 0x99A0AC, 0x4C515B, 0x7E8590], belly: 0xF1F3F7, feet: [0xFFFFFF, 0xE6E9EE, 0x9298A4], tail: .long, tailTip: 0xF1F3F7, snack: .yarn, tint: 0xC8CEDB),
            "🐰": Species(coat: [0xD8CCCC, 0xBDB1B1, 0x7E7373, 0xA09494], belly: 0xFFFFFF, feet: [0xFFFFFF, 0xEDE6E7, 0xA2979A], tail: .puff, drop: -4, snack: .carrot, bunny: true),
            "🐭": Species(coat: [0xF6F0FA, 0xDCD2DE, 0x8D828B, 0xB9AEB8], belly: 0xFFFBFF, feet: [0xFFDCCB, 0xF6B69C, 0xA8654B], tail: .none, snack: .cheese, mouse: true),
            "🦝": Species(coat: [0xA9ACB6, 0x7F838F, 0x43464F, 0x676B77], belly: 0xE6E7EC, feet: pads, tail: .bushy, tailTip: 0x2E2F36, marks: .none),
            "🐺": Species(coat: [0xB5B4B2, 0x868685, 0x343536, 0x5C5D5E], belly: 0xD6D3CE, feet: [0xD2D0CD, 0xA6A5A3, 0x4C4C4D], tail: .none, snack: .ham, wolf: true),
            "🐗": Species(coat: [0x9A6B4B, 0x744A30, 0x3E2416, 0x5C3A25], belly: nil, feet: pads, hoof: true, tail: .tuft, tailTip: 0x3E2416),
            "🐮": Species(coat: [0xFCF9EF, 0xF0EBDF, 0x9A9284, 0xCFC8BA], belly: nil, feet: [0x7A6A60, 0x4A3D37, 0x241B17], tail: .none, mark: 0x8A4A26, snack: .daisy, cow: true),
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

    var joyful: Bool { [.birthday, .newYear, .bastille, .feteCinema].contains(self) }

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
    /// Winter: the fox is a white one.
    var snowy = false
    /// When it was last tapped (the stage's own button lies over it, so the stage tells it).
    var tapped: Date? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    /// The corgi wears its crown at tea time, and one opening in three.
    @State private var regal = Int.random(in: 0..<3) == 0
    /// Dozes off when the app is left alone; the corgi, sooner than anyone.
    private var patience: Double { kind.isCorgi ? LastTouch.patience * 0.4 : LastTouch.patience }

    /// Tucked in from 23:00 to 6:00, curled up from 21:00 and until 9:00. The corgi sleeps in, turns in early and naps after lunch.
    private var bedtime: BodyAct? {
        if awake { return nil }
        if kind.isCorgi { return hour >= 22 || hour < 8 ? .sleep : hour >= 20 || hour < 10 || hour == 13 || hour == 14 ? .curl : nil }
        return hour >= 23 || hour < 6 ? .sleep : hour >= 21 || hour < 9 ? .curl : nil
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 24, paused: reduceMotion)) { tl in
            let t = reduceMotion ? 0 : max(0, tl.date.timeIntervalSince(start))
            let now = moment(t, tap: reduceMotion ? nil : tapped.map { max(0, tl.date.timeIntervalSince($0)) },
                             quiet: tl.date.timeIntervalSince(LastTouch.at))
            BodyFigure(kind: kind, hanging: hanging, act: now.act, since: now.since, length: now.length, t: t,
                       wear: now.act.inPyjamas ? .pyjamas : wear, hat: now.act.inPyjamas ? nil : hat, crown: crown, trophy: trophy, spooky: spooky, snowy: snowy,
                       royal: kind.isCorgi && !crown && !now.act.inPyjamas && (hour == 16 || regal))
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
        if !awake, quiet > patience { return (.nod, quiet - patience, .infinity) }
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
    /// A celebration, whatever it wears.
    var joyful = false
    /// The week of Halloween, whatever it wears: the cat is a black one.
    var spooky = false
    /// Winter: the fox puts on its white coat.
    var snowy = false
    /// The corgi, some days: a royal crown in place of its hat.
    var royal = false
    /// The corgi without its stick, and how hard its fluffy bottom wiggles (0…1).
    var bare = false
    var wiggle: CGFloat = 0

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

    private enum Stance { case sit, eat, stand, stretch, leap, foxSleep, hang, hangSleep, slothSit, crawl, nap, bearSit, bearWalk, bearJump, bearNap, bearNod, bed, hammock, heavy, heavyEat, heavyStretch, heavyLeap, heavyNod, bun, bunNod, bunStretch, bunHop, bunSleep, ham, hamNod, hamStretch, hamHop, hamSleep, mouse, mouseNod, mouseStretch, mouseHop, mouseSleep, monkey, monkeyNod, monkeyStretch, monkeyHop, monkeySleep, wolf, wolfNod, wolfStretch, wolfHop, wolfSleep, cow, cowNod, cowStretch, cowHop, cowSleep, corgi, corgiNod, corgiStretch, corgiHop, corgiSleep }

    private var species: Species? {
        guard case .beast(var s) = kind else { return nil }
        if s.emoji == "🐱", spooky || hat == .witch {
            // Black from head to tail, for Halloween
            s.coat = [0x5A5768, 0x34323F, 0x100E16, 0x262430]; s.feet = [0x625F72, 0x3A3846, 0x15131C]
            s.belly = nil; s.tailTip = nil; s.tint = 0x67647A
        }
        return s
    }
    /// A joyful day (a birthday, New Year, 14 July, the Fête du Cinéma, a celebration): the hamster runs in its wheel.
    private var inWheel: Bool { kind.hasWheel && (joyful || wear?.joyful == true) && ![.sleep, .curl, .walk].contains(act) }
    private var running: Bool { inWheel && [.idle, .prop, .leap, .wave].contains(act) }
    /// Where a point of the hamster goes, once it's in its wheel.
    private func wheeled(_ q: P) -> P { inWheel ? p(104 + (q.x - 112) * 0.7, 219 + (q.y - 236) * 0.7) : q }
    private var snow: Bool { kind == .fox && (snowy || wear == .winter) }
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
        if species?.ball == true {
            switch act {
            case .curl: return .hamSleep
            case .nod: return .hamNod
            case .stretch: return .hamStretch
            case .leap, .wave: return inWheel ? .ham : .hamHop
            default: return .ham
            }
        }
        if species?.corgi == true {
            switch act {
            case .curl: return .corgiSleep
            case .nod: return .corgiNod
            case .stretch: return .corgiStretch
            case .leap, .wave: return .corgiHop
            default: return .corgi
            }
        }
        if species?.cow == true {
            switch act {
            case .curl: return .cowSleep
            case .nod: return .cowNod
            case .stretch: return .cowStretch
            case .leap, .wave: return .cowHop
            default: return .cow
            }
        }
        if species?.wolf == true {
            switch act {
            case .curl: return .wolfSleep
            case .nod: return .wolfNod
            case .stretch: return .wolfStretch
            case .leap, .wave: return .wolfHop
            default: return .wolf
            }
        }
        if species?.monkey == true {
            switch act {
            case .curl: return .monkeySleep
            case .nod: return .monkeyNod
            case .stretch: return .monkeyStretch
            case .leap, .wave: return .monkeyHop
            default: return .monkey
            }
        }
        if species?.mouse == true {
            switch act {
            case .curl: return .mouseSleep
            case .nod: return .mouseNod
            case .stretch: return .mouseStretch
            case .leap, .wave: return .mouseHop
            default: return .mouse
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
        case .ham, .hamNod: return p(84, 179)
        case .hamStretch: return p(76, 208)
        case .hamHop: return p(84, 166)
        case .hamSleep: return p(84, 212)
        case .mouse, .mouseNod: return p(86, 175)
        case .corgi, .corgiNod: return p(86, 178)
        case .corgiStretch: return p(78, 208)
        case .corgiHop: return p(86, 160)
        case .corgiSleep: return p(86, 212)
        case .cow, .cowNod: return p(88, 168)
        case .cowStretch: return p(80, 204)
        case .cowHop: return p(88, 152)
        case .cowSleep: return p(88, 210)
        case .wolf, .wolfNod: return p(94, 166)
        case .wolfStretch: return p(84, 204)
        case .wolfHop: return p(92, 152)
        case .wolfSleep: return p(92, 212)
        case .monkey, .monkeyNod: return p(88, 166)
        case .monkeyStretch: return p(78, 200)
        case .monkeyHop: return p(86, 150)
        case .monkeySleep: return p(84, 210)
        case .mouseStretch: return p(76, 208)
        case .mouseHop: return p(84, 164)
        case .mouseSleep: return p(82, 212)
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
        case .ham: return (p(72 - 3 * CGFloat(propping), 160 + bob + CGFloat(propping) * (6 + wave(7, 1.4)) + (act == .walk || running ? wave(16, 1.2) : 0) + (act == .eat ? wave(15, 0.9) * ease : 0)), sway - 6 * propping)
        case .corgi: return (p(72 - 3 * CGFloat(propping), 152 + bob + CGFloat(propping) * (7 + wave(8, 1.4)) + (act == .walk ? wave(13, 1.6) : 0) + (act == .eat ? wave(9, 1.2) * ease : 0)), sway - 5 * propping)
        case .corgiNod: return (p(70, 165 + wave(1.4, 1.6)), 8)
        case .corgiStretch: return (p(60, 184 + bob * 2), -6)
        case .corgiHop: return (p(70, 126), -8)
        case .corgiSleep: return (p(68, 192 + wave(1.4, 0.8)), -7)
        case .cow: return (p(72 - 3 * CGFloat(propping), 136 + bob + CGFloat(propping) * (10 + wave(6, 1.4)) + (act == .walk ? wave(7, 1.4) : 0) + (act == .eat ? wave(7, 1.2) * ease : 0)), sway - 5 * propping)
        case .cowNod: return (p(70, 152 + wave(1.4, 1.6)), 7)
        case .cowStretch: return (p(62, 182 + bob * 2), -5)
        case .cowHop: return (p(72, 118), -7)
        case .cowSleep: return (p(70, 190 + wave(1.4, 0.8)), -6)
        case .wolf: return (p(78 - 3 * CGFloat(propping), 134 + bob + CGFloat(propping) * (10 + wave(8, 1.4)) + (act == .walk ? wave(9, 1.4) : 0) + (act == .eat ? wave(9, 1.2) * ease : 0)), sway - 6 * propping)
        case .wolfNod: return (p(74, 150 + wave(1.4, 1.6)), 8)
        case .wolfStretch: return (p(68, 182 + bob * 2), -6)
        case .wolfHop: return (p(78, 118), -8)
        case .wolfSleep: return (p(74, 192 + wave(1.4, 0.8)), -7)
        case .monkey: return (p(74 - 3 * CGFloat(propping), 138 + bob + CGFloat(propping) * (8 + wave(8, 1.4)) + (act == .walk ? wave(10, 1.4) : 0) + (act == .eat ? wave(12, 1) * ease : 0)), sway - 6 * propping)
        case .monkeyNod: return (p(70, 152 + wave(1.4, 1.6)), 8)
        case .monkeyStretch: return (p(60, 180 + bob * 2), -6)
        case .monkeyHop: return (p(72, 118), -8)
        case .monkeySleep: return (p(68, 190 + wave(1.4, 0.8)), -7)
        case .mouse: return (p(72 - 3 * CGFloat(propping), 158 + bob + CGFloat(propping) * (6 + wave(8, 1.4)) + (act == .walk ? wave(18, 1.2) : 0) + (act == .eat ? wave(17, 0.9) * ease : 0)), sway - 6 * propping)
        case .mouseNod: return (p(70, 169 + wave(1.4, 1.4)), 8)
        case .mouseStretch: return (p(60, 186 + bob * 2), -6)
        case .mouseHop: return (p(70, 136), -8)
        case .mouseSleep: return (p(68, 192 + wave(1.4, 0.8)), -7)
        case .hamNod: return (p(70, 170 + wave(1.4, 1.4)), 8)
        case .hamStretch: return (p(62, 184 + bob * 2), -6)
        case .hamHop: return (p(72, 138), -8)
        case .hamSleep: return (p(70, 190 + wave(1.4, 0.8)), -7)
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
    private var jump: CGFloat { if species?.bunny == true, act == .walk { return -abs(wave(5, 11)) }; return stance == .bunHop || stance == .hamHop || stance == .mouseHop || stance == .monkeyHop || stance == .wolfHop || stance == .cowHop || stance == .corgiHop || stance == .leap || stance == .bearJump || stance == .heavyLeap ? -CGFloat(sin(.pi * min(1, max(0, since / length)))) * 26 : 0 }
    private func stagger(_ c: inout GraphicsContext) {
        if act == .shiver { c.translateBy(x: CGFloat(sin(since * 42)) * 1.1 * ease * CGFloat(max(0, sin(since * 2.5))), y: 0) }
        c.translateBy(x: 0, y: jump)
        if foxLike || !hanging, !inWheel, !asleep, t > 0, since < 0.28 {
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
        if inWheel {
            wheel(&c, front: false)
            c.translateBy(x: 104, y: 219); c.scaleBy(x: 0.7, y: 0.7); c.translateBy(x: -112, y: -236)
        }
        parts(&c)
        c = ground
        if inWheel { wheel(&c, front: true) }
        if species?.snack == .yarn, mouthful { c.drawLayer { l in l.opacity = act == .nod ? 1 : Double(ease); wool(&l) } }
        if trophy, !asleep { c.draw(Text(verbatim: "🏆").font(.system(size: 34)), at: hanging ? p(152, 196) : p(150, 218)) }
        if asleep { snore(&c) }
    }

    /// Beside the fox: the season's treat on the boards, a leaf coming down in autumn, a balloon tugging at its string.
    private func floorProp(_ c: inout GraphicsContext, _ e: String) {
        var at = p(inWheel ? -2 : species?.heavy == true || species?.small == true || species?.monkey == true || species?.wolf == true || species?.cow == true || species?.corgi == true ? 8 : 24, 214)
        if e == "🍁" { let k = CGFloat(min(1, since / 2.6)); at = p(26 + CGFloat(sin(since * 3)) * 12 * (1 - k), 120 + 96 * k) }
        if e == "🎈" { at = p((species?.heavy == true || species?.small == true || species?.monkey == true || species?.wolf == true || species?.cow == true || species?.corgi == true ? -12 : 26) + wave(1.3, 3), 176 + wave(1.9, 3)) }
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
        case .monkeyNod: return p(124, 112)
        case .wolfNod: return p(128, 110)
        case .cowNod: return p(126, 112)
        case .corgiNod: return p(124, 124)
        case .hamNod, .mouseNod: return p(122, 128)
        case .hamSleep, .mouseSleep, .monkeySleep, .wolfSleep, .cowSleep, .corgiSleep: return p(118, 148)
        case .bunSleep: return p(114, 146)
        case .eat: return p(146, 104)
        default: return hanging ? p(118, 96) : p(96, 150)
        }
    }

    private func snore(_ c: inout GraphicsContext) {
        for i in 0..<3 {
            let k = (t * 0.28 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
            let from = wheeled(snoreFrom)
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
        case .ham, .hamNod, .hamStretch, .hamHop, .hamSleep:
            hamster(&c)
        case .mouse, .mouseNod, .mouseStretch, .mouseHop, .mouseSleep:
            mouse(&c)
        case .monkey, .monkeyNod, .monkeyStretch, .monkeyHop, .monkeySleep:
            monkey(&c)
        case .wolf, .wolfNod, .wolfStretch, .wolfHop, .wolfSleep:
            wolf(&c)
        case .cow, .cowNod, .cowStretch, .cowHop, .cowSleep:
            cow(&c)
        case .corgi, .corgiNod, .corgiStretch, .corgiHop, .corgiSleep:
            corgi(&c)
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

    /// A little bare foot with its toes.
    private func tinyFoot(_ c: inout GraphicsContext, _ at: P, _ w: CGFloat, _ deg: Double = 0, far: Bool = false) {
        volume(&c, oval(at, w, 11, deg), far ? feet.base : feet.light, far ? feet.dark : feet.base, feet.dark, rim: 3.5)
        if far { return }
        let a = deg * .pi / 180; var toes = Path()
        for d in [-0.36, -0.2, -0.04] as [CGFloat] { let o = p(at.x + cos(a) * w * d, at.y + sin(a) * w * d); toes.move(to: p(o.x, o.y + 0.5)); toes.addLine(to: p(o.x - 1, o.y + 3.8)) }
        c.stroke(toes, with: .color(feet.dark.opacity(0.75)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
    }

    // MARK: The corgi

    private func corgi(_ c: inout GraphicsContext) {
        let breath = wave(asleep ? 1.4 : 2.6, 1), run = act == .walk ? wave(13, 6) : 0, wag = wave(act == .prop ? 14 : 5, act == .prop ? 5 : 2.4)
        let white = (Color(hex: 0xFFFFFF), Color(hex: 0xF2EDE6), Color(hex: 0xA89C8E))
        // A very short leg in its white sock
        func leg(_ a: P, _ b: P, _ w: CGFloat, far: Bool = false, _ deg: Double = 0) {
            volume(&c, oval(p(b.x - 3, b.y), 22, 12, deg), far ? feet.base : feet.light, far ? Color(hex: 0xD3CBC0) : feet.base, feet.dark, rim: 3)
            if !far {
                let d = deg * .pi / 180; var toes = Path()
                for q in [-9.5, -5.5, -1.5] as [CGFloat] { let o = p(b.x + cos(d) * q, b.y + sin(d) * q); toes.move(to: p(o.x, o.y + 0.5)); toes.addLine(to: p(o.x - 0.6, o.y + 4.4)) }
                c.stroke(toes, with: .color(feet.dark.opacity(0.85)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
            }
            let l = limb([a, mix(a, b, 0.5), p(b.x, b.y - 4)], bend: 0) { t in w - (w - 8) * min(1, t * 1.2) }
            if far { volume(&c, l, coat.far, coat.far, coat.dark, rim: 3) } else { soft(&c, l, 4, joint: (a, mix(a, b, 0.6))) }
            c.drawLayer { k in k.clip(to: l); k.addFilter(.blur(radius: 1.6)); k.fill(oval(b, 34, 25), with: .color(far ? Color(hex: 0xDDD5CA) : white.1)) }
        }
        func stub(_ o: P, _ deg: Double) { soft(&c, oval(o, 17, 13, deg + Double(wag)), 4) }
        func dress(_ b: Path, _ bibs: [Path], _ x: CGFloat, _ w: CGFloat) {
            soft(&c, b, 11)
            c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 2.4)); for q in bibs { l.fill(q, with: .linearGradient(Gradient(colors: [white.0, white.1]), startPoint: p(0, 170), endPoint: p(0, 230))) } }
            cloth(&c, b, Path(CGRect(x: x, y: 0, width: w, height: 260)))
        }
        // The fluffy rump, paler behind
        func rump(_ o: P, _ w: CGFloat, _ h: CGFloat, _ deg: Double = 0) {
            let q = oval(o, w, h, deg); soft(&c, q, 7, joint: (p(o.x - w * 0.4, o.y - h * 0.3), p(o.x + w * 0.4, o.y + h * 0.3)))
            c.drawLayer { l in l.clip(to: q); l.addFilter(.blur(radius: 4)); l.fill(oval(p(o.x + w * 0.42, o.y + h * 0.12), w * 0.42, h * 0.8), with: .color(Color(hex: 0xFFF1DC).opacity(0.85))) }
        }
        switch stance {
        case .corgiStretch:
            let reach = wave(1.6, 3)
            stub(p(182, 172), -40)
            leg(p(150, 206), p(150, 231), 13, far: true); leg(p(84, 214), p(58, 231), 11, far: true)
            dress(limb([p(80, 208), p(118, 202), p(156, 190)]) { t in 22 + 3 * t }, [oval(p(72, 218), 50, 36), oval(p(112, 226), 80, 16, -10)], 98, 34)
            rump(p(160, 194), 46, 46); leg(p(162, 206), p(166, 231), 14); leg(p(82, 218), p(42 - reach, 231), 12)
        case .corgiHop:
            stub(p(182, 152), -34)
            leg(p(150, 176), p(158, 202), 13, far: true, 26); leg(p(90, 172), p(70, 192), 11, far: true, -12)
            dress(limb([p(86, 162), p(120, 154), p(156, 166)]) { t in 25 - 1 * t }, [oval(p(74, 172), 46, 40, -20), oval(p(118, 182), 80, 14, 4)], 100, 36)
            rump(p(160, 168), 46, 44, 18); leg(p(164, 180), p(184, 200), 14, 38); leg(p(88, 174), p(54, 178), 12, -16)
        case .corgiSleep:
            stub(p(182, 210), 20)
            var b = Path(); b.move(to: p(62, 216)); b.addCurve(to: p(126, 176 - breath), control1: p(66, 188), control2: p(94, 176 - breath)); b.addCurve(to: p(182, 212), control1: p(162, 176 - breath), control2: p(182, 192))
            b.addCurve(to: p(124, 236), control1: p(182, 231), control2: p(154, 236)); b.addCurve(to: p(62, 216), control1: p(86, 236), control2: p(58, 230)); b.closeSubpath()
            dress(b, [oval(p(66, 224), 44, 32), oval(p(116, 234), 90, 14)], 96, 36)
            rump(p(158, 210), 46, 42); leg(p(156, 222), p(138, 231), 12)
        default:
            let d: CGFloat = stance == .corgiNod ? 3 : 0, wx = wave(26, 5.5) * wiggle, wy = wave(52, 1.6) * wiggle
            stub(p(184 + wx * 1.5, 184 + d + wy), -18 + Double(wx) * 3)
            leg(p(150, 208 + d), p(144 - run, 231), 13, far: true); leg(p(100, 208 + d), p(104 + run, 231), 11, far: true)
            // Long, level, close to the ground
            var b = Path(); b.move(to: p(62, 196 + d))
            b.addCurve(to: p(96, 171 + d - breath), control1: p(61, 180 + d), control2: p(76, 171 + d - breath)); b.addCurve(to: p(156, 172 + d - breath), control1: p(116, 173 + d - breath), control2: p(138, 172 + d - breath))
            b.addCurve(to: p(182, 194 + d), control1: p(174, 172 + d), control2: p(182, 182 + d)); b.addCurve(to: p(156, 216 + d), control1: p(182, 208 + d), control2: p(172, 215 + d))
            b.addCurve(to: p(90, 218 + d), control1: p(136, 219 + d), control2: p(112, 220 + d)); b.addCurve(to: p(62, 196 + d), control1: p(72, 216 + d), control2: p(62, 209 + d)); b.closeSubpath()
            dress(b, [oval(p(70, 200 + d), 42, 46, -8), oval(p(116, 219 + d), 90, 16)], 100, 36); badge(&c, p(118, 195 + d))
            rump(p(162 + wx, 196 + d + wy), 44, 42, Double(wx) * 1.2); leg(p(164 + wx * 0.7, 208 + d), p(168 + run, 231), 14); leg(p(82, 208 + d), p(80 - run, 231), 12)
        }
    }

    /// The corgi's stick, carried crossways and far too long for it.
    private func stickInMouth(_ c: inout GraphicsContext) {
        let gnaw = act == .eat ? ease : 0
        c.drawLayer { l in
            l.translateBy(x: 0, y: 26.5); l.rotate(by: .degrees(-5 + Double(wave(5, 4) * gnaw) + Double(wave(1.3, 1.4))))
            let bark = (Color(hex: 0xB98654), Color(hex: 0x855629), Color(hex: 0x45280F))
            volume(&l, limb([p(20, -1), p(27, -6), p(32, -13)], bend: 0.3) { t in 2.8 - 0.8 * t }, bark.0, bark.1, bark.2, rim: 1.8)
            volume(&l, limb([p(-44, 2), p(0, -1), p(43, 2)], bend: 0.4) { _ in 4.4 }, bark.0, bark.1, bark.2, rim: 2.6)
            for x in [-44, 43] as [CGFloat] { volume(&l, oval(p(x, 2), 5.5, 8.6), Color(hex: 0xF4DCB0), Color(hex: 0xDDB77C), bark.1, rim: 1.4) }
            volume(&l, oval(p(36, -16), 13, 7.5, -38), Color(hex: 0xA8DB62), Color(hex: 0x62A52F), Color(hex: 0x2C5A12), rim: 2)
            var grain = Path(); for (x, w) in [(-34, 9), (-24, 6), (24, 8)] as [(CGFloat, CGFloat)] { grain.move(to: p(x, 1)); grain.addLine(to: p(x + w, 0.6)) }
            l.stroke(grain, with: .color(bark.2.opacity(0.6)), style: StrokeStyle(lineWidth: 1, lineCap: .round))
        }
    }

    /// The corgi's own head, there being no emoji of it: huge ears, a white blaze, tan cheeks and a smile.
    private func corgiHead(_ c: inout GraphicsContext) {
        let white = (Color(hex: 0xFFFFFF), Color(hex: 0xF4EFE8), Color(hex: 0xA3978A))
        // Big round-tipped ears, set wide apart, white inside
        for s in [-1, 1] as [CGFloat] {
            let d = asleep ? CGFloat(4) : 0
            var e = Path(); e.move(to: p(s * 6, -22)); e.addCurve(to: p(s * (36 + d), -55 + d), control1: p(s * 13, -36), control2: p(s * (25 + d), -54 + d))
            e.addCurve(to: p(s * 29, -4), control1: p(s * (52 + d), -56 + d), control2: p(s * (45 + d), -21)); e.closeSubpath()
            soft(&c, e, 5)
            var n = Path(); n.move(to: p(s * 15, -22)); n.addCurve(to: p(s * (36.5 + d), -48.5 + d), control1: p(s * 20, -34), control2: p(s * (28 + d), -48 + d))
            n.addCurve(to: p(s * 27.5, -11), control1: p(s * (46 + d), -49 + d), control2: p(s * (40 + d), -23)); n.closeSubpath()
            c.drawLayer { l in l.addFilter(.blur(radius: 0.9)); l.fill(n, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFFFFF), Color(hex: 0xF3E9E0)]), startPoint: p(0, -48), endPoint: p(0, -10))) }
            // A breath of pink deep in the ear, and its fluff
            c.drawLayer { l in l.clip(to: n); l.addFilter(.blur(radius: 2.6)); l.fill(oval(p(s * 32, -29), 7, 22, Double(s) * 28), with: .color(Color(hex: 0xF2B9A8).opacity(0.5))) }
        }
        // A neat brow widening into fluffy cheeks
        var h = Path(); h.move(to: p(0, -29)); h.addCurve(to: p(26, -8), control1: p(14, -30), control2: p(24, -22)); h.addCurve(to: p(34, 14), control1: p(28, 0), control2: p(33, 6))
        h.addQuadCurve(to: p(29, 20), control: p(33, 18)); h.addQuadCurve(to: p(25, 27), control: p(30, 25)); h.addQuadCurve(to: p(15, 32), control: p(22, 32)); h.addQuadCurve(to: p(0, 36), control: p(9, 36))
        h.addQuadCurve(to: p(-15, 32), control: p(-9, 36)); h.addQuadCurve(to: p(-25, 27), control: p(-22, 32)); h.addQuadCurve(to: p(-29, 20), control: p(-30, 25)); h.addQuadCurve(to: p(-34, 14), control: p(-33, 18))
        h.addCurve(to: p(-26, -8), control1: p(-33, 6), control2: p(-28, 0)); h.addCurve(to: p(0, -29), control1: p(-24, -22), control2: p(-14, -30)); h.closeSubpath()
        soft(&c, h, 8)
        c.drawLayer { l in
            l.clip(to: h); l.addFilter(.blur(radius: 1.2))
            // White from the cheeks down, up between the eyes in a thin blaze
            var b = Path(); b.move(to: p(-2, -33)); b.addCurve(to: p(-9, 5), control1: p(-3, -14), control2: p(-5, -2)); b.addCurve(to: p(-38, 13), control1: p(-14, 13), control2: p(-26, 9)); b.addLine(to: p(-38, 44)); b.addLine(to: p(38, 44)); b.addLine(to: p(38, 13))
            b.addCurve(to: p(9, 5), control1: p(26, 9), control2: p(14, 13)); b.addCurve(to: p(2, -33), control1: p(5, -2), control2: p(3, -14)); b.closeSubpath()
            l.fill(b, with: .linearGradient(Gradient(colors: [white.0, white.0, Color(hex: 0xEDE5DB)]), startPoint: p(0, -30), endPoint: p(0, 38)))
            for s in [-1, 1] as [CGFloat] { l.fill(oval(p(s * 13, -13.5), 7, 4, Double(s) * 18), with: .color(Color(hex: 0xFFE9C8).opacity(0.85))) }
        }
        for s in [-1, 1] as [CGFloat] {
            let o = p(s * 14, -1.5)
            if asleep {
                var a = Path(); a.move(to: p(o.x - 6, o.y)); a.addQuadCurve(to: p(o.x + 6, o.y), control: p(o.x, o.y + 7))
                c.stroke(a, with: .color(Color(hex: 0x2A1408)), style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
            } else {
                c.fill(oval(o, 11.4, 12.6), with: .color(Color(hex: 0x1E100A)))
                c.fill(oval(p(o.x, o.y + 3.2), 7.4, 4.8), with: .color(Color(hex: 0x7C4522).opacity(0.8)))
                c.fill(oval(p(o.x - 1.9, o.y - 2.8), 4.6, 5), with: .color(.white)); c.fill(oval(p(o.x + 2.5, o.y + 2.9), 2.1, 2.1), with: .color(.white.opacity(0.9)))
            }
            c.drawLayer { l in l.addFilter(.blur(radius: 2)); l.fill(oval(p(s * 24.5, 15), 9, 5.4), with: .color(Color(hex: 0xFF9E8C).opacity(0.42))) }
        }
        if mouthful { c.drawLayer { l in l.opacity = act == .prop ? Double(1 - ease) : 1; stickInMouth(&l) } }
        volume(&c, oval(p(-6.4, 19.5), 18, 14), white.0, white.1, white.2, rim: 2.4); volume(&c, oval(p(6.4, 19.5), 18, 14), white.0, white.1, white.2, rim: 2.4)
        c.drawLayer { l in l.addFilter(.blur(radius: 1.2)); l.fill(oval(p(0, 15), 13, 13), with: .color(white.0)) }
        var m = Path(); m.move(to: p(0, 16)); m.addLine(to: p(0, 21)); m.move(to: p(-8.5, 22)); m.addQuadCurve(to: p(0, 21), control: p(-3.5, 27)); m.addQuadCurve(to: p(8.5, 22), control: p(3.5, 27))
        c.stroke(m, with: .color(Color(hex: 0x43291A)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
        var n = Path(); n.move(to: p(-6.6, 11)); n.addQuadCurve(to: p(6.6, 11), control: p(0, 6.8)); n.addQuadCurve(to: p(0, 17.4), control: p(6.2, 16)); n.addQuadCurve(to: p(-6.6, 11), control: p(-6.2, 16))
        volume(&c, n, Color(hex: 0x5E5350), Color(hex: 0x2B2220), Color(hex: 0x100A08), rim: 1.8)
        c.fill(oval(p(-1.8, 10.8), 4.4, 2), with: .color(.white.opacity(0.6)))
        if royal { royalCrown(&c) }
    }

    /// A crown fit for a corgi: gold, purple velvet, pearls and an ermine band.
    private func royalCrown(_ c: inout GraphicsContext) {
        let gold = (Color(hex: 0xFFF2B0), Color(hex: 0xF0BC3E), Color(hex: 0x8C5A10))
        c.drawLayer { l in
            l.translateBy(x: 0, y: -29); l.rotate(by: .degrees(-4))
            var v = Path(); v.move(to: p(-15, 0)); v.addCurve(to: p(0, -21), control1: p(-23, -15), control2: p(-10, -23)); v.addCurve(to: p(15, 0), control1: p(10, -23), control2: p(23, -15)); v.closeSubpath()
            volume(&l, v, Color(hex: 0xA873DC), Color(hex: 0x6F35A8), Color(hex: 0x34104F), rim: 4)
            // Two arches and the middle one, beaded with pearls
            for s in [-1, 0, 1] as [CGFloat] {
                var a = Path(); a.move(to: p(s * 15.5, 0)); a.addCurve(to: p(0, -21), control1: p(s * 24, -14), control2: p(s * 11, -23))
                l.stroke(a, with: .color(gold.2), style: StrokeStyle(lineWidth: 4, lineCap: .round)); l.stroke(a, with: .color(gold.1), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
                l.stroke(a, with: .color(.white.opacity(0.95)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, dash: [0.1, 3.6]))
            }
            volume(&l, oval(p(0, -24), 7, 7), gold.0, gold.1, gold.2, rim: 1.6)
            volume(&l, Path(roundedRect: CGRect(x: -1.3, y: -34, width: 2.6, height: 8.5), cornerRadius: 1).union(Path(roundedRect: CGRect(x: -3.8, y: -31.8, width: 7.6, height: 2.6), cornerRadius: 1)), gold.0, gold.1, gold.2, rim: 1)
            volume(&l, Path(roundedRect: CGRect(x: -17, y: -4.5, width: 34, height: 6.5), cornerRadius: 2.5), gold.0, gold.1, gold.2, rim: 2)
            for (x, h) in [(-11, 0xE0304E), (0, 0x2F7DE0), (11, 0x2DA866)] as [(CGFloat, UInt32)] { volume(&l, oval(p(x, -1.3), 5, 4.4), .white, Color(hex: h), Color(hex: h), rim: 0.8) }
            volume(&l, Path(roundedRect: CGRect(x: -18, y: 1, width: 36, height: 6), cornerRadius: 3), .white, Color(hex: 0xF3F0EA), Color(hex: 0xA59C90), rim: 1.8)
            for x in [-12, -4, 4, 12] as [CGFloat] { l.fill(oval(p(x, 4), 1.6, 3), with: .color(Color(hex: 0x2A2320))) }
        }
    }

    // MARK: The cow

    private func cow(_ c: inout GraphicsContext) {
        let breath = wave(asleep ? 1.4 : 2, 1), run = act == .walk ? wave(7, 8) : 0, wag = wave(act == .prop ? 7 : 3, act == .prop ? 5 : 2)
        // A sturdy leg on its hoof
        func leg(_ a: P, _ k: P, _ b: P, _ w: CGFloat, far: Bool = false, _ deg: Double = 0) {
            var h = Path(); h.move(to: p(-6.5, -7)); h.addLine(to: p(6.5, -7)); h.addLine(to: p(9, 5)); h.addQuadCurve(to: p(-10, 5), control: p(-1, 7)); h.closeSubpath()
            let hoof = h.applying(CGAffineTransform(translationX: b.x, y: b.y).rotated(by: deg * .pi / 180))
            volume(&c, hoof, far ? feet.base : feet.light, far ? feet.dark : feet.base, feet.dark, rim: 2.5)
            if !far { let d = deg * .pi / 180; var cleft = Path(); cleft.move(to: p(b.x - 2, b.y - 2)); cleft.addLine(to: p(b.x - 2 - sin(d) * 7, b.y - 2 + cos(d) * 7)); c.stroke(cleft, with: .color(feet.dark), lineWidth: 1.2) }
            let l = limb([a, k, p(b.x, b.y - 7)]) { t in w - (w - 7.4) * min(1, t * 1.3) }
            if far { volume(&c, l, coat.base, coat.far, coat.dark, rim: 4) } else { soft(&c, l, 5, joint: (a, mix(a, k, 0.8))) }
        }
        // Thin, with a brown tuft that swishes
        func tail(_ q: [P], _ tuft: Double) {
            volume(&c, limb(q) { t in 4.4 - 1.4 * t }, coat.light, coat.base, coat.dark, rim: 2.5)
            let e = q[q.count - 1]; volume(&c, oval(e, 12, 21, tuft), Color(hex: 0xB87340), Color(hex: 0x7E4120), Color(hex: 0x40200E), rim: 3)
        }
        func dress(_ b: Path, _ patches: [(CGFloat, CGFloat, CGFloat, CGFloat, Double)], _ x: CGFloat, _ w: CGFloat) {
            soft(&c, b, 12)
            c.drawLayer { l in
                l.clip(to: b)
                for (px, py, pw, ph, a) in patches {
                    let o = oval(p(px, py), pw, ph, a).union(oval(p(px + pw * 0.28, py + ph * 0.24), pw * 0.7, ph * 0.66, -a))
                    l.drawLayer { k in k.addFilter(.blur(radius: 0.9)); k.fill(o, with: .linearGradient(Gradient(colors: [Color(hex: 0xA9622F), Color(hex: 0x74381A)]), startPoint: p(px, py - ph / 2), endPoint: p(px, py + ph / 2))) }
                    // The freckles of a Normande, all round each patch
                    for (i, q) in [0.3, 1.1, 1.9, 2.7, 3.6, 4.3, 5.1, 5.8].enumerated() {
                        let far = 0.62 + 0.16 * CGFloat(i % 3), size = 2.2 + CGFloat((i * 5) % 4) * 0.7
                        l.fill(oval(p(px + cos(q) * pw * far, py + sin(q) * ph * far), size * 1.25, size), with: .color(Color(hex: 0x8A4A26).opacity(0.85)))
                    }
                }
            }
            cloth(&c, b, Path(CGRect(x: x, y: 0, width: w, height: 260)))
        }
        switch stance {
        case .cowStretch:
            tail([p(168, 172), p(188, 164), p(202 + wag, 144), p(200 + wag, 122)], 8)
            leg(p(148, 188), p(144, 210), p(144, 230), 15, far: true); leg(p(92, 206), p(70, 220), p(56, 230), 12.5, far: true)
            dress(limb([p(86, 202), p(118, 192), p(150, 180)]) { t in 25 + 2 * t }, [(112, 178, 30, 26, 20), (166, 184, 30, 34, -10)], 94, 34)
            leg(p(156, 188), p(156, 210), p(162, 230), 17); leg(p(88, 210), p(62, 222), p(42, 230), 13.5)
            bell(&c, p(92, 210), 6)
        case .cowHop:
            tail([p(164, 154), p(190, 158), p(206 + wag, 142), p(212 + wag, 120)], 24)
            leg(p(144, 168), p(158, 190), p(152, 208), 15, far: true, 22); leg(p(94, 164), p(82, 184), p(64, 192), 12.5, far: true, 40)
            dress(limb([p(92, 156), p(120, 150), p(150, 160)]) { t in 28 - 1 * t }, [(122, 136, 34, 28, 14), (166, 156, 28, 36, 10)], 98, 36)
            leg(p(154, 168), p(176, 186), p(176, 206), 17, 30); leg(p(92, 168), p(70, 178), p(50, 178), 13.5, 62)
            bell(&c, p(92, 184), 22)
        case .cowSleep:
            var b = Path(); b.move(to: p(62, 214)); b.addCurve(to: p(124, 164 - breath), control1: p(64, 180), control2: p(92, 164 - breath)); b.addCurve(to: p(182, 208), control1: p(162, 164 - breath), control2: p(182, 184))
            b.addCurve(to: p(122, 236), control1: p(182, 231), control2: p(154, 236)); b.addCurve(to: p(62, 214), control1: p(84, 236), control2: p(58, 230)); b.closeSubpath()
            tail([p(176, 200), p(196, 208), p(196, 224), p(182, 229)], 78)
            dress(b, [(118, 176, 36, 28, 12), (170, 196, 32, 40, 0)], 94, 38)
            leg(p(152, 210), p(136, 220), p(118, 230), 15, 14)
            bell(&c, p(106, 212), 14)
        default:
            let d: CGFloat = stance == .cowNod ? 5 : 0
            tail([p(170, 168 + d), p(188, 174 + d), p(191 + wag * 0.5, 196), p(188 + wag, 212)], Double(-wag))
            leg(p(146, 192 + d), p(142 - run * 0.4, 212), p(142 - run, 230), 14.5, far: true); leg(p(106, 192 + d), p(108 + run * 0.4, 212), p(108 + run, 230), 12.5, far: true)
            // A level back, square hips, a big round belly
            var b = Path(); b.move(to: p(66, 184 + d))
            b.addCurve(to: p(98, 152 + d - breath), control1: p(64, 164 + d), control2: p(78, 152 + d - breath)); b.addCurve(to: p(154, 153 + d - breath), control1: p(116, 154 + d - breath), control2: p(138, 155 + d - breath))
            b.addCurve(to: p(177, 178 + d), control1: p(170, 152 + d), control2: p(177, 163 + d)); b.addCurve(to: p(154, 209 + d), control1: p(177, 197 + d), control2: p(168, 208 + d))
            b.addCurve(to: p(94, 212 + d), control1: p(136, 216 + d), control2: p(112, 217 + d)); b.addCurve(to: p(66, 184 + d), control1: p(76, 208 + d), control2: p(67, 200 + d)); b.closeSubpath()
            dress(b, [(118, 160 + d, 36, 28, 10), (168, 176 + d, 30, 38, -8), (128, 206 + d, 24, 16, 0)], 98, 36); badge(&c, p(116, 183 + d))
            leg(p(158, 190 + d), p(158 + run * 0.4, 212), p(161 + run, 230), 16.5); leg(p(88, 192 + d), p(90 - run * 0.4, 212), p(86 - run, 230), 13.5)
            bell(&c, p(88, 188 + d), 0)
        }
    }

    /// The cow's bell on its red collar: it swings, and rings when she moves.
    private func bell(_ c: inout GraphicsContext, _ o: P, _ deg: Double) {
        let swing = asleep ? 0 : Double(wave(act == .walk || act == .leap || act == .eat ? 9 : 3, act == .walk || act == .leap ? 14 : 5))
        var strap = Path(); strap.move(to: p(o.x - 20, o.y - 20)); strap.addCurve(to: p(o.x + 19, o.y - 34), control1: p(o.x - 13, o.y - 3), control2: p(o.x + 12, o.y - 2))
        c.stroke(strap, with: .color(Color(hex: 0x7A1220)), style: StrokeStyle(lineWidth: 8.4, lineCap: .round)); c.stroke(strap, with: .color(Color(hex: 0xD8334A)), style: StrokeStyle(lineWidth: 6.4, lineCap: .round))
        c.drawLayer { l in
            l.translateBy(x: o.x, y: o.y - 6); l.rotate(by: .degrees(deg + swing))
            let gold = (Color(hex: 0xFFF0A8), Color(hex: 0xF2BC3C), Color(hex: 0x8E5A0C))
            volume(&l, oval(p(0, 22), 7, 7), Color(hex: 0xC98A20), Color(hex: 0x8E5A0C), Color(hex: 0x4E2F04), rim: 1.6)
            var b = Path(); b.move(to: p(-6, 3)); b.addQuadCurve(to: p(6, 3), control: p(0, -2)); b.addCurve(to: p(12, 20), control1: p(9.5, 7), control2: p(8.5, 16)); b.addQuadCurve(to: p(-12, 20), control: p(0, 24)); b.addCurve(to: p(-6, 3), control1: p(-8.5, 16), control2: p(-9.5, 7)); b.closeSubpath()
            volume(&l, b, gold.0, gold.1, gold.2, rim: 3); l.stroke(b, with: .color(gold.2.opacity(0.7)), lineWidth: 0.8)
            var band = Path(); band.move(to: p(-9.6, 15)); band.addQuadCurve(to: p(9.6, 15), control: p(0, 18.5)); l.stroke(band, with: .color(gold.2.opacity(0.6)), lineWidth: 1.2)
            l.fill(oval(p(-4, 8), 3, 8, 14), with: .color(.white.opacity(0.75)))
            l.stroke(oval(p(0, 0), 6, 5), with: .color(gold.2), lineWidth: 1.8)
        }
    }

    // MARK: The wolf

    private func wolf(_ c: inout GraphicsContext) {
        let breath = wave(asleep ? 1.4 : 2.2, 1), run = act == .walk ? wave(9, 9) : 0, wag = wave(act == .prop ? 5 : 1.5, act == .prop ? 7 : 3)
        // A lean leg, bending on the way, and its paw
        func leg(_ a: P, _ k: P, _ b: P, _ w: CGFloat, far: Bool = false, _ deg: Double = 0) {
            volume(&c, oval(p(b.x - 3.5, b.y), 23, 12, deg), far ? feet.base : feet.light, far ? feet.dark : feet.base, feet.dark, rim: 3.5)
            if !far {
                let d = deg * .pi / 180; var toes = Path()
                for q in [-10, -6, -2] as [CGFloat] { let o = p(b.x + cos(d) * q, b.y + sin(d) * q); toes.move(to: p(o.x, o.y + 0.5)); toes.addLine(to: p(o.x - 0.6, o.y + 4.6)) }
                c.stroke(toes, with: .color(feet.dark.opacity(0.8)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
            }
            let l = limb([a, k, p(b.x, b.y - 5)]) { t in w - (w - 6.6) * min(1, t * 1.25) }
            if far { volume(&c, l, coat.base, coat.dark, coat.dark, rim: 4) } else { soft(&c, l, 6, joint: (a, mix(a, k, 0.8))) }
        }
        // Bushy, thin at the root, darker at the tip
        func tail(_ q: [P]) {
            let l = limb(q) { t in 6 + 11 * sin(.pi * min(1, 0.12 + t * 0.86)) }
            soft(&c, l, 8)
            c.drawLayer { k in k.clip(to: l); k.addFilter(.blur(radius: 5)); let e = q[q.count - 1]; k.fill(oval(e, 34, 34), with: .color(coat.dark.opacity(0.75))) }
        }
        func dress(_ b: Path, _ area: Path, _ x: CGFloat, _ w: CGFloat) { soft(&c, b, 12); bib(&c, b, area); cloth(&c, b, Path(CGRect(x: x, y: 0, width: w, height: 260))) }
        // The thick fur round its neck
        func ruff(_ o: P, _ w: CGFloat, _ h: CGFloat, _ deg: Double) { soft(&c, oval(o, w, h, deg), 9) }
        switch stance {
        case .wolfStretch:
            let reach = wave(1.6, 3)
            tail([p(160, 170), p(186, 166), p(206 + wag, 142), p(204 + wag, 112)])
            leg(p(144, 184), p(138, 208), p(144, 231), 14, far: true); leg(p(92, 208), p(66, 222), p(48 - reach, 231), 11, far: true)
            dress(limb([p(86, 206), p(116, 196), p(148, 180)]) { t in 22 + 1 * t }, oval(p(80, 220), 50, 22), 104, 32)
            leg(p(152, 184), p(150, 208), p(160, 231), 16); leg(p(88, 212), p(60, 224), p(36 - reach, 231), 12)
            ruff(p(88, 202), 44, 44, 20)
        case .wolfHop:
            tail([p(158, 156), p(184, 158), p(208 + wag, 146), p(216 + wag, 122)])
            leg(p(142, 166), p(158, 188), p(150, 210), 14, far: true, 26); leg(p(92, 162), p(80, 184), p(60, 194), 12, far: true, -14)
            dress(limb([p(92, 156), p(118, 150), p(148, 160)]) { t in 25 - 2 * t }, oval(p(82, 172), 44, 32, -20), 106, 34)
            leg(p(150, 166), p(176, 184), p(174, 208), 16, 36); leg(p(92, 166), p(68, 176), p(46, 174), 12.5, -16)
            ruff(p(94, 150), 48, 50, 14)
        case .wolfSleep:
            var b = Path(); b.move(to: p(66, 216)); b.addCurve(to: p(128, 168 - breath), control1: p(70, 184), control2: p(98, 168 - breath)); b.addCurve(to: p(180, 210), control1: p(162, 168 - breath), control2: p(180, 188))
            b.addCurve(to: p(124, 236), control1: p(180, 231), control2: p(154, 236)); b.addCurve(to: p(66, 216), control1: p(88, 236), control2: p(62, 230)); b.closeSubpath()
            dress(b, oval(p(70, 226), 30, 24), 108, 36)
            leg(p(156, 206), p(136, 214), p(126, 231), 16)
            // Its tail comes round to its nose
            tail([p(168, 198), p(196, 224), p(146, 226), p(100, 224)])
        default:
            let d: CGFloat = stance == .wolfNod ? 6 : 0
            tail([p(158, 176 + d), p(182, 180 + d), p(196 + wag, 200), p(196 + wag * 1.6, 224)])
            leg(p(142, 186 + d), p(134 - run * 0.4, 210), p(138 - run, 231), 14, far: true); leg(p(106, 186 + d), p(110 + run * 0.4, 208), p(106 + run, 231), 11.5, far: true)
            // Deep in the chest, tucked at the waist
            var b = Path(); b.move(to: p(72, 182 + d))
            b.addCurve(to: p(104, 150 + d - breath), control1: p(70, 162 + d), control2: p(86, 150 + d - breath)); b.addCurve(to: p(146, 160 + d - breath), control1: p(120, 152 + d - breath), control2: p(132, 158 + d - breath))
            b.addCurve(to: p(170, 184 + d), control1: p(162, 162 + d), control2: p(171, 170 + d)); b.addCurve(to: p(142, 202 + d), control1: p(169, 198 + d), control2: p(156, 204 + d))
            b.addCurve(to: p(100, 210 + d), control1: p(126, 200 + d), control2: p(118, 208 + d)); b.addCurve(to: p(72, 182 + d), control1: p(82, 212 + d), control2: p(73, 200 + d)); b.closeSubpath()
            dress(b, oval(p(80, 200 + d), 38, 36), 106, 34); badge(&c, p(123, 181 + d))
            leg(p(154, 184 + d), p(150 + run * 0.4, 210), p(156 + run, 231), 16); leg(p(92, 186 + d), p(96 - run * 0.4, 208), p(90 - run, 231), 12.5)
            ruff(p(94, 162 + d), 46, 52, 8)
        }
    }

    // MARK: The monkey

    private func monkey(_ c: inout GraphicsContext) {
        let breath = wave(asleep ? 1.4 : 2.4, 1), run = act == .walk ? wave(10, 9) : 0, wag = wave(act == .prop ? 3.4 : 1.4, act == .prop ? 7 : 4)
        // A long arm or leg, bending on the way, and its pale hand
        func leg(_ a: P, _ k: P, _ b: P, _ w: CGFloat, far: Bool = false, _ deg: Double = 0) {
            let hand = oval(p(b.x - 4, b.y), 21, 11, deg)
            volume(&c, hand, far ? feet.base : feet.light, far ? feet.dark : feet.base, feet.dark, rim: 3.5)
            if !far {
                let d = deg * .pi / 180; var toes = Path()
                for q in [-10.5, -7.5, -4.5] as [CGFloat] { let o = p(b.x + cos(d) * q, b.y + sin(d) * q); toes.move(to: p(o.x, o.y + 0.5)); toes.addLine(to: p(o.x - 1, o.y + 4)) }
                c.stroke(toes, with: .color(feet.dark.opacity(0.75)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
            let l = limb([a, k, p(b.x, b.y - 5)]) { t in w - (w - 6) * min(1, t * 1.15) }
            if far { volume(&c, l, coat.base, coat.dark, coat.dark, rim: 4) } else { soft(&c, l, 5, joint: (a, mix(a, k, 0.7))) }
        }
        // A smooth line through every point, so the end can curl
        func tail(_ q: [P]) {
            var line = Path(); line.move(to: q[0])
            for i in 0..<(q.count - 1) {
                let a = q[max(0, i - 1)], b = q[i], d = q[i + 1], e = q[min(q.count - 1, i + 2)]
                line.addCurve(to: d, control1: p(b.x + (d.x - a.x) / 6, b.y + (d.y - a.y) / 6), control2: p(d.x - (e.x - b.x) / 6, d.y - (e.y - b.y) / 6))
            }
            volume(&c, line.strokedPath(StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round)), coat.light, coat.base, coat.dark, rim: 4)
        }
        func dress(_ b: Path, _ area: Path, _ x: CGFloat, _ w: CGFloat) { soft(&c, b, 12); bib(&c, b, area); cloth(&c, b, Path(CGRect(x: x, y: 0, width: w, height: 260))) }
        switch stance {
        case .monkeyStretch:
            let reach = wave(1.6, 3)
            tail([p(156, 170), p(184, 166), p(201 + wag * 0.4, 142), p(198 + wag * 0.8, 116), p(181 + wag, 106), p(168 + wag, 117), p(174 + wag, 130), p(184 + wag, 126)])
            leg(p(142, 180), p(136, 208), p(140, 231), 13, far: true); leg(p(86, 206), p(60, 222), p(46 - reach, 231), 11, far: true)
            dress(limb([p(80, 204), p(112, 194), p(146, 176)]) { t in 19 + 4 * t }, oval(p(76, 214), 44, 22), 92, 34)
            leg(p(150, 180), p(146, 208), p(156, 231), 15); leg(p(82, 210), p(56, 224), p(34 - reach, 231), 11)
        case .monkeyHop:
            tail([p(154, 158), p(182, 168), p(203 + wag * 0.4, 152), p(207 + wag * 0.8, 126), p(192 + wag, 111), p(177 + wag, 119), p(181 + wag, 133), p(192 + wag, 131)])
            leg(p(138, 164), p(152, 192), p(142, 210), 13, far: true, 24); leg(p(84, 160), p(74, 180), p(56, 188), 11, far: true, -12)
            dress(limb([p(86, 152), p(114, 146), p(144, 158)]) { t in 21 + 1 * t }, oval(p(74, 164), 40, 30, -20), 92, 36)
            leg(p(146, 164), p(170, 184), p(166, 208), 15, 34); leg(p(84, 162), p(60, 172), p(40, 168), 11, -16)
        case .monkeySleep:
            var b = Path(); b.move(to: p(62, 216)); b.addCurve(to: p(124, 170 - breath), control1: p(66, 184), control2: p(94, 170 - breath)); b.addCurve(to: p(174, 210), control1: p(158, 170 - breath), control2: p(174, 188))
            b.addCurve(to: p(120, 236), control1: p(174, 231), control2: p(150, 236)); b.addCurve(to: p(62, 216), control1: p(84, 236), control2: p(58, 230)); b.closeSubpath()
            dress(b, oval(p(66, 226), 30, 24), 90, 38)
            leg(p(152, 206), p(132, 214), p(122, 231), 15)
            // Its tail wrapped round it
            tail([p(168, 206), p(177, 222), p(162, 233), p(130, 235), p(98, 232)])
        default:
            let d: CGFloat = stance == .monkeyNod ? 6 : 0
            tail([p(154, 184 + d), p(180, 192 + d * 0.5), p(200 + wag * 0.4, 174), p(205 + wag * 0.8, 146), p(191 + wag, 128), p(175 + wag, 135), p(178 + wag, 150), p(190 + wag, 148)])
            leg(p(140, 192 + d), p(130 - run * 0.4, 212), p(134 - run, 231), 13, far: true); leg(p(100, 184 + d), p(106 + run * 0.4, 208), p(100 + run, 231), 10.5, far: true)
            // High at the shoulders, slim at the waist
            var b = Path(); b.move(to: p(68, 184 + d))
            b.addCurve(to: p(98, 156 + d - breath), control1: p(66, 166 + d), control2: p(80, 156 + d - breath)); b.addCurve(to: p(142, 166 + d - breath), control1: p(114, 156 + d - breath), control2: p(126, 164 + d - breath))
            b.addCurve(to: p(166, 190 + d), control1: p(158, 168 + d), control2: p(167, 176 + d)); b.addCurve(to: p(140, 206 + d), control1: p(165, 202 + d), control2: p(154, 207 + d))
            b.addCurve(to: p(98, 206 + d), control1: p(124, 203 + d), control2: p(114, 204 + d)); b.addCurve(to: p(68, 184 + d), control1: p(80, 208 + d), control2: p(69, 200 + d)); b.closeSubpath()
            dress(b, oval(p(74, 194 + d), 34, 34), 92, 36); badge(&c, p(112, 182 + d))
            leg(p(150, 188 + d), p(140 + run * 0.4, 212), p(150 + run, 231), 15); leg(p(84, 184 + d), p(92 - run * 0.4, 208), p(82 - run, 231), 11.5)
        }
    }

    // MARK: The mouse

    private func mouse(_ c: inout GraphicsContext) {
        let breath = wave(asleep ? 1.4 : 3.6, 0.9), run = act == .walk ? wave(18, 5) : 0, wag = wave(act == .prop ? 4 : 1.7, act == .prop ? 9 : 5)
        func foot(_ at: P, _ w: CGFloat, _ deg: Double = 0, far: Bool = false) { tinyFoot(&c, at, w, deg, far: far) }
        func arm(_ a: P, _ b: P) {
            foot(p(b.x - 3, b.y), 17)
            soft(&c, limb([a, mix(a, b, 0.5), p(b.x, b.y - 5)]) { t in 7.5 - 2.5 * t }, 4, joint: (a, mix(a, b, 0.6)))
        }
        func thigh(_ at: P, _ w: CGFloat, _ h: CGFloat, _ deg: Double = 0) { soft(&c, oval(at, w, h, deg), 8, joint: (p(at.x + w * 0.4, at.y - h * 0.45), p(at.x - w * 0.42, at.y + h * 0.2))) }
        // Long, thin and bare, finer and finer
        func tail(_ q: [P]) { volume(&c, limb(q) { t in 4.6 - 2.9 * t }, feet.light, feet.base, feet.dark, rim: 3) }
        func dress(_ b: Path, _ area: Path, _ x: CGFloat, _ w: CGFloat) { soft(&c, b, 12); bib(&c, b, area); cloth(&c, b, Path(CGRect(x: x, y: 0, width: w, height: 260))) }
        switch stance {
        case .mouseStretch:
            let reach = wave(1.6, 3)
            tail([p(160, 184), p(206, 186), p(212 + wag * 0.4, 128), p(182 + wag, 116)])
            foot(p(126, 231), 26, far: true); foot(p(46 - reach, 231), 17, far: true)
            dress(limb([p(78, 210), p(110, 204), p(142, 192)]) { t in 17 + 11 * t }, oval(p(70, 220), 40, 30), 88, 34)
            thigh(p(146, 206), 42, 42); foot(p(140, 231), 32); arm(p(74, 216), p(34 - reach, 231))
        case .mouseHop:
            tail([p(162, 172), p(202, 196), p(222 + wag * 0.4, 150), p(204 + wag, 116)])
            foot(p(143, 199), 26, 34, far: true); foot(p(68, 188), 17, -10, far: true)
            dress(limb([p(82, 164), p(112, 156), p(142, 170)]) { t in 18 + 9 * t }, oval(p(70, 176), 40, 34, -20), 90, 36)
            thigh(p(146, 180), 46, 38, 26); foot(p(162, 206), 34, 40); arm(p(78, 174), p(52, 184))
        case .mouseSleep:
            var b = Path(); b.move(to: p(62, 216)); b.addCurve(to: p(126, 172 - breath), control1: p(66, 186), control2: p(96, 172 - breath)); b.addCurve(to: p(172, 210), control1: p(156, 172 - breath), control2: p(172, 188))
            b.addCurve(to: p(120, 235), control1: p(172, 230), control2: p(150, 235)); b.addCurve(to: p(62, 216), control1: p(84, 235), control2: p(58, 230)); b.closeSubpath()
            dress(b, oval(p(66, 226), 30, 24), 90, 38)
            thigh(p(146, 212), 44, 38); foot(p(136, 231), 28)
            // Its tail wrapped round it
            tail([p(168, 216), p(186, 246), p(134, 238), p(92, 233)])
        default:
            let d: CGFloat = stance == .mouseNod ? 5 : 0
            tail([p(162, 220), p(214, 240), p(216 + wag * 0.4, 176), p(186 + wag, 158)])
            foot(p(120 - run, 231), 26, far: true); foot(p(94 + run, 231), 17, far: true)
            // Narrow shoulders, a round bottom
            var b = Path(); b.move(to: p(64, 200 + d))
            b.addCurve(to: p(102, 172 + d - breath), control1: p(64, 184 + d), control2: p(82, 178 + d - breath)); b.addCurve(to: p(140, 160 + d - breath), control1: p(114, 167 + d), control2: p(124, 160 + d - breath))
            b.addCurve(to: p(169, 202), control1: p(160, 160 + d - breath), control2: p(169, 180 + d)); b.addCurve(to: p(134, 232), control1: p(169, 222), control2: p(156, 232))
            b.addCurve(to: p(82, 225), control1: p(112, 232), control2: p(96, 230)); b.addCurve(to: p(64, 200 + d), control1: p(70, 220), control2: p(64, 212)); b.closeSubpath()
            dress(b, oval(p(72, 212), 36, 46, -14), 88, 38); badge(&c, p(110, 193))
            thigh(p(144, 208), 46, 44); foot(p(134 + run, 231), 32); arm(p(82, 206), p(76 - run, 231))
        }
    }

    // MARK: The hamster

    private func hamster(_ c: inout GraphicsContext) {
        let breath = wave(asleep ? 1.4 : 3.4, 1), run = act == .walk || running ? wave(act == .leap ? 26 : 16, 5) : 0
        func foot(_ at: P, _ w: CGFloat, _ deg: Double = 0, far: Bool = false) { tinyFoot(&c, at, w, deg, far: far) }
        /// A tiny arm, hardly longer than its paw.
        func arm(_ a: P, _ b: P) {
            foot(p(b.x - 3, b.y), 19)
            soft(&c, limb([a, mix(a, b, 0.5), p(b.x, b.y - 5)]) { t in 9 - 2.5 * t }, 5, joint: (a, mix(a, b, 0.6)))
        }
        // White, with an orange back like the side of its face
        func coatOf(_ b: Path, _ over: Path) {
            soft(&c, b, 14)
            c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 1.2)); l.clip(to: over); volume(&l, b, Color(hex: 0xFFCF8C), Color(hex: 0xFFA44E), Color(hex: 0xC46A1E), rim: 14) }
        }
        func thigh(_ at: P, _ w: CGFloat, _ h: CGFloat, _ deg: Double = 0) { soft(&c, oval(at, w, h, deg), 8, joint: (p(at.x + w * 0.4, at.y - h * 0.45), p(at.x - w * 0.42, at.y + h * 0.2))) }
        func stub(_ at: P) { volume(&c, oval(at, 17, 11, -20), feet.light, feet.base, feet.dark, rim: 3) }
        switch stance {
        case .hamStretch:
            let reach = wave(1.6, 3)
            stub(p(172, 188)); foot(p(126, 231), 28, far: true); foot(p(48 - reach, 231), 19, far: true)
            let b = limb([p(78, 208), p(110, 202), p(142, 194)]) { t in 23 + 9 * t }
            coatOf(b, oval(p(134, 172), 110, 58, -12)); cloth(&c, b, Path(CGRect(x: 88, y: 0, width: 38, height: 260)))
            thigh(p(148, 208), 44, 40); foot(p(142, 231), 32); arm(p(74, 216), p(36 - reach, 231))
        case .hamHop:
            stub(p(174, 176)); foot(p(134, 210), 28, 30, far: true); foot(p(74, 200), 19, -10, far: true)
            let b = oval(p(118, 172), 112, 76, 8)
            coatOf(b, oval(p(134, 148), 118, 58, 14)); cloth(&c, b, Path(CGRect(x: 92, y: 0, width: 42, height: 260)))
            thigh(p(148, 186), 46, 42, 20); foot(p(156, 211), 32, 34); arm(p(82, 186), p(58, 196))
        case .hamSleep:
            stub(p(172, 220))
            let b = oval(p(118, 203 - breath / 2), 112, 66 + breath)
            coatOf(b, oval(p(134, 178), 108, 54, 10)); cloth(&c, b, Path(CGRect(x: 90, y: 0, width: 42, height: 260)))
            thigh(p(148, 214), 42, 36); foot(p(138, 231), 30); foot(p(100, 231), 19)
        default:
            let d: CGFloat = stance == .hamNod ? 6 : 0
            stub(p(172, 214)); foot(p(122 - run, 231), 28, far: true); foot(p(92 + run, 231), 19, far: true)
            var b = Path(); b.move(to: p(58, 196 + d))
            b.addCurve(to: p(118, 150 + d - breath), control1: p(58, 168 + d), control2: p(84, 150 + d - breath)); b.addCurve(to: p(172, 200), control1: p(152, 150 + d - breath), control2: p(172, 172 + d))
            b.addCurve(to: p(118, 232), control1: p(172, 224), control2: p(150, 232)); b.addCurve(to: p(58, 196 + d), control1: p(80, 232), control2: p(58, 222)); b.closeSubpath()
            coatOf(b, oval(p(134, 164 + d), 122, 66, 12)); cloth(&c, b, Path(CGRect(x: 90, y: 0, width: 42, height: 260))); badge(&c, p(114, 184))
            thigh(p(146, 209), 46, 42); foot(p(138 + run, 231), 32); arm(p(82, 206), p(76 - run, 231))
        }
    }

    /// Its wheel, on its stand: the far side with the spokes, then the near rim over its feet.
    private func wheel(_ c: inout GraphicsContext, front: Bool) {
        let o = p(104, 151), big: CGFloat = 76
        let light = Color(hex: 0x8FE3F2), base = Color(hex: 0x2FAFD0), dark = Color(hex: 0x14607C)
        func ring(_ r: CGFloat, _ w: CGFloat) {
            c.stroke(oval(o, r * 2, r * 2), with: .color(dark), lineWidth: w + 1.6)
            c.stroke(oval(o, r * 2, r * 2), with: .linearGradient(Gradient(colors: [light, base]), startPoint: p(o.x - r, o.y - r), endPoint: p(o.x + r, o.y + r)), lineWidth: w)
            c.stroke(oval(o, r * 2 + w * 0.3, r * 2 + w * 0.3), with: .linearGradient(Gradient(colors: [.white.opacity(0.75), .clear]), startPoint: p(o.x - r, o.y - r), endPoint: p(o.x, o.y + r * 0.3)), lineWidth: w * 0.22)
        }
        if front {
            ring(big, 8)
            // Sweets all round the rim, turning with it
            let cs: [UInt32] = [0xFF6FA8, 0xFFD54A, 0xFFFFFF, 0x8BE36B]
            for i in 0..<16 { let a = spin + CGFloat(i) / 16 * 2 * .pi; c.fill(oval(p(o.x + cos(a) * big, o.y + sin(a) * big), 4.6, 4.6), with: .color(Color(hex: cs[i % 4]))) }
            return
        }
        // The stand
        for s in [-1, 1] as [CGFloat] {
            let leg = limb([o, p(o.x + s * 26, 196), p(o.x + s * 50, 231)], bend: 0) { _ in 4.5 }
            volume(&c, leg, Color(hex: 0xFFE07A), Color(hex: 0xF4B92E), Color(hex: 0xA36C08), rim: 3)
        }
        volume(&c, Path(roundedRect: CGRect(x: o.x - 66, y: 228, width: 132, height: 9), cornerRadius: 4.5), Color(hex: 0xFFE07A), Color(hex: 0xF4B92E), Color(hex: 0xA36C08), rim: 3)
        c.fill(oval(o, big * 2, big * 2), with: .color(Color(hex: 0xBFEFFA).opacity(0.22)))
        ring(big - 5, 4)
        for i in 0..<6 {
            let a = spin + CGFloat(i) / 6 * 2 * .pi
            var l = Path(); l.move(to: o); l.addLine(to: p(o.x + cos(a) * (big - 6), o.y + sin(a) * (big - 6)))
            c.stroke(l, with: .color(dark.opacity(0.8)), lineWidth: 4); c.stroke(l, with: .color(light), lineWidth: 2.6)
        }
        volume(&c, oval(o, 17, 17), Color(hex: 0xFF9CC4), Color(hex: 0xF0578F), Color(hex: 0x9A1F50), rim: 4)
    }

    /// How far the wheel has turned: the boards under its feet go backwards.
    private var spin: CGFloat { running ? -CGFloat(t * (act == .leap ? 7 : 3.6)) : 0.3 }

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
        "🐹": (11.3, 8, 12.5, 20, 0xFAF8F8, 0x33201A),
        "🐮": (12, -3, 12.5, 19, 0xAA693B, 0x2A150A),
        "🐵": (14.5, 5.5, 14, 21, 0xF1D9B4, 0x3A2412),
        "🐭": (7.4, 6.5, 11.5, 21, 0xEFE3EC, 0x33262C),
        "🐯": (12.7, 8, 11, 16, 0xF6BC12, 0x2A1A06),
    ]

    /// Its own eyes, closed: the emoji's are painted over with the fur around them.
    private func closedEyes(_ c: inout GraphicsContext, _ emoji: String) {
        guard var e = Self.eyes[emoji] else { return }
        if black { e.fur = 0x5A5768; e.lid = 0xE6E1F5 }
        if snow { e.fur = 0xEDEFF4; e.lid = 0x2A2C36 }
        for s in [-1, 1] as [CGFloat] {
            c.drawLayer { l in l.addFilter(.blur(radius: emoji == "🐼" ? 0.9 : 1.5)); l.fill(oval(p(s * e.x, e.y), e.w, e.h), with: .color(Color(hex: emoji == "🐶" && s > 0 ? 0xA86508 : emoji == "🐹" && s > 0 ? 0xFFA750 : e.fur))) }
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
    private var headGrow: CGFloat { species?.upright == true ? 1.24 : species?.heavy == true ? 1.1 : species?.small == true ? 1.1 : 1 }
    private var legsGlow: Color { .white }
    private var legs: (light: Color, base: Color, dark: Color, far: Color) {
        species?.legs.map { (Color(hex: $0[0]), Color(hex: $0[1]), Color(hex: $0[2]), Color(hex: $0[3])) } ?? coat
    }
    private var feet: (light: Color, base: Color, dark: Color) {
        species.map { (Color(hex: $0.feet[0]), Color(hex: $0.feet[1]), Color(hex: $0.feet[2])) } ?? (snow ? (Color(hex: 0xDDE4F0), Color(hex: 0xB4C0D4), Color(hex: 0x66748F)) : (Color(hex: 0x6B4A3E), Self.sock, Self.sockDark))
    }

    private var coat: (light: Color, base: Color, dark: Color, far: Color) {
        if let c = species?.coat { return (Color(hex: c[0]), Color(hex: c[1]), Color(hex: c[2]), Color(hex: c[3])) }
        return kind == .teddy ? (Color(hex: 0xDDA465), Color(hex: 0xC07E40), Color(hex: 0x7F4719), Color(hex: 0x9C5F2C))
            : snow ? (Color(hex: 0xFFFFFF), Color(hex: 0xEAEEF5), Color(hex: 0x8794AE), Color(hex: 0xBFC8D9))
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
            l.fill(limb(pts, from: 0.55, bend: 0.5) { r($0) + 2 }, with: .linearGradient(Gradient(colors: [feet.base, species == nil && !snow ? Self.sockDark : feet.base]), startPoint: pts[1], endPoint: pts[2]))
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
        c.drawLayer { l in l.clip(to: all); l.addFilter(.blur(radius: 1.6)); l.fill(limb(pts, from: 0.84) { _ in 22 * fat }, with: .color(Color(hex: species?.tailTip ?? (snow ? 0xFFFFFF : 0xFAEBD8)))) }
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
        if snow { return }   // white all over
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
        if species?.wolf == true { wolfHead(&c) } else if species?.corgi == true { corgiHead(&c) } else if let species {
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
            if species.cow {
                // The brown glasses of a Normande, and her freckles; then her eyes again, big and shiny
                c.drawLayer { l in
                    l.drawLayer { k in
                        k.clipToLayer { $0.draw(Text(verbatim: species.emoji).font(.system(size: species.head)), at: p(0, -2 + species.drop)) }
                        k.drawLayer { b in
                            b.addFilter(.blur(radius: 0.9))
                            for s in [-1, 1] as [CGFloat] { b.fill(oval(p(s * 14.5, -4), 21, 26, Double(s) * -10), with: .color(Color(hex: 0xB8703E))) }
                        }
                        for (x, y, w) in [(-3, -13, 2.6), (3.5, -17, 2.2), (0.5, -7, 2), (-5, -20, 2.4), (6, -9.5, 1.8), (-1.5, 1, 1.8), (8, -21, 2)] as [(CGFloat, CGFloat, CGFloat)] { k.fill(oval(p(x, y), w * 1.2, w), with: .color(Color(hex: 0xB8703E).opacity(0.85))) }
                    }
                }
                if !asleep {
                    for s in [-1, 1] as [CGFloat] {
                        let o = p(s * 12.5, -3)
                        c.fill(oval(o, 12, 16.5), with: .color(Color(hex: 0x1C100A)))
                        c.fill(oval(p(o.x, o.y + 4), 8, 6), with: .color(Color(hex: 0x6E4226).opacity(0.8)))
                        c.fill(oval(p(o.x - 1.8, o.y - 3.8), 5, 5.6), with: .color(.white)); c.fill(oval(p(o.x + 2.4, o.y + 3.8), 2.2, 2.2), with: .color(.white.opacity(0.9)))
                        // Long lashes
                        var a = Path()
                        for (dx, dy, ex, ey) in [(4.6, -5.4, 8.6, -8.4), (5.6, -2.6, 10.2, -4)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { a.move(to: p(o.x + s * dx, o.y + dy)); a.addLine(to: p(o.x + s * ex, o.y + ey)) }
                        c.stroke(a, with: .color(Color(hex: 0x1C100A)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    }
                }
            }
            if asleep, species.face { if Self.eyes[species.emoji] != nil { closedEyes(&c, species.emoji) } else { sleepMask(&c) } }
            if mouthful { catchInMouth(&c, species.snack) }
        } else if kind == .fox {
            c.drawLayer { l in
                if snow {
                    // Its own face, the orange turned to snow: the red it holds becomes the light, a touch blue in the shade
                    var m = ColorMatrix(); m.r1 = 1.04; m.r2 = 0; m.r3 = 0; m.r5 = 0; m.g1 = 1.02; m.g2 = 0; m.g3 = 0; m.g5 = 0.015; m.b1 = 0.96; m.b2 = 0; m.b3 = 0; m.b5 = 0.075
                    l.addFilter(.colorMatrix(m))
                }
                l.draw(Text(verbatim: "🦊").font(.system(size: 76)), at: p(0, -2))
            }
            if act == .curl { sleepMask(&c) } else if asleep { closedEyes(&c, "🦊") }
        } else if kind == .teddy { teddyHead(&c) } else { slothHead(&c) }
        c = outer
    }

    /// The fish at snack time; the panda's bamboo nearly always: only a stretch, a jump or its bed takes it away.
    private var mouthful: Bool {
        guard let snack = species?.snack else { return false }
        if snack.plant { return !trophy && [.heavy, .heavyEat, .heavyNod].contains(stance) }
        if snack == .bone { return !trophy && [.sit, .eat, .stand].contains(stance) }
        if snack == .stick { return !trophy && !bare && [.corgi, .corgiNod].contains(stance) }
        if snack == .daisy { return !trophy && [.cow, .cowNod].contains(stance) }
        if snack == .ham { return !trophy && [.wolf, .wolfNod].contains(stance) }
        if snack == .banana { return !trophy && [.monkey, .monkeyNod].contains(stance) }
        if snack == .cheese { return !trophy && [.mouse, .mouseNod].contains(stance) }
        if snack == .seed { return !trophy && [.ham, .hamNod].contains(stance) }
        if snack == .carrot { return !trophy && [.bun, .bunNod].contains(stance) }
        return [.fish, .ball, .yarn].contains(snack) && (act == .eat || act == .nod)
    }

    /// Its fish, held across its mouth: the lip closes over it, and it still wriggles a little.
    private func catchInMouth(_ c: inout GraphicsContext, _ snack: Species.Snack) {
        if snack == .yarn { return }   // drawn with its ball, on the boards
        if snack == .daisy { c.drawLayer { l in l.opacity = act == .prop ? Double(1 - ease) : 1; daisyInMouth(&l) }; return }
        if snack == .ham || snack == .stick { return }   // drawn with its head, under its muzzle
        if snack == .banana { c.drawLayer { l in l.opacity = act == .prop ? Double(1 - ease) : 1; bananaInMouth(&l) }; return }
        if snack == .cheese { c.drawLayer { l in l.opacity = act == .prop ? Double(1 - ease) : 1; cheeseInMouth(&l) }; return }
        if snack == .seed { c.drawLayer { l in l.opacity = act == .prop ? Double(1 - ease) : 1; seedInMouth(&l) }; return }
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

    /// The cow's daisy, chewed by the stem.
    private func daisyInMouth(_ c: inout GraphicsContext) {
        let chew = act == .eat ? ease : 0
        c.drawLayer { l in
            l.translateBy(x: 4, y: 24.5); l.rotate(by: .degrees(Double(wave(7, 7) * chew) + Double(wave(1.3, 2))))
            let stem = limb([p(3, 0), p(-16, 5), p(-31, 1)]) { _ in 1.7 }
            volume(&l, stem, Color(hex: 0x9ED45E), Color(hex: 0x5FA030), Color(hex: 0x2C5A12), rim: 1.4)
            volume(&l, oval(p(-15, 8.5), 13, 6, 28), Color(hex: 0x9ED45E), Color(hex: 0x5FA030), Color(hex: 0x2C5A12), rim: 1.8)
            let o = p(-33, -1)
            for i in 0..<10 { let a = Double(i) * 36, q = a * .pi / 180; volume(&l, oval(p(o.x + cos(q) * 8.6, o.y + sin(q) * 8.6), 11.5, 6.2, a), .white, Color(hex: 0xF4F4FA), Color(hex: 0x9C9CB8), rim: 1.5) }
            volume(&l, oval(o, 10, 10), Color(hex: 0xFFE568), Color(hex: 0xF6B820), Color(hex: 0xA86A08), rim: 2)
        }
        // Her muzzle closes over the stem
        c.drawLayer { l in
            l.clipToLayer { $0.addFilter(.blur(radius: 0.6)); $0.fill(oval(p(3, 17), 24, 14), with: .color(.black)) }
            l.draw(Text(verbatim: species?.emoji ?? "").font(.system(size: species?.head ?? 76)), at: p(0, -2 + (species?.drop ?? 0)))
        }
    }

    /// The wolf's ham, held across its mouth by the bone: the knob on one side, the meat on the other.
    private func hamInMouth(_ c: inout GraphicsContext) {
        let gnaw = act == .eat ? ease : 0
        c.drawLayer { l in
            l.translateBy(x: 0, y: 29); l.rotate(by: .degrees(-9 + Double(wave(5, 4) * gnaw) + Double(wave(1.3, 1.4))))
            let white = (Color(hex: 0xFFFEF8), Color(hex: 0xF5E8CE), Color(hex: 0xA88654))
            let bone = Path(roundedRect: CGRect(x: -14, y: -3.6, width: 38, height: 7.2), cornerRadius: 3).union(oval(p(25, -3.8), 10, 9.5)).union(oval(p(25, 3.8), 10, 9.5))
            volume(&l, bone, white.0, white.1, white.2, rim: 3); l.stroke(bone, with: .color(white.2.opacity(0.7)), lineWidth: 0.8)
            // Narrow by the bone, plump at the far end
            var m = Path(); m.move(to: p(4, -4)); m.addCurve(to: p(-22, -13), control1: p(-4, -6), control2: p(-10, -13)); m.addCurve(to: p(-39, 2), control1: p(-32, -13), control2: p(-39, -7))
            m.addCurve(to: p(-21, 15), control1: p(-39, 11), control2: p(-32, 16)); m.addCurve(to: p(4, 4), control1: p(-9, 14), control2: p(-4, 7)); m.addQuadCurve(to: p(4, -4), control: p(7, 0)); m.closeSubpath()
            volume(&l, m, Color(hex: 0xF0A06A), Color(hex: 0xC4622F), Color(hex: 0x6E2A10), rim: 5)
            // The cut, pink with its round of bone
            volume(&l, oval(p(-30, 1.5), 13, 20, -4), Color(hex: 0xFFC9BE), Color(hex: 0xEF8E86), Color(hex: 0xA8433F), rim: 2.5)
            l.fill(oval(p(-30, 1.5), 4.8, 6.2), with: .color(white.1)); l.stroke(oval(p(-30, 1.5), 4.8, 6.2), with: .color(white.2.opacity(0.7)), lineWidth: 0.7)
            l.drawLayer { k in k.addFilter(.blur(radius: 1)); k.fill(oval(p(-13, -6.5), 13, 3.6, -14), with: .color(.white.opacity(0.55))) }
        }
    }

    /// The wolf's own head, seen from the front: pricked ears, tufted cheeks, a pale mask and a soft muzzle.
    private func wolfHead(_ c: inout GraphicsContext) {
        let pale = (Color(hex: 0xFFFFFF), Color(hex: 0xE6E3DE), Color(hex: 0x8C8984))
        for s in [-1, 1] as [CGFloat] {
            var e = Path(); e.move(to: p(s * 9, -22)); e.addQuadCurve(to: p(s * 26, -47), control: p(s * 13, -40)); e.addQuadCurve(to: p(s * 33, -10), control: p(s * 35, -34)); e.closeSubpath()
            soft(&c, e, 5)
            var n = Path(); n.move(to: p(s * 15, -22)); n.addQuadCurve(to: p(s * 25.5, -39), control: p(s * 17.5, -34)); n.addQuadCurve(to: p(s * 29, -14), control: p(s * 30.5, -29)); n.closeSubpath()
            c.drawLayer { l in l.addFilter(.blur(radius: 1)); l.fill(n, with: .linearGradient(Gradient(colors: [Color(hex: 0xC99896), Color(hex: 0x8E6464)]), startPoint: p(0, -38), endPoint: p(0, -12))) }
        }
        // Round on top, three tufts on each cheek
        func face(_ k: CGFloat, _ dy: CGFloat) -> Path {
            var h = Path(); h.move(to: p(0, -31 * k + dy))
            let right: [(P, P, P)] = [(p(31, -4), p(18, -31), p(30, -20)), (p(41, 10), p(32, 3), p(36, 7)), (p(34, 15), p(39, 13), p(37, 14)), (p(36, 24), p(35, 18), p(36, 21)), (p(25, 25), p(32, 25), p(28, 25)), (p(0, 37), p(20, 33), p(10, 37))]
            for (to, a, b) in right { h.addCurve(to: p(to.x * k, to.y * k + dy), control1: p(a.x * k, a.y * k + dy), control2: p(b.x * k, b.y * k + dy)) }
            var from = p(0, 37)
            for i in stride(from: 5, through: 0, by: -1) {
                let (_, a, b) = right[i], to = i == 0 ? p(0, -31) : right[i - 1].0
                h.addCurve(to: p(-to.x * k, to.y * k + dy), control1: p(-b.x * k, b.y * k + dy), control2: p(-a.x * k, a.y * k + dy)); from = to
            }
            _ = from; h.closeSubpath(); return h
        }
        let whole = face(1, 0)
        soft(&c, whole, 8)
        c.drawLayer { l in
            l.clip(to: whole); l.addFilter(.blur(radius: 1.8))
            // The pale mask: cheeks, chin and two brows; a darker stripe down its forehead
            for s in [-1, 1] as [CGFloat] {
                l.fill(oval(p(s * 19, 19), 32, 23, Double(s) * -18), with: .color(pale.1))
                l.fill(oval(p(s * 12.5, -12), 12, 7, Double(s) * 14), with: .color(pale.1.opacity(0.9)))
            }
            l.fill(oval(p(0, 30), 34, 20), with: .color(pale.1))
            var f = Path(); f.move(to: p(-7, -34)); f.addQuadCurve(to: p(0, 6), control: p(-5, -10)); f.addQuadCurve(to: p(7, -34), control: p(5, -10)); f.closeSubpath()
            l.fill(f, with: .color(coat.dark.opacity(0.6)))
        }
        for s in [-1, 1] as [CGFloat] {
            let o = p(s * 13.5, 1.5)
            if asleep {
                var a = Path(); a.move(to: p(o.x - 6, o.y)); a.addQuadCurve(to: p(o.x + 6, o.y), control: p(o.x, o.y + 7))
                c.stroke(a, with: .color(Color(hex: 0x1D1C1E)), style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
            } else {
                c.fill(oval(o, 13.4, 15.4), with: .color(Color(hex: 0x1D1712)))
                c.fill(oval(p(o.x, o.y + 3.2), 9.6, 7.4), with: .color(Color(hex: 0xB4722E).opacity(0.85))); c.fill(oval(p(o.x, o.y + 0.6), 7.4, 8.4), with: .color(Color(hex: 0x120D0A)))
                c.fill(oval(p(o.x - 2.4, o.y - 3.4), 5.2, 5.6), with: .color(.white)); c.fill(oval(p(o.x + 2.8, o.y + 3.6), 2.4, 2.4), with: .color(.white.opacity(0.9)))
            }
            c.drawLayer { l in l.addFilter(.blur(radius: 2)); l.fill(oval(p(s * 23, 14), 9, 5.5), with: .color(Color(hex: 0xFF9C94).opacity(0.5))) }
        }
        // Its smile, or its ham
        if mouthful { c.drawLayer { l in l.opacity = act == .prop ? Double(1 - ease) : 1; hamInMouth(&l) } }
        volume(&c, oval(p(-6, 20), 17, 14.5), pale.0, pale.1, pale.2, rim: 2.6); volume(&c, oval(p(6, 20), 17, 14.5), pale.0, pale.1, pale.2, rim: 2.6)
        c.drawLayer { l in l.addFilter(.blur(radius: 1.2)); l.fill(oval(p(0, 16), 13, 13), with: .color(pale.0)) }
        var m = Path(); m.move(to: p(0, 17)); m.addLine(to: p(0, 22)); m.move(to: p(-7, 23.5)); m.addQuadCurve(to: p(0, 22), control: p(-3, 27.4)); m.addQuadCurve(to: p(7, 23.5), control: p(3, 27.4))
        c.stroke(m, with: .color(Color(hex: 0x3A3839)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
        var n = Path(); n.move(to: p(-6.8, 11.6)); n.addQuadCurve(to: p(6.8, 11.6), control: p(0, 7.4)); n.addQuadCurve(to: p(0, 18.4), control: p(6.4, 17)); n.addQuadCurve(to: p(-6.8, 11.6), control: p(-6.4, 17))
        volume(&c, n, Color(hex: 0x5B595C), Color(hex: 0x2A292B), Color(hex: 0x0E0D0F), rim: 1.8)
        c.fill(oval(p(-1.8, 11.4), 4.4, 2), with: .color(.white.opacity(0.6)))
    }

    /// The monkey's banana, held crossways like a big yellow smile.
    private func bananaInMouth(_ c: inout GraphicsContext) {
        let nibble = act == .eat ? ease : 0
        c.drawLayer { l in
            l.translateBy(x: -3, y: 26 + wave(12, 0.8) * nibble); l.rotate(by: .degrees(-15 + Double(wave(12, 2) * nibble))); l.scaleBy(x: 0.86, y: 0.86)
            var b = Path(); b.move(to: p(-28, -8))
            b.addCurve(to: p(27, -9), control1: p(-15, 1), control2: p(14, 1)); b.addLine(to: p(31, -5.5))
            b.addCurve(to: p(-29, -3.5), control1: p(18, 16), control2: p(-16, 17)); b.closeSubpath()
            let edge = Color(hex: 0xA8720C)
            l.stroke(b, with: .color(edge), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
            l.fill(b, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF08A), Color(hex: 0xFFD83A), Color(hex: 0xF0AE1E)]), startPoint: p(0, -4), endPoint: p(0, 11)))
            l.drawLayer { k in
                k.clip(to: b)
                // The ridge along it, the stalk and the tip
                var ridge = Path(); ridge.move(to: p(-28, -5)); ridge.addCurve(to: p(29, -6.5), control1: p(-14, 9), control2: p(15, 9))
                k.stroke(ridge, with: .color(Color(hex: 0xC98A10).opacity(0.65)), lineWidth: 1.3)
                k.fill(oval(p(-29.5, -6), 7, 9), with: .color(Color(hex: 0x6B4517)))
                k.fill(oval(p(30.5, -8), 8, 9), with: .color(Color(hex: 0x8A9A2C)))
            }
            volume(&l, limb([p(28, -7.5), p(31, -10), p(32.5, -14)], bend: 0) { _ in 2.3 }, Color(hex: 0xC6CC58), Color(hex: 0x98A032), Color(hex: 0x5E5A14), rim: 1.5)
        }
        // Its lip closes over the top
        c.drawLayer { l in
            l.clipToLayer { $0.addFilter(.blur(radius: 0.6)); $0.fill(oval(p(0, 17.5), 17, 9), with: .color(.black)) }
            l.draw(Text(verbatim: species?.emoji ?? "").font(.system(size: species?.head ?? 76)), at: p(0, -2 + (species?.drop ?? 0)))
        }
    }

    /// The mouse's cheese, a wedge full of holes, almost too big for it.
    private func cheeseInMouth(_ c: inout GraphicsContext) {
        let nibble = act == .eat ? ease : 0
        c.drawLayer { l in
            l.translateBy(x: 0, y: 33.5 + wave(17, 0.8) * nibble); l.rotate(by: .degrees(-5 + Double(wave(17, 1.4) * nibble)))
            var top = Path(); top.addLines([p(-21, -1), p(9, -11.5), p(21, -4)]); top.closeSubpath()
            var side = Path(); side.addLines([p(-21, -1), p(21, -4), p(21, 11), p(-21, 10)]); side.closeSubpath()
            let round = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round), whole = top.union(side)
            l.stroke(whole, with: .color(Color(hex: 0xA8680A)), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
            l.fill(top, with: .color(Color(hex: 0xFFF0A0))); l.stroke(top, with: .color(Color(hex: 0xFFF0A0)), style: round)
            let gold = GraphicsContext.Shading.linearGradient(Gradient(colors: [Color(hex: 0xFFDB55), Color(hex: 0xF7B428)]), startPoint: p(0, -4), endPoint: p(0, 12))
            l.fill(side, with: gold); l.stroke(side, with: gold, style: round)
            for (x, y, w, h) in [(-11, 5.5, 6, 5.4), (1, 2, 7.6, 6.6), (11, 7.4, 6.6, 5.8), (15.5, -0.6, 4, 3.4), (-3.5, 9.8, 3.6, 2.8)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                l.fill(oval(p(x, y), w, h), with: .color(Color(hex: 0xC47E10))); l.fill(oval(p(x + 0.5, y + 0.8), w * 0.78, h * 0.72), with: .color(Color(hex: 0xE89E1C)))
            }
        }
        // Its muzzle closes over the top
        c.drawLayer { l in
            l.clipToLayer { $0.addFilter(.blur(radius: 0.6)); $0.fill(oval(p(0, 21.5), 20, 9), with: .color(.black)) }
            l.draw(Text(verbatim: species?.emoji ?? "").font(.system(size: species?.head ?? 76)), at: p(0, -2 + (species?.drop ?? 0)))
        }
    }

    /// The hamster's sunflower seed, between its teeth: it turns it over and over.
    private func seedInMouth(_ c: inout GraphicsContext) {
        let nibble = act == .eat ? ease : 0
        c.drawLayer { l in
            l.translateBy(x: 1, y: 32 + wave(15, 0.8) * nibble); l.rotate(by: .degrees(-14 + Double(wave(5, 9) * nibble)))
            var b = Path(); b.move(to: p(-18, 0)); b.addCurve(to: p(15, 0), control1: p(-8, -9.5), control2: p(15, -12)); b.addCurve(to: p(-18, 0), control1: p(15, 12), control2: p(-8, 9.5)); b.closeSubpath()
            volume(&l, b, Color(hex: 0x6A6470), Color(hex: 0x3C3742), Color(hex: 0x16131A), rim: 4)
            l.drawLayer { k in
                k.clip(to: b)
                for h in [-4.6, 0.4, 5.2] as [CGFloat] { var g = Path(); g.move(to: p(-17, h * 0.12)); g.addQuadCurve(to: p(15, h * 0.7), control: p(0, h * 1.5)); k.stroke(g, with: .color(Color(hex: 0xE9DFCF)), style: StrokeStyle(lineWidth: 1.15, lineCap: .round)) }
            }
        }
        // Its muzzle closes over the top
        c.drawLayer { l in
            l.clipToLayer { $0.addFilter(.blur(radius: 0.6)); $0.fill(oval(p(0, 20), 26, 14), with: .color(.black)) }
            l.draw(Text(verbatim: species?.emoji ?? "").font(.system(size: species?.head ?? 76)), at: p(0, -2 + (species?.drop ?? 0)))
        }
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
            let q = wheeled(p(100 + (x - 100) * grow, 236 + (down + lift - 236) * grow + jump))
            return p(q.x * k, q.y * k)
        }
        if let o = hat, o.spot == .eyes || (o.spot == .head && (!(crown || royal) || o == .flower || o == .bow)) {
            OutfitPiece(outfit: o, s: (o.spot == .eyes ? (fox ? 62 : kind == .teddy ? 80 : 78) : 70) * 1.12 * grow * k * headGrow * (inWheel ? 0.7 : 1))
                .rotationEffect(.degrees(head.tilt))
                .position(spot(o.spot == .eyes ? (["🐼", "🐨", "🐻"].contains(species?.emoji ?? "") ? 9 : species?.emoji == "🦁" ? -6.5 : species?.emoji == "🐶" ? 6.5 : species?.emoji == "🐱" ? 7.5 : species?.emoji == "🐰" ? 4.5 : species?.emoji == "🐹" ? 8 : species?.emoji == "🐭" ? 6 : species?.wolf == true || species?.corgi == true ? 1.5 : species?.cow == true ? -4 : fox ? 3.4 : 1) : -28))
        }
        if crown, !asleep {
            Text(verbatim: "👑").font(.system(size: 34 * grow * k * headGrow)).fixedSize().rotationEffect(.degrees(head.tilt - 8)).position(spot(-44))
        }
    }
}
