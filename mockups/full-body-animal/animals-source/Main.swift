import SwiftUI
import AppKit
enum Animal { static let sloth = "🦥" }
struct Cell: View { let n: String; var kind: BodyKind; var act = BodyAct.idle; var o: Outfit? = nil; var wear: BodyWear? = nil; var w: CGFloat = 130
  var body: some View { VStack(spacing: 2) { BodyFigure(kind: kind, act: act, since: 1, length: 2, t: 1, wear: wear ?? o.map(BodyWear.init), hat: o).frame(width: w, height: w * 1.25)
    if !n.isEmpty { Text(n).font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.9)).fixedSize() } }.padding(.horizontal, 12) } }
let bg = LinearGradient(colors: [Color(hex: 0x3A2A5A), Color(hex: 0x1C1230)], startPoint: .top, endPoint: .bottom)
func grid(_ rows: [[Cell]]) -> some View { VStack(spacing: 10) { ForEach(0..<rows.count, id: \.self) { r in HStack(spacing: 0) { ForEach(0..<rows[r].count, id: \.self) { rows[r][$0] } } } }.padding(18).background(bg) }
@main struct M { @MainActor static func save<V: View>(_ v: V, _ n: String) { let r = ImageRenderer(content: v); r.scale = 2
    try! NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: n)) }
  @MainActor static func main() {
    let a = CommandLine.arguments
    if a[1] == "all" { for (i, set) in a[2...].enumerated() { save(grid(set.split(separator: ",").map { e in let k = BodyKind(String(e))!
        return [Cell(n: "", kind: k), Cell(n: "", kind: k, act: .eat), Cell(n: "", kind: k, act: .stretch), Cell(n: "", kind: k, act: .leap), Cell(n: "", kind: k, act: .walk), Cell(n: "", kind: k, act: .sleep, wear: .pyjamas), Cell(n: "", kind: k, act: .prop, o: .santa)] }), "all\(i).png") } ; return }
    if a[1] == "wheel" { let k = BodyKind("🐹")!
        func b(_ n: String, _ act: BodyAct, _ t: Double, _ o: Outfit?, _ w: BodyWear?) -> some View { VStack { BodyFigure(kind: k, act: act, since: 1, length: 2, t: t, wear: w, hat: o, joyful: true).frame(width: 180, height: 225); Text(n).font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.9)) }.padding(.horizontal, 12) }
        save(HStack(spacing: 0) { b("Birthday", .idle, 1, .party, .birthday); b("New Year", .prop, 1.2, .topHat, .newYear); b("14 July", .idle, 1.7, .beret, .bastille); b("Fête du Cinéma", .eat, 1, nil, .feteCinema); b("Celebration", .leap, 1.5, nil, nil); b("Nodded off", .nod, 1, .party, .birthday) }.padding(18).background(bg), a[2] + ".png"); return }
    if a[1] == "duo" {
        func b(_ e: String, _ act: BodyAct, _ t: Double, _ wg: CGFloat) -> some View { BodyFigure(kind: BodyKind(e)!, act: act, since: 1, length: 2, t: t, snowy: true, royal: e == "🐕", bare: true, wiggle: wg).frame(width: 220, height: 275).border(.white.opacity(0.2)) }
        save(HStack(spacing: 0) { b("🦊", .idle, 1, 0); b("🦊", .walk, 1.1, 0); b("🐕", .walk, 1.1, 0); b("🐕", .idle, 1.03, 1); b("🐕", .idle, 1.15, 1) }.padding(18).background(bg), a[2] + ".png"); return }
    if a[1] == "royal" { let k = BodyKind("🐕")!
        func b(_ n: String, _ act: BodyAct, _ hat: Outfit?, _ wear: BodyWear?) -> some View { VStack { BodyFigure(kind: k, act: act, since: 1, length: 2, t: 1, wear: wear, hat: hat, royal: true).frame(width: 180, height: 225); Text(n).font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.9)) }.padding(.horizontal, 12) }
        save(HStack(spacing: 0) { b("Tea time", .idle, nil, nil); b("Eating", .eat, nil, nil); b("Winter", .idle, .scarf, .winter); b("Tapped", .leap, nil, nil); b("Nodded off", .nod, nil, nil) }.padding(18).background(bg), a[2] + ".png"); return }
    if a[1] == "snow" { let k = BodyKind("🦊")!
        func b(_ n: String, _ act: BodyAct, _ hat: Outfit?, _ wear: BodyWear?) -> some View { VStack { BodyFigure(kind: k, act: act, since: 1, length: 2, t: 1, wear: wear, hat: hat, snowy: true).frame(width: 160, height: 200); Text(n).font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.9)) }.padding(.horizontal, 12) }
        save(VStack(spacing: 10) { HStack(spacing: 0) { b("Sitting", .idle, nil, nil); b("Eating", .eat, nil, nil); b("Morning stretch", .stretch, nil, nil); b("Tapped", .leap, nil, nil); b("Walking", .walk, nil, nil); b("Curled up", .curl, nil, .pyjamas) }
            HStack(spacing: 0) { b("Tucked in", .sleep, nil, .pyjamas); b("Nodded off", .nod, .scarf, .winter); b("Winter", .idle, .scarf, .winter); b("Christmas", .prop, .santa, .init(.santa)); b("New Year", .prop, .topHat, .newYear); b("Valentine's", .prop, .bow, .init(.bow)) } }.padding(18).background(bg), a[2] + ".png"); return }
    if a[1] == "black" { let k = BodyKind("🐱")!
        func b(_ n: String, _ act: BodyAct, _ hat: Outfit?, _ wear: BodyWear?) -> some View { VStack { BodyFigure(kind: k, act: act, since: 1, length: 2, t: 1, wear: wear, hat: hat, spooky: true).frame(width: 160, height: 200); Text(n).font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.9)) }.padding(.horizontal, 12) }
        save(HStack(spacing: 0) { b("Halloween", .idle, .witch, .halloween); b("With its pumpkin", .prop, .witch, .halloween); b("Playing", .eat, .witch, .halloween); b("Tapped", .leap, nil, nil); b("Curled up", .curl, nil, .pyjamas); b("Tucked in", .sleep, nil, .pyjamas); b("Nodded off", .nod, .witch, .halloween) }.padding(18).background(bg), a[2] + ".png"); return }
    if a[1] == "rudolph" { let k = BodyKind("🦌")!
        func b(_ n: String, _ act: BodyAct, _ hat: Outfit?, _ wear: BodyWear?, _ red: Bool = true) -> some View { VStack { BodyFigure(kind: k, act: act, since: 1, length: 2, t: 1, wear: wear, hat: hat, snowy: true, rudolph: red).frame(width: 200, height: 250); Text(n).font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.9)) }.padding(.horizontal, 12) }
        save(VStack(spacing: 10) { HStack(spacing: 0) { b("The rest of the year", .idle, nil, nil, false); b("December", .idle, .scarf, .winter); b("Christmas", .prop, .santa, .init(.santa)); b("Tapped", .leap, .santa, .init(.santa)) }
            HStack(spacing: 0) { b("New Year's Eve", .prop, .topHat, .newYear); b("Curled up", .curl, nil, .pyjamas); b("Tucked in", .sleep, nil, .pyjamas); b("Nodded off", .nod, .santa, .init(.santa)) } }.padding(18).background(bg), a[2] + ".png"); return }
    if a[1] == "traits" {
        func b(_ n: String, _ e: String, _ act: BodyAct, _ hat: Outfit? = nil, _ wear: BodyWear? = nil, m: Int = 10, eve: Bool = false, r: Bool = false, s: Double = 1) -> some View { VStack { BodyFigure(kind: BodyKind(e)!, act: act, since: s, length: 2, t: 1.3, wear: wear, hat: hat, month: m, evening: eve, royal: r).frame(width: 200, height: 250).padding(.top, -40); Text(n).font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.9)) }.padding(.horizontal, 20) }
        save(VStack(spacing: 10) {
            HStack(spacing: 0) { b("The popcorn thief", "🦝", .idle); b("Walking", "🦝", .walk, .scarf, .winter); b("Tapped", "🦝", .leap, s: 0.55); b("Nodded off", "🦝", .nod) }
            HStack(spacing: 0) { b("By day", "🦡", .idle); b("In the evening", "🦡", .idle, eve: true); b("Winter evening", "🦡", .walk, .scarf, .winter, eve: true); b("Curled up by its lantern", "🦡", .curl, nil, .pyjamas, eve: true) }
            HStack(spacing: 0) { b("A rose in its mouth", "🦨", .idle); b("Smells of roses", "🦨", .leap); b("Valentine's", "🦨", .prop, .bow, .valentine); b("Nodded off", "🦨", .nod) }
            HStack(spacing: 0) { b("Its birch log", "🦫", .idle); b("On the building site", "🦫", .idle, r: true); b("Summer", "🦫", .walk, .sunglasses, .summer, r: true); b("Tapped", "🦫", .leap, r: true) }
            HStack(spacing: 0) { b("Christmas", "🦔", .idle, .santa, .christmas, m: 12); b("Winter", "🦔", .idle, .scarf, .winter, m: 1); b("Spring", "🦔", .idle, m: 4); b("Summer", "🦔", .idle, m: 7) }
            HStack(spacing: 0) { b("Autumn", "🦔", .idle, m: 10); b("Tapped", "🦔", .leap, m: 12); b("Curled up", "🦔", .curl, nil, .pyjamas, m: 12); b("Stretching", "🦔", .stretch, m: 4) }
        }.padding(18).background(bg), a[2] + ".png"); return }
    if a[1] == "peck" {
        func b(_ e: String, _ w: BodyWear, _ h: Outfit) -> some View { BodyFigure(kind: BodyKind(e)!, act: .eat, since: 1, length: 2, t: 1.3, wear: w, hat: h, month: 1).frame(width: 190, height: 237.5).padding(.horizontal, 20) }
        save(VStack(spacing: 0) { HStack(spacing: 0) { ForEach(["🐓", "🐔", "🦃", "🦆", "🪿"], id: \.self) { b($0, .winter, .scarf) } }; HStack(spacing: 0) { ForEach(["🐓", "🐔", "🦃", "🦆", "🪿"], id: \.self) { b($0, .awards, .bowTie) } } }.background(bg), a[2] + ".png"); return }
    if a[1] == "six" {
        func b(_ n: String, _ e: String, _ act: BodyAct, _ hat: Outfit? = nil, _ wear: BodyWear? = nil, m: Int = 10, s: Double = 0.6, d: Double? = nil) -> some View { VStack { BodyFigure(kind: BodyKind(e)!, act: act, since: s, length: 2, t: 1.3, wear: wear, hat: hat, month: m, touched: d).frame(width: 190, height: 237.5); Text(n).font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.9)) }.padding(.horizontal, 20) }
        save(VStack(spacing: 10) {
            HStack(spacing: 0) { b("The rooster", "🐓", .idle); b("Pecking", "🐓", .eat, s: 1); b("Tapped: it calls the sun", "🐓", .leap); b("Then its feathers fall", "🐓", .idle, d: 1.7) }
            HStack(spacing: 0) { b("The hen and her chick", "🐔", .idle); b("Tapped: she drops an egg", "🐔", .leap, s: 0.45); b("It cracks…", "🐔", .idle, d: 2.0); b("…and a chick is born", "🐔", .idle, d: 3.0) }
            HStack(spacing: 0) { b("Spring: three chicks", "🐔", .idle, .flower, .spring, m: 4); b("Spring: painted eggs", "🐔", .curl, nil, .pyjamas, m: 4); b("Pecking", "🐔", .eat, m: 4, s: 1); b("Winter", "🐔", .idle, .scarf, .winter, m: 1) }
            HStack(spacing: 0) { b("The turkey in autumn", "🦃", .idle); b("Tapped: feathers everywhere", "🦃", .leap); b("They rock down", "🦃", .idle, d: 1.8); b("December", "🦃", .idle, .santa, .christmas, m: 12) }
            HStack(spacing: 0) { b("The duck's rain boots", "🦆", .idle); b("Tapped: splash", "🦆", .leap); b("In its puddle", "🦆", .idle, d: 1.6); b("Summer: bare feet", "🦆", .walk, .sunglasses, .summer, m: 7) }
            HStack(spacing: 0) { b("The goose", "🪿", .idle); b("Pecking", "🪿", .eat, s: 1); b("Tapped: it drops an egg", "🪿", .leap, s: 0.45); b("…a golden one!", "🪿", .idle, d: 2.2) }
        }.padding(18).background(bg), a[2] + ".png"); return }
    if a[1] == "five" {
        func b(_ n: String, _ e: String, _ act: BodyAct, _ hat: Outfit? = nil, _ wear: BodyWear? = nil, m: Int = 10, s: Double = 0.5) -> some View { VStack { BodyFigure(kind: BodyKind(e)!, act: act, since: s, length: 2, t: 1.3, wear: wear, hat: hat, month: m).frame(width: 200, height: 250); Text(n).font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.9)) }.padding(.horizontal, 20) }
        save(VStack(spacing: 10) {
            HStack(spacing: 0) { b("Peanuts in its trunk", "🐘", .idle); b("Tapped: a shower", "🐘", .leap); b("Birthday", "🐘", .idle, .party, .birthday); b("Nodded off", "🐘", .nod) }
            HStack(spacing: 0) { b("Winter", "🦣", .idle, m: 1); b("Summer: an ice lolly", "🦣", .idle, m: 7); b("Autumn, spring", "🦣", .idle, m: 10); b("Tapped: snow", "🦣", .leap, m: 12) }
            HStack(spacing: 0) { b("Its little bird", "🦏", .idle); b("Tapped: it flies", "🦏", .leap); b("Both asleep", "🦏", .curl, nil, .pyjamas); b("Winter", "🦏", .walk, .scarf, .winter, m: 1) }
            HStack(spacing: 0) { b("Its bath duck", "🦛", .idle); b("Tapped: bubbles", "🦛", .leap); b("Summer", "🦛", .walk, .sunglasses, .summer, m: 7); b("Curled up", "🦛", .curl, nil, .pyjamas) }
            HStack(spacing: 0) { b("Spring", "🐩", .idle, m: 4); b("Summer", "🐩", .idle, m: 7); b("Autumn", "🐩", .idle, m: 10); b("December: it sparkles", "🐩", .idle, m: 12) }
        }.padding(18).background(bg), a[2] + ".png"); return }
    let k = BodyKind(a[1])!
    save(grid([[Cell(n: ["🐻‍❄️", "🐻", "🐼"].contains(a[1]) ? "Standing" : "Sitting", kind: k, w: 160), Cell(n: "Eating", kind: k, act: .eat, w: 160), Cell(n: "Morning stretch", kind: k, act: .stretch, w: 160), Cell(n: "Tapped", kind: k, act: .leap, w: 160), Cell(n: "Walking", kind: k, act: .walk, w: 160), Cell(n: "Curled up", kind: k, act: .curl, wear: .pyjamas, w: 160), Cell(n: "Tucked in", kind: k, act: .sleep, wear: .pyjamas, w: 160), Cell(n: "Nodded off", kind: k, act: .nod, w: 160)]]), a[2] + "-1-poses.png")
    let o: [(String, Outfit?, BodyWear?)] = [("Winter", .scarf, nil), ("Spring", .flower, nil), ("Summer", .sunglasses, nil), ("Autumn", .cap, nil), ("Birthday", .party, nil), ("Valentine's", .bow, nil), ("Christmas", .santa, nil), ("New Year", .topHat, nil), ("14 July", .beret, nil), ("Halloween", .witch, nil), ("Cannes", .starGlasses, nil), ("César, Oscars", .bowTie, nil), ("Fête du Cinéma", nil, .feteCinema), ("Night", nil, .pyjamas)]
    save(grid([o[0..<7], o[7..<14]].map { $0.map { Cell(n: $0.0, kind: k, act: $0.0 == "Winter" ? .idle : $0.0 == "Night" ? .curl : .prop, o: $0.1, wear: $0.2) } }), a[2] + "-2-clothes.png")
  } }
