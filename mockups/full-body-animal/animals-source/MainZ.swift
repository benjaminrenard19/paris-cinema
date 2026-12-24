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
    let es = ["🐼", "🐻", "🐨", "🧸", "🦊"]
    func row(_ a: BodyAct, _ o: Outfit?) -> [Cell] { es.map { Cell(n: "", kind: BodyKind($0)!, act: a, o: o, wear: a == .nod ? nil : .pyjamas, w: 150) } + [Cell(n: "", kind: .sloth, act: a, o: o, wear: a == .nod ? nil : .pyjamas, w: 150)] }
    save(grid([row(.sleep, nil), row(.curl, nil), row(.nod, nil), row(.nod, .flower)]), "z1.png")
    func hang(_ a: BodyAct) -> some View { BodyFigure(kind: .sloth, hanging: true, act: a, since: 1, length: .infinity, t: 1, wear: a == .nod ? BodyWear(.flower) : .pyjamas, hat: a == .nod ? .flower : nil).frame(width: 260, height: 325).padding(30) }
    save(HStack { hang(.sleep); hang(.curl); hang(.nod) }.background(bg), "z2.png")
    let all = CommandLine.arguments[1].split(separator: ",").map(String.init)
    save(VStack(spacing: 0) { ForEach(0..<10, id: \.self) { r in HStack(spacing: 0) { ForEach(0..<10, id: \.self) { k in if r * 10 + k < all.count { TuckedIn(emoji: all[r * 10 + k]).frame(width: 90, height: 112).padding(.horizontal, 8).padding(.top, -36).padding(.bottom, 4) } } } } }.padding(30).padding(.top, 30).background(bg), "z3.png")
  } }
