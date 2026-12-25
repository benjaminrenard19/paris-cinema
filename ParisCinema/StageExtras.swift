import SwiftUI

// MARK: - Your animal, your birthday, and the stage through the seasons

/// Your animal: your profile picture and, if you like, it takes the stage instead of the sloth.
enum Animal {
    static let all = [
        // The first 18, shown straight away
        "🦥", "🐼", "🦊", "🐨", "🐯", "🦁", "🐸", "🐵", "🐧", "🦉", "🐙", "🐶", "🐱", "🐰", "🦄", "🐢", "🦦", "🐻",
        // Soft toys
        "🧸",
        // Forest and countryside
        "🐻‍❄️", "🐹", "🐭", "🐿️", "🦔", "🦝", "🦡", "🦨", "🦫", "🐺", "🦌", "🫎", "🐗", "🦇",
        // Farm
        "🐮", "🐷", "🐔", "🐣", "🐥", "🦆", "🪿", "🐑", "🐐", "🐴", "🫏", "🐕", "🐩", "🐈‍⬛", "🐓", "🦃",
        // Savannah and jungle
        "🐘", "🦒", "🦓", "🦏", "🦛", "🐪", "🦘", "🦍", "🦧", "🐆", "🐊", "🦎", "🐍", "🦙",
        // Birds
        "🦜", "🦩", "🦚", "🦢", "🦅", "🐦", "🐦‍⬛", "🕊️", "🦤",
        // Sea
        "🐳", "🐬", "🦭", "🦈", "🐠", "🐡", "🐟", "🦀", "🦞", "🦐", "🦑", "🪼",
        // Small creatures
        "🐝", "🐞", "🦋", "🐌", "🐛", "🐜", "🦗", "🕷️", "🦂",
        // Legends and dinosaurs
        "🐉", "🐲", "🦕", "🦖", "🦣", "🐦‍🔥",
    ]
    static let sloth = "🦥"
}

/// The stage's mood: the season, Halloween, December lights, or your birthday party.
enum StageMood: Equatable {
    case winter, spring, summer, autumn, halloween, birthday

    /// Your birthday is "MM-dd" (no year), empty when you haven't said. It comes before Halloween.
    /// Debug: SLOTH_HALLOWEEN=1 shows 31 October.
    static func now(birthday: String, date: Date = Date()) -> StageMood {
        let today = String(D.str(date).suffix(5))
        #if DEBUG
        if ProcessInfo.processInfo.environment["SLOTH_HALLOWEEN"] != nil { return .halloween }
        #endif
        if !birthday.isEmpty, birthday == today { return .birthday }
        if today == "10-31" { return .halloween }
        switch D.cal.component(.month, from: date) {
        case 12, 1, 2: return .winter
        case 3, 4, 5: return .spring
        case 6, 7, 8: return .summer
        default: return .autumn
        }
    }

    static var isDecember: Bool { D.cal.component(.month, from: Date()) == 12 }
}

