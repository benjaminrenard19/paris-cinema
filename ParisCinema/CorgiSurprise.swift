import AVFoundation
import CryptoKit
import SwiftUI

// MARK: - A present for Camille: the box waits when the app opens, and her corgi jumps out of it, once.
// It barks, wiggles, walks onto the snowy stage, and the snow fox comes to give it a kiss

enum CorgiSurprise {
    static let corgi = "🐕"
    private static let doneKey = "corgiSurpriseDone"

    /// Camille, by the name in her profile; or by her app id (only its fingerprint is written here) if she goes by another name.
    static var due: Bool {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SLOTH_CORGI"] != nil { return true }
        #endif
        let d = UserDefaults.standard
        guard !d.bool(forKey: doneKey) else { return false }
        let name = (d.string(forKey: "userName") ?? "").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        if name.split(whereSeparator: { !$0.isLetter }).first == "camille" { return true }
        guard let id = d.string(forKey: "communityUid") ?? Keychain.get("communityUid") else { return false }
        return SHA256.hash(data: Data(id.utf8)).map { String(format: "%02x", $0) }.joined() == "2c5f1e5c88c5fc34262ffff3e0bc5a20958dec96cfa29fa3747052336d63e6a5"
    }

    /// She welcomes it in: only now, as the whole app redraws with it and would freeze the leap. Closed before that, the present waits again.
    /// The corgi is hers, whole, on her stage. She can still choose another animal in My profile.
    static func give() {
        let d = UserDefaults.standard
        d.set(true, forKey: doneKey)
        d.set(corgi, forKey: "animal")
        d.set(true, forKey: "animalOnStage")
        d.set(true, forKey: BodyPlace.stage.key)
    }
}

/// Time that stops when the pictures do: after a hiccup the scene carries on where it was, and the leap isn't missed.
private final class SceneClock {
    private(set) var t = 0.0
    private var last: Date?
    /// What happens at a given time: a bark, the button…
    private var cues: [(at: Double, run: () -> Void)] = []
    func cue(_ at: Double, _ run: @escaping () -> Void) { cues.append((at, run)) }
    func read(_ now: Date) -> Double {
        if let last { t += min(max(0, now.timeIntervalSince(last)), 0.05) }
        last = now
        let due = cues.filter { $0.at <= t }
        if !due.isEmpty { cues.removeAll { $0.at <= t }; DispatchQueue.main.async { due.forEach { $0.run() } } }
        return t
    }
}

struct CorgiSurpriseView: View {
    let done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var clock = SceneClock()
    /// The time on that clock when the box was opened.
    @State private var opened: Double?
    @State private var settled = false
    /// Ready before the tap: starting it up would freeze the lid in the air.
    @State private var buzz = UINotificationFeedbackGenerator()
    @State private var bark: AVAudioPlayer?

