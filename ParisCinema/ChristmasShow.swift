import SwiftUI

/// A stable pseudo-random number in 0..<1.
private func rnd(_ i: Int, _ k: Int) -> Double {
    let x = sin(Double(i * 127 + k * 311) * 12.9898) * 43758.5453
    return x - floor(x)
}

// MARK: - The 25th: a present that opens on your year at the cinema

/// The full-screen layer from the 25th door: the present show, then your year's story in its place.
struct ChristmasYearCover: View {
    @Environment(Store.self) private var store
    @AppStorage("userName") private var userName = ""
    @State private var revealed = false
    /// The story's first page, drawn once before the show: it's what rises out of the box.
    @State private var cover: UIImage?
    @State private var ready = false
    /// Marked as soon as the story is on screen: from then on the calendar's tower is lit.
    @AppStorage("christmasReviewSeen") private var reviewSeen = 0

    var body: some View {
        ZStack {
            if revealed {
                StoryView(period: .year(Advent.year)).transition(.opacity)
            } else if ready {
                ChristmasPresentShow(cover: cover) {
                    reviewSeen = Advent.year
                    withAnimation(.easeOut(duration: 0.25)) { revealed = true }
                }
            }
        }
        .onAppear {
            guard !ready else { return }
            cover = StoryView.cover(.year(Advent.year), store: store, name: userName)
            ready = true
        }
    }
}

/// Full screen, from the 25th door: a present comes in, grows to fill the screen, its lid flies off,
/// light and confetti burst out, and your year's story rises out of the box. `reveal` is called once
/// the story card fills the screen, to put the real story in its place.
struct ChristmasPresentShow: View {
    var cover: UIImage?
    let reveal: () -> Void
    @AppStorage("userName") private var userName = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var revealed = false

    // The timeline, in seconds
    private let tGrow = 0.9, tOpen = 1.9, tRise = 2.35, tFull = 3.5

