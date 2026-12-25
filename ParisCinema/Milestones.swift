import SwiftUI
import UIKit

// MARK: - Milestones: the 1st, 10th, 25th, 50th, 100th… film of the year, and big totals

struct Milestone: Identifiable, Equatable {
    let id: String          // "2026-50" or "all-500"
    let count: Int
    let year: Int?          // nil for an all-time total
    /// 0 the year's first film, 1 a small one, 2 a big one, 3 a huge one (gold and fireworks).
    let level: Int

    var title: String {
        if let y = year {
            return count == 1 ? String(localized: "Your first film of \(String(y))!") : String(localized: "\(count) films in \(String(y))!")
        }
        return String(localized: "\(count) films with Sloth Cinema!")
    }

    var subtitle: String {
        guard year != nil else { return String(localized: "A true cinephile. The front row is yours 🏆") }
        switch count {
        case 1: return String(localized: "The new season starts now 🎬")
        case 10: return String(localized: "Ten already. The popcorn budget is holding up 🍿")
        case 25: return String(localized: "A quarter of a hundred. Serious cinephile 🎟️")
        case 50: return String(localized: "Fifty! Half a century of cinema 🎬")
        case 75: return String(localized: "Seventy-five: the ushers know your name 💺")
        case 100: return String(localized: "A hundred films! They should name a seat after you 🏆")
        case 365: return String(localized: "A film for every day of the year 🤯")
        default: return String(localized: "\(count) films. Legendary 🌟")
        }
    }
}

enum Milestones {
    static let yearly = [1, 10, 25, 50, 75, 100, 150, 200, 250, 300, 365]
    static let total = [100, 250, 500, 750, 1000, 1500, 2000]

    static func level(_ n: Int, yearly: Bool) -> Int {
        guard yearly else { return 3 }
        switch n {
        case 1: return 0
        case 10, 25: return 1
        case 50, 75, 150: return 2
        default: return 3
        }
    }

    /// Milestones already celebrated (kept in the backup with the other settings).
    static var done: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: "milestonesDone") ?? []) }
        set { UserDefaults.standard.set(newValue.sorted(), forKey: "milestonesDone") }
    }
}

extension Store {
    /// Films of this year, each counted once: at the cinema (at least one viewing there this year), or only at home.
    var seenThisYear: (cinema: Int, home: Int) {
        let y = String(D.today.prefix(4))
        var cinema = 0, home = 0
        for (id, s) in seen where s.d.hasPrefix(y) {
            let again = (s.ag ?? []).contains { $0.d.hasPrefix(y) && ($0.hm == false || !($0.cn ?? "").isEmpty) }
            if again || !atHome(id) { cinema += 1 } else { home += 1 }
        }
        return (cinema, home)
    }

    /// The number on the stage: cinema films only, or every film when the grand total is ticked in Settings.
    var stageFilmCount: Int {
        let n = seenThisYear
        return StageCount.grandTotal ? n.cinema + n.home : n.cinema
    }

    /// After a film is marked as seen: the highest milestone just reached, once.
    func checkMilestones() {
        let year = Int(D.today.prefix(4)) ?? 2026
        let n = stageFilmCount, all = seen.count
        var done = Milestones.done
        var reached: [Milestone] = []
        for m in Milestones.yearly where n >= m && !done.contains("\(year)-\(m)") {
            reached.append(Milestone(id: "\(year)-\(m)", count: m, year: year, level: Milestones.level(m, yearly: true)))
        }
        for m in Milestones.total where all >= m && !done.contains("all-\(m)") {
            reached.append(Milestone(id: "all-\(m)", count: m, year: nil, level: 3))
        }
        guard !reached.isEmpty else { return }
        for m in reached { done.insert(m.id) }
        Milestones.done = done
        // An all-time total beats the year's count; otherwise the biggest one reached
        milestone = reached.first { $0.year == nil } ?? reached.max { $0.count < $1.count }
    }
}

