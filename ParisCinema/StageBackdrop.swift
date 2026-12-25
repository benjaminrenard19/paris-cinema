import SwiftUI

// MARK: - The painted backdrops of the stage: a Paris for each season, morning to night, and the big evenings

/// What the calendar brings to the stage, besides the seasons, Halloween, December and the awards.
enum StageEvent: String, CaseIterable {
    case newYear, valentine, cannes, feteCinema, bastille, halloweenWeek

    /// The Cannes festival's days. Another year without dates here simply has no Cannes stage.
    static let cannesDays: [String: (from: String, to: String)] = ["2027": ("2027-05-11", "2027-05-22")]

    /// The week of Halloween and the day itself: the cat turns black.
    static var nearHalloween: Bool { ("10-24"..."10-31").contains(String(D.today.suffix(5))) }

    /// December: the deer has a red nose.
    static var december: Bool { D.today.dropFirst(5).hasPrefix("12") }

    /// The month it is (1…12): the hedgehog, the badger and their friends change with it.
    static var month: Int { Int(D.today.dropFirst(5).prefix(2)) ?? 0 }

    /// December to February: the fox puts on its white coat.
    static var snowySeason: Bool { ["12", "01", "02"].contains(String(D.today.dropFirst(5).prefix(2))) }

    static func on(_ day: String) -> StageEvent? {
        let md = String(day.suffix(5)), year = String(day.prefix(4))
        if md == "12-31" || md == "01-01" { return .newYear }
        if md >= "02-10" && md <= "02-15" { return .valentine }
        if let c = cannesDays[year], day >= c.from && day <= c.to { return .cannes }
        let fete = EventIcons.fete(year: year)
        if day >= fete && day <= D.addDays(fete, 3) { return .feteCinema }
        if md == "07-14" { return .bastille }
        if md >= "10-24" && md <= "10-30" { return .halloweenWeek }
        return nil
    }
}

/// The light outside, by the hour and the season.
enum StageLight: CaseIterable {
    case dawn, day, dusk, night

    static func at(hour: Int, mood: StageMood) -> StageLight {
        let (up, day, dusk, night): (Int, Int, Int, Int)
        switch mood {
        case .winter: (up, day, dusk, night) = (7, 9, 16, 18)
        case .summer: (up, day, dusk, night) = (5, 8, 20, 22)
        case .spring: (up, day, dusk, night) = (6, 8, 19, 21)
        default: (up, day, dusk, night) = (7, 9, 17, 19)
        }
        return hour < up || hour >= night ? .night : hour < day ? .dawn : hour < dusk ? .day : .dusk
    }

    var sky: [Color] {
        switch self {
        case .dawn: return [Color(hex: 0x3C4F86), Color(hex: 0xB9788F), Color(hex: 0xF0B08A)]
        case .day: return [Color(hex: 0x2F6FA8), Color(hex: 0x5D9CC9), Color(hex: 0xA5CBDD)]
        case .dusk: return [Color(hex: 0x2B2358), Color(hex: 0x9A3F62), Color(hex: 0xEE8A4F)]
        case .night: return [Color(hex: 0x050816), Color(hex: 0x0F1A3D), Color(hex: 0x26325F)]
        }
    }
    /// Buildings against that sky.
    var far: Color {
        switch self {
        case .dawn: return Color(hex: 0x5C4A6E)
        case .day: return Color(hex: 0x3D627F)
        case .dusk: return Color(hex: 0x45264D)
        case .night: return Color(hex: 0x0A1028)
        }
    }
    var windows: Color { self == .day || self == .dawn ? .white.opacity(0.22) : Color(hex: 0xFFD27A).opacity(0.85) }
    /// Lamps and signs are lit.
    var lamps: Bool { self == .dusk || self == .night }
}

private func rnd(_ i: Int, _ k: Int) -> Double {
    let x = sin(Double(i * 149 + k * 283) * 12.9898) * 43758.5453
    return x - floor(x)
}

