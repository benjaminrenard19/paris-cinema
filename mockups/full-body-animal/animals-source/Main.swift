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
    let k = BodyKind(a[1])!
    save(grid([[Cell(n: ["🐻‍❄️", "🐻", "🐼"].contains(a[1]) ? "Standing" : "Sitting", kind: k, w: 160), Cell(n: "Eating", kind: k, act: .eat, w: 160), Cell(n: "Morning stretch", kind: k, act: .stretch, w: 160), Cell(n: "Tapped", kind: k, act: .leap, w: 160), Cell(n: "Walking", kind: k, act: .walk, w: 160), Cell(n: "Curled up", kind: k, act: .curl, wear: .pyjamas, w: 160), Cell(n: "Tucked in", kind: k, act: .sleep, wear: .pyjamas, w: 160), Cell(n: "Nodded off", kind: k, act: .nod, w: 160)]]), a[2] + "-1-poses.png")
    let o: [(String, Outfit?, BodyWear?)] = [("Winter", .scarf, nil), ("Spring", .flower, nil), ("Summer", .sunglasses, nil), ("Autumn", .cap, nil), ("Birthday", .party, nil), ("Valentine's", .bow, nil), ("Christmas", .santa, nil), ("New Year", .topHat, nil), ("14 July", .beret, nil), ("Halloween", .witch, nil), ("Cannes", .starGlasses, nil), ("César, Oscars", .bowTie, nil), ("Fête du Cinéma", nil, .feteCinema), ("Night", nil, .pyjamas)]
    save(grid([o[0..<7], o[7..<14]].map { $0.map { Cell(n: $0.0, kind: k, act: $0.0 == "Winter" ? .idle : $0.0 == "Night" ? .curl : .prop, o: $0.1, wear: $0.2) } }), a[2] + "-2-clothes.png")
  } }
