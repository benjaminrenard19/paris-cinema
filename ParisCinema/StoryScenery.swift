import SwiftUI

// MARK: - Paris landmarks and film-festival scenes for the story backgrounds

/// A building or object drawn as a silhouette, so the story looks the same on screen and in the shared picture.
/// Each one is drawn in its own box (`size`, in units); `body` is filled, `details` (windows, arches, lattice)
/// stroked on top, and `accent` filled in its own colour (gold statues, the red mill…).
enum Landmark: String, CaseIterable, Identifiable {
    case eiffel, arc, notreDame, sacreCoeur, louvre, pantheon, opera, moulinRouge, invalides, montparnasse,
         grandPalais, alexandreIII, pontNeuf, pompidou, obelisk, grandeArche, orsay, bastille, grandRex
    // Scenery and film festivals
    case rooftops, peniche, palmTree, oscar, palme, redCarpet, cannesSteps, yacht, hollywood

    var id: String { rawValue }

    /// The Paris buildings you can choose from.
    static let paris: [Landmark] = [.eiffel, .arc, .notreDame, .sacreCoeur, .louvre, .pantheon, .opera, .moulinRouge,
                                    .invalides, .montparnasse, .grandPalais, .alexandreIII, .pontNeuf, .pompidou,
                                    .obelisk, .grandeArche, .orsay, .bastille, .grandRex]

    var isBridge: Bool { self == .alexandreIII || self == .pontNeuf }

    var name: String {
        switch self {
        case .eiffel: return String(localized: "Eiffel Tower")
        case .arc: return String(localized: "Arc de Triomphe")
        case .notreDame: return String(localized: "Notre-Dame")
        case .sacreCoeur: return String(localized: "Sacré-Cœur")
        case .louvre: return String(localized: "Louvre Pyramid")
        case .pantheon: return String(localized: "Panthéon")
        case .opera: return String(localized: "Opéra Garnier")
        case .moulinRouge: return String(localized: "Moulin Rouge")
        case .invalides: return String(localized: "Les Invalides")
        case .montparnasse: return String(localized: "Tour Montparnasse")
        case .grandPalais: return String(localized: "Grand Palais")
        case .alexandreIII: return String(localized: "Pont Alexandre III")
        case .pontNeuf: return String(localized: "Pont Neuf")
        case .pompidou: return String(localized: "Centre Pompidou")
        case .obelisk: return String(localized: "Concorde Obelisk")
        case .grandeArche: return String(localized: "Grande Arche")
        case .orsay: return String(localized: "Musée d'Orsay")
        case .bastille: return String(localized: "July Column, Bastille")
        case .grandRex: return String(localized: "Le Grand Rex")
        case .rooftops: return String(localized: "Paris rooftops")
        case .peniche: return String(localized: "Péniche")
        case .palmTree: return String(localized: "Palm tree")
        case .oscar: return String(localized: "Oscar statuette")
        case .palme: return String(localized: "Palme d'or")
        case .redCarpet: return String(localized: "Red carpet")
        case .cannesSteps: return String(localized: "The Cannes steps")
        case .yacht: return String(localized: "Yacht in Cannes")
        case .hollywood: return String(localized: "Hollywood sign")
        }
    }

    /// The drawing box in units (width, height).
    var size: CGSize {
        switch self {
        case .eiffel: return CGSize(width: 60, height: 100)
        case .arc: return CGSize(width: 70, height: 60)
        case .notreDame: return CGSize(width: 44, height: 100)
        case .sacreCoeur: return CGSize(width: 92, height: 80)
        case .louvre: return CGSize(width: 90, height: 50)
        case .pantheon: return CGSize(width: 80, height: 85)
        case .opera: return CGSize(width: 100, height: 62)
        case .moulinRouge: return CGSize(width: 70, height: 90)
        case .invalides: return CGSize(width: 70, height: 95)
        case .montparnasse: return CGSize(width: 30, height: 100)
        case .grandPalais: return CGSize(width: 100, height: 55)
        case .alexandreIII: return CGSize(width: 100, height: 45)
        case .pontNeuf: return CGSize(width: 100, height: 30)
        case .pompidou: return CGSize(width: 100, height: 50)
        case .obelisk: return CGSize(width: 30, height: 100)
        case .grandeArche: return CGSize(width: 80, height: 80)
        case .orsay: return CGSize(width: 100, height: 55)
        case .bastille: return CGSize(width: 30, height: 100)
        case .grandRex: return CGSize(width: 70, height: 90)
        case .rooftops: return CGSize(width: 100, height: 40)
        case .peniche: return CGSize(width: 100, height: 22)
        case .palmTree: return CGSize(width: 50, height: 100)
        case .oscar: return CGSize(width: 26, height: 100)
        case .palme: return CGSize(width: 60, height: 90)
        case .redCarpet: return CGSize(width: 100, height: 60)
        case .cannesSteps: return CGSize(width: 100, height: 60)
        case .yacht: return CGSize(width: 100, height: 42)
        case .hollywood: return CGSize(width: 100, height: 40)
        }
    }

    /// Its own colour, whatever the sky (gold trophies, the red carpet, the white yacht).
    var ownColor: Color? {
        switch self {
        case .oscar, .palme: return Color(hex: 0xE8B931)
        case .redCarpet, .cannesSteps: return Color(hex: 0xC8141F)
        case .yacht: return Color(hex: 0xF4F1EA)
        default: return nil
        }
    }

    /// The colour of its accent part, if it has one.
    var accentColor: Color? {
        switch self {
        case .moulinRouge: return Color(hex: 0xE03131)
        case .redCarpet, .cannesSteps, .alexandreIII, .bastille, .obelisk: return Color(hex: 0xE8B931)
        case .opera: return Color(hex: 0x6FB39A)
        case .yacht: return Color(hex: 0x1B2A44)
        case .grandRex: return Color(hex: 0xD62839)
        case .pompidou: return Color(hex: 0x2F6FD6)
        case .peniche: return Color(hex: 0xFFD27A)
        case .palmTree: return nil
        default: return nil
        }
    }
}

/// One landmark, drawn to fit its frame (keeping its proportions), standing on the bottom edge.
struct LandmarkView: View {
    let landmark: Landmark
    var color: Color = .black
    /// Windows, arches and lattice: lit windows at night, a lighter line by day.
    var detail: Color = .white.opacity(0.18)

    var body: some View {
        if landmark == .hollywood {
            HollywoodSign(hill: color)
        } else {
            let own = landmark.ownColor
            ZStack {
                LandmarkShape(landmark: landmark, part: .body).fill(own ?? color, style: FillStyle(eoFill: true))
                // On gold or red, the details are drawn dark; on a silhouette, light
                LandmarkShape(landmark: landmark, part: .details)
                    .stroke(own != nil ? Color.black.opacity(0.35) : detail, lineWidth: own != nil ? 0.8 : 1)
                if let a = landmark.accentColor {
                    LandmarkShape(landmark: landmark, part: .accent).fill(a)
                }
                if landmark == .pompidou {
                    // The coloured pipes: blue for air, green for water, yellow for electricity, red for people
                    LandmarkShape(landmark: landmark, part: .extra).stroke(Color(hex: 0x3FAE5A), lineWidth: 2)
                    LandmarkShape(landmark: landmark, part: .extra2).fill(Color(hex: 0xE03131))
                }
                if landmark == .grandRex {
                    GeometryReader { g in
                        let k = min(g.size.width / 70, g.size.height / 90)
                        let ox = (g.size.width - 70 * k) / 2, oy = g.size.height - 90 * k
                        VStack(spacing: 0) {
                            ForEach(Array("REX"), id: \.self) { c in
                                Text(String(c)).font(.system(size: 7 * k, weight: .black)).foregroundStyle(.white)
                            }
                        }
                        .position(x: ox + 35 * k, y: oy + 30 * k)
                    }
                }
            }
            .aspectRatio(landmark.size.width / landmark.size.height, contentMode: .fit)
        }
    }
}

/// The Hollywood sign on its hill: white letters following the slope, as on Mount Lee.
private struct HollywoodSign: View {
    let hill: Color
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .topLeading) {
                LandmarkShape(landmark: .hollywood, part: .body).fill(hill)
                ForEach(Array("HOLLYWOOD".enumerated()), id: \.offset) { i, c in
                    // Along the hill: a gentle curve, highest near the summit, a little jitter like the real sign
                    let x = 0.14 + CGFloat(i) * 0.09
                    let y = 0.36 + pow(x - 0.55, 2) * 0.55 + CGFloat([0, 0.01, -0.008, 0.006, 0, -0.01, 0.008, 0, 0.01][i])
                    let letter = Text(String(c)).font(.system(size: h * 0.24, weight: .black)).fontWidth(.condensed)
                    ZStack {
                        // The glow of the bulbs
                        letter.foregroundStyle(Color(hex: 0xFFD98A)).blur(radius: h * 0.025).opacity(0.9)
                        letter.foregroundStyle(Color(hex: 0xFFE9B8).opacity(0.25))
                        // The bulbs: a grid of dots seen only through the letter
                        BulbGrid(step: max(2.2, h * 0.028), color: Color(hex: 0xFFF6DC))
                            .frame(width: h * 0.22, height: h * 0.3)
                            .mask(letter)
                    }
                    .position(x: w * x, y: h * y)
                }
            }
        }
        .aspectRatio(Landmark.hollywood.size.width / Landmark.hollywood.size.height, contentMode: .fit)
    }
}

struct LandmarkShape: Shape {
    enum Part { case body, details, accent, extra, extra2 }
    let landmark: Landmark
    let part: Part

