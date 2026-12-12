import SwiftUI

// MARK: - The film invite picture, in the story's style

/// What the invite picture shows, as plain values (so it can be drawn anywhere).
struct InviteArtInfo {
    var title: String
    var poster: Image?
    var day: String          // "Saturday 13 December"
    var time: String         // "20:30"
    var cinema: String
    var address: String = ""
    var version: String? = nil
    var duration: String? = nil
    var month: Int
    var from: String = ""
    /// "Our 10th film together!", when it is one.
    var milestone: String? = nil
}

/// Two looks for the invite: a cinema ticket in front of the cinema itself, or the film on the big screen.
enum InviteArtStyle: String, CaseIterable, Identifiable {
    /// The first picture: the poster in the app's colours. `cinema`: the front of the cinema you'll see it in.
    case classic, ticket, cinema
    var id: String { rawValue }
    var label: LocalizedStringKey {
        switch self {
        case .classic: return "Poster"
        case .ticket: return "Ticket"
        case .cinema: return "Cinema"
        }
    }
}

/// The ticket's look: each chain in its own colours (MK2 an old-fashioned ticket), the others a cream ticket.
struct TicketLook {
    let paper: Color
    let ink: Color
    let accent: Color
    let edge: Color
    /// A band across the top in the chain's colour, with the cinema's name.
    let band: Color?
    let bandText: Color
    let serif: Bool
    let retro: Bool

    static func of(_ cinema: String, accent: Color) -> TicketLook {
        switch CinemaStyle.of(cinema) {
        case .modern:   // MK2: an old paper ticket, typewriter time, a red rubber stamp
            return TicketLook(paper: Color(hex: 0xEDE0BE), ink: Color(hex: 0x3B2A1A), accent: Color(hex: 0xB3261E), edge: Color(hex: 0x8C6E45),
                              band: nil, bandText: .clear, serif: true, retro: true)
        case .neon:     // Pathé: yellow and black
            return TicketLook(paper: Color(hex: 0xFFC72C), ink: Color(hex: 0x111111), accent: Color(hex: 0x111111), edge: Color(hex: 0x111111),
                              band: Color(hex: 0x111111), bandText: Color(hex: 0xFFC72C), serif: false, retro: false)
        case .multiplex: // UGC: navy and royal blue on white
            return TicketLook(paper: .white, ink: Color(hex: 0x00134D), accent: Color(hex: 0x08288B), edge: Color(hex: 0x00134D),
                              band: Color(hex: 0x00134D), bandText: .white, serif: false, retro: false)
        default:
            return TicketLook(paper: Color(hex: 0xF7F1E3), ink: Color(hex: 0x1B1B22), accent: accent, edge: Color(hex: 0xFFD27A),
                              band: nil, bandText: .clear, serif: true, retro: false)
        }
    }
}

struct InviteArt: View {
    let info: InviteArtInfo
    var style: InviteArtStyle = .ticket
    var accent: Color = Color(hex: 0xB3121F)
    var deep: Color = Color(hex: 0x5A0710)