/// Light effects on the stage: snow, spring petals, summer fireflies, autumn maple leaves falling
/// from the top of the curtain, confetti on your birthday, and string lights in December.
/// A few particles drawn on a Canvas, 30 times a second; still when Reduce Motion is on.
struct StageEffects: View {
    let mood: StageMood
    var lights = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || scenePhase != .active)) { timeline in
            Canvas { ctx, size in
                let t = reduceMotion ? 4.0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
                draw(&ctx, size, t)
                if lights { drawLights(&ctx, size, t) }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// A stable pseudo-random number in 0..<1 for particle i.
    private func r(_ i: Int, _ k: Int) -> Double {
        let x = sin(Double(i * 127 + k * 311) * 12.9898) * 43758.5453
        return x - floor(x)
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let w = size.width, h = size.height
        switch mood {
        case .winter:
            for i in 0..<22 {
                let speed = 10 + r(i, 1) * 14, x0 = r(i, 2) * w, d = 2 + r(i, 3) * 2.5
                let y = (t * speed + r(i, 4) * h).truncatingRemainder(dividingBy: h + 10) - 5
                let x = x0 + sin(t * 0.8 + r(i, 5) * 6) * 8
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(.white.opacity(0.55 + r(i, 6) * 0.4)))
            }
        case .spring:
            for i in 0..<14 {
                let speed = 8 + r(i, 1) * 10, x0 = r(i, 2) * w
                let y = (t * speed + r(i, 4) * h).truncatingRemainder(dividingBy: h + 12) - 6
                let x = x0 + sin(t * 0.7 + r(i, 5) * 6) * 14
                var c = ctx
                c.translateBy(x: x, y: y)
                c.rotate(by: .radians(t * 0.9 + r(i, 6) * 6))
                let pink = i % 2 == 0 ? Color(hex: 0xFFB7C9) : Color(hex: 0xFFE3EC)
                c.fill(Path(ellipseIn: CGRect(x: -4, y: -2.5, width: 8, height: 5)), with: .color(pink.opacity(0.9)))
            }
        case .summer:
            for i in 0..<12 {
                let x = r(i, 2) * w + sin(t * 0.35 + r(i, 5) * 6) * 18
                let y = h * (0.35 + r(i, 3) * 0.5) + cos(t * 0.3 + r(i, 4) * 6) * 10
                let glow = max(0, sin(t * (1.2 + r(i, 6)) + r(i, 7) * 6))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10)),
                         with: .color(Color(hex: 0xFFD60A).opacity(0.18 * glow)))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 1.6, y: y - 1.6, width: 3.2, height: 3.2)),
                         with: .color(Color(hex: 0xFFF3A0).opacity(0.25 + 0.75 * glow)))
            }
        case .autumn, .halloween:   // (the Films page has its own graveyard on the 31st: Halloween.swift)
            let leaf = ctx.resolve(Text("🍁").font(.system(size: 13)))
            for i in 0..<9 {
                let speed = 12 + r(i, 1) * 12, x0 = r(i, 2) * w
                let y = (t * speed + r(i, 4) * h).truncatingRemainder(dividingBy: h + 16) - 8
                let x = x0 + sin(t * 0.9 + r(i, 5) * 6) * 16
                var c = ctx
                c.translateBy(x: x, y: y)
                c.rotate(by: .radians(sin(t * 1.3 + r(i, 6) * 6) * 0.9))
                // Fainter behind your name
                if x > w * 0.24, x < w * 0.76, y > h * 0.58, y < h * 0.82 { c.opacity = 0.3 }
                let s = 0.7 + r(i, 7) * 0.5
                c.scaleBy(x: s, y: s)
                c.draw(leaf, at: .zero)
            }
        case .birthday:
            let colors: [Color] = [Color(hex: 0xFF453A), Color(hex: 0xFFD60A), Color(hex: 0x30D158), Color(hex: 0x0A84FF),
                                   Color(hex: 0xBF5AF2), .white]
            for i in 0..<26 {
                let speed = 18 + r(i, 1) * 22, x0 = r(i, 2) * w
                let y = (t * speed + r(i, 4) * h).truncatingRemainder(dividingBy: h + 10) - 5
                let x = x0 + sin(t * 1.4 + r(i, 5) * 6) * 10
                var c = ctx
                c.translateBy(x: x, y: y)
                c.rotate(by: .radians(t * (2 + r(i, 6) * 3)))
                let rect = i % 3 == 0 ? CGRect(x: -2, y: -2, width: 4, height: 4) : CGRect(x: -3, y: -1.2, width: 6, height: 2.4)
                c.fill(i % 3 == 0 ? Path(ellipseIn: rect) : Path(rect), with: .color(colors[i % colors.count]))
            }
        }
    }

    /// A string of little bulbs along the bottom of the pelmet, twinkling.
    private func drawLights(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let w = size.width, y0 = size.height * 0.135
        let colors: [Color] = [Color(hex: 0xFF453A), Color(hex: 0xFFD60A), Color(hex: 0x30D158), Color(hex: 0x64D2FF)]
        var wire = Path()
        let n = 15
        for i in 0...n {
            let x = w * (0.04 + 0.92 * Double(i) / Double(n))
            let y = y0 + sin(Double(i) / Double(n) * .pi * 3) * 3
            if i == 0 { wire.move(to: CGPoint(x: x, y: y)) } else { wire.addLine(to: CGPoint(x: x, y: y)) }
        }
        ctx.stroke(wire, with: .color(.black.opacity(0.5)), lineWidth: 0.8)
        for i in 0..<n {
            let x = w * (0.04 + 0.92 * (Double(i) + 0.5) / Double(n))
            let y = y0 + sin((Double(i) + 0.5) / Double(n) * .pi * 3) * 3 + 2.5
            let on = 0.45 + 0.55 * max(0, sin(t * 2.2 + Double(i) * 1.7))
            let c = colors[i % colors.count]
            ctx.fill(Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10)), with: .color(c.opacity(0.25 * on)))
            ctx.fill(Path(ellipseIn: CGRect(x: x - 2, y: y - 2.6, width: 4, height: 5.2)), with: .color(c.opacity(on)))
        }
    }
}

// MARK: - Choosing them (first launch and My profile)

/// One place's switch for the whole body.
private struct BodySwitch: View {
    let place: BodyPlace
    @AppStorage private var on: Bool

    init(place: BodyPlace) {
        self.place = place
        _on = AppStorage(wrappedValue: true, place.key)
    }

    var body: some View { Toggle(place.title, isOn: $on) }
}

