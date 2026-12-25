import SwiftUI

/// The top of the Films page: a little theatre stage, red curtains on a black background,
/// a sloth hanging from the curtain rod, and your name.
struct StageHeader: View {
    let name: String
    /// Films seen this year at the cinema, written large at the back of the stage (nil: not shown).
    var cinemaCount: Int? = nil
    /// Films watched this year at home only: on their own sign, or in the total (Settings › Colours and stage › Film count).
    var homeCount = 0
    /// The Films page: in December the back of the stage becomes an advent calendar you can open.
    var advent = false
    @AppStorage("adventOpened") private var adventOpened = ""
    /// The year whose story was opened from the 25th door.
    @AppStorage("christmasReviewSeen") private var reviewSeen = 0
    @State private var showAdvent = false
    @State private var showAwards = false
    @AppStorage("animal") private var animal = Animal.sloth
    @AppStorage("animalOnStage") private var animalOnStage = true
    @AppStorage("animalPose") private var pose = "rod"
    @AppStorage("fullBodyStage") private var wholeBody = true
    /// Your animal was tapped: the fox leaps, the sloth waves.
    @State private var poked: Date?
    @AppStorage("stageCount") private var showCount = true
    @AppStorage(StageCount.homeKey) private var showHome = true
    @AppStorage(StageCount.totalKey) private var grandTotal = false
    @AppStorage(StageCount.homeHexKey) private var homeHex = 0
    @AppStorage("birthday") private var birthday = ""

    /// The main number: cinema films, plus home films when the grand total is ticked.
    private var count: Int? { cinemaCount.map { grandTotal ? $0 + homeCount : $0 } }

    /// The second number, films watched at home; 0 when there's nothing to show.
    private var home: Int { showCount && showHome && !grandTotal ? homeCount : 0 }

    /// Another day's stage, to look at it without waiting (nil: today).
    var preview: StageMoment? = nil

    private var mood: StageMood { preview?.mood ?? StageMood.now(birthday: birthday, date: D.date(D.today) ?? Date()) }

    private var hour: Int {
        #if DEBUG
        // SLOTH_HOUR=23: pretend it's that hour, to try the stage by day and by night in the simulator
        if let h = ProcessInfo.processInfo.environment["SLOTH_HOUR"].flatMap(Int.init) { return h }
        #endif
        return preview?.hour ?? D.cal.component(.hour, from: Date())
    }

    /// Valentine's week, Cannes, 14 July… on the Films page (StageBackdrop.swift). Your birthday comes first.
    private var event: StageEvent? {
        guard advent, mood != .birthday, mood != .halloween else { return nil }
        if let p = preview { return p.event }
        return StageEvent.on(D.today)
    }

    /// The calendar gives way to the fireworks on the 31st (a tap still opens it).
    private var calendarWall: Bool { calendarOnStage && !(adventDay != nil && event == .newYear) }

    /// The fireflies wait for the evening.
    private var daylightSummer: Bool { mood == .summer && StageLight.at(hour: hour, mood: mood) == .day }

    /// The night of the ceremony.
    private var awardsNight: Bool { awards.map { $0.door == $0.ceremony.calendarDays.count } ?? false }

    /// Who's on stage: your animal, or the sloth.
    private var actor: String { animalOnStage ? animal : Animal.sloth }
    /// Only the sloth hangs from the rod; everyone else is on the boards.
    private var hangs: Bool { actor == Animal.sloth && pose == "rod" }
    private var bodyKind: BodyKind? { wholeBody ? BodyKind(actor) : nil }
    /// A whole animal sits on the boards: the words stay in the middle, but above its ears.
    private var makesRoom: Bool { bodyKind != nil && !hangs && !halloween }