    private let red = Color(hex: 0xC8302F), gold = Color(hex: 0xE8B931)

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            TimelineView(.animation) { tl in
                let t = reduceMotion ? tFull : tl.date.timeIntervalSince(start)
                ZStack {
                    // The room goes dark, then warm light from the open box
                    Color.black.opacity(min(1, t / 0.5) * 0.85)
                    RadialGradient(colors: [Color(hex: 0xFFE7A0).opacity(0.9), gold.opacity(0.35), .clear],
                                   center: UnitPoint(x: 0.5, y: 0.55), startRadius: 0, endRadius: max(1, w * 1.6 * burst(t)))
                        .opacity(t > tOpen ? 1 : 0)
                    rays(t, w: w, h: h)
                    present(t, w: w, h: h)
                    Canvas { ctx, size in confetti(&ctx, size, t) }
                        .allowsHitTesting(false)
                    storyCard(t, w: w, h: h)
                    // A last flash, as the real story takes over
                    Color.white.opacity(flash(t))
                }
                .frame(width: w, height: h)
                .onChange(of: t >= tFull) { _, done in
                    if done && !revealed { revealed = true; reveal() }
                }
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        // A tap skips straight to the story
        .onTapGesture { if !revealed { revealed = true; reveal() } }
        .accessibilityElement()
        .accessibilityLabel(Text(merry))
        .onAppear {
            start = Date()
            if reduceMotion {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { if !revealed { revealed = true; reveal() } }
                return
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            DispatchQueue.main.asyncAfter(deadline: .now() + tOpen) {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
    }

    private var merry: String {
        userName.isEmpty ? String(localized: "Merry Christmas!") : String(localized: "Merry Christmas, \(userName)!")
    }

    // MARK: Timing helpers

    private func clamp(_ x: Double) -> Double { min(1, max(0, x)) }
    private func ease(_ x: Double) -> Double { let c = clamp(x); return c * c * (3 - 2 * c) }
    /// 0 → 1 over the second after the lid comes off.
    private func burst(_ t: Double) -> Double { ease((t - tOpen) / 0.9) }
    private func flash(_ t: Double) -> Double {
        let a = clamp((t - (tFull - 0.25)) / 0.25)
        return t > tFull ? 0 : a * 0.6
    }

    // MARK: The present

    @ViewBuilder
    private func present(_ t: Double, w: CGFloat, h: CGFloat) -> some View {
        let side = min(w, h) * 0.42
        // In with a bounce, a little wobble, then it grows to fill the screen while it shakes
        let arrive = t < 0.6 ? 0.2 + 0.8 * ease(t / 0.6) * (1 + 0.12 * sin(t / 0.6 * .pi)) : 1
        let grow = 1 + 1.25 * ease((t - tGrow) / (tOpen - tGrow))
        let shake = t > tGrow && t < tOpen ? sin(t * 48) * 4 * (t - tGrow) : (t < tGrow ? sin(t * 9) * 3 : 0)
        let open = ease((t - tOpen) / 0.7)
        let fade = 1 - clamp((t - tRise - 0.6) / 0.5)
        ZStack {
            // The box
            ZStack {
                RoundedRectangle(cornerRadius: side * 0.04)
                    .fill(LinearGradient(colors: [red, Color(hex: 0x8E1B1B)], startPoint: .leading, endPoint: .trailing))
                ForEach(0..<9, id: \.self) { i in
                    Circle().fill(.white.opacity(0.25)).frame(width: side * 0.06)
                        .offset(x: side * (rnd(i, 3) - 0.5) * 0.75, y: side * (rnd(i, 4) - 0.5) * 0.5)
                }
                Rectangle().fill(gold).frame(width: side * 0.13)
                // Light inside, once it's open
                Rectangle().fill(LinearGradient(colors: [Color(hex: 0xFFF3C4).opacity(open), .clear], startPoint: .top, endPoint: .bottom))
                    .frame(height: side * 0.25).frame(maxHeight: .infinity, alignment: .top)
            }
            .frame(width: side * 0.86, height: side * 0.6)
            .clipShape(RoundedRectangle(cornerRadius: side * 0.04))
            .offset(y: side * 0.18)
            // The lid and its bow: off it flies, spinning
            ZStack {
                ForEach([-1.0, 1.0], id: \.self) { s in
                    Ellipse().fill(gold).frame(width: side * 0.3, height: side * 0.2)
                        .overlay(Ellipse().stroke(.black.opacity(0.15), lineWidth: 1))
                        .rotationEffect(.degrees(s * 28))
                        .offset(x: s * side * 0.13, y: -side * 0.12)
                }
                Circle().fill(gold).frame(width: side * 0.12).offset(y: -side * 0.09)
                RoundedRectangle(cornerRadius: side * 0.03)
                    .fill(LinearGradient(colors: [Color(hex: 0xE04A45), red], startPoint: .top, endPoint: .bottom))
                    .frame(width: side, height: side * 0.17)
                Rectangle().fill(gold).frame(width: side * 0.13, height: side * 0.17)
            }
            .offset(x: open * side * 0.9, y: -side * 0.17 - open * h * 0.75)
            .rotationEffect(.degrees(open * 70))
            .opacity(1 - clamp((t - tOpen - 0.5) / 0.3))
        }
        .frame(width: side, height: side)
        .scaleEffect(arrive * grow)
        .offset(x: shake, y: h * 0.06)
        .opacity(fade)
    }

    // MARK: Light rays turning behind the open box

    @ViewBuilder
    private func rays(_ t: Double, w: CGFloat, h: CGFloat) -> some View {
        let b = burst(t)
        ZStack {
            ForEach(0..<12, id: \.self) { i in
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0xFFF3C4).opacity(0.55), .clear], startPoint: .bottom, endPoint: .top))
                    .frame(width: w * 0.09, height: h * 0.75)
                    .offset(y: -h * 0.375)
                    .rotationEffect(.degrees(Double(i) * 30 + t * 14))
            }
        }
        .position(x: w / 2, y: h * 0.56)
        .scaleEffect(0.3 + 0.7 * b)
        .opacity(t > tOpen ? b * 0.9 : 0)
        .blendMode(.screen)
    }

    // MARK: Confetti: a burst out of the box, then falling from the top

    private func confetti(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let age = t - tOpen
        guard age > 0 else { return }
        let w = size.width, h = size.height
        let colors = [Theme.shared.color, Color(hex: 0xF2C14E), Color(hex: 0x4CC9F0), Color(hex: 0x80ED99), Color(hex: 0xF72585), .white, Color(hex: 0x1E6B3D)]
        let origin = CGPoint(x: w / 2, y: h * 0.5)
        for i in 0..<170 {
            // Out of the box: up and out, then gravity
            let angle = -Double.pi / 2 + (rnd(i, 1) - 0.5) * 2.4
            let speed = 520 + rnd(i, 2) * 620
            let x = origin.x + cos(angle) * speed * age + sin(age * 3 + Double(i)) * 14
            let y = origin.y + sin(angle) * speed * age + 820 * age * age
            guard y < h + 30 else { continue }
            var p = ctx
            p.translateBy(x: x, y: y)
            p.rotate(by: .radians(age * (3 + rnd(i, 3) * 5) + rnd(i, 4) * 6))
            let flip = 0.35 + 0.65 * abs(sin(age * 6 + Double(i)))
            p.fill(Path(CGRect(x: -3.5, y: -6 * flip, width: 7, height: 12 * flip)), with: .color(colors[i % colors.count]))
        }
        for i in 0..<90 {
            let y = -20 - rnd(i, 7) * h * 0.8 + (150 + rnd(i, 8) * 200) * max(0, age - 0.2)
            guard y > -20, y < h + 20 else { continue }
            let x = rnd(i, 9) * w + sin(age * 2 + rnd(i, 10) * 6) * 16
            var p = ctx
            p.translateBy(x: x, y: y)
            p.rotate(by: .radians(age * 3 + Double(i)))
            p.fill(Path(CGRect(x: -3, y: -5, width: 6, height: 10)), with: .color(colors[(i + 3) % colors.count]))
        }
    }

    // MARK: The year's story, rising out of the box and growing to the full screen

    @ViewBuilder
    private func storyCard(_ t: Double, w: CGFloat, h: CGFloat) -> some View {
        let rise = ease((t - tRise) / (tFull - tRise))
        // From a small card at the box's mouth to its place in the story
        let full = w - 44, scale = 0.22 + 0.78 * rise
        Group {
            if let cover {
                Image(uiImage: cover).resizable().scaledToFit()
            } else {
                LinearGradient(colors: [Theme.shared.color, Theme.shared.deep, .black], startPoint: .top, endPoint: .bottom)
                    .aspectRatio(9.0 / 16.0, contentMode: .fit)
            }
        }
        .frame(width: full)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(gold.opacity(1 - rise), lineWidth: 4))
        .shadow(color: Color(hex: 0xFFE29A).opacity(0.6 * (1 - rise)), radius: 24)
        .scaleEffect(scale)
        .position(x: w / 2, y: h * 0.566 - (1 - rise) * h * 0.04 + (1 - ease((t - tRise) / 0.5)) * h * 0.12)
        .opacity(t > tRise ? clamp((t - tRise) / 0.25) : 0)
        Text(merry)
            .font(.system(size: 28, weight: .bold, design: .serif)).foregroundStyle(Color(hex: 0xFFE9B8))
            .lineLimit(1).minimumScaleFactor(0.5)
            .shadow(color: .black.opacity(0.7), radius: 6)
            .frame(width: w - 44)
            .position(x: w / 2, y: h * 0.11)
            .opacity(clamp((t - tRise) / 0.4))
    }
}