    private let gold = Color(hex: 0xFFD27A)
    private let paper = Color(hex: 0xF7F1E3)
    private let ink = Color(hex: 0x1B1B22)

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                switch style {
                case .cinema: cinemaFront(w, h)
                default: ticket(w, h)
                }
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .foregroundStyle(.white)
    }

    // MARK: A ticket in front of the cinema

    private func ticket(_ w: CGFloat, _ h: CGFloat) -> some View {
        ZStack {
            // The film's poster once on the cinema front, as in the Cinema style: not the same poster three times
            StoryScene(month: info.month, kind: .cinema(info.cinema), posters: info.poster.map { [$0] } ?? [], drawnPosters: false)
            StoryStageFrame(month: info.month, color: accent, deep: deep, full: false, sloth: true)
            // Low enough that the animal hanging from the rod keeps its feet clear of the words
            HandNote(text: String(localized: "Would you join me?"), hand: .marker, size: 27, color: gold, angle: -4, underline: true)
                .position(x: w / 2, y: h * 0.235)
            ticketCard(width: w * 0.86)
                .rotationEffect(.degrees(-2))
                .position(x: w / 2, y: h * 0.47)
            if !info.from.isEmpty {
                HandSignature(name: info.from, color: .white, size: 22).position(x: w * 0.78, y: h * 0.66)
            }
            if let m = info.milestone {
                MilestoneNote(text: m, width: w * 0.42, size: 15)
                    // A chain's ticket is taller, by its band
                    .position(x: w * 0.235, y: h * (TicketLook.of(info.cinema, accent: accent).band == nil ? 0.672 : 0.684))
            }
        }
    }

    /// A cinema ticket: the poster on the left, the session on the right, a torn-off stub.
    private func ticketCard(width: CGFloat) -> some View {
        let look = TicketLook.of(info.cinema, accent: accent)
        let ink = look.ink, paper = look.paper
        _ = paper
        let height = width * 0.5 + (look.band == nil ? 0 : 18)
        return VStack(spacing: 0) {
          if let band = look.band {
            Text(info.cinema.uppercased()).font(.system(size: 10, weight: .black)).tracking(2)
                .foregroundStyle(look.bandText).lineLimit(1).minimumScaleFactor(0.6)
                .padding(.leading, 12).padding(.trailing, width * 0.13 + 12)   // clear of the notch
                .frame(maxWidth: .infinity).frame(height: 18).background(band)
          }
          HStack(spacing: 0) {
            posterView.frame(width: width * 0.31, height: width * 0.44)
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .padding(.leading, width * 0.03)
            VStack(alignment: .leading, spacing: 3) {
                Text(info.title).font(.system(size: 16, weight: .bold, design: look.serif ? .serif : .rounded))
                    .lineLimit(2).minimumScaleFactor(0.7)
                Text(info.day).font(.system(size: 12, weight: .semibold)).opacity(0.75)
                Text(info.time).font(.system(size: 28, weight: .black, design: look.retro ? .monospaced : .rounded)).foregroundStyle(look.accent)
                    .fixedSize()
                HStack(spacing: 6) {
                    if let v = info.version {
                        Text(v).font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .overlay(Capsule().stroke(ink.opacity(0.5), lineWidth: 1))
                    }
                    if let d = info.duration { Text(d).font(.system(size: 11, weight: .medium)).opacity(0.6) }
                }
                // A chain's band already says the cinema: the address gets its line
                if look.band == nil {
                    Text(info.cinema).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                }
                if !info.address.isEmpty {
                    Text(info.address).font(.system(size: 10)).opacity(0.6).lineLimit(look.band == nil ? 1 : 2).minimumScaleFactor(0.7)
                }
            }
            .foregroundStyle(ink)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            // The stub, behind a dotted tear line
            Line().stroke(ink.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .frame(width: 1).padding(.vertical, 8)
            VStack(spacing: 4) {
                Text("🍿").font(.system(size: 18))
                Text("ADMIT TWO").font(.system(size: 9, weight: .heavy)).tracking(1.5)
                    .fixedSize().rotationEffect(.degrees(-90)).frame(width: 14, height: 70)
            }
            .foregroundStyle(look.accent)
            .frame(width: width * 0.13)
          }
        }
        .frame(width: width, height: height)
        .background(TicketShape().fill(look.paper))
        .overlay { if look.retro { RetroPaper().clipShape(TicketShape()) } }
        .clipShape(TicketShape())
        .overlay(TicketShape().stroke(look.edge, lineWidth: 1.5).padding(3))
        .overlay(alignment: .bottomTrailing) {
            if look.retro {
                // A red rubber stamp, a little crooked and faded
                Text("ADMIS").font(.system(size: 11, weight: .black, design: .serif)).tracking(1.5)
                    .foregroundStyle(look.accent.opacity(0.75))
                    .padding(.horizontal, 6).padding(.vertical, 3)
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(look.accent.opacity(0.75), lineWidth: 2))
                    .rotationEffect(.degrees(-16))
                    // Beside the time, before the stub: no word under it
                    .offset(x: -width * 0.145, y: -height * 0.33)
            }
        }
        .shadow(color: .black.opacity(0.45), radius: 10, y: 5)
    }

    // MARK: The cinema where you'll see it, the film on its front

    private func cinemaFront(_ w: CGFloat, _ h: CGFloat) -> some View {
        let pal = MonthPalette.of(info.month)
        return ZStack {
            LinearGradient(colors: [pal.top, pal.top, pal.horizon], startPoint: .top, endPoint: .bottom)
            MonthLayer(month: info.month)
            Ellipse().fill(pal.horizon.opacity(0.6)).blur(radius: 34)
                .frame(width: w * 1.1, height: h * 0.4).position(x: w / 2, y: h * 0.78)
            HStack(spacing: 0) {
                ForEach(0..<3, id: \.self) { _ in
                    LandmarkView(landmark: .rooftops, color: pal.silhouette.opacity(0.55), detail: pal.window.opacity(0.25))
                        .frame(width: w * 0.36, height: h * 0.16, alignment: .bottom)
                }
            }
            .frame(width: w, height: h, alignment: .bottom).padding(.bottom, h * 0.05)
            // The cinema, big, with the film on its posters
            CinemaFacade(name: info.cinema, color: pal.silhouette, window: pal.window, posters: info.poster.map { [$0] } ?? [], drawnPosters: false)
                .frame(width: w * 0.64, height: h * 0.46, alignment: .bottom)
                .frame(width: w, height: h, alignment: .bottomTrailing).padding(.bottom, h * 0.035).padding(.trailing, w * 0.02)
            // In front of the cinema: the film's poster, big, on a stand, under a digital clock showing the session
            VStack(spacing: 5) {
                DigitalClock(time: info.time, width: w * 0.3)
                posterView.frame(width: w * 0.28, height: w * 0.41).clipped()
                    .padding(3).background(gold)
                    .shadow(color: .black.opacity(0.5), radius: 8, y: 4)
                HStack(spacing: w * 0.16) {
                    ForEach(0..<2, id: \.self) { _ in Capsule().fill(pal.silhouette).frame(width: 3, height: h * 0.04) }
                }
            }
            .position(x: w * 0.18, y: h * 0.74)
            PaparazziFlashes(points: [(0.08, 0.93), (0.93, 0.9)])
            StoryStageFrame(month: info.month, color: accent, deep: deep, full: false, sloth: false)
            // The invitation and the session, written above the cinema
            VStack(spacing: 4) {
                HandNote(text: String(localized: "Would you join me?"), hand: .marker, size: 26, color: gold, angle: -3, underline: true)
                    .padding(.bottom, 6)
                Text(info.title).font(.system(size: 21, weight: .bold, design: .serif)).lineLimit(2).minimumScaleFactor(0.7)
                    .multilineTextAlignment(.center)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(info.day).font(.system(size: 14, weight: .semibold))
                    Text(info.time).font(.system(size: 24, weight: .black, design: .rounded)).foregroundStyle(gold)
                    if let v = info.version {
                        Text(v).font(.system(size: 10, weight: .bold)).padding(.horizontal, 5).padding(.vertical, 2)
                            .background(.white.opacity(0.2), in: Capsule())
                    }
                }
                if !info.address.isEmpty {
                    Text("📍 " + info.address).font(.system(size: 11, weight: .medium)).opacity(0.85).lineLimit(1).minimumScaleFactor(0.7)
                }
                if !info.from.isEmpty {
                    HandSignature(name: info.from, color: .white, size: 20)
                        .frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 6).padding(.top, 2)
                }
                if let m = info.milestone {
                    MilestoneNote(text: m, width: w * 0.56).frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .shadow(color: .black.opacity(0.5), radius: 4)
            .padding(.horizontal, 24)
            // From the top down: a long title pushes the rest lower, never the invitation up into the lights
            .padding(.top, h * 0.125)
            .frame(width: w, height: h, alignment: .top)
        }
    }

    // MARK: The film on the big screen

    private func screen(_ w: CGFloat, _ h: CGFloat) -> some View {
        ZStack {
            StoryScene(month: info.month, kind: .landmark(.rooftops))
            LinearGradient(colors: [.black.opacity(0.55), .black.opacity(0.2), .black.opacity(0.6)], startPoint: .top, endPoint: .bottom)
            // The screen, lit, with the poster on it
            RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.92))
                .frame(width: w * 0.5 + 10, height: w * 0.74 + 10)
                .shadow(color: .white.opacity(0.5), radius: 18)
                .position(x: w / 2, y: h * 0.42)
            posterView.frame(width: w * 0.5, height: w * 0.74).clipped()
                .position(x: w / 2, y: h * 0.42)
            StoryStageFrame(month: info.month, color: accent, deep: deep, full: false, sloth: true)
            HandNote(text: String(localized: "join\nme?"), hand: .marker, size: 25, color: gold, angle: -10)
                .position(x: w * 0.12, y: h * 0.28)
            HandArrow(from: CGPoint(x: w * 0.12, y: h * 0.34), to: CGPoint(x: w * 0.22, y: h * 0.39), bend: 0.35)
                .stroke(gold, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
            // The session, on a strip along the bottom like a marquee
            VStack(spacing: 2) {
                Text(info.title).font(.system(size: 19, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(0.6)
                HStack(spacing: 8) {
                    Text(info.day).font(.system(size: 13, weight: .semibold)).lineLimit(1).fixedSize()
                    Text(info.time).font(.system(size: 20, weight: .black, design: .rounded)).foregroundStyle(gold)
                    if let v = info.version { Text(v).font(.system(size: 10, weight: .bold)).padding(.horizontal, 5).padding(.vertical, 2).background(.white.opacity(0.2), in: Capsule()) }
                }
                Text("📍 " + info.cinema).font(.system(size: 12, weight: .semibold)).opacity(0.9).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .frame(width: w * 0.86)
            .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(gold.opacity(0.8), lineWidth: 1))
            .position(x: w / 2, y: h * 0.8)
            if !info.from.isEmpty {
                HandSignature(name: info.from, color: .white, size: 20).position(x: w * 0.84, y: h * 0.705)
            }
        }
    }

    @ViewBuilder
    private var posterView: some View {
        if let p = info.poster {
            p.resizable().scaledToFill()
        } else {
            ZStack {
                LinearGradient(colors: [accent, deep], startPoint: .top, endPoint: .bottom)
                Text(info.title).font(.system(size: 14, weight: .bold, design: .serif)).foregroundStyle(.white)
                    .multilineTextAlignment(.center).padding(6)
            }
        }
    }
}

