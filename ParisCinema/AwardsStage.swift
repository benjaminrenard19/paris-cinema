import SwiftUI

// MARK: - The stage in awards season: César in black and bronze, the Oscars in gold and red

/// The season's colours and words.
struct AwardsLook {
    let cesar: Bool

    static let gold = Color(hex: 0xE8B931), lightGold = Color(hex: 0xF6D46B)
    static let bronze = Color(hex: 0xB87A2A), night = Color(hex: 0x0B0908)
    static let carpet = Color(hex: 0x9E1A2C), carpetDeep = Color(hex: 0x5E0B17)

    /// The back of the stage.
    var wall: [Color] { cesar ? [Color(hex: 0x050505), Color(hex: 0x1A140C), Color(hex: 0x3A2A12)]
                              : [Color(hex: 0x16040A), Color(hex: 0x4A0C18), Color(hex: 0x7A1A22)] }
    /// The curtains: black velvet for the César, the app's colour for the Oscars.
    var curtain: (light: Color, deep: Color)? { cesar ? (Color(hex: 0x2A2622), Color(hex: 0x0A0908)) : nil }
    /// The film count's lit signs: a shade of the prize's own metal, bronze for the César, pale gold for the Oscars.
    var sign: Color { cesar ? Color(hex: 0xD98A3D) : Color(hex: 0xF7D774) }
    var homeSign: Color { cesar ? Color(hex: 0xA9713C) : Color(hex: 0xCB9A2E) }
    /// The doors in turn.
    var doors: [Color] { cesar ? [Color(hex: 0x1C1712), Color(hex: 0x6B4A1C), Color(hex: 0x2B231A), AwardsLook.bronze]
                               : [Color(hex: 0x7A0F1E), Color(hex: 0x2A0A10), AwardsLook.carpet, Color(hex: 0x4A2C08)] }
    var card: [Color] { cesar ? [Color(hex: 0x2B2218), Color(hex: 0x0D0B09)] : [Color(hex: 0x6E0E1C), Color(hex: 0x1C0408)] }
    var emoji: String { cesar ? "🗿" : "🏆" }
}

/// The little statuette of the season: the Oscar, or César's compression.
struct AwardsStatuette: View {
    let cesar: Bool
    var body: some View {
        if cesar {
            MiniCesar()
        } else {
            LandmarkView(landmark: .oscar, detail: Color(hex: 0x7A5208))
        }
    }
}

/// The back wall in awards season: a small door a day in two halves, the animal hanging between them
/// above the last door, the ceremony's statuette.
struct AwardsWall: View {
    let ceremony: Ceremony
    let today: Int
    let opened: Set<Int>
    /// The space between the two halves.
    private let middle: CGFloat = 46

    var body: some View {
        let n = max(2, ceremony.calendarDays.count)
        let look = AwardsLook(cesar: ceremony.isCesar)
        GeometryReader { g in
            let doors = n - 1
            let half = doors > 32 ? 5 : doors > 18 ? 4 : 3
            let cols = half * 2
            let rows = Int(ceil(Double(doors) / Double(cols)))
            let gap: CGFloat = 2.5
            let w = (g.size.width - middle - gap * CGFloat(cols - 2)) / CGFloat(cols)
            let h = min(w * 1.3, (g.size.height - gap * CGFloat(rows - 1)) / CGFloat(rows))
            let top = (g.size.height - (h * CGFloat(rows) + gap * CGFloat(rows - 1))) / 2
            ForEach(1...doors, id: \.self) { d in
                let i = d - 1, col = i % cols, isToday = d == today
                let open = opened.contains(d) || d < today
                ZStack {
                    RoundedRectangle(cornerRadius: 2.5)
                        .fill(open ? Color.black.opacity(0.55) : look.doors[(i + i / cols) % look.doors.count])
                    RoundedRectangle(cornerRadius: 2.5)
                        .strokeBorder(AwardsLook.gold.opacity(isToday ? 1 : 0.4), lineWidth: isToday ? 1.4 : 0.6)
                    if open && !isToday {
                        Text(verbatim: "✦").font(.system(size: 7)).foregroundStyle(AwardsLook.gold.opacity(0.7))
                    } else {
                        Text(verbatim: String(d)).font(.system(size: min(9, w * 0.45), weight: .bold, design: .serif))
                            .foregroundStyle(AwardsLook.lightGold.opacity(d <= today ? 0.95 : 0.5))
                    }
                }
                .shadow(color: isToday ? Color(hex: 0xFFD27A).opacity(0.9) : .clear, radius: 4)
                .frame(width: w, height: h)
                .position(x: CGFloat(col) * (w + gap) + w / 2 + (col >= half ? middle - gap : 0),
                          y: top + CGFloat(i / cols) * (h + gap) + h / 2)
            }
            // The last door, under the animal: the ceremony
            let night = today >= n
            ZStack {
                RoundedRectangle(cornerRadius: 3).fill(Color.black.opacity(0.7))
                RoundedRectangle(cornerRadius: 3).strokeBorder(AwardsLook.gold.opacity(night ? 1 : 0.6), lineWidth: night ? 1.5 : 0.8)
                AwardsStatuette(cesar: ceremony.isCesar).frame(width: ceremony.isCesar ? 16 : 9, height: h + 2)
            }
            .frame(width: middle - 14, height: h + 8)
            .shadow(color: night ? Color(hex: 0xFFD27A).opacity(0.9) : .clear, radius: 6)
            .position(x: g.size.width / 2, y: g.size.height - (h + 8) / 2)
        }
        .accessibilityHidden(true)
    }
}