    func path(in r: CGRect) -> Path {
        let box = landmark.size
        let k = min(r.width / box.width, r.height / box.height)
        let ox = r.minX + (r.width - box.width * k) / 2, oy = r.maxY - box.height * k
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: ox + x * k, y: oy + y * k) }
        func rect(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> CGRect {
            CGRect(x: ox + x0 * k, y: oy + y0 * k, width: (x1 - x0) * k, height: (y1 - y0) * k)
        }
        func poly(_ pts: [(CGFloat, CGFloat)]) -> Path {
            var q = Path()
            q.addLines(pts.map { p($0.0, $0.1) })
            q.closeSubpath()
            return q
        }
        /// Half an ellipse standing on y (a dome), as a closed shape.
        func dome(_ cx: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
            var q = Path()
            q.move(to: p(cx - rx, y))
            q.addCurve(to: p(cx, y - ry), control1: p(cx - rx, y - ry * 0.55), control2: p(cx - rx * 0.55, y - ry))
            q.addCurve(to: p(cx + rx, y), control1: p(cx + rx * 0.55, y - ry), control2: p(cx + rx, y - ry * 0.55))
            q.closeSubpath()
            return q
        }
        /// A round-topped (or pointed) opening from x0 to x1, its top at y0, down to y1.
        func archway(_ x0: CGFloat, _ x1: CGFloat, _ y0: CGFloat, _ y1: CGFloat, pointed: Bool = false) -> Path {
            var q = Path()
            let cx = (x0 + x1) / 2, rx = (x1 - x0) / 2
            q.move(to: p(x0, y1))
            q.addLine(to: p(x0, y0 + rx))
            if pointed {
                q.addQuadCurve(to: p(cx, y0), control: p(x0, y0 + rx * 0.2))
                q.addQuadCurve(to: p(x1, y0 + rx), control: p(x1, y0 + rx * 0.2))
            } else {
                q.addArc(center: p(cx, y0 + rx), radius: rx * k, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            }
            q.addLine(to: p(x1, y1))
            q.closeSubpath()
            return q
        }
        /// A thick line as a filled shape (spars, trunks).
        func bar(_ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat), _ width: CGFloat) -> Path {
            let dx = b.0 - a.0, dy = b.1 - a.1, len = max(0.001, sqrt(dx * dx + dy * dy))
            let nx = -dy / len * width / 2, ny = dx / len * width / 2
            return poly([(a.0 + nx, a.1 + ny), (b.0 + nx, b.1 + ny), (b.0 - nx, b.1 - ny), (a.0 - nx, a.1 - ny)])
        }

        var path = Path()
        switch (landmark, part) {

        // MARK: Eiffel Tower (bolder legs, so it reads at story size)
        case (.eiffel, .body):
            let right: [(CGFloat, CGFloat)] = [(60, 100), (46.5, 76), (52, 76), (52, 71), (44.5, 71), (38.5, 46), (41, 46),
                                               (41, 42.5), (36.2, 42.5), (32.4, 11), (32.6, 8), (31, 6.5), (30.5, 0)]
            var q = Path()
            q.move(to: p(30, 0))
            for pt in right.reversed().dropFirst() { q.addLine(to: p(pt.0, pt.1)) }
            q.addLine(to: p(60, 100))
            q.addLine(to: p(45.5, 100))
            q.addQuadCurve(to: p(14.5, 100), control: p(30, 70))
            for pt in right { q.addLine(to: p(60 - pt.0, pt.1)) }
            q.closeSubpath()
            path.addPath(q)
        case (.eiffel, .details):
            for (y0, y1, l0, l1) in [(76.0, 96.0, 12.0, 5.0), (46.0, 71.0, 18.5, 15.5), (12.0, 42.0, 26.5, 24.5)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                let steps = 4
                for i in 0..<steps {
                    let a = y0 + (y1 - y0) * CGFloat(i) / CGFloat(steps), b = y0 + (y1 - y0) * CGFloat(i + 1) / CGFloat(steps)
                    let la = l0 + (l1 - l0) * CGFloat(i) / CGFloat(steps), lb = l0 + (l1 - l0) * CGFloat(i + 1) / CGFloat(steps)
                    for side in [false, true] {
                        let xa = side ? 60 - la : la, xb = side ? 60 - lb : lb
                        let ia = side ? xa - 4 : xa + 4, ib = side ? xb - 4 : xb + 4
                        path.move(to: p(xa, a)); path.addLine(to: p(ib, b))
                        path.move(to: p(ia, a)); path.addLine(to: p(xb, b))
                    }
                }
            }
            path.move(to: p(8, 73.5)); path.addLine(to: p(52, 73.5))
            path.move(to: p(19, 44.5)); path.addLine(to: p(41, 44.5))

        // MARK: Arc de Triomphe
        case (.arc, .body):
            path.addRect(rect(-1.5, 0, 71.5, 7))
            path.addRect(rect(0, 7, 70, 60))
            path.addPath(archway(24, 46, 22, 60))
        case (.arc, .details):
            path.move(to: p(0, 12)); path.addLine(to: p(70, 12))
            path.move(to: p(0, 40)); path.addLine(to: p(24, 40))
            path.move(to: p(46, 40)); path.addLine(to: p(70, 40))
            path.addRect(rect(5, 17, 19, 35))
            path.addRect(rect(51, 17, 65, 35))

        // MARK: Notre-Dame, west front (1 unit ≈ 1 m): towers 69 m with flat tops, the open gallery between them
        // at 43 m, the rose window, the Gallery of Kings, three portals, and the rebuilt spire (96 m) behind
        case (.notreDame, .body):
            // The spire, thin and very tall, behind the middle
            path.addPath(poly([(20.6, 58), (21.6, 6), (22.4, 6), (23.4, 58)]))
            path.addRect(rect(21.75, 1.5, 22.25, 6)); path.addRect(rect(20.8, 3, 23.2, 3.6))
            path.addRect(rect(1.5, 57, 42.5, 100))                        // the front up to the gallery
            path.addRect(rect(1.5, 31, 15.5, 57)); path.addRect(rect(28.5, 31, 42.5, 57))   // the two towers
            path.addRect(rect(1, 30, 16, 32)); path.addRect(rect(28, 30, 43, 32))           // their flat tops
            for x in [1.5, 14.3, 28.5, 41.3] as [CGFloat] { path.addRect(rect(x, 28.5, x + 1.2, 30)) }
            // Openings: tall twin lancets in the belfries, the open gallery, the rose, the side windows, the portals
            for x in [3.5, 9.2, 30.5, 36.2] as [CGFloat] { path.addPath(archway(x, x + 4.3, 36, 54, pointed: true)) }
            for i in 0..<9 { let x = 15.9 + CGFloat(i) * 1.38; path.addPath(archway(x, x + 0.9, 57.6, 61.5)) }
            path.addEllipse(in: rect(17.2, 64.5, 26.8, 74.1))
            for x in [3.2, 9.0, 30.2, 36.0] as [CGFloat] { path.addPath(archway(x, x + 4.8, 63, 74, pointed: true)) }
            path.addPath(archway(16.5, 27.5, 82, 100, pointed: true))
            path.addPath(archway(4.5, 12.5, 85, 100, pointed: true))
            path.addPath(archway(31.5, 39.5, 85, 100, pointed: true))
        case (.notreDame, .details):
            // The Gallery of Kings: a band of niches across the front
            path.move(to: p(1.5, 76.5)); path.addLine(to: p(42.5, 76.5))
            path.move(to: p(1.5, 80.5)); path.addLine(to: p(42.5, 80.5))
            for i in 0..<28 { let x = 2.2 + CGFloat(i) * 1.45; path.move(to: p(x, 77)); path.addLine(to: p(x, 80)) }
            path.move(to: p(1.5, 62)); path.addLine(to: p(42.5, 62))
            // The four buttresses
            for x in [1.5, 15.5, 28.5, 42.5] as [CGFloat] { path.move(to: p(x, 57)); path.addLine(to: p(x, 100)) }
            // The rose's spokes
            for i in 0..<8 {
                let a = Double(i) * .pi / 4
                path.move(to: p(22, 69.3)); path.addLine(to: p(22 + CGFloat(cos(a)) * 4.8, 69.3 + CGFloat(sin(a)) * 4.8))
            }

        // MARK: Sacré-Cœur
        case (.sacreCoeur, .body):
            path.addRect(rect(8, 56, 84, 80))
            path.addRect(rect(33, 36, 59, 56))
            path.addPath(dome(46, 36, 14, 17))
            path.addRect(rect(44, 11, 48, 20))
            path.addPath(dome(46, 11, 2.6, 4))
            for cx in [18.0, 74.0] as [CGFloat] {
                path.addRect(rect(cx - 6, 47, cx + 6, 56))
                path.addPath(dome(cx, 47, 6.5, 8))
                path.addRect(rect(cx - 0.8, 36, cx + 0.8, 39.5))
            }
            path.addRect(rect(84, 24, 91, 80))
            path.addPath(dome(87.5, 24, 3.5, 6))
            for x in [24.0, 42.0, 60.0] as [CGFloat] { path.addPath(archway(x, x + 8, 66, 80)) }
        case (.sacreCoeur, .details):
            for x in [36.0, 41.0, 46.0, 51.0, 56.0] as [CGFloat] { path.move(to: p(x, 40)); path.addLine(to: p(x, 54)) }
            path.move(to: p(8, 60)); path.addLine(to: p(84, 60))

        // MARK: Louvre Pyramid
        case (.louvre, .body):
            path.addPath(poly([(0, 50), (45, 0), (90, 50)]))
        case (.louvre, .details):
            for i in 1..<8 {
                let bx = 90 * CGFloat(i) / 8
                let up = (90 - bx) / 90
                path.move(to: p(bx, 50)); path.addLine(to: p(bx + 45 * up, 50 - 50 * up))
                let down = bx / 90
                path.move(to: p(bx, 50)); path.addLine(to: p(bx - 45 * down, 50 - 50 * down))
            }

        // MARK: Panthéon
        case (.pantheon, .body):
            path.addRect(rect(4, 60, 76, 85))
            path.addPath(poly([(2, 61), (40, 47), (78, 61)]))
            path.addRect(rect(24, 31, 56, 50))
            path.addPath(dome(40, 31, 15, 15))
            path.addRect(rect(38, 10, 42, 17))
            path.addPath(dome(40, 10, 2.5, 3.5))
            for x in stride(from: 8.0, to: 72.0, by: 8.0) { path.addRect(rect(CGFloat(x) + 2.5, 63, CGFloat(x) + 5.5, 85)) }
            for x in stride(from: 26.0, to: 54.0, by: 5.0) { path.addRect(rect(CGFloat(x) + 1.5, 34, CGFloat(x) + 3.2, 49)) }
        case (.pantheon, .details):
            path.move(to: p(24, 33)); path.addLine(to: p(56, 33))

        // MARK: Opéra Garnier: the façade, its green copper dome, the stage roof behind with Apollo on top
        case (.opera, .body):
            path.addPath(poly([(30, 28), (50, 10), (70, 28)]))            // the stage house roof, behind
            path.addEllipse(in: rect(48.3, 4.5, 51.7, 8.5))                // Apollo and his lyre
            path.addRect(rect(49.4, 8, 50.6, 11))
            path.addRect(rect(0, 28, 100, 62))
            path.addRect(rect(-1, 26, 101, 29))
            path.addRect(rect(1, 20, 8, 26)); path.addRect(rect(92, 20, 99, 26))     // the gilded groups at the corners
            path.addEllipse(in: rect(2.5, 15, 6.5, 20)); path.addEllipse(in: rect(93.5, 15, 97.5, 20))
            for i in 0..<7 { let x = 10 + CGFloat(i) * 12; path.addPath(archway(x, x + 8, 47, 62)) }
            for i in 0..<7 { let x = 11 + CGFloat(i) * 12; path.addEllipse(in: rect(x, 33, x + 6, 39)) }
        case (.opera, .details):
            path.move(to: p(0, 43)); path.addLine(to: p(100, 43))
            path.move(to: p(0, 31)); path.addLine(to: p(100, 31))
        case (.opera, .accent):
            path.addPath(dome(50, 28, 13, 9))
            path.addRect(rect(48.6, 16.5, 51.4, 19.5))

        // MARK: Moulin Rouge: the red mill with shorter, lattice sails
        case (.moulinRouge, .body):
            path.addRect(rect(8, 52, 62, 90))
            path.addRect(rect(6, 50, 64, 53))
            for i in 0..<5 { let x = 12 + CGFloat(i) * 10; path.addRect(rect(x, 58, x + 5, 66)) }
            path.addRect(rect(26, 74, 44, 90))
        case (.moulinRouge, .details):
            path.move(to: p(8, 70)); path.addLine(to: p(62, 70))
        case (.moulinRouge, .accent):
            path.addPath(poly([(24, 52), (27, 30), (43, 30), (46, 52)]))
            path.addPath(poly([(25, 31), (35, 21), (45, 31)]))
            let c = (CGFloat(35), CGFloat(30))
            for angle in [40.0, 130.0, 220.0, 310.0] {
                let a = angle * .pi / 180
                let dx = CGFloat(cos(a)), dy = CGFloat(sin(a)), nx = -dy, ny = dx
                func at(_ d: CGFloat, _ s: CGFloat) -> (CGFloat, CGFloat) { (c.0 + dx * d + nx * s, c.1 + dy * d + ny * s) }
                path.addPath(bar(at(0, 0), at(21, 0), 1.2))
                // The sail: a frame of slats on one side of the spar
                for j in 0..<5 {
                    let d = 8 + CGFloat(j) * 3.2
                    path.addPath(bar(at(d, 0), at(d, 4.5), 0.9))
                }
                path.addPath(bar(at(8, 4.5), at(21, 4.5), 0.9))
            }
            path.addEllipse(in: rect(33, 28, 37, 32))

        // MARK: Les Invalides
        case (.invalides, .body):
            path.addRect(rect(0, 64, 70, 95))
            path.addPath(poly([(20, 64), (35, 57), (50, 64)]))
            path.addRect(rect(17, 44, 53, 58))
            path.addPath(dome(35, 44, 18, 21))
            path.addRect(rect(33, 13, 37, 23))
            path.addPath(poly([(33.5, 13), (35, 0), (36.5, 13)]))
            for i in 0..<5 { let x = 4 + CGFloat(i) * 14; path.addPath(archway(x, x + 6, 72, 86)) }
        case (.invalides, .details):
            for dx in [-12.0, -6.0, 0.0, 6.0, 12.0] as [CGFloat] {
                path.move(to: p(35 + dx, 44)); path.addQuadCurve(to: p(35 + dx * 0.25, 24), control: p(35 + dx * 1.1, 30))
            }

        // MARK: Tour Montparnasse
        case (.montparnasse, .body):
            path.addPath(poly([(3, 100), (3, 3), (15, 0), (27, 3), (27, 100)]))
        case (.montparnasse, .details):
            for y in stride(from: 8.0, to: 98.0, by: 4.5) { path.move(to: p(4, CGFloat(y))); path.addLine(to: p(26, CGFloat(y))) }
            path.move(to: p(15, 2)); path.addLine(to: p(15, 100))

        // MARK: Grand Palais
        case (.grandPalais, .body):
            path.addRect(rect(0, 32, 100, 55))
            path.addPath(dome(50, 32, 30, 20))
            path.addRect(rect(49.5, 5, 50.5, 12))
            path.addPath(poly([(46, 6), (50, 2), (54, 6)]))
            for x in [4.0, 92.0] as [CGFloat] { path.addRect(rect(x, 22, x + 4, 32)); path.addEllipse(in: rect(x - 1, 17, x + 5, 23)) }
            for i in 0..<11 { let x = 4 + CGFloat(i) * 8.6; path.addRect(rect(x + 2, 38, x + 4.5, 55)) }
        case (.grandPalais, .details):
            for dx in [-20.0, -10.0, 0.0, 10.0, 20.0] as [CGFloat] {
                path.move(to: p(50 + dx, 32)); path.addLine(to: p(50 + dx * 0.4, 13))
            }
            path.move(to: p(24, 24)); path.addQuadCurve(to: p(76, 24), control: p(50, 14))

        // MARK: Pont Alexandre III: one wide arch, gilded Pegasus on its columns, lamps along the deck
        case (.alexandreIII, .body):
            path.addRect(rect(0, 26, 100, 31))
            var arch = Path()
            arch.move(to: p(8, 31)); arch.addLine(to: p(92, 31))
            arch.addLine(to: p(92, 34)); arch.addQuadCurve(to: p(8, 34), control: p(50, 25))
            arch.closeSubpath()
            path.addPath(arch)
            path.addRect(rect(0, 31, 8, 45)); path.addRect(rect(92, 31, 100, 45))
            for x in [1.5, 92.5] as [CGFloat] { path.addRect(rect(x, 6, x + 6, 26)); path.addRect(rect(x - 1, 4, x + 7, 7)) }
            for i in 0..<5 { let x = 20 + CGFloat(i) * 15; path.addRect(rect(x - 0.4, 20, x + 0.4, 26)) }
        case (.alexandreIII, .details):
            for i in 0..<13 { let x = 12 + CGFloat(i) * 6.2; path.move(to: p(x, 26)); path.addLine(to: p(x, 30)) }
        case (.alexandreIII, .accent):
            for x in [4.5, 95.5] as [CGFloat] {
                path.addEllipse(in: rect(x - 3, -1, x + 3, 4))
                path.addPath(poly([(x - 5, 1), (x, -3), (x + 5, 1), (x, 2)]))
            }
            for i in 0..<5 { let x = 20 + CGFloat(i) * 15; path.addEllipse(in: rect(x - 1.3, 18, x + 1.3, 20.6)) }

        // MARK: Pont Neuf: seven round arches and the little half-moon balconies
        case (.pontNeuf, .body):
            path.addRect(rect(0, 6, 100, 30))
            path.addRect(rect(-1, 4, 101, 7))
            for i in 0..<7 {
                let x = 2 + CGFloat(i) * 14
                path.addPath(archway(x, x + 11, 13, 30))
                if i > 0 { path.addPath(dome(x - 1.5, 4, 3, 3)) }       // the balconies over each pier
            }
        case (.pontNeuf, .details):
            for i in 0..<7 { let x = 2 + CGFloat(i) * 14; path.addRect(rect(x + 11, 10, x + 14, 30)) }

        // MARK: Centre Pompidou: a glass box wrapped in its pipes and the escalator tube
        case (.pompidou, .body):
            path.addRect(rect(0, 4, 100, 50))
        case (.pompidou, .details):
            for i in 1..<10 { let x = CGFloat(i) * 10; path.move(to: p(x, 4)); path.addLine(to: p(x, 50)) }
            for y in [12.0, 21.0, 30.0, 39.0] as [CGFloat] { path.move(to: p(0, y)); path.addLine(to: p(100, y)) }
            for i in 0..<10 {
                let x = CGFloat(i) * 10
                path.move(to: p(x, 4)); path.addLine(to: p(x + 10, 12))
                path.move(to: p(x + 10, 4)); path.addLine(to: p(x, 12))
            }
        case (.pompidou, .accent):
            for x in [8.0, 30.0, 64.0, 86.0] as [CGFloat] { path.addRect(rect(x, 0, x + 3.4, 50)) }
            path.addEllipse(in: rect(6.5, -2, 12.5, 3)); path.addEllipse(in: rect(84.5, -2, 90.5, 3))
        case (.pompidou, .extra):
            for x in [20.0, 48.0, 75.0] as [CGFloat] { path.move(to: p(x, 4)); path.addLine(to: p(x, 50)) }
        case (.pompidou, .extra2):
            // The escalator in its glass tube, zigzagging up the façade
            path.addPath(bar((6, 46), (40, 36), 2.6)); path.addPath(bar((40, 36), (6, 26), 2.6))
            path.addPath(bar((6, 26), (40, 16), 2.6)); path.addPath(bar((40, 16), (6, 7), 2.6))

        // MARK: Concorde Obelisk, with its gold cap, and a lamp post
        case (.obelisk, .body):
            path.addRect(rect(6, 84, 24, 100))
            path.addRect(rect(8, 80, 22, 84))
            path.addPath(poly([(10, 80), (11.2, 10), (18.8, 10), (20, 80)]))
            path.addRect(rect(27, 50, 28.2, 100))
            path.addEllipse(in: rect(25.5, 46, 29.7, 51))
        case (.obelisk, .details):
            for y in stride(from: 16.0, to: 78.0, by: 6.0) { path.move(to: p(13, CGFloat(y))); path.addLine(to: p(17, CGFloat(y))) }
        case (.obelisk, .accent):
            path.addPath(poly([(11.2, 10), (15, 2), (18.8, 10)]))

        // MARK: Grande Arche, La Défense: a hollow cube with its "cloud" canopy
        case (.grandeArche, .body):
            path.addRect(rect(0, 4, 80, 80))
            path.addRect(rect(13, 17, 67, 80))
        case (.grandeArche, .details):
            for i in 1..<6 { let y = 4 + CGFloat(i) * 2.2; path.move(to: p(0, y)); path.addLine(to: p(80, y)) }
            path.move(to: p(20, 52)); path.addQuadCurve(to: p(60, 52), control: p(40, 44))
            path.addQuadCurve(to: p(20, 52), control: p(40, 58))

        // MARK: Musée d'Orsay: the old station, its glass roof and the two great clocks
        case (.orsay, .body):
            path.addRect(rect(0, 22, 100, 55))
            path.addPath(dome(50, 22, 40, 12))
            for x in [2.0, 80.0] as [CGFloat] { path.addRect(rect(x, 10, x + 18, 22)); path.addPath(dome(x + 9, 10, 9, 4)) }
            for x in [11.0, 89.0] as [CGFloat] { path.addEllipse(in: rect(x - 5.5, 11, x + 5.5, 22)) }    // the clocks, seen through
            for i in 0..<5 { let x = 26 + CGFloat(i) * 10; path.addPath(archway(x, x + 7, 36, 55)) }
        case (.orsay, .details):
            for x in [11.0, 89.0] as [CGFloat] {
                path.move(to: p(x, 16.5)); path.addLine(to: p(x, 13))
                path.move(to: p(x, 16.5)); path.addLine(to: p(x + 2.5, 16.5))
            }
            path.move(to: p(0, 30)); path.addLine(to: p(100, 30))

        // MARK: July Column, Bastille: the column and the gilded Génie de la Liberté
        case (.bastille, .body):
            path.addRect(rect(4, 86, 26, 100))
            path.addRect(rect(7, 78, 23, 86))
            path.addRect(rect(11.5, 20, 18.5, 78))
            path.addRect(rect(9.5, 17, 20.5, 20))
        case (.bastille, .details):
            for y in stride(from: 26.0, to: 76.0, by: 7.0) { path.move(to: p(11.5, CGFloat(y))); path.addLine(to: p(18.5, CGFloat(y))) }
        case (.bastille, .accent):
            // The Génie on one foot, wings spread, torch held up
            path.addEllipse(in: rect(13.5, 6, 16.5, 9.5))
            path.addPath(poly([(13.5, 9.5), (16.5, 9.5), (16, 17), (14, 17)]))
            path.addPath(poly([(14, 11), (6, 6), (9, 12)]))
            path.addPath(poly([(16, 11), (24, 6), (21, 12)]))
            path.addPath(bar((16, 10), (19, 2), 0.9))
            path.addEllipse(in: rect(18, 0, 20.6, 2.6))

        // MARK: Le Grand Rex: the art-deco tower with its red REX sign
        case (.grandRex, .body):
            path.addRect(rect(0, 56, 70, 90))
            path.addRect(rect(22, 40, 48, 56))
            path.addRect(rect(26, 28, 44, 40))
            path.addRect(rect(30, 16, 40, 28))
            path.addRect(rect(33.5, 6, 36.5, 16))
            path.addRect(rect(34.6, 0, 35.4, 6))
            for i in 0..<6 { let x = 4 + CGFloat(i) * 11; path.addRect(rect(x, 62, x + 6, 70)) }
        case (.grandRex, .details):
            for y in [44.0, 48.0, 52.0, 32.0, 36.0, 20.0, 24.0] as [CGFloat] { path.move(to: p(22, y)); path.addLine(to: p(48, y)) }
        case (.grandRex, .accent):
            path.addRect(rect(31.5, 18, 38.5, 42))                       // the vertical REX sign
            path.addRect(rect(6, 74, 64, 80))                            // the marquee
            for i in 0..<15 { let x = 7.5 + CGFloat(i) * 3.9; path.addEllipse(in: rect(x - 0.6, 80.5, x + 0.6, 81.7)) }

        // MARK: Paris rooftops
        case (.rooftops, .body):
            var x: CGFloat = 0
            var i = 0
            let widths: [CGFloat] = [16, 12, 18, 14, 11, 17, 12]
            let tops: [CGFloat] = [14, 18, 10, 16, 20, 12, 17]
            while x < 100 {
                let bw = widths[i % widths.count], top = tops[i % tops.count]
                path.addPath(poly([(x, 40), (x, top + 4), (x + 2, top), (x + bw - 2, top), (x + bw, top + 4), (x + bw, 40)]))
                path.addRect(rect(x + bw * 0.25, top - 5, x + bw * 0.25 + 2.5, top))
                path.addRect(rect(x + bw * 0.62, top - 4, x + bw * 0.62 + 2, top))
                x += bw; i += 1
            }
        case (.rooftops, .details):
            var x: CGFloat = 0
            var i = 0
            let widths: [CGFloat] = [16, 12, 18, 14, 11, 17, 12]
            let tops: [CGFloat] = [14, 18, 10, 16, 20, 12, 17]
            while x < 100 {
                let bw = widths[i % widths.count], top = tops[i % tops.count]
                var y = top + 8
                var n = i
                while y < 37 {
                    var wx = x + 2.5
                    while wx < x + bw - 3 {
                        n = (n * 7 + 3) % 11
                        if n % 3 != 0 { path.addRect(rect(wx, y, wx + 2, y + 3)) }   // not every window is lit
                        wx += 4.5
                    }
                    y += 7
                }
                x += bw; i += 1
            }

        // MARK: Péniche: a Paris barge with its wheelhouse and plants on deck
        case (.peniche, .body):
            var hull = Path()
            hull.move(to: p(0, 12)); hull.addLine(to: p(100, 12)); hull.addQuadCurve(to: p(94, 22), control: p(99, 20))
            hull.addLine(to: p(5, 22)); hull.addQuadCurve(to: p(0, 12), control: p(1, 19))
            hull.closeSubpath()
            path.addPath(hull)
            path.addRect(rect(18, 6, 74, 12))
            path.addRect(rect(80, 2, 92, 12))
            path.addRect(rect(85.5, -2, 86.5, 2))
            for i in 0..<9 { let x = 22 + CGFloat(i) * 6; path.addEllipse(in: rect(x - 1.8, 3.2, x + 1.8, 6.4)) }   // pots on the roof
        case (.peniche, .details):
            path.move(to: p(2, 15)); path.addLine(to: p(98, 15))
        case (.peniche, .accent):
            for i in 0..<8 { let x = 21 + CGFloat(i) * 6.6; path.addRect(rect(x, 7.5, x + 3.6, 10.5)) }
            path.addRect(rect(82, 4, 90, 8))

        // MARK: Palm tree
        case (.palmTree, .body):
            var trunk = Path()
            trunk.move(to: p(24, 100)); trunk.addQuadCurve(to: p(28, 22), control: p(16, 60))
            trunk.addLine(to: p(31, 22)); trunk.addQuadCurve(to: p(29, 100), control: p(21, 60))
            trunk.closeSubpath()
            path.addPath(trunk)
            for (angle, len) in [(-160.0, 26.0), (-130.0, 24.0), (-95.0, 18.0), (-60.0, 24.0), (-25.0, 26.0), (5.0, 20.0), (175.0, 20.0)] {
                let a = angle * .pi / 180
                let tip = (29.5 + CGFloat(cos(a)) * CGFloat(len), 22 + CGFloat(sin(a)) * CGFloat(len) + CGFloat(len) * 0.35)
                var frond = Path()
                frond.move(to: p(29.5, 21))
                frond.addQuadCurve(to: p(tip.0, tip.1), control: p(29.5 + CGFloat(cos(a)) * CGFloat(len) * 0.6, 21 + CGFloat(sin(a)) * CGFloat(len) * 0.6 - 4))
                frond.addQuadCurve(to: p(29.5, 23.5), control: p(29.5 + CGFloat(cos(a)) * CGFloat(len) * 0.5, 21 + CGFloat(sin(a)) * CGFloat(len) * 0.5 + 3))
                frond.closeSubpath()
                path.addPath(frond)
            }
        case (.palmTree, .details):
            for y in stride(from: 30.0, to: 98.0, by: 7.0) { path.move(to: p(22, CGFloat(y))); path.addLine(to: p(28, CGFloat(y) - 1)) }

        // MARK: Oscar statuette: a knight, arms crossed on a sword, on a film reel
        case (.oscar, .body):
            path.addEllipse(in: rect(10.3, 0, 15.7, 6.5))
            path.addRect(rect(11.8, 6, 14.2, 8.5))
            path.addPath(poly([(5.5, 9.5), (20.5, 9.5), (20.5, 13), (18.5, 17), (17.5, 31), (16, 45), (16.8, 62), (15.6, 74),
                               (10.4, 74), (9.2, 62), (10, 45), (8.5, 31), (7.5, 17), (5.5, 13)]))
            path.addRect(rect(6, 74, 20, 77))
            path.addRect(rect(3.5, 77, 22.5, 86))
            path.addRect(rect(2.5, 86, 23.5, 100))
        case (.oscar, .details):
            path.move(to: p(7.5, 14)); path.addLine(to: p(18, 24))      // the crossed arms
            path.move(to: p(18.5, 14)); path.addLine(to: p(8, 24))
            path.move(to: p(13, 24)); path.addLine(to: p(13, 72))       // the sword
            path.move(to: p(13, 46)); path.addLine(to: p(13, 73))
            for x in [6.5, 10.5, 15.5, 19.5] as [CGFloat] { path.addEllipse(in: rect(x - 1.2, 79.5, x + 1.2, 83.5)) }
            path.move(to: p(2.5, 92)); path.addLine(to: p(23.5, 92))

        // MARK: Palme d'or
        case (.palme, .body):
            path.addPath(poly([(16, 90), (19, 76), (41, 76), (44, 90)]))
            var stem = Path()
            stem.move(to: p(29, 77)); stem.addQuadCurve(to: p(32, 4), control: p(22, 40))
            stem.addLine(to: p(33.5, 4)); stem.addQuadCurve(to: p(31, 77), control: p(24, 40))
            stem.closeSubpath()
            path.addPath(stem)
            for i in 0..<9 {
                let t = CGFloat(i) / 9
                let sx = 29 + 3 * t * t - 8.4 * t * (1 - t), sy = 74 - 66 * t
                let len = 24 - 14 * t
                for side in [-1.0, 1.0] as [CGFloat] {
                    var leaf = Path()
                    let tipX = sx + side * len, tipY = sy - len * 0.55
                    leaf.move(to: p(sx, sy))
                    leaf.addQuadCurve(to: p(tipX, tipY), control: p(sx + side * len * 0.45, sy - len * 0.05))
                    leaf.addQuadCurve(to: p(sx, sy - 3.2), control: p(sx + side * len * 0.4, sy - len * 0.5))
                    leaf.closeSubpath()
                    path.addPath(leaf)
                }
            }
        case (.palme, .details):
            path.move(to: p(19, 80)); path.addLine(to: p(41, 80))

        // MARK: Red carpet
        case (.redCarpet, .body):
            path.addPath(poly([(42, 0), (58, 0), (88, 60), (12, 60)]))
        case (.redCarpet, .details):
            for i in 1..<6 { let y = CGFloat(i) * 10; path.move(to: p(42 - y * 0.5, y)); path.addLine(to: p(58 + y * 0.5, y)) }
        case (.redCarpet, .accent):
            for side in [-1.0, 1.0] as [CGFloat] {
                for i in 0..<4 {
                    let t = CGFloat(i) / 3, y = 6 + 50 * t, x = 50 + side * (12 + 32 * t)
                    let ph = 5 + 7 * t, pw = 0.8 + 0.8 * t
                    path.addRect(rect(x - pw, y - ph, x + pw, y))
                    path.addEllipse(in: rect(x - pw * 1.8, y - ph - pw * 2.4, x + pw * 1.8, y - ph + pw * 1.2))
                }
            }

        // MARK: The Cannes steps: 24 red-carpeted steps up to the Palais
        case (.cannesSteps, .body):
            for i in 0..<12 {
                let y = 60 - CGFloat(i) * 4.4, inset = CGFloat(i) * 2.2
                path.addRect(rect(14 + inset, y - 4.4, 86 - inset, y - 1.6))
            }
            path.addRect(rect(36, 0, 64, 7.2))
        case (.cannesSteps, .details):
            path.move(to: p(0, 60)); path.addLine(to: p(100, 60))
        case (.cannesSteps, .accent):
            for side in [-1.0, 1.0] as [CGFloat] {
                for i in 0..<5 {
                    let y = 58 - CGFloat(i) * 11, x = 50 + side * (34 - CGFloat(i) * 5.4)
                    path.addRect(rect(x - 0.9, y - 7, x + 0.9, y))
                    path.addEllipse(in: rect(x - 1.8, y - 9.5, x + 1.8, y - 6))
                }
            }

        // MARK: Yacht (a radar dome and an antenna, no more cross)
        case (.yacht, .body):
            var hull = Path()
            hull.move(to: p(0, 26)); hull.addLine(to: p(100, 24)); hull.addQuadCurve(to: p(88, 40), control: p(96, 36))
            hull.addLine(to: p(10, 40)); hull.addLine(to: p(4, 33)); hull.closeSubpath()
            path.addPath(hull)
            path.addPath(poly([(22, 26), (26, 16), (78, 16), (86, 24), (86, 26)]))
            path.addPath(poly([(34, 16), (38, 9), (70, 9), (74, 16)]))
            path.addPath(poly([(50, 9), (52, 4), (60, 4), (62, 9)]))
            path.addEllipse(in: rect(53, 0, 58, 4.5))
            path.addRect(rect(63, 1, 63.8, 9))
        case (.yacht, .details):
            path.move(to: p(6, 31)); path.addLine(to: p(96, 30))
        case (.yacht, .accent):
            for i in 0..<9 { let x = 30 + CGFloat(i) * 5.4; path.addRect(rect(x, 19, x + 3.8, 22)) }
            for i in 0..<5 { let x = 41 + CGFloat(i) * 5.4; path.addRect(rect(x, 11, x + 3.8, 14)) }
            path.addRect(rect(10, 34, 90, 35.5))

        // MARK: Hollywood hill
        case (.hollywood, .body):
            var hill = Path()
            hill.move(to: p(0, 40)); hill.addLine(to: p(0, 30))
            hill.addCurve(to: p(55, 8), control1: p(18, 22), control2: p(36, 8))
            hill.addCurve(to: p(100, 26), control1: p(72, 8), control2: p(88, 18))
            hill.addLine(to: p(100, 40)); hill.closeSubpath()
            path.addPath(hill)

        default:
            break
        }
        return path
    }
}