/// A digital clock like a cinema's session board: glowing amber digits on black, the unlit segments faintly behind.
struct DigitalClock: View {
    let time: String
    var width: CGFloat = 110

    var body: some View {
        let amber = Color(hex: 0xFFB000)
        ZStack {
            Text(String(time.map { $0.isNumber ? "8" : $0 }))
                .foregroundStyle(amber.opacity(0.12))
            Text(time)
                .foregroundStyle(amber)
                .shadow(color: amber.opacity(0.9), radius: 4)
        }
        .font(.system(size: width * 0.3, weight: .bold, design: .monospaced))
        .frame(width: width, height: width * 0.42)
        .background(Color(hex: 0x0A0A0C), in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0x3A3A40), lineWidth: 2))
    }
}

/// A ticket's outline: rounded corners and a half-circle notch on each side of the tear line.
struct TicketShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c: CGFloat = 10, notch: CGFloat = 8, x = r.width * 0.87
        p.move(to: CGPoint(x: c, y: 0))
        p.addLine(to: CGPoint(x: x - notch, y: 0))
        p.addArc(center: CGPoint(x: x, y: 0), radius: notch, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true)
        p.addLine(to: CGPoint(x: r.width - c, y: 0))
        p.addQuadCurve(to: CGPoint(x: r.width, y: c), control: CGPoint(x: r.width, y: 0))
        p.addLine(to: CGPoint(x: r.width, y: r.height - c))
        p.addQuadCurve(to: CGPoint(x: r.width - c, y: r.height), control: CGPoint(x: r.width, y: r.height))
        p.addLine(to: CGPoint(x: x + notch, y: r.height))
        p.addArc(center: CGPoint(x: x, y: r.height), radius: notch, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true)
        p.addLine(to: CGPoint(x: c, y: r.height))
        p.addQuadCurve(to: CGPoint(x: 0, y: r.height - c), control: CGPoint(x: 0, y: r.height))
        p.addLine(to: CGPoint(x: 0, y: c))
        p.addQuadCurve(to: CGPoint(x: c, y: 0), control: .zero)
        p.closeSubpath()
        return p
    }
}