    /// Where the whole animal goes on a stage of this size.
    private func bodyFrame(_ w: CGFloat, _ h: CGFloat) -> CGRect {
        if hangs {
            // Smaller among the doors of a calendar, not to hide them
            let s: CGFloat = adventDay != nil || awards != nil ? 50 : 62
            return CGRect(x: w / 2 - s / 2, y: h * 0.205 - s * 0.1, width: s, height: s * 1.25)
        }
        let full: CGFloat = halloween ? 66 : calendarOnStage ? 64 : event == .newYear ? 66 : 78   // (the top hat stays clear of the words)
        let s = full * min(1, 1.04 / (bodyKind?.reach ?? 1))   // (the giraffe a little smaller, to leave the words their place)
        return CGRect(x: w * (halloween ? 0.76 : 0.69) - s / 2, y: h * (halloween ? 0.87 : 0.985) - s * 1.18, width: s, height: s * 1.25)
    }

    /// The lettering of the season or of the day.
    private var titleLook: StageTitle.Look {
        if halloween || event == .halloweenWeek { return .halloween }
        if mood == .birthday { return .party }
        if awards != nil { return .gold }
        if event == .newYear { return .gold }
        if adventDay != nil { return .christmas }
        switch event {
        case .valentine: return .valentine
        case .cannes: return .gold
        case .bastille: return .bastille
        case .feteCinema: return .party
        default: break
        }
        guard advent else { return .plain }
        switch mood {
        case .summer: return .projected
        case .spring: return .spring
        case .autumn: return .autumn
        case .winter: return .winter
        default: return .plain
        }
    }

    /// The middle of the greeting: always centred on the stage, and higher when an animal is on the boards.
    private func wordsY(_ h: CGFloat) -> CGFloat {
        if halloween { return h * (hangs ? 0.58 : 0.54) }
        if titleLook == .projected { return StageBackdrop.screen(0, h, low: hangs).midY }   // the very middle of the cinema screen
        if makesRoom { return h * 0.985 - bodyFrame(0, h).width * (bodyKind?.reach ?? 0.75) - (titleLook == .christmas ? 24 : titleLook == .halloween ? 39 : 27) }   // the tall script stays clear of the doors, the witch's hat of the words
        return h * (calendarOnStage ? (hangs ? 0.73 : 0.715) : hangs ? 0.69 : 0.64)
    }

    private var bodyWear: BodyWear? { event == .feteCinema && awards == nil ? .feteCinema : outfit.map(BodyWear.init) }

    /// Nobody sleeps on a birthday, on the 24th and 25th, at New Year or on the night of a ceremony.
    private var upLate: Bool {
        mood == .birthday || halloween || awardsNight || event == .newYear || [24, 25].contains(adventDay ?? 0)
    }

    /// An animal without its own body yet is tucked in from 23:00 to 6:00, like the others.
    private var tuckedIn: Bool { wholeBody && bodyKind == nil && !hangs && !upLate && (hour >= 23 || hour < 6) }

    /// What your animal wears.
    private var outfit: Outfit? {
        if halloween { return .witch }
        if mood == .birthday { return .party }
        if awards != nil { return event == .valentine ? .bow : .bowTie }
        switch event {
        case .newYear: return .topHat
        case .valentine: return .bow
        case .cannes: return .starGlasses
        case .feteCinema: return .bowTie
        case .bastille: return .beret
        case .halloweenWeek: return .witch
        case nil: break
        }
        if adventDay != nil { return .santa }
        switch mood {
        case .winter: return .scarf
        case .spring: return .flower
        case .summer: return .sunglasses
        default: return .umbrella
        }
    }

    /// 31 October on the Films page: a foggy graveyard, zombies and pumpkins.
    private var halloween: Bool { advent && mood == .halloween }

    /// Today's day of December when the calendar is on stage.
    private var adventDay: Int? { advent ? (preview.map { $0.advent } ?? Advent.day) : nil }

    /// Awards season on the Films page (Awards.swift): the ceremony and today's door.
    private var awards: (ceremony: Ceremony, door: Int)? {
        guard advent, adventDay == nil, !halloween, mood != .birthday else { return nil }
        return preview.map { $0.awards } ?? Awards.shared.today
    }

    /// December's calendar or the awards calendar: either takes the back wall.
    private var calendarOnStage: Bool { adventDay != nil || awards != nil }