/// The back wall: the sky of the hour, then the season's or the event's scenery. It stands on the boards (0.86 of the height);
/// the middle stays quiet, for your animal and your name.
struct StageBackdrop: View {
    let mood: StageMood
    var event: StageEvent? = nil
    let light: StageLight

    /// The summer's screen stands lower, under the sloth, when it hangs from the rod: it never covers the title.
    var lowScreen = false

    static func screen(_ w: CGFloat, _ h: CGFloat, low: Bool) -> CGRect {
        CGRect(x: w * 0.24, y: h * (low ? 0.52 : 0.225), width: w * 0.52, height: h * (low ? 0.32 : 0.435))
    }

    /// The big evenings are always at night.
    private var sky: StageLight { event == .newYear || event == .bastille || event == .halloweenWeek ? .night : light }

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height, floor = h * 0.865
            ZStack {
                LinearGradient(colors: sky.sky, startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.87))
                if sky == .night { stars(w, h) }
                if mood != .summer || event != nil { sunOrMoon(w, h) }   // (the big screen stands there in summer)
                switch event {
                case .newYear, .bastille:
                    skyline(w, floor)
                    Fireworks(gold: event == .newYear)
                    if event == .bastille { Bunting(colors: [Color(hex: 0x2B4BA0), .white, Color(hex: 0xD62839)]).frame(width: w, height: h) }
                case .cannes: cannes(w, floor)
                case .feteCinema: fete(w, h, floor)
                default:
                    switch mood {
                    case .winter: winter(w, floor)
                    case .spring: spring(w, h, floor)
                    case .summer: summer(w, h, floor)
                    default: autumn(w, h, floor)
                    }
                }
                // Darker towards the boards, so that your name stays easy to read
                LinearGradient(colors: [.clear, .black.opacity(sky == .night ? 0.3 : 0.5)], startPoint: UnitPoint(x: 0.5, y: 0.3), endPoint: UnitPoint(x: 0.5, y: 0.82))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func place(_ l: Landmark, _ size: CGFloat, x: CGFloat, floor: CGFloat, color: Color? = nil, detail: Color? = nil) -> some View {
        let tall = size * l.size.height / l.size.width
        return LandmarkView(landmark: l, color: color ?? sky.far, detail: detail ?? sky.windows)
            .frame(width: size, height: tall).position(x: x, y: floor - tall / 2)
    }

    private func stars(_ w: CGFloat, _ h: CGFloat) -> some View {
        Canvas { ctx, _ in
            for i in 0..<34 {
                let d = 0.8 + rnd(i, 3) * 1.2
                ctx.fill(Path(ellipseIn: CGRect(x: rnd(i, 1) * w, y: h * (0.15 + rnd(i, 2) * 0.42), width: d, height: d)),
                         with: .color(.white.opacity(0.35 + rnd(i, 4) * 0.55)))
            }
        }
    }

    @ViewBuilder
    private func sunOrMoon(_ w: CGFloat, _ h: CGFloat) -> some View {
        let at: CGPoint = {
            switch sky {
            case .dawn: return CGPoint(x: w * 0.27, y: h * 0.52)
            case .day: return CGPoint(x: w * 0.72, y: h * 0.31)
            case .dusk: return CGPoint(x: w * 0.7, y: h * 0.55)
            case .night: return CGPoint(x: w * 0.7, y: h * 0.31)
            }
        }()
        let disc = sky == .night ? Color(hex: 0xFFF4D6) : sky == .day ? Color(hex: 0xFFF1B8) : Color(hex: 0xFFD9A0)
        ZStack {
            Circle().fill(RadialGradient(colors: [disc.opacity(0.45), .clear], center: .center, startRadius: 6, endRadius: 34)).frame(width: 68, height: 68)
            Circle().fill(disc).frame(width: 18, height: 18)
        }
        .position(at)
    }