/// Old paper: specks and a darker edge.
private struct RetroPaper: View {
    var body: some View {
        ZStack {
            Canvas { ctx, s in
                var seed: UInt64 = 42
                func rnd() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat(seed >> 33) / CGFloat(UInt32.max >> 1) }
                for _ in 0..<260 {
                    let r = rnd() * 1.2 + 0.3
                    ctx.fill(Path(ellipseIn: CGRect(x: rnd() * s.width, y: rnd() * s.height, width: r, height: r)),
                             with: .color(Color(hex: 0x6B4E2E).opacity(Double(rnd()) * 0.25)))
                }
            }
            RadialGradient(colors: [.clear, Color(hex: 0x8C6E45).opacity(0.35)], center: .center, startRadius: 40, endRadius: 220)
        }
        .allowsHitTesting(false)
    }
}

/// A vertical line through the middle of its frame.
private struct Line: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        return p
    }
}

// MARK: - The week invite: a programme of tickets

/// One session of the week, as plain values.
struct WeekInviteRow {
    var title: String
    var poster: Image?
    var when: String        // "Sat 13 · 20:30"
    var cinema: String
    var address: String = ""
    var version: String? = nil
}

/// The week's invitation: a handwritten "Cinema this week?" under the pelmet, then one small ticket per film,
/// each in its cinema's colours, a little askew like tickets laid on a table, Paris rooftops at the bottom.
struct WeekInviteArt: View {
    let rows: [WeekInviteRow]
    var extra = 0
    let range: String
    let month: Int
    var from: String = ""
    var milestone: String? = nil
    var accent: Color = Color(hex: 0xB3121F)
    var deep: Color = Color(hex: 0x5A0710)