    private var greeting: String {
        if let d = adventDay, d == 25, mood != .birthday {
            return name.isEmpty ? String(localized: "Merry Christmas!") : String(localized: "Merry Christmas, \(name)!")
        }
        if halloween {
            return name.isEmpty ? String(localized: "Happy Halloween!") : String(localized: "Happy Halloween, \(name)!")
        }
        if let a = awards, a.door == a.ceremony.calendarDays.count {
            let night = a.ceremony.isCesar ? String(localized: "César night") : String(localized: "Oscars night")
            return name.isEmpty ? night + " 🏆" : "\(night), \(name)!"
        }
        if mood == .birthday {
            return name.isEmpty ? String(localized: "Happy birthday!") : String(localized: "Happy birthday, \(name)!")
        }
        if event == .newYear, adventDay == nil {
            return name.isEmpty ? String(localized: "Happy New Year!") : String(localized: "Happy New Year, \(name)!")
        }
        let base: String
        switch hour {
        case 5..<12: base = String(localized: "Good morning")
        case 12..<18: base = String(localized: "Good afternoon")
        default: base = String(localized: "Good evening")
        }
        return name.isEmpty ? base : "\(base), \(name)"
    }

    var body: some View {
        let theme = Theme.shared
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                // The back of the stage: a painted backdrop, or a plain wall lit from above behind a calendar
                if halloween || awards != nil || calendarWall || mood == .birthday || !advent {
                    LinearGradient(colors: halloween ? [Color(hex: 0x0B0412), Color(hex: 0x3B1547), Color(hex: 0x6E2F1E)]
                                        : awards.map { AwardsLook(cesar: $0.ceremony.isCesar).wall } ?? StageTier.colors(max(25, count ?? 0)),
                                   startPoint: .top, endPoint: .bottom)
                    RadialGradient(colors: [Color(hex: 0xFFF3C4).opacity(0.28), .clear],
                                   center: UnitPoint(x: 0.5, y: 0.42), startRadius: 2, endRadius: w * 0.42)
                } else {
                    StageBackdrop(mood: mood, event: event, light: StageLight.at(hour: hour, mood: mood), lowScreen: hangs)
                    if titleLook == .projected {
                        let screen = StageBackdrop.screen(w, h, low: hangs)
                        OldFilm().frame(width: screen.width, height: screen.height).position(x: screen.midX, y: screen.midY)
                    }
                }
                // December: the advent calendar's doors on the back wall
                if let d = adventDay, calendarWall {
                    AdventWall(today: d, opened: Advent.opened(adventOpened), tall: !hangs)
                        .frame(width: w * 0.52, height: h * 0.37)
                        .position(x: w / 2, y: h * 0.425)
                } else if let a = awards {
                    // Awards season: a door a day until the ceremony
                    AwardsWall(ceremony: a.ceremony, today: a.door, opened: Awards.shared.opened[a.ceremony.key] ?? [])
                        .frame(width: w * 0.5, height: h * 0.37)
                        .position(x: w / 2, y: h * 0.425)
                }
                // The boards.
                VStack(spacing: 0) {
                    Spacer()
                    LinearGradient(colors: [Color(hex: 0x4A2512), Color(hex: 0x1E0D05)], startPoint: .top, endPoint: .bottom)
                        .frame(height: h * 0.14)
                }
                if let a = awards { AwardsBoards(cesar: a.ceremony.isCesar) }
                // Halloween: behind the curtains, so that the zombies come out from one and go off behind the other
                if halloween { HalloweenGraveyard(count: showCount ? count : nil, home: home) }
                // Curtains, drawn back on each side.
                HStack(spacing: 0) {
                    Curtain(left: true).fill(curtainFill(theme)).frame(width: w * 0.25)
                    Spacer(minLength: 0)
                    Curtain(left: false).fill(curtainFill(theme)).frame(width: w * 0.25)
                }
                // Winter: snow over the boards, piled up against the curtains (not over the awards' red carpet).
                if mood == .winter && awards == nil {
                    SnowyBoards(edgePile: 0.22)
                        .frame(width: w, height: h * 0.2)
                        .position(x: w / 2, y: h * 0.9)
                }
                // Gold tie-backs.
                Circle().fill(Color(hex: 0xE8B931)).frame(width: 9, height: 9).position(x: w * 0.11, y: h * 0.62)
                Circle().fill(Color(hex: 0xE8B931)).frame(width: 9, height: 9).position(x: w * 0.89, y: h * 0.62)
                // The pelmet along the top.
                VStack(spacing: 0) {
                    Valance().fill(LinearGradient(colors: velvet.map { [$0.light, $0.deep] }
                                                  ?? [theme.color, theme.deep], startPoint: .top, endPoint: .bottom))
                        .frame(height: h * 0.17)
                    Rectangle().fill(Color(hex: 0xE8B931).opacity(0.85)).frame(height: 1.5).offset(y: -h * 0.06)
                    Spacer()
                }
                if halloween { HalloweenFront(bats: true) }
                // The curtain rod, with the sloth hanging from the middle.
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0xF6D46B), Color(hex: 0xB8871A)], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.66, height: 4)
                    .position(x: w / 2, y: h * 0.205)
                ForEach([w * 0.17, w * 0.83], id: \.self) { x in
                    Circle().fill(Color(hex: 0xE8B931)).frame(width: 9, height: 9).position(x: x, y: h * 0.205)
                }
                // (behind your animal: the strings don't hang over it)
                if mood == .birthday { BirthdayParty(cake: adventDay != nil ? 0.36 : 0.27) }
                if let kind = bodyKind {
                    let r = bodyFrame(w, h)
                    LivingAnimal(kind: kind, hanging: hangs, wear: bodyWear, hat: outfit, hour: hour, awake: upLate,
                                 crown: Leaderboard.shared.iLeadMonth, trophy: Leaderboard.shared.iLeadYear, snowy: StageEvent.snowySeason, rudolph: StageEvent.december, month: StageEvent.month, tapped: poked)
                        .frame(width: r.width, height: r.height)
                        .position(x: r.midX, y: r.midY)
                } else if tuckedIn {
                    // No body of its own yet, but a bed for the night
                    let r = bodyFrame(w, h)
                    TuckedIn(emoji: actor).frame(width: r.width, height: r.height).position(x: r.midX, y: r.midY)
                } else if !hangs {
                    // Waiting on the boards, by the right-hand curtain
                    StageWaitingAnimal(emoji: actor, outfit: outfit)
                        // (at the front of the stage, clear of your name and the signs; at Halloween behind the graves)
                        .position(x: w * (halloween ? 0.76 : 0.7), y: h * (halloween ? 0.86 : 0.98) - 19)
                } else {
                    HangingSloth(outfit: outfit)
                        .frame(width: 54, height: 64)
                        .position(x: w / 2, y: h * 0.205 - 3 + 32)
                }
                // December: a Christmas tree on the boards by the left-hand curtain, presents at its foot
                if adventDay != nil {
                    PresentsPile()
                        .position(x: w * 0.1, y: h * 0.9 - 11)
                    ChristmasTree(snowy: mood == .winter)
                        .frame(width: 50, height: 68)
                        .position(x: w * 0.19, y: h * 0.9 - 34)
                }
                // December: your films this year, on a marquee by the right-hand curtain (the calendar takes the back wall)
                if let a = awards {
                    AwardsMarquee(ceremony: a.ceremony, door: a.door)
                        .position(x: w * 0.86, y: h * 0.9 - 22)
                }
                // The season (or your birthday) on stage.
                if halloween {
                    HalloweenFront()
                } else if let a = awards {
                    AwardsLights(cesar: a.ceremony.isCesar)
                    if awardsNight { CameraFlashes() }
                    if event == .valentine { RisingHearts() }
                } else {
                    if mood == .autumn { LeafPiles() }
                    if event == .halloweenWeek {
                        HalloweenFront(bats: true)
                        HalloweenFront()
                    } else if event == .valentine {
                        RisingHearts()
                    } else if event != .bastille && event != .cannes && !(event == nil && daylightSummer) {
                        StageEffects(mood: event == .feteCinema ? .birthday : mood, lights: adventDay != nil && mood != .birthday)
                    }
                }
                // Your films this year on their lit signs: by the right-hand curtain, or the left one when the countdown is there
                // (at Halloween, they're carved on the graves)
                if !halloween, showCount, let n = count, n + home > 0 {
                    let december = adventDay != nil
                    let prize = awards.map { AwardsLook(cesar: $0.ceremony.isCesar) }
                    FilmMarquee(count: n, home: home, tint: december ? FilmMarquee.pine : prize?.sign ?? FilmMarquee.lit(theme.color),
                                homeTint: december ? FilmMarquee.santa : prize?.homeSign ?? StageCount.homeTint(homeHex))
                        .frame(height: 110, alignment: .bottom)
                        .position(x: w * (awards != nil ? 0.115 : 0.87), y: h * (awards != nil ? 0.94 : 0.93) - 55)
                }
                // December: Santa's sleigh crossing above the stage now and then
                if adventDay != nil, event != .newYear {
                    FlyingSleigh(crossing: 9, pause: 14, scale: 0.5)
                        .frame(width: w, height: h * 0.2)
                        .position(x: w / 2, y: h * 0.1)
                }
                // On stage.
                StageTitle(greeting: greeting, subtitle: subtitle, look: titleLook,
                           width: w * (halloween ? 0.68 : titleLook == .projected ? 0.45 : 0.53),
                           subWidth: w * (halloween ? 0.68 : awards != nil ? 0.46 : titleLook == .projected ? 0.45 : 0.5))
                .position(x: w / 2, y: wordsY(h))
            }
        }
        // Room for the graveyard, or the calendar's doors (and a whole animal under the words)
        .frame(height: halloween ? 240 : calendarOnStage ? (makesRoom ? (bodyKind?.sitsUp == true ? 264 : 250 + ((bodyKind?.reach ?? 0.75) - 0.75) * 165) : 212) : 186)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            if adventDay != nil || awards != nil {
                Button { if awards != nil { showAwards = true } else { showAdvent = true } } label: { Color.clear.contentShape(Rectangle()) }
                    .buttonStyle(.plain)
            }
        }
        .overlay {
            // Tap your animal: it answers
            if bodyKind != nil {
                GeometryReader { g in
                    let r = bodyFrame(g.size.width, g.size.height)
                    Color.clear.contentShape(Rectangle())
                        .frame(width: r.width * 0.9, height: r.height * 0.7)
                        .onTapGesture {
                            poked = Date()
                            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                        }
                        .position(x: r.midX, y: hangs ? r.minY + r.height * 0.45 : r.maxY - r.height * 0.4)
                }
            }
        }
        .sheet(isPresented: $showAdvent) { AdventView() }
        .sheet(isPresented: $showAwards) { AwardsCalendarView(key: awards?.ceremony.key) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(greeting)
        .accessibilityAddTraits(calendarOnStage ? .isButton : [])
        .accessibilityHint(awards != nil ? String(localized: "Opens the awards calendar") : adventDay != nil ? String(localized: "Opens the advent calendar") : "")
    }

    private var subtitle: String {
        if mood == .birthday { return "🎂 Sloth Cinema 🎈" }
        if halloween { return "🎃 Sloth Cinema 👻" }
        if let a = awards {
            let c = a.ceremony, left = c.calendarDays.count - a.door
            if left == 0 { return c.isCesar ? String(localized: "🏆 Tonight: the César") : String(localized: "🏆 Tonight: the Oscars") }
            if !Awards.shared.isOpen(c, a.door) { return String(localized: "🎟️ Open today's door") }
            return c.isCesar ? String(localized: "🏆 César in \(left) days") : String(localized: "🏆 Oscars in \(left) days")
        }
        if let d = adventDay {
            if d >= 25, reviewSeen != Advent.year { return String(localized: "🎁 Your present") }
            if d >= 25, event != .newYear { return "🎄 Sloth Cinema 🎄" }
            if event == .newYear { return String(localized: "🥂 Last films of \(String(D.today.prefix(4)))") }
            if !Advent.opened(adventOpened).contains(d) { return String(localized: "🎁 Open today") }
        }
        switch event {
        case .valentine: return String(localized: "💘 Two seats, one popcorn")
        case .cannes: return String(localized: "🌴 Cannes festival")
        case .feteCinema: return String(localized: "🎟️ Fête du Cinéma")
        case .bastille: return String(localized: "🎆 14 July")
        case .halloweenWeek:
            let left = 31 - (Int(D.today.suffix(2)) ?? 24)
            return left == 1 ? String(localized: "🎃 Halloween tomorrow") : String(localized: "🎃 Halloween in \(left) days")
        default: break
        }
        return "Sloth Cinema"
    }

    /// The awards' own curtains (nil: your colour); gold on the night of the ceremony.
    private var velvet: (light: Color, deep: Color)? {
        if awardsNight { return (Color(hex: 0xD9A63A), Color(hex: 0x5E4210)) }
        return awards.flatMap { AwardsLook(cesar: $0.ceremony.isCesar).curtain }
    }

    /// Velvet folds: alternating light and dark stripes of the app colour.
    private func curtainFill(_ theme: Theme) -> LinearGradient {
        let light = velvet?.light ?? theme.color, deep = velvet?.deep ?? theme.deep
        var stops: [Gradient.Stop] = []
        let folds = 5
        for i in 0..<folds {
            let start = Double(i) / Double(folds)
            stops.append(.init(color: deep, location: start))
            stops.append(.init(color: light, location: start + 0.5 / Double(folds)))
        }
        stops.append(.init(color: deep, location: 1))
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }
}