// MARK: - Month skies

/// Each month's sky behind the landmarks: dark at the top for the white text, bright on the horizon so the
/// dark silhouettes stand out, and the colour of lit windows.
struct MonthPalette {
    let top: Color
    let horizon: Color
    let silhouette: Color
    let window: Color

    static func of(_ month: Int) -> MonthPalette {
        switch month {
        case 1: return MonthPalette(top: Color(hex: 0x10102A), horizon: Color(hex: 0xB8925A), silhouette: Color(hex: 0x07070F), window: Color(hex: 0xFFD27A))
        case 2: return MonthPalette(top: Color(hex: 0x200818), horizon: Color(hex: 0xB0436A), silhouette: Color(hex: 0x12040C), window: Color(hex: 0xFFC2D4))
        case 3: return MonthPalette(top: Color(hex: 0x1D1238), horizon: Color(hex: 0xE08A5A), silhouette: Color(hex: 0x120A1E), window: Color(hex: 0xFFD27A))
        case 4: return MonthPalette(top: Color(hex: 0x2B1E46), horizon: Color(hex: 0xF0A6C0), silhouette: Color(hex: 0x1E1430), window: Color(hex: 0xFFF1C1))
        case 5: return MonthPalette(top: Color(hex: 0x0E2244), horizon: Color(hex: 0x5FB0D0), silhouette: Color(hex: 0x08142A), window: Color(hex: 0xFFE29A))
        case 6: return MonthPalette(top: Color(hex: 0x1A1F4E), horizon: Color(hex: 0xF2A65A), silhouette: Color(hex: 0x141433), window: Color(hex: 0xFFE29A))
        case 7: return MonthPalette(top: Color(hex: 0x0A1034), horizon: Color(hex: 0xC2364A), silhouette: Color(hex: 0x05060F), window: Color(hex: 0xFFD27A))
        case 8: return MonthPalette(top: Color(hex: 0x3A1C3E), horizon: Color(hex: 0xFFB25C), silhouette: Color(hex: 0x2A0F24), window: Color(hex: 0xFFF1C1))
        case 9: return MonthPalette(top: Color(hex: 0x232044), horizon: Color(hex: 0xC98B5A), silhouette: Color(hex: 0x17142C), window: Color(hex: 0xFFD27A))
        case 10: return MonthPalette(top: Color(hex: 0x14060A), horizon: Color(hex: 0xD9581E), silhouette: Color(hex: 0x0B0306), window: Color(hex: 0xFFB347))
        case 11: return MonthPalette(top: Color(hex: 0x141C2C), horizon: Color(hex: 0x5E7FA8), silhouette: Color(hex: 0x0A0E16), window: Color(hex: 0xFFD8A0))
        default: return MonthPalette(top: Color(hex: 0x0B1530), horizon: Color(hex: 0x4A6A9A), silhouette: Color(hex: 0x050A16), window: Color(hex: 0xFFD27A))
        }
    }
}