// MARK: - After your year's story: the Eiffel Tower sparkles and sweeps its beacon

/// Over AdventNight's tower, once you've watched your year on the 25th: gold sparkles all over it,
/// and a lighthouse beam turning from the top, as on a real Paris night. Also on the story pages' tower.
struct EiffelBeacon: View {
    /// The tower's height, and how far its foot stands above the bottom. Left out: as AdventNight draws it.
    var height: CGFloat? = nil
    var foot: CGFloat? = nil
    /// One fixed moment, with the beam wide open, for a picture.
    var still = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            // Where AdventNight draws the tower: centred, w * 0.37 high, its foot on the snow
            let towerH = height ?? w * 0.37, base = h - (foot ?? w * 0.07 - 2)
            let tip = CGPoint(x: w / 2, y: base - towerH)
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || still)) { tl in
                let t = reduceMotion || still ? 0.6 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                Canvas { ctx, _ in
                    // The beam: one each way, turning round the top; long and bright facing out, short side-on
                    let turn = t * 0.9
                    for side in [0.0, Double.pi] {
                        let c = cos(turn + side)
                        let len = w * 1.1 * c
                        guard abs(c) > 0.04 else { continue }
                        let spread = towerH * 0.16 * abs(c) + 4
                        var beam = Path()
                        beam.move(to: CGPoint(x: tip.x, y: tip.y + 3))
                        beam.addLine(to: CGPoint(x: tip.x + len, y: tip.y - spread))
                        beam.addLine(to: CGPoint(x: tip.x + len, y: tip.y + spread * 0.8))
                        beam.closeSubpath()
                        ctx.fill(beam, with: .linearGradient(
                            Gradient(colors: [Color(hex: 0xFFF6D0).opacity(0.75 * abs(c)), Color(hex: 0xFFE29A).opacity(0)]),
                            startPoint: tip, endPoint: CGPoint(x: tip.x + len, y: tip.y)))
                    }
                    // The lamp at the top
                    let glow = 10 + 4 * sin(t * 3)
                    ctx.fill(Path(ellipseIn: CGRect(x: tip.x - glow, y: tip.y - glow + 3, width: glow * 2, height: glow * 2)),
                             with: .radialGradient(Gradient(colors: [.white, Color(hex: 0xFFE29A).opacity(0.6), .clear]),
                                                   center: CGPoint(x: tip.x, y: tip.y + 3), startRadius: 0, endRadius: glow))
                    // Sparkles twinkling over the tower's shape (narrow at the top, wide at the foot)
                    for i in 0..<46 {
                        let v = rnd(i, 21)
                        let y = tip.y + 8 + v * (towerH - 10)
                        let half = towerH * 0.297 * pow(v, 1.6) + 2
                        let x = tip.x + (rnd(i, 22) - 0.5) * 2 * half
                        let a = max(0, sin(t * (5 + rnd(i, 23) * 6) + rnd(i, 24) * 20))
                        let s = 1.2 + 1.6 * a
                        ctx.fill(Path(ellipseIn: CGRect(x: x - s, y: y - s, width: s * 2, height: s * 2)), with: .color(.white.opacity(a)))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
