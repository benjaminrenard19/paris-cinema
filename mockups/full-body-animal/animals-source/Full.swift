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
    /// How high it reaches on the stage, hat included, for a figure 1 wide: the words go above it.
    var reach: CGFloat {
        if case .beast(let s) = self, let tall = Self.tall[s.emoji] { return tall }
        return sitsUp ? 0.82 : 0.75
    }
    private static let tall: [String: CGFloat] = ["🐴": 1.01, "🦄": 1.04, "🫎": 0.97, "🦌": 1.05, "🫏": 1, "🦓": 1, "🦙": 1.04, "🐪": 1, "🦒": 1.2, "🦩": 1.04, "🦕": 1.08,
                                                   "🪿": 1, "🐓": 0.89, "🦃": 0.87, "🐔": 0.82, "🦆": 0.82]

    var emoji: String? { if case .beast(let s) = self { return s.emoji }; return nil }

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
    /// The build of an animal on four legs: how high its back is and how low its belly, its legs, its neck and where its head is.
    struct Build: Equatable {
        var top: CGFloat = 152, low: CGFloat = 212
        var leg: CGFloat = 13
        var hoof = true
        /// How wide its feet are, next to its legs.
        var sole: CGFloat = 1.7
        /// The head in the resting pose, and its size.
        var head = CGPoint(x: 70, y: 120)
        var grow: CGFloat = 1
        var neck: CGFloat = 16
        /// How much the back rises over the shoulders, and the belly behind.
        var hump: CGFloat = 0, tuck: CGFloat = 0
        /// A rounded back.
        var arch: CGFloat = 0
        /// The colour of the lower legs, when it changes.
        var sock: UInt32? = nil
        var tail = Tail.none
        enum Tail { case none, flow, tuft, puff, ring, brush, thin, cat, plume, paddle, pompon, taper }
        var hair: [UInt32] = [0x7A5B47, 0x4F3426, 0x2A1810]
        var hide = Hide.plain
        enum Hide { case plain, bristles, stripes, rosettes, tiles, wool, shaggy, skunk, plates, quills, pompons, spikes, scutes, shell, bands, silver }
        /// Those with fins, tentacles, a shell or six legs, each drawn its own way; `low` is where the body rests when asleep.
        var odd = false, float = false
        /// On two legs, with wings and a beak.
        var bird: Bird? = nil
        struct Bird: Equatable {
            var at = CGPoint(x: 128, y: 178), size = CGSize(width: 84, height: 64), tilt: Double = -8
            /// Seen from the front, like the penguin.
            var upright = false
            var wing: [UInt32] = [0xFFFFFF, 0xE8E6E2, 0x9A968E]
            var foot: [UInt32] = [0xF7B24A, 0xE08A1E, 0x8A4A08]
            var shank: CGFloat = 4.4, web = false
            var tail = Tail.short, plume: [UInt32] = [0xFFFFFF, 0xE8E6E2, 0x9A968E]
            enum Tail { case none, short, sickle, fan, peacock, long, flame, squirrel, thick }
            /// Arms and round feet, for those who stand up without being birds.
            var arms = false
            /// The colour of its breast, when it is not its belly's.
            var breast: UInt32? = nil
        }
        /// What it holds in its mouth: an emoji, its size and how far down.
        var treat = "🍎"
        /// How far down its eyes are, for the glasses.
        var specs: CGFloat = -5
        /// What hangs below its face, off the floor when it lies down.
        var chin: CGFloat = 0
        /// A camel's hump.
        var dome: CGFloat = 0
        var bite: CGFloat = 26, biteAt = CGPoint(x: 0, y: 36)
    }
    enum Marks { case none, stripes, patches, vest }
    /// What it eats at the cinema.
    enum Snack {
        case popcorn, honey, fish, bone, ball, yarn, carrot, seed, cheese, banana, ham, daisy, stick, corn, bamboo, eucalyptus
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
    var quad: Build? = nil
    /// The black cat, all year round.
    var black = false
    /// A pig: a round, low barrel on four short trotters, and a corkscrew tail.
    var pig = false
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
            "🐺": Species(coat: [0xB5B4B2, 0x868685, 0x343536, 0x5C5D5E], belly: 0xD6D3CE, feet: [0xD2D0CD, 0xA6A5A3, 0x4C4C4D], tail: .none, snack: .ham, wolf: true),
            "🐗": Species(coat: [0xA0826C, 0x745946, 0x35261B, 0x54402F], belly: nil, feet: [0x5A4A40, 0x352A24, 0x17110E], tail: .none, quad: Build(top: 158, low: 212, leg: 12, head: CGPoint(x: 68, y: 166), neck: 25, hump: 12, tuck: 5, tail: .tuft, hair: [0x6E5442, 0x41301F, 0x1F150C], hide: .bristles, treat: "🌰", bite: 27, biteAt: CGPoint(x: 0, y: 33))),
            "🐮": Species(coat: [0xFCF9EF, 0xF0EBDF, 0x9A9284, 0xCFC8BA], belly: nil, feet: [0x7A6A60, 0x4A3D37, 0x241B17], tail: .none, mark: 0x8A4A26, snack: .daisy, cow: true),
            "🐷": Species(coat: [0xFEDDD1, 0xF6C2B4, 0xB06F60, 0xE0A596], belly: nil, feet: [0xB9796A, 0x8F5648, 0x55291F], tail: .none, snack: .corn, pig: true),
            "🦌": Species(coat: [0xD9A468, 0xB57A3E, 0x5E3917, 0x8E5D2D], belly: 0xF6E6CF, feet: [0x5A4338, 0x35241C, 0x170E0A], tail: .none, quad: Build(top: 130, low: 173, leg: 11, head: CGPoint(x: 68, y: 96), neck: 13, tuck: 8, tail: .puff, hair: [0xFFFFFF, 0xF3E9DC, 0xB49E84], treat: "🍀", specs: -2, bite: 24, biteAt: CGPoint(x: 1, y: 40))),
            "🫏": Species(coat: [0xB9BCC2, 0x92969E, 0x4A4D55, 0x73777F], belly: 0xE9E6E0, feet: [0x5F6068, 0x3A3B42, 0x18181C], tail: .none, quad: Build(top: 134, low: 182, leg: 12.5, head: CGPoint(x: 68, y: 106), neck: 16, tuck: 4, tail: .tuft, hair: [0x5E5F68, 0x37383F, 0x18191D], treat: "🥕", bite: 34, biteAt: CGPoint(x: 5, y: 45))),
            "🦓": Species(coat: [0xFFFFFF, 0xEEEEF0, 0x8C8D95, 0xCFCFD6], belly: nil, feet: [0x4A4A50, 0x2A2A2F, 0x0E0E11], tail: .none, quad: Build(top: 127, low: 176, leg: 12.5, head: CGPoint(x: 68, y: 94), neck: 16, tuck: 5, tail: .tuft, hair: [0x4A4A50, 0x232327, 0x0C0C0E], hide: .stripes, treat: "🌱", bite: 28, biteAt: CGPoint(x: 0, y: 49))),
            "🐐": Species(coat: [0xE3CBA6, 0xC3A378, 0x6E5535, 0x9C7F58], belly: 0xF7EEDF, feet: [0x5A4A3A, 0x352B20, 0x17120C], tail: .none, quad: Build(top: 158, low: 207, leg: 10.5, head: CGPoint(x: 68, y: 140), neck: 14, tuck: 4, tail: .puff, hair: [0xE3CBA6, 0xB08E60, 0x6E5535], treat: "🌼", chin: 11, bite: 24, biteAt: CGPoint(x: 7, y: 30))),
            "🐑": Species(coat: [0xFFFFFF, 0xF1EEE8, 0xB3ABA0, 0xD8D2C8], legs: [0xF0DCC6, 0xD9BFA4, 0x8A6E54, 0xBBA084], belly: nil, feet: [0x6A5A4C, 0x40352C, 0x1C1611], tail: .none, quad: Build(top: 156, low: 212, leg: 10.5, head: CGPoint(x: 68, y: 156), neck: 14, tail: .puff, hair: [0xFFFFFF, 0xF1EEE8, 0xB3ABA0], hide: .wool, treat: "🌸", specs: 1, bite: 22, biteAt: CGPoint(x: 6, y: 30))),
            "🦙": Species(coat: [0xFFF7E3, 0xEBDCBC, 0x9C8660, 0xCBB88F], belly: nil, feet: [0x7A6A54, 0x4C4032, 0x211A12], tail: .none, quad: Build(top: 140, low: 186, leg: 12, head: CGPoint(x: 72, y: 86), grow: 0.86, neck: 15, tail: .puff, hair: [0xFFF7E3, 0xEBDCBC, 0x9C8660], hide: .wool, treat: "🌺", specs: -3, bite: 28, biteAt: CGPoint(x: 5, y: 37))),
            "🐪": Species(coat: [0xE2AE74, 0xC0874C, 0x6B4320, 0x9A6A38], belly: nil, feet: [0x9A6A40, 0x6B4526, 0x35200F], tail: .none, quad: Build(top: 136, low: 179, leg: 12, hoof: false, head: CGPoint(x: 68, y: 94), grow: 0.92, neck: 14, tuck: 7, tail: .tuft, hair: [0x9A6A38, 0x6B4320, 0x35200F], treat: "🌵", specs: -5, dome: 30, bite: 29, biteAt: CGPoint(x: 0, y: 47))),
            "🦒": Species(coat: [0xFFE09A, 0xF2BE5C, 0x9A6518, 0xCF973C], belly: nil, feet: [0x6B4A2E, 0x432C18, 0x1D1208], tail: .none, quad: Build(top: 138, low: 176, leg: 11, head: CGPoint(x: 72, y: 54), grow: 0.8, neck: 12, tuck: 6, sock: 0xFFF1D0, tail: .tuft, hair: [0x9A5A2A, 0x6B3818, 0x321808], hide: .tiles, treat: "🌿", specs: -3, bite: 36, biteAt: CGPoint(x: 2, y: 42))),
            "🐆": Species(coat: [0xFFD98A, 0xF0B04A, 0x8E5A14, 0xCB8E34], belly: 0xFFF6E2, feet: [0xFFF3DA, 0xEBCF9C, 0x9A7238], tail: .none, quad: Build(top: 162, low: 210, leg: 13, hoof: false, head: CGPoint(x: 69, y: 156), neck: 16, tuck: 6, tail: .cat, hair: [0x4A3A2A, 0x2A1E14, 0x100A06], hide: .rosettes, treat: "🍖", specs: 0, bite: 32, biteAt: CGPoint(x: 2, y: 34))),
            "🦝": Species(coat: [0xB4ADA0, 0x8B8376, 0x3E3A33, 0x676055], legs: [0x6B6459, 0x4A453D, 0x201D19, 0x3A362F], belly: 0xCFC7B8, feet: [0x5A544B, 0x37332D, 0x171512], tail: .none, quad: Build(top: 163, low: 213, leg: 12, hoof: false, head: CGPoint(x: 69, y: 158), neck: 16, arch: 16, tail: .ring, hair: [0xD5CDBD, 0xB0A797, 0x55504A], treat: "🍿", specs: 0, bite: 25, biteAt: CGPoint(x: -9, y: 39))),
            "🦡": Species(coat: [0xABA69C, 0x837E74, 0x3D3A34, 0x615D55], legs: [0x4A4742, 0x2B2926, 0x100F0D, 0x1E1C1A], belly: 0x2B2926, feet: [0x4A4742, 0x2B2926, 0x100F0D], tail: .none, quad: Build(top: 168, low: 216, leg: 13, hoof: false, head: CGPoint(x: 69, y: 166), neck: 16, arch: 9, tail: .puff, hair: [0xABA69C, 0x837E74, 0x3D3A34], treat: "🫐", specs: -1, bite: 25, biteAt: CGPoint(x: 0, y: 36))),
            "🦨": Species(coat: [0x55534D, 0x34332E, 0x12110F, 0x24231F], belly: nil, feet: [0x55534D, 0x2E2D29, 0x100F0D], tail: .none, quad: Build(top: 170, low: 214, leg: 11.5, hoof: false, head: CGPoint(x: 69, y: 164), neck: 15, arch: 12, tail: .plume, hair: [0xFFFDF6, 0xEDE5D9, 0x9E9587], hide: .skunk, treat: "🍓", specs: 0, bite: 24, biteAt: CGPoint(x: 0, y: 37))),
            "🦫": Species(coat: [0xC0986C, 0x9A7250, 0x48301F, 0x745239], belly: 0xCBA67A, feet: [0x6B5A50, 0x43362F, 0x1D1613], tail: .none, quad: Build(top: 164, low: 219, leg: 12, hoof: false, head: CGPoint(x: 69, y: 162), neck: 18, arch: 16, tail: .paddle, hair: [0x7E7068, 0x54483F, 0x241D19], treat: "🪵", specs: -2, bite: 30, biteAt: CGPoint(x: 0, y: 37))),
            "🦔": Species(coat: [0xFFF4E0, 0xF5DDB9, 0xB08A5E, 0xD3B187], belly: nil, feet: [0xFFC9B8, 0xEE9F8C, 0xA4604F], tail: .none, quad: Build(top: 168, low: 226, leg: 9, hoof: false, sole: 1.9, head: CGPoint(x: 72, y: 184), neck: 15, arch: 38, hair: [0xA9764A, 0x6B4122, 0x4A2A14], hide: .quills, treat: "🍄", specs: 5, bite: 24, biteAt: CGPoint(x: 0, y: 29))),
            "🐘": Species(coat: [0xC2C6C2, 0x979B97, 0x4B4D4B, 0x6F726F], belly: nil, feet: [0xAEB2AE, 0x7F827F, 0x3E403E], tail: .none, quad: Build(top: 132, low: 204, leg: 21, hoof: false, sole: 1.2, head: CGPoint(x: 70, y: 136), grow: 1.06, neck: 22, hump: 2, tail: .tuft, hair: [0x5F615F, 0x3D3E3D, 0x1B1C1B], treat: "🥜", specs: -6, chin: 9, bite: 24, biteAt: CGPoint(x: 13, y: 50))),
            "🦣": Species(coat: [0xBE9470, 0x966D4C, 0x3E2817, 0x6B4A31], belly: nil, feet: [0x8A674A, 0x5C4029, 0x2A1A0E], tail: .none, quad: Build(top: 132, low: 204, leg: 21, hoof: false, sole: 1.2, head: CGPoint(x: 70, y: 134), grow: 1.04, neck: 22, hump: 10, tuck: -2, tail: .tuft, hair: [0x8A6344, 0x5C3E27, 0x2A1A0E], hide: .shaggy, treat: "🌻", specs: -4, chin: 11, bite: 26, biteAt: CGPoint(x: 14, y: 50))),
            "🦏": Species(coat: [0xB9B3AD, 0x8E8883, 0x3F3B38, 0x64605C], belly: nil, feet: [0x8E8883, 0x5E5955, 0x2B2826], tail: .none, quad: Build(top: 148, low: 207, leg: 19, hoof: false, sole: 1.25, head: CGPoint(x: 68, y: 156), neck: 24, hump: 5, tail: .tuft, hair: [0x5E5955, 0x3A3634, 0x191716], hide: .plates, treat: "🍃", specs: -9, bite: 27, biteAt: CGPoint(x: 1, y: 38))),
            "🦛": Species(coat: [0xBDBFBE, 0x989A9A, 0x524C4D, 0x757171], belly: 0xB98F8C, feet: [0x989494, 0x6B6565, 0x302B2B], tail: .none, quad: Build(top: 150, low: 217, leg: 18, hoof: false, sole: 1.25, head: CGPoint(x: 70, y: 164), neck: 24, tuck: -2, tail: .puff, hair: [0xBDBFBE, 0x989A9A, 0x524C4D], treat: "🍉", specs: -10, bite: 31, biteAt: CGPoint(x: 0, y: 39))),
            "🐩": Species(coat: [0xFFFFFF, 0xECECEF, 0x8E8F98, 0xC9CAD1], belly: nil, feet: [0xE2E3E8, 0xB9BAC2, 0x6A6B75], tail: .none, quad: Build(top: 158, low: 202, leg: 9.5, hoof: false, sole: 1.7, head: CGPoint(x: 68, y: 130), neck: 14, tuck: 7, tail: .pompon, hair: [0xFFFFFF, 0xECECEF, 0x9A9BA5], hide: .pompons, treat: "🥐", specs: 0, bite: 30, biteAt: CGPoint(x: 0, y: 31))),
            "🐓": Species(coat: [0xFFFFFF, 0xF3F1EC, 0x9C978C, 0xD6D1C7], belly: nil, feet: [0xFFFFFF, 0xE9E6DF, 0x9C978C], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 90, y: 124), grow: 0.86, neck: 12, bird: .init(at: CGPoint(x: 126, y: 180), size: CGSize(width: 86, height: 62), tilt: -10, wing: [0xFFFFFF, 0xE9E6DF, 0x9C978C], tail: .sickle), treat: "🌾", specs: -4, bite: 25, biteAt: CGPoint(x: 0, y: 32))),
            "🐔": Species(coat: [0xFFFDF5, 0xF1E9DA, 0xA0937A, 0xD8CDB8], belly: nil, feet: [0xFFFDF5, 0xE6DBC6, 0xA0937A], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 92, y: 140), grow: 0.95, neck: 16, bird: .init(at: CGPoint(x: 126, y: 184), size: CGSize(width: 96, height: 76), tilt: -8, wing: [0xFFFDF5, 0xE6DBC6, 0xA0937A], plume: [0xFFFDF5, 0xE6DBC6, 0xA0937A]), treat: "🌽", specs: -4, bite: 30, biteAt: CGPoint(x: 0, y: 32))),
            "🦃": Species(coat: [0x8E5546, 0x64352B, 0x2A110C, 0x47241C], belly: nil, feet: [0x7A4538, 0x4E281F, 0x22100B], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 88, y: 128), grow: 0.82, neck: 11, bird: .init(at: CGPoint(x: 126, y: 178), size: CGSize(width: 92, height: 76), tilt: -8, wing: [0x7A4538, 0x4E281F, 0x22100B], foot: [0xE0A27A, 0xB8744C, 0x6B3A20], tail: .fan, plume: [0x8E5546, 0x5C3026, 0x2A110C]), treat: "🌰", specs: -4, bite: 25, biteAt: CGPoint(x: 0, y: 32))),
            "🦆": Species(coat: [0xE4DEDD, 0xBFB8B7, 0x6C6564, 0x958E8D], belly: nil, feet: [0xD2C8C2, 0xA39892, 0x5A504B], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 88, y: 142), grow: 0.86, neck: 13, bird: .init(at: CGPoint(x: 128, y: 188), size: CGSize(width: 98, height: 58), tilt: -4, wing: [0xD2C8C2, 0xA39892, 0x5A504B], web: true, plume: [0x5A5250, 0x2F2A29, 0x141110], breast: 0x7A3E2C), treat: "🍞", specs: -4, bite: 26, biteAt: CGPoint(x: 0, y: 32))),
            "🪿": Species(coat: [0xFFFFFF, 0xF3F1EC, 0x9C978C, 0xD6D1C7], belly: nil, feet: [0xFFFFFF, 0xE9E6DF, 0x9C978C], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 86, y: 104), grow: 0.82, neck: 11, bird: .init(at: CGPoint(x: 128, y: 184), size: CGSize(width: 96, height: 62), tilt: -6, wing: [0xFFFFFF, 0xE9E6DF, 0x9C978C], web: true), treat: "🥖", specs: -4, bite: 36, biteAt: CGPoint(x: 0, y: 36))),
            "🐧": Species(coat: [0x5A5B60, 0x2B2C30, 0x0B0B0D, 0x1C1D20], belly: 0xFFFFFF, feet: [0x5A5B60, 0x2B2C30, 0x0B0B0D], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 112, y: 122), grow: 1.0, neck: 18, bird: .init(at: CGPoint(x: 112, y: 184), size: CGSize(width: 78, height: 92), tilt: 0, upright: true, wing: [0x5A5B60, 0x2B2C30, 0x0B0B0D], web: true, tail: .none), treat: "🐟", specs: -4, bite: 28, biteAt: CGPoint(x: 0, y: 32))),
            "🦉": Species(coat: [0xB08860, 0x86603F, 0x3C2413, 0x634428], belly: 0xE6D3B6, feet: [0x94704C, 0x6B4A2C, 0x2E1B0C], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 112, y: 120), grow: 1.06, neck: 18, bird: .init(at: CGPoint(x: 112, y: 180), size: CGSize(width: 74, height: 92), tilt: 0, upright: true, wing: [0x94704C, 0x6B4A2C, 0x2E1B0C], foot: [0xE6C27E, 0xC29448, 0x6B4A18], tail: .none), treat: "✉️", specs: -4, bite: 27, biteAt: CGPoint(x: 0, y: 32))),
            "🐣": Species(coat: [0xFFE36A, 0xFFC928, 0xB07A00, 0xE8AE10], belly: nil, feet: [0xFFDC50, 0xF5B818, 0xB07A00], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 112, y: 140), grow: 0.98, neck: 18, bird: .init(at: CGPoint(x: 112, y: 186), size: CGSize(width: 78, height: 76), tilt: 0, upright: true, wing: [0xFFDC50, 0xF5B818, 0xB07A00], tail: .none), treat: "🌾", specs: -4, bite: 26, biteAt: CGPoint(x: 0, y: 32))),
            "🐥": Species(coat: [0xFFE36A, 0xFFC928, 0xB07A00, 0xE8AE10], belly: nil, feet: [0xFFDC50, 0xF5B818, 0xB07A00], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 112, y: 140), grow: 0.98, neck: 18, bird: .init(at: CGPoint(x: 112, y: 188), size: CGSize(width: 74, height: 68), tilt: 0, upright: true, wing: [0xFFDC50, 0xF5B818, 0xB07A00], tail: .none), treat: "🍓", specs: -4, bite: 23, biteAt: CGPoint(x: 0, y: 32))),
            "🦜": Species(coat: [0xB4E04E, 0x7DBE28, 0x35620A, 0x5A9216], belly: 0xC8E86A, feet: [0x8CCB38, 0x4F9A1C, 0x24560A], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 94, y: 132), grow: 0.92, neck: 17, bird: .init(at: CGPoint(x: 122, y: 178), size: CGSize(width: 84, height: 58), tilt: 24, wing: [0x8CCB38, 0x4F9A1C, 0x24560A], foot: [0x9A968E, 0x6B6760, 0x34322E], tail: .long, plume: [0xF4703A, 0xDB4320, 0x7A1C08]), treat: "🥭", specs: -4, bite: 26, biteAt: CGPoint(x: 0, y: 32))),
            "🦩": Species(coat: [0xFF9FA6, 0xF26A76, 0x9C2434, 0xD04C5A], belly: nil, feet: [0xFF8C96, 0xE64E5E, 0x8E1C2C], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 82, y: 86), grow: 0.78, neck: 8, bird: .init(at: CGPoint(x: 126, y: 138), size: CGSize(width: 80, height: 48), tilt: -6, wing: [0xFF8C96, 0xE64E5E, 0x8E1C2C], foot: [0xFF9FA6, 0xE0606C, 0x8E2434], shank: 3.4, web: true, plume: [0xFF8C96, 0xE64E5E, 0x8E1C2C]), treat: "🦐", specs: -4, bite: 30, biteAt: CGPoint(x: 0, y: 40))),
            "🦚": Species(coat: [0x4E8AF0, 0x1F56C4, 0x081E58, 0x163E92], belly: nil, feet: [0x3E9AA8, 0x1E6A80, 0x0A2E3C], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 104, y: 122), grow: 0.82, neck: 12, bird: .init(at: CGPoint(x: 120, y: 182), size: CGSize(width: 74, height: 62), tilt: -4, wing: [0x3E9AA8, 0x1E6A80, 0x0A2E3C], foot: [0xB4A894, 0x857A68, 0x3E382E], tail: .peacock), treat: "🍇", specs: -4, bite: 25, biteAt: CGPoint(x: 0, y: 32))),
            "🦢": Species(coat: [0xFFFFFF, 0xF4F4F0, 0x98989A, 0xD5D5D2], belly: nil, feet: [0xFFFFFF, 0xEAEAE8, 0x9A9A9E], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 80, y: 108), grow: 0.78, neck: 9, bird: .init(at: CGPoint(x: 130, y: 190), size: CGSize(width: 104, height: 60), tilt: -8, wing: [0xFFFFFF, 0xEAEAE8, 0x9A9A9E], foot: [0x5A5A5E, 0x333336, 0x121214], web: true), treat: "🪷", specs: -4, bite: 31, biteAt: CGPoint(x: 0, y: 39))),
            "🦅": Species(coat: [0x74594A, 0x4C382D, 0x1C110B, 0x33241C], belly: nil, feet: [0x644A3C, 0x3C2A20, 0x170D08], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 94, y: 128), grow: 0.94, neck: 17, bird: .init(at: CGPoint(x: 124, y: 178), size: CGSize(width: 84, height: 66), tilt: 20, wing: [0x644A3C, 0x3C2A20, 0x170D08], tail: .long, plume: [0xFFFFFF, 0xE6E2DA, 0x8E887C]), treat: "🐟", specs: -4, bite: 28, biteAt: CGPoint(x: 0, y: 32))),
            "🐦": Species(coat: [0xB9DCE4, 0x8DBBC8, 0x3C6674, 0x6A98A6], belly: 0xEEF7F8, feet: [0x9CC8D4, 0x6A9CAC, 0x34606E], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 98, y: 150), grow: 0.98, neck: 18, bird: .init(at: CGPoint(x: 124, y: 190), size: CGSize(width: 82, height: 62), tilt: 6, wing: [0x9CC8D4, 0x6A9CAC, 0x34606E], foot: [0xA8A49C, 0x7A766E, 0x3A3833], shank: 3.4, plume: [0x9CC8D4, 0x6A9CAC, 0x34606E]), treat: "🍒", specs: -4, bite: 26, biteAt: CGPoint(x: 0, y: 32))),
            "🐦‍⬛": Species(coat: [0x6E6F76, 0x44454B, 0x141418, 0x2E2F34], belly: nil, feet: [0x5A5B62, 0x35363B, 0x101013], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 94, y: 140), grow: 0.88, neck: 14, bird: .init(at: CGPoint(x: 126, y: 180), size: CGSize(width: 84, height: 54), tilt: 4, wing: [0x5A5B62, 0x35363B, 0x101013], foot: [0x8A7A5A, 0x5E5038, 0x2A2214], shank: 3.4, tail: .long, plume: [0x5A5B62, 0x35363B, 0x101013]), treat: "🫐", specs: -4, bite: 24, biteAt: CGPoint(x: 0, y: 32))),
            "🕊️": Species(coat: [0xFFFFFF, 0xF3F2F4, 0x9A98A2, 0xD4D2DA], belly: nil, feet: [0xFFFFFF, 0xE8E6EC, 0x9A98A2], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 94, y: 142), grow: 0.86, neck: 14, bird: .init(at: CGPoint(x: 126, y: 184), size: CGSize(width: 86, height: 56), tilt: 4, wing: [0xFFFFFF, 0xE8E6EC, 0x9A98A2], foot: [0xF2A09A, 0xD0706C, 0x7A302E], shank: 3.4), treat: "🌿", specs: -4, bite: 30, biteAt: CGPoint(x: 0, y: 32))),
            "🦤": Species(coat: [0xCFA072, 0xAB7B4E, 0x583616, 0x865C34], belly: nil, feet: [0xF6EFE2, 0xD9CDB8, 0x8E7E64], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 88, y: 130), grow: 0.98, neck: 15, bird: .init(at: CGPoint(x: 126, y: 180), size: CGSize(width: 96, height: 76), tilt: -8, wing: [0xF6EFE2, 0xD9CDB8, 0x8E7E64], foot: [0xE09A5A, 0xB46A30, 0x5E3010], shank: 6, plume: [0xFFFFFF, 0xE8E0D2, 0x9A8E78]), treat: "🍑", specs: -4, bite: 25, biteAt: CGPoint(x: 0, y: 41))),
            "🐦‍🔥": Species(coat: [0xFF7A3A, 0xE8380E, 0x7A0E00, 0xB82806], belly: 0xFFB62E, feet: [0xFF9A32, 0xE8380E, 0x7A0E00], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 94, y: 122), grow: 0.88, neck: 13, bird: .init(at: CGPoint(x: 124, y: 174), size: CGSize(width: 82, height: 58), tilt: 8, wing: [0xFF9A32, 0xE8380E, 0x7A0E00], foot: [0xFFC04A, 0xE08A1E, 0x8A4A08], tail: .flame), treat: "🌶️", specs: -4, bite: 26, biteAt: CGPoint(x: 0, y: 32))),
            "🐿️": Species(coat: [0xF2B25A, 0xD4842A, 0x6E3A08, 0xA8621A], belly: 0xFBEBCF, feet: [0xF0A84E, 0xC27420, 0x6E3A08], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 108, y: 140), grow: 0.94, neck: 16, bird: .init(at: CGPoint(x: 108, y: 192), size: CGSize(width: 66, height: 78), tilt: 0, upright: true, tail: .squirrel, plume: [0xE8963A, 0xB4661A, 0x5E3006], arms: true), treat: "🌰", specs: -3, bite: 26, biteAt: CGPoint(x: 0, y: 35))),
            "🦘": Species(coat: [0xE4BC86, 0xC2935A, 0x674520, 0x99703E], belly: 0xF6E3C4, feet: [0xC2935A, 0x8A6438, 0x4A3014], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 104, y: 112), grow: 0.86, neck: 13, bird: .init(at: CGPoint(x: 106, y: 180), size: CGSize(width: 68, height: 104), tilt: 0, upright: true, tail: .thick, plume: [0xD9AE76, 0xB4854C, 0x674520], arms: true), treat: "🍀", specs: -3, bite: 25, biteAt: CGPoint(x: 0, y: 36))),
            "🦖": Species(coat: [0x8FD05A, 0x5CA832, 0x204A0C, 0x43801F], belly: 0xDDF0A8, feet: [0x7ABF48, 0x4A9026, 0x1E460C], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 100, y: 122), grow: 1.08, neck: 18, bird: .init(at: CGPoint(x: 108, y: 188), size: CGSize(width: 72, height: 86), tilt: 0, upright: true, tail: .thick, plume: [0x8FD05A, 0x5CA832, 0x204A0C], arms: true), treat: "🍖", specs: -9, bite: 32, biteAt: CGPoint(x: 2, y: 36))),
            "🐸": Species(coat: [0x8FDC74, 0x4FAE45, 0x1C5A1C, 0x3C8A36], belly: 0xE6F5A8, feet: [0x7ACB62, 0x44983C, 0x1C5A1C], tail: .none, quad: Build(hoof: false, head: CGPoint(x: 112, y: 160), grow: 1.06, neck: 20, bird: .init(at: CGPoint(x: 112, y: 204), size: CGSize(width: 80, height: 58), tilt: 0, upright: true, tail: .none, arms: true), treat: "🪰", specs: -15, bite: 26, biteAt: CGPoint(x: 0, y: 34))),
            "🦍": Species(coat: [0x98989C, 0x68686D, 0x242427, 0x49494D], belly: nil, feet: [0x5E5E63, 0x3A3A3E, 0x141416], tail: .none, quad: Build(top: 146, low: 203, leg: 17, hoof: false, sole: 1.45, head: CGPoint(x: 70, y: 142), neck: 22, hump: 12, tuck: 6, hide: .silver, treat: "🍍", specs: -4, bite: 31, biteAt: CGPoint(x: 0, y: 38))),
            "🦧": Species(coat: [0xE07A3E, 0xB84A1A, 0x541A04, 0x8A3410], belly: nil, feet: [0xE8B298, 0xC48468, 0x6E3A24], tail: .none, quad: Build(top: 156, low: 206, leg: 16, hoof: false, sole: 1.5, head: CGPoint(x: 70, y: 146), neck: 20, hump: 8, tuck: 3, hair: [0xE07A3E, 0xA84012, 0x541A04], hide: .shaggy, treat: "🍊", specs: -4, bite: 27, biteAt: CGPoint(x: 0, y: 38))),
            "🦕": Species(coat: [0x7CC4D8, 0x3F8EA8, 0x12404F, 0x2C6C82], belly: 0xCDE9EC, feet: [0x7CC4D8, 0x3F8EA8, 0x12404F], tail: .none, quad: Build(top: 152, low: 207, leg: 17, hoof: false, sole: 1.3, head: CGPoint(x: 72, y: 78), grow: 0.84, neck: 14, arch: 10, tail: .taper, hair: [0x6CB8CE, 0x2C7890, 0x12404F], hide: .spikes, treat: "🍃", specs: -5, bite: 29, biteAt: CGPoint(x: 0, y: 34))),
            "🐉": Species(coat: [0xA6E05A, 0x6CBC28, 0x24580A, 0x4C8E18], belly: 0xF2EBA0, feet: [0x8ACF42, 0x5AA31E, 0x24580A], tail: .none, quad: Build(top: 162, low: 211, leg: 13.5, hoof: false, sole: 1.6, head: CGPoint(x: 70, y: 126), neck: 16, tail: .taper, hair: [0xFFB45A, 0xF07E1E, 0x8E3A04], hide: .spikes, treat: "🔮", specs: -5, bite: 26, biteAt: CGPoint(x: 0, y: 38))),
            "🐲": Species(coat: [0x6CC83E, 0x3A9A1E, 0x0E4406, 0x2A7414], belly: 0xF6EE8E, feet: [0xF6E650, 0xDDBE1E, 0x7E6404], tail: .none, quad: Build(top: 168, low: 216, leg: 14, hoof: false, sole: 1.6, head: CGPoint(x: 70, y: 158), neck: 18, arch: 8, tail: .taper, hair: [0xFFF47A, 0xF0D424, 0x8E7400], hide: .spikes, treat: "🏮", specs: -5, chin: 4, bite: 31, biteAt: CGPoint(x: 0, y: 42))),
            "🐊": Species(coat: [0x8CC4A0, 0x5A9674, 0x1E4632, 0x42725A], belly: 0xE8E6B8, feet: [0x7CB490, 0x4E8466, 0x1E4632], tail: .none, quad: Build(top: 182, low: 222, leg: 12, hoof: false, head: CGPoint(x: 68, y: 174), neck: 16, arch: 4, tail: .taper, hair: [0x6EA886, 0x3E7456, 0x1A3E2A], hide: .scutes, treat: "🍗", specs: -16, bite: 31, biteAt: CGPoint(x: 0, y: 41))),
            "🐢": Species(coat: [0xC2DC86, 0x94B656, 0x4A6420, 0x74923E], belly: 0xF0EDB6, feet: [0xAFCC72, 0x7F9F46, 0x445C1C], tail: .none, quad: Build(top: 172, low: 216, leg: 14, hoof: false, sole: 1.4, head: CGPoint(x: 62, y: 156), grow: 0.9, neck: 13, arch: 16, tail: .puff, hair: [0xC2DC86, 0x94B656, 0x4A6420], hide: .shell, treat: "🥬", specs: -5, bite: 28, biteAt: CGPoint(x: 0, y: 34))),
            "🦎": Species(coat: [0x8CE88A, 0x3FBC50, 0x0C5426, 0x2A8A3C], belly: 0xE6F59A, feet: [0x7ADF7A, 0x36A648, 0x0C5426], tail: .none, quad: Build(top: 186, low: 217, leg: 10, hoof: false, sole: 1.9, head: CGPoint(x: 68, y: 178), grow: 0.92, neck: 13, tail: .taper, hide: .bands, treat: "🍇", specs: -8, bite: 26, biteAt: CGPoint(x: 0, y: 34))),
            "🐳": Species(coat: [0x7CD0F0, 0x35A0D2, 0x0C4668, 0x2478A2], belly: 0xF2FAFC, feet: [0x6CC4E8, 0x2E92C2, 0x0C4668], tail: .none, quad: Build(low: 212, hoof: false, head: CGPoint(x: 84, y: 158), grow: 1.28, odd: true, float: true, treat: "🦐", specs: -3, bite: 23, biteAt: CGPoint(x: 0, y: 34))),
            "🐬": Species(coat: [0x86D8F8, 0x3CB0E4, 0x0E4C70, 0x2A86B4], belly: 0xF0F8FC, feet: [0x74CCF0, 0x34A2D4, 0x0E4C70], tail: .none, quad: Build(low: 206, hoof: false, head: CGPoint(x: 80, y: 152), grow: 0.98, odd: true, float: true, treat: "⚽️", specs: -7, bite: 23, biteAt: CGPoint(x: 0, y: 41))),
            "🦈": Species(coat: [0xB9C2C6, 0x869196, 0x343C40, 0x5E686D], belly: 0xF4F6F6, feet: [0xA6B0B4, 0x748086, 0x343C40], tail: .none, quad: Build(low: 208, hoof: false, head: CGPoint(x: 80, y: 156), grow: 1.06, odd: true, float: true, treat: "🍣", specs: -6, bite: 25, biteAt: CGPoint(x: 0, y: 34))),
            "🦭": Species(coat: [0xD2D2D4, 0xA8A8AB, 0x505054, 0x828286], belly: 0xE9E9EA, feet: [0xBCBCBF, 0x909094, 0x47474A], tail: .none, quad: Build(low: 222, hoof: false, head: CGPoint(x: 82, y: 156), grow: 1.0, odd: true, float: false, treat: "🐟", specs: -4, bite: 29, biteAt: CGPoint(x: 0, y: 34))),
            "🐠": Species(coat: [0x6CD0F4, 0x2C9CD6, 0x0C446A, 0x2278A8], belly: nil, feet: [0xFFF07A, 0xEED62A, 0x8A7204], tail: .none, quad: Build(low: 206, hoof: false, head: CGPoint(x: 88, y: 170), grow: 1.02, odd: true, float: true, treat: "🪸", specs: -4, bite: 25, biteAt: CGPoint(x: 0, y: 34))),
            "🐡": Species(coat: [0xFFC476, 0xEE9634, 0x7E4406, 0xC27420], belly: 0xFFF6E4, feet: [0xFFE98A, 0xF2CE3E, 0x8E6C08], tail: .none, quad: Build(low: 216, hoof: false, head: CGPoint(x: 92, y: 176), grow: 1.08, odd: true, float: true, treat: "🐚", specs: -4, bite: 20, biteAt: CGPoint(x: 0, y: 31))),
            "🐟": Species(coat: [0x9CC4F0, 0x5088CC, 0x16365E, 0x386AA6], belly: 0xE6F1FB, feet: [0x7CACE2, 0x3C70B4, 0x16365E], tail: .none, quad: Build(low: 204, hoof: false, head: CGPoint(x: 86, y: 172), grow: 0.98, odd: true, float: true, treat: "🍞", specs: -4, bite: 23, biteAt: CGPoint(x: 0, y: 34))),
            "🦀": Species(coat: [0xFF8458, 0xE4481E, 0x741804, 0xB03410], belly: nil, feet: [0xFF8458, 0xDC421A, 0x741804], tail: .none, quad: Build(low: 220, hoof: false, head: CGPoint(x: 112, y: 172), grow: 1.16, odd: true, float: false, treat: "🥥", specs: -5, bite: 24, biteAt: CGPoint(x: 0, y: 30))),
            "🦞": Species(coat: [0xFF7A54, 0xDE3C1A, 0x6C1202, 0xA82C0E], belly: nil, feet: [0xFF7A54, 0xD6381A, 0x6C1202], tail: .none, quad: Build(low: 216, hoof: false, head: CGPoint(x: 82, y: 170), grow: 1.0, odd: true, float: false, treat: "🍋", specs: -4, bite: 24, biteAt: CGPoint(x: 0, y: 34))),
            "🦐": Species(coat: [0xFFA07A, 0xF0643A, 0x8A2406, 0xC04A24], belly: nil, feet: [0xFFA07A, 0xE85C34, 0x8A2406], tail: .none, quad: Build(low: 218, hoof: false, head: CGPoint(x: 84, y: 158), grow: 0.98, odd: true, float: true, treat: "🌱", specs: -4, bite: 26, biteAt: CGPoint(x: 0, y: 34))),
            "🦑": Species(coat: [0xFFB098, 0xEC7050, 0x82280E, 0xBC5236], belly: nil, feet: [0xFFA48A, 0xE4664A, 0x82280E], tail: .none, quad: Build(low: 214, hoof: false, head: CGPoint(x: 112, y: 146), grow: 1.08, odd: true, float: true, treat: "🍤", specs: -2, bite: 26, biteAt: CGPoint(x: 0, y: 34))),
            "🐙": Species(coat: [0xF48CA2, 0xD44C6A, 0x701430, 0xA6364F], belly: nil, feet: [0xF48CA2, 0xCE4664, 0x701430], tail: .none, quad: Build(low: 216, hoof: false, head: CGPoint(x: 112, y: 138), grow: 1.24, odd: true, float: false, treat: "⭐️", specs: 0, bite: 21, biteAt: CGPoint(x: 0, y: 34))),
            "🪼": Species(coat: [0x9CD8FF, 0x2E8CF4, 0x08328E, 0x1C64BC], belly: nil, feet: [0x8CD0FF, 0x2A80E4, 0x08328E], tail: .none, quad: Build(low: 212, hoof: false, head: CGPoint(x: 112, y: 138), grow: 1.26, odd: true, float: true, treat: "🌟", specs: -1, bite: 21, biteAt: CGPoint(x: 0, y: 34))),
            "🐍": Species(coat: [0xC4DE72, 0x8CB23A, 0x384E08, 0x688A24], belly: 0xF1F0BC, feet: [0xC4DE72, 0x86AC36, 0x384E08], tail: .none, quad: Build(low: 230, hoof: false, head: CGPoint(x: 92, y: 148), grow: 0.98, odd: true, float: false, treat: "🥚", specs: -6, bite: 22, biteAt: CGPoint(x: 0, y: 34))),
            "🦇": Species(coat: [0xA98672, 0x785646, 0x301C12, 0x553A2D], belly: 0xCBAA94, feet: [0x8A6856, 0x5C4032, 0x301C12], tail: .none, quad: Build(low: 214, hoof: false, head: CGPoint(x: 112, y: 146), grow: 1.0, odd: true, float: true, treat: "🥭", specs: -3, bite: 26, biteAt: CGPoint(x: 0, y: 34))),
            "🐝": Species(coat: [0xFFE36A, 0xFAC81E, 0x8A6200, 0xD0A010], belly: nil, feet: [0x6A5636, 0x3E2E14, 0x1A1004], tail: .none, quad: Build(low: 206, hoof: false, head: CGPoint(x: 82, y: 160), grow: 1.0, odd: true, float: true, treat: "🌼", specs: -4, bite: 25, biteAt: CGPoint(x: 0, y: 34))),
            "🐞": Species(coat: [0xFF7A5C, 0xE23A20, 0x6E0E02, 0xAE2812], belly: nil, feet: [0x5C5C62, 0x2E2E33, 0x0E0E11], tail: .none, quad: Build(low: 222, hoof: false, head: CGPoint(x: 82, y: 178), grow: 0.96, odd: true, float: false, treat: "🍀", specs: -3, bite: 25, biteAt: CGPoint(x: 0, y: 34))),
            "🦋": Species(coat: [0x8C7264, 0x5C463C, 0x20120C, 0x42302A], belly: nil, feet: [0x6CD0FF, 0x2496E8, 0x083E7A], tail: .none, quad: Build(low: 210, hoof: false, head: CGPoint(x: 112, y: 148), grow: 0.92, odd: true, float: true, treat: "🌸", specs: -4, bite: 25, biteAt: CGPoint(x: 0, y: 34))),
            "🐌": Species(coat: [0xF6E2C0, 0xDEBE8E, 0x7A5A2E, 0xB4925E], belly: nil, feet: [0xF6E2C0, 0xD6B484, 0x7A5A2E], tail: .none, quad: Build(low: 230, hoof: false, head: CGPoint(x: 76, y: 162), grow: 0.94, odd: true, float: false, treat: "🥬", specs: -3, bite: 26, biteAt: CGPoint(x: 0, y: 34))),
            "🐛": Species(coat: [0xD6EE62, 0xA4CA28, 0x465E04, 0x7C9C18], belly: nil, feet: [0xC4E04E, 0x90B61E, 0x465E04], tail: .none, quad: Build(low: 230, hoof: false, head: CGPoint(x: 78, y: 170), grow: 1.0, odd: true, float: false, treat: "🍃", specs: -3, bite: 28, biteAt: CGPoint(x: 0, y: 34))),
            "🐜": Species(coat: [0xA48A82, 0x6E5650, 0x281A16, 0x4C3A35], belly: nil, feet: [0x7E6660, 0x4E3C38, 0x1E1310], tail: .none, quad: Build(low: 214, hoof: false, head: CGPoint(x: 78, y: 164), grow: 0.98, odd: true, float: false, treat: "🍰", specs: -3, bite: 26, biteAt: CGPoint(x: 0, y: 34))),
            "🦗": Species(coat: [0xCCA66C, 0x9A7640, 0x46300E, 0x745626], belly: nil, feet: [0xBE965A, 0x8A6832, 0x46300E], tail: .none, quad: Build(low: 214, hoof: false, head: CGPoint(x: 80, y: 172), grow: 0.92, odd: true, float: false, treat: "🌾", specs: -3, bite: 28, biteAt: CGPoint(x: 0, y: 34))),
            "🕷️": Species(coat: [0x82828C, 0x4E4E58, 0x17171C, 0x36363E], belly: nil, feet: [0x82828C, 0x4A4A54, 0x17171C], tail: .none, quad: Build(low: 212, hoof: false, head: CGPoint(x: 112, y: 167), grow: 0.96, odd: true, float: false, treat: "🧶", specs: -3, bite: 24, biteAt: CGPoint(x: 0, y: 34))),
            "🦂": Species(coat: [0xEABC66, 0xBE8A2E, 0x5E3C06, 0x906620], belly: nil, feet: [0xEABC66, 0xB6842A, 0x5E3C06], tail: .none, quad: Build(low: 218, hoof: false, head: CGPoint(x: 90, y: 180), grow: 0.94, odd: true, float: false, treat: "🌵", specs: -3, bite: 26, biteAt: CGPoint(x: 0, y: 34))),
            "🦦": Species(coat: [0xB08A66, 0x7E5C40, 0x35200F, 0x5C4029], belly: 0xDCC3A0, feet: [0x8A684A, 0x5C4029, 0x2A190C], tail: .none, quad: Build(top: 174, low: 217, leg: 11.5, hoof: false, sole: 1.9, head: CGPoint(x: 69, y: 162), neck: 17, arch: 8, tail: .taper, treat: "🐚", specs: -4, bite: 25, biteAt: CGPoint(x: 0, y: 36))),
            "🐴": Species(coat: [0xD2BF7C, 0xAF9B52, 0x5E4F24, 0x8A7839], belly: nil, feet: [0x6A5A48, 0x3F3328, 0x1E1711], tail: .none, quad: Build(top: 124, low: 174, leg: 13, head: CGPoint(x: 68, y: 92), neck: 17, tuck: 7, tail: .flow, treat: "🍎", bite: 27, biteAt: CGPoint(x: 1, y: 45))),
            "🦄": Species(coat: [0xFFFFFF, 0xF0EDF8, 0xA79AC8, 0xD3CAE6], belly: nil, feet: [0xF5B8EC, 0xD77FD2, 0x8E4590], tail: .none, quad: Build(top: 125, low: 174, leg: 12.5, head: CGPoint(x: 68, y: 94), neck: 16, tuck: 7, tail: .flow, hair: [0xF07BF5, 0xC33CD6, 0x7A1C94], treat: "🍭", bite: 31, biteAt: CGPoint(x: 3, y: 46))),
            "🫎": Species(coat: [0xAE7450, 0x85503A, 0x43261A, 0x653B2A], belly: nil, feet: [0x5A4338, 0x35241C, 0x170E0A], tail: .none, quad: Build(top: 120, low: 170, leg: 12.5, head: CGPoint(x: 70, y: 100), grow: 1.36, neck: 14, hump: 13, tuck: 6, sock: 0xC9A883, tail: .puff, hair: [0xC9A883, 0x9A6B4B, 0x5A3420], treat: "🌿", specs: 7, bite: 28, biteAt: CGPoint(x: 0, y: 31))),
        ]
        var known = Dictionary(uniqueKeysWithValues: list.map { k, v in var v = v; v.emoji = k; return (k, v) })
        // The black cat is the cat in its Halloween coat
        if var cat = known["🐱"] { cat.black = true; known["🐈‍⬛"] = cat }
        return known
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
    /// December: the deer has a shiny red nose.
    var rudolph = false
    /// The month it is (1…12), for the animals that change with the seasons; and whether night is falling.
    var month = 0
    private var evening: Bool { hour >= 17 || hour < 6 }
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
        // (the raccoon is up late: that's when popcorn gets stolen)
        return hour >= 23 || hour < 6 ? .sleep : hour >= 21 && kind.emoji != "🦝" || hour < 9 ? .curl : nil
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 24, paused: reduceMotion)) { tl in
            let t = reduceMotion ? 0 : max(0, tl.date.timeIntervalSince(start))
            let now = moment(t, tap: reduceMotion ? nil : tapped.map { max(0, tl.date.timeIntervalSince($0)) },
                             quiet: tl.date.timeIntervalSince(LastTouch.at))
            BodyFigure(kind: kind, hanging: hanging, act: now.act, since: now.since, length: now.length, t: t,
                       wear: now.act.inPyjamas ? .pyjamas : wear, hat: now.act.inPyjamas ? nil : hat, crown: crown, trophy: trophy, spooky: spooky, snowy: snowy, rudolph: rudolph, month: month, evening: evening,
                       touched: reduceMotion ? nil : tapped.map { max(0, tl.date.timeIntervalSince($0)) }.flatMap { $0 < 6 ? $0 : nil },
                       royal: kind.isCorgi && !crown && !now.act.inPyjamas && (hour == 16 || regal) || kind.emoji == "🦫" && !crown && !now.act.inPyjamas && regal)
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
    /// December: the deer has a shiny red nose.
    var rudolph = false
    /// The month it is (1…12), for the animals that change with the seasons; and whether night is falling.
    var month = 0
    var evening = false
    /// Seconds since it was touched: feathers and eggs take longer to fall than it takes to hop.
    var touched: Double? = nil
    private var after: Double? { touched ?? (act == .leap ? since : nil) }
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

    private enum Stance { case sit, eat, stand, stretch, leap, foxSleep, hang, hangSleep, slothSit, crawl, nap, bearSit, bearWalk, bearJump, bearNap, bearNod, bed, hammock, heavy, heavyEat, heavyStretch, heavyLeap, heavyNod, bun, bunNod, bunStretch, bunHop, bunSleep, ham, hamNod, hamStretch, hamHop, hamSleep, mouse, mouseNod, mouseStretch, mouseHop, mouseSleep, monkey, monkeyNod, monkeyStretch, monkeyHop, monkeySleep, wolf, wolfNod, wolfStretch, wolfHop, wolfSleep, cow, cowNod, cowStretch, cowHop, cowSleep, corgi, corgiNod, corgiStretch, corgiHop, corgiSleep, quad, quadNod, quadStretch, quadHop, quadSleep, pig, pigNod, pigStretch, pigHop, pigSleep }

    private var species: Species? {
        guard case .beast(var s) = kind else { return nil }
        if s.emoji == "🐱", s.black || spooky || hat == .witch {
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
        if species?.pig == true {
            switch act {
            case .curl: return .pigSleep
            case .nod: return .pigNod
            case .stretch: return .pigStretch
            case .leap, .wave: return .pigHop
            default: return .pig
            }
        }
        if species?.quad != nil {
            switch act {
            case .curl: return .quadSleep
            case .nod: return .quadNod
            case .stretch: return .quadStretch
            case .leap, .wave: return .quadHop
            default: return .quad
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
        guard pecks, act == .eat, stance == .quad else { return standingNeck }
        // The scarf comes down with the head
        let a = standingNeck, z = species?.emoji == "🪿" ? p(80, 172) : p(100, 170); return p(a.x + (z.x - a.x) * ease, a.y + (z.y - a.y) * ease)
    }
    private var standingNeck: P {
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
        case .pig, .pigNod: return p(86, 178)
        case .pigStretch: return p(80, 208)
        case .pigHop: return p(86, 158)
        case .pigSleep: return p(88, 212)
        case .quad where build.odd, .quadNod where build.odd, .quadStretch where build.odd, .quadHop where build.odd, .quadSleep where build.odd: return p(build.head.x + 8, build.head.y + drift + 27 * build.grow)
        case .quad where build.bird != nil, .quadNod where build.bird != nil, .quadStretch where build.bird != nil, .quadHop where build.bird != nil, .quadSleep where build.bird != nil: return p(birdHead.x + 5, birdHead.y + 27 * build.grow)
        // the moose has a long muzzle: its bow goes under it, not on its cheek
        case .quad where species?.emoji == "🫎": return p(build.head.x + 14, build.top + 32)
        case .quad, .quadNod: return p(build.head.x + 17, min(build.head.y + 36, build.top + 26))
        case .quadStretch: return p(80, 208)
        case .quadHop: return p(build.head.x + 17, min(build.head.y + 36, build.top + 26) + 2 - spring)
        case .quadSleep: return p(88, 212)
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
        case .pig: return (p(70 - 3 * CGFloat(propping), 154 + bob + CGFloat(propping) * (8 + wave(7, 1.6)) + (act == .walk ? wave(10, 1.6) : 0) + (act == .eat ? wave(9, 1.3) * ease : 0)), sway - 5 * propping)
        case .pigNod: return (p(69, 168 + wave(1.4, 1.6)), 7)
        case .pigStretch: return (p(60, 187 + bob * 2), -5)
        case .pigHop: return (p(69, 130), -8)
        case .pigSleep: return (p(69, 194 + wave(1.4, 0.8)), -6)
        case .quad where act == .eat && pecks: let low: P = species?.emoji == "🪿" ? p(-34, 192) : species?.emoji == "🦃" ? p(-18, 172) : p(-14, 194); return (p(build.head.x + low.x * ease, build.head.y + (low.y - build.head.y) * ease + abs(wave(5, 9)) * ease), -8 * Double(ease))
        case .quad: return (p(build.head.x - 3 * CGFloat(propping), build.head.y + bob + CGFloat(propping) * (9 + wave(7, 1.5)) + (act == .walk ? wave(9, 1.6) : 0) + (act == .eat ? wave(8, 1.3) * ease : 0)), sway - 5 * propping)
        case .quadNod: return (p(build.head.x - 1, build.head.y + 13 + wave(1.4, 1.6)), 7)
        case .quad where build.odd, .quadNod where build.odd, .quadStretch where build.odd, .quadHop where build.odd, .quadSleep where build.odd: return (p(build.head.x, build.head.y + drift + (stance == .quad ? propping * 5 : 0) + (act == .eat ? wave(8, 1.3) * ease : 0)), stance == .quad ? sway : asleep ? -4 : 0)
        case .quadStretch where build.bird != nil, .quadSleep where build.bird != nil: return (p(birdHead.x, birdHead.y + wave(1.4, 0.8)), asleep ? -5 : 0)
        case .quadStretch: return (p(60, 190 - 8 * build.grow + bob * 2 - (build.head.y < 118 ? 5 : 0) - build.chin), -5)
        case .quadHop: return (p(build.head.x + 2, build.head.y + 1 - spring), -7)
        case .quadSleep: return (p(68, 206 - 14 * build.grow - (build.head.y < 118 ? 5 : 0) - build.chin + wave(1.4, 0.8)), -6)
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
    private var jump: CGFloat { if species?.bunny == true, act == .walk { return -abs(wave(5, 11)) }; return stance == .bunHop || stance == .hamHop || stance == .mouseHop || stance == .monkeyHop || stance == .wolfHop || stance == .cowHop || stance == .quadHop || stance == .pigHop || stance == .corgiHop || stance == .leap || stance == .bearJump || stance == .heavyLeap ? -CGFloat(sin(.pi * min(1, max(0, since / length)))) * 26 : 0 }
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
        behind(&c)
        parts(&c)
        c = ground
        around(&c)
        if inWheel { wheel(&c, front: true) }
        if species?.snack == .yarn, mouthful { c.drawLayer { l in l.opacity = act == .nod ? 1 : Double(ease); wool(&l) } }
        if trophy, !asleep { c.draw(Text(verbatim: "🏆").font(.system(size: 34)), at: hanging ? p(152, 196) : p(150, 218)) }
        if asleep { snore(&c) }
    }

    /// Beside the fox: the season's treat on the boards, a leaf coming down in autumn, a balloon tugging at its string.
    private func floorProp(_ c: inout GraphicsContext, _ e: String) {
        var at = p(inWheel ? -2 : species?.heavy == true || species?.small == true || species?.monkey == true || species?.wolf == true || species?.cow == true || species?.corgi == true || species?.pig == true || species?.quad != nil ? 8 : 24, 214)
        if e == "🍁" { let k = CGFloat(min(1, since / 2.6)); at = p(26 + CGFloat(sin(since * 3)) * 12 * (1 - k), 120 + 96 * k) }
        if e == "🎈" { at = p((species?.heavy == true || species?.small == true || species?.monkey == true || species?.wolf == true || species?.cow == true || species?.corgi == true || species?.pig == true || species?.quad != nil ? -12 : 26) + wave(1.3, 3), 176 + wave(1.9, 3)) }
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
        case .quadNod: return p(build.head.x + 54, build.head.y - 24)
        case .pigNod: return p(124, 126)
        case .corgiNod: return p(124, 124)
        case .hamNod, .mouseNod: return p(122, 128)
        case .quadSleep where build.odd: return p(build.head.x + 34 * build.grow, build.head.y + drift - 24)
        case .quadSleep where build.bird?.upright == true: return p(birdHead.x + 34, birdHead.y - 24)
        case .hamSleep, .mouseSleep, .monkeySleep, .wolfSleep, .cowSleep, .corgiSleep, .pigSleep, .quadSleep: return p(118, 148)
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
        case .quad, .quadNod, .quadStretch, .quadHop, .quadSleep:
            quad(&c)
        case .pig, .pigNod, .pigStretch, .pigHop, .pigSleep:
            pig(&c)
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

    // MARK: The animals on four legs, each with its build

    /// How high it jumps: less for the tall ones, to keep their heads on the stage.
    private var spring: CGFloat { species?.emoji == "🐘" || species?.emoji == "🦣" ? 6 : build.head.y < 60 ? 1 : build.head.y < 80 ? 8 : build.head.y < 100 ? 14 : 22 }
    private var build: Species.Build { species?.quad ?? Species.Build() }

    private func quad(_ c: inout GraphicsContext) {
        if build.odd { odd(&c); return }
        if let b = build.bird { bird(&c, b); return }
        let B = build, T = B.top, L = B.low, H = (T + L) / 2, R = (L - T) / 2
        let breath = wave(asleep ? 1.4 : 2.1, 1.1), run = act == .walk ? wave(8.5, 8) : 0, wag = wave(act == .prop ? 8 : 3, act == .prop ? 5 : 2)
        let hair = B.hide == .pompons ? puffs : (Color(hex: B.hair[0]), Color(hex: B.hair[1]), Color(hex: B.hair[2])), legs = species?.legs.map { $0.map { Color(hex: $0) } }
        func leg(_ from: P, _ to: P, _ w: CGFloat, far: Bool = false, _ deg: Double = 0) {
            // A hedgehog's are tiny, just out of its tummy
            let tiny = B.hide == .quills, b = tiny && abs(from.x - to.x) > 18 ? mix(from, to, 0.72) : to, a = tiny ? mix(from, b, max(0, 1 - 12 / max(1, hypot(b.x - from.x, b.y - from.y)))) : from
            if B.hoof {
                var h = Path(); h.move(to: p(-w * 0.46, -7)); h.addLine(to: p(w * 0.46, -7)); h.addLine(to: p(w * 0.62, 5)); h.addQuadCurve(to: p(-w * 0.7, 5), control: p(-1, 7)); h.closeSubpath()
                volume(&c, h.applying(CGAffineTransform(translationX: b.x, y: b.y).rotated(by: deg * .pi / 180)), far ? feet.base : feet.light, far ? feet.dark : feet.base, feet.dark, rim: 2.4)
            } else {
                let o = p(b.x - 3, b.y); volume(&c, oval(o, w * B.sole, 12, deg), far ? feet.base : feet.light, far ? feet.dark : feet.base, feet.dark, rim: 3)
                if !far { var t = Path(); for q in [-0.42, -0.14, 0.14] as [CGFloat] { t.move(to: p(o.x + q * w * 1.3 - 2, o.y + 0.5)); t.addLine(to: p(o.x + q * w * 1.3 - 2.6, o.y + 4.4)) }; c.stroke(t, with: .color(feet.dark.opacity(0.8)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round)) }
            }
            if tiny && abs(from.x - to.x) < 14 { return }
            let l = limb([a, mix(a, b, 0.52), p(b.x, b.y - 6)], bend: 0) { t in B.low < 190 ? w * (1 - 0.56 * min(1, t * 1.7) + 0.11 * exp(-pow((t - 0.6) / 0.09, 2))) : w - (w * 0.44) * min(1, t * 1.25) }
            if let q = legs { volume(&c, l, far ? q[3] : q[0], far ? q[3] : q[1], q[2], rim: 4) } else if far { volume(&c, l, coat.far, coat.far, coat.dark, rim: 3) } else { soft(&c, l, 4.5, joint: (a, mix(a, b, 0.55))) }
            if let k = B.sock { c.drawLayer { q in q.clip(to: l); q.addFilter(.blur(radius: 2)); q.fill(oval(p(b.x, b.y), 40, 40), with: .color(Color(hex: k).opacity(far ? 0.55 : 0.9))) } }
            if B.hide == .pompons { volume(&c, fleece(p(b.x, b.y - 12), 13, 11, 8).union(oval(p(b.x, b.y - 12), 18, 16)), far ? puffs.1 : puffs.0, puffs.1, puffs.2, rim: 3); if far { c.fill(fleece(p(b.x, b.y - 12), 13, 11, 8).union(oval(p(b.x, b.y - 12), 18, 16)), with: .color(Color(hex: 0x6A6B85).opacity(0.22))) } }
            if B.hide == .rosettes { c.drawLayer { q in q.clip(to: l); for i in 0..<7 { let m = mix(a, b, 0.08 + 0.12 * CGFloat(i)); q.fill(oval(p(m.x + (i % 2 == 0 ? -3.4 : 3), m.y), 3.6, 3), with: .color(Color(hex: 0x6B4318).opacity(far ? 0.5 : 0.85))) } } }
            if B.hide == .stripes { c.drawLayer { q in q.clip(to: l); for i in 0..<5 { let m = mix(a, b, 0.25 + 0.15 * CGFloat(i)); q.fill(oval(m, 40, 3.4, 8), with: .color(Color(hex: 0x1E1E22).opacity(far ? 0.7 : 0.95))) } } }
        }
        func tail(_ o: P, _ deg: Double) {
            c.drawLayer { l in
                l.translateBy(x: o.x, y: o.y); l.rotate(by: .degrees(deg + Double(wag) * 2))
                switch B.tail {
                case .none: break
                case .flow:
                    let len = min(62, 226 - o.y)
                    for (i, dx) in [8.0, 2.0, -3.0].enumerated() {
                        var t = Path(); t.move(to: p(-6, -3)); t.addCurve(to: p(12 + dx, len - CGFloat(i) * 7), control1: p(15 + dx, -10), control2: p(20 + dx, len * 0.45)); t.addCurve(to: p(-6, 7), control1: p(3 + dx, len * 0.7), control2: p(4 + dx, 14)); t.closeSubpath()
                        volume(&l, t, hair.0, hair.1, hair.2, rim: 3)
                    }
                case .tuft: volume(&l, limb([p(-3, 0), p(9, 3), p(14, 17), p(13, 28)]) { t in 3.8 - 1.2 * t }, coat.light, coat.base, coat.dark, rim: 2); volume(&l, oval(p(13, 34), 10, 17, 4), hair.0, hair.1, hair.2, rim: 2.6)
                case .puff: volume(&l, oval(p(4, 0), 17, 13, -28), hair.0, hair.1, hair.2, rim: 3)
                case .cat: volume(&l, limb([p(-6, 4), p(12, 4), p(24, -10), p(20, -34)]) { t in 6 - 1.4 * t }, coat.light, coat.base, coat.dark, rim: 3); volume(&l, oval(p(20, -36), 10, 15, -8), hair.0, hair.1, hair.2, rim: 2.4)
                case .plume:
                    let q = limb([p(-8, 6), p(20, 2), p(2, -52), p(27, -62)]) { t in 8 + 10 * sin(.pi * min(1, t * 0.8 + 0.2)) }
                    volume(&l, q, hair.0, hair.1, hair.2, rim: 5)
                    l.drawLayer { k in k.clip(to: q); k.addFilter(.blur(radius: 1.4)); k.fill(limb([p(-8, 9), p(28, 2), p(10, -46), p(36, -52)]) { _ in 7 }, with: .color(Color(hex: 0x24231F))) }
                case .paddle:
                    let lift: CGFloat = min(0, 222 - o.y), a: CGFloat = 30
                    var q = Path(); q.move(to: p(-8, a - 9)); q.addCurve(to: p(48, a + 1 + lift * 0), control1: p(14, a - 11), control2: p(47, a - 12)); q.addCurve(to: p(-8, a + 9), control1: p(48, a + 11), control2: p(14, a + 11)); q.closeSubpath()
                    volume(&l, q, hair.0, hair.1, hair.2, rim: 3)
                    l.drawLayer { k in k.clip(to: q); var g = Path(); for i in -2..<9 { let x = CGFloat(i) * 7; g.move(to: p(x, a - 14)); g.addLine(to: p(x + 16, a + 14)); g.move(to: p(x + 16, a - 14)); g.addLine(to: p(x, a + 14)) }; k.stroke(g, with: .color(hair.2.opacity(0.4)), lineWidth: 1) }
                case .pompon: volume(&l, limb([p(-3, 2), p(6, -2), p(10, -12), p(12, -22)]) { _ in 3 }, coat.light, coat.base, coat.dark, rim: 1.6); volume(&l, fleece(p(13, -31), 15, 14, 9).union(oval(p(13, -31), 24, 22)), hair.0, hair.1, hair.2, rim: 3)
                case .taper:
                    let d = min(32, 226 - o.y), q = limb([p(-14, -2), p(18, d * 0.5), p(38, d + 3), p(58, d - 9 + wave(3, 1.3))]) { t in max(2, min(19, (L - T) * 0.36) * (1 - t * 0.9)) }
                    volume(&l, q, coat.light, coat.base, coat.dark, rim: 5)
                    if B.hide == .bands { l.drawLayer { k in k.clip(to: q); for i in 0..<6 { k.fill(oval(p(CGFloat(i) * 11, d * 0.5), 4.6, 80, -20), with: .color(Color(hex: 0x146A34).opacity(0.85))) } } }
                case .thin: volume(&l, limb([p(-3, 0), p(9, 3), p(15, 16), p(12, 30)]) { t in 4 - 2 * t }, coat.light, coat.base, coat.dark, rim: 2)
                case .ring, .brush:
                    let q = limb([p(-4, 2), p(14, -2), p(26, -20), p(22, -42)]) { t in 7 + 7 * sin(.pi * min(1, t * 0.72 + 0.16)) }
                    volume(&l, q, hair.0, hair.1, hair.2, rim: 5)
                    if B.tail == .ring { l.drawLayer { k in k.clip(to: q); for (x, y, a) in [(9.0, 0.0, 70.0), (20.0, -10.0, 40.0), (26.0, -22.0, 12.0), (24.0, -36.0, -6.0)] { k.fill(oval(p(x, y), 40, 5.6, a), with: .color(Color(hex: 0x24252B))) } } }
                }
            }
        }
        func neck(_ from: P) {
            guard head.at.y < from.y - 20 else { return }
            let to = p(head.at.x + 5, head.at.y + 12 * B.grow), q = limb([from, mix(from, to, 0.5), to], bend: -0.1) { t in B.neck + 4 - 5 * t }
            if B.tail == .flow {
                // The mane, down the back of the neck
                for i in 0..<5 { let m = mix(to, from, CGFloat(i) / 4.4); volume(&c, oval(p(m.x + B.neck * 0.8 + 3, m.y - 4 + wave(2, 0.8, Double(i))), 21, 27, -24), hair.0, hair.1, hair.2, rim: 3.4) }
            }
            soft(&c, q, 7, joint: (p(from.x - 2, from.y + 6), mix(from, to, 0.75))); hide(&c, q, neck: true)
        }
        func dress(_ b: Path) { soft(&c, b, 12); hide(&c, b, neck: false); if let k = species?.belly { c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 4)); l.fill(oval(p(118, asleep || stance == .quadStretch ? 236 : L + 3), 112, 20), with: .color(Color(hex: k).opacity(0.9))) } }; cloth(&c, b, Path(CGRect(x: 100, y: 0, width: 36, height: 260))); if B.hide == .quills { onQuills(&c, b) }; if snowed { snow(&c, b) } }
        switch stance {
        case .quadStretch:
            tail(p(170, T + 26), -26)
            leg(p(148, T + 46), p(146, 230), B.leg * 1.05, far: true); leg(p(90, 210), p(60, 230), B.leg * 0.95, far: true)
            dress(limb([p(84, 206), p(118, (206 + T + 32) / 2 - 2), p(152, T + 32)]) { t in R * (0.8 + 0.18 * t) })
            leg(p(160, T + 46), p(164, 230), B.leg * 1.2); leg(p(86, 212), p(44, 230), B.leg)
        case .quadHop:
            var k = c; k.translateBy(x: 0, y: -spring); k.translateBy(x: 120, y: H); k.rotate(by: .degrees(-6)); k.translateBy(x: -120, y: -H)
            let keep = c; c = k
            tail(p(176, T + 18), -24)
            leg(p(146, L - 18), p(166, 222), B.leg * 1.05, far: true, -24); leg(p(98, L - 18), p(66, 214), B.leg * 0.95, far: true, 38)
            let b = barrel(T, L, 0, 0); if B.hide == .bristles || B.hide == .spikes { ridge(&c, T, 0) }; dress(b)
            leg(p(160, L - 20), p(188, 214), B.leg * 1.2, -34); leg(p(86, L - 18), p(50, 206), B.leg, 50)
            c = keep; neck(p(88, T + 4)); return
        case .quadSleep:
            let up = 236 - (L - T) * 1.12 - B.arch * 0.7 - breath
            switch B.tail {
            case .tuft, .thin: tail(p(181, 218), -76)
            case .paddle: tail(p(172, 197), 0)
            case .taper: tail(p(170, 216), 0)
            case .plume: tail(p(172, 214), -8)
            case .pompon: tail(p(174, 210), 6)
            default: tail(p(180, 208), 34)
            }
            var b = Path(); b.move(to: p(60, 215)); b.addCurve(to: p(124, up), control1: p(63, up + 14), control2: p(92, up)); b.addCurve(to: p(185, 209), control1: p(164, up), control2: p(185, up + 18))
            b.addCurve(to: p(122, 236), control1: p(185, 231), control2: p(156, 236)); b.addCurve(to: p(60, 215), control1: p(84, 236), control2: p(56, 230)); b.closeSubpath()
            dress(b); leg(p(154, 214), p(126, 230), B.leg * 1.05, 12)
        default:
            let d: CGFloat = stance == .quadNod ? 3 : 0
            tail(p(175, T + 16 + d), -4)
            leg(p(147, L - 20 + d), p(144 - run, 230), B.leg * 1.05, far: true); leg(p(104, L - 18 + d), p(107 + run, 230), B.leg * 0.95, far: true)
            if B.hide == .bristles || B.hide == .spikes { ridge(&c, T, d) }
            let b = barrel(T, L, d, breath); dress(b); badge(&c, p(118, H + d))
            leg(p(161, L - 22 + d), p(163 + run, 230), B.leg * 1.2); leg(p(86, L - 18 + d), p(84 - run, 230), B.leg)
            neck(p(88, T + 24 + d))
        }
    }

    /// The body from the side: chest, back, rump and belly.
    private func barrel(_ T: CGFloat, _ L: CGFloat, _ d: CGFloat, _ breath: CGFloat) -> Path {
        let B = build, H = (T + L) / 2 + d, t = T + d - breath, l = L + d * 0.6
        var b = Path(); b.move(to: p(63, H + 2)); b.addCurve(to: p(96, t - B.hump), control1: p(62, t + 10 - B.hump * 0.5), control2: p(76, t - B.hump))
        b.addCurve(to: p(152, t + 1), control1: p(116, t - B.hump), control2: p(132, t + 2)); b.addCurve(to: p(179, H - 1), control1: p(170, t), control2: p(179, t + 12))
        b.addCurve(to: p(152, l - B.tuck), control1: p(179, H + (l - H) * 0.62), control2: p(168, l - B.tuck)); b.addCurve(to: p(94, l + 2), control1: p(134, l - B.tuck + 2), control2: p(114, l + 4)); b.addCurve(to: p(63, H + 2), control1: p(75, l), control2: p(63, l - 12)); b.closeSubpath()
        if B.dome > 0 { var h = Path(); h.move(to: p(94, t + 8)); h.addCurve(to: p(124, t - B.dome), control1: p(104, t + 2), control2: p(106, t - B.dome)); h.addCurve(to: p(156, t + 8), control1: p(142, t - B.dome), control2: p(144, t + 2)); h.closeSubpath(); b = b.union(h) }
        if B.arch > 0 { b = b.union(oval(p(124, H - B.arch / 2), 112, l - t + B.arch)) }
        if B.hide == .wool { b = b.union(fleece(p(121, H), 62, (l - t) / 2 + 1, 17)) }
        if B.hide == .pompons { b = b.union(fleece(p(90, H - 2), 31, (l - t) / 2 + 7, 13)) }
        return b
    }

    private func limbLine(_ a: P, _ b: P, _ d: P) -> Path { var q = Path(); q.move(to: a); q.addQuadCurve(to: d, control: b); return q }

    /// The curly outline of a fleece.
    private func fleece(_ o: P, _ rx: CGFloat, _ ry: CGFloat, _ n: Int) -> Path {
        var b = Path(); for i in 0..<n { let a = CGFloat(i) / CGFloat(n) * 2 * .pi; b = b.union(oval(p(o.x + cos(a) * (rx - 6), o.y + sin(a) * (ry - 4)), 24, 21)) }
        return b
    }

    /// A boar's bristles, along its back.
    private func ridge(_ c: inout GraphicsContext, _ T: CGFloat, _ d: CGFloat) {
        let B = build
        if B.hide == .spikes {
            for i in 0..<8 { let k = CGFloat(i) / 7, x = 82 + 86 * k, y = T + d - B.arch * sin(.pi * k) * 0.9 + 7 + (k > 0.85 ? 5 : 0)
                var h = Path(); h.move(to: p(x - 7, y)); h.addQuadCurve(to: p(x + 5, y - 19), control: p(x - 3, y - 12)); h.addQuadCurve(to: p(x + 8, y), control: p(x + 8, y - 8)); h.closeSubpath(); volume(&c, h, Color(hex: B.hair[0]), Color(hex: B.hair[1]), Color(hex: B.hair[2]), rim: 2.2) }
            return
        }
        for i in 0..<15 {
            let k = CGFloat(i) / 14, x = 84 + 74 * k, y = T + d - B.hump * (1 - min(1, k * 1.7)) + 4
            var h = Path(); h.move(to: p(x - 5, y + 6)); h.addQuadCurve(to: p(x + 7, y - 9 + 4 * k), control: p(x - 2, y - 5)); h.addQuadCurve(to: p(x + 6, y + 6), control: p(x + 6, y)); h.closeSubpath()
            volume(&c, h, Color(hex: B.hair[0]), Color(hex: B.hair[1]), Color(hex: B.hair[2]), rim: 1.6)
        }
    }

    /// The markings of its coat.
    private func hide(_ c: inout GraphicsContext, _ b: Path, neck: Bool) {
        switch build.hide {
        case .bristles:
            var h = Path(); for i in 0..<34 { let x = 70 + CGFloat((i * 37) % 108), y = build.top + 6 + CGFloat((i * 23) % 50); h.move(to: p(x, y)); h.addLine(to: p(x + 5, y + 4)) }
            c.drawLayer { l in l.clip(to: b); l.stroke(h, with: .color(coat.dark.opacity(0.32)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round)) }
        case .stripes:
            c.drawLayer { l in l.clip(to: b); let ink = GraphicsContext.Shading.color(Color(hex: 0x1E1E22))
                if neck { for i in 0..<9 { l.fill(oval(p(82, head.at.y + 8 + CGFloat(i) * 9.5), 60, 4.6, -20), with: ink) } }
                else { for i in 0..<9 { let x = 76 + CGFloat(i) * 12.5, t = build.top - 6, k = build.low
                    var q = Path(); q.move(to: p(x - 3.6, t)); q.addQuadCurve(to: p(x - 1 - CGFloat(i % 2) * 3, k - 9), control: p(x + 7, (t + k) / 2)); q.addQuadCurve(to: p(x + 4, t), control: p(x + 13, (t + k) / 2)); q.closeSubpath(); l.fill(q, with: ink) } } }
        case .tiles:
            c.drawLayer { l in l.clip(to: b)
                let y0 = neck ? head.at.y + 4 : build.top - 4
                for j in 0..<(neck ? 8 : 5) { for i in 0..<9 {
                    let x = 60 + CGFloat(i) * 14.5 + (j % 2 == 0 ? 0 : 7), y = y0 + CGFloat(j) * 12.5, w = 11 + CGFloat((i * 3 + j) % 3), h = 9.5 + CGFloat((i + j * 2) % 3) * 0.8
                    l.fill(Path(roundedRect: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), cornerRadius: 3.6).applying(CGAffineTransform(translationX: x, y: y).rotated(by: CGFloat((i * 5 + j * 7) % 5 - 2) * 0.13).translatedBy(x: -x, y: -y)), with: .color(Color(hex: 0xA9621F).opacity(0.92)))
                } } }
        case .rosettes:
            c.drawLayer { l in l.clip(to: b)
                for j in 0..<5 { for i in 0..<11 { let x = 66 + CGFloat(i) * 11.5 + (j % 2 == 0 ? 0 : 5.5), y = build.top + 4 + CGFloat(j) * 10.5, k = CGFloat((i * 7 + j * 3) % 3)
                    l.fill(oval(p(x, y), 5.4 - k * 0.5, 4.4), with: .color(Color(hex: 0xB9741E))); l.stroke(oval(p(x, y), 6.6 - k * 0.6, 5.4).trimmedPath(from: 0.08, to: 0.86), with: .color(Color(hex: 0x3A230C)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, dash: [3.6, 2.4])) } } }
        case .silver:
            if !neck { let k = b.boundingRect; patch(&c, b, oval(p(k.midX + 18, k.minY + 8), k.width * 0.6, k.height * 0.6), 0xC9CACF, 7, 0.75) }
        case .spikes:
            let k = b.boundingRect; var g = Path(); for j in 0..<6 { for i in 0..<12 { let x = k.minX + CGFloat(i) * 10 + (j % 2 == 0 ? 0 : 5), y = k.minY + 8 + CGFloat(j) * 9; g.move(to: p(x - 3.4, y)); g.addQuadCurve(to: p(x + 3.4, y), control: p(x, y + 6)) } }
            if species?.emoji != "🦕" { c.drawLayer { l in l.clip(to: b); l.stroke(g, with: .color(coat.dark.opacity(0.28)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round)) } }
            else if !neck { c.drawLayer { l in l.clip(to: b); for i in 0..<9 { l.fill(oval(p(k.minX + 20 + CGFloat((i * 37) % 100), k.minY + 8 + CGFloat((i * 17) % 26)), 9, 7), with: .color(Color(hex: 0x23627A).opacity(0.5))) } } }
        case .scutes:
            if !neck { let k = b.boundingRect
                c.drawLayer { l in l.clip(to: b); for j in 0..<3 { for i in 0..<11 { let x = k.minX + 12 + CGFloat(i) * 10.4 + CGFloat(j % 2) * 5, y = k.minY + 9 + CGFloat(j) * 8; let q = oval(p(x, y), 8, 6); l.fill(q, with: .color(coat.dark.opacity(0.4))); l.fill(oval(p(x - 0.6, y - 1.2), 6, 3.6), with: .color(coat.light.opacity(0.75))) } } }
                for i in 0..<9 { let x = k.minX + 20 + CGFloat(i) * (k.width - 38) / 8; guard let top = stride(from: k.minY - 2, to: k.maxY, by: 1).first(where: { b.contains(p(x, $0)) }) else { continue }; var q = Path(); q.move(to: p(x - 6, top + 4)); q.addQuadCurve(to: p(x + 2, top - 7), control: p(x - 1, top - 3)); q.addQuadCurve(to: p(x + 6, top + 4), control: p(x + 6, top - 1)); q.closeSubpath(); volume(&c, q, Color(hex: build.hair[0]), Color(hex: build.hair[1]), Color(hex: build.hair[2]), rim: 1.6) } }
        case .bands:
            let k = b.boundingRect; c.drawLayer { l in l.clip(to: b); let ink = GraphicsContext.Shading.color(Color(hex: 0x146A34).opacity(0.85)); if neck { return }
                for i in 0..<9 { let x = k.minX + 22 + CGFloat(i) * 11.5; l.fill(oval(p(x, k.minY + 6), 5.4, k.height * 0.9, i % 2 == 0 ? 16 : -6), with: ink); l.fill(oval(p(x + 5.7, k.minY + 7), 4.4, 4.4), with: .color(Color(hex: 0xF0F07A))) } }
        case .shell:
            guard !neck else { return }
            let k = b.boundingRect, x0 = k.minX + 14, x1 = k.maxX + 3, y1 = k.minY + k.height * 0.7, top = k.minY - 13, m = (x0 + x1) / 2
            var q = Path(); q.move(to: p(x0 - 2, y1)); q.addCurve(to: p(m, top), control1: p(x0 + 2, top + 16), control2: p(m - 34, top)); q.addCurve(to: p(x1 + 2, y1), control1: p(m + 34, top), control2: p(x1 - 2, top + 16)); q.addQuadCurve(to: p(x0 - 2, y1), control: p(m, y1 + 11)); q.closeSubpath()
            volume(&c, q, Color(hex: 0x8CC492), Color(hex: 0x4F8F62), Color(hex: 0x1C4A2C), rim: 8)
            c.drawLayer { l in l.clip(to: q)
                for (x, y, w) in [(0.0, 0.42, 34.0), (-31.0, 0.5, 28.0), (31.0, 0.5, 28.0), (-16.0, 0.12, 25.0), (16.0, 0.12, 25.0), (-48.0, 0.85, 22.0), (-16.0, 0.92, 27.0), (16.0, 0.92, 27.0), (48.0, 0.85, 22.0)] {
                    let o = p(m + x, top + (y1 - top) * y); var h = Path(); for i in 0..<6 { let a = CGFloat(i) / 6 * 2 * .pi, v = p(o.x + cos(a) * w * 0.52, o.y + sin(a) * w * 0.44); i == 0 ? h.move(to: v) : h.addLine(to: v) }; h.closeSubpath()
                    l.fill(h, with: .linearGradient(Gradient(colors: [Color(hex: 0xA2D49A), Color(hex: 0x5FA070)]), startPoint: p(o.x, o.y - w * 0.4), endPoint: p(o.x, o.y + w * 0.4))); l.stroke(h, with: .color(Color(hex: 0x24573A).opacity(0.75)), style: StrokeStyle(lineWidth: 1.8, lineJoin: .round)) } }
            c.stroke(limbLine(p(x0 - 2, y1), p(m, y1 + 11), p(x1 + 2, y1)), with: .color(Color(hex: 0xD6E08C)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        case .skunk:
            if !neck { let k = b.boundingRect; c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 1.6)); l.fill(b.applying(CGAffineTransform(translationX: k.midX, y: k.minY).scaledBy(x: 1, y: 0.3).translatedBy(x: -k.midX, y: -k.minY)), with: .color(Color(hex: 0xF7EFE3))) } }
        case .plates:
            if !neck { c.drawLayer { l in l.clip(to: b); let k = b.boundingRect; var g = Path()
                for x in [102.0, 146.0] as [CGFloat] { g.move(to: p(x, k.minY - 2)); g.addQuadCurve(to: p(x + 2, k.maxY - 8), control: p(x + 11, k.midY)) }
                l.stroke(g, with: .color(coat.dark.opacity(0.35)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round)); l.stroke(g.applying(CGAffineTransform(translationX: 2.6, y: 0)), with: .color(coat.light.opacity(0.5)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round)) } }
        case .shaggy:
            let k = b.boundingRect; var h = Path()
            for i in 0..<46 { let x = k.minX + CGFloat((i * 37) % 100) / 100 * k.width, y = k.minY + 6 + CGFloat((i * 53) % 90) / 100 * k.height; h.move(to: p(x, y)); h.addQuadCurve(to: p(x + 1, y + 13), control: p(x + 4, y + 6)) }
            if !neck, k.maxY < 232 { for i in 0..<13 { let x = k.minX + k.width * (0.17 + 0.055 * CGFloat(i)); var f = Path(); f.move(to: p(x - 6, k.maxY - 9)); f.addQuadCurve(to: p(x + 1, k.maxY + 6 + CGFloat(i % 3) * 2), control: p(x - 4, k.maxY + 2)); f.addQuadCurve(to: p(x + 6, k.maxY - 9), control: p(x + 5, k.maxY)); f.closeSubpath(); c.fill(f, with: .linearGradient(Gradient(colors: [coat.base, coat.far]), startPoint: p(x, k.maxY - 9), endPoint: p(x, k.maxY + 7))) } }
            c.drawLayer { l in l.clip(to: b); l.stroke(h, with: .color(coat.dark.opacity(0.2)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round)) }
        case .quills:
            guard !neck else { return }
            // Soft plump spines, ring after ring, from its rump to its face
            let k = b.boundingRect, o = p(k.minX + k.width * 0.2, k.minY + k.height * 0.86)
            c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 1.5)); l.fill(oval(p(k.midX + 6, k.minY + k.height * 0.3), k.width * 1.02, k.height * 0.98), with: .color(Color(hex: build.hair[1]))) }
            for j in 0..<17 {
                let r = 118 - CGFloat(j) * 6.8, n = max(4, Int(r * 3.3 / 6.2))
                for i in 0...n {
                    let a = -CGFloat.pi * 1.02 + CGFloat.pi * 1.06 * (CGFloat(i) + (j % 2 == 0 ? 0 : 0.5)) / CGFloat(n), q = p(o.x + cos(a) * r, o.y + sin(a) * r)
                    guard b.contains(q), q.y < k.minY + k.height * (0.66 + 0.05 * sin((q.x - k.minX) / 9)) else { continue }
                    spine(&c, q, a + 0.12 + CGFloat((i * 5 + j * 3) % 5 - 2) * 0.07, 16, 6)
                }
            }
        case .pompons:
            guard !neck else { return }
            var h = Path(); for i in 0..<9 { let x = 74 + CGFloat((i * 13) % 34), y = build.top + 6 + CGFloat((i * 17) % 40); h.move(to: p(x, y)); h.addArc(center: p(x + 4, y), radius: 4, startAngle: .degrees(180), endAngle: .degrees(20), clockwise: true) }
            c.drawLayer { l in l.clip(to: b); l.stroke(h, with: .color(coat.dark.opacity(0.4)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round)) }
        case .wool:
            var h = Path(); for i in 0..<16 { let x = 76 + CGFloat((i * 41) % 92), y = (neck ? head.at.y + 12 : build.top + 6) + CGFloat((i * 19) % 46); h.move(to: p(x, y)); h.addArc(center: p(x + 4, y), radius: 4, startAngle: .degrees(180), endAngle: .degrees(20), clockwise: true) }
            c.drawLayer { l in l.clip(to: b); l.stroke(h, with: .color(coat.dark.opacity(0.42)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round)) }
        default: break
        }
    }

    /// What it holds in its mouth, before its muzzle is drawn over it.
    private func treat(_ c: inout GraphicsContext) {
        guard mouthful else { return }
        let gnaw = act == .eat ? ease : 0
        c.drawLayer { l in
            l.opacity = act == .prop ? Double(1 - ease) : 1
            l.translateBy(x: build.biteAt.x, y: build.biteAt.y); l.rotate(by: .degrees(Double(wave(6, 6) * gnaw) + Double(wave(1.3, 1.5))))
            switch species?.emoji {
            case "🦝": popcornBox(&l)
            case "🦡": evening ? lantern(&l) : blueberries(&l)
            case "🦨": rose(&l)
            case "🦫": birch(&l)
            case "🐘": peanuts(&l)
            case "🦣": season == .summer ? iceLolly(&l) : season == .spring || season == .autumn ? sunflower(&l) : firSprig(&l)
            case "🦏": leafyBranch(&l)
            case "🦛": if stance == .quadNod { l.translateBy(x: 0, y: -6) }; melon(&l)
            case "🐩": baguette(&l)
            case "🦔" where season == .christmas: candyCane(&l)
            case "🦔": if stance == .quadNod { l.translateBy(x: -10, y: -7); l.rotate(by: .degrees(16)) }; forage(&l)
            default: l.draw(Text(verbatim: build.treat).font(.system(size: build.bite)), at: .zero)
            }
        }
    }

    private enum Season { case christmas, winter, spring, summer, autumn }
    /// The season it lives in: by the month, or by what it wears in a picture.
    private var season: Season {
        var m = month
        if m == 0 { switch hat { case .santa, .topHat: m = 12; case .scarf, .bow: m = 1; case .flower, .starGlasses, .bowTie, .party: m = 4; case .sunglasses, .beret: m = 7; default: m = 10 } }
        return m == 12 ? .christmas : m < 3 ? .winter : m < 6 ? .spring : m < 9 ? .summer : .autumn
    }

    private func kernel(_ c: inout GraphicsContext, _ at: P, _ s: CGFloat, _ turn: CGFloat = 0) {
        for i in 0..<4 { let a = turn + CGFloat(i) * 1.7, o = p(at.x + cos(a) * s * 0.3, at.y + sin(a) * s * 0.26); volume(&c, oval(o, s * 0.62, s * 0.58), Color(hex: 0xFFFDF2), Color(hex: 0xFBE9B4), Color(hex: 0xC08F35), rim: s * 0.13) }
        c.fill(oval(at, s * 0.26, s * 0.2), with: .color(Color(hex: 0xE9A93A).opacity(0.75)))
    }

    /// Red and white stripes, full to the brim.
    private func popcornBox(_ c: inout GraphicsContext) {
        var b = Path(); b.move(to: p(-14, -7)); b.addLine(to: p(14, -7)); b.addLine(to: p(10, 19)); b.addQuadCurve(to: p(-10, 19), control: p(0, 21)); b.closeSubpath()
        for (x, y, z) in [(-9.0, -11.0, 11.0), (0.0, -13.0, 11.5), (9.0, -11.0, 11.0), (-5.0, -7.5, 10.0), (5.0, -7.5, 10.0), (-13.0, -7.0, 8.5), (13.0, -7.0, 8.5)] as [(CGFloat, CGFloat, CGFloat)] { kernel(&c, p(x, y), z, x) }
        volume(&c, b, .white, Color(hex: 0xF6EEE2), Color(hex: 0x9E8E80), rim: 2.6)
        c.drawLayer { l in l.clip(to: b); for i in [-2, 0, 2] as [CGFloat] { var q = Path(); q.move(to: p(i * 5.6 - 2.8, -8)); q.addLine(to: p(i * 5.6 + 2.8, -8)); q.addLine(to: p(i * 4.1 + 2, 21)); q.addLine(to: p(i * 4.1 - 2, 21)); q.closeSubpath(); l.fill(q, with: .linearGradient(Gradient(colors: [Color(hex: 0xF0404A), Color(hex: 0xBE1826)]), startPoint: p(0, -8), endPoint: p(0, 20))) } }
        c.stroke(b, with: .color(Color(hex: 0x8E2A2A).opacity(0.35)), lineWidth: 0.8)
    }

    /// A little lantern by its ring, for the walk home.
    private func lantern(_ c: inout GraphicsContext) {
        let gold = (Color(hex: 0xFFE9A0), Color(hex: 0xD99E2E), Color(hex: 0x6E4810)), glow = 0.62 + wave(5, 0.05) + wave(2.3, 0.06, 1)
        c.fill(oval(p(0, 10), 92, 92), with: .radialGradient(Gradient(colors: [Color(hex: 0xFFC94D).opacity(glow), Color(hex: 0xFFB02E).opacity(0)]), center: p(0, 10), startRadius: 3, endRadius: 45))
        c.stroke(oval(p(0, -7), 13, 13), with: .color(gold.2), lineWidth: 3); c.stroke(oval(p(0, -7), 13, 13), with: .color(gold.1), lineWidth: 1.7)
        let glass = Path(roundedRect: CGRect(x: -8, y: 1, width: 16, height: 18), cornerRadius: 4)
        c.fill(glass, with: .radialGradient(Gradient(colors: [.white, Color(hex: 0xFFE27A), Color(hex: 0xF79A22)]), center: p(0, 11), startRadius: 1, endRadius: 13))
        var f = Path(); f.move(to: p(0, 4 + wave(6, 0.8))); f.addQuadCurve(to: p(0, 16), control: p(6.5, 12)); f.addQuadCurve(to: p(0, 4 + wave(6, 0.8)), control: p(-6.5, 12)); c.fill(f, with: .color(Color(hex: 0xFF7A1A))); c.fill(oval(p(0, 13), 3.4, 5), with: .color(Color(hex: 0xFFF7C8)))
        for x in [-8, 8] as [CGFloat] { c.stroke(limbLine(p(x, 2), p(x, 10), p(x, 18)), with: .color(gold.2), lineWidth: 1.8) }
        var top = Path(); top.move(to: p(-10, 2)); top.addQuadCurve(to: p(0, -4.5), control: p(-7, -3)); top.addQuadCurve(to: p(10, 2), control: p(7, -3)); top.closeSubpath(); volume(&c, top, gold.0, gold.1, gold.2, rim: 1.6)
        volume(&c, Path(roundedRect: CGRect(x: -10, y: 17.5, width: 20, height: 4.5), cornerRadius: 2), gold.0, gold.1, gold.2, rim: 1.4)
    }

    private func leaf(_ c: inout GraphicsContext, _ o: P, _ deg: Double, _ n: CGFloat, _ k: [UInt32] = [0x9BD65A, 0x4E9E34, 0x23561C]) {
        c.drawLayer { l in l.translateBy(x: o.x, y: o.y); l.rotate(by: .degrees(deg))
            var q = Path(); q.move(to: .zero); q.addQuadCurve(to: p(n, 0), control: p(n * 0.45, -n * 0.48)); q.addQuadCurve(to: .zero, control: p(n * 0.45, n * 0.48)); q.closeSubpath()
            volume(&l, q, Color(hex: k[0]), Color(hex: k[1]), Color(hex: k[2]), rim: 1.6); l.stroke(limbLine(p(1, 0), p(n * 0.5, 0), p(n * 0.85, 0)), with: .color(Color(hex: k[2]).opacity(0.55)), lineWidth: 0.9) }
    }

    /// A branch heavy with ripe blueberries.
    private func blueberries(_ c: inout GraphicsContext) {
        c.stroke(limbLine(p(10, -12), p(-4, -6), p(-16, 8)), with: .color(Color(hex: 0x5E4426)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        leaf(&c, p(-2, -5), 60, 15); leaf(&c, p(-9, -1), 195, 16); leaf(&c, p(2, -8), -10 + 180, 13); leaf(&c, p(4, -9), 20, 14)
        for (x, y, z) in [(-15.0, 11.0, 11.5), (-5.0, 8.0, 12.5), (6.0, 3.0, 11.0), (-10.0, 17.5, 11.0), (1.0, 16.0, 11.0)] as [(CGFloat, CGFloat, CGFloat)] {
            volume(&c, oval(p(x, y), z, z), Color(hex: 0x8FA8F2), Color(hex: 0x3F55B8), Color(hex: 0x18215E), rim: 3)
            for i in 0..<5 { let a = CGFloat(i) * 1.2566 - 0.4; c.fill(oval(p(x + 1 + cos(a) * 1.7, y + 1.4 + sin(a) * 1.7), 1.9, 1.9), with: .color(Color(hex: 0x141B4C))) }
            c.fill(oval(p(x - z * 0.22, y - z * 0.26), z * 0.28, z * 0.18, -30), with: .color(.white.opacity(0.85)))
        }
    }

    /// A rose between its teeth.
    private func rose(_ c: inout GraphicsContext) {
        c.stroke(limbLine(p(-22, -8), p(0, -11), p(27, -4)), with: .color(Color(hex: 0x2C6A26)), style: StrokeStyle(lineWidth: 3.2, lineCap: .round)); c.stroke(limbLine(p(-22, -8.6), p(0, -11.6), p(27, -4.6)), with: .color(Color(hex: 0x6DB84A)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        leaf(&c, p(13, -8), 48, 15); leaf(&c, p(17, -7), -38, 13); leaf(&c, p(-13, -8), 95, 12)
        let o = p(-25, -8), red = (Color(hex: 0xFF7A8E), Color(hex: 0xDB2146), Color(hex: 0x6E0B20))
        for i in 0..<5 { let a = CGFloat(i) * 1.2566 - 0.5; volume(&c, oval(p(o.x + cos(a) * 6, o.y + sin(a) * 6), 14, 13, Double(a) * 57), red.0, red.1, red.2, rim: 2.4) }
        volume(&c, oval(o, 14, 13.5), red.0, red.1, red.2, rim: 2.6)
        var w = Path(); w.move(to: p(o.x - 4.5, o.y + 0.5)); w.addQuadCurve(to: p(o.x + 4, o.y - 1), control: p(o.x - 1, o.y - 7)); w.addQuadCurve(to: p(o.x - 1.6, o.y + 2.2), control: p(o.x + 3.5, o.y + 4.5)); w.addQuadCurve(to: p(o.x + 1, o.y - 1.6), control: p(o.x - 2.6, o.y - 1.6))
        c.stroke(w, with: .color(red.2.opacity(0.75)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
    }

    /// A birch log, already well nibbled.
    private func birch(_ c: inout GraphicsContext) {
        c.stroke(limbLine(p(20, -10), p(28, -18), p(36, -20)), with: .color(Color(hex: 0x8C7A62)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round)); leaf(&c, p(34, -20), -35, 14); leaf(&c, p(30, -18), 35, 14); leaf(&c, p(27, -16), -95, 12)
        var b = Path(roundedRect: CGRect(x: -34, y: -14, width: 68, height: 15), cornerRadius: 6)
        for x in [-13, -8.5] as [CGFloat] { b = b.subtracting(oval(p(x, 2.5), 6.5, 7)) }
        volume(&c, b, Color(hex: 0xFFFEFA), Color(hex: 0xEFE7DA), Color(hex: 0x85786A), rim: 3)
        for (x, y, w) in [(-22.0, -9.0, 8.0), (-2.0, -3.5, 7.0), (12.0, -8.5, 9.0), (21.0, -3.0, 6.0), (-27.0, -4.0, 5.0), (4.0, -10.5, 5.0)] as [(CGFloat, CGFloat, CGFloat)] { c.fill(oval(p(x, y), w, 1.9), with: .color(Color(hex: 0x3A332C).opacity(0.85))) }
        volume(&c, oval(p(-33, -6.5), 8.5, 14.5), Color(hex: 0xFBE3B4), Color(hex: 0xE3B878), Color(hex: 0x86602F), rim: 1.8); c.stroke(oval(p(-33, -6.5), 4, 7.5), with: .color(Color(hex: 0xA87842)), lineWidth: 1); c.fill(oval(p(-33, -6.5), 1.6, 2.6), with: .color(Color(hex: 0xA87842)))
    }

    private func candyCane(_ c: inout GraphicsContext) {
        let q = limb([p(23, -5), p(2, -7), p(-20, -8), p(-33, -3), p(-33, 9), p(-22, 12)]) { _ in 4.2 }
        volume(&c, q, .white, Color(hex: 0xFBF4F0), Color(hex: 0xA98C88), rim: 1.8)
        c.drawLayer { l in l.clip(to: q); for i in 0..<10 { var k = Path(); let x = -42 + CGFloat(i) * 7; k.move(to: p(x, 18)); k.addLine(to: p(x + 11, -16)); l.stroke(k, with: .color(Color(hex: 0xDE2436)), lineWidth: 3) } }
    }

    /// The beaver at work: a yellow helmet.
    private func hardHat(_ c: inout GraphicsContext) {
        let y = (Color(hex: 0xFFF09A), Color(hex: 0xFFC21F), Color(hex: 0x9A6205))
        c.drawLayer { l in l.translateBy(x: 0, y: -21); l.rotate(by: .degrees(-5))
            var d = Path(); d.move(to: p(-23, 0)); d.addCurve(to: p(0, -23), control1: p(-23, -15), control2: p(-13, -23)); d.addCurve(to: p(23, 0), control1: p(13, -23), control2: p(23, -15)); d.closeSubpath(); volume(&l, d, y.0, y.1, y.2, rim: 5)
            volume(&l, Path(roundedRect: CGRect(x: -4, y: -25.5, width: 8, height: 24), cornerRadius: 4), y.0, y.1, y.2, rim: 1.8)
            for x in [-13, 13] as [CGFloat] { l.stroke(limbLine(p(x, -2), p(x * 1.02, -11), p(x * 0.7, -17)), with: .color(y.2.opacity(0.55)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round)) }
            volume(&l, Path(roundedRect: CGRect(x: -29, y: -3, width: 58, height: 7), cornerRadius: 3.5), y.0, y.1, y.2, rim: 2.2)
            l.fill(oval(p(-11, -14), 5, 9, 32), with: .color(.white.opacity(0.7))) }
    }

    /// The mammoth is at home in winter: snow stays on it.
    private var snowed: Bool { species?.emoji == "🦣" && (season == .winter || season == .christmas) }

    private func snow(_ c: inout GraphicsContext, _ b: Path) {
            let k = b.boundingRect
            func top(_ x: CGFloat) -> CGFloat { var y = k.minY; while y < k.maxY, !b.contains(p(x, y)) { y += 1 }; return y }
            // Fresh snow, lying on its back in soft heaps
            var w = Path()
            for (f, z, h) in [(0.35, 17, 9), (0.45, 25, 12), (0.58, 28, 13), (0.7, 26, 12), (0.8, 21, 10), (0.88, 14, 7)] as [(CGFloat, CGFloat, CGFloat)] { let x = k.minX + k.width * f; w = w.union(oval(p(x, top(x) - 1), z, h, Double(f - 0.5) * 62)) }
            volume(&c, w, .white, Color(hex: 0xF1F7FF), Color(hex: 0x9DB9D8), rim: 3)
            for (x, y) in [(0.66, 21.0), (0.8, 25.0), (0.74, 34.0), (0.9, 27.0)] as [(CGFloat, CGFloat)] { let q = k.minX + k.width * x; volume(&c, oval(p(q, top(q) + y), 6, 4.6), .white, Color(hex: 0xF1F7FF), Color(hex: 0x9DB9D8), rim: 1.2) }
    }

    /// The colour of the poodle's pompons: pink in spring, sky blue in summer, apricot in autumn, white in winter.
    private var puffs: (Color, Color, Color) {
        switch season {
        case .spring: return (Color(hex: 0xFFF1F6), Color(hex: 0xFBC6DA), Color(hex: 0xB8708F))
        case .summer: return (Color(hex: 0xF0FAFF), Color(hex: 0xBFE1F8), Color(hex: 0x6592B5))
        case .autumn: return (Color(hex: 0xFFF5E8), Color(hex: 0xF9CFA4), Color(hex: 0xB47C48))
        default: return (.white, Color(hex: 0xECECEF), Color(hex: 0x9A9BA5))
        }
    }

    /// Behind the animal: the sun the rooster calls up, the puddle the duck jumps in.
    private func behind(_ c: inout GraphicsContext) {
        if pecks, act == .eat { c.drawLayer { l in l.opacity = Double(ease); seeds(&l) } }
        guard let since = after, since < 4, act == .leap || species?.emoji == "🦆" else { return }
        let k = CGFloat(min(1, since / 0.7)), rise = 1 - (1 - k) * (1 - k)
        switch species?.emoji {
        case "🐓":
            let o = p(128, 176 - 62 * rise)
            c.drawLayer { l in
                l.opacity = Double(min(1, k * 2)); l.fill(oval(o, 150, 150), with: .radialGradient(Gradient(colors: [Color(hex: 0xFFD75E).opacity(0.6), Color(hex: 0xFFB13B).opacity(0)]), center: o, startRadius: 10, endRadius: 75))
                for i in 0..<14 { let a = CGFloat(i) * .pi / 7 + CGFloat(since) * 0.35, r: CGFloat = i % 2 == 0 ? 60 : 53; var q = Path(); q.move(to: p(o.x + cos(a - 0.1) * 43, o.y + sin(a - 0.1) * 43)); q.addLine(to: p(o.x + cos(a) * r, o.y + sin(a) * r)); q.addLine(to: p(o.x + cos(a + 0.1) * 43, o.y + sin(a + 0.1) * 43)); q.closeSubpath(); l.fill(q, with: .color(Color(hex: 0xFFC23D))) }
                volume(&l, oval(o, 80, 80), Color(hex: 0xFFF0A0), Color(hex: 0xFFCB45), Color(hex: 0xF08A1E), rim: 7)
            }
        case "🦆":
            let w = 60 + 70 * rise
            c.opacity = Double(min(1, 4 - since)); defer { c.opacity = 1 }
            volume(&c, oval(p(124, 234), w, w * 0.14), Color(hex: 0xBDE8FF), Color(hex: 0x6CBDF0), Color(hex: 0x2A78B8), rim: 2.4); c.stroke(oval(p(124, 234), w * 0.62, w * 0.075), with: .color(.white.opacity(0.7)), lineWidth: 1)
        default: break
        }
    }
    private func chick(_ c: inout GraphicsContext, _ at: P, _ k: CGFloat, sleepy: Bool) {
        c.drawLayer { l in
            l.translateBy(x: at.x, y: at.y); l.scaleBy(x: k, y: k); let y = (Color(hex: 0xFFF6B0), Color(hex: 0xFFDB4F), Color(hex: 0xC48A12)), o = (Color(hex: 0xFFB65A), Color(hex: 0xF08A1E), Color(hex: 0x94480A))
            if !sleepy { var g = Path(); for x in [-2.6, 3] as [CGFloat] { g.move(to: p(x, -4)); g.addLine(to: p(x, 0)); g.addLine(to: p(x - 3, 0.6)) }; l.stroke(g, with: .color(o.1), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)) }
            let d: CGFloat = sleepy ? 3.4 : 0
            volume(&l, oval(p(2, -8 + d), 18, 14.5), y.0, y.1, y.2, rim: 2.6); volume(&l, oval(p(6, -9 + d), 9, 6.4, 14), y.0, Color(hex: 0xF7C634), y.2, rim: 1.6); volume(&l, oval(p(-4.6, -16 + d * 1.6), 14, 13), y.0, y.1, y.2, rim: 2.4)
            var b = Path(); b.move(to: p(-10, -17.4 + d * 1.6)); b.addLine(to: p(-15, -15 + d * 1.6)); b.addLine(to: p(-10, -13.4 + d * 1.6)); b.closeSubpath(); volume(&l, b, o.0, o.1, o.2, rim: 1)
            if sleepy { l.stroke(limbLine(p(-9, -17 + d * 1.6), p(-7, -15 + d * 1.6), p(-5, -17 + d * 1.6)), with: .color(Color(hex: 0x3A2410)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round)) } else { l.fill(oval(p(-7, -17.6), 3.4, 4), with: .color(Color(hex: 0x24160A))); l.fill(oval(p(-7.7, -18.5), 1.4, 1.5), with: .color(.white)) }
        }
    }
    private func egg(_ c: inout GraphicsContext, _ at: P, _ deg: Double, _ k: [UInt32], bands: UInt32? = nil) {
        c.drawLayer { l in
            l.translateBy(x: at.x, y: at.y); l.rotate(by: .degrees(deg))
            var q = Path(); q.move(to: p(0, -8.6)); q.addCurve(to: p(6.8, 2), control1: p(4, -8.6), control2: p(6.8, -2.6)); q.addCurve(to: p(-6.8, 2), control1: p(6.8, 9.6), control2: p(-6.8, 9.6)); q.addCurve(to: p(0, -8.6), control1: p(-6.8, -2.6), control2: p(-4, -8.6)); q.closeSubpath()
            volume(&l, q, Color(hex: k[0]), Color(hex: k[1]), Color(hex: k[2]), rim: 2.4)
            if let b = bands { l.drawLayer { n in n.clip(to: q); var z = Path(); z.move(to: p(-8, 1)); for i in 0..<9 { z.addLine(to: p(-8 + CGFloat(i) * 2, i % 2 == 0 ? 1 : -1.6)) }; n.stroke(z, with: .color(Color(hex: b)), lineWidth: 1.4); for x in [-4, 0, 4] as [CGFloat] { n.fill(oval(p(x, 4.4), 2, 2), with: .color(Color(hex: b))) } } }
            l.fill(oval(p(-2.4, -3.6), 2.6, 3.8, 20), with: .color(.white.opacity(0.75)))
        }
    }
    private func sparkle(_ c: inout GraphicsContext, _ o: P, _ z: CGFloat, _ k: UInt32) {
        var g = Path(); g.move(to: p(o.x, o.y - z)); for (dx, dy) in [(0.22, -0.22), (1, 0), (0.22, 0.22), (0, 1), (-0.22, 0.22), (-1, 0), (-0.22, -0.22)] as [(CGFloat, CGFloat)] { g.addLine(to: p(o.x + dx * z, o.y + dy * z)) }; g.closeSubpath(); c.fill(g, with: .color(Color(hex: k)))
    }
    private func peanuts(_ c: inout GraphicsContext) {
        for (x, y, a) in [(-5.0, 5.0, -34.0), (6.0, 3.0, 28.0)] as [(CGFloat, CGFloat, Double)] { c.drawLayer { l in
            l.translateBy(x: x, y: y); l.rotate(by: .degrees(a))
            var q = Path(); q.move(to: p(0, -13)); q.addCurve(to: p(4.6, 0), control1: p(9, -13), control2: p(7.4, -4)); q.addCurve(to: p(0, 14), control1: p(9.6, 5), control2: p(9, 14)); q.addCurve(to: p(-4.6, 0), control1: p(-9, 14), control2: p(-9.6, 5)); q.addCurve(to: p(0, -13), control1: p(-7.4, -4), control2: p(-9, -13)); q.closeSubpath()
            volume(&l, q, Color(hex: 0xFBDFA6), Color(hex: 0xE2B469), Color(hex: 0x8E6226), rim: 3)
            l.drawLayer { k in k.clip(to: q); var g = Path(); for x in [-3.4, 0, 3.4] as [CGFloat] { g.move(to: p(x, -11)); g.addQuadCurve(to: p(x, 12), control: p(x * 0.3, 0)) }; for y in [-7.5, 4, 8.5] as [CGFloat] { g.move(to: p(-6, y)); g.addQuadCurve(to: p(6, y), control: p(0, y + 2.4)) }; k.stroke(g, with: .color(Color(hex: 0x9A6B2C).opacity(0.5)), lineWidth: 0.9) }
        } }
    }
    private func sunflower(_ c: inout GraphicsContext) {
        let g = (Color(hex: 0x9BDB6B), Color(hex: 0x4FA53A), Color(hex: 0x1F5B1E))
        c.stroke(limbLine(p(0, 0), p(3, 12), p(-2, 22)), with: .color(g.1), style: StrokeStyle(lineWidth: 3, lineCap: .round)); volume(&c, oval(p(7, 16), 13, 6, -24), g.0, g.1, g.2, rim: 1.6)
        for ring in 0..<2 { for i in 0..<12 { let a = (CGFloat(i) + CGFloat(ring) * 0.5) * .pi / 6, r: CGFloat = ring == 0 ? 11 : 9.4; volume(&c, oval(p(cos(a) * r, sin(a) * r), 10, 5.4, Double(a) * 180 / .pi), Color(hex: 0xFFE873), Color(hex: ring == 0 ? 0xF7AE1D : 0xFFC928), Color(hex: 0xB0700A), rim: 1.2) } }
        volume(&c, oval(p(0, 0), 14, 14), Color(hex: 0x9A5F30), Color(hex: 0x663512), Color(hex: 0x331603), rim: 2.6)
        for i in 0..<10 { let a = CGFloat(i) * 2.4, r = 1.6 * sqrt(CGFloat(i)); c.fill(oval(p(cos(a) * r, sin(a) * r), 1.3, 1.3), with: .color(Color(hex: 0xE9B45C).opacity(0.75))) }
    }
    private func iceLolly(_ c: inout GraphicsContext) {
        volume(&c, Path(roundedRect: CGRect(x: -2.6, y: -12, width: 5.2, height: 16), cornerRadius: 2.4), Color(hex: 0xF7DFB2), Color(hex: 0xDDB87C), Color(hex: 0x94703A), rim: 1.4)
        let q = Path(roundedRect: CGRect(x: -9, y: -1, width: 18, height: 26), cornerRadius: 8.5)
        volume(&c, q, Color(hex: 0xFF9DBB), Color(hex: 0xF2588A), Color(hex: 0x9A1F4E), rim: 3)
        c.drawLayer { l in l.clip(to: q); l.fill(Path(CGRect(x: -10, y: 8, width: 20, height: 8)), with: .color(Color(hex: 0xFFE27A).opacity(0.95))); l.fill(Path(CGRect(x: -10, y: 16, width: 20, height: 12)), with: .color(Color(hex: 0x6FC6F2).opacity(0.95))); l.fill(Path(roundedRect: CGRect(x: -6, y: 2, width: 3, height: 17), cornerRadius: 1.5), with: .color(.white.opacity(0.55))) }
        let k = CGFloat((t * 0.4).truncatingRemainder(dividingBy: 1)); c.fill(oval(p(3, 26 + 9 * k * k), 3, 4), with: .color(Color(hex: 0x6FC6F2).opacity(Double(1 - k))))
    }
    private func firSprig(_ c: inout GraphicsContext) {
        c.stroke(limbLine(p(-3, -6), p(0, 8), p(6, 22)), with: .color(Color(hex: 0x7A4A22)), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
        for i in 0..<7 { let y = -3 + CGFloat(i) * 3.8, x = y * 0.2 + (y > 8 ? (y - 8) * 0.25 : 0); for s in [-1, 1] as [CGFloat] { let a = CGFloat.pi / 2 - s * (0.95 - CGFloat(i) * 0.07), n = 17 - CGFloat(i) * 1.1; leaf(&c, p(x, y), Double(a) * 180 / .pi, n, i % 2 == 0 ? [0x7CC47A, 0x2E8A48, 0x0F4A24] : [0x5FAE66, 0x21713B, 0x0B3A1C]) } }
        for (x, y) in [(-4.0, 1.0), (2.5, 3.0), (-1.0, 6.5)] as [(CGFloat, CGFloat)] { volume(&c, oval(p(x, y), 6.4, 6.4), Color(hex: 0xFF8A80), Color(hex: 0xDF2A35), Color(hex: 0x7E0A18), rim: 1.4) }
    }
    private func leafyBranch(_ c: inout GraphicsContext) {
        c.stroke(limbLine(p(-29, 2), p(0, -5), p(31, 3)), with: .color(Color(hex: 0x7A4E2A)), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
        for (x, y, a, n) in [(-29.0, 1.0, 196.0, 17.0), (-23.0, 0.0, 122.0, 18.0), (-12.0, -1.5, 74.0, 20.0), (0.0, -2.0, 104.0, 18.0), (12.0, -1.0, 62.0, 20.0), (22.0, 1.0, 108.0, 17.0), (30.0, 3.0, 14.0, 18.0), (26.0, 1.0, -48.0, 14.0), (-24.0, 0.0, 238.0, 14.0)] as [(CGFloat, CGFloat, Double, CGFloat)] { leaf(&c, p(x, y), a, n, [0xB4E67C, 0x5DB143, 0x24661F]) }
    }
    private func melon(_ c: inout GraphicsContext) {
        func half(_ r: CGFloat) -> Path { var q = Path(); q.move(to: p(-r, -5)); q.addCurve(to: p(r, -5), control1: p(-r * 0.92, r * 1.18 - 5), control2: p(r * 0.92, r * 1.18 - 5)); q.closeSubpath(); return q }
        c.rotate(by: .degrees(-7))
        volume(&c, half(26), Color(hex: 0x6CC06A), Color(hex: 0x2C8A45), Color(hex: 0x0F4A22), rim: 2.6); c.fill(half(22.6), with: .color(Color(hex: 0xEFF9D8)))
        volume(&c, half(20.6), Color(hex: 0xFF8A86), Color(hex: 0xF4434F), Color(hex: 0xB5192E), rim: 3)
        for (x, y) in [(-12.0, 0.0), (-4.5, 3.5), (4.5, 3.5), (12.0, 0.0), (0.0, 9.0)] as [(CGFloat, CGFloat)] { c.fill(oval(p(x, y), 2.5, 3.8), with: .color(Color(hex: 0x3A1512))) }
    }
    private func baguette(_ c: inout GraphicsContext) {
        c.rotate(by: .degrees(-8))
        let q = Path(roundedRect: CGRect(x: -35, y: -6.5, width: 72, height: 13), cornerRadius: 6.5)
        volume(&c, q, Color(hex: 0xF9D08C), Color(hex: 0xDA9A48), Color(hex: 0x86501A), rim: 3.4)
        c.drawLayer { l in l.clip(to: q); for x in [-26, -14, -2, 10, 22] as [CGFloat] { l.fill(oval(p(x + 2, -0.8), 12, 4.4, -38), with: .color(Color(hex: 0xFFEBC2))); l.stroke(limbLine(p(x - 3, 3.4), p(x + 3, 1.6), p(x + 7, -4)), with: .color(Color(hex: 0x9A5F20).opacity(0.65)), lineWidth: 1) } }
    }

    /// The small bird that lives on the rhino's back; it takes off when the rhino jumps.
    private func oxpecker(_ c: inout GraphicsContext, _ at: P, flying: Bool) {
        c.drawLayer { l in
            l.translateBy(x: at.x, y: at.y)
            let tone = (Color(hex: 0xA5D8FF), Color(hex: 0x4C9BE0), Color(hex: 0x1B4E86))
            volume(&l, oval(p(11, -5), 13, 5, -24), tone.1, Color(hex: 0x2F78BC), tone.2, rim: 1.4)
            if !flying { var g = Path(); for x in [-2, 2.5] as [CGFloat] { g.move(to: p(x, -2)); g.addLine(to: p(x, 2)) }; l.stroke(g, with: .color(Color(hex: 0xE08A1E)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round)) }
            volume(&l, oval(p(0, -9), 18, 15.5, -8), tone.0, tone.1, tone.2, rim: 2.6); l.fill(oval(p(-2.4, -6.4), 11, 8.6), with: .color(Color(hex: 0xFFF1DA).opacity(0.95)))
            if flying { for s in [-1, 1] as [CGFloat] { volume(&l, oval(p(2 + s * 5, -19 + s * 1.5), 7.5, 17, Double(s) * 24 + Double(wave(20, 16))), tone.0, tone.1, tone.2, rim: 1.8) } } else { volume(&l, oval(p(4.4, -9), 9.5, 7.5, -14), tone.1, Color(hex: 0x2F78BC), tone.2, rim: 1.6) }
            var b = Path(); b.move(to: p(-8, -13)); b.addLine(to: p(-13.6, -10.6)); b.addLine(to: p(-7.6, -9)); b.closeSubpath(); volume(&l, b, Color(hex: 0xFF9C5E), Color(hex: 0xF0602E), Color(hex: 0x9A2E0C), rim: 1)
            if asleep { l.stroke(limbLine(p(-6.4, -12.4), p(-4.6, -10.6), p(-2.8, -12.4)), with: .color(Color(hex: 0x14283C)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round)) } else { l.fill(oval(p(-4.6, -12.4), 4, 4.6), with: .color(Color(hex: 0x14202C))); l.fill(oval(p(-5.3, -13.4), 1.6, 1.7), with: .color(.white)) }
        }
    }
    /// A yellow bath duck.
    private func bathDuck(_ c: inout GraphicsContext, _ at: P, _ k: CGFloat = 1) {
        c.drawLayer { l in
            l.translateBy(x: at.x, y: at.y); l.scaleBy(x: k, y: k); let y = (Color(hex: 0xFFF39A), Color(hex: 0xFFD02E), Color(hex: 0xB87C08))
            var b = Path(); b.move(to: p(-10, -7)); b.addCurve(to: p(3, 0), control1: p(-11, -1), control2: p(-4, 0)); b.addCurve(to: p(14, -12), control1: p(11, 0), control2: p(14, -5)); b.addCurve(to: p(3, -9), control1: p(10, -9), control2: p(7, -10)); b.addCurve(to: p(-10, -7), control1: p(-1, -9), control2: p(-7, -11)); b.closeSubpath()
            volume(&l, b, y.0, y.1, y.2, rim: 2.4); volume(&l, oval(p(-4, -14), 14, 13), y.0, y.1, y.2, rim: 2.4); volume(&l, oval(p(4.5, -5), 9, 5.4, -16), y.0, Color(hex: 0xF9BE14), y.2, rim: 1.4)
            volume(&l, oval(p(-11, -12.4), 7, 3.8, 6), Color(hex: 0xFFB071), Color(hex: 0xF4752A), Color(hex: 0x9C3D08), rim: 1); l.fill(oval(p(-5.4, -15.4), 2.8, 3.4), with: .color(Color(hex: 0x241408))); l.fill(oval(p(-6, -16.2), 1.1, 1.2), with: .color(.white))
        }
    }
    private func bubble(_ c: inout GraphicsContext, _ o: P, _ d: CGFloat, _ a: Double) {
        c.fill(oval(o, d, d), with: .radialGradient(Gradient(colors: [Color(hex: 0xCFF1FF).opacity(0.1 * a), Color(hex: 0xBFE6FF).opacity(0.55 * a)]), center: o, startRadius: d * 0.15, endRadius: d * 0.5))
        c.stroke(oval(o, d, d), with: .color(.white.opacity(0.75 * a)), lineWidth: 0.9); c.fill(oval(p(o.x - d * 0.2, o.y - d * 0.22), d * 0.24, d * 0.18, -30), with: .color(.white.opacity(0.95 * a)))
    }
    /// From a trunk held high: water for the elephant, snow for the mammoth.
    private func shower(_ c: inout GraphicsContext, _ o: P, snow: Bool) {
        for i in 0..<22 { let k = CGFloat((since * 1.25 + Double(i) / 22).truncatingRemainder(dividingBy: 1)), v = CGFloat((i * 7) % 11) - 5, x = o.x + v * 9.5 * k, y = o.y - 46 * k + 92 * k * k, z: CGFloat = 4.4 + CGFloat(i % 3) * 1.8, a = Double(min(1, (1 - k) * 3))
            c.drawLayer { l in l.opacity = a; volume(&l, snow ? oval(p(x, y), z + 1.4, z + 1.4) : oval(p(x, y), z, z * 1.4, Double(v) * 7), .white, Color(hex: snow ? 0xF4F9FF : 0x8FD3FF), Color(hex: snow ? 0x9DB9D8 : 0x2F86CC), rim: 1.1) } }
    }

    /// What the seasons leave on a hedgehog: fairy lights, snow, blossom, strawberries, leaves and an apple.
    private func onQuills(_ c: inout GraphicsContext, _ b: Path) {
        let k = b.boundingRect
        func top(_ x: CGFloat) -> CGFloat { var y = k.minY; while y < k.maxY, !b.contains(p(x, y)) { y += 1 }; return y }
        let xs: [CGFloat] = [0.34, 0.45, 0.68, 0.79, 0.9].map { k.minX + k.width * $0 }
        switch season {
        case .winter:
            snow(&c, b)
        case .christmas:
            let col: [UInt32] = [0xFF4747, 0xFFD23F, 0x4BD06A, 0x55A8FF, 0xFF7BD0]
            for row in 0..<2 {
                let dy: CGFloat = row == 0 ? 9 : 30, n = 9; var wire = Path(), at: [P] = []
                for i in 0..<n { let x = k.minX + k.width * (0.3 + 0.61 * CGFloat(i) / CGFloat(n - 1)), q = p(x, min(k.maxY - 12, top(x) + dy + (i % 2 == 0 ? 0 : 4))); at.append(q); i == 0 ? wire.move(to: q) : wire.addLine(to: q) }
                c.stroke(wire, with: .color(Color(hex: 0x1F5B32)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                for (i, q) in at.enumerated() { let h = Color(hex: col[(i + row * 2) % 5]), on = 0.5 + 0.5 * sin(t * 2.6 + Double(i * 2 + row))
                    c.fill(oval(q, 20, 20), with: .radialGradient(Gradient(colors: [h.opacity(0.35 + 0.45 * on), h.opacity(0)]), center: q, startRadius: 1, endRadius: 10)); volume(&c, oval(p(q.x, q.y + 1.5), 6, 7.6), .white, h, h, rim: 1.2) }
            }
        default:
            let e: [String] = season == .spring ? ["🌸", "🌼", "🌸", "🌼", "🌸"] : season == .summer ? ["🍓", "🍒", "🍓", "🍒", "🍓"] : ["🍂", "🍁", "🍎", "🍁", "🍂"]
            for (i, x) in xs.enumerated() where i != 1 { c.drawLayer { l in l.translateBy(x: x, y: top(x) + 3 + (i == 3 ? 3 : 0)); l.rotate(by: .degrees([-24.0, -8, 6, 20, 38][i])); l.draw(Text(verbatim: e[i]).font(.system(size: e[i] == "🍎" ? 21 : 17)), at: .zero) } }
            for (i, q) in [(0.74, 27.0), (0.88, 25.0)].enumerated() { let x = k.minX + k.width * CGFloat(q.0); if top(x) + CGFloat(q.1) < k.maxY - 8 { c.draw(Text(verbatim: e[i]).font(.system(size: 14)), at: p(x, top(x) + CGFloat(q.1))) } }
        }
    }

    /// Around the animal: the raccoon's popcorn everywhere, the skunk's cloud of roses, the badger's lantern put down for the night.
    private func around(_ c: inout GraphicsContext) {
        switch species?.emoji {
        case "🦝":
            if act == .leap { for i in 0..<9 { let k = CGFloat(min(1, since / 0.95)), v = CGFloat(i) - 4, x = 62 + v * 15 * k, y = 172 - 105 * k + CGFloat(i % 3) * 9 + 150 * k * k; if k < 1 { kernel(&c, p(x, min(231, y)), 11, k * 6 + v) } } }
            else if mouthful {
                for (x, y, z) in [(190.0, 231.0, 11.0), (207.0, 233.0, 9.5), (221.0, 230.5, 11.0)] as [(CGFloat, CGFloat, CGFloat)] { kernel(&c, p(x, y), z, x) }
                let k = CGFloat((t * 0.45).truncatingRemainder(dividingBy: 1)); c.drawLayer { l in l.opacity = k > 0.85 ? Double((1 - k) / 0.15) : 1; kernel(&l, p(40 - 10 * k, min(231, 196 + 90 * k * k)), 10, k * 5) }
            }
        case "🦨" where act == .leap || act == .prop:
            for i in 0..<8 { let k = (since * 0.75 + Double(i) / 8).truncatingRemainder(dividingBy: 1), a = Double(i) * 2.4
                c.drawLayer { l in l.opacity = sin(k * .pi) * Double(act == .prop ? ease : 1); l.translateBy(x: 196 + CGFloat(cos(a)) * 26 * CGFloat(0.3 + k), y: 158 - 78 * CGFloat(k) + CGFloat(sin(a)) * 8); l.rotate(by: .degrees(sin(k * 5 + a) * 24)); l.draw(Text(verbatim: ["💗", "🌸", "💕", "🌹"][i % 4]).font(.system(size: 13 + 5 * CGFloat(i % 3))), at: .zero) } }
        case "🐓":
            if let a = after { feathers(&c, a, 9, [[0xFFFFFF, 0xEFECE4, 0x9C978C], [0xFF9A86, 0xE4503F, 0x8A1A14], [0xFFD98A, 0xF2A93A, 0x9A5E10]]) }
            if act == .leap { for i in 0..<6 { let k = (since * 0.7 + Double(i) / 6).truncatingRemainder(dividingBy: 1), x = 62 - CGFloat(k) * 48 + CGFloat(sin(k * 7 + Double(i))) * 6, y = 118 - CGFloat(k) * 42 + CGFloat(i % 3) * 13
                c.drawLayer { l in l.opacity = sin(k * .pi); l.translateBy(x: x, y: y); l.rotate(by: .degrees(sin(k * 6 + Double(i)) * 16)); l.draw(Text(verbatim: i % 2 == 0 ? "♪" : "♫").font(.system(size: 19 + CGFloat(i % 3) * 3, weight: .heavy, design: .rounded)).foregroundStyle(Color(hex: [0xFF6F61, 0xFF9F2E, 0xE85C9C][i % 3])), at: .zero) } } }
        case "🐔" where act != .sleep:
            let aside = after.map { CGFloat(max(0, min(1, $0 / 0.5, (6 - $0) / 0.5))) } ?? 0
            if let a = after { feathers(&c, a, 7, [[0xFFFDF5, 0xEFE4D0, 0xA0937A]]); hatching(&c, a) }
            // Her chicks: three in spring, one the rest of the year
            let n = season == .spring ? 3 : 1, hop = act == .leap ? abs(sin(since * 9)) : act == .walk ? abs(sin(since * 8)) * 0.35 : 0
            for i in 0..<n { chick(&c, p(n == 1 ? 208 + 17 * aside : [184 + 26 * aside, 205 + 16 * aside, 225 + 8 * aside][i], n == 1 ? 233 : [234.0, 232.0, 234.0][i] - CGFloat(hop) * (i == 1 ? 7 : 11)), n == 1 ? 1 : [0.92, 0.84, 0.92][i], sleepy: asleep) }
        case "🦃":
            if let a = after { feathers(&c, a, 16, season == .autumn ? [[0xF46A4A, 0xC93420, 0x6E1208], [0xFFA24E, 0xEC7420, 0x8A3A08], [0xFFD86A, 0xF2AE2A, 0x94600A]] : [[0xA86A56, 0x7A4132, 0x2A110C], [0xF6EFE2, 0xDCC9AC, 0x7A5A3A]]) }
        case "🦆":
            if let a = after { feathers(&c, a, 8, [[0xE4DEDD, 0xBFB8B7, 0x6C6564], [0x7FD98A, 0x2F9A4C, 0x0A3A18]]) }
            if act == .leap { for i in 0..<12 { let k = CGFloat((since * 1.3 + Double(i % 3) * 0.12).truncatingRemainder(dividingBy: 1)), v = CGFloat(i) - 5.5, x = 124 + v * (4 + 11 * k), y = 232 - (92 + CGFloat(i * 5 % 4) * 14) * k * (1 - abs(v) * 0.08) + 96 * k * k; if y < 234 { volume(&c, oval(p(x, y), 5.4 + CGFloat(i % 3), 7.4 + CGFloat(i % 3), Double(v) * 8), .white, Color(hex: 0x8FD3FF), Color(hex: 0x2F86CC), rim: 1.1) } } }
        case "🪿":
            if let a = after {
                feathers(&c, a, 10, [[0xFFFFFF, 0xF0EDE6, 0x9C978C]])
                if a > 0.15 { let (o, lean) = dropped(a); c.drawLayer { l in l.opacity = min(1, (6 - a) * 2)
                    if a > 0.9 { l.fill(oval(o, 62, 62), with: .radialGradient(Gradient(colors: [Color(hex: 0xFFD75E).opacity(0.5), Color(hex: 0xFFD75E).opacity(0)]), center: o, startRadius: 4, endRadius: 31)) }
                    l.drawLayer { m in m.translateBy(x: o.x, y: o.y); m.scaleBy(x: 1.35, y: 1.35); m.translateBy(x: -o.x, y: -o.y); egg(&m, o, lean, [0xFFF6BE, 0xF8C93A, 0x9A6408]) }
                    if a > 0.9 { for i in 0..<5 { let q = CGFloat(i) * 1.257 + 0.4, k = CGFloat(abs(sin(a * 3 + Double(i) * 1.9))); sparkle(&l, p(o.x + cos(q) * 18, o.y - 3 + sin(q) * 16), 1.6 + 4.4 * k, 0xFFE27A) } } } }
            }
        case "🦏":
            let T = build.top
            switch act {
            case .leap: let k = CGFloat(min(1, since / 0.9)); oxpecker(&c, p(142 + 10 * k, T - 14 - 32 * sin(k * .pi * 0.8)), flying: true)
            case .stretch: oxpecker(&c, p(150, T + 2), flying: false)
            case .curl: oxpecker(&c, p(140, 236 - (build.low - T) * 1.12 + 1), flying: false)
            case .sleep: break
            default: oxpecker(&c, p(146, T + 2 + (stance == .quadNod ? 3 : 0) + wave(0.8, 2.4)), flying: false)
            }
        case "🦛" where act == .leap || act == .prop || act == .eat:
            for i in 0..<9 { let k = (since * 0.6 + Double(i) / 9).truncatingRemainder(dividingBy: 1), a = Double(i) * 2.4
                bubble(&c, p(112 + CGFloat(cos(a)) * 62, 182 - 100 * CGFloat(k) + CGFloat(sin(a)) * 14), 7 + CGFloat((i * 5) % 4) * 2.6, sin(k * .pi) * Double(act == .leap ? 1 : ease)) }
        case "🦡" where evening && act == .curl: c.drawLayer { l in l.translateBy(x: 14, y: 213); lantern(&l) }
        default: break
        }
    }

    /// Two eyes, open and shining or closed with a smile.
    private func gaze(_ c: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ iris: UInt32 = 0x6B3A1E, lash: Bool = false) {
        for s in [-1, 1] as [CGFloat] {
            let o = p(s * x, y), ink = Color(hex: 0x1C100A)
            if asleep {
                var a = Path(); a.move(to: p(o.x - w * 0.55, o.y)); a.addQuadCurve(to: p(o.x + w * 0.55, o.y), control: p(o.x, o.y + h * 0.52)); c.stroke(a, with: .color(ink), style: StrokeStyle(lineWidth: 2.2, lineCap: .round)); continue
            }
            c.fill(oval(o, w, h), with: .color(ink)); c.fill(oval(p(o.x, o.y + h * 0.25), w * 0.66, h * 0.38), with: .color(Color(hex: iris).opacity(0.85)))
            c.fill(oval(p(o.x - w * 0.17, o.y - h * 0.22), w * 0.42, h * 0.4), with: .color(.white)); c.fill(oval(p(o.x + w * 0.22, o.y + h * 0.24), w * 0.19, h * 0.17), with: .color(.white.opacity(0.9)))
            if lash { var a = Path(); for k in 0..<3 { let q = -0.9 + 0.42 * CGFloat(k), e = p(o.x + s * cos(q) * w * 0.5, o.y + sin(q) * h * 0.5); a.move(to: e); a.addLine(to: p(e.x + s * 3.4, e.y - 2.6 + CGFloat(k))) }; c.stroke(a, with: .color(ink), style: StrokeStyle(lineWidth: 1.4, lineCap: .round)) }
        }
    }
    private func blush(_ c: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ k: Double = 0.4) {
        c.drawLayer { l in l.addFilter(.blur(radius: 2)); for s in [-1, 1] as [CGFloat] { l.fill(oval(p(s * x * 0.86, y), 7.6, 5), with: .color(Color(hex: 0xFF8C78).opacity(k))) } }
    }
    private func smile(_ c: inout GraphicsContext, _ y: CGFloat, _ w: CGFloat, _ ink: UInt32 = 0x3A2218) {
        var m = Path(); m.move(to: p(-w, y)); m.addQuadCurve(to: p(w, y), control: p(0, y + w * 0.75)); c.stroke(m, with: .color(Color(hex: ink)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
    }
    /// An ear on each side, a leaf from its base to its tip, with its inside.
    private func ears(_ c: inout GraphicsContext, _ base: P, _ tip: P, _ w: CGFloat, _ inside: UInt32) {
        for s in [-1, 1] as [CGFloat] {
            func leaf(_ w: CGFloat, _ from: CGFloat, _ to: CGFloat) -> Path {
                let a = mix(base, tip, from), b = mix(base, tip, to), dx = tip.x - base.x, dy = tip.y - base.y, n = hypot(dx, dy), ox = -dy / n * w, oy = dx / n * w, m = mix(a, b, 0.42)
                var e = Path(); e.move(to: p(s * (a.x - ox * 0.6), a.y - oy * 0.6)); e.addQuadCurve(to: p(s * b.x, b.y), control: p(s * (m.x - ox * 1.35), m.y - oy * 1.35)); e.addQuadCurve(to: p(s * (a.x + ox * 0.6), a.y + oy * 0.6), control: p(s * (m.x + ox * 1.35), m.y + oy * 1.35)); e.closeSubpath(); return e
            }
            soft(&c, leaf(w, 0, 1), 4)
            c.drawLayer { l in l.addFilter(.blur(radius: 0.8)); l.fill(leaf(w * 0.55, 0.2, 0.86), with: .color(Color(hex: inside))) }
        }
    }

    private func quadHead(_ c: inout GraphicsContext) {
        if build.odd { oddHead(&c); return }
        if let b = build.bird { b.arms ? standHead(&c) : beakHead(&c); return }
        switch species?.emoji {
        case "🐴", "🦄": horseHead(&c, unicorn: species?.emoji == "🦄")
        case "🫏", "🦓": equineHead(&c, zebra: species?.emoji == "🦓")
        case "🐗": boarHead(&c)
        case "🦌": deerHead(&c)
        case "🐐": goatHead(&c)
        case "🐑": sheepHead(&c)
        case "🦙": llamaHead(&c)
        case "🐪": camelHead(&c)
        case "🦒": giraffeHead(&c)
        case "🐆": leopardHead(&c)
        case "🦝": raccoonHead(&c)
        case "🦦": otterHead(&c)
        case "🦍", "🦧": apeHead(&c, red: species?.emoji == "🦧")
        case "🦕", "🐢", "🦎": smoothHead(&c)
        case "🐉", "🐲": dragonHead(&c, gold: species?.emoji == "🐲")
        case "🐊": crocHead(&c)
        case "🦡", "🦨": stripedHead(&c, skunk: species?.emoji == "🦨")
        case "🦫": beaverHead(&c)
        case "🦔": hedgehogHead(&c)
        case "🐘", "🦣": elephantHead(&c, mammoth: species?.emoji == "🦣")
        case "🦏": rhinoHead(&c)
        case "🦛": hippoHead(&c)
        case "🐩": poodleHead(&c)
        case "🫎":
            treat(&c)
            c.draw(Text(verbatim: "🫎").font(.system(size: 76)), at: p(0, 0))
            if asleep {
                c.drawLayer { l in l.addFilter(.blur(radius: 1.2)); for s in [-1, 1] as [CGFloat] { l.fill(oval(p(s * 8.4, 5.6), 9.5, 12), with: .color(Color(hex: 0x7F4A35))) } }
                gaze(&c, 8.4, 6, 8, 9)
            }
        default: break
        }
    }

    /// Seen from the front: a long gentle face, a forelock between the ears.
    private func horseHead(_ c: inout GraphicsContext, unicorn: Bool) {
        let B = build, hair = (Color(hex: B.hair[0]), Color(hex: B.hair[1]), Color(hex: B.hair[2]))
        // The mane falls on one side
        for (x, y, h, a) in [(20.0, -16.0, 34.0, -28.0), (26.0, 0.0, 34.0, -14.0), (25.0, 16.0, 30.0, 4.0)] { volume(&c, oval(p(x, y + wave(1.8, 0.7, y)), 19, h, a), hair.0, hair.1, hair.2, rim: 3.4) }
        ears(&c, p(14, -23), p(21, -47), 8, unicorn ? 0xF3B4EA : 0x8C6E4A)
        var h = Path(); h.move(to: p(0, -31)); h.addCurve(to: p(25, -8), control1: p(17, -31), control2: p(25, -21)); h.addCurve(to: p(17, 20), control1: p(25, 4), control2: p(18, 10)); h.addCurve(to: p(0, 41), control1: p(21, 34), control2: p(13, 41))
        h.addCurve(to: p(-17, 20), control1: p(-13, 41), control2: p(-21, 34)); h.addCurve(to: p(-25, -8), control1: p(-18, 10), control2: p(-25, 4)); h.addCurve(to: p(0, -31), control1: p(-25, -21), control2: p(-17, -31)); h.closeSubpath()
        soft(&c, h, 8)
        treat(&c)
        // The muzzle: white for the horse, lilac for the unicorn
        let m = oval(p(0, 27), 37, 26), tone: (Color, Color, Color) = unicorn ? (Color(hex: 0xF3D2F4), Color(hex: 0xD9A6E4), Color(hex: 0x8E5AAE)) : (Color(hex: 0xF6F8F8), Color(hex: 0xD5DADC), Color(hex: 0x7F8588))
        c.drawLayer { l in l.clip(to: h.union(m)); l.addFilter(.blur(radius: 1.6)); l.fill(m, with: .linearGradient(Gradient(colors: [tone.0, tone.1]), startPoint: p(0, 14), endPoint: p(0, 40)))
            if !unicorn { var b = Path(); b.move(to: p(-3, -22)); b.addQuadCurve(to: p(3, -22), control: p(0, -27)); b.addLine(to: p(8, 20)); b.addLine(to: p(-8, 20)); b.closeSubpath(); l.fill(b, with: .color(tone.0)) } }
        for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 8.5, 23), 4.6, 6.4, Double(s) * 24), with: .color(Color(hex: unicorn ? 0x7A3F8E : 0x4A4038))) }
        if !mouthful || asleep { smile(&c, 32, 7, unicorn ? 0x7A3F8E : 0x4A4038) }
        gaze(&c, 15.5, -5, 11.5, 15, unicorn ? 0x7E4BC4 : 0x6B3A1E, lash: unicorn); blush(&c, 18, 9, 0.35)
        // The forelock, and the unicorn's horn growing through it
        if unicorn {
            var k = Path(); k.move(to: p(-6, -26)); k.addLine(to: p(0, -62)); k.addLine(to: p(6, -26)); k.addQuadCurve(to: p(-6, -26), control: p(0, -21)); k.closeSubpath()
            volume(&c, k, .white, Color(hex: 0xFFE9A8), Color(hex: 0xB98508), rim: 1.6)
            c.drawLayer { l in l.clip(to: k); l.fill(k, with: .linearGradient(Gradient(colors: [0xFF5C8A, 0xFFB03A, 0xFFE45C, 0x5EDB8A, 0x4FB8FF, 0xB16BFF].map { Color(hex: $0) }), startPoint: p(0, -62), endPoint: p(0, -24)))
                for i in 0..<6 { var g = Path(); let y = -29 - CGFloat(i) * 6; g.move(to: p(-8, y + 2)); g.addLine(to: p(8, y - 3)); l.stroke(g, with: .color(.white.opacity(0.7)), lineWidth: 1.3) } }
        }
        for (x, y, w, t, a) in [(-6.0, -22.0, 12.0, 19.0, 24.0), (7.0, -23.0, 13.0, 21.0, -22.0), (0.0, -20.0, 11.0, 24.0, 2.0)] where !(unicorn && x == 0) { volume(&c, oval(p(x, y), w, t, a), hair.0, hair.1, hair.2, rim: 2.8) }
    }

    /// A face, wide at the eyes and narrower at the muzzle: half-widths at the brow, the cheeks and the nose, top and bottom.
    private func face(_ brow: CGFloat, _ cheek: CGFloat, _ nose: CGFloat, _ top: CGFloat, _ low: CGFloat) -> Path {
        let e = top + (low - top) * 0.34, m = top + (low - top) * 0.7
        var h = Path(); h.move(to: p(0, top)); h.addCurve(to: p(brow, e), control1: p(brow * 0.68, top), control2: p(brow, top + (e - top) * 0.4)); h.addCurve(to: p(cheek, m), control1: p(brow, e + 9), control2: p(cheek + 1, m - 9)); h.addCurve(to: p(0, low), control1: p(nose + 2, low - 4), control2: p(nose * 0.75, low))
        h.addCurve(to: p(-cheek, m), control1: p(-nose * 0.75, low), control2: p(-nose - 2, low - 4)); h.addCurve(to: p(-brow, e), control1: p(-cheek - 1, m - 9), control2: p(-brow, e + 9)); h.addCurve(to: p(0, top), control1: p(-brow, top + (e - top) * 0.4), control2: p(-brow * 0.68, top)); h.closeSubpath(); return h
    }
    private func patch(_ c: inout GraphicsContext, _ inside: Path, _ q: Path, _ k: UInt32, _ blur: CGFloat = 1.6, _ a: Double = 1) { c.drawLayer { l in l.clip(to: inside); l.addFilter(.blur(radius: blur)); l.fill(q, with: .color(Color(hex: k).opacity(a))) } }
    private func nose(_ c: inout GraphicsContext, _ y: CGFloat, _ w: CGFloat, _ tone: [UInt32] = [0x5E5350, 0x2B2220, 0x100A08]) {
        var n = Path(); n.move(to: p(-w, y - w * 0.5)); n.addQuadCurve(to: p(w, y - w * 0.5), control: p(0, y - w * 1.1)); n.addQuadCurve(to: p(0, y + w * 0.6), control: p(w * 0.95, y + w * 0.35)); n.addQuadCurve(to: p(-w, y - w * 0.5), control: p(-w * 0.95, y + w * 0.35)); n.closeSubpath()
        volume(&c, n, Color(hex: tone[0]), Color(hex: tone[1]), Color(hex: tone[2]), rim: 1.7); c.fill(oval(p(-w * 0.28, y - w * 0.45), w * 0.7, w * 0.3), with: .color(.white.opacity(0.55)))
    }
    private func grin(_ c: inout GraphicsContext, _ y: CGFloat, _ w: CGFloat, _ ink: UInt32 = 0x43291A) {
        var m = Path(); m.move(to: p(0, y - 4)); m.addLine(to: p(0, y)); m.move(to: p(-w, y + 0.6)); m.addQuadCurve(to: p(0, y), control: p(-w * 0.4, y + w * 0.6)); m.addQuadCurve(to: p(w, y + 0.6), control: p(w * 0.4, y + w * 0.6))
        c.stroke(m, with: .color(Color(hex: ink)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
    }

    private func equineHead(_ c: inout GraphicsContext, zebra: Bool) {
        let B = build, hair = (Color(hex: B.hair[0]), Color(hex: B.hair[1]), Color(hex: B.hair[2]))
        if zebra { for i in -2...2 { volume(&c, oval(p(CGFloat(i) * 5, -33 + abs(CGFloat(i)) * 2), 8, 22, Double(i) * 12), i % 2 == 0 ? hair.0 : .white, i % 2 == 0 ? hair.1 : Color(hex: 0xE6E6EA), hair.2, rim: 2) } }
        ears(&c, p(14, -22), zebra ? p(24, -44) : p(27, -63), zebra ? 9 : 11, zebra ? 0x6A6A72 : 0xE9D3CB)
        let h = face(25, 18, 20, -31, 40); soft(&c, h, 8); treat(&c)
        if zebra {
            c.drawLayer { l in l.clip(to: h); let ink = GraphicsContext.Shading.color(Color(hex: 0x1E1E22))
                for s in [-1, 1] as [CGFloat] { for (y, w, a) in [(-22.0, 16.0, 38.0), (-13.0, 15.0, 22.0), (7.0, 17.0, -8.0), (14.5, 14.0, -18.0)] { l.fill(oval(p(s * 23, y), w * 1.5, 4.4, Double(s) * -a), with: ink) } }
                for (x, a) in [(-5.0, 6.0), (0.0, 0.0), (5.0, -6.0)] { l.fill(oval(p(x, -20), 2.6, 21, a), with: ink) } }
        } else { for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 15.5, -5), 21, 23), 0xF1ECE4, 2.4, 0.9) } }
        patch(&c, h, oval(p(0, 30), 46, 31), zebra ? 0x3A3A41 : 0xF7F3EC)
        for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 8.5, 25), 4.6, 6.2, Double(s) * 24), with: .color(Color(hex: zebra ? 0x0E0E11 : 0x55565E))) }
        if !mouthful || asleep { smile(&c, 33, 7, zebra ? 0xD8D8DE : 0x4A4B52) }
        gaze(&c, 15.5, -5, 11.5, 14.5); blush(&c, 20, 9, 0.3)
        if !zebra { for (x, a) in [(-4.0, 20.0), (4.0, -18.0), (0.0, 0.0)] { volume(&c, oval(p(x, -29), 9, 17, a), hair.0, hair.1, hair.2, rim: 2.4) } }
    }

    private func deerHead(_ c: inout GraphicsContext) {
        let horn = (Color(hex: 0xE9D2AC), Color(hex: 0xBF9A66), Color(hex: 0x6B4E28))
        for s in [-1, 1] as [CGFloat] {
            volume(&c, limb([p(s * 8, -24), p(s * 20, -42), p(s * 19, -62)], bend: 0.3) { t in 3.4 - 1.6 * t }, horn.0, horn.1, horn.2, rim: 1.8)
            volume(&c, limb([p(s * 17, -40), p(s * 27, -46), p(s * 31, -56)], bend: 0.3) { t in 2.7 - 1.3 * t }, horn.0, horn.1, horn.2, rim: 1.5); volume(&c, limb([p(s * 12, -31), p(s * 9, -40), p(s * 10, -47)], bend: 0.3) { t in 2.4 - 1.1 * t }, horn.0, horn.1, horn.2, rim: 1.4)
        }
        ears(&c, p(17, -17), p(42, -28), 10, 0xF6DCCB)
        let h = face(25, 17, 14, -30, 34); soft(&c, h, 8); treat(&c)
        for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 14.5, -3), 19, 21), 0xF6E6CF, 2.6, 0.75) }
        patch(&c, h, oval(p(0, 28), 34, 24), 0xFFF8EC)
        if rudolph || hat == .santa {
            // It glows softly, like a little lamp, a bit less in its sleep
            let glow = (asleep ? 0.22 : 0.36) + wave(2.2, 0.1)
            c.fill(oval(p(0, 18), 46, 46), with: .radialGradient(Gradient(colors: [Color(hex: 0xFF4A3D).opacity(glow), Color(hex: 0xFF4A3D).opacity(0)]), center: p(0, 18), startRadius: 4, endRadius: 23))
            volume(&c, oval(p(0, 18), 17, 15.5), Color(hex: 0xFF6A5C), Color(hex: 0xE3202A), Color(hex: 0x8E0F1C), rim: 2.4)
            c.fill(oval(p(-3, 14), 5.6, 3.6, -20), with: .color(.white.opacity(0.85)))
        } else { nose(&c, 20, 6.6) }
        if !mouthful || asleep { grin(&c, 29, 6) }
        gaze(&c, 14.5, -2, 12, 15, lash: true); blush(&c, 19, 11, 0.35)
    }

    private func goatHead(_ c: inout GraphicsContext) {
        let horn = (Color(hex: 0xD8CDBB), Color(hex: 0xA3937C), Color(hex: 0x57493A))
        for s in [-1, 1] as [CGFloat] { volume(&c, limb([p(s * 8, -22), p(s * 13, -42), p(s * 27, -52)], bend: -0.3) { t in 5 - 3.6 * t }, horn.0, horn.1, horn.2, rim: 2.4) }
        ears(&c, p(20, -12), p(45, -4), 9, 0xF3CDBD)
        var b = Path(); b.move(to: p(-8, 27)); b.addQuadCurve(to: p(1, 53), control: p(-8, 43)); b.addQuadCurve(to: p(8, 27), control: p(9, 43)); b.closeSubpath(); volume(&c, b, Color(hex: 0xFFFDF6), Color(hex: 0xEADFCB), Color(hex: 0xA08E70), rim: 3)
        let h = face(25, 17, 14, -29, 33); soft(&c, h, 8); treat(&c)
        var q = Path(); q.move(to: p(-4, -32)); q.addQuadCurve(to: p(-10, 40), control: p(-3, 4)); q.addLine(to: p(10, 40)); q.addQuadCurve(to: p(4, -32), control: p(3, 4)); q.closeSubpath(); patch(&c, h, q, 0xFFFAF0); patch(&c, h, oval(p(0, 27), 32, 22), 0xFFFAF0)
        for (x, a) in [(-4.0, 16.0), (4.0, -16.0), (0.0, 0.0)] { volume(&c, oval(p(x, -26), 8, 14, a), Color(hex: 0xFFFDF6), Color(hex: 0xEADFCB), Color(hex: 0xA08E70), rim: 2) }
        nose(&c, 19, 5.4, [0xF6B7A6, 0xDB8272, 0x7E3E34]); if !mouthful || asleep { grin(&c, 27, 6) }
        gaze(&c, 14.5, -4, 11, 13.5, 0x9A6A1E); blush(&c, 19, 9, 0.35)
    }

    private func sheepHead(_ c: inout GraphicsContext) {
        for s in [-1, 1] as [CGFloat] { let e = oval(p(s * 33, -2), 26, 13, Double(s) * 18); volume(&c, e, Color(hex: 0xF6E4D0), Color(hex: 0xDDC4AA), Color(hex: 0x8A6E54), rim: 3); c.fill(oval(p(s * 34, -1.4), 16, 6.4, Double(s) * 18), with: .color(Color(hex: 0xF3B9AC))) }
        let h = face(23, 19, 15, -26, 34); volume(&c, h, Color(hex: 0xFBEEDD), Color(hex: 0xEAD5BC), Color(hex: 0x9A7E62), rim: 7); treat(&c)
        // A woolly cap
        let w = fleece(p(0, -23), 25, 13, 11).union(oval(p(0, -23), 38, 20)); soft(&c, w, 5)
        nose(&c, 17, 5, [0xF6B7A6, 0xDB8272, 0x7E3E34]); if !mouthful || asleep { grin(&c, 25, 6) }
        gaze(&c, 12.5, 2, 10.5, 13); blush(&c, 17, 12, 0.45)
    }

    private func llamaHead(_ c: inout GraphicsContext) {
        ears(&c, p(12, -24), p(17, -55), 8, 0xF6CDBF)
        let h = face(24, 18, 15, -30, 33); soft(&c, h, 8); treat(&c)
        volume(&c, oval(p(0, 21), 29, 23), .white, Color(hex: 0xF6ECD8), Color(hex: 0xB09A74), rim: 3)
        nose(&c, 16, 4.6, [0xB98E86, 0x7E5850, 0x3E2824]); if !mouthful || asleep { grin(&c, 24, 6.5) }
        gaze(&c, 14.5, -3, 11, 14, lash: true); blush(&c, 18.5, 10, 0.45)
        let w = fleece(p(0, -26), 19, 12, 9).union(oval(p(0, -26), 28, 18)); soft(&c, w, 4)
    }

    private func camelHead(_ c: inout GraphicsContext) {
        ears(&c, p(17, -22), p(28, -36), 8, 0xF0C8A4)
        let h = face(23, 18, 21, -29, 37); soft(&c, h, 8); treat(&c)
        volume(&c, oval(p(0, 23), 40, 27), Color(hex: 0xF3CFA2), Color(hex: 0xDCA972), Color(hex: 0x7E5228), rim: 4)
        for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 6.5, 17), 6, 3, Double(s) * -24), with: .color(Color(hex: 0x4E2E14))) }
        if !mouthful || asleep { grin(&c, 27, 9) }
        gaze(&c, 14, -5, 11.5, 13.5, lash: true)
        // Its dreamy, half-shut lids
        if !asleep { for s in [-1, 1] as [CGFloat] { c.drawLayer { l in l.clip(to: oval(p(s * 14, -5), 12.6, 14.6)); l.fill(Path(CGRect(x: s * 14 - 8, y: -14, width: 16, height: 5.6)), with: .color(Color(hex: 0xB87F46))) } } }
        blush(&c, 21, 7, 0.35)
        let w = fleece(p(0, -29), 15, 9, 8).union(oval(p(0, -29), 20, 12)); volume(&c, w, Color(hex: 0xB9814A), Color(hex: 0x8E5D2D), Color(hex: 0x4A2C10), rim: 3)
    }

    private func giraffeHead(_ c: inout GraphicsContext) {
        for s in [-1, 1] as [CGFloat] { volume(&c, limb([p(s * 8, -24), p(s * 9.5, -36), p(s * 11, -46)], bend: 0) { _ in 3.2 }, coat.light, coat.base, coat.dark, rim: 2); volume(&c, oval(p(s * 11.4, -48), 12, 11), Color(hex: 0x9A5A2A), Color(hex: 0x6B3818), Color(hex: 0x321808), rim: 2.4) }
        ears(&c, p(20, -17), p(45, -25), 9, 0xFBE6C8)
        let h = face(25, 18, 17, -30, 36); soft(&c, h, 8); treat(&c)
        for (x, y, w) in [(0.0, -20.0, 13.0), (-20.0, -14.0, 9.0), (20.0, -14.0, 9.0), (-19.0, 9.0, 8.0), (19.0, 9.0, 8.0)] { patch(&c, h, oval(p(x, y), w, w * 0.84, x), 0xB06A24, 0.7, 0.9) }
        volume(&c, oval(p(0, 23), 35, 26), Color(hex: 0xFFF3D8), Color(hex: 0xF3D9A6), Color(hex: 0xA07838), rim: 4)
        for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 7, 18), 4, 5, Double(s) * 20), with: .color(Color(hex: 0x6B3E18))) }
        if !mouthful || asleep { smile(&c, 27, 8) }
        gaze(&c, 14.5, -4, 11.5, 15, lash: true); blush(&c, 21, 6, 0.3)
    }

    private func leopardHead(_ c: inout GraphicsContext) {
        for s in [-1, 1] as [CGFloat] { soft(&c, oval(p(s * 24, -24), 21, 21), 4); c.fill(oval(p(s * 23.4, -22.4), 11, 11), with: .color(Color(hex: 0xF9DDC4))) }
        var h = Path(); h.addEllipse(in: CGRect(x: -34, y: -30, width: 68, height: 62)); soft(&c, h, 9)
        c.drawLayer { l in l.clip(to: h); for (x, y) in [(0.0, -23.0), (-8.0, -18.0), (8.0, -18.0), (-17.0, -20.0), (17.0, -20.0), (0.0, -13.0), (-29.0, -4.0), (29.0, -4.0), (-30.0, 6.0), (30.0, 6.0), (-26.0, 15.0), (26.0, 15.0)] { l.fill(oval(p(x, y), 5, 4), with: .color(Color(hex: 0x4A2E10))) } }
        for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 14, -9), 13, 9), 0xFFF6E2, 1.6, 0.9) }
        treat(&c)
        for s in [-1, 1] as [CGFloat] { volume(&c, oval(p(s * 7.5, 17), 21, 16), .white, Color(hex: 0xFBEFD8), Color(hex: 0xB9965A), rim: 2.8) }
        patch(&c, h, oval(p(0, 12), 12, 13), 0xFFFFFF, 1.4)
        nose(&c, 10, 5.6, [0xF6A79A, 0xD8695C, 0x74241C]); grin(&c, 18, 7); gaze(&c, 14.5, 0, 12, 14, 0xB9861E); blush(&c, 24, 11, 0.35)
        var w = Path(); for s in [-1, 1] as [CGFloat] { for y in [15.0, 19.0] { w.move(to: p(s * 14, y)); w.addLine(to: p(s * 33, y - 2 + (y - 15) * 1.2)) } }; c.stroke(w, with: .color(.white.opacity(0.75)), lineWidth: 0.9)
    }

    private func round(_ c: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ inside: UInt32) {
        for s in [-1, 1] as [CGFloat] { soft(&c, oval(p(s * x, y), w, w), 4); c.drawLayer { l in l.addFilter(.blur(radius: 0.8)); l.fill(oval(p(s * x * 0.98, y + 1.4), w * 0.58, w * 0.58), with: .color(Color(hex: inside))) } }
    }
    /// A round head with fuller cheeks, for the small ones.
    private func ball(_ w: CGFloat, _ cheek: CGFloat, _ top: CGFloat, _ low: CGFloat) -> Path {
        var h = Path(); h.move(to: p(0, top)); h.addCurve(to: p(cheek, low * 0.32), control1: p(w * 0.86, top), control2: p(cheek * 0.98, top * 0.42)); h.addCurve(to: p(0, low), control1: p(cheek, low * 0.78), control2: p(cheek * 0.55, low))
        h.addCurve(to: p(-cheek, low * 0.32), control1: p(-cheek * 0.55, low), control2: p(-cheek, low * 0.78)); h.addCurve(to: p(0, top), control1: p(-cheek * 0.98, top * 0.42), control2: p(-w * 0.86, top)); h.closeSubpath(); return h
    }

    private func raccoonHead(_ c: inout GraphicsContext) {
        round(&c, 23, -24, 21, 0xEFE8DC)
        let h = ball(30, 36, -30, 33); soft(&c, h, 9)
        for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 16, -11), 27, 11, Double(s) * 14), 0xF5F0E6, 1.6) ; patch(&c, h, oval(p(s * 24, 16), 24, 20), 0xEFE8DC, 3) }
        treat(&c)
        // Its little bandit's mask
        for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 18, 2), 29, 20, Double(s) * 22), 0x37332D, 1.4) }
        patch(&c, h, oval(p(0, -14), 6, 32), 0x4A453D, 1.6); patch(&c, h, oval(p(0, 18), 30, 24), 0xFBF7EF, 1.8)
        gaze(&c, 14.5, 1, 12.5, 14.5); if !asleep { for s in [-1, 1] as [CGFloat] { c.stroke(oval(p(s * 14.5, 1), 12.9, 14.9), with: .color(.white.opacity(0.22)), lineWidth: 1) } } else { lids(&c, 14.5, 1) }
        nose(&c, 13, 6); if !mouthful || asleep { grin(&c, 21, 6) }
    }
    /// Closed eyes drawn in white, on a dark mask.
    private func lids(_ c: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat) { for s in [-1, 1] as [CGFloat] { var a = Path(); a.move(to: p(s * x - 6, y)); a.addQuadCurve(to: p(s * x + 6, y), control: p(s * x, y + 7)); c.stroke(a, with: .color(Color(hex: 0xF5F0E6)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round)) } }

    private func stripedHead(_ c: inout GraphicsContext, skunk: Bool) {
        round(&c, 23, -22, 16, skunk ? 0x8A6A62 : 0xF3EEE6)
        let h = ball(28, 32, -29, 33)
        if skunk {
            soft(&c, h, 9)
            var q = Path(); q.move(to: p(-10, -34)); q.addQuadCurve(to: p(0, 9), control: p(-5, -10)); q.addQuadCurve(to: p(10, -34), control: p(5, -10)); q.closeSubpath(); patch(&c, h, q, 0xFBF5EA, 0.9)
            patch(&c, h, oval(p(0, 20), 27, 19), 0x6A665E, 3)
        } else {
            volume(&c, h, Color(hex: 0xFFFDF8), Color(hex: 0xECE6DB), Color(hex: 0x8A857A), rim: 8)
            for s in [-1, 1] as [CGFloat] { var q = Path(); q.move(to: p(s * 7, -34)); q.addQuadCurve(to: p(s * 7.5, 12), control: p(s * 4, -6)); q.addQuadCurve(to: p(s * 24, -4), control: p(s * 20, 11)); q.addQuadCurve(to: p(s * 21, -34), control: p(s * 25, -22)); q.closeSubpath(); patch(&c, h, q, 0x2B2926, 1) }
        }
        treat(&c)
        gaze(&c, 14, -1, 11.5, 14); if asleep { lids(&c, 14, -1) } else { for s in [-1, 1] as [CGFloat] { c.stroke(oval(p(s * 14, -1), 12, 14.5), with: .color(.white.opacity(0.28)), lineWidth: 1.1) } }
        nose(&c, 14, 6.4, skunk ? [0xE8A79C, 0xB97468, 0x5A2A22] : [0x5E5350, 0x2B2220, 0x100A08]); if !mouthful || asleep { grin(&c, 23, 6.5, skunk ? 0xE6DED0 : 0x43291A) }
        blush(&c, 25, 11, 0.4)
    }

    private func beaverHead(_ c: inout GraphicsContext) {
        round(&c, 25, -21, 15, 0x6E4632)
        let h = ball(30, 36, -30, 33); soft(&c, h, 9)
        for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 24, 13), 26, 26), 0xE2C294, 3.4, 0.9) }
        treat(&c)
        // Two fine front teeth, over the log
        for s in [-1, 1] as [CGFloat] { let t = Path(roundedRect: CGRect(x: s > 0 ? 0.3 : -6.3, y: 20, width: 6, height: 11.5), cornerRadius: 2); volume(&c, t, .white, Color(hex: 0xFBF1D8), Color(hex: 0xB99A5E), rim: 1.3) }
        for s in [-1, 1] as [CGFloat] { volume(&c, oval(p(s * 8.5, 15), 21, 16), Color(hex: 0xF3DAB2), Color(hex: 0xDDBB8C), Color(hex: 0x7E5C38), rim: 3) }
        nose(&c, 7, 7.6); gaze(&c, 15, -6, 11, 13.5); blush(&c, 26, 7, 0.4); if royal { hardHat(&c) }
    }

    private func otterHead(_ c: inout GraphicsContext) {
        round(&c, 27, -17, 13, 0x5C4029); let h = ball(30, 35, -28, 31); soft(&c, h, 9)
        patch(&c, h, oval(p(0, 25), 64, 38), 0xE6D0B0, 4, 0.95); treat(&c)
        for s in [-1, 1] as [CGFloat] { volume(&c, oval(p(s * 7.5, 14), 19, 14), Color(hex: 0xFBF0DE), Color(hex: 0xEAD6B8), Color(hex: 0x8E7250), rim: 2.8) }
        nose(&c, 7, 7); smile(&c, 18, 5); var w = Path(); for s in [-1, 1] as [CGFloat] { for y in [12.0, 16.0] { w.move(to: p(s * 13, y)); w.addLine(to: p(s * 33, y - 2 + (y - 12) * 1.3)) } }; c.stroke(w, with: .color(.white.opacity(0.7)), lineWidth: 1)
        gaze(&c, 15.5, -4, 11.5, 14); blush(&c, 25, 9, 0.5)
    }

    /// One spine: slim and a little curved, dark at its root and cream at its soft point.
    private func spine(_ c: inout GraphicsContext, _ at: P, _ a: CGFloat, _ len: CGFloat, _ w: CGFloat) {
        var q = Path(); q.move(to: p(-3, -w * 0.5)); q.addCurve(to: p(len, 1.2), control1: p(len * 0.4, -w * 0.62), control2: p(len * 0.8, -w * 0.22)); q.addQuadCurve(to: p(len - 0.8, 2.3), control: p(len + 0.5, 2.2)); q.addCurve(to: p(-3, w * 0.5), control1: p(len * 0.75, w * 0.5), control2: p(len * 0.35, w * 0.6)); q.closeSubpath()
        q = q.applying(CGAffineTransform(translationX: at.x, y: at.y).rotated(by: a))
        c.fill(q, with: .linearGradient(Gradient(stops: [.init(color: Color(hex: 0x5A3419), location: 0), .init(color: Color(hex: 0x8F5F3A), location: 0.42), .init(color: Color(hex: 0xD0A273), location: 0.7), .init(color: Color(hex: 0xFFEBCB), location: 0.95)]), startPoint: at, endPoint: p(at.x + cos(a) * len, at.y + sin(a) * len)))
        c.stroke(q, with: .color(Color(hex: 0x4A2A14).opacity(0.25)), lineWidth: 0.6)
    }

    private func hedgehogHead(_ c: inout GraphicsContext) {
        // A soft crown of spines round the face
        for ring in 0..<2 { let n = ring == 0 ? 27 : 24
            for i in 0...n { let a = -CGFloat.pi * (-0.1 + 1.2 * CGFloat(i) / CGFloat(n)), r: CGFloat = ring == 0 ? 25 : 20; spine(&c, p(cos(a) * r * 1.1, sin(a) * r + 1), a + CGFloat((i * 3) % 3 - 1) * 0.06, 17, 6.6) } }
        // Little round ears
        for s in [-1, 1] as [CGFloat] { soft(&c, oval(p(s * 23, -17), 15, 15), 3); c.drawLayer { l in l.addFilter(.blur(radius: 0.8)); l.fill(oval(p(s * 22.6, -16), 8.4, 8.6), with: .color(Color(hex: 0xFFB3A4))) } }
        // A wide face, chubby at the cheeks
        var h = Path(); h.move(to: p(0, -22)); h.addCurve(to: p(33, 9), control1: p(18, -22), control2: p(32, -9)); h.addCurve(to: p(0, 29), control1: p(34, 23), control2: p(17, 29)); h.addCurve(to: p(-33, 9), control1: p(-17, 29), control2: p(-34, 23)); h.addCurve(to: p(0, -22), control1: p(-32, -9), control2: p(-18, -22)); h.closeSubpath()
        soft(&c, h, 7)
        // A tuft falling on its forehead
        for (x, a, z) in [(-12.0, 2.3, 10.0), (12.0, 0.84, 10.0), (-6.5, 1.95, 12.5), (6.5, 1.19, 12.5), (0.0, 1.57, 15.0)] as [(CGFloat, CGFloat, CGFloat)] { spine(&c, p(x, -23 + abs(x) * 0.12), a, z, 8) }
        blush(&c, 28.5, 14, 0.75)
        treat(&c)
        // Its small snout, turned up, with a round shiny nose
        c.drawLayer { l in l.addFilter(.blur(radius: 1.6)); l.fill(oval(p(0, 14.5), 25, 18), with: .color(Color(hex: 0xC99B6C).opacity(0.45))) }
        volume(&c, oval(p(0, 13), 23, 17), .white, Color(hex: 0xFFF3DF), Color(hex: 0xD9B68A), rim: 3)
        volume(&c, oval(p(0, 7.4), 10.5, 8.6), Color(hex: 0x6E5148), Color(hex: 0x33201A), Color(hex: 0x140A07), rim: 1.8); c.fill(oval(p(-1.8, 5.6), 3.8, 2.4), with: .color(.white.opacity(0.85)))
        if !mouthful || asleep { smile(&c, 15.6, 4.6, 0x5A3424) }
        gaze(&c, 17, 3, 13, 15.5)
    }

    /// What a hedgehog finds: a chestnut in winter, a daisy in spring, a strawberry in summer, a mushroom in autumn.
    private func forage(_ c: inout GraphicsContext) {
        let green = (Color(hex: 0x9BDB6B), Color(hex: 0x4FA53A), Color(hex: 0x1F5B1E))
        switch season {
        case .winter, .christmas:
            var q = Path(); q.move(to: p(0, -10)); q.addCurve(to: p(12, 3), control1: p(5, -8), control2: p(13, -5)); q.addCurve(to: p(-12, 3), control1: p(10, 13), control2: p(-10, 13)); q.addCurve(to: p(0, -10), control1: p(-13, -5), control2: p(-5, -8)); q.closeSubpath()
            volume(&c, q, Color(hex: 0xC4703A), Color(hex: 0x8C3F18), Color(hex: 0x431806), rim: 4)
            c.drawLayer { l in l.clip(to: q); l.fill(oval(p(0, 13), 25, 11), with: .color(Color(hex: 0xEBCB9A))) }; c.fill(oval(p(-5, -1.5), 4, 7, 28), with: .color(.white.opacity(0.55)))
        case .spring:
            c.stroke(limbLine(p(-3, 0), p(10, 5), p(23, 1)), with: .color(green.1), style: StrokeStyle(lineWidth: 2.6, lineCap: .round)); volume(&c, oval(p(15, 7), 11, 5, 30), green.0, green.1, green.2, rim: 1.4)
            for i in 0..<10 { let a = CGFloat(i) * .pi / 5; volume(&c, oval(p(-6 + cos(a) * 7.4, 1 + sin(a) * 7.4), 9.5, 5.8, Double(i) * 36), .white, Color(hex: 0xFFFDF8), Color(hex: 0xC3BCCB), rim: 1.1) }
            volume(&c, oval(p(-6, 1), 8.6, 8.6), Color(hex: 0xFFE26A), Color(hex: 0xF9B823), Color(hex: 0xB0700A), rim: 1.8)
        case .summer:
            var q = Path(); q.move(to: p(0, -8)); q.addCurve(to: p(0, 15), control1: p(18, -12), control2: p(12, 9)); q.addCurve(to: p(0, -8), control1: p(-12, 9), control2: p(-18, -12)); q.closeSubpath()
            volume(&c, q, Color(hex: 0xFF7A70), Color(hex: 0xEB2B3C), Color(hex: 0x8C0B20), rim: 4)
            for (x, y) in [(-5.5, 0.0), (0, -1.5), (5.5, 0), (-3, 5), (3, 5), (0, 10)] as [(CGFloat, CGFloat)] { c.fill(oval(p(x, y), 1.5, 2.3), with: .color(Color(hex: 0xFFE39A))) }
            for d in [-64.0, -24, 24, 64] { c.drawLayer { l in l.translateBy(x: 0, y: -8); l.rotate(by: .degrees(d)); volume(&l, oval(p(0, 3.6), 4.6, 9), green.0, green.1, green.2, rim: 1) } }
        case .autumn:
            var s = Path(); s.move(to: p(-4.5, 1)); s.addCurve(to: p(-5.5, 13), control1: p(-3.6, 6), control2: p(-6.5, 9)); s.addQuadCurve(to: p(5.5, 13), control: p(0, 17)); s.addCurve(to: p(4.5, 1), control1: p(6.5, 9), control2: p(3.6, 6)); s.closeSubpath()
            volume(&c, s, .white, Color(hex: 0xFBEFD9), Color(hex: 0xB99C70), rim: 2)
            var q = Path(); q.move(to: p(-14, 3)); q.addCurve(to: p(14, 3), control1: p(-13, -15), control2: p(13, -15)); q.addQuadCurve(to: p(-14, 3), control: p(0, 8)); q.closeSubpath()
            volume(&c, q, Color(hex: 0xFF7466), Color(hex: 0xE23434), Color(hex: 0x8A1020), rim: 3.6)
            for (x, y, z) in [(-7, -1, 4.6), (0.5, -5.5, 5), (7.5, 0, 4.2), (0, 2, 3)] as [(CGFloat, CGFloat, CGFloat)] { c.fill(oval(p(x, y), z, z * 0.85), with: .color(.white)) }
        }
    }

    private func elephantHead(_ c: inout GraphicsContext, mammoth: Bool) {
        let flap = wave(4, 0.9)
        for s in [-1, 1] as [CGFloat] {
            c.drawLayer { l in
                l.translateBy(x: s * 20, y: -8); l.rotate(by: .degrees(Double(s * flap))); let k: CGFloat = mammoth ? 0.72 : 1
                var e = Path(); e.move(to: p(-s * 6, -13)); e.addCurve(to: p(s * 29 * k, -14 * k), control1: p(s * 5, -27 * k), control2: p(s * 25 * k, -27 * k)); e.addCurve(to: p(s * 12 * k, 27 * k), control1: p(s * 33 * k, 3), control2: p(s * 25 * k, 25 * k)); e.addQuadCurve(to: p(-s * 6, 10), control: p(s * 2, 26 * k)); e.closeSubpath()
                soft(&l, e, 5); l.drawLayer { q in q.clip(to: e); q.addFilter(.blur(radius: 2)); q.fill(e.applying(CGAffineTransform(translationX: s * 5, y: 1).scaledBy(x: 0.7, y: 0.72)), with: .color(Color(hex: mammoth ? 0xC79A7C : 0xD3A9A4).opacity(0.75))) }
            }
        }
        let h = face(28, 20, 14, -31, 24); soft(&c, h, 9)
        for s in [-1, 1] as [CGFloat] { let L: CGFloat = mammoth ? 1.35 : 1; volume(&c, limb([p(s * 12, 13), p(s * 18, 24 * L), p(s * 24, 23 * L)], bend: 0.5) { t in 4.2 - 2.8 * t }, .white, Color(hex: 0xF6EEDC), Color(hex: 0xA6987C), rim: 1.8) }
        treat(&c)
        // The trunk, curling round its treat
        let up = act == .leap, q = limb(up ? [p(0, 4), p(-6, 42), p(-50, 34), p(-41, -20)] : [p(0, 4), p(-7, 25), p(-2, 45), p(13, 41)]) { t in 10.5 - 5 * t }
        if up { c.drawLayer { l in l.addFilter(.blur(radius: 2.4)); l.fill(q.applying(CGAffineTransform(translationX: 1.6, y: 2.4)), with: .color(coat.dark.opacity(0.75))) } }
        volume(&c, q, coat.light, coat.base, coat.dark, rim: 4, joint: (p(0, 2), p(-2, 14)))
        c.drawLayer { l in l.clip(to: q); var g = Path(); if up { for i in 0..<9 { let k = 0.3 + CGFloat(i) * 0.075, a = mix(mix(p(0, 4), p(-6, 42), k), mix(p(-6, 42), p(-50, 34), k), k), b = mix(mix(p(-6, 42), p(-50, 34), k), mix(p(-50, 34), p(-41, -20), k), k), o = mix(a, b, k), n = max(0.1, hypot(b.x - a.x, b.y - a.y)), u = p(-(b.y - a.y) / n * 9, (b.x - a.x) / n * 9); g.move(to: p(o.x - u.x, o.y - u.y)); g.addLine(to: p(o.x + u.x, o.y + u.y)) } } else { for i in 0..<7 { let y = 14 + CGFloat(i) * 4.4; g.move(to: p(-18, y + 1)); g.addQuadCurve(to: p(12, y - 2), control: p(-4, y + 4)) } }; l.stroke(g, with: .color(coat.dark.opacity(0.35)), lineWidth: 1.1) }; if up { shower(&c, p(-41, -24), snow: mammoth) }
        gaze(&c, 14.5, mammoth ? -4 : -6, 11, 14, lash: !mammoth); blush(&c, 20, 6, 0.45)
        if mammoth { for (x, y, w, t, a) in [(-14.0, -26.0, 13.0, 18.0, 34.0), (14.0, -26.0, 13.0, 18.0, -34.0), (-7.0, -28.0, 14.0, 23.0, 16.0), (7.0, -28.0, 14.0, 23.0, -16.0), (0.0, -30.0, 14.0, 25.0, 0.0)] { volume(&c, oval(p(x, y), w, t, a), Color(hex: build.hair[0]), Color(hex: build.hair[1]), Color(hex: build.hair[2]), rim: 3) } }
        if snowed, hat == nil { var w = Path(); for (x, y, z) in [(-11.0, -34.0, 15.0), (0.0, -39.0, 19.0), (11.0, -34.0, 15.0)] as [(CGFloat, CGFloat, CGFloat)] { w = w.union(oval(p(x, y), z, 10, Double(x) * 1.6)) }; volume(&c, w, .white, Color(hex: 0xF1F7FF), Color(hex: 0x9DB9D8), rim: 2.6) }
    }

    private func rhinoHead(_ c: inout GraphicsContext) {
        ears(&c, p(18, -24), p(28, -43), 9, 0xCDAFA6)
        let h = face(28, 24, 26, -30, 37); soft(&c, h, 9); treat(&c)
        volume(&c, oval(p(0, 24), 49, 27), Color(hex: 0xC9C3BD), Color(hex: 0x9D9791), Color(hex: 0x4A4643), rim: 5)
        for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 14, 24), 5, 6.6, Double(s) * 20), with: .color(Color(hex: 0x3F3B38))) }
        for (y, w, t) in [(-2.0, 11.0, 17.0), (17.0, 18.0, 36.0)] as [(CGFloat, CGFloat, CGFloat)] {
            var k = Path(); k.move(to: p(-w / 2, y)); k.addQuadCurve(to: p(1, y - t), control: p(-w * 0.2, y - t * 0.5)); k.addQuadCurve(to: p(w / 2, y), control: p(w * 0.36, y - t * 0.45)); k.addQuadCurve(to: p(-w / 2, y), control: p(0, y + 4)); k.closeSubpath()
            volume(&c, k, Color(hex: 0xEDE6DA), Color(hex: 0xC4B9A8), Color(hex: 0x6B6154), rim: 2.6)
        }
        if !mouthful || asleep { smile(&c, 29, 9, 0x3F3B38) }
        gaze(&c, 17.5, -9, 10.5, 13); blush(&c, 23, 4, 0.4)
    }

    private func hippoHead(_ c: inout GraphicsContext) {
        round(&c, 22, -28, 13, 0xD9A29C)
        let h = face(27, 26, 26, -29, 32); soft(&c, h, 9); treat(&c)
        var m = oval(p(-13, 16), 38, 31).union(oval(p(13, 16), 38, 31)); m = m.union(oval(p(0, 18), 50, 29))
        volume(&c, m, Color(hex: 0xD3CBCA), Color(hex: 0xAFA5A5), Color(hex: 0x5A4E50), rim: 6)
        for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 11, 7), 6, 7.4, Double(s) * 14), with: .color(Color(hex: 0x544B4C))) }
        if !mouthful || asleep { for s in [-1, 1] as [CGFloat] { volume(&c, Path(roundedRect: CGRect(x: s * 7 - 2.6, y: 23.5, width: 5.2, height: 6), cornerRadius: 2), .white, Color(hex: 0xFBF4E2), Color(hex: 0xA99B78), rim: 1) } }
        blush(&c, 28, 15, 0.7); smile(&c, 21, 13, 0x544B4C); gaze(&c, 14.5, -11, 11, 14)
        if hat == nil || hat == .sunglasses || hat == .starGlasses || hat == .bowTie || hat == .scarf { bathDuck(&c, p(0, -26)) }
    }

    private func poodleHead(_ c: inout GraphicsContext) {
        for s in [-1, 1] as [CGFloat] { let e = fleece(p(s * 30, 6), 13, 25, 11).union(oval(p(s * 30, 6), 20, 42)); volume(&c, e, .white, Color(hex: 0xDFE0E6), Color(hex: 0x9294A0), rim: 4) }
        let h = face(23, 17, 13, -25, 33); volume(&c, h, .white, Color(hex: 0xE4E5EA), Color(hex: 0x8E8F98), rim: 6); treat(&c)
        volume(&c, oval(p(0, 20), 27, 20), .white, Color(hex: 0xF1F1F4), Color(hex: 0x9A9BA5), rim: 3)
        let w = fleece(p(0, -29), 25, 19, 11).union(oval(p(0, -29), 40, 30)); volume(&c, w, puffs.0, puffs.1, puffs.2, rim: 5)
        if season == .christmas { for i in 0..<7 { let a = CGFloat(i) * 2.4, r = 6.6 * sqrt(CGFloat(i)), k = 0.4 + 0.6 * abs(sin(t * 1.8 + Double(i) * 1.7)), o = p(cos(a) * r, -29 + sin(a) * r * 0.75), z = 4.4 * CGFloat(k); var g = Path(); g.move(to: p(o.x, o.y - z)); for (dx, dy) in [(0.22, -0.22), (1, 0), (0.22, 0.22), (0, 1), (-0.22, 0.22), (-1, 0), (-0.22, -0.22)] as [(CGFloat, CGFloat)] { g.addLine(to: p(o.x + dx * z, o.y + dy * z)) }; g.closeSubpath(); c.fill(g, with: .color(Color(hex: [0xF0B73A, 0xE66A9A, 0x5AA8E8][i % 3]).opacity(k))) } }
        nose(&c, 14, 6); if !mouthful || asleep { grin(&c, 22, 6) }
        gaze(&c, 12.5, 0, 11, 13.5, lash: true); blush(&c, 17.5, 10, 0.45)
    }

    // MARK: From the sea and the garden

    /// How far the whole animal has moved from where it is drawn: afloat, hopping, or lying on the floor.
    private var drift: CGFloat {
        switch stance {
        case .quadSleep: return 236 - build.low
        case .quadHop: return -22
        case .quadStretch: return -4
        case .quadNod: return build.float ? 6 : 3
        default: return build.float ? wave(3.4, 1.5) : 0
        }
    }

    private func odd(_ c: inout GraphicsContext) {
        let keep = c; c.translateBy(x: 0, y: drift); defer { c = keep }
        let e = species?.emoji ?? "", C = coat, F = feet, breath = wave(asleep ? 1.2 : 1.6, 1.1), awake = stance != .quadSleep, up = stance == .quadHop || stance == .quadStretch
        let flick = wave(act == .walk || up ? 9 : 4, act == .walk || up ? 8 : 1.8), run = act == .walk ? wave(5, 9) : 0
        let h = p(build.head.x, build.head.y), black = (Color(hex: 0x5C5C62), Color(hex: 0x2A2A2F), Color(hex: 0x0C0C0F))
        func fin(_ o: P, _ deg: Double, _ len: CGFloat, _ w: CGFloat, _ bend: CGFloat = 0) { volume(&c, plume(o, deg, len, w, bend), F.light, F.base, F.dark, rim: 3) }
        /// A pointed fin, swept back.
        func blade(_ o: P, _ deg: Double, _ len: CGFloat, _ w: CGFloat, _ sweep: CGFloat) {
            c.drawLayer { l in l.translateBy(x: o.x, y: o.y); l.rotate(by: .degrees(deg)); var f = Path(); f.move(to: p(0, -w * 0.5)); f.addCurve(to: p(len, sweep), control1: p(len * 0.42, -w * 0.42), control2: p(len * 0.86, sweep - w * 0.1)); f.addCurve(to: p(0, w * 0.5), control1: p(len * 0.66, sweep + w * 0.16), control2: p(len * 0.28, w * 0.22)); f.closeSubpath(); volume(&l, f, F.light, F.base, F.dark, rim: 3) }
        }
        func dressed(_ b: Path, _ x: CGFloat, _ w: CGFloat, _ y: CGFloat) { cloth(&c, b, Path(CGRect(x: x - w / 2, y: 0, width: w, height: 260))); badge(&c, p(x, y)) }
        func belly(_ b: Path, _ q: Path, _ soft: CGFloat = 4) { if let k = species?.belly { patch(&c, b, q, k, soft) } }
        /// A thin leg with a knee.
        func leg(_ a: P, _ k: P, _ z: P, _ w: CGFloat = 4, far: Bool = false) {
            guard awake else { return }
            let q = p(z.x + (far ? run : -run), z.y); var l = Path(); l.move(to: a); l.addQuadCurve(to: k, control: p((a.x + k.x) / 2, min(a.y, k.y) - 2)); l.addQuadCurve(to: q, control: p(k.x + (q.x - k.x) * 0.2, (k.y + q.y) / 2))
            c.stroke(l, with: .color(F.dark), style: StrokeStyle(lineWidth: w + 1.2, lineCap: .round, lineJoin: .round)); c.stroke(l, with: .color(far ? F.base : F.light), style: StrokeStyle(lineWidth: w - 0.8, lineCap: .round, lineJoin: .round))
            c.fill(oval(q, w * 1.9, w * 1.3), with: .color(F.base))
        }
        func claw(_ from: P, _ elbow: P, _ o: P, _ deg: Double, _ k: CGFloat) {
            volume(&c, limb([from, elbow, o], bend: 0.3) { _ in 4.6 * k }, C.light, C.base, C.dark, rim: 2)
            let snap = Double(wave(up || act == .eat ? 12 : 5, 5))
            for (d, w) in [(-27.0 - snap, 21.0), (27.0 + snap, 17.0)] { volume(&c, plume(p(o.x, o.y), deg + d, 34 * k, w * k, d < 0 ? 9 : -9), C.light, C.base, C.dark, rim: 3) }
            volume(&c, oval(o, 19 * k, 18 * k), C.light, C.base, C.dark, rim: 3)
        }
        switch e {
        case "🐳", "🐬", "🦈":
            let whale = e == "🐳", shark = e == "🦈", R: CGFloat = whale ? 41 : shark ? 29 : 27, end = whale ? p(196, 142 + flick) : p(196, 176 + flick)
            let b = limb([p(h.x + 4, h.y + 8), p(h.x + 48, h.y + (whale ? 12 : 4)), p(170, whale ? 196 : 188), end]) { t in max(4.5, R * (t < 0.3 ? 1 : 1 - pow((t - 0.3) / 0.7, 1.15) * 0.95)) }
            if shark { blade(p(end.x - 5, end.y), -58, 44, 17, 5); blade(p(end.x - 5, end.y), 52, 30, 14, -4) } else { blade(p(end.x - 4, end.y + 2), whale ? -134 : -62, whale ? 38 : 34, 20, whale ? -6 : 5); blade(p(end.x - 4, end.y + 2), whale ? -26 : 40, whale ? 38 : 34, 20, whale ? 6 : -5) }
            if !whale { blade(p(136, h.y - 12), -78, shark ? 42 : 36, 34, 15) }
            blade(p(120, h.y + R * 0.6), 56 + Double(flick), whale ? 40 : 40, 20, 5)
            soft(&c, b, 10); belly(b, limb([p(h.x, h.y + R * 0.98), p(h.x + 44, h.y + R * 1.02), p(166, h.y + R * 0.9), p(184, h.y + 22)]) { t in R * 0.5 * (1 - t * 0.7) })
            if shark { var g = Path(); for i in 0..<3 { let x = 118 + CGFloat(i) * 6; g.move(to: p(x, h.y - 5)); g.addQuadCurve(to: p(x, h.y + 13), control: p(x - 5, h.y + 4)) }; if wear == nil { c.stroke(g, with: .color(C.dark.opacity(0.6)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round)) } }
            dressed(b, whale ? 142 : 134, 32, h.y + 8); blade(p(112, h.y + R * 0.55), 78 + Double(flick), whale ? 42 : 40, 21, 6)
            if whale, awake, hat == nil, act != .nod {
                // Its fountain
                for (a, l) in [(-122.0, 19.0), (-58.0, 19.0), (-90.0, 25.0)] { let k = CGFloat(l) + wave(3, 3, a); let o = p(h.x + 4, h.y - 34); var w = Path(); let q = CGFloat(a) * .pi / 180; w.move(to: o); w.addQuadCurve(to: p(o.x + cos(q) * k * 1.25, o.y + sin(q) * k * 0.72), control: p(o.x + cos(q) * k * 0.4, o.y + sin(q) * k * 1.3)); c.stroke(w, with: .color(Color(hex: 0xA9E6FF)), style: StrokeStyle(lineWidth: 4, lineCap: .round)); c.fill(oval(p(o.x + cos(q) * k * 1.3, o.y + sin(q) * k * 0.55), 5.4, 6.4), with: .color(Color(hex: 0xD2F3FF))) }
            }
        case "🦭":
            for d in [-16.0, 14.0] { fin(p(192, 219), d + Double(flick), 30, 15) }
            fin(p(112, 200), 62, 38, 18)
            let b = limb([p(h.x + 6, h.y + 6), p(104, 186), p(140, 202), p(196, 219)]) { t in 25 + 9 * sin(.pi * min(1, t * 1.5)) - 20 * t * t }
            soft(&c, b, 10); belly(b, oval(p(92, 206), 46, 60)); c.drawLayer { l in l.clip(to: b); for i in 0..<8 { l.fill(oval(p(124 + CGFloat((i * 23) % 56), 186 + CGFloat((i * 13) % 24)), 5, 3.6), with: .color(C.dark.opacity(0.22))) } }
            dressed(b, 134, 32, 200); fin(p(98, 206), 112 - Double(up ? 40 : 0), 34, 19)
        case "🐠", "🐟", "🐡":
            let puff = e == "🐡", b = puff ? oval(p(114, 176), 104, 82 + breath) : oval(p(120, 176), 100, e == "🐠" ? 70 : 60), tail = p(puff ? 160 : 162, 176)
            for i in 0..<4 { let a = -42 + Double(i) * 28; volume(&c, plume(tail, a + Double(flick), puff ? 34 : 42, 21), F.light, F.base, F.dark, rim: 3) }
            if puff { for i in 0..<26 { let a = CGFloat(i) / 26 * 2 * .pi; let o = p(114 + cos(a) * 49, 176 + sin(a) * 38); volume(&c, plume(o, Double(a) * 180 / .pi, 13, 7), Color(hex: 0xFFE2B4), Color(hex: 0xE2A04A), Color(hex: 0x7E4406), rim: 1.4) } }
            else { for i in 0..<5 { fin(p(112 + CGFloat(i) * 9, 148 + CGFloat(i) * CGFloat(i) * 0.8), -70 + Double(i) * 10, e == "🐠" ? 36 : 25, 17, 5); fin(p(116 + CGFloat(i) * 7, 202 - CGFloat(i)), 66 - Double(i) * 9, 20, 13) } }
            soft(&c, b, 10)
            if e == "🐠" { patch(&c, b, oval(p(122, 208), 130, 56), 0xF6E03A, 5); c.drawLayer { l in l.clip(to: b); for x in [118.0, 137.0, 154.0] { l.fill(oval(p(x, 164), 6.5, 62, 8), with: .color(.white.opacity(0.92))) } } } else { belly(b, oval(p(116, 208), 100, 48), 5) }
            if puff { c.drawLayer { l in l.clip(to: b); for i in 0..<10 { l.fill(oval(p(126 + CGFloat((i * 19) % 34), 148 + CGFloat((i * 11) % 34)), 5, 5), with: .color(Color(hex: 0x9A5410).opacity(0.65))) } } }
            else if e == "🐟" { var g = Path(); for j in 0..<4 { for i in 0..<5 { let x = 116 + CGFloat(i) * 10 + (j % 2 == 0 ? 0 : 5), y = 160 + CGFloat(j) * 9; g.move(to: p(x, y - 3.5)); g.addQuadCurve(to: p(x, y + 3.5), control: p(x + 5, y)) } }; c.drawLayer { l in l.clip(to: b); l.stroke(g, with: .color(C.dark.opacity(0.35)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round)) } }
            dressed(b, puff ? 136 : 134, 26, 178); fin(p(puff ? 140 : 124, 190), 28 + Double(flick) * 2, 27, 18)
        case "🦀":
            for s in [-1, 1] as [CGFloat] { for i in 0..<3 { let y = 194 + CGFloat(i) * 6; leg(p(112 + s * 38, y), p(112 + s * (64 - CGFloat(i) * 5), y - 6 + CGFloat(i) * 6), p(112 + s * (76 - CGFloat(i) * 12), 232), 6) }; claw(p(112 + s * 38, 184), p(112 + s * 62, 178), p(112 + s * 64, up ? 134 : 148), s > 0 ? -72 : -108, 1.1) }
            let b = oval(p(112, 192), 106, 64 + breath); soft(&c, b, 10); cloth(&c, b, Path(CGRect(x: 0, y: 190, width: 240, height: 60)))
        case "🦞":
            for (x, k) in [(112.0, 0.0), (126.0, 5.0), (140.0, 9.0)] { leg(p(x, 208), p(x + k + 5, 214), p(x + k, 232), 4.4, far: true); leg(p(x - 6, 208), p(x - 9, 216), p(x - 13, 232), 4.4) }
            for i in 0..<5 { fin(p(192, 190), -58 + Double(i) * 29, 30, 16) }
            claw(p(104, 192), p(124, 172), p(134, up ? 136 : 146), -62, 0.95)
            let b = limb([p(92, 188), p(124, 184), p(158, 196), p(192, 190)]) { t in 28 - 15 * t }; soft(&c, b, 8)
            var g = Path(); for i in 0..<5 { let x = 134 + CGFloat(i) * 12; g.move(to: p(x, 160)); g.addQuadCurve(to: p(x, 220), control: p(x + 9, 190)) }; c.drawLayer { l in l.clip(to: b); l.stroke(g, with: .color(C.dark.opacity(0.55)), lineWidth: 2) }
            dressed(b, 122, 28, 190); claw(p(84, 204), p(60, 212), p(46, 194), -100, 1)
        case "🦐":
            for i in 0..<4 { fin(p(190 - CGFloat(i) * 5, 206), 34 + Double(i) * 24, 25, 13) }
            for i in 0..<5 { let x = 106 + CGFloat(i) * 13; leg(p(x, 200), p(x - 2, 210), p(x - 9, 220), 3.6) }
            let b = limb([p(92, 176), p(130, 138), p(188, 164), p(188, 206)]) { t in 26 - 15 * t }; soft(&c, b, 8)
            var g = Path(); for i in 0..<6 { let t = 0.28 + CGFloat(i) * 0.12, o = mix4([p(92, 176), p(130, 138), p(188, 164), p(188, 206)], t), u = mix4([p(92, 176), p(130, 138), p(188, 164), p(188, 206)], t + 0.02), d = hypot(u.x - o.x, u.y - o.y), n = p(-(u.y - o.y) / d * 26, (u.x - o.x) / d * 26); g.move(to: p(o.x - n.x, o.y - n.y)); g.addQuadCurve(to: p(o.x + n.x, o.y + n.y), control: p(o.x + (u.x - o.x) / d * 9, o.y + (u.y - o.y) / d * 9)) }
            c.drawLayer { l in l.clip(to: b); l.stroke(g, with: .color(C.dark.opacity(0.45)), lineWidth: 2) }; dressed(b, 126, 24, 176)
        case "🦑", "🐙", "🪼":
            let jelly = e == "🪼", squid = e == "🦑", base: CGFloat = awake ? (squid || jelly ? 222 : 232) : build.low - 5, top = h.y + (jelly ? 24 : squid ? 24 : 34)
            func arm(_ i: Int, _ n: Int, _ w: CGFloat) {
                let t = CGFloat(i) / CGFloat(n - 1) * 2 - 1, x = 112 + t * (jelly ? 26 : 20), z = wave(jelly ? 6 : 4, 1.7, Double(i) * 1.3) * (up ? 2 : 1), spread: CGFloat = jelly ? 30 : squid ? 42 : 66
                let q = limb([p(x, top), p(112 + t * spread * 0.9, (top + base) / 2 + 6), p(112 + t * spread + z, base + 2), p(112 + t * (spread + (jelly ? 4 : 17)) + z, base - (jelly ? -6 : 15 * abs(t) + 2))]) { t in w * (1 - 0.66 * t) }
                volume(&c, q, C.light, C.base, C.dark, rim: 3)
                if !jelly { c.drawLayer { l in l.clip(to: q); for j in 0..<4 { l.fill(oval(p(112 + t * (spread * 0.86 + CGFloat(j) * 6) + z, base + 3 - CGFloat(j)), 4, 3.4), with: .color(.white.opacity(0.4))) } } }
            }
            let n = jelly ? 7 : squid ? 6 : 8
            for i in stride(from: 1, to: n, by: 2) { arm(i, n, jelly ? 4.6 : squid ? 6.5 : 10) }; for i in stride(from: 0, to: n, by: 2) { arm(i, n, jelly ? 4.6 : squid ? 6.5 : 10) }
            let b = oval(p(112, top + (jelly ? 6 : 10)), jelly ? 58 : squid ? 52 : 62, jelly ? 28 : 44); soft(&c, b, 6); cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 240, height: 260)))
            if jelly { for x in [96.0, 112.0, 128.0] { volume(&c, limb([p(x, top), p(x + 6, top + 16), p(x - 6 + wave(3, 1.4, x), top + 30), p(x + wave(5, 1.4, x), top + 48)]) { t in 8 - 6 * t }, .white, Color(hex: 0x9CD8FF), Color(hex: 0x2E8CF4), rim: 3) } }
        case "🐍":
            volume(&c, limb([p(150, 222), p(186, 226), p(198, 212), p(210, 196 + flick)]) { t in 9 - 7.4 * t }, C.light, C.base, C.dark, rim: 3)
            var all = Path(); for (x, y, w, t) in [(122.0, 219.0, 118.0, 30.0), (120.0, 200.0, 94.0, 28.0), (116.0, 183.0, 66.0, 25.0)] { let o = oval(p(x, y - breath * 0.4), w, t); all = all.union(o); soft(&c, o, 7); c.drawLayer { l in l.clip(to: o); for i in 0..<9 { l.fill(oval(p(x - w / 2 + 6 + CGFloat(i) * w / 8.4, y - t * 0.22), 8, 9), with: .color(C.dark.opacity(0.35))) } } }
            cloth(&c, all, Path(CGRect(x: 104, y: 0, width: 34, height: 260))); badge(&c, p(121, 200))
            let q = limb([p(110, 184), p(122, 172), p(h.x + 6, h.y + 14)], bend: 0.3) { _ in 12 }; soft(&c, q, 5); belly(q, limb([p(102, 186), p(110, 174), p(h.x - 2, h.y + 16)], bend: 0.3) { _ in 5 }, 1.6)
        case "🦇":
            let beat = Double(wave(up || act == .walk ? 22 : 7, up || act == .walk ? 9 : 2)), open = awake
            for s in [-1, 1] as [CGFloat] { c.drawLayer { l in
                l.translateBy(x: 112 + s * 18, y: 176); l.scaleBy(x: s, y: 1); l.rotate(by: .degrees(open ? -beat * 0.6 - 6 : 58)); let k: CGFloat = open ? 1 : 0.7; l.scaleBy(x: k, y: k)
                var w = Path(); w.move(to: p(-6, -6)); w.addQuadCurve(to: p(38, -40), control: p(12, -36)); w.addQuadCurve(to: p(82, 4), control: p(72, -30)); w.addQuadCurve(to: p(56, 12), control: p(68, -4)); w.addQuadCurve(to: p(32, 19), control: p(44, 4)); w.addQuadCurve(to: p(6, 24), control: p(19, 9)); w.addLine(to: p(-6, 18)); w.closeSubpath()
                volume(&l, w, F.light, F.base, F.dark, rim: 5); var g = Path(); for z in [p(56, 12), p(32, 19), p(6, 24)] { g.move(to: p(38, -40)); g.addQuadCurve(to: z, control: p((38 + z.x) / 2 + 5, -14)) }; l.stroke(g, with: .color(C.light.opacity(0.65)), lineWidth: 2)
            } }
            for s in [-1, 1] as [CGFloat] { if awake { volume(&c, oval(p(112 + s * 10, 212), 13, 10), F.light, F.base, F.dark, rim: 2) } }
            let b = oval(p(112, 186), 52, 58 + breath); soft(&c, b, 8); belly(b, oval(p(112, 192), 34, 46), 3); cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 240, height: 200))); badge(&c, p(112, 188))
        case "🐝", "🐞", "🐜", "🦗":
            let bee = e == "🐝", bug = e == "🐞", ant = e == "🐜", floor: CGFloat = bee ? 218 : 232, y0: CGFloat = bee ? 194 : bug ? 212 : 204
            for (i, x) in [104.0, 126.0, 146.0].enumerated() { leg(p(x + 4, y0 - 4), p(x + 12, y0 + 2), p(x + 13, floor), ant ? 4 : 4.6, far: true); _ = i }
            func wings() { let z = Double(wave(up || act == .walk || bee ? 9 : 2, bee ? 26 : 9)); for (d, len) in [(-74.0, 56.0), (-42.0, 52.0)] { let f = plume(p(124, 160), d + z, CGFloat(len), 34); c.fill(f, with: .linearGradient(Gradient(colors: [.white.opacity(0.85), Color(hex: 0xCFE6F6).opacity(0.6)]), startPoint: p(124, 160), endPoint: p(150, 106))); c.stroke(f, with: .color(.white.opacity(0.9)), lineWidth: 1.6) } }
            if bee, awake { wings() }
            if ant {
                let a = oval(p(166, 186), 58, 46 + breath, 14), m = oval(p(116, 188), 46, 32); volume(&c, oval(p(138, 190), 15, 13), C.light, C.base, C.dark, rim: 3); soft(&c, a, 8); c.drawLayer { l in l.clip(to: a); var g = Path(); for i in 0..<3 { let x = 158 + CGFloat(i) * 11; g.move(to: p(x, 156)); g.addQuadCurve(to: p(x - 4, 216), control: p(x + 9, 188)) }; l.stroke(g, with: .color(C.dark.opacity(0.4)), lineWidth: 2) }
                soft(&c, m, 6); dressed(m, 118, 24, 189)
            } else if bug {
                let b = oval(p(134, 206), 100, 74 + breath).intersection(Path(CGRect(x: 60, y: 140, width: 160, height: 80))); volume(&c, oval(p(132, 214), 92, 18), black.0, black.1, black.2, rim: 4); soft(&c, b, 10)
                c.drawLayer { l in l.clip(to: b); var g = Path(); g.move(to: p(106, 172)); g.addQuadCurve(to: p(188, 206), control: p(156, 172)); if wear == nil { l.stroke(g, with: .color(black.1), lineWidth: 2.4) }; for (x, y, w) in [(122.0, 196.0, 15.0), (148.0, 202.0, 16.0), (134.0, 176.0, 11.0), (158.0, 183.0, 13.0), (172.0, 206.0, 13.0)] { l.fill(oval(p(x, y), w, w * 0.92), with: .color(black.1)); l.fill(oval(p(x - 2, y - 2), w * 0.4, w * 0.3), with: .color(.white.opacity(0.25))) } }
                dressed(b, 128, 26, 194)
            } else if bee {
                volume(&c, plume(p(178, 182), 8, 15, 8), black.0, black.1, black.2, rim: 1.4)
                let b = oval(p(132, 178), 104, 58 + breath, 6); soft(&c, b, 10); c.drawLayer { l in l.clip(to: b); for x in [118.0, 142.0, 165.0] { l.fill(oval(p(x, 178), 13, 90, 6), with: .color(Color(hex: 0x33260E))) } }
                patch(&c, b, oval(p(92, 176), 34, 60), 0xF2C24A, 4); dressed(b, 122, 28, 180)
            } else {
                for i in 0..<2 { volume(&c, limb([p(178, 184 + CGFloat(i) * 4), p(198, 180), p(218, 172 - CGFloat(i) * 6)], bend: 0) { t in 1.6 - 0.8 * t }, C.light, C.base, C.dark, rim: 0.8) }
                let b = limb([p(92, 188), p(124, 184), p(154, 188), p(186, 190)]) { t in 20 - 10 * t }; soft(&c, b, 7); c.drawLayer { l in l.clip(to: b); var g = Path(); for i in 0..<5 { let x = 134 + CGFloat(i) * 10; g.move(to: p(x, 160)); g.addQuadCurve(to: p(x, 212), control: p(x + 7, 188)) }; l.stroke(g, with: .color(C.dark.opacity(0.4)), lineWidth: 1.8) }
                volume(&c, plume(p(112, 176), 9, 76, 20), C.light, C.base, C.dark, rim: 3); dressed(b, 122, 26, 188)
                // The big jumping leg
                if awake { let k = up ? p(178, 180) : p(176, 144), z = up ? p(204, 226) : p(188, 231); volume(&c, limb([p(140, 196), mix(p(140, 196), k, 0.5), k], bend: 0) { t in 8.4 - 5.4 * t }, C.light, C.base, C.dark, rim: 3); volume(&c, limb([k, mix(k, z, 0.5), z], bend: 0) { t in 3 - 0.6 * t }, C.light, C.base, C.dark, rim: 1.4); volume(&c, oval(p(z.x - 3, z.y), 13, 6), F.light, F.base, F.dark, rim: 1.4) }
            }
            for x in bee || bug || ant ? [98.0, 118.0, 140.0] : [98.0, 116.0] { leg(p(x, y0), p(x - 5, y0 + 7), p(x - 9, floor + 1), ant ? 4 : 4.6) }
        case "🦋":
            let z = CGFloat(1 - 0.16 * abs(sin(t * (up || act == .walk ? 7 : 1.8)))) * (awake ? 1 : 0.62)
            for s in [-1, 1] as [CGFloat] { c.drawLayer { l in
                l.translateBy(x: 112, y: 178); l.scaleBy(x: s * z, y: 1)
                var a = Path(); a.move(to: p(4, -4)); a.addCurve(to: p(76, -58), control1: p(14, -40), control2: p(48, -66)); a.addCurve(to: p(62, 0), control1: p(92, -50), control2: p(80, -12)); a.addQuadCurve(to: p(4, 4), control: p(34, 10)); a.closeSubpath()
                var b = Path(); b.move(to: p(4, 2)); b.addCurve(to: p(58, 16), control1: p(24, -2), control2: p(54, -2)); b.addCurve(to: p(28, 46), control1: p(62, 36), control2: p(44, 50)); b.addQuadCurve(to: p(4, 10), control: p(10, 38)); b.closeSubpath()
                for q in [b, a] { volume(&l, q, Color(hex: 0x3A3A44), Color(hex: 0x1C1C24), Color(hex: 0x08080C), rim: 3); let k = q.boundingRect, u = q.applying(CGAffineTransform(translationX: k.midX - 3, y: k.midY).scaledBy(x: 0.8, y: 0.8).translatedBy(x: -k.midX, y: -k.midY)); l.fill(u, with: .linearGradient(Gradient(colors: [Color(hex: 0x9CE4FF), Color(hex: 0x36AEF6), Color(hex: 0x1272D0)]), startPoint: p(10, 0), endPoint: p(72, -30))) ; l.drawLayer { m in m.clip(to: u); var g = Path(); for d in [-58.0, -36.0, -12.0, 14.0, 44.0] { g.move(to: p(4, 0)); g.addLine(to: p(96 * cos(d * .pi / 180), 96 * sin(d * .pi / 180))) }; m.stroke(g, with: .color(Color(hex: 0x0C4C94).opacity(0.5)), lineWidth: 1.6) } }
                for (x, y) in [(70.0, -48.0), (74.0, -36.0), (72.0, -24.0), (52.0, 26.0), (43.0, 36.0)] { l.fill(oval(p(x, y), 4, 4), with: .color(.white)) }
            } }
            let b = limb([p(112, 158), p(112, 180), p(112, 208)], bend: 0) { t in 11 - 4 * t }; soft(&c, b, 5); cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 240, height: 196)))
        case "🐌":
            let f = limb([p(h.x + 4, h.y + 16), p(82, 216), p(122, 226), p(214, 231)]) { t in max(2.6, 15 - 11 * t * t) }; soft(&c, f, 6)
            let o = p(138, 184), sh = oval(o, 92, 88); volume(&c, sh, Color(hex: 0xE0B47C), Color(hex: 0xB4803E), Color(hex: 0x54300C), rim: 9)
            c.drawLayer { l in l.clip(to: sh); var g = Path(); for i in 0...90 { let a = CGFloat(i) / 90 * 5.2 * .pi + 0.5, d = 2 + 42 * pow(CGFloat(i) / 90, 0.9), q = p(o.x + 3 + cos(a) * d, o.y + 3 + sin(a) * d * 0.96); i == 0 ? g.move(to: q) : g.addLine(to: q) }; l.stroke(g, with: .color(Color(hex: 0x6E4214).opacity(0.85)), style: StrokeStyle(lineWidth: 3.4, lineCap: .round)); l.stroke(g.applying(CGAffineTransform(translationX: 1.8, y: 2.2)), with: .color(Color(hex: 0xF4D6A4).opacity(0.7)), style: StrokeStyle(lineWidth: 2, lineCap: .round)) }
            dressed(sh, 138, 32, 184)
        case "🐛":
            for i in (0..<6).reversed() {
                let x = 98 + CGFloat(i) * 20, y = 211 - (act == .walk || up ? abs(wave(9, 6, Double(i) * 0.9)) : i == 2 || i == 3 ? 5 : 0), o = p(x, y), w = 40 - CGFloat(i) * 1.8
                if awake { for d in [-6.0, 6.0] { volume(&c, oval(p(x + d, y + 19), 8, 8), F.light, F.base, F.dark, rim: 2) } }
                for a in [-122.0, -90.0, -58.0] { c.fill(plume(p(x, y - w * 0.36), a, 15, 3.4), with: .color(Color(hex: 0xF4F8D8))) }
                let b = oval(o, w, w); soft(&c, b, 6); c.drawLayer { l in l.clip(to: b); l.fill(oval(p(x + 13, y), 9, 50), with: .color(Color(hex: 0x2E3A0A).opacity(0.85))); l.fill(oval(p(x - 3, y - 7), 5, 5), with: .color(Color(hex: 0x4E6A08))) }
                if i == 1 || i == 2 { cloth(&c, b, Path(CGRect(x: 0, y: 0, width: 240, height: 260))) }
            }
        case "🕷️":
            for s in [-1, 1] as [CGFloat] { for i in 0..<4 { let a = CGFloat(i); leg(p(112 + s * 18, 186 + a * 4), p(112 + s * (52 - abs(a - 1) * 4 + a * 2), 160 + a * 12), p(112 + s * (74 - a * 13), 232), 5) } }
            let b = oval(p(112, 180), 76, 70 + breath); soft(&c, oval(p(112, 162), 74, 64), 8); soft(&c, b, 8); cloth(&c, b, Path(CGRect(x: 0, y: 188, width: 240, height: 60)))
        default:
            // The scorpion, its tail curled over its back
            for x in [112.0, 128.0, 144.0] { leg(p(x + 3, 208), p(x + 12, 212), p(x + 13, 232), 4.4, far: true); leg(p(x - 4, 208), p(x - 8, 216), p(x - 11, 232), 4.4) }
            claw(p(108, 196), p(128, 180), p(126, up ? 142 : 152), -84, 0.8)
            var z: [(P, CGFloat)] = []; for i in 0..<7 { let t = CGFloat(i) / 6; let q = mix4([p(166, 198), p(214, 196), p(214, 128 + flick), p(168, 134 + flick)], t); z.append((q, 23 - 9 * t)) }
            for (q, w) in z { volume(&c, oval(q, w, w), C.light, C.base, C.dark, rim: 3.4) }
            if let q = z.last?.0 { volume(&c, plume(p(q.x - 2, q.y), 150, 21, 13, -5), Color(hex: 0xA87A3A), Color(hex: 0x6E4610), Color(hex: 0x2E1A02), rim: 2) }
            let b = limb([p(98, 200), p(124, 196), p(146, 198), p(168, 200)]) { t in 23 - 8 * t }; soft(&c, b, 7); var g = Path(); for i in 0..<4 { let x = 134 + CGFloat(i) * 11; g.move(to: p(x, 170)); g.addQuadCurve(to: p(x, 226), control: p(x + 8, 198)) }; c.drawLayer { l in l.clip(to: b); l.stroke(g, with: .color(C.dark.opacity(0.45)), lineWidth: 1.8) }
            dressed(b, 128, 26, 198); claw(p(90, 210), p(66, 220), p(52, 204), -100, 0.85)
        }
    }

    private func feelers(_ c: inout GraphicsContext, _ x: CGFloat, _ tip: P, _ k: (Color, Color, Color), _ knob: CGFloat = 8, _ w: CGFloat = 1.8) {
        for s in [-1, 1] as [CGFloat] { let z = p(s * (tip.x + wave(2, 1.6)), tip.y); volume(&c, limb([p(s * x, -22), p(s * x * 1.1, (tip.y - 22) / 2 - 4), z], bend: -0.4) { _ in w }, k.0, k.1, k.2, rim: 1); if knob > 0 { volume(&c, oval(z, knob, knob), k.0, k.1, k.2, rim: 2) } }
    }

    private func oddHead(_ c: inout GraphicsContext) {
        let e = species?.emoji ?? "", h = ball(27, 31, -28, 28), black = (Color(hex: 0x6A6A72), Color(hex: 0x33333A), Color(hex: 0x0E0E12)), own = (coat.light, coat.base, coat.dark), ink: UInt32 = 0x3A1E14
        func mouth(_ y: CGFloat, _ w: CGFloat, _ k: UInt32 = 0x3A1E14) { treat(&c); smile(&c, y, w, k) }
        switch e {
        case "🐳", "🐬", "🦈":
            soft(&c, h, 9); patch(&c, h, oval(p(0, 25), 58, 27), 0xF4FAFC, 3)
            if e == "🐬" { treat(&c); volume(&c, oval(p(0, 13), 25, 19), own.0, own.1, own.2, rim: 4); patch(&c, oval(p(0, 13), 25, 19), oval(p(0, 23), 27, 12), 0xF4FAFC, 2); smile(&c, 14, 11, 0x0E4C70); gaze(&c, 15, -6, 11.5, 14.5) }
            else { mouth(e == "🐳" ? 10 : 11, 13, 0x23404C); if e == "🦈" { for s in [-1, 1] as [CGFloat] { var t = Path(); t.move(to: p(s * 7 - 2.6, 15.4)); t.addLine(to: p(s * 7, 21)); t.addLine(to: p(s * 7 + 2.6, 15.4)); t.closeSubpath(); c.fill(t, with: .color(.white)); c.fill(oval(p(s * 4, 3), 2.6, 3), with: .color(coat.dark)) } }; gaze(&c, 15.5, -4, 11.5, 14.5) }
            blush(&c, 24, 8, 0.6)
        case "🦭":
            soft(&c, h, 9); treat(&c); for s in [-1, 1] as [CGFloat] { volume(&c, oval(p(s * 7, 14), 18, 14), .white, Color(hex: 0xDEDEE0), Color(hex: 0x77777B), rim: 3) }; nose(&c, 7, 5.6); smile(&c, 18, 5)
            var w = Path(); for s in [-1, 1] as [CGFloat] { for y in [12.0, 16.0] { w.move(to: p(s * 11, y)); w.addLine(to: p(s * 29, y - 2 + (y - 12) * 1.3)) } }; c.stroke(w, with: .color(Color(hex: 0x55555A).opacity(0.8)), lineWidth: 1); gaze(&c, 14, -5, 13, 16); blush(&c, 22, 7, 0.5)
        case "🐠", "🐟", "🐡":
            soft(&c, h, 8); patch(&c, h, oval(p(0, 26), 72, e == "🐠" ? 48 : 34), e == "🐠" ? 0xF6E03A : e == "🐡" ? 0xFFF6E4 : 0xE6F1FB, 5)
            if e == "🐡" { for (x, y) in [(-10.0, -20.0), (0.0, -23.0), (10.0, -20.0), (0.0, -14.0)] { c.fill(oval(p(x, y), 4, 4), with: .color(Color(hex: 0x9A5410).opacity(0.65))) } }
            // Two round lips
            treat(&c); if e != "🐡" { smile(&c, 11, 8, 0x16365E) } else { smile(&c, 11.5, 9, 0x7E4406); for (y, t) in [(10.6, 5.0)] { volume(&c, oval(p(0, y), 11, t), Color(hex: 0xFFC9A0), Color(hex: 0xF0A06C), Color(hex: 0x9A5020), rim: 1.6) } }; gaze(&c, 16, -4, 13, 16); blush(&c, 24, 9, 0.65)
        case "🦀":
            for s in [-1, 1] as [CGFloat] { volume(&c, limb([p(s * 12, -16), p(s * 13, -28), p(s * 14, -34)], bend: 0) { _ in 3 }, own.0, own.1, own.2, rim: 1.6) }
            let b = ball(29, 37, -23, 25); soft(&c, b, 9); mouth(8, 9); gaze(&c, 14, -5, 12, 15); blush(&c, 24, 6, 0.6)
        case "🦞", "🦐":
            for s in [-1, 1] as [CGFloat] { var f = Path(); f.move(to: p(s * 8, -22)); f.addCurve(to: p(s * 46, -44 + wave(4, 1.5)), control1: p(s * 10, -52), control2: p(s * 30, -60)); c.stroke(f, with: .color(coat.dark), style: StrokeStyle(lineWidth: 3.4, lineCap: .round)); c.stroke(f, with: .color(coat.light), style: StrokeStyle(lineWidth: 2, lineCap: .round)) }
            soft(&c, h, 8); volume(&c, plume(p(0, -12), -90, 25, 13), own.0, own.1, own.2, rim: 2); mouth(11, 8); gaze(&c, 14.5, -3, 12, 15); blush(&c, 22, 8, 0.6)
        case "🦑":
            for s in [-1, 1] as [CGFloat] { volume(&c, plume(p(s * 5, -37), s > 0 ? 16 : 164, 30, 21), own.0, own.1, own.2, rim: 3) }
            var b = Path(); b.move(to: p(0, -66)); b.addCurve(to: p(28, -4), control1: p(13, -54), control2: p(26, -30)); b.addCurve(to: p(0, 28), control1: p(31, 18), control2: p(17, 28)); b.addCurve(to: p(-28, -4), control1: p(-17, 28), control2: p(-31, 18)); b.addCurve(to: p(0, -66), control1: p(-26, -30), control2: p(-13, -54)); b.closeSubpath(); soft(&c, b, 8)
            for (x, y) in [(-6.0, -34.0), (6.0, -28.0), (0.0, -44.0), (-9.0, -22.0)] { c.fill(oval(p(x, y), 4.4, 4.4), with: .color(coat.dark.opacity(0.28))) }; mouth(12, 8); gaze(&c, 13.5, -1, 12, 15); blush(&c, 21, 10, 0.65)
        case "🐙": let b = ball(33, 34, -34, 29); soft(&c, b, 9); c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 3)); l.fill(oval(p(-12, -21), 20, 11, -24), with: .color(.white.opacity(0.4))) }; mouth(12, 9); gaze(&c, 13.5, 0, 12.5, 15.5); blush(&c, 23, 10, 0.7)
        case "🪼":
            var b = Path(); b.move(to: p(-34, 15)); b.addCurve(to: p(0, -33), control1: p(-36, -15), control2: p(-20, -33)); b.addCurve(to: p(34, 15), control1: p(20, -33), control2: p(36, -15)); for i in 0..<5 { let x = 34 - 13.6 * CGFloat(i); b.addQuadCurve(to: p(x - 13.6, 15), control: p(x - 6.8, 27)) }; b.closeSubpath(); soft(&c, b, 9)
            for (x, a) in [(-9.0, -34.0), (9.0, 34.0)] { c.stroke(oval(p(x, -20), 9, 13, a), with: .color(.white.opacity(0.55)), lineWidth: 2.4) }; mouth(8, 7, 0x08328E); gaze(&c, 13.5, -1, 11.5, 14.5, 0x2A6AD8); blush(&c, 23, 8, 0.75)
        case "🐍": let b = ball(26, 34, -24, 25); soft(&c, b, 8); for (x, y) in [(-8.0, -17.0), (8.0, -17.0), (0.0, -20.0)] { patch(&c, b, oval(p(x, y), 8, 6), 0x5E7E1C, 1, 0.7) }; patch(&c, b, oval(p(0, 24), 54, 21), 0xF1F0BC, 4); treat(&c); for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 4, 5), 2.6, 3), with: .color(coat.dark)) }; smile(&c, 10, 17, 0x384E08); gaze(&c, 17, -6, 12.5, 15, 0x9A7A1E); blush(&c, 26, 8, 0.6)
        case "🦇":
            ears(&c, p(17, -17), p(30, -55), 14, 0xD9AFA0); soft(&c, h, 8); patch(&c, h, oval(p(0, 14), 46, 32), 0xBE9A84, 5, 0.8); treat(&c)
            for s in [-1, 1] as [CGFloat] { var t = Path(); t.move(to: p(s * 6 - 2, 15)); t.addLine(to: p(s * 6, 20)); t.addLine(to: p(s * 6 + 2, 15)); t.closeSubpath(); c.fill(t, with: .color(.white)) }; nose(&c, 7, 5, [0xE09A8E, 0xA8685C, 0x542A22]); smile(&c, 14, 9); gaze(&c, 14, -4, 12.5, 15.5); blush(&c, 22, 8, 0.6)
        case "🐝": feelers(&c, 8, p(20, -48), black); soft(&c, h, 8); patch(&c, h, oval(p(0, -29), 58, 17), 0x4A3814, 2); mouth(10, 9); gaze(&c, 14, -3, 12, 15); blush(&c, 23, 8, 0.75)
        case "🐞": feelers(&c, 8, p(19, -46), black); volume(&c, h, black.0, black.1, black.2, rim: 8); for s in [-1, 1] as [CGFloat] { volume(&c, oval(p(s * 14.5, -3), 23, 27), .white, Color(hex: 0xF2EEE6), Color(hex: 0x9A948A), rim: 3) }; mouth(13, 8, 0xF2EEE6); gaze(&c, 13.5, -2, 12, 15); blush(&c, 22, 12, 0.75)
        case "🦋": feelers(&c, 6, p(20, -52), (Color(hex: 0x6A6A72), Color(hex: 0x2A2A30), Color(hex: 0x0C0C10)), 7); soft(&c, h, 8); for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 13, 3), 27, 32), 0xCDAE9A, 3) }; mouth(11, 8); gaze(&c, 13.5, -2, 12, 15, 0x2A6AC8, lash: true); blush(&c, 21, 9, 0.7)
        case "🐌": feelers(&c, 10, p(20, -50), own, 13, 3.4); for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * (20 + wave(2, 1.6)), -50), 5, 6), with: .color(Color(hex: 0x3A2414))) }; soft(&c, h, 8); mouth(10, 10); gaze(&c, 14, -3, 12, 15); blush(&c, 23, 8, 0.7)
        case "🐛": feelers(&c, 9, p(19, -44), black, 7); volume(&c, h, Color(hex: 0xFFB45A), Color(hex: 0xF28A1C), Color(hex: 0x8A4204), rim: 8); mouth(10, 10); gaze(&c, 14, -3, 12, 15); blush(&c, 23, 8, 0.7)
        case "🐜": feelers(&c, 9, p(27, -47), own, 7); soft(&c, h, 8); patch(&c, h, oval(p(0, 14), 44, 28), 0xB49A90, 5, 0.75); mouth(12, 9); gaze(&c, 14, -3, 12, 15); blush(&c, 22, 9, 0.65)
        case "🦗": feelers(&c, 7, p(33, -58), own, 0, 1.6); soft(&c, h, 8); patch(&c, h, oval(p(0, 18), 42, 24), 0xE4CB98, 5, 0.85); mouth(11, 9); gaze(&c, 14.5, -4, 12.5, 15.5); blush(&c, 23, 8, 0.6)
        case "🕷️": soft(&c, h, 8); for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 13, 1), 27, 31), 0xD8D4E2, 2.4, 0.95); if !asleep { c.fill(oval(p(s * 7, -18), 5.6, 6), with: .color(Color(hex: 0x111116))); c.fill(oval(p(s * 7 - 0.8, -19), 2, 2.2), with: .color(.white)) } }; mouth(12, 8, 0xE6E2EE); gaze(&c, 13, 0, 12, 15); blush(&c, 22, 10, 0.7)
        default: soft(&c, h, 8); patch(&c, h, oval(p(0, 18), 42, 24), 0xF4D89A, 5, 0.8); mouth(11, 9, ink); gaze(&c, 14, -3, 12, 15); blush(&c, 22, 9, 0.65)
        }
    }

    // MARK: The birds

    /// Where the bird's body is: lower when it lies down to sleep, with the head tucked near its breast.
    private var perch: P { guard let b = build.bird else { return .zero }; return stance == .quadSleep ? p(b.at.x, 236 - b.size.height * 0.5) : p(b.at.x, b.at.y + (stance == .quadNod ? 3 : 0) - (stance == .quadHop ? 22 : 0)) }
    private var birdHead: P {
        guard let b = build.bird else { return .zero }
        let d = perch.y - b.at.y
        switch stance {
        case .quadSleep: return b.upright ? p(build.head.x, build.head.y + d + 5) : p(b.at.x - b.size.width * 0.36, max(build.head.y + d, 236 - max(b.size.height * 0.86, 40)))
        case .quadStretch: return p(build.head.x, build.head.y - 5)
        case .quadHop: return p(build.head.x + 2, build.head.y - 22)
        default: return build.head
        }
    }

    /// The birds that peck at seeds on the floor.
    private var pecks: Bool { build.bird.map { !$0.arms && !$0.upright } ?? false }

    private func seeds(_ c: inout GraphicsContext) {
        let dx: CGFloat = species?.emoji == "🪿" ? -18 : 0
        for (i, x) in [36.0, 47.0, 56.0, 66.0, 77.0, 88.0, 42.0, 71.0].enumerated() { let q = oval(p(x + dx, 233 + CGFloat(i % 3) * 1.8), 5.4, 3.6, Double(i * 47)); volume(&c, q, Color(hex: 0xFFE793), Color(hex: 0xF0BC45), Color(hex: 0x9A6A12), rim: 1) }
    }

    /// Feathers shaken loose: they burst out, then rock gently down to the floor.
    private func feathers(_ c: inout GraphicsContext, _ s: Double, _ n: Int, _ k: [[UInt32]]) {
        for i in 0..<n {
            let q = s - Double(i % 5) * 0.06; guard q > 0, q < 4 else { continue }
            let a = Double(i) * 2.4 + 0.5, out = CGFloat(1 - exp(-q * 4)), slow = CGFloat(q) * (24 + CGFloat(i * 7 % 5) * 6), rock = CGFloat(sin(q * 3 + a)), t = tones(k[i % k.count])
            let x = 134 + CGFloat(cos(a)) * (44 + CGFloat(i * 5 % 4) * 15) * out + rock * 11 * out
            // (never across the face)
            let y = min(231 + CGFloat(i % 3) * 2, max(x < 122 ? 182 : 0, 164 + CGFloat(sin(a)) * 44 * out - 14 * out) + slow)
            c.drawLayer { l in
                l.opacity = min(1, q * 8, (4 - q) * 1.4); l.translateBy(x: x, y: y); l.rotate(by: .degrees(a * 57 + Double(rock) * 32)); let z = 20 + CGFloat(i * 3 % 4) * 2.5
                volume(&l, plume(p(-z / 2, 0), 0, z, 9.5, 4), t.0, t.1, t.2, rim: 1.6)
                var r = Path(); r.move(to: p(-z / 2 - 4, 0)); r.addQuadCurve(to: p(z / 2 - 3, 3), control: p(0, 0)); l.stroke(r, with: .color(t.2.opacity(0.65)), style: StrokeStyle(lineWidth: 1, lineCap: .round))
            }
        }
    }

    /// An egg let go in the hop: it falls, bounces and rolls a little. Where it is, and how much it leans.
    private func dropped(_ s: Double) -> (P, Double) {
        let q = CGFloat(max(0, s - 0.15)), x = 158 + 26 * min(1, q / 1.1), fall = 176 + 330 * q * q
        if fall < 227 { return (p(x, fall), Double(q) * 200) }
        let v = q - 0.393, up = v < 0.34 ? 15 * sin(v / 0.34 * .pi) : v < 0.54 ? 5 * sin((v - 0.34) / 0.2 * .pi) : 0
        return (p(x, 227 - up), 78 * Double(1 - min(1, v / 0.72)))
    }

    /// The hen's egg hatches.
    private func hatching(_ c: inout GraphicsContext, _ s: Double) {
        guard s > 0.15, s < 6 else { return }
        let (o, lean) = dropped(s), shell: [UInt32] = [0xFFFFFF, 0xF3E4CE, 0xB08E62], open = CGFloat(min(1, max(0, (s - 2.3) / 0.35))), shake = s > 1.3 && s < 2.3 ? sin(s * 34) * 9 : 0
        c.drawLayer { l in
            l.opacity = min(1, (6 - s) * 2)
            if open == 0 {
                l.drawLayer { m in m.translateBy(x: o.x, y: o.y); m.scaleBy(x: 1.25, y: 1.25); m.translateBy(x: -o.x, y: -o.y); egg(&m, o, lean + shake, shell) }
                if s > 1.75 { var z = Path(); for i in 0..<7 { let q = p(o.x - 8 + CGFloat(i) * 2.7, o.y + (i % 2 == 0 ? 1.5 : -2)); i == 0 ? z.move(to: q) : z.addLine(to: q) }; l.stroke(z, with: .color(Color(hex: 0x7A5A34)), style: StrokeStyle(lineWidth: 1.2, lineJoin: .round)) }
            } else {
                chick(&l, p(o.x + 2, o.y + 8 - 7 * open - 10 * abs(sin(max(0, CGFloat(s) - 2.6) * 5)) * (s < 4.2 ? 1 : 0)), 0.75 + 0.2 * open, sleepy: false)
                // Half of the shell in front of it, the other half on its head
                for top in [false, true] { l.drawLayer { m in
                    if top { m.translateBy(x: o.x - 4 + 25 * open, y: o.y - 12 * sin(open * .pi) + 3 * open); m.rotate(by: .degrees(Double(open) * 158)) } else { m.translateBy(x: o.x, y: o.y + 1) }
                    m.scaleBy(x: 1.25, y: 1.25); var z = Path(); z.move(to: p(-7, top ? 1 : 0)); for i in 1..<7 { z.addLine(to: p(-7 + CGFloat(i) * 14 / 6, i % 2 == 0 ? 0 : (top ? 2.6 : -2.6))) }
                    z.addCurve(to: p(-7, 0), control1: p(top ? 5 : 7, top ? -11.5 : 9), control2: p(top ? -5 : -7, top ? -11.5 : 9)); z.closeSubpath(); volume(&m, z, Color(hex: shell[0]), Color(hex: shell[1]), Color(hex: shell[2]), rim: 1.8)
                } }
            }
        }
    }

    /// A feather, from its root towards an angle.
    private func plume(_ o: P, _ deg: Double, _ len: CGFloat, _ w: CGFloat, _ bend: CGFloat = 0) -> Path {
        let a = CGFloat(deg) * .pi / 180, u = p(cos(a), sin(a)), n = p(-sin(a), cos(a))
        func at(_ t: CGFloat, _ k: CGFloat) -> P { let q = bend * t * t; return p(o.x + u.x * len * t + n.x * (k + q), o.y + u.y * len * t + n.y * (k + q)) }
        var f = Path(); f.move(to: at(0, -w * 0.16)); f.addCurve(to: at(1, 0), control1: at(0.4, -w * 0.62), control2: at(0.92, -w * 0.62)); f.addCurve(to: at(0, w * 0.16), control1: at(0.92, w * 0.62), control2: at(0.4, w * 0.62)); f.closeSubpath(); return f
    }
    private func tones(_ k: [UInt32]) -> (Color, Color, Color) { (Color(hex: k[0]), Color(hex: k[1]), Color(hex: k[2])) }

    private func bird(_ c: inout GraphicsContext, _ b: Species.Build.Bird) {
        let e = species?.emoji, o = perch, w = b.size.width, h = b.size.height, lean = asleep && stance == .quadSleep ? b.tilt * 0.3 : b.tilt, tilt = lean * .pi / 180, breath = wave(asleep ? 1.4 : 1.8, 1.1)
        let run = act == .walk ? wave(8, 8) : 0, up = stance == .quadStretch || stance == .quadHop, beat = Double(stance == .quadHop ? wave(16, 13) : wave(3, 1.6)), wingC = tones(b.wing), foot = tones(b.foot)
        func on(_ x: CGFloat, _ y: CGFloat) -> P { p(o.x + cos(tilt) * x * w / 2 - sin(tilt) * y * h / 2, o.y + sin(tilt) * x * w / 2 + cos(tilt) * y * h / 2) }
        if b.arms { standing(&c, b, o, breath, run, up); return }
        // Its feet
        func leg(_ from: P, _ to: P, far: Bool = false, tucked: Bool = false) {
            var l = Path(); l.move(to: from); if tucked { l.addLine(to: p(from.x + 14, from.y + 26)); l.addLine(to: p(from.x - 6, from.y + 34)) } else { l.addLine(to: p((from.x + to.x) / 2 + (b.upright ? 0 : 2), (from.y + to.y) / 2)); l.addLine(to: to) }
            let end = tucked ? p(from.x - 6, from.y + 34) : to
            c.stroke(l, with: .color(far ? foot.2 : foot.1), style: StrokeStyle(lineWidth: b.shank, lineCap: .round, lineJoin: .round))
            if !far { c.stroke(l.applying(CGAffineTransform(translationX: -b.shank * 0.2, y: 0)), with: .color(foot.0), style: StrokeStyle(lineWidth: b.shank * 0.35, lineCap: .round, lineJoin: .round)) }
            let spread: [CGFloat] = b.upright ? [-9, 0, 9] : [-14, -8, -1], drop: [CGFloat] = b.upright ? [5, 7, 5] : [2, 6, 5.5]
            if e == "🦆", season != .summer {
                // Yellow rain boots
                var q = Path(); q.move(to: p(end.x - 5, end.y - 13)); q.addLine(to: p(end.x + 6, end.y - 13)); q.addLine(to: p(end.x + 6, end.y + 6)); q.addLine(to: p(end.x - 11, end.y + 6)); q.addCurve(to: p(end.x - 5, end.y - 3), control1: p(end.x - 15, end.y), control2: p(end.x - 7, end.y - 3)); q.closeSubpath()
                let y = far ? (Color(hex: 0xE2AE22), Color(hex: 0xC48E12), Color(hex: 0x7C5406)) : (Color(hex: 0xFFEE8A), Color(hex: 0xFFCB2B), Color(hex: 0xA97008)); volume(&c, q, y.0, y.1, y.2, rim: 2.2)
                c.fill(Path(roundedRect: CGRect(x: end.x - 13, y: end.y + 4.4, width: 19.4, height: 2.8), cornerRadius: 1.2), with: .color(y.2)); c.stroke(limbLine(p(end.x - 4.6, end.y - 10.4), p(end.x, end.y - 9.6), p(end.x + 5.6, end.y - 10.4)), with: .color(.white.opacity(far ? 0.4 : 0.85)), lineWidth: 1.4)
            } else if b.web { var f = Path(); f.move(to: p(end.x + 2, end.y - 3)); f.addLine(to: p(end.x + spread[0], end.y + drop[0])); f.addQuadCurve(to: p(end.x + spread[1], end.y + drop[1]), control: p(end.x + (spread[0] + spread[1]) / 2, end.y + 3)); f.addQuadCurve(to: p(end.x + spread[2] + 2, end.y + drop[2]), control: p(end.x + (spread[1] + spread[2]) / 2 + 1, end.y + 3.5)); f.closeSubpath()
                volume(&c, f, far ? foot.1 : foot.0, far ? foot.2 : foot.1, foot.2, rim: 1.6)
            } else { var f = Path(); for i in 0..<3 { f.move(to: end); f.addLine(to: p(end.x + spread[i], end.y + drop[i])) }; if !b.upright { f.move(to: end); f.addLine(to: p(end.x + 7, end.y + 4)) }; c.stroke(f, with: .color(far ? foot.2 : foot.1), style: StrokeStyle(lineWidth: b.shank * 0.8, lineCap: .round)) }
        }
        let hop = stance == .quadHop
        if stance != .quadSleep, e != "🐣" {
            let y: CGFloat = hop ? 214 : 228
            if b.upright { leg(p(o.x - w * 0.2, o.y + h * 0.36), p(o.x - w * 0.2 - run * 0.5, y - max(0, run) * 0.5)); leg(p(o.x + w * 0.2, o.y + h * 0.36), p(o.x + w * 0.2 - run * 0.5, y - max(0, -run) * 0.5)) }
            else { leg(on(0.12, 0.7), p(o.x + 9 + run, y), far: true, tucked: e == "🦩" && act != .walk && !up); }
        }
        // Its tail
        let rump = on(0.86, -0.1), tc = tones(b.plume), sweep = Double(wave(2.4, 1.4))
        switch b.tail {
        case .none, .squirrel, .thick: break
        case .short: for i in 0..<4 { let k = Double(i); volume(&c, plume(rump, -52 + k * 19 + sweep, 30 - abs(CGFloat(i) - 1.5) * 3, 15), tc.0, tc.1, tc.2, rim: 3) }
        case .sickle: for i in 0..<6 { let k = Double(i); volume(&c, plume(on(0.76, -0.2), -92 + k * 15 + sweep, 66 - CGFloat(i) * 5, 15, 26), tc.0, tc.1, tc.2, rim: 3) }
        case .long: for i in 0..<4 { let k = Double(i); volume(&c, plume(on(0.8, 0.05), lean + 24 - k * 11 + sweep, 58 - CGFloat(i) * 4, 14), i == 0 || e != "🦜" ? tc.0 : wingC.0, i == 0 || e != "🦜" ? tc.1 : wingC.1, tc.2, rim: 3) }
        case .fan:
            let m = p(o.x + 16, o.y - 2)
            for i in 0..<15 { let a = -205 + Double(i) * 17 + sweep, f = plume(m, a, 76, 25); let u: [UInt32]? = season == .autumn ? [[0xF46A4A, 0xC93420, 0x6E1208], [0xFFA24E, 0xEC7420, 0x8A3A08], [0xFFD86A, 0xF2AE2A, 0x94600A]][i % 3] : nil; if let u { volume(&c, f, Color(hex: u[0]), Color(hex: u[1]), Color(hex: u[2]), rim: 3) } else { volume(&c, f, tc.0, tc.1, tc.2, rim: 3) }; c.drawLayer { l in l.clip(to: f); let q = a * .pi / 180; func ring(_ r: CGFloat, _ t: CGFloat, _ k: UInt32) { l.stroke(oval(m, r * 2, r * 2), with: .color(Color(hex: k)), lineWidth: t) }; _ = q; ring(74, 11, 0xF6EFE2); ring(64, 5, 0x2A1510); ring(58, 3, 0xC98A54) } }
            if season == .christmas { let col: [UInt32] = [0xFF4747, 0xFFD23F, 0x4BD06A, 0x55A8FF, 0xFF7BD0]; for i in 0..<15 { let q = CGFloat(-205 + Double(i) * 17 + sweep) * .pi / 180, z = p(m.x + cos(q) * 62, m.y + sin(q) * 62), k = Color(hex: col[i % 5]), on = 0.5 + 0.5 * sin(t * 2.6 + Double(i) * 2); c.fill(oval(z, 20, 20), with: .radialGradient(Gradient(colors: [k.opacity(0.35 + 0.45 * on), k.opacity(0)]), center: z, startRadius: 1, endRadius: 10)); volume(&c, oval(z, 6.4, 6.4), .white, k, k, rim: 1.2) } }
        case .peacock:
            let m = p(o.x + 6, o.y + 2), folded = asleep
            for row in 0..<3 { let n = folded ? 5 : 15 - row * 2, len: CGFloat = 104 - CGFloat(row) * 23
                for i in 0..<n {
                    let a = folded ? -14 + Double(i) * 9 : -196 + 212 * (Double(i) + 0.5) / Double(n) + sweep * 0.6, f = plume(m, a, folded ? len * 0.92 : len, 21), q = a * .pi / 180, s = len * (folded ? 0.92 : 1) - 13, t = p(m.x + cos(q) * s, m.y + sin(q) * s)
                    volume(&c, f, Color(hex: 0x7ED05A), Color(hex: 0x2E9A4A), Color(hex: 0x0C4A2A), rim: 3)
                    c.fill(oval(t, 15, 15), with: .color(Color(hex: 0xE2C45A))); c.fill(oval(t, 11.4, 11.4), with: .color(Color(hex: 0x35B8B0))); c.fill(oval(p(t.x - cos(q) * 1.4, t.y - sin(q) * 1.4), 7, 7), with: .color(Color(hex: 0x1B2F9A)))
                } }
        case .flame: for i in 0..<6 { let k = Double(i), f = plume(on(0.74, -0.1), -66 + k * 21 + sweep * 2 * (i % 2 == 0 ? 1 : -1), 62 - CGFloat(i % 2) * 14 - CGFloat(i) * 2, 21, i % 2 == 0 ? 14 : -12); c.fill(f, with: .linearGradient(Gradient(colors: [Color(hex: 0xE8380E), Color(hex: 0xFF7A1E), Color(hex: 0xFFD94A)]), startPoint: on(0.74, -0.1), endPoint: p(on(0.74, 0).x + CGFloat(cos((-66 + k * 21) * .pi / 180)) * 58, on(0.74, 0).y + CGFloat(sin((-66 + k * 21) * .pi / 180)) * 58))) }
        }
        // Its wings: folded, or open wide to stretch and hop
        func wing(_ s: P, _ deg: Double, _ len: CGFloat, _ wide: CGFloat, far: Bool = false) {
            let n = up ? 6 : 4
            for i in (0..<n).reversed() { let t = Double(i) / Double(n - 1); volume(&c, plume(s, deg + (up ? t * 46 - 12 : t * 15 - 4) * (deg < -90 ? -1 : 1), len * CGFloat(1 - t * (up ? 0.34 : 0.3)), wide * (up ? 0.5 : 0.62)), far ? wingC.1 : wingC.0, wingC.1, wingC.2, rim: 3) }
            let q = CGFloat(deg) * .pi / 180, root = p(s.x - cos(q) * len * 0.1, s.y - sin(q) * len * 0.1)
            for k in [0.66, 0.42] as [CGFloat] {
                var f = Path(); f.move(to: p(root.x + cos(q - 1.57) * wide * 0.1, root.y + sin(q - 1.57) * wide * 0.1))
                func at(_ x: CGFloat, _ y: CGFloat) -> P { p(root.x + cos(q) * x - sin(q) * y, root.y + sin(q) * x + cos(q) * y) }
                f = Path(); f.move(to: at(0, -wide * 0.2)); f.addQuadCurve(to: at(len * k, -wide * 0.26), control: at(len * k * 0.5, -wide * 0.62))
                for n in 0..<3 { let y0 = -wide * 0.26 + CGFloat(n) * wide * 0.24, y1 = y0 + wide * 0.24, x1 = len * k * (1 - 0.13 * CGFloat(n + 1)); f.addQuadCurve(to: at(x1, y1), control: at(len * k * (1.12 - 0.1 * CGFloat(n)), (y0 + y1) / 2 + 1)) }
                f.addQuadCurve(to: at(0, -wide * 0.2), control: at(-len * 0.06, wide * 0.46)); f.closeSubpath()
                volume(&c, f, wingC.0, wingC.1, wingC.2, rim: 2.6)
            }
        }
        if up && !b.upright { wing(on(-0.1, -0.55), -118 - beat, w * 0.76, h * 0.5, far: true) }
        if up && b.upright { wing(p(o.x - w * 0.38, o.y - h * 0.2), -152 - beat, h * 0.62, w * 0.34); wing(p(o.x + w * 0.38, o.y - h * 0.2), -28 + beat, h * 0.62, w * 0.34) }
        // Its neck and body
        let body = b.upright ? oval(p(o.x, o.y), w, h + breath) .union(oval(p(o.x, o.y + h * 0.12), w * 1.06, h * 0.76)) : oval(p(o.x, o.y), w, h + breath, lean).union(oval(on(-0.32, 0.04), h * 1.02, h * 0.98 + breath))
        let to = p(head.at.x + 2, head.at.y + 10 * build.grow), chest = on(-0.42, -0.06), stem = b.upright ? body : limb([chest, mix(p(chest.x + 6, chest.y), p(to.x + 8, to.y), 0.5), to], bend: 0.06) { t in build.neck + 5 - 5 * t }
        if !b.upright { soft(&c, stem, 6, joint: (p(chest.x, chest.y + 6), mix(chest, to, 0.7))) }
        if e == "🦆" { c.drawLayer { l in l.clip(to: stem); l.fill(stem, with: .color(Color(hex: 0x1F7A3A))); let y = mix(chest, to, 0.4).y; l.fill(Path(CGRect(x: 0, y: y + 3, width: 240, height: 80)), with: .color(Color(hex: 0x7A3E2C))); l.fill(oval(p(to.x + 5, y + 2), 60, 6, 6), with: .color(.white)) } }
        if e == "🦅" { patch(&c, stem, oval(to, 70, 46), 0xFBF8F2, 3) }
        if e == "🦜" { patch(&c, stem, oval(to, 60, 30), 0xD8E04A, 5) }
        if e == "🦤" { patch(&c, stem, oval(to, 60, 30), 0xE6B79A, 5) }
        soft(&c, body, 11)
        if let k = b.breast { patch(&c, body, oval(on(-0.7, 0.05), w * 0.58, h * 1.25), k, 3); }
        if !b.upright { c.drawLayer { l in l.clip(to: body.intersection(oval(p(chest.x + 2, chest.y - 4), build.neck * 2.3, h * 0.8))); l.addFilter(.blur(radius: 3)); l.fill(stem, with: .color(b.breast.map { Color(hex: $0) } ?? coat.base)) } }
        if let k = species?.belly { b.upright ? patch(&c, body, oval(p(o.x, o.y + h * 0.1), w * 0.72, h * 0.9), k, 2) : patch(&c, body, oval(on(-0.44, 0.5), w * 0.74, h * 0.72, lean), k, 5, 0.9) }
        if e == "🦉" { var g = Path(); for j in 0..<4 { for i in 0..<5 { let x = o.x - 20 + CGFloat(i) * 9 + (j % 2 == 0 ? 0 : 4.5), y = o.y - 4 + CGFloat(j) * 9; g.move(to: p(x - 3, y)); g.addQuadCurve(to: p(x + 3, y), control: p(x, y + 5)) } }; c.drawLayer { l in l.clip(to: oval(p(o.x, o.y + h * 0.1), w * 0.66, h * 0.84)); l.stroke(g, with: .color(Color(hex: 0x86603F).opacity(0.75)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round)) } }
        if b.upright {
            cloth(&c, body, Path(CGRect(x: 0, y: o.y - h * 0.5, width: 240, height: h * (e == "🐣" ? 0.6 : 0.74)))); badge(&c, p(o.x, o.y + (e == "🐣" ? -4 : 6)))
            if !up { wing(p(o.x - w * 0.44, o.y - h * 0.2), 104 - beat, h * 0.56, w * 0.3); wing(p(o.x + w * 0.44, o.y - h * 0.2), 76 + beat, h * 0.56, w * 0.3) }
        } else {
            let m = on(-0.02, 0); cloth(&c, body, Path(CGRect(x: m.x - 17, y: 0, width: 34, height: 260)))
            if wear == nil || up || asleep { wing(on(up ? -0.1 : -0.06, up ? -0.5 : -0.12), up ? -52 + beat : lean + 9 + beat * 0.4, up ? w * 0.86 : w * 0.66, up ? h * 0.56 : h * 0.62) } else { wing(on(0.42, -0.14), lean + 10 + beat * 0.4, w * 0.44, h * 0.52); badge(&c, on(-0.02, 0.15)) }
            if stance != .quadSleep { leg(on(-0.06, 0.8), p(o.x - 5 - run, hop ? 214 : 230)) }
        }
        if e == "🐣" {
            // The half of the shell it is not ready to leave
            let y = o.y - 2, rx = w * 0.62, bottom: CGFloat = o.y + h * 0.5 + (asleep ? 0 : 11)
            var q = Path(); q.move(to: p(o.x - rx, y)); let n = 8
            for i in 1...n * 2 { let x = o.x - rx + rx * 2 * CGFloat(i) / CGFloat(n * 2); q.addLine(to: p(x, y + (i % 2 == 1 ? 9 : -1 + CGFloat((i * 3) % 4)))) }
            q.addCurve(to: p(o.x, bottom), control1: p(o.x + rx, y + (bottom - y) * 0.75), control2: p(o.x + rx * 0.55, bottom)); q.addCurve(to: p(o.x - rx, y), control1: p(o.x - rx * 0.55, bottom), control2: p(o.x - rx, y + (bottom - y) * 0.75)); q.closeSubpath()
            volume(&c, q, .white, Color(hex: 0xF4F0E8), Color(hex: 0xA39A8A), rim: 8)
        }
        if e == "🐔", stance == .quadSleep { let easter = season == .spring; egg(&c, p(150, 229), -8, easter ? [0xD8F0FF, 0x8CCBF5, 0x3A78A8] : [0xFFFFFF, 0xF3E4CE, 0xB08E62], bands: easter ? 0xFFF3B0 : nil); egg(&c, p(165, 229), 10, easter ? [0xFFE0EE, 0xF9A0C4, 0xA84A78] : [0xFFFFFF, 0xF3E4CE, 0xB08E62], bands: easter ? 0xFFFFFF : nil) }
    }

    /// Standing up, seen from the front: haunches, round feet, arms and a tail behind.
    private func standing(_ c: inout GraphicsContext, _ b: Species.Build.Bird, _ o: P, _ breath: CGFloat, _ run: CGFloat, _ up: Bool) {
        let e = species?.emoji, w = b.size.width, h = b.size.height, tc = tones(b.plume), sweep = wave(3, 1.5), base = min(236, o.y + h * 0.5 + 4)
        switch b.tail {
        case .squirrel:
            let q = limb([p(o.x + w * 0.1, base - 12), p(o.x + 74, base + 4), p(o.x + 38 + sweep, base - 84), p(o.x + 86 + sweep, base - 100)]) { t in 9 + 13 * sin(.pi * min(1, t * 0.85 + 0.1)) }
            volume(&c, q, tc.0, tc.1, tc.2, rim: 8); c.drawLayer { l in l.clip(to: q); l.addFilter(.blur(radius: 3)); l.fill(limb([p(o.x + 18, base - 8), p(o.x + 82, base + 2), p(o.x + 44 + sweep, base - 78), p(o.x + 94 + sweep, base - 92)]) { _ in 5 }, with: .color(Color(hex: 0xFFD08A).opacity(0.7))) }
        case .thick:
            let q = limb([p(o.x + 6, base - 24), p(o.x + 46, base - 14), p(o.x + 70, base - 2), p(o.x + 112, base - 9 + sweep)]) { t in max(2.6, 19 * (1 - t * 0.88)) }
            volume(&c, q, tc.0, tc.1, tc.2, rim: 6); if e == "🦖" { c.drawLayer { l in l.clip(to: q); for i in 0..<6 { l.fill(oval(p(o.x + 36 + CGFloat(i) * 12, base - 24 + CGFloat(i) * 2.6), 5, 22, 14), with: .color(Color(hex: 0x2E6A16).opacity(0.75))) } } }
        default: break
        }
        let frog = e == "🐸"
        for s in [-1, 1] as [CGFloat] {
            if frog { soft(&c, oval(p(o.x + s * w * 0.56, o.y + 6), 34, 44, Double(s) * 24), 5) }
            else { soft(&c, oval(p(o.x + s * w * 0.36, o.y + h * 0.24), w * 0.44, h * 0.48, Double(s) * -10), 5) }
        }
        var body = oval(p(o.x, o.y), w, h + breath); body = body.union(oval(p(o.x, o.y + h * 0.16), w * 1.08, h * 0.68)); if h > 70 { body = body.union(limb([p(o.x, o.y), p(o.x - 1, o.y - h * 0.3), p(head.at.x, head.at.y + 12)], bend: 0.3) { t in w * 0.36 - 9 * t }) }
        soft(&c, body, 11)
        if let k = species?.belly { patch(&c, body, oval(p(o.x, o.y + h * 0.1), w * 0.66, h * 0.88), k, 2.4) }
        if e == "🦖" { c.drawLayer { l in l.clip(to: oval(p(o.x, o.y + h * 0.1), w * 0.62, h * 0.84)); var g = Path(); for i in 0..<7 { let y = o.y - h * 0.24 + CGFloat(i) * 10; g.move(to: p(o.x - 30, y)); g.addQuadCurve(to: p(o.x + 30, y), control: p(o.x, y + 5)) }; l.stroke(g, with: .color(Color(hex: 0x8FB04A).opacity(0.6)), lineWidth: 1.4) } }
        cloth(&c, body, Path(CGRect(x: 0, y: 0, width: 240, height: o.y + h * (frog ? 0.3 : 0.2)))); badge(&c, p(o.x, o.y - (frog ? -6 : 4)))
        if e == "🦘" { var q = Path(); q.move(to: p(o.x - 17, o.y + h * 0.2)); q.addQuadCurve(to: p(o.x + 17, o.y + h * 0.2), control: p(o.x, o.y + h * 0.27)); q.addQuadCurve(to: p(o.x - 17, o.y + h * 0.2), control: p(o.x, o.y + h * 0.62)); q.closeSubpath(); volume(&c, q, Color(hex: 0xF0D3A6), Color(hex: 0xDAB27C), Color(hex: 0x7E5A2C), rim: 2.6); var k = Path(); k.move(to: p(o.x - 16, o.y + h * 0.205)); k.addQuadCurve(to: p(o.x + 16, o.y + h * 0.205), control: p(o.x, o.y + h * 0.27)); c.stroke(k, with: .color(Color(hex: 0x6B4A22)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round)) }
        // Its feet, flat on the floor
        let long = e == "🦘"
        for s in [-1, 1] as [CGFloat] {
            let k = p(o.x + s * (frog ? w * 0.56 : w * 0.3) - (act == .walk ? s * run * 0.4 : 0), base - 7 - (act == .walk ? max(0, s * run) * 0.6 : 0) + (stance == .quadHop ? 4 : 0)), z = oval(k, frog ? 34 : long ? 27 : 31, long ? 19 : 14, Double(s) * (frog ? 6 : 4))
            volume(&c, z, feet.light, feet.base, feet.dark, rim: 3); var t = Path(); for i in -1...1 { t.move(to: p(k.x + CGFloat(i) * 6.4, k.y + 1.5)); t.addLine(to: p(k.x + CGFloat(i) * 7, k.y + 5.5)) }; c.stroke(t, with: .color(feet.dark.opacity(0.8)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
        for s in [-1, 1] as [CGFloat] {
            let tiny = e == "🦖", a = p(o.x + s * w * (frog ? 0.4 : 0.38), o.y - h * (frog ? 0.14 : 0.2)), z: P, m: P
            if frog && !up { m = p(o.x + s * w * 0.42, o.y + 10); z = p(o.x + s * w * 0.26, base - 8) }
            else if up { m = p(a.x + s * 13, a.y - 8); z = p(a.x + s * (tiny ? 16 : 23), a.y - (tiny ? 13 : 27) + wave(3, 7) * s) }
            else { m = p(a.x + s * (tiny ? 3 : 7), a.y + (tiny ? 9 : 17)); z = p(o.x + s * w * (tiny ? 0.3 : mouthful ? 0.14 : 0.2), a.y + (tiny ? 13 : mouthful ? 8 : 22)) }
            soft(&c, limb([a, m, z], bend: 0.4) { t in (tiny ? 6 : 8) - 2 * t }, 3.4); volume(&c, oval(z, tiny ? 11 : 13, tiny ? 10 : 11), feet.light, feet.base, feet.dark, rim: 2.4)
        }
    }

    private func standHead(_ c: inout GraphicsContext) {
        switch species?.emoji {
        case "🐿️":
            round(&c, 19, -26, 15, 0xF6D8B0); let h = ball(27, 33, -28, 30); soft(&c, h, 8)
            for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 13, -10), 25, 7, Double(s) * 18), 0xFFF3DC, 1); patch(&c, h, oval(p(s * 16, -17), 22, 5, Double(s) * 24), 0x5A2E0C, 1); patch(&c, h, oval(p(s * 21, 13), 26, 22), 0xFFF3DC, 2.4); patch(&c, h, oval(p(s * 21, 2), 26, 6, Double(s) * -8), 0x7A4214, 1.2, 0.8) }
            patch(&c, h, oval(p(0, -20), 5, 26), 0x5A2E0C, 1.2, 0.85); patch(&c, h, oval(p(0, 19), 30, 22), 0xFFF8EA, 2)
            treat(&c); nose(&c, 11, 5.4, [0xE09A86, 0xB0604E, 0x5A2418]); if !mouthful || asleep { grin(&c, 19, 6) }; gaze(&c, 14, -2, 12, 14.5); blush(&c, 23, 11, 0.55)
        case "🦘":
            ears(&c, p(13, -22), p(24, -58), 10, 0xF3CDB4); let h = face(25, 17, 15, -29, 36); soft(&c, h, 8); patch(&c, h, oval(p(0, 26), 34, 30), 0xF9E9CE, 3); treat(&c)
            nose(&c, 20, 7); if !mouthful || asleep { grin(&c, 28, 6) }; gaze(&c, 14.5, -4, 11.5, 15, lash: true); blush(&c, 19, 9, 0.5)
        case "🦖":
            let h = face(27, 28, 28, -31, 33); soft(&c, h, 9)
            for i in -1...1 { patch(&c, h, oval(p(CGFloat(i) * 12, -29), 5, 17, Double(i) * -14), 0x2E6A16, 0.8, 0.8) }
            treat(&c); let m = oval(p(0, 15), 57, 33); volume(&c, m, Color(hex: 0xA8E070), Color(hex: 0x74BE42), Color(hex: 0x204A0C), rim: 6)
            for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 7, 5), 4.4, 5.6, Double(s) * 20), with: .color(Color(hex: 0x1E460C))) }
            // A big smile, with little round teeth
            for x in [-13.0, 13.0] { var t = Path(); let y = 21.5 - abs(x) * 0.2; t.move(to: p(x - 3, y)); t.addQuadCurve(to: p(x + 3, y), control: p(x, y + 11)); t.closeSubpath(); volume(&c, t, .white, Color(hex: 0xFBF6E6), Color(hex: 0xA8A080), rim: 1) }
            var g = Path(); g.move(to: p(-21, 16)); g.addQuadCurve(to: p(21, 16), control: p(0, 26)); c.stroke(g, with: .color(Color(hex: 0x1E460C)), style: StrokeStyle(lineWidth: 2, lineCap: .round)); gaze(&c, 16, -10, 12, 14.5, 0xB0761E); blush(&c, 28, 7, 0.45)
        default:
            // The frog: two big eyes on top of a wide smile
            for s in [-1, 1] as [CGFloat] { soft(&c, oval(p(s * 17, -20), 27, 27), 6) }
            var h = Path(); h.addEllipse(in: CGRect(x: -38, y: -22, width: 76, height: 50)); soft(&c, h, 9); for s in [-1, 1] as [CGFloat] { c.drawLayer { l in l.addFilter(.blur(radius: 2)); l.fill(oval(p(s * 17, -14), 18, 14), with: .color(coat.base)) } }
            patch(&c, h, oval(p(0, 27), 74, 30), 0xDDF29A, 5, 0.9)
            for s in [-1, 1] as [CGFloat] { if !asleep { volume(&c, oval(p(s * 17, -21), 20, 21), .white, Color(hex: 0xF6F7E8), Color(hex: 0x8AA05A), rim: 2) }; c.fill(oval(p(s * 4, -1), 2.6, 3.2), with: .color(Color(hex: 0x1C5A1C))) }
            gaze(&c, 16.4, -21, 13.5, 15.5, 0x7E5A14); treat(&c)
            var g = Path(); g.move(to: p(-24, 5)); g.addQuadCurve(to: p(24, 5), control: p(0, 22)); c.stroke(g, with: .color(Color(hex: 0x1C5A1C)), style: StrokeStyle(lineWidth: 2.3, lineCap: .round)); blush(&c, 32, 6, 0.65)
        }
    }

    /// A beak seen from the front.
    private func beak(_ c: inout GraphicsContext, _ y: CGFloat, _ w: CGFloat, _ len: CGFloat, _ k: [UInt32], flat: Bool = false, hook: Bool = false) {
        let t = tones(k); var b = Path()
        if flat { b.move(to: p(-w * 0.34, y - len * 0.4)); b.addQuadCurve(to: p(w * 0.34, y - len * 0.4), control: p(0, y - len * 0.75)); b.addCurve(to: p(0, y + len * 0.6), control1: p(w * 0.72, y + len * 0.36), control2: p(w * 0.36, y + len * 0.6)); b.addCurve(to: p(-w * 0.34, y - len * 0.4), control1: p(-w * 0.36, y + len * 0.6), control2: p(-w * 0.72, y + len * 0.36)) }
        else if hook { b.move(to: p(-w / 2, y - len * 0.22)); b.addCurve(to: p(w / 2, y - len * 0.22), control1: p(-w * 0.36, y - len * 0.62), control2: p(w * 0.36, y - len * 0.62)); b.addCurve(to: p(0, y + len * 0.62), control1: p(w * 0.54, y + len * 0.16), control2: p(w * 0.16, y + len * 0.3)); b.addCurve(to: p(-w / 2, y - len * 0.22), control1: p(-w * 0.16, y + len * 0.3), control2: p(-w * 0.54, y + len * 0.16)) }
        else { b.move(to: p(-w / 2, y)); b.addQuadCurve(to: p(w / 2, y), control: p(0, y - len * 0.95)); b.addQuadCurve(to: p(0, y + len * 0.56), control: p(w * 0.3, y + len * 0.4)); b.addQuadCurve(to: p(-w / 2, y), control: p(-w * 0.3, y + len * 0.4)) }
        b.closeSubpath(); volume(&c, b, t.0, t.1, t.2, rim: 2.6)
        var m = Path(); if flat { m.move(to: p(-w * 0.4, y + len * 0.16)); m.addQuadCurve(to: p(w * 0.4, y + len * 0.16), control: p(0, y + len * 0.5)); for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * w * 0.12, y - len * 0.2), 2.2, 3.4), with: .color(t.2.opacity(0.75))) } } else if !hook { m.move(to: p(-w * 0.46, y)); m.addQuadCurve(to: p(w * 0.46, y), control: p(0, y + len * 0.3)) } else { for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * w * 0.2, y - len * 0.22), 2.4, 2.8), with: .color(t.2.opacity(0.7))) } }
        c.stroke(m, with: .color(t.2.opacity(0.75)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
    }

    private func beakHead(_ c: inout GraphicsContext) {
        let gold: [UInt32] = [0xFFC95A, 0xF09A1E, 0x94540A], red = (Color(hex: 0xF4685E), Color(hex: 0xD93632), Color(hex: 0x7A1010)), h = ball(27, 30, -28, 27)
        func comb(_ n: Int, _ big: CGFloat) { var k = oval(p(0, -26), 20 * big, 12); for i in 0..<n { let t = CGFloat(i) - CGFloat(n - 1) / 2; k = k.union(oval(p(t * 7.6 * big, -31 * (0.94 + big * 0.06) + abs(t) * 2.6), 9 * big, 17 * big, Double(t) * 14)) }; volume(&c, k, red.0, red.1, red.2, rim: 3) }
        func wattle() { for s in [-1, 1] as [CGFloat] { volume(&c, oval(p(s * 5, 25), 8.4, 16, Double(s) * -8), red.0, red.1, red.2, rim: 2.4) } }
        switch species?.emoji {
        case "🐓", "🐔":
            let hen = species?.emoji == "🐔"; comb(hen ? 3 : 4, hen ? 0.9 : 1.25); soft(&c, h, 8)
            for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 19, 7), hen ? 16 : 19, hen ? 17 : 20), 0xEE746A, 2, hen ? 0.75 : 0.95) }
            wattle(); treat(&c); beak(&c, 9, 15, 17, gold); gaze(&c, 13.5, -3, 10.5, 13)
        case "🦃":
            volume(&c, h, Color(hex: 0xA9BCE4), Color(hex: 0x7F93C8), Color(hex: 0x3A4676), rim: 8)
            for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 22, 14), 22, 26), 0xE08A96, 3, 0.9) }
            volume(&c, limb([p(3, 24), p(0, 34), p(2, 46)]) { t in 7 - 3 * t }, red.0, red.1, red.2, rim: 3); treat(&c); beak(&c, 8, 15, 16, gold)
            volume(&c, limb([p(0, -4), p(-7, 6), p(-9, 20)]) { t in 3 + 1.6 * t }, red.0, red.1, red.2, rim: 2); gaze(&c, 13.5, -4, 10.5, 13); blush(&c, 21, 8, 0.4)
        case "🦆", "🪿":
            let duck = species?.emoji == "🦆"
            if duck { volume(&c, h, Color(hex: 0x4FB45E), Color(hex: 0x1F7A3A), Color(hex: 0x0A3A18), rim: 9); c.drawLayer { l in l.clip(to: h); l.addFilter(.blur(radius: 5)); l.fill(oval(p(-9, -17), 22, 12, -24), with: .color(Color(hex: 0xA6F0A0).opacity(0.65))) } } else { soft(&c, h, 8) }
            treat(&c); beak(&c, 11, 31, 20, duck ? [0xFFE08A, 0xE6B23C, 0x8A6210] : [0xFFB65A, 0xF08A1E, 0x94480A], flat: true); gaze(&c, 14, -5, 11, 13.5); blush(&c, 22, 7, duck ? 0.35 : 0.5)
        case "🐧":
            soft(&c, h, 8); for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 27, 6), 15, 27, Double(s) * -12), 0xF7A428, 2); patch(&c, h, oval(p(s * 11.5, 6), 25, 34), 0xFFFFFF, 1) }
            patch(&c, h, oval(p(0, 20), 36, 24), 0xFFFFFF, 1); treat(&c); beak(&c, 10, 16, 16, [0xFFB66A, 0xEE8430, 0x8E3E0A]); gaze(&c, 12.5, -2, 10.5, 13.5); blush(&c, 20, 9, 0.5)
        case "🦉":
            ears(&c, p(17, -20), p(30, -40), 9, 0x6B4A2C); soft(&c, h, 8)
            for s in [-1, 1] as [CGFloat] { let d = oval(p(s * 12.5, 0), 28, 31); volume(&c, d, Color(hex: 0xF7EAD4), Color(hex: 0xE2CBA6), Color(hex: 0x86603F), rim: 3); if !asleep { c.fill(oval(p(s * 12.5, -1), 21, 21), with: .color(Color(hex: 0x5A3A1C))); volume(&c, oval(p(s * 12.5, -1), 19, 19), Color(hex: 0xFFD65A), Color(hex: 0xF7B21E), Color(hex: 0xB06A00), rim: 3) } }
            treat(&c); beak(&c, 12, 9, 17, [0xE6D0A0, 0xBE9A5A, 0x5E4418], hook: true); gaze(&c, 12.5, -1, 12, 13, 0x3A2412)
        case "🐣", "🐥":
            soft(&c, h, 8); for x in [-4.0, 4.0, 0.0] { volume(&c, plume(p(x * 0.5, -25), -90 + x * 9, 13, 6), coat.light, coat.base, coat.dark, rim: 1.6) }
            treat(&c); beak(&c, 7, 13, 13, [0xFFB65A, 0xF08A1E, 0x94480A]); gaze(&c, 13, -2, 11, 14); blush(&c, 21, 8, 0.75)
        case "🦜":
            soft(&c, h, 8); patch(&c, h, oval(p(0, 6), 62, 40), 0xF4E43E, 4); patch(&c, h, oval(p(0, -24), 34, 17), 0xE8452A, 3); treat(&c); beak(&c, 9, 21, 27, [0x7E8088, 0x46484F, 0x17181C], hook: true); gaze(&c, 15.5, -5, 11.5, 14); blush(&c, 23, 7, 0.5)
        case "🦩": soft(&c, h, 8); treat(&c); beak(&c, 11, 21, 27, [0xFFE8E4, 0xF6C6C0, 0xA2605E], hook: true)
            c.drawLayer { l in l.clip(to: oval(p(0, 27), 20, 21)); beak(&l, 11, 21, 27, [0x6A6266, 0x2F2A2D, 0x100D0F], hook: true) }; gaze(&c, 14, -5, 11, 14, lash: true); blush(&c, 22, 6, 0.6)
        case "🦚":
            for i in 0..<5 { let a = -90 + Double(i - 2) * 17, q = CGFloat(a) * .pi / 180, t = p(cos(q) * 47, sin(q) * 47); var l = Path(); l.move(to: p(cos(q) * 20, sin(q) * 20)); l.addLine(to: t); c.stroke(l, with: .color(Color(hex: 0x1F56C4)), lineWidth: 1.8); volume(&c, oval(t, 8, 9), Color(hex: 0x7ED6E0), Color(hex: 0x2A9AB0), Color(hex: 0x0A3E58), rim: 2) }
            soft(&c, h, 8); for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 13.5, -3), 22, 24), 0xF4FAFF, 1.2) }; treat(&c); beak(&c, 9, 13, 15, [0xE4DCCB, 0xB4A88E, 0x5E543E]); gaze(&c, 13.5, -3, 11, 14, lash: true); blush(&c, 21, 9, 0.5)
        case "🦢": soft(&c, h, 8); let m = oval(p(0, 5), 27, 17).union(oval(p(-10, 1), 13, 7, 30)).union(oval(p(10, 1), 13, 7, -30)); patch(&c, h, m, 0x2A2A2E, 0.7); treat(&c); beak(&c, 13, 23, 23, [0xFFA45A, 0xEE6E22, 0x8E360A], flat: true); volume(&c, oval(p(0, 4), 9, 8), Color(hex: 0x5A5A60), Color(hex: 0x2A2A2E), Color(hex: 0x0C0C0E), rim: 1.8); gaze(&c, 14, -7, 11, 13.5, lash: true); blush(&c, 23, 6, 0.55)
        case "🦅":
            volume(&c, h, .white, Color(hex: 0xF2EFE8), Color(hex: 0x98928A), rim: 8); for (x, a) in [(-8.0, -112.0), (8.0, -68.0), (0.0, -90.0)] { volume(&c, plume(p(x, -22), a, 15, 9), .white, Color(hex: 0xEAE6DE), Color(hex: 0x98928A), rim: 2) }
            treat(&c); beak(&c, 10, 21, 27, [0xFFDC6A, 0xF5B120, 0x946208], hook: true); gaze(&c, 14.5, -4, 11.5, 13.5, 0xC98A1E)
            if !asleep { var a = Path(); for s in [-1, 1] as [CGFloat] { a.move(to: p(s * 7, -10)); a.addLine(to: p(s * 21, -13)) }; c.stroke(a, with: .color(Color(hex: 0xBDB6A8)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round)) }; blush(&c, 23, 7, 0.45)
        case "🐦": soft(&c, h, 8); for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 13, -1), 25, 27), 0xE6F4F6, 2) }; treat(&c); beak(&c, 8, 14, 15, [0xC2CBD0, 0x8E999F, 0x47525A]); gaze(&c, 13, -2, 11.5, 14.5); blush(&c, 21, 9, 0.6)
        case "🐦‍⬛": soft(&c, h, 8); treat(&c); beak(&c, 8, 14, 16, gold); if !asleep { for s in [-1, 1] as [CGFloat] { c.stroke(oval(p(s * 13, -3), 12.6, 15), with: .color(Color(hex: 0xF5B83A)), lineWidth: 2) } } else { lids(&c, 13, -3) }; gaze(&c, 13, -3, 11, 13.5); blush(&c, 21, 8, 0.45)
        case "🕊️": soft(&c, h, 8); treat(&c); beak(&c, 8, 12, 14, [0xF6C0B4, 0xDC8C80, 0x7E3E38]); gaze(&c, 13, -3, 11, 14, lash: true); blush(&c, 21, 8, 0.65)
        case "🦤": soft(&c, h, 8); patch(&c, h, oval(p(0, 6), 46, 44), 0xF0C8AE, 4); treat(&c); beak(&c, 16, 25, 37, [0xDCD68A, 0xA8A048, 0x55500E], hook: true); gaze(&c, 15, -7, 11.5, 14); blush(&c, 22, 8, 0.6)
        default:
            // The phoenix, with its crest of flames
            for (x, a, l) in [(-10.0, -122.0, 24.0), (10.0, -58.0, 24.0), (-5.0, -104.0, 32.0), (5.0, -76.0, 32.0), (0.0, -90.0, 38.0)] { let f = plume(p(x, -18), a + Double(wave(4, 3, a)), l, 13); c.fill(f, with: .linearGradient(Gradient(colors: [Color(hex: 0xE8380E), Color(hex: 0xFF8A1E), Color(hex: 0xFFE05A)]), startPoint: p(x, -18), endPoint: p(x * 2, -18 - l))) }
            soft(&c, h, 8); for s in [-1, 1] as [CGFloat] { patch(&c, h, oval(p(s * 13, 0), 25, 27), 0xFFB23A, 4, 0.85) }; treat(&c); beak(&c, 9, 15, 19, [0xFFE27A, 0xF7B21E, 0x9A5E00], hook: true); gaze(&c, 13.5, -3, 11.5, 14, 0xC9480E); blush(&c, 22, 9, 0.5)
        }
    }

    private func apeHead(_ c: inout GraphicsContext, red: Bool) {
        let skin = red ? (Color(hex: 0xF3C4AA), Color(hex: 0xD79A7C), Color(hex: 0x7A4028)) : (Color(hex: 0x8E8C90), Color(hex: 0x5E5C61), Color(hex: 0x1C1B1E))
        for s in [-1, 1] as [CGFloat] { volume(&c, oval(p(s * 31, 0), 13, 17), skin.0, skin.1, skin.2, rim: 3) }
        var h = ball(27, 33, -38, 32); if red { for (x, a) in [(-9.0, -108.0), (9.0, -72.0), (-4.0, -98.0), (4.0, -82.0)] { h = h.union(plume(p(x, -25), a, 20, 11)) }; for s in [-1, 1] as [CGFloat] { for i in 0..<3 { h = h.union(plume(p(s * 24, 4 + CGFloat(i) * 7), s > 0 ? 40 + Double(i) * 18 : 140 - Double(i) * 18, 19, 12)) } } }
        soft(&c, h, 9)
        let f = oval(p(-11.5, -4), 29, 28).union(oval(p(11.5, -4), 29, 28)).union(oval(p(0, 13), 45, 33)); volume(&c, f, skin.0, skin.1, skin.2, rim: 5)
        if !red { var a = Path(); a.move(to: p(-22, -13)); a.addQuadCurve(to: p(22, -13), control: p(0, -19)); c.stroke(a, with: .color(Color(hex: 0x3A393D)), style: StrokeStyle(lineWidth: 4, lineCap: .round)) }
        for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 4.6, 8), 5.4, 4.4, Double(s) * 20), with: .color(skin.2)) }
        treat(&c); if mouthful && !asleep { smile(&c, 19, 9, red ? 0x6E3018 : 0x111113) } else { smile(&c, 18, 11, red ? 0x6E3018 : 0x111113) }
        gaze(&c, 12.5, -3, 11, 13.5); if !red, !asleep { for s in [-1, 1] as [CGFloat] { c.stroke(oval(p(s * 12.5, -3), 11.6, 14), with: .color(.white.opacity(0.3)), lineWidth: 1) } }; blush(&c, 21, 10, red ? 0.55 : 0.4)
    }

    private func smoothHead(_ c: inout GraphicsContext) {
        let lizard = species?.emoji == "🦎", h = lizard ? ball(27, 35, -26, 28) : ball(27, 32, -28, 29)
        soft(&c, h, 9)
        if lizard { for (x, a) in [(-11.0, 12.0), (0.0, 0.0), (11.0, -12.0)] { patch(&c, h, oval(p(x, -21), 4.4, 17, a), 0x146A34, 0.8, 0.85) }; patch(&c, h, oval(p(0, 26), 58, 22), 0xE6F59A, 4, 0.9) }
        else if species?.emoji == "🦕" { for (x, y) in [(-9.0, -21.0), (0.0, -24.0), (9.0, -21.0)] { patch(&c, h, oval(p(x, y), 7, 5.4), 0x23627A, 0.8, 0.6) }; patch(&c, h, oval(p(0, 24), 48, 26), 0xD8F0F2, 4, 0.8) }
        else { patch(&c, h, oval(p(0, 25), 48, 22), 0xF0EDB6, 4, 0.9) }
        treat(&c); for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 4.4, 7), 2.8, 3.4), with: .color(coat.dark)) }
        var g = Path(); let w: CGFloat = lizard ? 20 : 13; g.move(to: p(-w, 12)); g.addQuadCurve(to: p(w, 12), control: p(0, 12 + w * 0.7)); c.stroke(g, with: .color(coat.dark), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        gaze(&c, lizard ? 18 : 15, lizard ? -7 : -4, 12.5, 15.5, lizard ? 0xC4681A : 0x6B3A1E); blush(&c, 25, 9, 0.6)
    }

    private func dragonHead(_ c: inout GraphicsContext, gold: Bool) {
        let mane = (Color(hex: build.hair[0]), Color(hex: build.hair[1]), Color(hex: build.hair[2])), horn = (Color(hex: 0xFFF0C0), Color(hex: 0xE2BE68), Color(hex: 0x7E5A18))
        // The mane, all round its cheeks
        for s in [-1, 1] as [CGFloat] { for i in 0..<5 { let a = -38 + Double(i) * 24; volume(&c, plume(p(s * 18, -4 + CGFloat(i) * 4), s > 0 ? a : 180 - a, gold ? 30 : 25, 15), mane.0, mane.1, mane.2, rim: 2.8) } }
        for s in [-1, 1] as [CGFloat] { volume(&c, limb([p(s * 11, -23), p(s * 15, -42), p(s * 29, -56)], bend: -0.2) { t in 5 - 3.2 * t }, horn.0, horn.1, horn.2, rim: 2.2); volume(&c, limb([p(s * 17, -42), p(s * 25, -43), p(s * 33, -39)], bend: 0) { t in 3 - 1.6 * t }, horn.0, horn.1, horn.2, rim: 1.5) }
        let h = ball(27, 31, -29, 28); soft(&c, h, 8)
        for (x, y) in [(-6.0, -22.0), (0.0, -18.0), (6.0, -22.0), (0.0, -25.0)] { c.fill(oval(p(x, y), 5, 4), with: .color(mane.1.opacity(0.75))) }
        treat(&c)
        volume(&c, oval(p(-9, 13), 26, 21).union(oval(p(9, 13), 26, 21)), coat.light, coat.base, coat.dark, rim: 4.4)
        for s in [-1, 1] as [CGFloat] { volume(&c, oval(p(s * 7.4, 8), 8, 7), Color(hex: 0xFFC8A8), Color(hex: 0xE8946E), Color(hex: 0x7E3A1C), rim: 1.8); c.fill(oval(p(s * 7.2, 8.6), 3.4, 3.4), with: .color(Color(hex: 0x5A2410))) }
        for s in [-1, 1] as [CGFloat] { let v = wave(3, 1.4); var w = Path(); w.move(to: p(s * 17, 13)); w.addCurve(to: p(s * 45, 27 + v), control1: p(s * 30, 8), control2: p(s * 33, 34)); c.stroke(w, with: .color(mane.2), style: StrokeStyle(lineWidth: 4, lineCap: .round)); c.stroke(w, with: .color(mane.0), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            volume(&c, plume(p(s * 7, -13), s > 0 ? -22 : 202, 20, 7), mane.0, mane.1, mane.2, rim: 1.6) }
        smile(&c, 17, 11, 0x1A4408); gaze(&c, 14.5, -3, 12, 14.5, gold ? 0xB0601E : 0x9A4A1E); blush(&c, 23, 6, 0.5)
    }

    private func crocHead(_ c: inout GraphicsContext) {
        for s in [-1, 1] as [CGFloat] { soft(&c, oval(p(s * 15, -21), 23, 22), 5) }
        let h = face(27, 23, 23, -24, 38); soft(&c, h, 9); treat(&c)
        volume(&c, oval(p(0, 20), 53, 34), Color(hex: 0xA6D8B4), Color(hex: 0x74B08A), Color(hex: 0x1E4632), rim: 6)
        for s in [-1, 1] as [CGFloat] { volume(&c, oval(p(s * 7.5, 8), 10, 8), coat.light, coat.base, coat.dark, rim: 2); c.fill(oval(p(s * 7.5, 8), 4, 3.6), with: .color(coat.dark)) }
        for x in [-15.0, 15.0] { var t = Path(); let y = 27 - abs(x) * 0.2; t.move(to: p(x - 3, y)); t.addQuadCurve(to: p(x + 3, y), control: p(x, y + 10)); t.closeSubpath(); volume(&c, t, .white, Color(hex: 0xFBF6E6), Color(hex: 0xA8A080), rim: 1) }
        var g = Path(); g.move(to: p(-23, 20)); g.addQuadCurve(to: p(23, 20), control: p(0, 31)); c.stroke(g, with: .color(coat.dark), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        gaze(&c, 15, -20, 12, 14.5, 0xB08A1E); blush(&c, 26, 12, 0.55)
    }

    /// The boar: a wedge of dark fur, a big round snout and two little tusks.
    private func boarHead(_ c: inout GraphicsContext) {
        ears(&c, p(19, -20), p(31, -42), 9, 0xB08D78)
        for i in -3...3 { let x = CGFloat(i) * 5; var h = Path(); h.move(to: p(x - 5, -22)); h.addQuadCurve(to: p(x * 1.25, -41 + abs(x) * 0.5), control: p(x - 3, -34)); h.addQuadCurve(to: p(x + 5, -22), control: p(x + 4, -33)); h.closeSubpath(); volume(&c, h, Color(hex: build.hair[0]), Color(hex: build.hair[1]), Color(hex: build.hair[2]), rim: 1.8) }
        var h = Path(); h.move(to: p(0, -30)); h.addCurve(to: p(33, 4), control1: p(20, -30), control2: p(32, -16)); h.addQuadCurve(to: p(27, 15), control: p(33, 13)); h.addQuadCurve(to: p(20, 24), control: p(27, 22)); h.addQuadCurve(to: p(0, 34), control: p(14, 34))
        h.addQuadCurve(to: p(-20, 24), control: p(-14, 34)); h.addQuadCurve(to: p(-27, 15), control: p(-27, 22)); h.addQuadCurve(to: p(-33, 4), control: p(-33, 13)); h.addCurve(to: p(0, -30), control1: p(-32, -16), control2: p(-20, -30)); h.closeSubpath()
        soft(&c, h, 9)
        c.drawLayer { l in l.clip(to: h); l.addFilter(.blur(radius: 3)); l.fill(oval(p(0, 20), 46, 30), with: .color(Color(hex: 0xB99A84).opacity(0.75))) }
        treat(&c)
        for s in [-1, 1] as [CGFloat] {
            var k = Path(); k.move(to: p(s * 10, 25)); k.addQuadCurve(to: p(s * 22, 11), control: p(s * 21, 24)); k.addQuadCurve(to: p(s * 16, 28), control: p(s * 25, 24)); k.closeSubpath()
            volume(&c, k, .white, Color(hex: 0xF3EBDC), Color(hex: 0x9A8C74), rim: 1.8)
        }
        volume(&c, oval(p(0, 18), 29, 21), Color(hex: 0xC9A08C), Color(hex: 0x9C705E), Color(hex: 0x4A2C20), rim: 3.4)
        for s in [-1, 1] as [CGFloat] { c.fill(oval(p(s * 6, 18), 5.2, 8, Double(s) * 8), with: .color(Color(hex: 0x3A2018))) }
        if !mouthful || asleep { smile(&c, 29.5, 6, 0x2A160E) }
        gaze(&c, 16, -5, 11, 13.5); blush(&c, 25, 9, 0.35)
    }

    // MARK: The pig

    private func pig(_ c: inout GraphicsContext) {
        let breath = wave(asleep ? 1.4 : 2.2, 1.2), run = act == .walk ? wave(10, 6.5) : 0, wag = wave(act == .prop ? 12 : 4, act == .prop ? 4 : 1.6)
        // A short leg on its little trotter
        func leg(_ a: P, _ b: P, _ w: CGFloat, far: Bool = false, _ deg: Double = 0) {
            var h = Path(); h.move(to: p(-6, -6)); h.addLine(to: p(6, -6)); h.addLine(to: p(8, 5)); h.addQuadCurve(to: p(-9, 5), control: p(-1, 7)); h.closeSubpath()
            volume(&c, h.applying(CGAffineTransform(translationX: b.x, y: b.y).rotated(by: deg * .pi / 180)), far ? feet.base : feet.light, far ? feet.dark : feet.base, feet.dark, rim: 2.4)
            if !far { let d = deg * .pi / 180; var cleft = Path(); cleft.move(to: p(b.x - 1.5, b.y - 1)); cleft.addLine(to: p(b.x - 1.5 - sin(d) * 6, b.y - 1 + cos(d) * 6)); c.stroke(cleft, with: .color(feet.dark), lineWidth: 1.2) }
            let l = limb([a, mix(a, b, 0.5), p(b.x, b.y - 6)], bend: 0) { t in w - (w - 7) * min(1, t * 1.2) }
            if far { volume(&c, l, coat.far, coat.far, coat.dark, rim: 3) } else { soft(&c, l, 4.5, joint: (a, mix(a, b, 0.6))) }
        }
        // One loop and a flick: the corkscrew
        func tail(_ o: P, _ deg: Double) {
            c.drawLayer { l in
                l.translateBy(x: o.x, y: o.y); l.rotate(by: .degrees(deg + Double(wag) * 3))
                var t = Path(); t.move(to: p(-4, 2)); t.addCurve(to: p(13, -9), control1: p(4, 6), control2: p(15, 2)); t.addCurve(to: p(6, -8), control1: p(11, -17), control2: p(3, -15)); t.addCurve(to: p(23, -8 + wag * 0.6), control1: p(8, -1), control2: p(18, 0))
                l.stroke(t, with: .color(coat.dark), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)); l.stroke(t, with: .color(coat.base), style: StrokeStyle(lineWidth: 4.4, lineCap: .round, lineJoin: .round))
                l.stroke(t.offsetBy(dx: -0.3, dy: -0.9), with: .color(coat.light.opacity(0.9)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            }
        }
        func dress(_ b: Path, _ x: CGFloat, _ w: CGFloat, _ blush: P) {
            soft(&c, b, 13)
            c.drawLayer { l in l.clip(to: b); l.addFilter(.blur(radius: 7)); l.fill(oval(blush, 44, 26), with: .color(Color(hex: 0xF08F86).opacity(0.28))) }
            cloth(&c, b, Path(CGRect(x: x, y: 0, width: w, height: 260)))
        }
        switch stance {
        case .pigStretch:
            tail(p(178, 174), -30)
            leg(p(148, 202), p(146, 230), 14, far: true); leg(p(90, 212), p(62, 230), 12, far: true)
            dress(limb([p(84, 206), p(118, 196), p(154, 186)]) { t in 25 + 5 * t }, 96, 34, p(160, 200))
            leg(p(160, 204), p(164, 230), 15.5); leg(p(86, 214), p(46, 230), 13)
        case .pigHop:
            tail(p(180, 146), -24)
            leg(p(148, 176), p(154, 202), 14, far: true, 24); leg(p(92, 172), p(72, 192), 12, far: true, 40)
            dress(limb([p(90, 162), p(120, 152), p(152, 162)]) { t in 29 + 2 * t }, 98, 36, p(158, 172))
            leg(p(160, 178), p(178, 200), 15.5, 34); leg(p(88, 176), p(54, 182), 13, 62)
        case .pigSleep:
            tail(p(184, 204), 10)
            var b = Path(); b.move(to: p(60, 214)); b.addCurve(to: p(126, 164 - breath), control1: p(62, 180), control2: p(92, 164 - breath)); b.addCurve(to: p(188, 208), control1: p(166, 164 - breath), control2: p(188, 182))
            b.addCurve(to: p(124, 236), control1: p(188, 231), control2: p(158, 236)); b.addCurve(to: p(60, 214), control1: p(84, 236), control2: p(56, 230)); b.closeSubpath()
            dress(b, 96, 38, p(158, 214)); leg(p(154, 216), p(130, 230), 13.5, 10)
        default:
            let d: CGFloat = stance == .pigNod ? 4 : 0
            tail(p(180, 176 + d), -10)
            leg(p(148, 202 + d), p(144 - run, 230), 13.5, far: true); leg(p(104, 204 + d), p(107 + run, 230), 12, far: true)
            // Round all over: an arched back, full hams and a belly close to the ground
            var b = Path(); b.move(to: p(60, 186 + d))
            b.addCurve(to: p(114, 152 + d - breath), control1: p(60, 166 + d), control2: p(82, 153 + d - breath)); b.addCurve(to: p(184, 186 + d), control1: p(154, 150 + d - breath), control2: p(184, 160 + d))
            b.addCurve(to: p(120, 219 + d * 0.6 + breath * 0.5), control1: p(184, 208 + d), control2: p(158, 219 + d * 0.6)); b.addCurve(to: p(60, 186 + d), control1: p(82, 219 + d * 0.6), control2: p(60, 206 + d)); b.closeSubpath()
            dress(b, 100, 37, p(160, 196 + d)); badge(&c, p(118, 184 + d))
            leg(p(162, 204 + d), p(164 + run, 230), 15); leg(p(86, 204 + d), p(83 - run, 230), 13)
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
        "🐷": (15.6, -0.5, 13.5, 19, 0xF8CDBF, 0x5A2A20),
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
        if let b = species?.quad { c.drawLayer { l in l.scaleBy(x: b.grow, y: b.grow); quadHead(&l) } } else if species?.wolf == true { wolfHead(&c) } else if species?.corgi == true { corgiHead(&c) } else if let species {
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
        if let b = build.bird, !b.arms { return false }
        if species?.quad != nil { return !trophy && !bare && [.quad, .quadNod].contains(stance) }
        if snack == .corn { return !trophy && [.pig, .pigNod].contains(stance) }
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
        if species?.quad != nil { return }
        if snack == .yarn { return }   // drawn with its ball, on the boards
        if snack == .corn { c.drawLayer { l in l.opacity = act == .prop ? Double(1 - ease) : 1; cornInMouth(&l) }; return }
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

    /// The pig's corn cob, held crossways under its snout.
    private func cornInMouth(_ c: inout GraphicsContext) {
        let gnaw = act == .eat ? ease : 0
        c.drawLayer { l in
            l.translateBy(x: 1, y: 30); l.scaleBy(x: 0.82, y: 0.82); l.rotate(by: .degrees(-6 + Double(wave(6, 4) * gnaw) + Double(wave(1.3, 1.2))))
            // The husk, pulled back
            for (a, w) in [(-24.0, 27.0), (22.0, 26.0), (0.0, 30.0)] {
                l.drawLayer { k in
                    k.translateBy(x: 17, y: 0); k.rotate(by: .degrees(a))
                    var h = Path(); h.move(to: p(-3, 0)); h.addQuadCurve(to: p(w, -1), control: p(w * 0.4, -10)); h.addQuadCurve(to: p(-3, 0), control: p(w * 0.4, 9)); h.closeSubpath()
                    volume(&k, h, Color(hex: 0xB6E06C), Color(hex: 0x6BAE36), Color(hex: 0x2F6315), rim: 2.6)
                }
            }
            var b = Path(); b.move(to: p(22, -7.4)); b.addCurve(to: p(-36, 0), control1: p(0, -10.5), control2: p(-30, -9.5)); b.addCurve(to: p(22, 7.4), control1: p(-30, 9.5), control2: p(0, 10.5)); b.addQuadCurve(to: p(22, -7.4), control: p(25, 0)); b.closeSubpath()
            volume(&l, b, Color(hex: 0xFFE680), Color(hex: 0xF5B92E), Color(hex: 0xA3660C), rim: 3)
            l.drawLayer { k in
                k.clip(to: b)
                for row in -2...2 { for i in 0..<13 {
                    let x = -34 + CGFloat(i) * 4.6 + (row % 2 == 0 ? 0 : 2.3), y = CGFloat(row) * 3.9
                    let o = Path(roundedRect: CGRect(x: x - 2.1, y: y - 1.8, width: 4.2, height: 3.6), cornerRadius: 1.7)
                    k.fill(o, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF2A8), Color(hex: 0xF7BE34)]), startPoint: p(x, y - 2), endPoint: p(x, y + 2))); k.stroke(o, with: .color(Color(hex: 0xC47F14).opacity(0.7)), lineWidth: 0.6)
                } }
            }
        }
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
                .position(spot(o.spot == .eyes ? (["🐼", "🐨", "🐻"].contains(species?.emoji ?? "") ? 9 : species?.emoji == "🦁" ? -6.5 : species?.emoji == "🐶" ? 6.5 : species?.emoji == "🐱" ? 7.5 : species?.emoji == "🐰" ? 4.5 : species?.emoji == "🐹" ? 8 : species?.emoji == "🐭" ? 6 : species?.wolf == true || species?.corgi == true ? 1.5 : species?.quad != nil ? build.specs : species?.cow == true ? -4 : species?.pig == true ? 3 : fox ? 3.4 : 1) : -28)).offset(y: species?.emoji == "🐩" && o.spot == .head && o != .flower && o != .bow ? -13 * k * headGrow : 0)
        }
        if crown, !asleep {
            Text(verbatim: "👑").font(.system(size: 34 * grow * k * headGrow)).fixedSize().rotationEffect(.degrees(head.tilt - 8)).position(spot(-44))
        }
    }
}