// MARK: - Scenes

/// What stands at the bottom of a story page.
enum SceneKind: Hashable {
    case landmark(Landmark)
    /// The steps and the Palme d'or, a yacht on the bay, palm trees and photographers.
    case cannes
    /// The red carpet, the Oscar, the Hollywood sign and searchlights.
    case oscars
    /// Your cinema's front with its name, between Paris rooftops.
    case cinema(String)
}

/// A full background: the month's sky and decoration, and a scene standing on the bottom edge.
struct StoryScene: View {
    let month: Int
    let kind: SceneKind
    /// For the cinema scene: the posters on its front (`Store.facadePosters`).
    var posters: [Image] = []
    /// Off: frames without a real poster stay empty (an invitation shows only its own film).
    var drawnPosters = true
    /// The Eiffel Tower lit up, sparkling, with its lighthouse beam turning; `still` stops the beam, for a picture.
    var lighthouse = false
    /// The month on the ground and in the air, over Paris (`SeasonGround`, `SeasonFall`).
    var seasons = false
    var still = false

    var body: some View {
        let pal = MonthPalette.of(month)
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [pal.top, pal.top, pal.horizon], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [pal.horizon.opacity(0.9), .clear], center: UnitPoint(x: 0.5, y: 1), startRadius: 0, endRadius: h * 0.55)
                MonthLayer(month: month, rain: seasons && month == 11)
                if seasons && month == 1 && kind == .landmark(.arc) {
                    // Midnight on New Year's Eve: a darker sky, and fireworks over the Champs-Élysées
                    LinearGradient(colors: [Color(hex: 0x070B26).opacity(0.2), Color(hex: 0x0B1238).opacity(0.85), Color(hex: 0x1B2454).opacity(0.75)],
                                   startPoint: .top, endPoint: .bottom)
                    MidnightFireworks(still: still)
                }
                switch kind {
                case .landmark(let l): landmarkScene(l, pal, w, h)
                case .cannes: cannesScene(pal, w, h)
                case .oscars: oscarsScene(pal, w, h)
                case .cinema(let name): cinemaScene(name, pal, w, h)
                }
                if seasons && kind != .cannes && kind != .oscars {
                    SeasonGround(month: month, reflect: { if case .landmark(let l) = kind, !l.isBridge { return l } else { return nil } }())
                    SeasonFall(month: month, still: still)
                }
            }
            .frame(width: w, height: h)
            .clipped()
        }
    }

    /// Distant rooftops in haze, the landmark, then nearer rooftops; bridges stand on the Seine instead.
    @ViewBuilder
    private func landmarkScene(_ l: Landmark, _ pal: MonthPalette, _ w: CGFloat, _ h: CGFloat) -> some View {
        if l.isBridge {
            let water = h * 0.15
            ZStack(alignment: .bottom) {
                rooftopsRow(pal.silhouette.opacity(0.5), pal.window.opacity(0.25), height: h * 0.16, w: w)
                    .padding(.bottom, water + h * 0.03)
                SeineWater(palette: pal, height: water, reflect: l, w: w)
                LandmarkView(landmark: l, color: pal.silhouette, detail: pal.window.opacity(0.55))
                    .frame(width: w * 1.04, height: h * 0.3, alignment: .bottom)
                    .padding(.bottom, water - h * 0.3 * (l == .pontNeuf ? 0.25 : 0.2))
                LandmarkView(landmark: .peniche, color: pal.silhouette, detail: pal.window.opacity(0.5))
                    .frame(width: w * 0.42, height: h * 0.06, alignment: .bottom)
                    .offset(x: -w * 0.22)
                    .padding(.bottom, water * 0.42)
            }
            .frame(width: w, height: h, alignment: .bottom)
        } else {
            ZStack(alignment: .bottom) {
                rooftopsRow(pal.silhouette.opacity(0.45), pal.window.opacity(0.2), height: h * 0.16, w: w)
                    .padding(.bottom, h * 0.05)
                ZStack {
                    // A soft halo behind the landmark
                    Ellipse().fill(pal.horizon.opacity(0.55)).blur(radius: 30)
                        .frame(width: w * 0.8, height: h * 0.35)
                }
                .padding(.bottom, h * 0.08)
                // Kept below the page's text (which stops at 1/3 from the bottom): wide buildings narrower
                let lit = lighthouse && l == .eiffel
                LandmarkView(landmark: l, color: pal.silhouette, detail: lit ? Color(hex: 0xFFDE7A) : pal.window.opacity(0.55))
                    .frame(width: w * (l.size.width / l.size.height > 0.9 ? 0.56 : 0.7), height: h * 0.27, alignment: .bottom)
                    .shadow(color: Color(hex: 0xFFC94D).opacity(lit ? 0.9 : 0), radius: lit ? 18 : 0)
                    .padding(.bottom, h * 0.045)
                if lit { EiffelBeacon(height: h * 0.27, foot: h * 0.045, still: still) }
                rooftopsRow(pal.silhouette, pal.window.opacity(0.6), height: h * 0.075, w: w)
            }
            .frame(width: w, height: h, alignment: .bottom)
        }
    }

    private func cinemaScene(_ name: String, _ pal: MonthPalette, _ w: CGFloat, _ h: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            rooftopsRow(pal.silhouette.opacity(0.45), pal.window.opacity(0.2), height: h * 0.16, w: w)
                .padding(.bottom, h * 0.05)
            Ellipse().fill(pal.horizon.opacity(0.55)).blur(radius: 30).frame(width: w * 0.9, height: h * 0.3)
                .padding(.bottom, h * 0.1)
            CinemaFacade(name: name, color: pal.silhouette, window: pal.window, posters: posters, drawnPosters: drawnPosters)
                .frame(width: w * 0.76, height: h * 0.27, alignment: .bottom)
                .padding(.bottom, h * 0.04)
            PaparazziFlashes(points: [(0.12, 0.93), (0.88, 0.95)])
            rooftopsRow(pal.silhouette, pal.window.opacity(0.6), height: h * 0.05, w: w)
        }
        .frame(width: w, height: h, alignment: .bottom)
    }

    private func rooftopsRow(_ color: Color, _ windows: Color, height: CGFloat, w: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(0..<Int(ceil(w / (height * 2.5))) + 1, id: \.self) { _ in
                LandmarkView(landmark: .rooftops, color: color, detail: windows).frame(height: height)
            }
        }
        .frame(width: w, alignment: .leading)
        .clipped()
    }

    private func cannesScene(_ pal: MonthPalette, _ w: CGFloat, _ h: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            // The bay, glittering, with a yacht at anchor
            VStack(spacing: 0) {
                Spacer()
                LinearGradient(colors: [Color(hex: 0x3E9CC4), Color(hex: 0x0E3A5C)], startPoint: .top, endPoint: .bottom)
                    .frame(height: h * 0.24)
                    .overlay(Sparkles(count: 40, color: .white, seed: 5))
            }
            LandmarkView(landmark: .yacht).frame(width: w * 0.34, height: h * 0.08, alignment: .bottom)
                .offset(x: w * 0.3, y: -h * 0.19)
            // The Palais steps, the Palme above them in a golden glow
            Circle().fill(Color(hex: 0xFFD27A).opacity(0.5)).blur(radius: 26).frame(width: w * 0.5)
                .offset(y: -h * 0.36)
            LandmarkView(landmark: .palme).frame(width: w * 0.3, height: h * 0.19, alignment: .bottom)
                .offset(y: -h * 0.27)
            // La Croisette: the promenade along the bay, under the steps
            LinearGradient(colors: [pal.silhouette.opacity(0.85), pal.silhouette], startPoint: .top, endPoint: .bottom)
                .frame(height: h * 0.07)
            LandmarkView(landmark: .cannesSteps).frame(width: w * 0.86, height: h * 0.25, alignment: .bottom)
                .padding(.bottom, h * 0.03)
            PaparazziFlashes(points: [(0.1, 0.8), (0.2, 0.9), (0.86, 0.82), (0.93, 0.92), (0.14, 0.97), (0.8, 0.96), (0.27, 0.78), (0.73, 0.77)])
            LandmarkView(landmark: .palmTree, color: pal.silhouette).frame(width: w * 0.2, height: h * 0.42, alignment: .bottom)
                .offset(x: -w * 0.43)
            LandmarkView(landmark: .palmTree, color: pal.silhouette).frame(width: w * 0.17, height: h * 0.36, alignment: .bottom)
                .scaleEffect(x: -1).offset(x: w * 0.45)
        }
        .frame(width: w, height: h, alignment: .bottom)
    }

    private func oscarsScene(_ pal: MonthPalette, _ w: CGFloat, _ h: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            // Two searchlights crossing in the sky
            Searchlights().frame(width: w, height: h)
            // The hills go down to the ground under the sign
            Path { p in
                p.move(to: CGPoint(x: 0, y: h * 0.655))
                p.addQuadCurve(to: CGPoint(x: w, y: h * 0.655), control: CGPoint(x: w * 0.5, y: h * 0.6))
                p.addLine(to: CGPoint(x: w, y: h)); p.addLine(to: CGPoint(x: 0, y: h)); p.closeSubpath()
            }
            .fill(pal.silhouette)
            .frame(width: w, height: h)
            LandmarkView(landmark: .hollywood, color: pal.silhouette)
                .frame(width: w * 1.45, height: h * 0.2 * 1.45 / 1.1 * 0.76, alignment: .bottom)
                .padding(.bottom, h * 0.33)
            Circle().fill(Color(hex: 0xFFD27A).opacity(0.45)).blur(radius: 24).frame(width: w * 0.36)
                .offset(y: -h * 0.27)
            LandmarkView(landmark: .redCarpet).frame(width: w * 1.2, height: h * 0.25, alignment: .bottom)
            LandmarkView(landmark: .oscar).frame(width: w * 0.12, height: h * 0.24, alignment: .bottom)
                .offset(y: -h * 0.19)
            PaparazziFlashes(points: [(0.06, 0.82), (0.15, 0.93), (0.9, 0.8), (0.95, 0.91), (0.04, 0.98), (0.84, 0.97), (0.22, 0.86), (0.78, 0.88)])
        }
        .frame(width: w, height: h, alignment: .bottom)
    }
}

/// The Seine: a gradient from the sky's horizon, light ripples, and the bridge reflected and blurred.
private struct SeineWater: View {
    let palette: MonthPalette
    let height: CGFloat
    let reflect: Landmark
    let w: CGFloat

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [palette.horizon.opacity(0.85), palette.top], startPoint: .top, endPoint: .bottom)
            LandmarkView(landmark: reflect, color: palette.silhouette)
                .frame(width: w * 1.04, height: height * 1.6, alignment: .bottom)
                .scaleEffect(x: 1, y: -0.6, anchor: .top)
                .opacity(0.35).blur(radius: 1.5)
            Canvas { ctx, s in
                var seed: UInt64 = 41
                func rnd() -> CGFloat {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    return CGFloat(seed >> 40 & 0xFFFF) / 65535
                }
                for _ in 0..<60 {
                    let y = pow(rnd(), 1.4) * s.height, x = rnd() * s.width, len = 6 + rnd() * 22 * (1 - y / s.height * 0.5)
                    var line = Path()
                    line.move(to: CGPoint(x: x, y: y)); line.addLine(to: CGPoint(x: x + len, y: y))
                    ctx.stroke(line, with: .color(palette.window.opacity(0.18 + Double(rnd()) * 0.3)), lineWidth: 1)
                }
            }
        }
        .frame(width: w, height: height)
        .clipped()
    }
}

/// A grid of small round lights, used through a letter to make a sign of bulbs.
struct BulbGrid: View {
    let step: CGFloat
    let color: Color
    var body: some View {
        Canvas { ctx, s in
            var y = step / 2
            while y < s.height {
                var x = step / 2
                while x < s.width {
                    let r = step * 0.36
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(color))
                    x += step
                }
                y += step
            }
        }
    }
}