    private func skyline(_ w: CGFloat, _ floor: CGFloat) -> some View {
        ZStack {
            place(.rooftops, w * 0.36, x: w * 0.24, floor: floor)
            place(.rooftops, w * 0.36, x: w * 0.76, floor: floor)
            place(.eiffel, w * 0.2, x: w * 0.27, floor: floor, detail: Color(hex: 0xFFC94D))
                .shadow(color: Color(hex: 0xFFC94D).opacity(sky == .night ? 0.6 : 0), radius: 7)
        }
    }

    // MARK: The seasons

    /// Paris rooftops under the snow, their windows lit.
    private func winter(_ w: CGFloat, _ floor: CGFloat) -> some View {
        ZStack {
            place(.sacreCoeur, w * 0.2, x: w * 0.7, floor: floor - 14)
            place(.eiffel, w * 0.17, x: w * 0.27, floor: floor, detail: sky.lamps ? Color(hex: 0xFFC94D) : sky.windows)
            Canvas { ctx, _ in
                // Houses side by side, a slate roof and its snow, chimneys, lit windows
                var x = w * 0.08
                var i = 0
                while x < w * 0.92 {
                    let wide = w * (0.075 + rnd(i, 1) * 0.04), tall = floor * (0.13 + rnd(i, 2) * 0.1), top = floor - tall
                    let wall = Path(CGRect(x: x, y: top, width: wide, height: tall))
                    ctx.fill(wall, with: .color(sky.far))
                    ctx.fill(wall, with: .color(.white.opacity(0.03 + rnd(i, 3) * 0.05)))
                    let roof = top - 9
                    ctx.fill(Path(CGRect(x: x + wide * 0.68, y: roof - 8, width: 4, height: 10)), with: .color(sky.far))
                    var snow = Path()
                    snow.addLines([CGPoint(x: x - 1, y: top + 1), CGPoint(x: x + wide * 0.16, y: roof), CGPoint(x: x + wide * 0.84, y: roof), CGPoint(x: x + wide + 1, y: top + 1)])
                    snow.closeSubpath()
                    ctx.fill(snow, with: .color(Color(hex: sky == .night ? 0xB9C9E4 : 0xEEF4FB)))
                    ctx.fill(Path(ellipseIn: CGRect(x: x + wide * 0.68 - 1, y: roof - 10, width: 6, height: 3.5)), with: .color(.white.opacity(0.9)))
                    for r in 0..<2 {
                        for c in 0..<3 where rnd(i * 7 + r * 3 + c, 5) > 0.3 {
                            ctx.fill(Path(CGRect(x: x + wide * (0.16 + 0.27 * CGFloat(c)), y: top + 5 + CGFloat(r) * 10, width: 3.6, height: 5.5)), with: .color(sky.windows))
                        }
                    }
                    x += wide + 1; i += 1
                }
            }
        }
    }

    /// The Seine and Notre-Dame between two cherry trees.
    private func spring(_ w: CGFloat, _ h: CGFloat, _ floor: CGFloat) -> some View {
        let water = h * 0.745
        return ZStack {
            place(.notreDame, w * 0.105, x: w * 0.68, floor: water + 1)
            place(.rooftops, w * 0.3, x: w * 0.4, floor: water + 1)
            Rectangle().fill(LinearGradient(colors: [sky.sky[1], sky.sky[0]], startPoint: .top, endPoint: .bottom))
                .frame(width: w, height: floor - water).position(x: w / 2, y: (floor + water) / 2)
            Canvas { ctx, _ in
                for i in 0..<22 {
                    let y = water + 3 + rnd(i, 2) * (floor - water - 5)
                    ctx.fill(Path(CGRect(x: rnd(i, 1) * w, y: y, width: 6 + rnd(i, 3) * 16, height: 1)),
                             with: .color((sky.lamps ? Color(hex: 0xFFD27A) : .white).opacity(0.35)))
                }
                cherry(&ctx, foot: CGPoint(x: w * 0.13, y: floor), to: CGPoint(x: w * 0.25, y: h * 0.36), 0)
                cherry(&ctx, foot: CGPoint(x: w * 0.87, y: floor), to: CGPoint(x: w * 0.77, y: h * 0.38), 40)
            }
            place(.peniche, w * 0.2, x: w * 0.34, floor: floor - 3)
        }
    }

