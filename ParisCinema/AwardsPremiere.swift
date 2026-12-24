import SwiftUI

// MARK: - The red-carpet arrival, on nomination day
//
// Opens the app once per ceremony, while its calendar runs and before any pick (Awards.premiereDue):
// the animal walks the red carpet to an old picture palace under the flashes, the camera follows it
// through the doors, the most nominated films come up on the screen, then every nominated film,
// then "What's your guess?" opens the ballot. About fifteen seconds; Skip goes straight to the question.

struct AwardsPremiereView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(Store.self) private var store
    let key: String
    /// "Fill in my ballot": called as the cover closes.
    var onBallot: () -> Void = {}

    enum Phase: Int, Comparable {
        case street, doors, films, wall, guess
        static func < (a: Phase, b: Phase) -> Bool { a.rawValue < b.rawValue }
    }
    @State private var phase: Phase = .street
    /// 0: the animal at the bottom of the carpet, 1: at the doors.
    @State private var walk: CGFloat = 0
    @State private var spotlight = 0
    @State private var shown = 0
    @State private var flashes: [(CGFloat, CGFloat)] = []

    private var ceremony: Ceremony? { Awards.shared.ceremony(key) }
    /// The films on the screen one by one before the wall of every nominee.
    private static let spotlights = 5

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let c = ceremony {
                if phase < .films {
                    PremiereStreet(ceremony: c, walk: walk, flashes: flashes, doorsOpen: phase == .doors, poster: poster)
                        // The camera follows the animal, then goes through the doors
                        .scaleEffect(1 + walk * 0.55 + (phase == .doors ? 2.8 : 0), anchor: UnitPoint(x: 0.5, y: 0.52))
                        .ignoresSafeArea()
                        .transition(.opacity)
                }
                if phase >= .films {
                    PremiereAuditorium(cesar: c.isCesar).ignoresSafeArea().transition(.opacity)
                    screen(c).transition(.opacity)
                }
                // Through the doors: the light of the foyer
                LinearGradient(colors: [AwardsLook.lightGold, .white], startPoint: .bottom, endPoint: .top)
                    .opacity(phase == .doors ? 0.85 : 0).ignoresSafeArea().allowsHitTesting(false)
                if phase == .guess { guess(c).transition(.move(edge: .bottom).combined(with: .opacity)) }
                if phase < .guess {
                    Button { skip(c) } label: {
                        Text("Skip").font(.subheadline.weight(.semibold)).padding(.horizontal, 14).padding(.vertical, 7)
                            .background(.black.opacity(0.45), in: Capsule())
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(.horizontal, 18).padding(.top, 8)
                }
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .task { await play() }
        .task { await flash() }
    }

    // MARK: The show

    private func play() async {
        guard let c = ceremony else { return }
        Awards.shared.premiereSeen(c)
        if reduceMotion { skip(c); return }
        withAnimation(.easeInOut(duration: 3.6)) { walk = 1 }
        guard await wait(3.5) else { return }
        withAnimation(.easeIn(duration: 0.8)) { phase = .doors }
        guard await wait(0.9) else { return }
        withAnimation(.easeOut(duration: 0.6)) { phase = .films }
        for i in 0..<min(Self.spotlights, c.filmOrder.count) {
            withAnimation(.spring(duration: 0.5)) { spotlight = i }
            guard await wait(1.3) else { return }
        }
        withAnimation(.easeInOut(duration: 0.4)) { phase = .wall }
        let n = c.filmOrder.count, step = min(0.12, 2.6 / Double(max(1, n)))
        for i in 1...max(1, n) {
            withAnimation(.easeOut(duration: 0.3)) { shown = i }
            guard await wait(step) else { return }
        }
        guard await wait(0.7) else { return }
        withAnimation(.spring(duration: 0.6)) { phase = .guess }
    }

    /// Waits, and says whether the show goes on (not closed, not skipped).
    private func wait(_ s: Double) async -> Bool {
        try? await Task.sleep(for: .seconds(s))
        return !Task.isCancelled && phase != .guess
    }

    private func skip(_ c: Ceremony) {
        walk = 1
        shown = c.filmOrder.count
        withAnimation(.easeInOut(duration: 0.5)) { phase = .guess }
    }

    /// The photographers along the carpet, while the animal walks.
    private func flash() async {
        while !Task.isCancelled && phase < .films {
            let side: [(CGFloat, CGFloat)] = (0..<Int.random(in: 1...3)).map { _ in
                let left = Bool.random()
                return (left ? .random(in: 0.04...0.24) : .random(in: 0.76...0.96), .random(in: 0.62...0.9))
            }
            flashes = side
            try? await Task.sleep(for: .milliseconds(Int.random(in: 90...160)))
            flashes = []
            try? await Task.sleep(for: .milliseconds(Int.random(in: 120...380)))
        }
    }

    private func poster(_ c: Ceremony, _ id: String?, width: CGFloat) -> some View {
        let f = c.film(id)
        return PosterTile(title: f?.title ?? "", cat: .D, width: width,
                          url: f?.poster ?? f?.app.flatMap { store.index[$0]?.poster }, year: f?.year.map(String.init))
    }

    // MARK: On the screen

    @ViewBuilder
    private func screen(_ c: Ceremony) -> some View {
        VStack(spacing: 14) {
            Text(c.numbered).font(.caption.weight(.bold)).textCase(.uppercase).tracking(2.5).foregroundStyle(AwardsLook.gold)
                .padding(.top, 20)
            if phase == .films, let id = c.filmOrder[safe: spotlight], let f = c.film(id) {
                Text("The nominees are…").font(.system(.title3, design: .serif).italic()).foregroundStyle(.white.opacity(0.8))
                Spacer(minLength: 0)
                VStack(spacing: 12) {
                    poster(c, id, width: 190)
                        .shadow(color: AwardsLook.gold.opacity(0.5), radius: 24)
                    Text(f.title).font(.system(.title, design: .serif).weight(.bold)).multilineTextAlignment(.center)
                    Text(f.nominations == 1 ? String(localized: "1 nomination") : String(localized: "\(f.nominations) nominations"))
                        .font(.headline).foregroundStyle(AwardsLook.lightGold)
                    Text(c.categories(of: id).prefix(3).map(\.name).joined(separator: " · "))
                        .font(.footnote).multilineTextAlignment(.center).opacity(0.8)
                }
                .id(id)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)))
                .padding(.horizontal, 40)
                Spacer(minLength: 0)
            } else {
                Text(String(localized: "\(c.filmOrder.count) films in the running"))
                    .font(.system(.title2, design: .serif).weight(.bold))
                wall(c).opacity(phase == .guess ? 0.35 : 1)
                Spacer(minLength: 0)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
    }

    /// Every nominated film, most nominations first, as small posters filling the screen.
    private func wall(_ c: Ceremony) -> some View {
        GeometryReader { g in
            let ids = c.filmOrder, n = max(1, ids.count), gap: CGFloat = 6
            // As many columns as it takes for every poster to fit
            let cols = (3...12).first { k in
                let w = (g.size.width - gap * CGFloat(k - 1)) / CGFloat(k)
                return CGFloat((n + k - 1) / k) * (w * 1.5 + gap) <= g.size.height
            } ?? 12
            let w = (g.size.width - gap * CGFloat(cols - 1)) / CGFloat(cols)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(w), spacing: gap), count: cols), spacing: gap) {
                ForEach(Array(ids.enumerated()), id: \.element) { i, id in
                    poster(c, id, width: w)
                        .opacity(i < shown ? 1 : 0)
                        .scaleEffect(i < shown ? 1 : 0.6)
                }
            }
        }
    }

    // MARK: The question

    private func guess(_ c: Ceremony) -> some View {
        VStack(spacing: 12) {
            Text("What's your guess?").font(.system(size: 34, weight: .bold, design: .serif))
            Text(String(localized: "\(c.categories.count) prizes to call. Who will win, who should? Your ballot locks when the show starts: \(c.startDate.map { $0.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute()) } ?? "")."))
                .font(.subheadline).multilineTextAlignment(.center).opacity(0.85)
            Button {
                dismiss()
                onBallot()
            } label: {
                Text("Fill in my ballot").font(.headline).foregroundStyle(.black)
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(AwardsLook.gold, in: Capsule())
            }
            .padding(.top, 6)
            Button("Later") { dismiss() }.font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
        }
        .foregroundStyle(.white)
        .padding(24)
        .background(.black.opacity(0.8), in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(AwardsLook.gold.opacity(0.6), lineWidth: 1))
        .padding(.horizontal, 18)
        .frame(maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, 24)
    }
}