/// Camera flashes going off: a bright core, four rays and a glow.
struct PaparazziFlashes: View {
    /// Positions in the frame, from (0, 0) top left to (1, 1) bottom right.
    let points: [(CGFloat, CGFloat)]

    var body: some View {
        Canvas { ctx, s in
            for (i, pt) in points.enumerated() {
                let c = CGPoint(x: pt.0 * s.width, y: pt.1 * s.height)
                let r: CGFloat = [9, 6, 11, 7, 5, 8, 6, 10][i % 8]
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 2.2, y: c.y - r * 2.2, width: r * 4.4, height: r * 4.4)),
                         with: .radialGradient(Gradient(colors: [.white.opacity(0.55), .clear]), center: c, startRadius: 0, endRadius: r * 2.2))
                for (dx, dy, len) in [(1.0, 0.0, 2.6), (0.0, 1.0, 2.6), (0.7, 0.7, 1.3), (0.7, -0.7, 1.3)] as [(CGFloat, CGFloat, CGFloat)] {
                    var ray = Path()
                    ray.move(to: CGPoint(x: c.x - dx * r * len, y: c.y - dy * r * len))
                    ray.addLine(to: CGPoint(x: c.x + dx * r * len, y: c.y + dy * r * len))
                    ctx.stroke(ray, with: .color(.white.opacity(0.85)), lineWidth: 1.2)
                }
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.45, y: c.y - r * 0.45, width: r * 0.9, height: r * 0.9)), with: .color(.white))
            }
        }
        .allowsHitTesting(false)
    }
}

/// Two premiere searchlights sweeping up from behind the hills.
private struct Searchlights: View {
    var body: some View {
        Canvas { ctx, s in
            for (x, angle) in [(0.3, -18.0), (0.72, 22.0)] as [(CGFloat, Double)] {
                var beam = Path()
                let base = CGPoint(x: s.width * x, y: s.height * 0.8)
                let a = (angle - 90) * .pi / 180, spread = 0.07
                let len = s.height
                beam.move(to: base)
                beam.addLine(to: CGPoint(x: base.x + cos(a - spread) * len, y: base.y + sin(a - spread) * len))
                beam.addLine(to: CGPoint(x: base.x + cos(a + spread) * len, y: base.y + sin(a + spread) * len))
                beam.closeSubpath()
                ctx.fill(beam, with: .linearGradient(Gradient(colors: [.white.opacity(0.32), .clear]), startPoint: base,
                                                     endPoint: CGPoint(x: base.x + cos(a) * len * 0.8, y: base.y + sin(a) * len * 0.8)))
            }
        }
    }
}

/// Little glints on the water.
private struct Sparkles: View {
    let count: Int
    let color: Color
    let seed: UInt64
    var body: some View {
        Canvas { ctx, s in
            var sd = seed
            func rnd() -> CGFloat {
                sd = sd &* 6364136223846793005 &+ 1442695040888963407
                return CGFloat(sd >> 40 & 0xFFFF) / 65535
            }
            for _ in 0..<count {
                let x = rnd() * s.width, y = rnd() * s.height, len = 3 + rnd() * 10
                var line = Path()
                line.move(to: CGPoint(x: x, y: y)); line.addLine(to: CGPoint(x: x + len, y: y))
                ctx.stroke(line, with: .color(color.opacity(0.25 + Double(rnd()) * 0.45)), lineWidth: 1)
            }
        }
    }
}

/// The month's decoration over a page, faint enough to keep the text readable.
/// Drawn at fixed places, so the shared picture matches the screen.
struct MonthLayer: View {
    let month: Int
    /// November under the rain (`SeasonFall`): the leaves only, without the first flakes.
    var rain = false

    var body: some View {
        Canvas { ctx, s in
            var seed = UInt64(month * 7919 + 23)
            func rnd() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return CGFloat(seed >> 40 & 0xFFFF) / 65535
            }
            func glow(_ c: Color, _ o: Double, at p: CGPoint, _ radius: CGFloat) {
                ctx.fill(Path(CGRect(origin: .zero, size: s)), with: .radialGradient(
                    Gradient(colors: [c.opacity(o), .clear]), center: p, startRadius: 0, endRadius: radius))
            }
            func dots(_ n: Int, _ c: Color, _ size: ClosedRange<CGFloat>, _ o: ClosedRange<Double>) {
                for _ in 0..<n {
                    let r = size.lowerBound + rnd() * (size.upperBound - size.lowerBound)
                    let rect = CGRect(x: rnd() * s.width - r, y: rnd() * s.height - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(c.opacity(o.lowerBound + Double(rnd()) * (o.upperBound - o.lowerBound))))
                }
            }
            /// SF Symbols scattered and turned; y from 0 (top) to 1, `low` pushes them down the page.
            func symbols(_ name: String, _ n: Int, _ colors: [Color], _ size: ClosedRange<CGFloat>, _ o: ClosedRange<Double>,
                         turn: Double = 360, low: CGFloat = 1) {
                for i in 0..<n {
                    var img = ctx.resolve(Image(systemName: name))
                    img.shading = .color(colors[i % colors.count].opacity(o.lowerBound + Double(rnd()) * (o.upperBound - o.lowerBound)))
                    let w = size.lowerBound + rnd() * (size.upperBound - size.lowerBound)
                    let x = rnd() * s.width, y = (low == 1 ? rnd() : 1 - pow(rnd(), low)) * s.height * 0.94
                    ctx.drawLayer { l in
                        l.translateBy(x: x, y: y)
                        l.rotate(by: .degrees((Double(rnd()) - 0.5) * turn))
                        l.draw(img, in: CGRect(x: -w / 2, y: -w / 2, width: w, height: w))
                    }
                }
            }
            func emoji(_ e: String, _ n: Int, _ size: ClosedRange<CGFloat>, _ o: Double, low: CGFloat = 1) {
                for _ in 0..<n {
                    let w = size.lowerBound + rnd() * (size.upperBound - size.lowerBound)
                    let x = rnd() * s.width, y = (low == 1 ? rnd() : 1 - pow(rnd(), low)) * s.height * 0.9
                    ctx.drawLayer { l in
                        l.opacity = o
                        l.translateBy(x: x, y: y)
                        l.rotate(by: .degrees((Double(rnd()) - 0.5) * 50))
                        l.draw(Text(e).font(.system(size: w)), at: .zero)
                    }
                }
            }
            func confetti(_ n: Int, _ colors: [Color]) {
                for i in 0..<n {
                    let w = rnd() * 5 + 4, x = rnd() * s.width, y = rnd() * s.height
                    ctx.drawLayer { l in
                        l.translateBy(x: x, y: y)
                        l.rotate(by: .degrees(Double(rnd()) * 180))
                        l.fill(Path(roundedRect: CGRect(x: -w / 2, y: -w / 4, width: w, height: w / 2), cornerRadius: 1),
                               with: .color(colors[i % colors.count].opacity(0.45 + Double(rnd()) * 0.3)))
                    }
                }
            }
            func petals(_ n: Int, _ colors: [Color]) {
                for i in 0..<n {
                    let side = rnd() < 0.5 ? rnd() * 0.35 : 1 - rnd() * 0.35
                    let x = side * s.width, y = pow(rnd(), 1.6) * s.height, w = rnd() * 6 + 7
                    ctx.drawLayer { l in
                        l.translateBy(x: x, y: y)
                        l.rotate(by: .degrees(Double(rnd()) * 180))
                        l.fill(Path(ellipseIn: CGRect(x: -w / 2, y: -w / 3.2, width: w, height: w / 1.6)),
                               with: .color(colors[i % colors.count].opacity(0.35 + Double(rnd()) * 0.35)))
                    }
                }
            }
            func burst(at p: CGPoint, _ radius: CGFloat, _ c: Color) {
                for k in 0..<16 {
                    let a = Double(k) / 16 * 2 * .pi
                    var path = Path()
                    path.move(to: CGPoint(x: p.x + cos(a) * radius * 0.35, y: p.y + sin(a) * radius * 0.35))
                    path.addLine(to: CGPoint(x: p.x + cos(a) * radius, y: p.y + sin(a) * radius))
                    ctx.stroke(path, with: .color(c.opacity(0.45)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x + cos(a) * radius * 1.12 - 1.5, y: p.y + sin(a) * radius * 1.12 - 1.5, width: 3, height: 3)),
                             with: .color(c.opacity(0.6)))
                }
            }
            func lights(_ y: CGFloat) {
                // A string of bulbs hanging across the page
                var wire = Path()
                wire.move(to: CGPoint(x: -10, y: y))
                wire.addQuadCurve(to: CGPoint(x: s.width + 10, y: y), control: CGPoint(x: s.width / 2, y: y + 70))
                ctx.stroke(wire, with: .color(.black.opacity(0.35)), lineWidth: 1.5)
                let colors = [Color(hex: 0xFF4D4D), Color(hex: 0xFFD24D), Color(hex: 0x4DD97A), Color(hex: 0x4DA6FF)]
                for k in 0..<11 {
                    let t = (CGFloat(k) + 0.5) / 11
                    let x = -10 + t * (s.width + 20), yy = y + 2 * t * (1 - t) * 70
                    let c = colors[k % 4]
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 9, y: yy - 3, width: 18, height: 18)), with: .color(c.opacity(0.22)))
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 3.5, y: yy + 2, width: 7, height: 9)), with: .color(c.opacity(0.9)))
                }
            }
            let gold = Color(hex: 0xFFD27A), white = Color.white
            switch month {
            case 1:   // New Year: gold confetti and sparkles
                glow(gold, 0.22, at: CGPoint(x: s.width / 2, y: 0), s.width)
                confetti(46, [gold, white, Color(hex: 0xE6C06A), Color(hex: 0xC9D6FF)])
                symbols("sparkle", 10, [gold, white], 10...22, 0.3...0.6, turn: 0)
            case 2:   // Valentine's and the last snow
                dots(45, white, 0.8...2.2, 0.25...0.6)
                symbols("heart.fill", 14, [Color(hex: 0xFF5C8A), Color(hex: 0xFF9DB8)], 10...24, 0.22...0.45, turn: 50)
            case 3:   // The Oscars: gold stars and glitter
                symbols("star.fill", 12, [gold, white], 8...16, 0.3...0.6, turn: 30)
                confetti(30, [gold, Color(hex: 0xE6C06A), white])
                dots(20, gold, 0.8...1.6, 0.3...0.6)
            case 4:   // Cherry blossom
                glow(Color(hex: 0xFFB7D5), 0.18, at: .zero, s.width)
                petals(36, [Color(hex: 0xFFB7D5), Color(hex: 0xFFD6E8), white])
            case 5:   // Cannes: gold palm leaves and spotlights
                glow(gold, 0.18, at: CGPoint(x: s.width * 0.15, y: 0), s.width * 0.9)
                glow(gold, 0.14, at: CGPoint(x: s.width * 0.85, y: 0), s.width * 0.9)
                symbols("sparkle", 14, [gold, white], 8...18, 0.35...0.7, turn: 0)
                dots(30, gold, 0.8...1.8, 0.3...0.6)
            case 6:   // Fête de la musique
                glow(Color(hex: 0xFFC14D), 0.2, at: CGPoint(x: s.width, y: 0), s.width)
                symbols("music.note", 9, [white, gold], 14...26, 0.2...0.4, turn: 40)
                symbols("music.quarternote.3", 5, [white, Color(hex: 0xFF9DB8)], 18...28, 0.2...0.35, turn: 30)
            case 7:   // 14 juillet fireworks, bleu blanc rouge
                burst(at: CGPoint(x: s.width * 0.2, y: s.height * 0.12), 42, Color(hex: 0x6FA8FF))
                burst(at: CGPoint(x: s.width * 0.82, y: s.height * 0.08), 34, white)
                burst(at: CGPoint(x: s.width * 0.75, y: s.height * 0.86), 40, Color(hex: 0xFF5A5A))
                burst(at: CGPoint(x: s.width * 0.14, y: s.height * 0.8), 26, gold)
                dots(24, white, 0.6...1.4, 0.3...0.6)
            case 8:   // Full summer sun
                glow(Color(hex: 0xFFC14D), 0.4, at: CGPoint(x: s.width * 0.95, y: 0), s.width * 1.1)
                dots(14, Color(hex: 0xFFE08A), 10...36, 0.05...0.12)
            case 9:   // Late summer turning: warm light, first yellow leaves
                glow(Color(hex: 0xFFB347), 0.22, at: CGPoint(x: s.width, y: 0), s.width)
                symbols("leaf.fill", 10, [Color(hex: 0xE9C44C), Color(hex: 0xC9B04A)], 10...20, 0.3...0.5, low: 1.5)
            case 10:  // Halloween: bats, pumpkins, an orange moon
                // A big orange moon with bats flying across it
                let moon = CGPoint(x: s.width * 0.78, y: s.height * 0.2)
                glow(Color(hex: 0xFF7A1A), 0.35, at: moon, s.width * 0.75)
                ctx.fill(Path(ellipseIn: CGRect(x: moon.x - 52, y: moon.y - 52, width: 104, height: 104)), with: .color(Color(hex: 0xFFB04D).opacity(0.55)))
                for (dx, dy, w) in [(-30.0, -18.0, 22.0), (8, 10, 16), (-64, 34, 18), (30, -44, 14), (-110, -6, 20)] as [(CGFloat, CGFloat, CGFloat)] {
                    ctx.draw(Text("🦇").font(.system(size: w)), at: CGPoint(x: moon.x + dx, y: moon.y + dy))
                }
                emoji("🎃", 4, 22...30, 0.6, low: 4)
                symbols("leaf.fill", 8, [Color(hex: 0xE8772E), Color(hex: 0x9A5B2E)], 10...18, 0.3...0.5, low: 3)
            case 11:  // Start of winter: fallen leaves below, first flakes above
                ctx.fill(Path(CGRect(origin: .zero, size: s)), with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xBFE3FF).opacity(0.12), .clear]), startPoint: .zero, endPoint: CGPoint(x: 0, y: s.height * 0.4)))
                if !rain {
                    dots(40, white, 0.8...2, 0.25...0.55)
                    symbols("snowflake", 5, [white], 12...20, 0.18...0.3)
                }
                symbols("leaf.fill", 12, [Color(hex: 0xC8402A), Color(hex: 0x9A5B2E), Color(hex: 0xE8772E)], 10...20, 0.3...0.5, low: 4)
            default:  // 12, Christmas: lights, snow, stars
                dots(70, white, 0.8...2.4, 0.3...0.7)
                symbols("snowflake", 7, [white], 12...26, 0.18...0.3)
                symbols("star.fill", 6, [gold], 8...14, 0.35...0.6, turn: 30)
                lights(s.height * 0.06)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - The seasons over Paris

