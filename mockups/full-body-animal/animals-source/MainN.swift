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
    let floor = LinearGradient(colors: [Color(hex: 0x4A2512), Color(hex: 0x1E0D05)], startPoint: .top, endPoint: .bottom)
    func a(_ e: String, _ act: BodyAct, _ o: Outfit? = nil) -> some View { BodyFigure(kind: BodyKind(e)!, act: act, since: 1, length: 2, t: 1, wear: o.map(BodyWear.init), hat: o).frame(width: 162, height: 202) }
    func boards<V: View>(_ v: V) -> some View { v.frame(width: 554.5, height: 262, alignment: .bottom).padding(.bottom, 14)
      .background { ZStack(alignment: .bottom) { LinearGradient(colors: [Color(hex: 0x3A2A5A), Color(hex: 0x6B3A5E)], startPoint: .top, endPoint: .bottom); RadialGradient(colors: [Color(hex: 0xFFF3C4).opacity(0.35), .clear], center: .center, startRadius: 5, endRadius: 260); floor.frame(height: 50) } }
      .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous)) }
    if CommandLine.arguments.count > 2, CommandLine.arguments[2] == "deer" {
      func f(_ e: String, _ o: Outfit?) -> some View { BodyFigure(kind: BodyKind(e)!, act: .idle, since: 1, length: 2, t: 1, wear: o.map(BodyWear.init), hat: o).frame(width: 160, height: 200) }
      save(VStack(spacing: 14) { boards(HStack(spacing: 6) { f("🐑", .flower); f("🦌", .santa); f("🐐", .beret) }); boards(HStack(spacing: 30) { f("🦓", .sunglasses); f("🫏", .party) }) }, CommandLine.arguments[1]); return }
    if CommandLine.arguments.count > 2, CommandLine.arguments[2] == "tall" {
      func f(_ e: String, _ o: Outfit?) -> some View { BodyFigure(kind: BodyKind(e)!, act: .idle, since: 1, length: 2, t: 1, wear: o.map(BodyWear.init), hat: o).frame(width: 160, height: 200) }
      save(VStack(spacing: 14) { boards(HStack(spacing: 6) { f("🦙", .flower); f("🦒", .scarf); f("🐪", .sunglasses) }); boards(HStack(spacing: 30) { f("🐆", .party); f("🐈‍⬛", .bowTie) }) }, CommandLine.arguments[1]); return }
    if CommandLine.arguments.count > 2, CommandLine.arguments[2] == "farmbirds" {
      func f(_ e: String, _ o: Outfit?, _ m: Int, _ d: Double? = nil) -> some View { BodyFigure(kind: BodyKind(e)!, act: .idle, since: 1, length: 2, t: 1.3, wear: o.map(BodyWear.init), hat: o, month: m, touched: d).frame(width: 160, height: 200) }
      save(VStack(spacing: 14) { boards(HStack(spacing: 6) { f("🐓", .beret, 7); f("🦃", .topHat, 10); f("🦆", .party, 10) }); boards(HStack(spacing: 30) { f("🐔", .flower, 6, 3.1); f("🪿", .bow, 2, 2.2) }) }, CommandLine.arguments[1]); return }
    if CommandLine.arguments.count > 2, CommandLine.arguments[2] == "safari" {
      func f(_ e: String, _ o: Outfit?, _ m: Int) -> some View { BodyFigure(kind: BodyKind(e)!, act: .idle, since: 1, length: 2, t: 1, wear: o.map(BodyWear.init), hat: o, month: m).frame(width: 160, height: 200) }
      save(VStack(spacing: 14) { boards(HStack(spacing: 6) { f("🐘", .party, 10); f("🦛", .sunglasses, 7); f("🦏", .topHat, 12) }); boards(HStack(spacing: 30) { f("🦣", .scarf, 1); f("🐩", .beret, 4) }) }, CommandLine.arguments[1]); return }
    if CommandLine.arguments.count > 2, CommandLine.arguments[2] == "forest" {
      func f(_ e: String, _ o: Outfit?, _ m: Int, _ r: Bool = false) -> some View { BodyFigure(kind: BodyKind(e)!, act: .idle, since: 1, length: 2, t: 1, wear: o.map(BodyWear.init), hat: r ? nil : o, month: m, royal: r).frame(width: 160, height: 200) }
      save(VStack(spacing: 14) { boards(HStack(spacing: 6) { f("🦝", .party, 12); f("🦔", .santa, 12); f("🦡", .scarf, 12) }); boards(HStack(spacing: 30) { f("🦨", .bow, 12); f("🦫", .beret, 12, true) }) }, CommandLine.arguments[1]); return }
    if CommandLine.arguments.count > 2, CommandLine.arguments[2] == "farm" {
      func f(_ e: String, _ o: Outfit?) -> some View { BodyFigure(kind: BodyKind(e)!, act: .idle, since: 1, length: 2, t: 1, wear: o.map(BodyWear.init), hat: o).frame(width: 160, height: 200) }
      save(VStack(spacing: 14) { boards(HStack(spacing: 6) { f("🐴", .beret); f("🐷", .party); f("🦄", .sunglasses) }); boards(HStack(spacing: 30) { f("🐗", .topHat); f("🫎", .scarf) }) }, CommandLine.arguments[1]); return }
    if CommandLine.arguments.count > 2 {
      func b(_ e: String, _ act: BodyAct, _ o: Outfit?, _ crown: Bool = false) -> some View { BodyFigure(kind: BodyKind(e)!, act: act, since: 1, length: 2, t: 1, wear: o.map(BodyWear.init), hat: o, snowy: true, royal: crown).frame(width: 182, height: 227) }
      save(VStack(spacing: 14) { boards(HStack(spacing: 24) { b("🦊", .idle, .beret); b("🐕", .idle, .scarf, true) }); boards(HStack(spacing: 24) { b("🐕", .idle, .sunglasses); b("🦊", .idle, .party) }) }, CommandLine.arguments[1]); return }
    if CommandLine.arguments.count > 1 { save(VStack(spacing: 14) { boards(HStack(spacing: 6) { a("🐹", .idle, .party); a("🐭", .eat, .beret); a("🐵", .idle, .sunglasses) }); boards(HStack(spacing: 30) { a("🐺", .eat, .topHat); a("🐮", .idle, .flower) }) }, CommandLine.arguments[1]); return }
    save(VStack(spacing: 14) { boards(HStack(spacing: 6) { a("🧸", .eat); a("🐼", .idle); a("🐨", .idle) }); boards(HStack(spacing: 24) { a("🐻", .eat); a("🐯", .idle) }) }, "news.png")
  } }