/// One side curtain, gathered towards its tie-back.
struct Curtain: Shape {
    let left: Bool

    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        // Drawn for the left side, mirrored for the right.
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: left ? x : w - x, y: y) }
        p.move(to: pt(0, 0))
        p.addLine(to: pt(w, 0))
        p.addCurve(to: pt(w * 0.42, h * 0.62), control1: pt(w * 1.02, h * 0.3), control2: pt(w * 0.55, h * 0.5))
        p.addCurve(to: pt(w * 0.62, h), control1: pt(w * 0.3, h * 0.75), control2: pt(w * 0.5, h * 0.9))
        p.addLine(to: pt(0, h))
        p.closeSubpath()
        return p
    }
}

/// A day on the stage, for looking at one that isn't today.
struct StageMoment {
    var mood: StageMood
    var event: StageEvent? = nil
    var advent: Int? = nil
    var awards: (ceremony: Ceremony, door: Int)? = nil
    var hour = 14
}

/// A scalloped pelmet.
struct Valance: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let scallops = 9
        let step = r.width / CGFloat(scallops)
        let base = r.height * 0.55
        p.move(to: .zero)
        p.addLine(to: CGPoint(x: r.width, y: 0))
        p.addLine(to: CGPoint(x: r.width, y: base))
        for i in (0..<scallops).reversed() {
            let x0 = CGFloat(i) * step
            p.addQuadCurve(to: CGPoint(x: x0, y: base), control: CGPoint(x: x0 + step / 2, y: r.height * 1.25))
        }
        p.closeSubpath()
        return p
    }
}