/// The month along the bottom of a story page. Each month has its own, so two months in a row never look alike:
/// deep snow and firs (12), a snowman (1), melting snow and roses (2), tulips (3), cherry trees in bloom (4),
/// green trees (5), a picnic under the lanterns (6), sunflowers and suitcases (7), the beach (8), red maples, golden
/// trees and the first leaves (9), heaps of leaves and pumpkins (10), bare trees over wet paving (11).
struct SeasonGround: View {
    let month: Int
    /// The monument mirrored in November's wet paving.
    var reflect: Landmark? = nil

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .bottom) {
                switch month {
                case 1:
                    ground(0xFFFFFF, 0xBFD0E8, h * 0.1, bumps: 5)
                    prop("⛄️", 0.76, 0.905, 0.15, w, h)
                case 2:
                    // The snow is melting: grass shows through, with roses
                    ground(0x7FA37A, 0x3F6548, h * 0.085, bumps: 5)
                    ground(0xFFFFFF, 0xC9D6EA, h * 0.052, edge: 0.3, bumps: 9)
                    ForEach(0..<13, id: \.self) { i in
                        prop("🌹", 0.1 + 0.067 * CGFloat(i), [0.922, 0.945, 0.932][i % 3], [0.1, 0.075, 0.088][i % 3], w, h,
                             turn: [-10, 6, 12, -4][i % 4])
                    }
                case 3:
                    ground(0x8CC56A, 0x3E7A40, h * 0.06)
                    ForEach(0..<11, id: \.self) { i in
                        prop(i % 4 == 2 ? "🌼" : "🌷", 0.1 + 0.08 * CGFloat(i), 0.938 + 0.012 * CGFloat(i % 3), i % 4 == 2 ? 0.05 : 0.075, w, h,
                             turn: Double(i % 3 - 1) * 8)
                    }
                case 4:
                    Canvas { ctx, s in trees(&ctx, s, [[0xE889AE, 0xF7B2CB, 0xFFDCE8]]) }
                    ground(0x7DB069, 0x3C7346, h * 0.06)
                    Canvas { ctx, s in
                        // Fallen petals on the grass
                        for i in 0..<60 {
                            let x = rnd(i, 1) * s.width, y = s.height * (0.955 + 0.022 * rnd(i, 2)), d = (3 + 3 * rnd(i, 3)) * s.width / 360
                            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d * 1.5, height: d)), with: .color(Color(hex: 0xFFD3E2)))
                        }
                    }
                case 5:
                    Canvas { ctx, s in trees(&ctx, s, [[0x2F6E3B, 0x458F48, 0x6DB65C]]) }
                    ground(0x6FAE5A, 0x2F6B3A, h * 0.06)
                case 6:
                    Canvas { ctx, s in lanterns(&ctx, s) }
                    ground(0x7FB85A, 0x35703A, h * 0.07)
                    prop("🧺", 0.24, 0.935, 0.12, w, h)
                    prop("🍉", 0.37, 0.955, 0.07, w, h, turn: -8)
                    prop("🍓", 0.62, 0.96, 0.05, w, h)
                    prop("🎸", 0.77, 0.925, 0.14, w, h, turn: 12)
                case 7:
                    ground(0xA9B04E, 0x55702F, h * 0.07)
                    ForEach(Array([0.12, 0.2, 0.28, 0.68, 0.9].enumerated()), id: \.offset) { i, x in
                        prop("🌻", x, i % 2 == 0 ? 0.915 : 0.935, i % 2 == 0 ? 0.13 : 0.1, w, h, turn: Double(i % 3 - 1) * 6)
                    }
                    prop("🧳", 0.79, 0.94, 0.105, w, h)
                case 8:
                    palm(0.17, 0.2, 0.23, w, h)
                    palm(0.86, 0.16, 0.18, w, h)
                    ground(0xF6DDA4, 0xD9AE68, h * 0.085)
                    prop("⛱️", 0.7, 0.925, 0.15, w, h)
                    prop("🩴", 0.55, 0.962, 0.05, w, h, turn: -20)
                    prop("🏐", 0.31, 0.955, 0.055, w, h)
                case 9:
                    Canvas { ctx, s in trees(&ctx, s, [[0x8E1C17, 0xC4342A, 0xE9604A], [0xA9641F, 0xD08A2C, 0xEDB84A]]) }
                    ground(0xA39A4C, 0x5F6A33, h * 0.06)
                    Canvas { ctx, s in leafPile(&ctx, s, 16, high: 0.015) }
                case 10:
                    Canvas { ctx, s in leafPile(&ctx, s, 70, high: 0.05) }
                    prop("🎃", 0.2, 0.925, 0.12, w, h, turn: -6)
                    prop("🎃", 0.8, 0.94, 0.085, w, h, turn: 8)
                case 11:
                    Canvas { ctx, s in bareTrees(&ctx, s) }
                    wetPaving(w, h)
                    prop("☂️", 0.7, 0.915, 0.1, w, h, turn: 18)
                default:  // 12
                    Canvas { ctx, s in firs(&ctx, s) }
                    ground(0xFFFFFF, 0xBFD0E8, h * 0.1, edge: 0.35, bumps: 7)
                }
            }
            .frame(width: w, height: h, alignment: .bottom)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func rnd(_ i: Int, _ k: Int) -> Double {
        let x = sin(Double(i * 127 + k * 311) * 12.9898) * 43758.5453
        return x - floor(x)
    }

    /// Gently rolling ground, lighter along its top.
    private func ground(_ top: UInt32, _ bottom: UInt32, _ height: CGFloat, edge: CGFloat = 0.2, bumps: Int = 5) -> some View {
        SnowDrift(edgePile: edge, bumps: bumps)
            .fill(LinearGradient(colors: [Color(hex: top), Color(hex: bottom)], startPoint: .top, endPoint: .bottom))
            .frame(height: height)
    }

    /// An emoji standing on the ground; place and size are shares of the page.
    private func prop(_ e: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ w: CGFloat, _ h: CGFloat, turn: Double = 0) -> some View {
        Text(e).font(.system(size: w * size)).rotationEffect(.degrees(turn)).position(x: w * x, y: h * y)
    }

    private func palm(_ x: CGFloat, _ wide: CGFloat, _ tall: CGFloat, _ w: CGFloat, _ h: CGFloat) -> some View {
        LandmarkView(landmark: .palmTree, color: Color(hex: 0x1E5B40), detail: Color(hex: 0x5FA86A))
            .frame(width: w * wide, height: h * tall, alignment: .bottom)
            .scaleEffect(x: x > 0.5 ? -1 : 1)
            .position(x: w * x, y: h * (0.96 - tall / 2))
    }

    /// Where trees stand, on either side of the monument: place and height, as shares of the page.
    private static let spots: [(CGFloat, CGFloat)] = [(0.27, 0.095), (0.16, 0.14), (0.75, 0.1), (0.86, 0.135)]

    /// Round trees, taking turns between the crowns given; a crown's colours go from the shade to the light.
    private func trees(_ ctx: inout GraphicsContext, _ s: CGSize, _ crowns: [[UInt32]]) {
        for (i, t) in Self.spots.enumerated() {
            let leaf = crowns[i % crowns.count]
            let x = s.width * t.0, base = s.height * 0.965, tall = s.height * t.1, r = tall * 0.36
            ctx.fill(Path(roundedRect: CGRect(x: x - tall * 0.04, y: base - tall * 0.5, width: tall * 0.08, height: tall * 0.5), cornerRadius: 2),
                     with: .color(Color(hex: 0x4A3020)))
            let top = CGPoint(x: x, y: base - tall * 0.64)
            for (n, hex) in leaf.enumerated() {
                let c = Color(hex: hex)
                // Each layer smaller and lighter, up towards the light
                let k = 1 - CGFloat(n) * 0.27, dx = -r * 0.13 * CGFloat(n), dy = -r * 0.16 * CGFloat(n)
                for b in 0..<7 {
                    let a = Double(b) / 7 * 2 * .pi + Double(i), rr = r * 0.5 * k
                    let p = CGPoint(x: top.x + dx + cos(a) * r * 0.55 * k, y: top.y + dy + sin(a) * r * 0.5 * k)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - rr, y: p.y - rr, width: rr * 2, height: rr * 2)), with: .color(c))
                }
                ctx.fill(Path(ellipseIn: CGRect(x: top.x + dx - r * 0.6 * k, y: top.y + dy - r * 0.6 * k, width: r * 1.2 * k, height: r * 1.2 * k)), with: .color(c))
            }
        }
    }

    /// Firs with snow on their branches.
    private func firs(_ ctx: inout GraphicsContext, _ s: CGSize) {
        for t in Self.spots {
            let x = s.width * t.0, base = s.height * 0.955, tall = s.height * t.1
            for n in 0..<3 {
                let y = base - tall * (0.08 + 0.27 * CGFloat(n)), half = tall * (0.3 - 0.07 * CGFloat(n)), up = tall * 0.4
                var tier = Path()
                tier.move(to: CGPoint(x: x, y: y - up)); tier.addLine(to: CGPoint(x: x + half, y: y)); tier.addLine(to: CGPoint(x: x - half, y: y))
                tier.closeSubpath()
                ctx.fill(tier, with: .color(Color(hex: [0x17402F, 0x1D4F39, 0x256045][n])))
                var snow = Path()
                snow.move(to: CGPoint(x: x, y: y - up)); snow.addLine(to: CGPoint(x: x + half * 0.5, y: y - up * 0.5))
                snow.addQuadCurve(to: CGPoint(x: x - half * 0.5, y: y - up * 0.5), control: CGPoint(x: x, y: y - up * 0.72))
                snow.closeSubpath()
                ctx.fill(snow, with: .color(.white.opacity(0.95)))
            }
        }
    }

    /// Paving shining with rain: the monument upside down in it, street lights stretched, rings where drops land.
    private func wetPaving(_ w: CGFloat, _ h: CGFloat) -> some View {
        let deep = h * 0.085
        return ZStack(alignment: .top) {
            LinearGradient(colors: [Color(hex: 0x7C93B5), Color(hex: 0x3A4A66)], startPoint: .top, endPoint: .bottom)
            if let l = reflect {
                LandmarkView(landmark: l, color: Color(hex: 0x0A0E16), detail: Color(hex: 0xFFD8A0).opacity(0.5))
                    .frame(width: w * (l.size.width / l.size.height > 0.9 ? 0.56 : 0.7), height: h * 0.27, alignment: .bottom)
                    // Upside down and squeezed, as seen from low over the ground
                    .scaleEffect(x: 1, y: -0.24, anchor: .bottom)
                    .offset(y: -h * 0.27)
                    .opacity(0.5)
                    .blur(radius: 1)
            }
            Canvas { ctx, s in
                for (i, x) in [0.14, 0.3, 0.69, 0.87].enumerated() {
                    let r = CGRect(x: s.width * x - 4, y: 0, width: 8, height: s.height * (0.6 + 0.1 * CGFloat(i % 3)))
                    ctx.fill(Path(ellipseIn: r), with: .color(Color(hex: 0xFFD8A0).opacity(0.5)))
                }
                for i in 0..<9 {
                    let rw = s.width * (0.03 + 0.03 * rnd(i, 2))
                    let r = CGRect(x: s.width * (0.1 + 0.8 * rnd(i, 1)) - rw, y: s.height * (0.2 + 0.45 * rnd(i, 3)), width: rw * 2, height: rw * 0.55)
                    ctx.stroke(Path(ellipseIn: r), with: .color(.white.opacity(0.5)), lineWidth: 1)
                }
            }
        }
        .frame(width: w, height: deep, alignment: .top)
        .clipped()
    }

    /// Trees without their leaves.
    private func bareTrees(_ ctx: inout GraphicsContext, _ s: CGSize) {
        func branch(_ p: CGPoint, _ angle: Double, _ length: CGFloat, _ depth: Int, _ path: inout Path) {
            let q = CGPoint(x: p.x + cos(angle) * length, y: p.y + sin(angle) * length)
            path.move(to: p); path.addLine(to: q)
            guard depth > 0 else { return }
            branch(q, angle - 0.5, length * 0.72, depth - 1, &path)
            branch(q, angle + 0.42, length * 0.74, depth - 1, &path)
        }
        for t in Self.spots {
            let base = CGPoint(x: s.width * t.0, y: s.height * 0.925), tall = s.height * t.1
            var thin = Path(), trunk = Path()
            branch(base, -.pi / 2, tall * 0.36, 5, &thin)
            trunk.move(to: base); trunk.addLine(to: CGPoint(x: base.x, y: base.y - tall * 0.36))
            let bark = GraphicsContext.Shading.color(Color(hex: 0x2A1F1C))
            ctx.stroke(thin, with: bark, style: StrokeStyle(lineWidth: max(1, tall * 0.014), lineCap: .round))
            ctx.stroke(trunk, with: bark, style: StrokeStyle(lineWidth: tall * 0.05, lineCap: .round))
        }
    }

    /// Paper lanterns strung between the curtains, above the picnic.
    private func lanterns(_ ctx: inout GraphicsContext, _ s: CGSize) {
        let y = s.height * 0.7, sag = s.height * 0.05
        var wire = Path()
        wire.move(to: CGPoint(x: 0, y: y))
        wire.addQuadCurve(to: CGPoint(x: s.width, y: y), control: CGPoint(x: s.width / 2, y: y + sag * 2))
        ctx.stroke(wire, with: .color(Color(hex: 0x2A1B3A).opacity(0.7)), lineWidth: 1.2)
        let colors: [UInt32] = [0xFF7B7B, 0xFFD25A, 0x7FE0B0, 0x8FC1FF, 0xFF9DC8]
        for i in 0..<8 {
            let t = 0.12 + 0.76 * CGFloat(i) / 7, d = s.width * 0.052
            let p = CGPoint(x: t * s.width, y: y + 4 * sag * t * (1 - t) + d * 0.6), c = Color(hex: colors[i % colors.count])
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - d, y: p.y - d, width: d * 2, height: d * 2)), with: .color(c.opacity(0.22)))
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - d / 2, y: p.y - d * 0.55, width: d, height: d * 1.1)), with: .color(c))
        }
    }

    /// Maple leaves on the ground, heaped towards the sides.
    private func leafPile(_ ctx: inout GraphicsContext, _ s: CGSize, _ n: Int, high: Double) {
        for i in 0..<n {
            let u = rnd(i, 1), x = (0.5 + (u - 0.5) * (0.8 + 0.2 * rnd(i, 2))) * s.width
            let pile = 0.015 + high * pow(abs(u - 0.5) * 2, 2)
            let size = (13 + rnd(i, 3) * 9) * s.width / 360
            ctx.drawLayer { l in
                l.translateBy(x: x, y: s.height * (0.974 - pile * rnd(i, 4)))
                l.rotate(by: .degrees(rnd(i, 5) * 360))
                l.draw(Text("🍁").font(.system(size: size)), at: .zero)
            }
        }
    }
}