/// On the boards: the red carpet (Oscars) or black and gold boards (César), a statuette by each curtain.
struct AwardsBoards: View {
    let cesar: Bool
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                if cesar {
                    // A gold line at the front of the stage
                    Rectangle().fill(AwardsLook.gold.opacity(0.7)).frame(height: 1.5).position(x: w / 2, y: h * 0.865)
                } else {
                    // The red carpet, coming towards you
                    Path { p in
                        p.move(to: CGPoint(x: w * 0.42, y: h * 0.86))
                        p.addLine(to: CGPoint(x: w * 0.58, y: h * 0.86))
                        p.addLine(to: CGPoint(x: w * 0.68, y: h))
                        p.addLine(to: CGPoint(x: w * 0.32, y: h))
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [AwardsLook.carpetDeep, AwardsLook.carpet], startPoint: .top, endPoint: .bottom))
                    // Gold rope posts on each side of the carpet
                    ForEach([0.29, 0.71], id: \.self) { x in
                        Capsule().fill(AwardsLook.gold).frame(width: 2.5, height: 14).position(x: w * x, y: h * 0.9)
                        Circle().fill(AwardsLook.lightGold).frame(width: 5, height: 5).position(x: w * x, y: h * 0.9 - 8)
                    }
                }
                // The statuette, between the film count and your name
                AwardsStatuette(cesar: cesar).frame(width: cesar ? 20 : 12, height: cesar ? 27 : 38)
                    .position(x: w * 0.235, y: h * 0.875 - (cesar ? 13 : 19))
                    .shadow(color: AwardsLook.gold.opacity(0.6), radius: 6)
            }
        }
        .allowsHitTesting(false)
    }
}

/// Two spotlights sweeping the stage, and gold glitter falling; still when Reduce Motion is on.
struct AwardsLights: View {
    let cesar: Bool
    var still = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: still || reduceMotion || scenePhase != .active)) { tl in
            Canvas { ctx, size in
                let t = still || reduceMotion ? 3.0 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                let w = size.width, h = size.height
                // Spotlight beams from the top corners
                for (i, x0) in [w * 0.12, w * 0.88].enumerated() {
                    let swing = sin(t * 0.45 + Double(i) * 2.2) * 0.32
                    let angle = (i == 0 ? 0.35 : -0.35) + swing
                    let len = h * 1.25
                    let tip = CGPoint(x: x0 + sin(angle) * len, y: cos(angle) * len)
                    var beam = Path()
                    beam.move(to: CGPoint(x: x0, y: 0))
                    beam.addLine(to: CGPoint(x: tip.x - w * 0.09, y: tip.y))
                    beam.addLine(to: CGPoint(x: tip.x + w * 0.09, y: tip.y))
                    beam.closeSubpath()
                    ctx.fill(beam, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF3C4).opacity(0.22), .clear]),
                                                         startPoint: CGPoint(x: x0, y: 0), endPoint: tip))
                }
                // Glitter
                for i in 0..<26 {
                    let r1 = rnd(i, 1), r2 = rnd(i, 2), r3 = rnd(i, 3)
                    let speed = 9 + r1 * 12
                    let y = (t * speed + r2 * h).truncatingRemainder(dividingBy: h + 8) - 4
                    let x = r3 * w + sin(t * 0.9 + r1 * 6) * 7
                    let twinkle = 0.35 + 0.65 * max(0, sin(t * (2 + r2 * 2) + r3 * 6))
                    let s = 1.4 + r1 * 1.8
                    let c = cesar && i % 3 == 0 ? AwardsLook.bronze : AwardsLook.lightGold
                    ctx.fill(Path(CGRect(x: x, y: y, width: s, height: s)).applying(
                        CGAffineTransform(translationX: x, y: y).rotated(by: .pi / 4).translatedBy(x: -x, y: -y)),
                             with: .color(c.opacity(twinkle)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func rnd(_ i: Int, _ k: Int) -> Double {
        let x = sin(Double(i * 131 + k * 271) * 12.9898) * 43758.5453
        return x - floor(x)
    }
}

/// The marquee by the right-hand curtain: the countdown.
struct AwardsMarquee: View {
    let ceremony: Ceremony
    let door: Int
    var body: some View {
        let left = max(0, ceremony.calendarDays.count - door)
        VStack(spacing: 0) {
            Text(left == 0 ? String(localized: "Tonight") : left == 1 ? String(localized: "Tomorrow") : String(localized: "D-\(left)"))
                .font(.system(size: 13, weight: .black, design: .rounded)).monospacedDigit()
            Text(verbatim: ceremony.isCesar ? "César" : "Oscars")
                .font(.system(size: 8, weight: .bold)).textCase(.uppercase).tracking(1)
        }
        .foregroundStyle(AwardsLook.lightGold)
        .padding(.horizontal, 7).padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 5).fill(Color.black.opacity(0.75)))
        .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(AwardsLook.gold, style: StrokeStyle(lineWidth: 1, dash: [2, 2])))
    }
}
