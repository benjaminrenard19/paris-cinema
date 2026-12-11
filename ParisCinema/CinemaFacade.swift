import SwiftUI

// MARK: - Your cinema, drawn: a façade with its name written on it

/// Kinds of cinema front: each chain has its own, the independents get one of the others.
enum CinemaStyle: String, CaseIterable, Identifiable {
    case artDeco, egyptian, haussmann, multiplex, neon, arthouse, modern

    /// The fronts an independent cinema can get (the chains keep theirs to themselves).
    static let independents: [CinemaStyle] = [.artDeco, .egyptian, .haussmann, .arthouse]

    var id: String { rawValue }

    /// The same cinema always gets the same front, and every cinema of a chain the same one:
    /// UGC the multiplex, Pathé (and the old Gaumont cinemas) the neon marquee, MK2 the modern front.
    static func of(_ name: String) -> CinemaStyle {
        let low = name.lowercased()
        if low.hasPrefix("ugc") || low.contains(" ugc") { return .multiplex }
        if low.contains("pathé") || low.contains("pathe") || low.contains("gaumont") { return .neon }
        if low.hasPrefix("mk2") || low.contains(" mk2") { return .modern }
        if low.contains("louxor") { return .egyptian }
        if low.contains("rex") || low.contains("max linder") || low.contains("palace") { return .artDeco }
        if low.contains("champo") || low.contains("reflet") || low.contains("studio") || low.contains("épée") || low.contains("christine") {
            return .arthouse
        }
        let n = name.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
        return independents[n % independents.count]
    }
}

/// A cinema front in a 100 × 90 box, standing on the bottom edge, with the cinema's name in plain text.
struct CinemaFacade: View {
    let name: String
    var style: CinemaStyle? = nil
    var color: Color = Color(hex: 0x05070F)
    var window: Color = Color(hex: 0xFFD27A)
    /// Film posters shown on the front, best first (see `Store.facadeFilms`). Empty: drawn posters.
    var posters: [Image] = []
    /// Off: frames without a real poster stay empty, so only the films you're showing are on the front.
    var drawnPosters = true

    private let gold = Color(hex: 0xE8B931)

    var body: some View {
        GeometryReader { g in
            let k = min(g.size.width / 100, g.size.height / 90)
            let ox = (g.size.width - 100 * k) / 2, oy = g.size.height - 90 * k
            ZStack(alignment: .topLeading) {
                switch style ?? CinemaStyle.of(name) {
                case .artDeco: artDeco(k)
                case .egyptian: egyptian(k)
                case .haussmann: haussmann(k)
                case .multiplex: multiplex(k)
                case .neon: neon(k)
                case .arthouse: arthouse(k)
                case .modern: modern(k)
                }
            }
            .frame(width: 100 * k, height: 90 * k, alignment: .topLeading)
            .offset(x: ox, y: oy)
        }
        .aspectRatio(100.0 / 90.0, contentMode: .fit)
    }

    // MARK: Building blocks, in units of the 100 × 90 box

    private func box(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ k: CGFloat, _ fill: some ShapeStyle, radius: CGFloat = 0) -> some View {
        RoundedRectangle(cornerRadius: radius * k).fill(fill)
            .frame(width: (x1 - x0) * k, height: (y1 - y0) * k)
            .offset(x: x0 * k, y: y0 * k)
    }

    private func label(_ text: String, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ k: CGFloat,
                       color: Color, size: CGFloat, weight: Font.Weight = .heavy, design: Font.Design = .default, lines: Int = 2) -> some View {
        Text(text)
            .font(.system(size: size * k, weight: weight, design: design))
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .lineLimit(lines).minimumScaleFactor(0.3)
            .frame(width: (x1 - x0) * k, height: (y1 - y0) * k)
            .offset(x: x0 * k, y: y0 * k)
    }