/// What falls from the sky: thick snow in December, less in January and February, cherry petals in April, a few
/// maple leaves in September and many in October, rain in November. `still` for a picture.
struct SeasonFall: View {
    let month: Int
    var still = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func rnd(_ i: Int, _ k: Int) -> Double {
        let x = sin(Double(i * 127 + k * 311) * 12.9898) * 43758.5453
        return x - floor(x)
    }

    var body: some View {
        if [1, 2, 4, 9, 10, 11, 12].contains(month) {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: still || reduceMotion)) { tl in
                let t = still || reduceMotion ? 3 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                Canvas { ctx, s in
                    switch month {
                    case 12: snow(&ctx, s, t, 110)
                    case 1: snow(&ctx, s, t, 60)
                    case 2: snow(&ctx, s, t, 30)
                    case 11: rain(&ctx, s, t)
                    case 4: petals(&ctx, s, t)
                    case 9: leaves(&ctx, s, t, 9)
                    default: leaves(&ctx, s, t, 24)
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func snow(_ ctx: inout GraphicsContext, _ s: CGSize, _ t: Double, _ n: Int) {
        for i in 0..<n {
            let fall = (rnd(i, 1) + t * (0.02 + 0.035 * rnd(i, 2))).truncatingRemainder(dividingBy: 1)
            let x = rnd(i, 3) * s.width + sin(t * 0.7 + rnd(i, 4) * 6) * 8
            let d = (2 + rnd(i, 5) * 3.5) * s.width / 360
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: fall * s.height, width: d, height: d)), with: .color(.white.opacity(0.5 + rnd(i, 6) * 0.45)))
        }
    }

    private func rain(_ ctx: inout GraphicsContext, _ s: CGSize, _ t: Double) {
        for i in 0..<120 {
            let fall = (rnd(i, 1) + t * (0.55 + 0.35 * rnd(i, 2))).truncatingRemainder(dividingBy: 1)
            let long = s.height * (0.018 + 0.02 * rnd(i, 3)), y = fall * s.height * 0.96
            let x = rnd(i, 4) * s.width * 1.1 - y * 0.12
            var drop = Path()
            drop.move(to: CGPoint(x: x, y: y)); drop.addLine(to: CGPoint(x: x - long * 0.12, y: y + long))
            ctx.stroke(drop, with: .color(Color(hex: 0xD6E6FF).opacity(0.22 + 0.33 * rnd(i, 5))), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }
    }

    private func petals(_ ctx: inout GraphicsContext, _ s: CGSize, _ t: Double) {
        for i in 0..<42 {
            let fall = (rnd(i, 1) + t * (0.02 + 0.025 * rnd(i, 2))).truncatingRemainder(dividingBy: 1)
            let x = rnd(i, 3) * s.width + sin(t * 0.7 + rnd(i, 4) * 6) * 16, d = (6 + rnd(i, 5) * 4) * s.width / 360
            ctx.drawLayer { l in
                l.translateBy(x: x, y: fall * s.height)
                l.rotate(by: .degrees(rnd(i, 6) * 360 + t * 40))
                l.fill(Path(ellipseIn: CGRect(x: -d / 2, y: -d / 3.2, width: d, height: d / 1.6)),
                       with: .color(Color(hex: i % 2 == 0 ? 0xFFB7D0 : 0xFFE0EA).opacity(0.85)))
            }
        }
    }

    private func leaves(_ ctx: inout GraphicsContext, _ s: CGSize, _ t: Double, _ n: Int) {
        let leaf = ctx.resolve(Text("🍁").font(.system(size: 20 * s.width / 360)))
        for i in 0..<n {
            let fall = (rnd(i, 1) + t * (0.025 + 0.03 * rnd(i, 2))).truncatingRemainder(dividingBy: 1)
            // Down the sides, so the words in the middle stay clear
            let side = 0.08 + rnd(i, 3) * 0.24
            let x = (i % 2 == 0 ? side : 1 - side) * s.width + sin(t * 0.9 + rnd(i, 4) * 6) * 14
            ctx.drawLayer { l in
                l.translateBy(x: x, y: fall * s.height)
                l.rotate(by: .degrees(rnd(i, 5) * 360 + sin(t * 1.3 + rnd(i, 6) * 6) * 50))
                let k = 0.6 + rnd(i, 7) * 0.6
                l.scaleBy(x: k, y: k)
                l.draw(leaf, at: .zero)
            }
        }
    }
}

// MARK: - The story's cover

/// Fireworks going off one after the other over the monument; `still` for a picture.
struct MidnightFireworks: View {
    var still = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Place (shares of the page), size, colour, and the moment each one bursts in the round.
    private static let bursts: [(CGFloat, CGFloat, CGFloat, UInt32, Double)] = [
        (0.24, 0.6, 0.15, 0xFFD54A, 0.0), (0.76, 0.585, 0.16, 0xFF6F7D, 0.45), (0.5, 0.6, 0.13, 0x8FC1FF, 0.9),
        (0.14, 0.72, 0.1, 0xFF9DC8, 1.35), (0.87, 0.73, 0.1, 0xFFE9B0, 1.8), (0.36, 0.555, 0.09, 0x9BE8A8, 2.25), (0.64, 0.655, 0.09, 0xC9A6FF, 2.6),
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: still || reduceMotion)) { tl in
            let clock = still || reduceMotion ? nil : tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, s in
                for (n, b) in Self.bursts.enumerated() {
                    // 0 at the burst, 1 once it has faded; every one open at its own stage in a picture
                    let age = clock.map { (($0 - b.4).truncatingRemainder(dividingBy: 3.2) + 3.2).truncatingRemainder(dividingBy: 3.2) / 1.9 } ?? [0.42, 0.5, 0.36, 0.55, 0.45, 0.3, 0.4][n]
                    guard age < 1 else { continue }
                    let c = CGPoint(x: s.width * b.0, y: s.height * b.1), open = 1 - pow(1 - age, 3), r = s.width * b.2 * open
                    let fade = 1 - pow(age, 2.2), color = Color(hex: b.3)
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 1.3, y: c.y - r * 1.3, width: r * 2.6, height: r * 2.6)),
                             with: .radialGradient(Gradient(colors: [color.opacity(0.35 * fade), .clear]), center: c, startRadius: 0, endRadius: r * 1.3))
                    for k in 0..<30 {
                        let a = Double(k) / 15 * 2 * .pi + Double(n), ring = k < 15 ? 1.0 : 0.6, drop = r * 0.22 * age
                        let end = CGPoint(x: c.x + cos(a) * r * ring, y: c.y + sin(a) * r * ring + drop)
                        var ray = Path()
                        ray.move(to: CGPoint(x: c.x + cos(a) * r * ring * 0.45, y: c.y + sin(a) * r * ring * 0.45 + drop * 0.4))
                        ray.addLine(to: end)
                        ctx.stroke(ray, with: .color((k < 15 ? color : .white).opacity(0.85 * fade)), style: StrokeStyle(lineWidth: s.width / 260, lineCap: .round))
                        let d = s.width / 150
                        ctx.fill(Path(ellipseIn: CGRect(x: end.x - d, y: end.y - d, width: d * 2, height: d * 2)), with: .color(.white.opacity(fade)))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// What your animal wears on a cover: a top hat for New Year, a bow for Valentine's, a bow tie at the Oscars, a
/// flower in April, star glasses in Cannes, a straw hat, a beret for 14 July, sunglasses, a school cap, a witch's
/// hat, a scarf, a Santa hat; a party hat for a year's review and in your birthday month.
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

/// Your animal in its outfit. Emojis seen face-on wear glasses on their eyes, heads in profile push them up; animals
/// drawn whole, whose head could be anywhere, have the piece at their feet. The sloth hangs from its branch, its head
/// on the left.
struct DressedAnimal: View {
    let size: CGFloat
    let outfit: Outfit
    var emoji = StoryAnimal.emoji

    private static let faces: Set<String> = ["🐼", "🦊", "🐨", "🐯", "🦁", "🐸", "🐵", "🐶", "🐱", "🐰", "🐻", "🐻‍❄️", "🐹", "🐭", "🐺", "🐮", "🐷", "🐔", "🐲", "🦝", "🐗"]
    private static let profiles: Set<String> = ["🐧", "🦄", "🐴", "🐦", "🫎"]

    var body: some View {
        Text(emoji).font(.system(size: size)).fixedSize()
            .overlay {
                GeometryReader { g in
                    let sloth = emoji == Animal.sloth, face = Self.faces.contains(emoji)
                    let whole = !sloth && !face && !Self.profiles.contains(emoji)
                    let k: CGFloat = sloth ? 0.5 : whole ? 0.75 : 1
                    let at: CGPoint = {
                        if whole { return CGPoint(x: 0.84, y: 0.84) }
                        switch outfit.spot {
                        case .head: return sloth ? CGPoint(x: 0.2, y: 0.42) : CGPoint(x: 0.5, y: 0.1)
                        case .eyes: return sloth ? CGPoint(x: 0.17, y: 0.55) : CGPoint(x: 0.5, y: face ? 0.5 : 0.18)
                        case .neck: return sloth ? CGPoint(x: 0.24, y: 0.74) : CGPoint(x: 0.5, y: face ? 0.9 : 0.8)
                        case .side: return CGPoint(x: 0.02, y: 0.3)
                        }
                    }()
                    OutfitPiece(outfit: outfit, s: size * k)
                        .rotationEffect(.degrees(sloth ? -20 : 0))
                        .position(x: g.size.width * at.x, y: g.size.height * at.y)
                }
            }
    }

}

/// One piece of an outfit for a head `s` wide, drawn so that its centre sits on its spot (a hat's brim rests just below it).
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

/// The middle of the cover: the app's logo in your colour with your animal leaning on it, dressed for the occasion.
/// A month adds its own emoji on the other side, or a cake with its candles in your birthday month.
struct StoryCoverLogo: View {
    let size: CGFloat
    /// nil for a year or all time.
    let month: Int?

    private var birthday: Bool { month != nil && month == StoryAnimal.birthdayMonth }

    var body: some View {
        StoryLogo(size: size)
            .overlay(alignment: .bottomTrailing) {
                Group {
                    if BodyKind.at(.stories, StoryAnimal.emoji) != nil {
                        AnimalPicture(emoji: StoryAnimal.emoji, place: .stories, size: size * 0.44, outfit: .of(month: month, birthday: birthday), still: true)
                    } else {
                        DressedAnimal(size: size * 0.56, outfit: .of(month: month, birthday: birthday))
                    }
                }
                    .shadow(color: .black.opacity(0.45), radius: 4, y: 2)
                    .offset(x: size * 0.42, y: size * 0.16)
            }
            .overlay(alignment: .bottomLeading) {
                if let month {
                    charm(month)
                        .rotationEffect(.degrees(birthday ? 0 : -10))
                        .shadow(color: .black.opacity(0.45), radius: 4, y: 2)
                        .offset(x: -size * (birthday ? 0.52 : month == 3 ? 0.2 : 0.36), y: size * 0.14)
                }
            }
    }

    /// Beside the logo: the cake, a little Oscar in March, a little César in May, the month's emoji otherwise.
    @ViewBuilder
    private func charm(_ month: Int) -> some View {
        if birthday {
            Text("🎂").font(.system(size: size * 0.66)).fixedSize()
        } else if month == 3 {
            LandmarkView(landmark: .oscar, detail: Color(hex: 0x7A5208)).frame(width: size * 0.21, height: size * 0.8)
        } else if month == 5 {
            MiniCesar().frame(width: size * 0.34, height: size * 0.62)
        } else {
            Text(StoryTheme(month: month).emoji).font(.system(size: size * 0.48)).fixedSize()
        }
    }
}

/// A little César: the sculptor's compressed block of bronze, strips and crushed tubes on a plain base.
struct MiniCesar: View {
    var body: some View {
        Canvas { ctx, s in
            let w = s.width, h = s.height
            let golds: [UInt32] = [0xF4CF63, 0xC98F1E, 0xE3B23C, 0x9C6A12, 0xFFE08A, 0xB57C18]
            var block = Path()
            block.move(to: CGPoint(x: w * 0.16, y: h * 0.04)); block.addLine(to: CGPoint(x: w * 0.82, y: 0))
            block.addLine(to: CGPoint(x: w * 0.88, y: h * 0.86)); block.addLine(to: CGPoint(x: w * 0.12, y: h * 0.86))
            block.closeSubpath()
            ctx.fill(block, with: .color(Color(hex: 0xC98F1E)))
            ctx.drawLayer { l in
                l.clip(to: block)
                // Rows of squashed metal, each cut in uneven pieces
                let rows: [(CGFloat, CGFloat, [CGFloat])] = [(0, 0.15, [0, 0.45, 0.7, 1]), (0.15, 0.13, [0, 0.28, 0.82, 1]), (0.28, 0.17, [0, 0.56, 1]),
                                                             (0.45, 0.12, [0, 0.34, 0.6, 1]), (0.57, 0.16, [0, 0.72, 1]), (0.73, 0.14, [0, 0.4, 0.66, 1])]
                for (i, row) in rows.enumerated() {
                    for k in 0..<(row.2.count - 1) {
                        let box = CGRect(x: w * row.2[k], y: h * row.0, width: w * (row.2[k + 1] - row.2[k]), height: h * row.1)
                        let piece = Path(roundedRect: box.insetBy(dx: w * 0.015, dy: h * 0.006), cornerRadius: h * 0.03)
                        l.fill(piece, with: .linearGradient(Gradient(colors: [Color(hex: golds[(i * 2 + k) % 6]), Color(hex: golds[(i * 2 + k + 3) % 6])]),
                                                            startPoint: box.origin, endPoint: CGPoint(x: box.maxX, y: box.maxY)))
                        l.stroke(piece, with: .color(Color(hex: 0x5E3D08).opacity(0.75)), lineWidth: max(0.5, w * 0.022))
                    }
                }
                l.fill(Path(CGRect(x: w * 0.2, y: 0, width: w * 0.08, height: h)), with: .color(.white.opacity(0.28)))
            }
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.04, y: h * 0.86, width: w * 0.92, height: h * 0.14), cornerRadius: h * 0.02),
                     with: .linearGradient(Gradient(colors: [Color(hex: 0xF4CF63), Color(hex: 0x8A5C0E)]), startPoint: CGPoint(x: 0, y: h * 0.86), endPoint: CGPoint(x: 0, y: h)))
        }
        .accessibilityHidden(true)
    }
}