// MARK: - The street: an old picture palace at the end of a red carpet

private struct PremiereStreet<Poster: View>: View {
    let ceremony: Ceremony
    let walk: CGFloat
    let flashes: [(CGFloat, CGFloat)]
    let doorsOpen: Bool
    let poster: (Ceremony, String?, CGFloat) -> Poster

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let ground = h * 0.6, cesar = ceremony.isCesar
            ZStack {
                LinearGradient(colors: [Color(hex: 0x05071A), Color(hex: 0x1A1238), Color(hex: 0x3C1B3E)], startPoint: .top, endPoint: .bottom)
                NightStars().frame(height: ground)
                    .frame(maxHeight: .infinity, alignment: .top)
                Beams()
                // The building
                Palace(ceremony: ceremony, doorsOpen: doorsOpen, poster: poster)
                    .frame(width: w * 0.86, height: ground - h * 0.12)
                    .position(x: w / 2, y: h * 0.12 + (ground - h * 0.12) / 2)
                // The pavement and the carpet
                Rectangle().fill(LinearGradient(colors: [Color(hex: 0x2A2630), Color(hex: 0x0D0B10)], startPoint: .top, endPoint: .bottom))
                    .frame(height: h - ground).frame(maxHeight: .infinity, alignment: .bottom)
                Carpet(top: ground, topWidth: w * 0.26)
                    .fill(LinearGradient(colors: [AwardsLook.carpetDeep, AwardsLook.carpet], startPoint: .top, endPoint: .bottom))
                Ropes(top: ground, topWidth: w * 0.26)
                Photographers(top: ground)
                PaparazziFlashes(points: flashes)
                // The animal, in its bow tie, walking up to the doors
                Group {
                    if BodyKind.at(.calendars, StoryAnimal.emoji) != nil {
                        AnimalPicture(emoji: StoryAnimal.emoji, place: .calendars, size: 84 - walk * 58, outfit: cesar ? .bowTie : .topHat, act: .walk)
                    } else {
                        DressedAnimal(size: 112 - walk * 78, outfit: cesar ? .bowTie : .topHat)
                    }
                }
                    .shadow(color: .black.opacity(0.5), radius: 6, y: 4)
                    .position(x: w / 2, y: h * 0.9 - walk * (h * 0.9 - ground - 16))
            }
        }
    }
}