    /// A row of little bulbs from x0 to x1 at y.
    private func bulbs(_ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, _ k: CGFloat, step: CGFloat = 3.2) -> some View {
        Canvas { ctx, _ in
            var x = x0
            while x <= x1 {
                let c = CGPoint(x: x * k, y: y * k), r = 0.75 * k
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 2.2, y: c.y - r * 2.2, width: r * 4.4, height: r * 4.4)), with: .color(window.opacity(0.25)))
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: 0xFFF3D0)))
                x += step
            }
        }
        .frame(width: 100 * k, height: 90 * k)
        .allowsHitTesting(false)
    }

    private func windows(_ x0: CGFloat, _ y0: CGFloat, cols: Int, rows: Int, w: CGFloat, h: CGFloat, gapX: CGFloat, gapY: CGFloat,
                         _ k: CGFloat, lit: Double = 0.75) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(0..<(cols * rows), id: \.self) { i in
                let c = i % cols, r = i / cols
                let on = (i * 7 + 3) % 5 != 0
                box(x0 + CGFloat(c) * (w + gapX), y0 + CGFloat(r) * (h + gapY), x0 + CGFloat(c) * (w + gapX) + w,
                    y0 + CGFloat(r) * (h + gapY) + h, k, window.opacity(on ? lit : 0.15))
            }
        }
    }

    // MARK: The six fronts

    /// Art deco: a stepped tower with fins, a star on top, the name across a lit marquee.
    private func artDeco(_ k: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            box(36, 10, 64, 56, k, color)
            box(30, 24, 70, 56, k, color)
            box(44, 2, 56, 12, k, color)
            Image(systemName: "star.fill").font(.system(size: 6 * k)).foregroundStyle(gold)
                .frame(width: 12 * k, height: 6 * k).offset(x: 44 * k, y: -5 * k)
            ForEach([39.0, 45.0, 51.0, 57.0] as [CGFloat], id: \.self) { x in box(x, 14, x + 2, 50, k, window.opacity(0.35)) }
            box(4, 50, 96, 90, k, color)
            // The marquee
            box(2, 56, 98, 68, k, LinearGradient(colors: [Color(hex: 0xFFF3D0), window], startPoint: .top, endPoint: .bottom), radius: 1.5)
            label(name, 5, 57, 95, 67, k, color: color, size: 7.5, weight: .black)
            bulbs(4, 96, 54.8, k); bulbs(4, 96, 69.2, k)
            // Doors and posters
            ForEach(Array([10.0, 78.0].enumerated()), id: \.offset) { i, x in
                slot(i, x + 1, 72.5, x + 11, 88, k, frame: gold) { box(x, 73, x + 12, 88, k, window.opacity(0.6), radius: 1) }
            }
            box(36, 74, 64, 90, k, window.opacity(0.85))
            ForEach([43.0, 50.0, 57.0] as [CGFloat], id: \.self) { x in box(x, 74, x + 0.6, 90, k, color) }
        }
    }

    /// Neo-Egyptian, like the Louxor: a flared cornice, a band of coloured mosaic, gold lettering.
    private func egyptian(_ k: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            box(8, 24, 92, 90, k, color)
            // The cornice, flaring out
            Path { p in
                p.move(to: CGPoint(x: 6 * k, y: 24 * k)); p.addLine(to: CGPoint(x: 94 * k, y: 24 * k))
                p.addLine(to: CGPoint(x: 98 * k, y: 16 * k)); p.addLine(to: CGPoint(x: 2 * k, y: 16 * k)); p.closeSubpath()
            }.fill(color)
            // Mosaic: blue, gold and red diamonds
            Canvas { ctx, _ in
                let colors = [Color(hex: 0x2B7BD6), gold, Color(hex: 0xD62839), Color(hex: 0x1FA58A)]
                for i in 0..<20 {
                    let cx = (11 + CGFloat(i) * 4.1) * k, cy = 29 * k, r = 2 * k
                    var d = Path()
                    d.move(to: CGPoint(x: cx, y: cy - r)); d.addLine(to: CGPoint(x: cx + r, y: cy))
                    d.addLine(to: CGPoint(x: cx, y: cy + r)); d.addLine(to: CGPoint(x: cx - r, y: cy)); d.closeSubpath()
                    ctx.fill(d, with: .color(colors[i % 4]))
                }
            }
            .frame(width: 100 * k, height: 90 * k)
            label(name, 10, 34, 90, 46, k, color: gold, size: 8, weight: .bold, design: .serif)
            // Tall windows between columns
            ForEach(Array([16.0, 34.0, 52.0, 70.0].enumerated()), id: \.offset) { i, x in
                if i == 0 || i == 3 {
                    slot(i == 0 ? 0 : 1, x + 1, 50, x + 11, 70, k, frame: gold) { box(x, 50, x + 12, 70, k, window.opacity(0.55)) }
                } else {
                    box(x, 50, x + 12, 70, k, window.opacity(0.55))
                }
            }
            ForEach([13.0, 31.0, 49.0, 67.0, 85.0] as [CGFloat], id: \.self) { x in box(x, 48, x + 2, 90, k, Color(hex: 0x2B7BD6).opacity(0.7)) }
            box(34, 76, 66, 90, k, window.opacity(0.85))
        }
    }

    /// A Paris building with the cinema on the ground floor: mansard roof, balconies, a red canopy.
    private func haussmann(_ k: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Path { p in
                p.move(to: CGPoint(x: 4 * k, y: 16 * k)); p.addLine(to: CGPoint(x: 10 * k, y: 4 * k))
                p.addLine(to: CGPoint(x: 90 * k, y: 4 * k)); p.addLine(to: CGPoint(x: 96 * k, y: 16 * k)); p.closeSubpath()
            }.fill(color)
            ForEach([22.0, 48.0, 74.0] as [CGFloat], id: \.self) { x in box(x, 0, x + 3, 5, k, color) }
            ForEach([16.0, 34.0, 52.0, 70.0] as [CGFloat], id: \.self) { x in box(x + 2, 8, x + 9, 14, k, window.opacity(0.5), radius: 2) }
            box(4, 16, 96, 90, k, color)
            windows(10, 20, cols: 6, rows: 3, w: 8, h: 9, gapX: 6, gapY: 6, k)
            ForEach([29.5, 44.5] as [CGFloat], id: \.self) { y in box(6, y, 94, y + 0.8, k, window.opacity(0.4)) }
            // The cinema: a red canopy with the name, lit posters, the doors
            box(2, 64, 98, 72, k, Color(hex: 0xB3121F), radius: 1)
            label(name, 4, 64.5, 96, 71.5, k, color: .white, size: 6.5, weight: .heavy)
            bulbs(4, 96, 73, k, step: 4)
            ForEach(Array([8.0, 80.0].enumerated()), id: \.offset) { i, x in
                slot(i, x + 1.5, 75.5, x + 10.5, 88.5, k, frame: gold) {
                    box(x, 76, x + 12, 88, k, gold, radius: 0.6)
                    box(x + 1, 77, x + 11, 87, k, Color(hex: 0x2A3550))
                }
            }
            box(30, 76, 70, 90, k, window.opacity(0.85))
            ForEach([40.0, 50.0, 60.0] as [CGFloat], id: \.self) { x in box(x, 76, x + 0.6, 90, k, color) }
        }
    }

    /// UGC: a modern multiplex in the chain's navy and blue. A glowing blue sign with the name, film posters in lightboxes,
    /// a curved glass corner with its escalators, a canopy with downlights over the entrance.
    private func multiplex(_ k: CGFloat) -> some View {
        let red = Color(hex: 0x3D7BFF)  // UGC's blue, as neon
        return ZStack(alignment: .topLeading) {
            box(0, 12, 100, 90, k, color, radius: 1)
            box(0, 11, 100, 12.6, k, red.opacity(0.9))
            // The sign: dark, red neon edge, white letters glowing red
            box(5, 15, 95, 31, k, Color(hex: 0x00134D), radius: 2.5)
            RoundedRectangle(cornerRadius: 2.5 * k).strokeBorder(red, lineWidth: 0.9 * k)
                .frame(width: 90 * k, height: 16 * k).offset(x: 5 * k, y: 15 * k)
                .shadow(color: red, radius: 2.5 * k)
            Text(name)
                .font(.system(size: 8.4 * k, weight: .heavy)).foregroundStyle(.white)
                .shadow(color: red.opacity(0.9), radius: 1.6 * k)
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.3)
                .frame(width: 84 * k, height: 14 * k).offset(x: 8 * k, y: 16 * k)
            // Film posters in lightboxes
            ForEach(0..<3, id: \.self) { i in
                let x = 6 + CGFloat(i) * 19
                slot(i, x, 35, x + 15, 59, k) { poster(i, x, 35, k) }
            }
            // The curved glass corner, two floors of foyer and the escalator
            UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 14 * k)
                .fill(LinearGradient(colors: [window.opacity(0.55), window.opacity(0.85)], startPoint: .top, endPoint: .bottom))
                .frame(width: 30 * k, height: 54 * k).offset(x: 66 * k, y: 34 * k)
            box(66, 50, 96, 50.7, k, color.opacity(0.7))
            Path { p in
                p.move(to: CGPoint(x: 70 * k, y: 62 * k)); p.addLine(to: CGPoint(x: 88 * k, y: 50 * k))
                p.move(to: CGPoint(x: 72 * k, y: 48 * k)); p.addLine(to: CGPoint(x: 90 * k, y: 36 * k))
            }
            .stroke(color.opacity(0.8), lineWidth: 1.6 * k)
            ForEach([(74.0, 44.0), (82.0, 40.0), (78.0, 58.0)] as [(CGFloat, CGFloat)], id: \.0) { x, y in person(x, y, k, scale: 0.8) }
            // The canopy and its downlights
            box(1, 64, 66, 66.5, k, Color(hex: 0x2A2A33))
            ForEach(0..<7, id: \.self) { i in
                let x = 6 + CGFloat(i) * 9
                Path { p in
                    p.move(to: CGPoint(x: (x - 0.6) * k, y: 66.5 * k)); p.addLine(to: CGPoint(x: (x + 0.6) * k, y: 66.5 * k))
                    p.addLine(to: CGPoint(x: (x + 4) * k, y: 76 * k)); p.addLine(to: CGPoint(x: (x - 4) * k, y: 76 * k)); p.closeSubpath()
                }
                .fill(LinearGradient(colors: [Color(hex: 0xFFF3D0).opacity(0.5), .clear], startPoint: .top, endPoint: .bottom))
                Circle().fill(Color(hex: 0xFFF3D0)).frame(width: 1.4 * k).offset(x: (x - 0.7) * k, y: 66 * k)
            }
            // The entrance: glass doors, people coming in
            box(6, 70, 62, 90, k, window.opacity(0.8))
            ForEach(0..<5, id: \.self) { i in box(6 + CGFloat(i) * 14, 70, 6.6 + CGFloat(i) * 14, 90, k, color) }
            ForEach([(16.0, 82.0), (21.0, 83.0), (46.0, 82.0)] as [(CGFloat, CGFloat)], id: \.0) { x, y in person(x, y, k) }
            box(0, 34, 1.4, 90, k, red)
        }
    }

    /// The i-th real poster in a frame, or `fallback` when there isn't one.
    @ViewBuilder
    private func slot(_ i: Int, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ k: CGFloat,
                      frame: Color = Color(hex: 0x1C1C22), @ViewBuilder fallback: () -> some View) -> some View {
        if posters.indices.contains(i) {
            box(x0 - 0.8, y0 - 0.8, x1 + 0.8, y1 + 0.8, k, frame, radius: 0.6)
            posters[i].resizable().scaledToFill()
                .frame(width: (x1 - x0) * k, height: (y1 - y0) * k).clipped()
                .offset(x: x0 * k, y: y0 * k)
        } else if drawnPosters {
            fallback()
        }
    }

    /// A little film poster: a sky, a sun or moon, hills, a title bar.
    private func poster(_ i: Int, _ x: CGFloat, _ y: CGFloat, _ k: CGFloat) -> some View {
        let skies: [[Color]] = [[Color(hex: 0xFF8A3D), Color(hex: 0x8E1B5A)], [Color(hex: 0x1D3B8C), Color(hex: 0x0A0F2E)], [Color(hex: 0x2BB3A0), Color(hex: 0x0E3A4F)]]
        return ZStack(alignment: .topLeading) {
            box(x - 0.8, y - 0.8, x + 15.8, y + 24.8, k, Color(hex: 0x1C1C22), radius: 0.8)
            box(x, y, x + 15, y + 24, k, LinearGradient(colors: skies[i], startPoint: .top, endPoint: .bottom))
            Circle().fill(i == 1 ? Color(hex: 0xF4F1DE) : Color(hex: 0xFFE29A))
                .frame(width: 5 * k).offset(x: (x + (i == 1 ? 9 : 5)) * k, y: (y + 4) * k)
            Path { p in
                p.move(to: CGPoint(x: x * k, y: (y + 19) * k)); p.addLine(to: CGPoint(x: (x + 5) * k, y: (y + 13) * k))
                p.addLine(to: CGPoint(x: (x + 9) * k, y: (y + 17) * k)); p.addLine(to: CGPoint(x: (x + 12) * k, y: (y + 12) * k))
                p.addLine(to: CGPoint(x: (x + 15) * k, y: (y + 16) * k)); p.addLine(to: CGPoint(x: (x + 15) * k, y: (y + 24) * k))
                p.addLine(to: CGPoint(x: x * k, y: (y + 24) * k)); p.closeSubpath()
            }
            .fill(Color.black.opacity(0.55))
            box(x + 2.5, y + 20, x + 12.5, y + 21.3, k, Color.white.opacity(0.85))
        }
    }

    /// A person seen from afar: a head and a body.
    private func person(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, scale: CGFloat = 1) -> some View {
        ZStack(alignment: .topLeading) {
            Circle().fill(color).frame(width: 2.8 * scale * k).offset(x: (x - 1.4 * scale) * k, y: (y - 3.6 * scale) * k)
            box(x - 1.8 * scale, y - 0.8 * scale, x + 1.8 * scale, y + 8 * scale, k, color, radius: 1.4 * scale)
        }
    }

    /// The classic: a vertical CINEMA sign in red neon, a triangular marquee with chasing bulbs.
    private func neon(_ k: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            box(10, 30, 90, 90, k, color)
            windows(16, 34, cols: 5, rows: 2, w: 9, h: 7, gapX: 5, gapY: 5, k, lit: 0.55)
            // The blade sign
            box(44, 2, 56, 50, k, color, radius: 1.5)
            box(45, 3, 55, 49, k, Color(hex: 0xE03131).opacity(0.25), radius: 1)
            VStack(spacing: 0) {
                ForEach(Array(String(localized: "CINEMA").enumerated()), id: \.offset) { _, c in
                    Text(String(c)).font(.system(size: 6.4 * k, weight: .black)).foregroundStyle(Color(hex: 0xFF5A5A))
                        .shadow(color: Color(hex: 0xFF3B3B), radius: 2 * k)
                }
            }
            .frame(width: 12 * k, height: 46 * k).offset(x: 44 * k, y: 3 * k)
            // The marquee, with the name in black letters on white
            Path { p in
                p.move(to: CGPoint(x: 4 * k, y: 60 * k)); p.addLine(to: CGPoint(x: 50 * k, y: 52 * k))
                p.addLine(to: CGPoint(x: 96 * k, y: 60 * k)); p.addLine(to: CGPoint(x: 96 * k, y: 72 * k))
                p.addLine(to: CGPoint(x: 4 * k, y: 72 * k)); p.closeSubpath()
            }.fill(gold)
            box(7, 61, 93, 70, k, Color(hex: 0xFFF8E8))
            label(name.uppercased(), 9, 61.5, 91, 69.5, k, color: .black, size: 6, weight: .heavy)
            bulbs(6, 94, 73.5, k, step: 2.8)
            // The ticket booth and doors
            box(42, 76, 58, 90, k, gold, radius: 1)
            box(44, 78, 56, 84, k, window.opacity(0.9), radius: 3)
            ForEach([22.0, 66.0] as [CGFloat], id: \.self) { x in box(x, 76, x + 12, 90, k, window.opacity(0.7)) }
            ForEach(Array([11.0, 80.0].enumerated()), id: \.offset) { i, x in
                slot(i, x, 75, x + 9, 88, k, frame: gold) { box(x, 75, x + 9, 88, k, window.opacity(0.4)) }
            }
        }
    }

    /// A little Latin Quarter arthouse: a narrow old building between its neighbours, a green awning.
    private func arthouse(_ k: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            box(0, 30, 24, 90, k, color.opacity(0.75))
            box(76, 24, 100, 90, k, color.opacity(0.75))
            windows(4, 36, cols: 2, rows: 3, w: 6, h: 8, gapX: 4, gapY: 6, k, lit: 0.35)
            windows(80, 30, cols: 2, rows: 4, w: 6, h: 8, gapX: 4, gapY: 5, k, lit: 0.35)
            Path { p in
                p.move(to: CGPoint(x: 24 * k, y: 14 * k)); p.addLine(to: CGPoint(x: 28 * k, y: 6 * k))
                p.addLine(to: CGPoint(x: 72 * k, y: 6 * k)); p.addLine(to: CGPoint(x: 76 * k, y: 14 * k)); p.closeSubpath()
            }.fill(color)
            box(24, 14, 76, 90, k, color)
            windows(30, 18, cols: 3, rows: 3, w: 9, h: 10, gapX: 6.5, gapY: 6, k)
            // The sign above the awning, in plain letters
            box(26, 56, 74, 63, k, Color(hex: 0xF4ECD8), radius: 0.6)
            label(name, 27, 56.3, 73, 62.7, k, color: Color(hex: 0x1D4A32), size: 5.5, weight: .bold, design: .serif)
            // Green striped awning
            Path { p in
                p.move(to: CGPoint(x: 24 * k, y: 64 * k)); p.addLine(to: CGPoint(x: 76 * k, y: 64 * k))
                p.addLine(to: CGPoint(x: 79 * k, y: 70 * k)); p.addLine(to: CGPoint(x: 21 * k, y: 70 * k)); p.closeSubpath()
            }.fill(Color(hex: 0x1D5B3A))
            ForEach(0..<8, id: \.self) { i in box(25 + CGFloat(i) * 7, 64, 28 + CGFloat(i) * 7, 70, k, Color.white.opacity(0.25)) }
            // Posters and the door
            ForEach(Array([27.0, 63.0].enumerated()), id: \.offset) { i, x in
                slot(i, x + 0.8, 73, x + 9.2, 86, k, frame: Color(hex: 0xF4ECD8)) {
                    box(x, 73, x + 10, 87, k, Color(hex: 0xF4ECD8), radius: 0.4)
                    box(x + 1, 74, x + 9, 86, k, Color(hex: 0x8E1B22))
                }
            }
            box(41, 73, 59, 90, k, window.opacity(0.8))
            // A Paris street lamp
            box(88, 52, 89, 90, k, color)
            Circle().fill(window).frame(width: 4 * k).offset(x: 86.5 * k, y: 49 * k)
                .shadow(color: window, radius: 3 * k)
        }
    }

    /// MK2: a designer cinema. A floating roof, a warm glass upper floor with hanging lamps and bookshelves,
    /// the long white band with the name, and the foyer's colourful seats behind the glass.
    private func modern(_ k: CGFloat) -> some View {
        let seats = [Color(hex: 0xE63946), Color(hex: 0xF4A261), Color(hex: 0xE9C46A), Color(hex: 0x2A9D8F), Color(hex: 0xF28AB2), Color(hex: 0x457B9D)]
        return ZStack(alignment: .topLeading) {
            // The roof slab, floating over the glass
            box(-2, 6, 102, 10, k, color)
            ForEach([8.0, 92.0] as [CGFloat], id: \.self) { x in box(x, 10, x + 1.6, 90, k, color) }
            // The upper floor: warm light, pendant lamps, bookshelves
            box(4, 10, 96, 46, k, LinearGradient(colors: [window.opacity(0.4), window.opacity(0.75)], startPoint: .top, endPoint: .bottom))
            ForEach(0..<6, id: \.self) { i in
                let x = 14 + CGFloat(i) * 13
                box(x - 0.15, 10, x + 0.15, 17, k, color.opacity(0.8))
                Circle().fill(Color(hex: 0xFFF3D0)).frame(width: 3 * k).offset(x: (x - 1.5) * k, y: 16.5 * k)
                    .shadow(color: Color(hex: 0xFFE29A), radius: 2 * k)
            }
            ForEach(0..<14, id: \.self) { i in
                let x = 58 + CGFloat(i) * 2.5, h = CGFloat([7, 6, 8, 5, 7, 6, 8, 7, 5, 6, 8, 7, 6, 7][i])
                box(x, 44 - h, x + 1.9, 44, k, seats[i % seats.count].opacity(0.85))
            }
            box(56, 44, 94, 45, k, color)
            ForEach([(20.0, 36.0), (28.0, 37.0), (40.0, 36.0)] as [(CGFloat, CGFloat)], id: \.0) { x, y in person(x, y, k, scale: 0.9) }
            ForEach(0..<7, id: \.self) { i in box(4 + CGFloat(i) * 15.3, 10, 4.5 + CGFloat(i) * 15.3, 46, k, color.opacity(0.85)) }
            // The white band with the name, the slim orange line
            box(0, 46, 100, 58, k, Color(hex: 0xF7F7F5))
            box(0, 45.4, 100, 46.2, k, color)
            label(name, 3, 46.5, 97, 57.5, k, color: .black, size: 7.6, weight: .heavy)
            box(0, 58, 100, 59.2, k, Color(hex: 0xFF7A1A))
            // The foyer: warm glass, colourful seats, people
            box(4, 59.2, 96, 90, k, LinearGradient(colors: [window.opacity(0.65), window.opacity(0.9)], startPoint: .top, endPoint: .bottom))
            ForEach(Array([24.0, 45.0, 66.0].enumerated()), id: \.offset) { i, x in
                slot(i, x, 62, x + 10, 76, k, frame: Color(hex: 0xF7F7F5)) { EmptyView() }
            }
            ForEach(0..<6, id: \.self) { i in
                let x = 22 + CGFloat(i) * 11
                box(x, 81, x + 8, 86, k, seats[i], radius: 2)
                box(x, 78, x + 8, 82, k, seats[i].opacity(0.85), radius: 1.5)
            }
            ForEach([(14.0, 80.0), (55.0, 76.0), (84.0, 80.0)] as [(CGFloat, CGFloat)], id: \.0) { x, y in person(x, y, k) }
            ForEach(0..<7, id: \.self) { i in box(4 + CGFloat(i) * 15.3, 59.2, 4.5 + CGFloat(i) * 15.3, 90, k, color.opacity(0.85)) }
            // A tree in its planter outside
            Circle().fill(color).frame(width: 16 * k).offset(x: -6 * k, y: 58 * k)
            Circle().fill(color).frame(width: 11 * k).offset(x: 2 * k, y: 63 * k)
            box(1, 72, 3, 86, k, color)
            box(-2, 84, 7, 90, k, color, radius: 0.8)
        }
    }
}