/// Full screen for a few seconds: your animal dances, confetti falls (fireworks for the big ones).
struct MilestoneCelebration: View {
    let milestone: Milestone
    let done: () -> Void
    @AppStorage("animal") private var animal = Animal.sloth
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var shown = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
            if !reduceMotion {
                TimelineView(.animation) { tl in
                    Canvas { ctx, size in
                        draw(&ctx, size, tl.date.timeIntervalSince(start))
                    }
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }
            VStack(spacing: 12) {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { tl in
                    let t = tl.date.timeIntervalSince(start)
                    if let kind = BodyKind.at(.celebrations, animal) {
                        // The fox leaps, the sloth throws its arms up
                        BodyFigure(kind: kind, act: .leap, since: kind == .sloth ? 1 : reduceMotion ? 0.5 : t.truncatingRemainder(dividingBy: 1),
                                   length: kind == .sloth ? .infinity : 1, t: reduceMotion ? 0 : t, joyful: true, spooky: StageEvent.nearHalloween, snowy: StageEvent.snowySeason, rudolph: StageEvent.december, month: StageEvent.month)
                            .frame(width: 160, height: 200)
                            .offset(y: reduceMotion || kind == .fox || kind.hasWheel ? 0 : -abs(sin(t * 6)) * 12)
                    } else {
                        Text(animal)
                            .font(.system(size: 92))
                            .rotationEffect(.degrees(reduceMotion ? 0 : sin(t * 6) * 10))
                            .offset(y: reduceMotion ? 0 : -abs(sin(t * 6)) * 16)
                    }
                }
                .frame(height: 120, alignment: .bottom)
                Text(milestone.count == 1 ? "🎬" : "\(milestone.count)")
                    .font(.system(size: 84, weight: .black, design: .rounded))
                    .foregroundStyle(milestone.level >= 3
                                     ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xFFE58A), Color(hex: 0xD99A1E)], startPoint: .top, endPoint: .bottom))
                                     : AnyShapeStyle(Color.white))
                    .monospacedDigit()
                Text(milestone.title)
                    .font(.system(.title2, design: .serif).weight(.bold))
                    .multilineTextAlignment(.center)
                Text(milestone.subtitle)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .opacity(0.9)
                Text("Tap to carry on").font(.caption).opacity(0.6).padding(.top, 8)
            }
            .foregroundStyle(.white)
            .padding(32)
            .scaleEffect(shown ? 1 : 0.6)
            .opacity(shown ? 1 : 0)
        }
        .contentShape(Rectangle())
        .onTapGesture { done() }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .onAppear {
            start = Date()
            withAnimation(.spring(response: 0.55, dampingFraction: 0.6)) { shown = true }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            DispatchQueue.main.asyncAfter(deadline: .now() + 6.5) { done() }
        }
    }

    /// A repeatable pseudo-random number in 0…1 for particle i.
    private func r(_ i: Int, _ k: Int) -> Double {
        let x = sin(Double(i * 97 + k * 131)) * 43758.5453
        return x - floor(x)
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let w = size.width, h = size.height
        let level = milestone.level
        let gold = [Color(hex: 0xFFE58A), Color(hex: 0xF2C14E), Color(hex: 0xD99A1E), .white]
        let party = [Theme.shared.color, Color(hex: 0xF2C14E), Color(hex: 0x4CC9F0), Color(hex: 0x80ED99), Color(hex: 0xF72585), .white]
        let colors = level >= 3 ? gold : party

        // The year's first film: a spotlight sweeping the stage, and a few stars
        if level == 0 {
            let x = w / 2 + sin(t * 1.3) * w * 0.25
            var beam = Path()
            beam.move(to: CGPoint(x: w / 2 - 20, y: 0))
            beam.addLine(to: CGPoint(x: w / 2 + 20, y: 0))
            beam.addLine(to: CGPoint(x: x + w * 0.28, y: h))
            beam.addLine(to: CGPoint(x: x - w * 0.28, y: h))
            beam.closeSubpath()
            ctx.fill(beam, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF3C4).opacity(0.35), .clear]),
                                                 startPoint: CGPoint(x: w / 2, y: 0), endPoint: CGPoint(x: x, y: h)))
        }
        if level == 0 || level == 2 {
            for i in 0..<26 {
                let a = 0.5 + 0.5 * sin(t * (2 + r(i, 5) * 3) + r(i, 6) * 6)
                let p = CGPoint(x: r(i, 1) * w, y: r(i, 2) * h * 0.8)
                let s = 2 + r(i, 3) * 3
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - s, y: p.y - s, width: s * 2, height: s * 2)), with: .color(.white.opacity(a * 0.8)))
            }
        }
        // Confetti
        let count = [0, 90, 150, 200][min(level, 3)]
        for i in 0..<count {
            let y0 = -20 - r(i, 3) * h * 0.9
            let y = y0 + (140 + r(i, 2) * 220) * t
            guard y < h + 20 else { continue }
            let x = r(i, 1) * w + sin(t * (1.5 + r(i, 4) * 2) + r(i, 5) * 6) * 18
            var piece = ctx
            piece.translateBy(x: x, y: y)
            piece.rotate(by: .radians(t * (2 + r(i, 6) * 4) + r(i, 7) * 6))
            let rect = CGRect(x: -3, y: -5, width: 6, height: 10 * (0.4 + 0.6 * abs(sin(t * 4 + Double(i)))))
            piece.fill(Path(rect), with: .color(colors[i % colors.count]))
        }
        // Fireworks for the big ones
        if level >= 3 {
            for b in 0..<5 {
                let t0 = 0.3 + Double(b) * 0.9
                let age = t - t0
                guard age > 0, age < 1.4 else { continue }
                let c = CGPoint(x: w * (0.2 + r(b, 11) * 0.6), y: h * (0.15 + r(b, 12) * 0.3))
                let fade = 1 - age / 1.4
                for k in 0..<30 {
                    let angle = Double(k) / 30 * 2 * .pi
                    let d = age * (150 + r(k, b) * 40)
                    let p = CGPoint(x: c.x + cos(angle) * d, y: c.y + sin(angle) * d + 60 * age * age)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - 2.5, y: p.y - 2.5, width: 5, height: 5)),
                             with: .color(colors[(k + b) % colors.count].opacity(fade)))
                }
            }
        }
    }
}