    /// The scene is drawn in a 340 × 420 box, the floor at 392.
    private let w: CGFloat = 340, h: CGFloat = 420
    /// Seconds after the tap: two barks, off it walks, the fox arrives, the kiss, the button.
    private enum At { static let land = 2.0, bark = 2.15, bark2 = 2.7, walk = 3.7, fox = 5.3, kiss = 7.4, end = 9.0 }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x2A1B4A), Color(hex: 0x6B2F5C)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            RadialGradient(colors: [Color(hex: 0xFFE9A8).opacity(opened == nil ? 0.28 : 0.5), .clear], center: .center, startRadius: 10, endRadius: 330).ignoresSafeArea()
            TimelineView(.animation(paused: reduceMotion && settled)) { tl in
                let t = clock.read(tl.date), o = opened.map { reduceMotion ? 30 : t - $0 }
                ZStack {
                    curtains(o)
                    VStack(spacing: 0) {
                        words(o).frame(maxHeight: .infinity)
                        scene(t, o).frame(width: w, height: h).zIndex(1)
                        ZStack {
                            Color.clear
                            if settled {
                                Button { CorgiSurprise.give(); done() } label: { Text("Welcome to my stage!").font(.headline).padding(.horizontal, 26).padding(.vertical, 14).background(Capsule().fill(Color(hex: 0xB3121F))).foregroundStyle(.white) }
                                    .transition(.scale.combined(with: .opacity))
                            } else if opened == nil {
                                Text("Tap the present to open it").font(.callout).foregroundStyle(Color(hex: 0x3E2A5C))
                            }
                        }
                        .frame(height: 90).zIndex(2)
                    }
                    if let o, !reduceMotion {
                        Canvas { c, size in confetti(&c, size, o) }.ignoresSafeArea().allowsHitTesting(false)
                    }
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { open() }
        .onAppear {
            buzz.prepare()
            // Over your music, and quiet when the phone is on silent
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
            bark = Bundle.main.url(forResource: "CorgiBark", withExtension: "wav").flatMap { try? AVAudioPlayer(contentsOf: $0) }
            bark?.prepareToPlay()
        }
        .accessibilityAction { open() }
    }

    private func open() {
        guard opened == nil else { return }
        opened = clock.t
        buzz.notificationOccurred(.success)
        let t = clock.t, still = reduceMotion
        for at in still ? [0.2] : [At.bark, At.bark2] { clock.cue(t + at) { bark?.currentTime = 0; bark?.play() } }
        if !still { clock.cue(t + At.kiss) { UIImpactFeedbackGenerator(style: .soft).impactOccurred() } }
        clock.cue(t + (still ? 0.5 : At.end)) { withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { settled = true } }
    }

    private func words(_ o: Double?) -> some View {
        // Nothing gives it away before it's out
        let met = (o ?? 0) > 1.25, kissed = (o ?? 0) > At.kiss
        return VStack(spacing: 10) {
            Text(kissed ? "A kiss from the snow fox" : met ? "Meet your corgi!" : "Camille, a surprise from Ben is waiting for you")
                .font(.system(.title, design: .serif).weight(.bold))
            if met && !kissed { Text("It moves onto your stage. It loves sticks, naps, and now and then a crown.").font(.body).opacity(0.9) }
        }
        .multilineTextAlignment(.center).foregroundStyle(.white).padding(.horizontal, met ? 56 : 28)
        .fixedSize(horizontal: false, vertical: true)
        .opacity(o == nil || met ? 1 : 0)
    }

    /// The stage: its curtains slide in as the corgi walks on.
    private func curtains(_ o: Double?) -> some View {
        let k = smooth(((o ?? 0) - At.walk) / 1.8)
        return GeometryReader { g in
            Canvas { c, size in
                let red = Gradient(colors: [Color(hex: 0x7A0C18), Color(hex: 0xC81E30), Color(hex: 0x8E1020), Color(hex: 0xD02436), Color(hex: 0x7A0C18)])
                for s in [0, 1] as [CGFloat] {
                    let cw: CGFloat = 46, x = s == 0 ? -cw * (1 - k) : size.width - cw * k
                    c.fill(Path(CGRect(x: x, y: 0, width: cw, height: size.height)), with: .linearGradient(red, startPoint: CGPoint(x: x, y: 0), endPoint: CGPoint(x: x + cw, y: 0)))
                }
                let top = 78 * k; var v = Path(); v.move(to: CGPoint(x: -4, y: -4)); v.addLine(to: CGPoint(x: size.width + 4, y: -4)); v.addLine(to: CGPoint(x: size.width + 4, y: top)); v.addLine(to: CGPoint(x: size.width, y: top))
                for i in (0..<6).reversed() { let a = size.width / 6 * CGFloat(i), b = size.width / 6 * CGFloat(i + 1); v.addQuadCurve(to: CGPoint(x: a, y: top), control: CGPoint(x: (a + b) / 2, y: top + 26 * k)) }
                v.addLine(to: CGPoint(x: -4, y: top)); v.closeSubpath()
                if k > 0 { c.fill(v, with: .linearGradient(Gradient(colors: [Color(hex: 0x7A0C18), Color(hex: 0xC81E30)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: top + 14))); c.stroke(v, with: .color(Color(hex: 0xE8B931)), lineWidth: 2) }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }

    // MARK: The box and the corgi

    private func scene(_ t: Double, _ o: Double?) -> some View {
        // Out of the box: up to its shoulders, a leap over the edge, then it stands in front
        let k = o ?? 0, up = smooth((k - 0.25) / 0.55), leap = min(1, max(0, (k - 1.25) / 0.75)), out = leap > 0.35
        // Its little hop when it's kissed
        let glee = k > At.kiss + 0.25 && k < At.kiss + 0.85 ? sin((k - At.kiss - 0.25) / 0.6 * .pi) * 16 : 0
        let feet = 372 - 84 * up + (104 * leap) - sin(.pi * leap) * 150 - glee, size = 150 + 70 * leap
        // It walks away from the box, which leaves with the snow it stands on
        let pan = smooth((k - At.walk) / 2) * 330, walking = k > At.walk && k < At.walk + 2
        let x = w / 2 - 6 * leap + pan / 330 * 68
        let act: BodyAct = leap > 0 && leap < 1 ? .leap : walking ? .walk : .idle
        let wag = max(0, min(1, (k - At.land) / 0.15, (At.walk - 0.2 - k) / 0.3)) + (k > At.kiss + 0.3 ? 0.8 : 0)
        // The fox comes from the other side, leans in for a kiss, and stays by its side
        let come = smooth((k - At.fox) / 1.5), lean = smooth((k - At.kiss + 0.45) / 0.45) * (1 - 0.75 * smooth((k - At.kiss - 0.5) / 0.6))
        let foxX = -190 + 268 * come + 20 * lean
        let kind = BodyKind(CorgiSurprise.corgi)
        // Before it's opened, the box hops now and then: somebody is in there
        let beat = t.truncatingRemainder(dividingBy: 2.4), hop = o == nil && !reduceMotion && beat < 0.7 ? sin(beat / 0.7 * .pi * 4) * (0.7 - beat) : 0
        return ZStack {
            Canvas { c, size in c.translateBy(x: 180, y: 0); snow(&c, pan: pan, corgi: walking || pan > 0 ? x : nil, fox: come > 0 ? foxX : nil) }
                .frame(width: w + 360, height: 460).position(x: w / 2, y: 340 + 230)
            ZStack {
                Canvas { c, _ in box(&c, front: false, open: o != nil) }
                if let kind, o != nil, !out { corgi(kind, act, t, leap, size, x, feet, 0) }
                Canvas { c, _ in box(&c, front: true, open: o != nil) }
                tag.position(x: w / 2 + 46, y: 326)
                // A small picture that flies: drawn on a sheet as large as its flight, it froze the leap
                Canvas { c, _ in c.translateBy(x: 120, y: 80); lid(&c) }
                    .frame(width: 240, height: 160)
                    .rotationEffect(.degrees(k * 210)).opacity(k < 1.4 ? 1 - max(0, (k - 0.9) / 0.5) : 0)
                    .position(x: w / 2 + min(k, 1.4) * 190, y: 232 - min(k, 1.4) * 560 + min(k, 1.4) * min(k, 1.4) * 330)
            }
            .rotationEffect(.degrees(hop * 5), anchor: UnitPoint(x: 0.5, y: 0.93))
            .offset(x: pan, y: -abs(hop) * 14)
            if come > 0, let fox = BodyKind("🦊") {
                BodyFigure(kind: fox, act: .walk, length: .infinity, t: come < 1 && !reduceMotion ? t : 0.25, snowy: true)
                    .frame(width: 214, height: 267).scaleEffect(x: -1)
                    .rotationEffect(.degrees(5 * lean), anchor: .bottom)
                    .position(x: foxX, y: 392 - 267 * (236.0 / 250 - 0.5))
            }
            if let kind, out { corgi(kind, act, t, leap, size, x, feet, wag).rotationEffect(.degrees(-2.5 * lean), anchor: UnitPoint(x: 0.6, y: 0.93)) }
            woof(k).position(x: x + 34, y: 176)
            if k > At.kiss { hearts(min(k - At.kiss, 3), t).allowsHitTesting(false) }
        }
        .accessibilityElement().accessibilityLabel(o == nil ? Text("A present") : k > At.kiss ? Text("The snow fox kisses the corgi") : Text("A corgi"))
        .accessibilityAddTraits(o == nil ? .isButton : [])
    }

    private func corgi(_ kind: BodyKind, _ act: BodyAct, _ t: Double, _ leap: Double, _ size: CGFloat, _ x: Double, _ feet: Double, _ wag: Double) -> some View {
        BodyFigure(kind: kind, act: act, since: leap * 1.1, length: act == .leap ? 1.1 : .infinity, t: reduceMotion ? 0 : t, royal: true, bare: true, wiggle: wag)
            .frame(width: size, height: size * 1.25)
            // Its paws are at 236 of the 250 of its drawing
            .position(x: x, y: feet - size * 1.25 * (236.0 / 250 - 0.5))
    }

    /// The gift tag: a word from Ben.
    private var tag: some View {
        let day = D.today.suffix(5), noel = day >= "12-18" && day <= "12-31"
        return VStack(spacing: 1) {
            Text("For Camille").font(.system(size: 15, weight: .bold, design: .serif))
            Text(noel ? "Merry Christmas!" : "with a big kiss").font(.system(size: 12, design: .serif).italic())
            Text(verbatim: "Ben ❤️").font(.system(size: 13, weight: .semibold, design: .serif))
        }
        .foregroundStyle(Color(hex: 0x6E0912)).fixedSize()
        .padding(.leading, 20).padding(.trailing, 11).padding(.vertical, 7)
        .background {
            RoundedRectangle(cornerRadius: 9).fill(Color(hex: 0xFFF8E7)).shadow(color: .black.opacity(0.35), radius: 4, y: 2)
            RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0xD9A441), lineWidth: 1).padding(3)
        }
        .overlay(alignment: .leading) { Circle().fill(Color(hex: 0x1F8A4C)).frame(width: 7, height: 7).overlay(Circle().stroke(Color(hex: 0xB3121F), lineWidth: 1.5)).padding(.leading, 8) }
        .rotationEffect(.degrees(7))
    }

    /// Its two barks, written as well: the phone may be on silent.
    private func woof(_ k: Double) -> some View {
        let a = k >= At.bark && k < At.bark2 - 0.05 ? k - At.bark : k >= At.bark2 && k < At.walk - 0.3 ? k - At.bark2 : -1
        return Text("Woof!").font(.system(size: 21, weight: .heavy, design: .rounded)).foregroundStyle(Color(hex: 0x6B2F5C))
            .padding(.horizontal, 15).padding(.vertical, 8).background(Capsule().fill(.white))
            .rotationEffect(.degrees(8)).scaleEffect(a < 0 ? 0.3 : 0.75 + 0.25 * smooth(a / 0.14)).opacity(a < 0 || reduceMotion ? 0 : 1)
    }

    /// The kiss: a big heart, then small ones floating up.
    private func hearts(_ a: Double, _ t: Double) -> some View {
        ZStack {
            Text(verbatim: "❤️").font(.system(size: 46)).scaleEffect(0.3 + 0.7 * smooth(a / 0.3) + 0.06 * sin(t * 5)).position(x: 156, y: 156 - 22 * smooth(a / 1.2))
            ForEach(0..<7, id: \.self) { i in
                let b = max(0, a - Double(i) * 0.16), rise = min(1, b / 1.7)
                Text(verbatim: i % 2 == 0 ? "💕" : "❤️").font(.system(size: 15 + CGFloat(i % 3) * 5))
                    .opacity(b > 0 ? 1 - rise : 0)
                    .position(x: 156 + CGFloat([-46, 38, -18, 58, -70, 16, -34][i]) * (0.4 + 0.6 * rise), y: 180 - 130 * rise)
            }
        }
    }

    /// The snow, from its edge (52 above the paws) down to the foot of the screen, and the prints pressed into it.
    private func snow(_ c: inout GraphicsContext, pan: Double, corgi: Double?, fox: Double?) {
        var g = Path(); g.move(to: CGPoint(x: -180, y: 470))
        for i in 0...46 { let x = Double(i) * 16 - 180, u = x - pan; g.addLine(to: CGPoint(x: x, y: 12 + sin(u / 47) * 5 + sin(u / 19 + 1) * 2)) }
        g.addLine(to: CGPoint(x: 560, y: 470)); g.closeSubpath()
        c.fill(g, with: .linearGradient(Gradient(colors: [.white, Color(hex: 0xDCE8F7), Color(hex: 0xB9CCE6)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: 220)))
        /// A paw: its pad and four toes, pointing the way it went
        func paw(_ x: Double, _ y: Double, _ way: Double, _ s: Double) {
            let ink = GraphicsContext.Shading.color(Color(hex: 0x7F9BC4).opacity(0.75))
            c.fill(Path(ellipseIn: CGRect(x: x - 4 * s, y: y - 2.6 * s, width: 8 * s, height: 5.2 * s)), with: ink)
            for (dx, dy) in [(4.5, -3.2), (6.8, -1.1), (6.8, 1.3), (4.5, 3.3)] { c.fill(Path(ellipseIn: CGRect(x: x + (dx * way - 1.4) * s, y: y + (dy - 1) * s, width: 2.8 * s, height: 2) ), with: ink) }
        }
        if let corgi {
            // They stay where they were pressed: behind it, moving off with the snow
            for i in 0..<18 { let u = 232 - Double(i) * 17; if u + pan > corgi + 62 { paw(u + pan, i % 2 == 0 ? 47 : 60, -1, 1.15) } }
        }
        if let fox {
            for i in 0..<14 { let x = -170 + Double(i) * 19; if x < fox - 52 { paw(x, i % 2 == 0 ? 48 : 61, 1, 1.05) } }
        }
    }

    private func smooth(_ x: Double) -> Double { let v = min(1, max(0, x)); return v * v * (3 - 2 * v) }

    private func box(_ c: inout GraphicsContext, front: Bool, open: Bool) {
        let x0 = w / 2 - 95, top: CGFloat = 238, base: CGFloat = 388
        if !front {
            c.drawLayer { l in l.addFilter(.blur(radius: 9)); l.fill(Path(ellipseIn: CGRect(x: x0 - 16, y: base - 12, width: 222, height: 26)), with: .color(.black.opacity(0.45))) }
            if open { c.fill(Path(ellipseIn: CGRect(x: x0 + 2, y: top - 17, width: 186, height: 36)), with: .color(Color(hex: 0x06301A))) }
            return
        }
        var b = Path(); b.move(to: CGPoint(x: x0, y: top)); b.addQuadCurve(to: CGPoint(x: x0 + 190, y: top), control: CGPoint(x: w / 2, y: top + (open ? 34 : 14)))
        b.addLine(to: CGPoint(x: x0 + 181, y: base - 8)); b.addQuadCurve(to: CGPoint(x: x0 + 9, y: base - 8), control: CGPoint(x: w / 2, y: base + 14)); b.closeSubpath()
        c.fill(b, with: .linearGradient(Gradient(colors: [Color(hex: 0x4FBF7A), Color(hex: 0x1F8A4C), Color(hex: 0x0E5A30)]), startPoint: CGPoint(x: x0, y: top), endPoint: CGPoint(x: x0 + 190, y: base)))
        c.drawLayer { l in
            l.clip(to: b)
            for i in 0..<18 { let p = CGPoint(x: x0 + 16 + CGFloat(i % 6) * 32 + (i / 6 % 2 == 0 ? 0 : 16), y: top + 38 + CGFloat(i / 6) * 40); l.fill(Path(ellipseIn: CGRect(x: p.x - 5, y: p.y - 5, width: 10, height: 10)), with: .color(.white.opacity(0.3))) }
            let ribbon = CGRect(x: w / 2 - 15, y: top - 4, width: 30, height: 170)
            l.fill(Path(ribbon), with: .linearGradient(Gradient(colors: [Color(hex: 0xB3121F), Color(hex: 0xF2505A), Color(hex: 0xB3121F)]), startPoint: CGPoint(x: ribbon.minX, y: 0), endPoint: CGPoint(x: ribbon.maxX, y: 0)))
        }
    }

    /// The lid and its bow: shut, then thrown up and away.
    private func lid(_ l: inout GraphicsContext) {
        let r = CGRect(x: -104, y: -22, width: 208, height: 42)
        l.fill(Path(roundedRect: r, cornerRadius: 11), with: .linearGradient(Gradient(colors: [Color(hex: 0x6AD492), Color(hex: 0x23935A)]), startPoint: CGPoint(x: 0, y: -22), endPoint: CGPoint(x: 0, y: 20)))
        let red = GraphicsContext.Shading.linearGradient(Gradient(colors: [Color(hex: 0xFF6B70), Color(hex: 0xBE1522)]), startPoint: CGPoint(x: 0, y: -66), endPoint: CGPoint(x: 0, y: 14)), dark = GraphicsContext.Shading.color(Color(hex: 0x6E0912).opacity(0.7))
        l.fill(Path(CGRect(x: -15, y: -22, width: 30, height: 42)), with: red)
        for s in [-1, 1] as [CGFloat] {
            var b = Path(); b.move(to: CGPoint(x: 0, y: -24)); b.addCurve(to: CGPoint(x: s * 58, y: -46), control1: CGPoint(x: s * 14, y: -62), control2: CGPoint(x: s * 48, y: -74)); b.addCurve(to: CGPoint(x: 0, y: -24), control1: CGPoint(x: s * 66, y: -22), control2: CGPoint(x: s * 24, y: -16)); b.closeSubpath()
            l.fill(b, with: red); l.stroke(b, with: dark, lineWidth: 1.4)
        }
        let knot = Path(ellipseIn: CGRect(x: -12, y: -37, width: 24, height: 22)); l.fill(knot, with: red); l.stroke(knot, with: dark, lineWidth: 1.4)
    }

    /// A burst from the box, then a slow rain.
    private func confetti(_ c: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        func r(_ i: Int, _ k: Int) -> Double { let x = sin(Double(i * 97 + k * 131)) * 43758.5453; return x - floor(x) }
        let colors = [Color(hex: 0xF2C14E), Color(hex: 0x4CC9F0), Color(hex: 0x80ED99), Color(hex: 0xFF5C9A), Color(hex: 0xB79CFF), .white]
        for i in 0..<150 {
            let burst = i < 90, age = burst ? t - r(i, 1) * 0.15 : t - 0.8 - r(i, 1) * 3
            guard age > 0 else { continue }
            let x, y: Double
            if burst {
                let a = -Double.pi / 2 + (r(i, 2) - 0.5) * 2.2, v = 420 + r(i, 3) * 520, drag = (1 - exp(-age * 1.7)) / 1.7
                x = size.width / 2 + cos(a) * v * drag + sin(age * 3 + r(i, 4) * 6) * 8; y = size.height * 0.62 + sin(a) * v * drag + 95 * age * age
            } else { x = r(i, 2) * size.width + sin(age * 2 + r(i, 4) * 6) * 18; y = -20 + age * (110 + r(i, 3) * 90) }
            guard y < size.height + 20 else { continue }
            do {
                var l = c
                l.translateBy(x: x, y: y); l.rotate(by: .degrees(age * (160 + r(i, 5) * 260))); l.scaleBy(x: 1, y: abs(cos(age * 5 + r(i, 6) * 6)) * 0.8 + 0.2)
                let q = CGRect(x: -4.5, y: -3.2, width: 9, height: 6.4)
                l.fill(i % 3 == 0 ? Path(ellipseIn: q) : Path(q), with: .color(colors[i % colors.count]))
            }
        }
    }
}