    private func cherry(_ ctx: inout GraphicsContext, foot: CGPoint, to: CGPoint, _ seed: Int) {
        var trunk = Path()
        trunk.move(to: foot)
        trunk.addQuadCurve(to: to, control: CGPoint(x: foot.x + (to.x - foot.x) * 0.1, y: (foot.y + to.y) / 2))
        ctx.stroke(trunk, with: .color(Color(hex: 0x3B2230)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        let night = sky == .night
        let pinks: [UInt32] = night ? [0x9C6286, 0xB97A9B, 0xC990AC] : [0xF08FB0, 0xFFB7C9, 0xFFE0EA]
        for i in 0..<46 {
            let a = rnd(i + seed, 1) * 2 * .pi, far = rnd(i + seed, 2)
            let c = CGPoint(x: to.x + cos(a) * far * 40, y: to.y + sin(a) * far * 26)
            let r = 4 + rnd(i + seed, 3) * 6
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: pinks[i % 3]).opacity(0.92)))
        }
    }

    /// An open-air cinema: the big screen between the trees, deckchairs on the grass.
    private func summer(_ w: CGFloat, _ h: CGFloat, _ floor: CGFloat) -> some View {
        ZStack {
            Canvas { ctx, _ in
                // Trees all along the back
                for i in 0..<17 {
                    let r = w * (0.05 + rnd(i, 2) * 0.03), x = w * (0.06 + 0.055 * CGFloat(i))
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: floor - h * 0.2 - r * rnd(i, 3), width: r * 2, height: r * 2.6)),
                             with: .color(Color(hex: sky.lamps ? 0x12301F : 0x2F6B3C)))
                }
                ctx.fill(Path(CGRect(x: 0, y: floor - 16, width: w, height: 20)), with: .color(Color(hex: sky.lamps ? 0x1B4227 : 0x4C8F45)))
                // The screen on its posts
                let screen = Self.screen(w, h, low: lowScreen)
                for x in [screen.minX + 8, screen.maxX - 8] {
                    ctx.fill(Path(CGRect(x: x - 1.5, y: screen.maxY, width: 3, height: floor - screen.maxY - 8)), with: .color(Color(hex: 0x15151B)))
                }
                if sky.lamps {
                    let c = CGPoint(x: screen.midX, y: screen.midY)
                    ctx.fill(Path(ellipseIn: screen.insetBy(dx: -46, dy: -34)),
                             with: .radialGradient(Gradient(colors: [Color(hex: 0xDDEBFF).opacity(0.5), .clear]), center: c, startRadius: 30, endRadius: 110))
                }
                ctx.fill(Path(roundedRect: screen.insetBy(dx: -3, dy: -3), cornerRadius: 3), with: .color(Color(hex: 0x15151B)))
                ctx.fill(Path(screen), with: .linearGradient(Gradient(colors: sky.lamps ? [Color(hex: 0xF3F7FF), Color(hex: 0xA9C1E6)] : [Color(hex: 0xE9EDF2), Color(hex: 0xC3CCD6)]),
                                                             startPoint: screen.origin, endPoint: CGPoint(x: screen.maxX, y: screen.maxY)))
                // A string of bulbs from curtain to curtain
                for i in 0...12 {
                    let u = CGFloat(i) / 12, x = w * (0.12 + 0.76 * u), y = h * 0.2 + sin(u * .pi) * 7
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 4, y: y - 4, width: 8, height: 8)), with: .color(Color(hex: 0xFFD27A).opacity(sky.lamps ? 0.35 : 0)))
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 1.6, y: y - 1.6, width: 3.2, height: 3.2)), with: .color(Color(hex: 0xFFE9B0)))
                }
                deckchair(&ctx, CGPoint(x: w * 0.17, y: floor - 1), Color(hex: 0xE2504A))
                deckchair(&ctx, CGPoint(x: w * 0.25, y: floor + 1), Color(hex: 0x2F7FD1))
            }
        }
    }

    private func deckchair(_ ctx: inout GraphicsContext, _ foot: CGPoint, _ colour: Color) {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: foot.x + x, y: foot.y + y) }
        var wood = Path()
        wood.move(to: p(-11, 0)); wood.addLine(to: p(9, -24))
        wood.move(to: p(9, 0)); wood.addLine(to: p(-9, -11))
        ctx.stroke(wood, with: .color(Color(hex: 0xC79A5E)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        var cloth = Path()
        cloth.move(to: p(9, -24)); cloth.addQuadCurve(to: p(-10, -9), control: p(1, -5))
        ctx.stroke(cloth, with: .color(colour), style: StrokeStyle(lineWidth: 6, lineCap: .butt))
        ctx.stroke(cloth, with: .color(.white.opacity(0.75)), style: StrokeStyle(lineWidth: 1.6, lineCap: .butt))
    }

    /// A picture palace in the rain-washed street, a lamp, and leaves piled up on the boards.
    private func autumn(_ w: CGFloat, _ h: CGFloat, _ floor: CGFloat) -> some View {
        let street = h * 0.79
        return ZStack {
            place(.rooftops, w * 0.42, x: w * 0.6, floor: street)
            place(.grandRex, w * 0.2, x: w * 0.235, floor: street + 2, detail: sky.lamps ? Color(hex: 0xFFD27A) : .white.opacity(0.3))
                .shadow(color: Color(hex: 0xFF4D5E).opacity(sky.lamps ? 0.9 : 0), radius: 9)
            Canvas { ctx, _ in
                ctx.fill(Path(CGRect(x: 0, y: street, width: w, height: floor - street)), with: .color(Color(hex: sky == .day ? 0x4C5A69 : 0x1C2233)))
                // The lights, mirrored in the wet street
                for i in 0..<12 {
                    let red = i < 7, x = red ? w * (0.17 + rnd(i, 1) * 0.13) : w * (0.72 + rnd(i, 1) * 0.06)
                    ctx.fill(Path(CGRect(x: x, y: street + rnd(i, 2) * 5, width: 2 + rnd(i, 3) * 4, height: 7)),
                             with: .color(Color(hex: red ? 0xFF5A66 : 0xFFD27A).opacity(sky.lamps ? 0.5 : 0.18)))
                }
                // The street lamp
                let foot = CGPoint(x: w * 0.745, y: street + 3), top = h * 0.4
                if sky.lamps {
                    ctx.fill(Path(ellipseIn: CGRect(x: foot.x - 32, y: top - 32, width: 64, height: 64)),
                             with: .radialGradient(Gradient(colors: [Color(hex: 0xFFD27A).opacity(0.55), .clear]), center: CGPoint(x: foot.x, y: top), startRadius: 2, endRadius: 32))
                }
                ctx.fill(Path(CGRect(x: foot.x - 1.3, y: top + 5, width: 2.6, height: foot.y - top - 5)), with: .color(Color(hex: 0x14161F)))
                ctx.fill(Path(roundedRect: CGRect(x: foot.x - 4, y: top - 6, width: 8, height: 12), cornerRadius: 2), with: .color(Color(hex: sky.lamps ? 0xFFE7A8 : 0xD8DCE2)))
                ctx.fill(Path(CGRect(x: foot.x - 5.5, y: top - 8, width: 11, height: 2.5)), with: .color(Color(hex: 0x14161F)))
            }
        }
    }

    // MARK: The events

    /// The Croisette: the sea, a yacht, palm trees and the Palme d'or.
    private func cannes(_ w: CGFloat, _ floor: CGFloat) -> some View {
        let sea = floor * 0.74
        return ZStack {
            Rectangle().fill(LinearGradient(colors: [Color(hex: sky == .night ? 0x142A57 : 0x2A7FB0), Color(hex: sky == .night ? 0x0B1734 : 0x17567F)], startPoint: .top, endPoint: .bottom))
                .frame(width: w, height: floor - sea).position(x: w / 2, y: (sea + floor) / 2)
            place(.yacht, w * 0.17, x: w * 0.66, floor: sea + 7)
            place(.palmTree, w * 0.17, x: w * 0.2, floor: floor, color: Color(hex: sky.lamps ? 0x0E2A20 : 0x1F5A3C))
            place(.palmTree, w * 0.13, x: w * 0.8, floor: floor, color: Color(hex: sky.lamps ? 0x0E2A20 : 0x1F5A3C))
            place(.palme, w * 0.1, x: w * 0.31, floor: floor * 0.62).shadow(color: Color(hex: 0xE8B931).opacity(0.7), radius: 6)
        }
    }

    /// Fête du Cinéma: picture palaces, a ribbon of film and flags.
    private func fete(_ w: CGFloat, _ h: CGFloat, _ floor: CGFloat) -> some View {
        ZStack {
            place(.rooftops, w * 0.5, x: w * 0.52, floor: floor)
            place(.grandRex, w * 0.2, x: w * 0.235, floor: floor, detail: Color(hex: 0xFFD27A)).shadow(color: Color(hex: 0xFF4D5E).opacity(0.8), radius: 8)
            Canvas { ctx, _ in
                var ribbon = Path()
                ribbon.move(to: CGPoint(x: w * 0.05, y: h * 0.5))
                ribbon.addCurve(to: CGPoint(x: w * 0.95, y: h * 0.36), control1: CGPoint(x: w * 0.35, y: h * 0.1), control2: CGPoint(x: w * 0.6, y: h * 0.78))
                ctx.stroke(ribbon, with: .color(Color(hex: 0x14141A)), lineWidth: 17)
                ctx.stroke(ribbon, with: .color(Color(hex: 0xF4D58A).opacity(0.9)), style: StrokeStyle(lineWidth: 9, dash: [12, 3]))
            }
            Bunting(colors: [Color(hex: 0xFFD60A), Color(hex: 0xFF453A), Color(hex: 0x30D158), Color(hex: 0x64D2FF)]).frame(width: w, height: h)
        }
    }
}