private struct Palace<Poster: View>: View {
    let ceremony: Ceremony
    let doorsOpen: Bool
    let poster: (Ceremony, String?, CGFloat) -> Poster

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let stone = LinearGradient(colors: [Color(hex: 0x5A4232), Color(hex: 0x2C1F18)], startPoint: .top, endPoint: .bottom)
            ZStack(alignment: .top) {
                // Art deco steps at the top, then the front
                VStack(spacing: 0) {
                    Rectangle().fill(stone).frame(width: w * 0.3, height: h * 0.06)
                    Rectangle().fill(stone).frame(width: w * 0.55, height: h * 0.06)
                    Rectangle().fill(stone).frame(width: w * 0.8, height: h * 0.08)
                    Rectangle().fill(stone).frame(width: w, height: h * 0.8)
                }
                .overlay(alignment: .top) {
                    // Pilasters
                    HStack { ForEach(0..<6, id: \.self) { _ in
                        Rectangle().fill(.black.opacity(0.18)).frame(width: w * 0.025); Spacer(minLength: 0) } }
                        .padding(.horizontal, w * 0.04).frame(width: w, height: h * 0.8)
                        .offset(y: h * 0.2)
                }
                // The blade sign, its letters lit
                VStack(spacing: 1) {
                    ForEach(Array((ceremony.isCesar ? "CINÉMA" : "THEATRE").enumerated()), id: \.offset) { _, ch in
                        Text(String(ch)).font(.system(size: h * 0.048, weight: .black, design: .serif))
                    }
                }
                .foregroundStyle(AwardsLook.lightGold)
                .shadow(color: AwardsLook.gold, radius: 6)
                .padding(.vertical, 6).frame(width: w * 0.13)
                .background(Color(hex: 0x6E0E1C), in: RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(AwardsLook.gold, lineWidth: 2))
                .offset(y: h * 0.02)
                // The marquee
                VStack(spacing: 3) {
                    Text(ceremony.numbered).font(.system(size: h * 0.04, weight: .heavy)).textCase(.uppercase).tracking(1.5)
                        .foregroundStyle(AwardsLook.gold).lineLimit(1).minimumScaleFactor(0.5)
                    Text("THE NOMINEES").font(.system(size: h * 0.06, weight: .black, design: .serif)).foregroundStyle(.white)
                        .lineLimit(1).minimumScaleFactor(0.5)
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
                .frame(width: w * 0.92)
                .background(Color.black, in: Rectangle())
                .overlay(alignment: .top) { BulbGrid(step: 7, color: AwardsLook.lightGold).frame(height: 7) }
                .overlay(alignment: .bottom) { BulbGrid(step: 7, color: AwardsLook.lightGold).frame(height: 7) }
                .shadow(color: AwardsLook.gold.opacity(0.7), radius: 14)
                .offset(y: h * 0.47)
                // Posters either side, glowing doors in the middle
                HStack(alignment: .bottom, spacing: w * 0.03) {
                    poster(ceremony, ceremony.filmOrder[safe: 0], w * 0.15)
                        .overlay(Rectangle().strokeBorder(AwardsLook.gold, lineWidth: 2))
                    ForEach(0..<3, id: \.self) { _ in
                        UnevenRoundedRectangle(topLeadingRadius: w * 0.06, topTrailingRadius: w * 0.06)
                            .fill(LinearGradient(colors: doorsOpen ? [.white, AwardsLook.lightGold] : [AwardsLook.lightGold.opacity(0.9), Color(hex: 0xB0601A)],
                                                 startPoint: .top, endPoint: .bottom))
                            .overlay(Rectangle().fill(.black.opacity(0.35)).frame(width: 1.5))
                            .frame(width: w * 0.12, height: h * 0.25)
                            .shadow(color: AwardsLook.gold.opacity(doorsOpen ? 1 : 0.6), radius: doorsOpen ? 30 : 12)
                    }
                    poster(ceremony, ceremony.filmOrder[safe: 1], w * 0.15)
                        .overlay(Rectangle().strokeBorder(AwardsLook.gold, lineWidth: 2))
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
    }
}

private struct Carpet: Shape {
    let top: CGFloat
    let topWidth: CGFloat
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX - topWidth / 2, y: top))
        p.addLine(to: CGPoint(x: r.midX + topWidth / 2, y: top))
        p.addLine(to: CGPoint(x: r.maxX + r.width * 0.15, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX - r.width * 0.15, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// Gold posts and red ropes along both edges of the carpet, bigger as they come closer.
private struct Ropes: View {
    let top: CGFloat
    let topWidth: CGFloat
    var body: some View {
        Canvas { ctx, s in
            let ts: [CGFloat] = [0.06, 0.2, 0.4, 0.68, 1.02]
            for side in [-1.0, 1.0] as [CGFloat] {
                func at(_ t: CGFloat) -> CGPoint {
                    let half = topWidth / 2 + (s.width * 0.65 - topWidth / 2) * t
                    return CGPoint(x: s.width / 2 + side * (half + 6 + 10 * t), y: top + (s.height - top) * t)
                }
                for (a, b) in zip(ts, ts.dropFirst()) {
                    let p = at(a), q = at(b), hp = 10 + 40 * a, hq = 10 + 40 * b
                    var rope = Path()
                    rope.move(to: CGPoint(x: p.x, y: p.y - hp))
                    rope.addQuadCurve(to: CGPoint(x: q.x, y: q.y - hq),
                                      control: CGPoint(x: (p.x + q.x) / 2, y: (p.y - hp + q.y - hq) / 2 + 8 + 20 * b))
                    ctx.stroke(rope, with: .color(Color(hex: 0xC4102A)), lineWidth: 1.5 + 5 * b)
                }
                for t in ts {
                    let p = at(t), hp = 10 + 40 * t, wp = 2 + 6 * t
                    ctx.fill(Path(roundedRect: CGRect(x: p.x - wp / 2, y: p.y - hp, width: wp, height: hp), cornerRadius: wp / 2),
                             with: .color(AwardsLook.gold))
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - wp, y: p.y - hp - wp, width: wp * 2, height: wp * 2)), with: .color(AwardsLook.lightGold))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Dark rows of photographers behind the ropes.
private struct Photographers: View {
    let top: CGFloat
    var body: some View {
        Canvas { ctx, s in
            for row in 0..<3 {
                let t = CGFloat(row) / 3 + 0.25, y = top + (s.height - top) * t, size = 12 + 26 * t
                for side in [-1.0, 1.0] as [CGFloat] {
                    for k in 0..<3 {
                        let x = s.width / 2 + side * (s.width * (0.3 + 0.28 * t) + CGFloat(k) * size * 1.1)
                        ctx.fill(Path(ellipseIn: CGRect(x: x - size * 0.3, y: y - size * 1.5, width: size * 0.6, height: size * 0.6)),
                                 with: .color(.black.opacity(0.85)))
                        ctx.fill(Path(roundedRect: CGRect(x: x - size * 0.45, y: y - size * 0.95, width: size * 0.9, height: size * 1.2),
                                      cornerRadius: size * 0.3), with: .color(.black.opacity(0.85)))
                        // The camera
                        ctx.fill(Path(CGRect(x: x - size * 0.25 - side * size * 0.2, y: y - size * 1.35, width: size * 0.5, height: size * 0.32)),
                                 with: .color(Color(hex: 0x2A2A2A)))
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct NightStars: View {
    var body: some View {
        Canvas { ctx, s in
            for i in 0..<70 {
                // Fixed places: the same sky every frame
                let x = CGFloat((i * 7919) % 1000) / 1000 * s.width, y = CGFloat((i * 104_729) % 1000) / 1000 * s.height * 0.8
                let r: CGFloat = i % 5 == 0 ? 1.4 : 0.8
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.white.opacity(i % 3 == 0 ? 0.9 : 0.5)))
            }
        }
        .allowsHitTesting(false)
    }
}

/// Two searchlights sweeping the sky behind the palace.
private struct Beams: View {
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, s in
                for (x, phase) in [(0.22, 0.0), (0.78, 2.0)] as [(CGFloat, Double)] {
                    let base = CGPoint(x: s.width * x, y: s.height * 0.6)
                    let a = (-90 + sin(t * 0.7 + phase) * 28) * .pi / 180, spread = 0.06, len = s.height
                    var beam = Path()
                    beam.move(to: base)
                    beam.addLine(to: CGPoint(x: base.x + cos(a - spread) * len, y: base.y + sin(a - spread) * len))
                    beam.addLine(to: CGPoint(x: base.x + cos(a + spread) * len, y: base.y + sin(a + spread) * len))
                    beam.closeSubpath()
                    ctx.fill(beam, with: .linearGradient(Gradient(colors: [.white.opacity(0.28), .clear]), startPoint: base,
                                                         endPoint: CGPoint(x: base.x + cos(a) * len * 0.7, y: base.y + sin(a) * len * 0.7)))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Inside: the auditorium, its curtains drawn back on the screen

private struct PremiereAuditorium: View {
    let cesar: Bool
    var body: some View {
        let look = AwardsLook(cesar: cesar)
        let velvet = look.curtain.map { [$0.light, $0.deep] } ?? [AwardsLook.carpet, AwardsLook.carpetDeep]
        ZStack {
            LinearGradient(colors: look.wall, startPoint: .top, endPoint: .bottom)
            HStack {
                LinearGradient(colors: velvet, startPoint: .leading, endPoint: .trailing).frame(width: 22)
                Spacer()
                LinearGradient(colors: velvet.reversed(), startPoint: .leading, endPoint: .trailing).frame(width: 22)
            }
            AwardsLights(cesar: cesar)
        }
    }
}