/// A sloth hanging by its arms, swaying a little.
struct HangingSloth: View {
    /// The season's or the event's outfit.
    var outfit: Outfit? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var swing = false

    var body: some View {
        Canvas { ctx, size in
            let s = size.width
            let fur = Color(hex: 0x8A6A4F), light = Color(hex: 0xAD8B6D), cream = Color(hex: 0xEDE0CA), dark = Color(hex: 0x38281D)
            func oval(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: cx - w / 2, y: cy - h / 2, width: w, height: h))
            }
            func turned(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat, _ angle: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
                    .applying(CGAffineTransform(rotationAngle: angle))
                    .applying(CGAffineTransform(translationX: cx, y: cy))
            }
            // Dangling legs, then the body and its lighter belly.
            ctx.fill(oval(s * 0.37, s * 1.04, s * 0.15, s * 0.2), with: .color(fur))
            ctx.fill(oval(s * 0.63, s * 1.04, s * 0.15, s * 0.2), with: .color(fur))
            ctx.fill(oval(s * 0.5, s * 0.82, s * 0.52, s * 0.52), with: .color(fur))
            ctx.fill(oval(s * 0.5, s * 0.87, s * 0.3, s * 0.34), with: .color(light))
            // Long arms up to the rod.
            var arms = Path()
            arms.move(to: CGPoint(x: s * 0.38, y: s * 0.64))
            arms.addQuadCurve(to: CGPoint(x: s * 0.27, y: s * 0.07), control: CGPoint(x: s * 0.2, y: s * 0.38))
            arms.move(to: CGPoint(x: s * 0.62, y: s * 0.64))
            arms.addQuadCurve(to: CGPoint(x: s * 0.73, y: s * 0.07), control: CGPoint(x: s * 0.8, y: s * 0.38))
            ctx.stroke(arms, with: .color(fur), style: StrokeStyle(lineWidth: s * 0.13, lineCap: .round))
            // Claws hooked over the rod.
            var claws = Path()
            for hx in [s * 0.27, s * 0.73] {
                for dx in [-s * 0.045, 0, s * 0.045] {
                    claws.move(to: CGPoint(x: hx + dx - s * 0.01, y: s * 0.1))
                    claws.addQuadCurve(to: CGPoint(x: hx + dx + s * 0.02, y: s * 0.0), control: CGPoint(x: hx + dx - s * 0.03, y: s * 0.0))
                }
            }
            ctx.stroke(claws, with: .color(cream), style: StrokeStyle(lineWidth: s * 0.028, lineCap: .round))
            // Head and face mask.
            ctx.fill(oval(s * 0.5, s * 0.5, s * 0.48, s * 0.41), with: .color(light))
            ctx.fill(oval(s * 0.5, s * 0.53, s * 0.37, s * 0.27), with: .color(cream))
            // The dark stripes that run back from the eyes.
            ctx.fill(turned(s * 0.405, s * 0.515, s * 0.15, s * 0.075, -0.38), with: .color(dark))
            ctx.fill(turned(s * 0.595, s * 0.515, s * 0.15, s * 0.075, 0.38), with: .color(dark))
            for ex in [s * 0.425, s * 0.575] {
                ctx.fill(oval(ex, s * 0.508, s * 0.045, s * 0.045), with: .color(.black))
                ctx.fill(oval(ex + s * 0.008, s * 0.5, s * 0.016, s * 0.016), with: .color(.white))
            }
            // Nose and a small smile.
            ctx.fill(oval(s * 0.5, s * 0.572, s * 0.075, s * 0.048), with: .color(dark))
            var smile = Path()
            smile.move(to: CGPoint(x: s * 0.46, y: s * 0.608))
            smile.addQuadCurve(to: CGPoint(x: s * 0.54, y: s * 0.608), control: CGPoint(x: s * 0.5, y: s * 0.645))
            ctx.stroke(smile, with: .color(dark), style: StrokeStyle(lineWidth: s * 0.02, lineCap: .round))
        }
        .overlay(alignment: .top) {
            if let o = outfit {
                OutfitPiece(outfit: o, s: 34)
                    .position(o.spot == .head ? CGPoint(x: 27, y: 17) : o.spot == .eyes ? CGPoint(x: 27, y: 28)
                              : o.spot == .neck ? CGPoint(x: 27, y: 39) : CGPoint(x: 4, y: 30))
                    .frame(width: 54, height: 64)
            }
        }
        .rotationEffect(.degrees(swing ? 3 : -3), anchor: UnitPoint(x: 0.5, y: 0.05))
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) { swing = true }
        }
        .accessibilityHidden(true)
    }
}

/// The steps of a year, a star each on the sign; and a plain back wall's colours: black, then midnight blue at 10, velvet purple at 25,
/// emerald at 50, bronze at 75, silver at 100 and gold at 150.
enum StageTier {
    static let steps = [10, 25, 50, 75, 100, 150]

    static func colors(_ n: Int) -> [Color] {
        let pair: (UInt32, UInt32)
        switch n {
        case ..<10: return [Color(white: 0.02), Color(white: 0.09)]
        case 10..<25: pair = (0x040818, 0x15264F)
        case 25..<50: pair = (0x0F0519, 0x3A1658)
        case 50..<75: pair = (0x02110C, 0x0F4430)
        case 75..<100: pair = (0x160A03, 0x553014)
        case 100..<150: pair = (0x0B0C0F, 0x48505F)
        default: pair = (0x171003, 0x6B5013)
        }
        return [Color(hex: pair.0), Color(hex: pair.1)]
    }
}
