import SwiftUI
import AppKit
enum Animal { static let sloth = "🦥" }
struct Cell: View { let n: String; var kind = BodyKind.teddy; var act = BodyAct.idle; var o: Outfit? = nil; var wear: BodyWear? = nil; var t = 1.0; var hang = false
  var body: some View { VStack(spacing: 4) {
    BodyFigure(kind: kind, hanging: hang, act: act, since: 1, length: 2, t: t, wear: wear ?? o.map(BodyWear.init), hat: o).frame(width: 170, height: 212)
    Text(n).font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.9)).fixedSize() }.padding(.horizontal, 10) } }
let bg = LinearGradient(colors: [Color(hex: 0x3A2A5A), Color(hex: 0x1C1230)], startPoint: .top, endPoint: .bottom)
func grid(_ rows: [[Cell]]) -> some View { VStack(spacing: 16) { ForEach(0..<rows.count, id: \.self) { r in HStack(spacing: 0) { ForEach(0..<rows[r].count, id: \.self) { rows[r][$0] } } } }.padding(20).background(bg) }
@main struct M { @MainActor static func save<V: View>(_ v: V, _ n: String) { let r = ImageRenderer(content: v); r.scale = 2
    try! NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: n)) }
  @MainActor static func main() {
    save(grid([[Cell(n: "Sitting"), Cell(n: "Eating", act: .eat), Cell(n: "Morning stretch", act: .stretch), Cell(n: "Tapped: jumps", act: .leap), Cell(n: "Walking (red carpet)", act: .walk), Cell(n: "Asleep", act: .sleep, wear: .pyjamas)],
      [Cell(n: "Teddy bear", act: .idle), Cell(n: "Fox", kind: .fox), Cell(n: "Sloth", kind: .sloth, hang: true)]]), "1-teddy-poses.png")
    let a: [(String, Outfit?, BodyWear?, BodyAct)] = [("Winter", .scarf, nil, .idle), ("Spring", .flower, nil, .prop), ("Summer", .sunglasses, nil, .prop), ("Autumn", .cap, nil, .prop), ("Birthday", .party, nil, .prop), ("Valentine's", .bow, nil, .prop), ("Christmas", .santa, nil, .prop)]
    let b: [(String, Outfit?, BodyWear?, BodyAct)] = [("New Year", .topHat, nil, .prop), ("14 July", .beret, nil, .prop), ("Halloween", .witch, nil, .prop), ("Cannes", .starGlasses, nil, .prop), ("César, Oscars", .bowTie, nil, .prop), ("Fête du Cinéma", nil, .feteCinema, .prop), ("Red carpet", .bowTie, nil, .walk)]
    save(grid([a, b].map { $0.map { Cell(n: $0.0, act: $0.3, o: $0.1, wear: $0.2) } }), "2-teddy-clothes.png")
  } }