    static let rowHeight: CGFloat = 92
    static let header: CGFloat = 172
    static func height(_ n: Int, extra: Int = 0) -> CGFloat {
        header + CGFloat(max(1, n)) * rowHeight + (extra > 0 ? 26 : 0) + 110
    }

    private let gold = Color(hex: 0xFFD27A)

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let pal = MonthPalette.of(month)
            ZStack(alignment: .top) {
                LinearGradient(colors: [pal.top, pal.top, pal.horizon], startPoint: .top, endPoint: .bottom)
                MonthLayer(month: month)
                // Paris rooftops along the bottom
                VStack {
                    Spacer()
                    HStack(spacing: 0) {
                        ForEach(0..<3, id: \.self) { _ in
                            LandmarkView(landmark: .rooftops, color: pal.silhouette, detail: pal.window.opacity(0.6))
                                .frame(width: w * 0.36, height: 64, alignment: .bottom)
                        }
                    }
                    .padding(.bottom, 8)
                }
                .frame(width: w, height: h)
                StoryStageFrame(month: month, color: accent, deep: deep, full: false, sloth: true, proportionHeight: 560)

                VStack(spacing: 0) {
                    VStack(spacing: 2) {
                        HandNote(text: String(localized: "Cinema this week?"), hand: .marker, size: 27, color: gold, angle: -3, underline: true)
                        HandNote(text: range, hand: .pen, size: 18, color: .white, angle: -2)
                    }
                    .frame(height: Self.header - 100).padding(.top, 100)
                    ForEach(Array(rows.enumerated()), id: \.offset) { i, r in
                        rowTicket(r, width: w * 0.88)
                            .rotationEffect(.degrees(i % 2 == 0 ? -1.5 : 1.2))
                            .offset(x: i % 2 == 0 ? -4 : 4)
                            .frame(height: Self.rowHeight)
                    }
                    if extra > 0 {
                        HandNote(text: String(localized: "+ \(extra) more"), hand: .pen, size: 17, color: .white, angle: -2)
                            .frame(height: 26)
                    }
                    Spacer(minLength: 0)
                }
                .frame(width: w, height: h, alignment: .top)
                if !from.isEmpty {
                    HandSignature(name: from, color: .white, size: 22)
                        .position(x: w * 0.76, y: h - 98)
                }
                if let m = milestone {
                    MilestoneNote(text: m, width: w * 0.5).position(x: w * 0.28, y: h - 92)
                }
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .foregroundStyle(.white)
    }