#if canImport(UIKit)
/// A film for a poster on your cinema's front, and why it's there.
struct FacadeFilm: Hashable {
    enum Why { case loved, otw, forYou }
    let id: String
    let title: String
    let poster: String
    let why: Why
}

extension Store {
    /// The films for your cinema's front, best first: your best-rated films seen there; then your OTW, those
    /// showing there first; then films you'd likely enjoy (well rated, in the genres you rate highest).
    func facadeFilms(at cinema: String, count: Int = 3) -> [FacadeFilm] {
        let byId = Dictionary(films.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var out: [FacadeFilm] = []
        func add(_ id: String, _ title: String?, _ poster: String?, _ why: FacadeFilm.Why) {
            guard out.count < count, let poster, !poster.isEmpty, !out.contains(where: { $0.id == id }) else { return }
            out.append(FacadeFilm(id: id, title: title ?? "", poster: poster, why: why))
        }
        // 1. Loved there: 3.5 stars and more, best first, then the most recent
        let there = seen.filter { e in (e.value.cn.map { sameCinema($0, cinema) } ?? false) && e.value.value >= 3.5 }
            .sorted { ($0.value.value, $0.value.d) > ($1.value.value, $1.value.d) }
        for (id, e) in there { add(id, e.t ?? byId[id]?.title, byId[id]?.poster ?? e.p, .loved) }

        // 2. OTW: the ones showing at this cinema first, then the best rated
        let here = Set(filmsShowing(at: cinema).map(\.id))
        func rank(_ f: Film) -> (Int, Double) { (here.contains(f.id) ? 1 : 0, f.average ?? 0) }
        let otw = favs.compactMap { byId[$0] }.filter { seen[$0.id] == nil }.sorted { rank($0) > rank($1) }
        for f in otw { add(f.id, f.title, f.poster, .otw) }

        // 3. For you: showing now (here first), well rated, in the genres you rated highest
        var taste: [String: Double] = [:]
        for (id, e) in seen where e.value >= 4 { for g in byId[id]?.genres ?? [] { taste[g, default: 0] += e.value - 3 } }
        let top = max(taste.values.max() ?? 1, 0.5)
        func score(_ f: Film) -> Double {
            let liking = f.genres.map { (taste[$0] ?? 0) / top }.max() ?? 0
            return (f.average ?? 2.5) + liking * 1.2 + (here.contains(f.id) ? 0.4 : 0)
        }
        let candidates = (filmsShowing(at: cinema) + nowShowing).filter { seen[$0.id] == nil && !favs.contains($0.id) }
        for f in candidates.sorted(by: { score($0) > score($1) }) { add(f.id, f.title, f.poster, .forYou) }
        return out
    }

    /// The posters of `facadeFilms`, from the phone or downloaded, ready to draw.
    func facadePosters(at cinema: String, count: Int = 3) async -> [Image] {
        var out: [Image] = []
        for f in facadeFilms(at: cinema, count: count) {
            if let ui = await PosterCache.shared.image(f.poster) { out.append(Image(uiImage: ui)) }
        }
        return out
    }
}
#endif