/// Pick your animal, whether it replaces the sloth on the stage, and your birthday.
struct AnimalAndBirthdayFields: View {
    @AppStorage("animal") private var animal = Animal.sloth
    @AppStorage("animalOnStage") private var onStage = true
    @AppStorage("animalPose") private var pose = "rod"
    @AppStorage("stageCount") private var stageCount = true
    @AppStorage("birthday") private var birthday = ""
    @State private var allAnimals = false

    /// The first 18, plus yours if it's further down; or every animal.
    private var shown: [String] {
        if allAnimals { return Animal.all }
        let first = Array(Animal.all.prefix(18))
        return first.contains(animal) ? first : first + [animal]
    }

    /// The places where a whole animal would show: everywhere if it's yours, the stage if the sloth stands in.
    private var bodyPlaces: [BodyPlace] {
        BodyKind(animal) != nil ? BodyPlace.allCases : onStage ? [] : [.stage]
    }

    var body: some View {
        Section {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 10) {
                ForEach(shown, id: \.self) { a in
                    Button { animal = a } label: {
                        Group {
                            // The corgi has no emoji of its own
                            if a == CorgiSurprise.corgi, let k = BodyKind(a) { BodyFigure(kind: k).frame(width: 40, height: 50).offset(y: -6) } else { Text(a).font(.system(size: 30)) }
                        }
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(a == animal ? Color.theme.opacity(0.25) : Color.secondary.opacity(0.1)))
                            .overlay(Circle().stroke(a == animal ? Color.theme : .clear, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(a == animal ? .isSelected : [])
                }
            }
            .padding(.vertical, 6)
            Button(allAnimals ? String(localized: "Fewer animals") : String(localized: "Show all \(Animal.all.count) animals")) {
                withAnimation { allAnimals.toggle() }
            }
            if animal != Animal.sloth {
                Toggle("Put it on the stage instead of the sloth", isOn: $onStage)
            }
            // Only the sloth hangs from the rod
            if animal == Animal.sloth || !onStage {
                Picker("On the stage", selection: $pose) {
                    Text("Hanging from the curtain rod").tag("rod")
                    Text("Waiting on the stage").tag("stage")
                }
            }
            Toggle("My film count on the stage", isOn: $stageCount)
            Text("Your sign earns a star as your year fills up: at 10, 25, 50, 75, 100 and 150 films.")
                .font(.footnote).foregroundStyle(.secondary)
        } header: {
            Text("Your animal")
        } footer: {
            Text("It's your profile picture, and it can take the sloth's place on the stage of the Films page. The sloth can hang from the curtain rod; the other animals wait on the boards.")
        }
        if !bodyPlaces.isEmpty {
            Section {
                ForEach(bodyPlaces) { BodySwitch(place: $0) }
            } header: {
                Text("Whole body")
            } footer: {
                Text("The fox, the sloth, the teddy bear, the panda, the koala, the bear, the tiger, the polar bear, the lion, the dog, the cat, the rabbit, the hamster, the mouse, the monkey, the wolf, the cow, the corgi, the pig, the horse, the unicorn, the boar, the moose, the deer, the donkey, the zebra, the goat, the sheep, the llama, the camel, the giraffe, the leopard, the black cat, the raccoon, the badger, the skunk, the beaver, the hedgehog, the elephant, the mammoth, the rhino, the hippo, the poodle, the rooster, the hen, the turkey, the duck and the goose are drawn from head to paws: they eat, stretch, dress for the season and nod off when you leave them alone. Tap yours on the stage to say hello. At night, every animal is tucked in. Turn a switch off for the simpler look.")
            }
        }
        Section {
            Toggle("Tell Sloth Cinema my birthday", isOn: Binding(get: { !birthday.isEmpty }, set: { birthday = $0 ? (birthday.isEmpty ? "01-01" : birthday) : "" }))
            if !birthday.isEmpty {
                HStack {
                    Picker("Day", selection: part(day: true)) {
                        ForEach(1...31, id: \.self) { d in Text(String(d)).tag(d) }
                    }
                    Picker("Month", selection: part(day: false)) {
                        ForEach(1...12, id: \.self) { m in Text(D.fmtCap(String(format: "2026-%02d-01", m), "LLLL")).tag(m) }
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: 120)
            }
        } header: {
            Text("Your birthday")
        } footer: {
            Text("That day, the stage throws you a party. No year needed.")
        }
    }

    /// Day or month of "MM-dd" as a number.
    private func part(day: Bool) -> Binding<Int> {
        Binding(get: {
            let bits = birthday.split(separator: "-").compactMap { Int($0) }
            guard bits.count == 2 else { return 1 }
            return day ? bits[1] : bits[0]
        }, set: { v in
            let bits = birthday.split(separator: "-").compactMap { Int($0) }
            var m = bits.count == 2 ? bits[0] : 1, d = bits.count == 2 ? bits[1] : 1
            if day { d = v } else { m = v }
            let maxDay = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]
            birthday = String(format: "%02d-%02d", m, min(d, maxDay))
        })
    }
}