    /// A small ticket for one film: poster, title, when, cinema; in the cinema chain's colours.
    private func rowTicket(_ r: WeekInviteRow, width: CGFloat) -> some View {
        let look = TicketLook.of(r.cinema, accent: accent)
        let height: CGFloat = 80
        return HStack(spacing: 10) {
            Group {
                if let p = r.poster { p.resizable().scaledToFill() }
                else { LinearGradient(colors: [accent, deep], startPoint: .top, endPoint: .bottom) }
            }
            .frame(width: 48, height: 68).clipShape(RoundedRectangle(cornerRadius: 4))
            .padding(.leading, 6)
            VStack(alignment: .leading, spacing: 1) {
                Text(r.title).font(.system(size: 15, weight: .bold, design: look.serif ? .serif : .rounded))
                    .lineLimit(1).minimumScaleFactor(0.58)
                HStack(spacing: 6) {
                    Text(r.when).font(.system(size: 17, weight: .black, design: look.retro ? .monospaced : .rounded))
                        .foregroundStyle(look.accent).lineLimit(1).minimumScaleFactor(0.7)
                    if let v = r.version {
                        Text(v).font(.system(size: 9, weight: .bold)).padding(.horizontal, 4).padding(.vertical, 1)
                            .overlay(Capsule().stroke(look.ink.opacity(0.5), lineWidth: 1))
                    }
                }
                Text(r.cinema).font(.system(size: 11, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                if !r.address.isEmpty {
                    Text(r.address).font(.system(size: 9)).opacity(0.6).lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            .foregroundStyle(look.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack {
                Text("🍿").font(.system(size: 15))
            }
            .frame(width: width * 0.13)
        }
        .frame(width: width, height: height)
        .background(look.band.map { band in
            HStack(spacing: 0) { Spacer(); band.frame(width: width * 0.13) }
        })
        .background(look.paper)
        .overlay { if look.retro { RetroPaper() } }
        .clipShape(TicketShape())
        .overlay(TicketShape().stroke(look.edge, lineWidth: 1.2).padding(2.5))
        .shadow(color: .black.opacity(0.4), radius: 6, y: 3)
    }
}

// MARK: - The week invite, at the cinemas: up to three films side by side

/// For each film (three at most, to stay readable): its day, a digital clock with the time, its poster big,
/// and below it the front of its own cinema with that film on it.
struct WeekCinemaArt: View {
    let rows: [WeekInviteRow]
    var extra = 0
    let range: String
    let month: Int
    var from: String = ""
    var milestone: String? = nil
    var accent: Color = Color(hex: 0xB3121F)
    var deep: Color = Color(hex: 0x5A0710)

    static let maxFilms = 3
    static let size = CGSize(width: 360, height: 600)

    private let gold = Color(hex: 0xFFD27A)

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let pal = MonthPalette.of(month)
            let shown = Array(rows.prefix(Self.maxFilms))
            let col = w * (shown.count == 1 ? 0.6 : shown.count == 2 ? 0.44 : 0.31)
            ZStack(alignment: .top) {
                LinearGradient(colors: [pal.top, pal.top, pal.horizon], startPoint: .top, endPoint: .bottom)
                MonthLayer(month: month)
                Ellipse().fill(pal.horizon.opacity(0.6)).blur(radius: 34)
                    .frame(width: w * 1.1, height: h * 0.35).position(x: w / 2, y: h * 0.85)
                // Three narrow columns leave room above them: your animal hangs there
                let roomy = shown.count == 3, more = extra + max(0, rows.count - Self.maxFilms)
                StoryStageFrame(month: month, color: accent, deep: deep, full: false, sloth: roomy)
                VStack(spacing: 2) {
                    HandNote(text: String(localized: "Cinema this week?"), hand: .marker, size: 27, color: gold, angle: -3, underline: true)
                    HStack(spacing: 10) {
                        HandNote(text: range, hand: .pen, size: from.isEmpty ? 18 : 16, color: .white, angle: -2)
                        if !from.isEmpty { HandSignature(name: from, color: .white, size: 18) }
                    }
                    if more > 0 {
                        HandNote(text: String(localized: "+ \(more) more"), hand: .pen, size: 16, color: gold, angle: -2)
                    }
                    if let m = milestone { MilestoneNote(text: m, width: w * 0.88, size: 16, lines: 1) }
                }
                // Low enough to clear the string of lights under the pelmet (and the animal)
                .padding(.top, h * (roomy ? 0.2 : 0.155))
                HStack(alignment: .bottom, spacing: w * 0.02) {
                    ForEach(Array(shown.enumerated()), id: \.offset) { _, r in column(r, width: col, pal: pal) }
                }
                .frame(width: w, height: h, alignment: .bottom)
                .padding(.bottom, h * 0.03)
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .foregroundStyle(.white)
    }

    /// One film: the day, the clock, the poster, the title, then its cinema.
    private func column(_ r: WeekInviteRow, width: CGFloat, pal: MonthPalette) -> some View {
        let parts = r.when.components(separatedBy: " · ")
        let day = parts.first ?? r.when, time = parts.count > 1 ? parts[1] : ""
        // One or two big posters leave no room for the milestone: a little smaller, they do
        let poster = min(width * 0.82, milestone != nil && rows.count < 3 ? 92 : 112)
        return VStack(spacing: 4) {
            Text(day).font(.system(size: 14, weight: .heavy, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7)
            if !time.isEmpty { DigitalClock(time: time, width: min(width * 0.9, 120)) }
            Group {
                if let p = r.poster { p.resizable().scaledToFill() }
                else { ZStack { LinearGradient(colors: [accent, deep], startPoint: .top, endPoint: .bottom)
                    Text(r.title).font(.system(size: 12, weight: .bold, design: .serif)).multilineTextAlignment(.center).padding(4) } }
            }
            .frame(width: poster, height: poster * 1.45).clipped()
            .padding(2.5).background(gold)
            .shadow(color: .black.opacity(0.5), radius: 6, y: 3)
            Text(r.title).font(.system(size: 13, weight: .bold, design: .serif)).lineLimit(2).minimumScaleFactor(0.6)
                .multilineTextAlignment(.center).frame(height: 34)
            CinemaFacade(name: r.cinema, color: pal.silhouette, window: pal.window, posters: r.poster.map { [$0] } ?? [], drawnPosters: false)
                .frame(width: min(width, 170), height: min(width * 0.9, 150), alignment: .bottom)
        }
        .frame(width: width)
        .shadow(color: .black.opacity(0.4), radius: 3)
    }
}