/// A pointed party hat: pink with gold stripes and a pompom.
struct PartyHat: View {
    var body: some View {
        Canvas { ctx, s in
            let w = s.width, h = s.height, top = CGPoint(x: w / 2, y: h * 0.14)
            var cone = Path()
            cone.move(to: top)
            cone.addLine(to: CGPoint(x: w * 0.95, y: h * 0.92))
            cone.addQuadCurve(to: CGPoint(x: w * 0.05, y: h * 0.92), control: CGPoint(x: w / 2, y: h * 1.06))
            cone.closeSubpath()
            ctx.fill(cone, with: .linearGradient(Gradient(colors: [Color(hex: 0xFF6FB1), Color(hex: 0xC2358A)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: w, y: h)))
            ctx.drawLayer { l in
                l.clip(to: cone)
                for y in [0.3, 0.55, 0.8] {
                    var stripe = Path()
                    stripe.move(to: CGPoint(x: 0, y: h * (y + 0.12)))
                    stripe.addLine(to: CGPoint(x: w, y: h * (y - 0.04)))
                    l.stroke(stripe, with: .color(Color(hex: 0xFFD54A)), lineWidth: h * 0.08)
                }
            }
            let r = w * 0.17
            ctx.fill(Path(ellipseIn: CGRect(x: top.x - r, y: top.y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: 0xFFF3B0)))
        }
        .accessibilityHidden(true)
    }
}

/// The party on the cover of a year's review, or of your birthday month: confetti falling, and emojis around the logo.
struct StoryParty: View {
    var birthday = false
    /// For a picture to share: the confetti stops where it is.
    var still = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let colors = [0xFFD54A, 0xFF6FB1, 0x5AC8FA, 0x7BE07B, 0xFF8A4C, 0xB58CFF].map { Color(hex: UInt32($0)) }
    /// Emoji, place (shares of the page), size and tilt: clear of the logo, the title and the landmark.
    private static let emojis: [(String, CGFloat, CGFloat, CGFloat, Double)] = [
        ("🪩", 0.23, 0.265, 36, 0), ("🎈", 0.81, 0.25, 38, 8), ("🎉", 0.22, 0.395, 40, -8), ("🍾", 0.84, 0.385, 34, 14),
        ("🥂", 0.24, 0.625, 34, -8), ("🎊", 0.77, 0.625, 36, 8),
    ]
    private static let birthdayEmojis: [(String, CGFloat, CGFloat, CGFloat, Double)] = [
        ("🎈", 0.21, 0.245, 34, -8), ("🎈", 0.83, 0.225, 38, 8), ("🎁", 0.84, 0.325, 30, 6),
    ]

    private func rnd(_ i: Int, _ k: Int) -> Double {
        let x = sin(Double(i * 127 + k * 311) * 12.9898) * 43758.5453
        return x - floor(x)
    }

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: still || reduceMotion)) { tl in
                    let t = still || reduceMotion ? 3 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                    Canvas { ctx, s in
                        for i in 0..<70 {
                            let fall = (rnd(i, 1) + t * (0.03 + 0.04 * rnd(i, 2))).truncatingRemainder(dividingBy: 1)
                            let x = rnd(i, 3) * s.width + sin(t * (0.8 + rnd(i, 4)) + Double(i)) * 7
                            let size = (5 + rnd(i, 5) * 5) * s.width / 360
                            ctx.drawLayer { l in
                                l.translateBy(x: x, y: fall * s.height)
                                l.rotate(by: .degrees(rnd(i, 6) * 360 + t * 70 * (rnd(i, 7) - 0.5)))
                                let box = CGRect(x: -size / 2, y: -size / 4, width: size, height: size / 2)
                                // Thinner towards the bottom, so the city stays clear
                                l.fill(i % 4 == 0 ? Path(ellipseIn: box) : Path(roundedRect: box, cornerRadius: 1),
                                       with: .color(Self.colors[i % Self.colors.count].opacity(0.85 - 0.5 * fall)))
                            }
                        }
                    }
                }
                let emojis = birthday ? Self.birthdayEmojis : Self.emojis
                ForEach(emojis.indices, id: \.self) { i in
                    let e = emojis[i]
                    Text(e.0).font(.system(size: e.3 * w / 360))
                        .rotationEffect(.degrees(e.4))
                        .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
                        .position(x: w * e.1, y: h * e.2)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - The stage around a story page

/// The Films page stage, framing a story page: the pelmet and the gold rod with the sloth on top, the side curtains
/// drawn back, footlights along the boards, and a trim for the month (fairy lights at Christmas, cobwebs at Halloween…).
/// The middle stays open for the page; the pelmet sits in Instagram's covered top band.
struct StoryStageFrame: View {
    let month: Int
    var color: Color = Color(hex: 0xB3121F)
    var deep: Color = Color(hex: 0x5A0710)
    /// Full: curtains and all. Light: the pelmet and the footlights only.
    var full = true
    var sloth = true
    /// Sizes the pelmet and lights for a picture of this height instead of the real one (for long pictures).
    var proportionHeight: CGFloat? = nil

    private let gold = Color(hex: 0xE8B931)

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = proportionHeight ?? g.size.height
            ZStack {
                if full {
                    // Side curtains, narrow, drawn back to tie-backs low down
                    HStack(spacing: 0) {
                        Curtain(left: true).fill(folds).frame(width: w * 0.13)
                        Spacer(minLength: 0)
                        Curtain(left: false).fill(folds).frame(width: w * 0.13)
                    }
                    .shadow(color: .black.opacity(0.45), radius: 6)
                    ForEach([w * 0.055, w * 0.945], id: \.self) { x in
                        Capsule().fill(gold).frame(width: 7, height: 12).position(x: x, y: h * 0.62)
                    }
                }
                // The footlights: a row of warm lamps on the edge of the boards, lighting upwards
                VStack(spacing: 0) {
                    Spacer()
                    LinearGradient(colors: [Color(hex: 0xFFE29A).opacity(0.0), Color(hex: 0xFFE29A).opacity(0.22)], startPoint: .top, endPoint: .bottom)
                        .frame(height: h * 0.1)
                    ZStack {
                        LinearGradient(colors: [Color(hex: 0x4A2512), Color(hex: 0x1E0D05)], startPoint: .top, endPoint: .bottom)
                        HStack(spacing: 0) {
                            ForEach(0..<9, id: \.self) { _ in
                                Spacer(minLength: 0)
                                Capsule().fill(Color(hex: 0xFFF3D0)).frame(width: 9, height: 3.5)
                                    .shadow(color: Color(hex: 0xFFD27A), radius: 5)
                                Spacer(minLength: 0)
                            }
                        }
                        .frame(maxHeight: .infinity, alignment: .top).padding(.top, 2)
                    }
                    .frame(height: h * 0.022)
                }
                // The pelmet, a gold fringe, the month's trim
                VStack(spacing: 0) {
                    ZStack(alignment: .top) {
                        Valance().fill(LinearGradient(colors: [color, deep], startPoint: .top, endPoint: .bottom))
                        Valance().stroke(gold.opacity(0.9), lineWidth: 1.2)
                    }
                    .frame(height: h * 0.1)
                    .shadow(color: .black.opacity(0.4), radius: 5, y: 3)
                    Spacer()
                }
                MonthTrim(month: month, top: h * 0.055)
                if sloth {
                    Capsule()
                        .fill(LinearGradient(colors: [Color(hex: 0xF6D46B), Color(hex: 0xB8871A)], startPoint: .top, endPoint: .bottom))
                        .frame(width: w * 0.5, height: 3).position(x: w / 2, y: h * 0.1)
                    // The sloth hangs from the rod, as on the Films page; any other animal sits on top of it
                    let animal = StoryAnimal.emoji, kind = BodyKind.at(.stories, animal)
                    if animal == Animal.sloth {
                        if kind != nil {
                            BodyFigure(kind: .sloth, hanging: true).frame(width: 48, height: 60).position(x: w * 0.7, y: h * 0.1 - 4.8 + 30)
                        } else {
                            HangingSloth().frame(width: 40, height: 48).position(x: w * 0.7, y: h * 0.1 + 23)
                        }
                    } else if let kind {
                        BodyFigure(kind: kind).frame(width: 52, height: 65).position(x: w * 0.7, y: h * 0.1 - 28)
                    } else {
                        Text(animal).font(.system(size: 34)).position(x: w * 0.7, y: h * 0.1 - 18)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    /// Velvet folds in the app's colour.
    private var folds: LinearGradient {
        var stops: [Gradient.Stop] = []
        for i in 0..<4 {
            let a = Double(i) / 4
            stops.append(.init(color: deep, location: a))
            stops.append(.init(color: color, location: a + 0.125))
        }
        stops.append(.init(color: deep, location: 1))
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }
}

/// The month's touch on the pelmet: what you'd hang on a theatre for the occasion.
struct MonthTrim: View {
    let month: Int
    let top: CGFloat

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            func sag(_ x: CGFloat, depth: CGFloat = 14) -> CGFloat { top + 6 + sin(x / w * .pi * 4) .magnitude * depth }
            switch month {
            case 12, 1:
                // A garland of fairy lights (Christmas colours; gold and silver for New Year)
                let colors: [Color] = month == 12 ? [Color(hex: 0xFF4D4D), Color(hex: 0x4DFF88), Color(hex: 0xFFD84D), Color(hex: 0x4DB8FF)]
                                                  : [Color(hex: 0xFFE29A), .white, Color(hex: 0xE8B931)]
                var wire = Path(); wire.move(to: CGPoint(x: 0, y: sag(0)))
                for x in stride(from: 0, through: w, by: 4) { wire.addLine(to: CGPoint(x: x, y: sag(x))) }
                ctx.stroke(wire, with: .color(Color(hex: 0x1D3B1F)), lineWidth: 1)
                for (i, x) in stride(from: CGFloat(10), to: w, by: 18).enumerated() {
                    let c = colors[i % colors.count], p = CGPoint(x: x, y: sag(x) + 4)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - 7, y: p.y - 7, width: 14, height: 14)), with: .color(c.opacity(0.3)))
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - 2.6, y: p.y - 3.5, width: 5.2, height: 7)), with: .color(c))
                }
            case 7:
                // Tricolour bunting
                let colors = [Color(hex: 0x1F4FD8), .white, Color(hex: 0xE5243B)]
                for (i, x) in stride(from: CGFloat(4), to: w, by: 16).enumerated() {
                    var f = Path()
                    f.move(to: CGPoint(x: x, y: sag(x))); f.addLine(to: CGPoint(x: x + 14, y: sag(x + 14)))
                    f.addLine(to: CGPoint(x: x + 7, y: sag(x + 7) + 14)); f.closeSubpath()
                    ctx.fill(f, with: .color(colors[i % 3]))
                }
            case 10:
                // Cobwebs in both top corners, and a little spider
                for left in [true, false] {
                    let o = CGPoint(x: left ? 0 : w, y: top - 6), dir: CGFloat = left ? 1 : -1
                    var web = Path()
                    for a in stride(from: 0.0, through: 90.0, by: 18.0) {
                        let r = a * .pi / 180
                        web.move(to: o); web.addLine(to: CGPoint(x: o.x + dir * CGFloat(cos(r)) * 70, y: o.y + CGFloat(sin(r)) * 70))
                    }
                    for rr in stride(from: CGFloat(16), through: 64, by: 16) {
                        web.move(to: CGPoint(x: o.x + dir * rr, y: o.y))
                        for a in stride(from: 18.0, through: 90.0, by: 18.0) {
                            let r = a * .pi / 180
                            web.addLine(to: CGPoint(x: o.x + dir * CGFloat(cos(r)) * rr, y: o.y + CGFloat(sin(r)) * rr))
                        }
                    }
                    ctx.stroke(web, with: .color(.white.opacity(0.55)), lineWidth: 0.7)
                }
                var thread = Path(); thread.move(to: CGPoint(x: w * 0.3, y: top)); thread.addLine(to: CGPoint(x: w * 0.3, y: top + 46))
                ctx.stroke(thread, with: .color(.white.opacity(0.6)), lineWidth: 0.6)
                ctx.draw(Text("🕷️").font(.system(size: 14)), at: CGPoint(x: w * 0.3, y: top + 52))
            case 2:
                // Little hearts hanging from the scallops
                for x in stride(from: w / 18, to: w, by: w / 9) {
                    var t = Path(); t.move(to: CGPoint(x: x, y: top + 4)); t.addLine(to: CGPoint(x: x, y: top + 18))
                    ctx.stroke(t, with: .color(Color(hex: 0xE8B931).opacity(0.8)), lineWidth: 0.6)
                    ctx.draw(Text("❤️").font(.system(size: 9)), at: CGPoint(x: x, y: top + 23))
                }
            case 3, 5:
                // Gold tassels: awards season, festival season
                for x in stride(from: w / 18, to: w, by: w / 9) {
                    var t = Path(); t.move(to: CGPoint(x: x, y: top + 4)); t.addLine(to: CGPoint(x: x, y: top + 14))
                    ctx.stroke(t, with: .color(Color(hex: 0xE8B931)), lineWidth: 1)
                    var tassel = Path()
                    tassel.move(to: CGPoint(x: x, y: top + 13)); tassel.addLine(to: CGPoint(x: x + 3.5, y: top + 24))
                    tassel.addLine(to: CGPoint(x: x - 3.5, y: top + 24)); tassel.closeSubpath()
                    ctx.fill(tassel, with: .color(Color(hex: 0xE8B931)))
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 2.5, y: top + 10, width: 5, height: 5)), with: .color(Color(hex: 0xF6D46B)))
                }
            default:
                break
            }
        }
        .allowsHitTesting(false)
    }
}

#if DEBUG
/// SLOTH_DUMP_LANDMARKS=1: each landmark alone, then a scene for each month, to Documents/landmarks/*.png.
@MainActor
enum LandmarkDump {
    #if canImport(UIKit)
    static func run() async {
        guard ProcessInfo.processInfo.environment["SLOTH_DUMP_LANDMARKS"] == "1" else { return }
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("landmarks", isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for (i, l) in Landmark.allCases.enumerated() {
            write(LandmarkCard(landmark: l), dir.appendingPathComponent(String(format: "a%02d-%@.png", i, l.rawValue)))
        }
        for m in 1...12 {
            write(StoryScene(month: m, kind: StoryScenery.monthScene(m)).frame(width: 360, height: 640), dir.appendingPathComponent(String(format: "m%02d.png", m)))
        }
        try? Data().write(to: dir.appendingPathComponent("done"))
    }

    private static func write(_ v: some View, _ url: URL) {
        let r = ImageRenderer(content: v)
        r.scale = 2
        if let data = r.uiImage?.pngData() { try? data.write(to: url) }
    }
    #endif
}

#endif

/// One landmark alone on a night-blue card, for checking the drawings.
struct LandmarkCard: View {
    let landmark: Landmark
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x23305E), Color(hex: 0x0B1026)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 10) {
                Spacer(minLength: 0)
                LandmarkView(landmark: landmark, color: Color(hex: 0x05070F), detail: Color(hex: 0xFFD27A).opacity(0.5))
                    .frame(width: 240, height: 210, alignment: .bottom)
                Text(landmark.name).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
            }
            .padding(18)
        }
        .frame(width: 300, height: 300)
    }
}