/// Your animal on the stage boards, waiting for the film: it breathes, sways, hops now and then
/// and looks around, with its popcorn.
struct StageWaitingAnimal: View {
    let emoji: String
    var outfit: Outfit? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { tl in
            let t = reduceMotion ? 0 : tl.date.timeIntervalSinceReferenceDate
            let cycle = t.truncatingRemainder(dividingBy: 7)
            let hop = cycle < 0.5 ? sin(cycle / 0.5 * .pi) * 7 : 0
            let breathe = 1 + 0.035 * sin(t * 2.4)
            let lookBack = cycle > 3.4 && cycle < 5
            HStack(alignment: .bottom, spacing: 0) {
                ZStack(alignment: .bottom) {
                    Ellipse().fill(.black.opacity(0.5)).frame(width: 30 - hop, height: 6).offset(y: 3)
                    HonouredAnimal(emoji: emoji, size: 34, crown: Leaderboard.shared.iLeadMonth, trophy: Leaderboard.shared.iLeadYear, outfit: outfit)
                        // A little smaller under a hat, which would reach your name
                        .scaleEffect(outfit?.spot == .head ? 0.82 : 1, anchor: .bottom)
                        .scaleEffect(x: lookBack ? -1 : 1, y: 1)
                        .scaleEffect(x: 1, y: breathe, anchor: .bottom)
                        .rotationEffect(.degrees(sin(t * 0.9) * 4), anchor: .bottom)
                        .offset(y: -hop)
                }
                Text("🍿").font(.system(size: 15)).offset(x: -2, y: 1)
            }
        }
        .accessibilityHidden(true)
    }
}