/// Little flags on a string, under the pelmet.
struct Bunting: View {
    let colors: [Color]
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, y0 = size.height * 0.225, n = 18
            func at(_ u: CGFloat) -> CGPoint { CGPoint(x: w * (0.1 + 0.8 * u), y: y0 + abs(sin(u * .pi * 3)) * 9) }
            var string = Path(); string.move(to: at(0))
            for i in 1...60 { string.addLine(to: at(CGFloat(i) / 60)) }
            ctx.stroke(string, with: .color(.white.opacity(0.7)), lineWidth: 0.8)
            for i in 0..<n {
                let p = at((CGFloat(i) + 0.5) / CGFloat(n))
                var flag = Path()
                flag.addLines([CGPoint(x: p.x - 5, y: p.y), CGPoint(x: p.x + 5, y: p.y), CGPoint(x: p.x, y: p.y + 10)])
                flag.closeSubpath()
                ctx.fill(flag, with: .color(colors[i % colors.count]))
            }
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Fireworks over the roofs: gold for the New Year, blue, white and red on 14 July.
struct Fireworks: View {
    let gold: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || scenePhase != .active)) { tl in
            Canvas { ctx, size in
                let t = reduceMotion ? 1.1 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                let colors: [Color] = gold ? [Color(hex: 0xFFD978), Color(hex: 0xFFF3C4), Color(hex: 0xF0A93B)] : [Color(hex: 0x5C86FF), .white, Color(hex: 0xFF4D5E)]
                for i in 0..<6 {
                    let life = 2.6, run = t + Double(i) * 0.83, k = Int(run / life), u = (run / life - Double(k))
                    let seed = i * 17 + k % 97
                    // On either side: the middle is for your animal and your name
                    let side = i % 2 == 0 ? 0.2 + rnd(seed, 1) * 0.18 : 0.62 + rnd(seed, 1) * 0.18
                    let c = CGPoint(x: size.width * side, y: size.height * (0.28 + rnd(seed, 2) * 0.2))
                    let reach = (18 + rnd(seed, 3) * 16) * (1 - pow(1 - u, 3)), fade = u < 0.55 ? 1 : max(0, 1 - (u - 0.55) / 0.45)
                    for j in 0..<16 {
                        let a = Double(j) / 16 * 2 * .pi
                        for (back, o) in [(1.0, 1.0), (0.82, 0.55), (0.66, 0.25)] {
                            let p = CGPoint(x: c.x + cos(a) * reach * back, y: c.y + sin(a) * reach * back + u * u * 9)
                            let d = 2.2 * back
                            ctx.fill(Path(ellipseIn: CGRect(x: p.x - d / 2, y: p.y - d / 2, width: d, height: d)), with: .color(colors[(i + j % 2) % 3].opacity(fade * o)))
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Hearts rising in Valentine's week.
struct RisingHearts: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || scenePhase != .active)) { tl in
            Canvas { ctx, size in
                let t = reduceMotion ? 4 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                let heart = ctx.resolve(Text(verbatim: "♥").font(.system(size: 15)).foregroundStyle(Color(hex: 0xFF5C7F)))
                for i in 0..<12 {
                    let u = (t * (0.05 + rnd(i, 1) * 0.05) + rnd(i, 2)).truncatingRemainder(dividingBy: 1)
                    var c = ctx
                    c.translateBy(x: size.width * rnd(i, 3) + sin(t + Double(i)) * 7, y: size.height * (1.05 - u))
                    c.scaleBy(x: 0.6 + rnd(i, 4) * 0.7, y: 0.6 + rnd(i, 4) * 0.7)
                    c.opacity = min(1, (1 - u) * 2) * 0.85
                    c.draw(heart, at: .zero)
                }
            }
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Your birthday: balloons tied by each curtain, flags, and a cake whose candles flicker.
struct BirthdayParty: View {
    /// Where the cake stands (0–1 across the stage).
    var cake: CGFloat = 0.27
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Bunting(colors: [Color(hex: 0xFF453A), Color(hex: 0xFFD60A), Color(hex: 0x30D158), Color(hex: 0x0A84FF), Color(hex: 0xBF5AF2)])
            TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduceMotion)) { tl in
                Canvas { ctx, size in
                    let t = reduceMotion ? 0 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                    let w = size.width, h = size.height
                    let colors: [UInt32] = [0xFF5A52, 0xFFC928, 0x3FC4E8, 0xB56BF0, 0x43CC6A, 0xFF7FB0]
                    for i in 0..<6 {
                        let left = i < 3, knot = CGPoint(x: w * (left ? 0.13 : 0.735), y: h * 0.8)
                        let c = CGPoint(x: knot.x + (CGFloat(i % 3) - 1) * 19 + sin(t * 0.8 + Double(i)) * 3, y: h * (i % 3 == 1 ? 0.36 : 0.46) + cos(t * 0.7 + Double(i) * 2) * 3)
                        var string = Path(); string.move(to: CGPoint(x: c.x, y: c.y + 13)); string.addQuadCurve(to: knot, control: CGPoint(x: c.x, y: (c.y + knot.y) / 2))
                        ctx.stroke(string, with: .color(.white.opacity(0.55)), lineWidth: 0.8)
                        ctx.fill(Path(ellipseIn: CGRect(x: c.x - 10, y: c.y - 13, width: 20, height: 25)), with: .color(Color(hex: colors[i])))
                        ctx.fill(Path(ellipseIn: CGRect(x: c.x - 6, y: c.y - 9, width: 5, height: 8)), with: .color(.white.opacity(0.45)))
                    }
                    // The cake
                    let x = w * cake, y = h * 0.965
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 26, y: y - 4, width: 52, height: 8)), with: .color(Color(hex: 0xDFE3EA)))
                    ctx.fill(Path(roundedRect: CGRect(x: x - 21, y: y - 16, width: 42, height: 15), cornerRadius: 3), with: .color(Color(hex: 0xF7A8C0)))
                    ctx.fill(Path(roundedRect: CGRect(x: x - 14, y: y - 28, width: 28, height: 13), cornerRadius: 3), with: .color(Color(hex: 0xFFF1DC)))
                    for i in 0..<7 { ctx.fill(Path(ellipseIn: CGRect(x: x - 21 + CGFloat(i) * 6, y: y - 18, width: 6, height: 7)), with: .color(Color(hex: 0xFFF6EA))) }
                    for i in 0..<3 {
                        let cx = x - 8 + CGFloat(i) * 8, glow = 0.7 + 0.3 * sin(t * 9 + Double(i) * 2)
                        ctx.fill(Path(CGRect(x: cx - 1, y: y - 36, width: 2, height: 8)), with: .color(Color(hex: colors[i])))
                        ctx.fill(Path(ellipseIn: CGRect(x: cx - 8, y: y - 47, width: 16, height: 16)),
                                 with: .radialGradient(Gradient(colors: [Color(hex: 0xFFC94D).opacity(0.6 * glow), .clear]), center: CGPoint(x: cx, y: y - 39), startRadius: 0, endRadius: 8))
                        ctx.fill(Path(ellipseIn: CGRect(x: cx - 1.5, y: y - 41, width: 3, height: 5)), with: .color(Color(hex: 0xFFE9A0)))
                    }
                }
            }
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The night of a ceremony: the photographers' flashes.
struct CameraFlashes: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduceMotion || scenePhase != .active)) { tl in
            Canvas { ctx, size in
                guard !reduceMotion else { return }
                let t = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                // Small and soft, one now and then, never a full-screen flash
                for i in 0..<5 {
                    let run = t / 2.2 + Double(i) * 0.37, k = Int(run), u = run - Double(k)
                    guard u < 0.16 else { continue }
                    let a = 1 - u / 0.16, seed = i * 13 + k % 89
                    let c = CGPoint(x: size.width * (0.06 + rnd(seed, 1) * 0.88), y: size.height * (0.84 + rnd(seed, 2) * 0.12)), r = 15.0
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                             with: .radialGradient(Gradient(colors: [.white.opacity(0.75 * a), .clear]), center: c, startRadius: 0, endRadius: r))
                    var star = Path()
                    star.move(to: CGPoint(x: c.x - 11, y: c.y)); star.addLine(to: CGPoint(x: c.x + 11, y: c.y))
                    star.move(to: CGPoint(x: c.x, y: c.y - 11)); star.addLine(to: CGPoint(x: c.x, y: c.y + 11))
                    ctx.stroke(star, with: .color(.white.opacity(a)), lineWidth: 1.2)
                }
            }
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Fallen maple leaves, piled up against the curtains.
struct LeafPiles: View {
    var body: some View {
        Canvas { ctx, size in
            let leaf = ctx.resolve(Text(verbatim: "🍁").font(.system(size: 13))), brown = ctx.resolve(Text(verbatim: "🍂").font(.system(size: 13)))
            for i in 0..<30 {
                let left = i % 2 == 0, out = pow(rnd(i, 1), 1.6)
                var c = ctx
                c.translateBy(x: size.width * (left ? 0.02 + out * 0.3 : 0.98 - out * 0.22), y: size.height * (0.97 - (1 - out) * rnd(i, 2) * 0.1))
                c.rotate(by: .radians(rnd(i, 3) * 6)); c.scaleBy(x: 0.7 + rnd(i, 4) * 0.4, y: 0.7 + rnd(i, 4) * 0.4)
                c.draw(i % 3 == 0 ? brown : leaf, at: .zero)
            }
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}
