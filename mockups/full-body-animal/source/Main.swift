import SwiftUI
import AppKit
struct Cell: View { let n: String; let k: FullBody.Kind; var pose = BodyPose.stand; var wear = Wear.none; var w: CGFloat = 170
    var body: some View { VStack(spacing: 2) { FullBody(kind: k, pose: pose, wear: wear).frame(width: w, height: w * 1.25)
        .background(alignment: .top) { if pose.hanging { Capsule().fill(Color(hex: 0xE8B931)).frame(height: w * 0.05).offset(y: w * 0.05) } }
        Text(n).fixedSize().font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.85)) } } }
let bg = LinearGradient(colors: [Color(hex: 0x3A2A5A), Color(hex: 0x1C1230)], startPoint: .top, endPoint: .bottom)
let kinds: [FullBody.Kind] = [.fox, .sloth]
struct Poses: View { let l: [(String, BodyPose)] = [("Hanging", .hang), ("Sitting", .sit), ("Eating popcorn", .eat), ("Hello! (tap)", .wave), ("Celebrating", .jump), ("Asleep", .sleep)]
    var body: some View { VStack(spacing: 14) { ForEach(0..<2, id: \.self) { r in HStack(spacing: 6) { ForEach(0..<6, id: \.self) { i in Cell(n: l[i].0, k: kinds[r], pose: l[i].1) } } } }.padding(20).background(bg) } }
struct Clothes: View { let r: Range<Int>; let l: [(String, Wear, BodyPose)] = [
    ("Winter: shivers", .winter, .shiver), ("Spring: smells a flower", .spring, { var b = BodyPose.holding("🌷", 38, p(-9, -12), hand: p(130, 109), tilt: 8); b.elbows.1 = p(156, 134); return b }()), ("Summer: ice cream", .summer, .holding("🍦", 36, p(2, -20))), ("Autumn: plays with leaves", .autumn, .holding("🍁", 32, p(4, -22), hand: p(160, 84))), ("Morning: stretches", .pyjamas, .jump), ("Birthday", .birthday, .holding("🎈", 48, p(4, -34), hand: p(158, 90))), ("Valentine's", .valentine, .holding("💌", 34, p(4, -16))),
    ("Christmas", .christmas, .holding("🎁", 38, p(4, -20))), ("New Year", .newYear, .holding("🥂", 36, p(4, -20))), ("14 July", .bastille, .holding("🇫🇷", 36, p(10, -20), hand: p(156, 96))), ("Halloween", .halloween, .holding("🎃", 36, p(4, -18))), ("Cannes", .cannes, .wave), ("César, Oscars", .awards, .holding("🏆", 36, p(4, -20))), ("Fête du Cinéma", .feteCinema, .holding("🎟️", 34, p(6, -16)))]
    var body: some View { VStack(spacing: 14) { ForEach(0..<2, id: \.self) { k in HStack(spacing: 4) { ForEach(r, id: \.self) { i in Cell(n: l[i].0, k: kinds[k], pose: l[i].2, wear: l[i].1, w: 158) } } } }.padding(20).background(bg) } }
/// The stage at its real size (a stand-in for the app's own), to judge how it reads there.
struct Stage: View { let k: FullBody.Kind; let pose: BodyPose; var wear = Wear.none; let hello: String; let sky: [UInt32]
    var body: some View { ZStack { LinearGradient(colors: sky.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)
        Rectangle().fill(LinearGradient(colors: [Color(hex: 0x4A2814), Color(hex: 0x1E0F06)], startPoint: .top, endPoint: .bottom)).frame(height: 24).frame(maxHeight: .infinity, alignment: .bottom)
        HStack { curtain; Spacer(); curtain }
        Rectangle().fill(LinearGradient(colors: [Color(hex: 0xA3182E), Color(hex: 0x6E0A1C)], startPoint: .top, endPoint: .bottom)).frame(height: 24).frame(maxHeight: .infinity, alignment: .top)
        Capsule().fill(LinearGradient(colors: [Color(hex: 0xF6D46B), Color(hex: 0xB8871A)], startPoint: .top, endPoint: .bottom)).frame(width: 218, height: 4).position(x: 165, y: 34)
        VStack(spacing: 2) { Text(hello).font(.system(size: 17, weight: .bold, design: .serif)); Text("SLOTH CINEMA").font(.system(size: 10, weight: .semibold)).tracking(2).foregroundStyle(Color(hex: 0xE8B931)) }.foregroundStyle(.white).position(x: pose.hanging ? 165 : 130, y: 122)
        if pose.hanging { FullBody(kind: k, pose: pose, wear: wear).frame(width: 58, height: 72.5).position(x: 165, y: 34 - 4.6 + 36.25) }
        else { FullBody(kind: k, pose: pose, wear: wear).frame(width: 78, height: 97.5).position(x: 240, y: 160 - 45) }
    }.frame(width: 330, height: 166).clipShape(RoundedRectangle(cornerRadius: 22)) }
    var curtain: some View { Rectangle().fill(LinearGradient(colors: [0x8E1226, 0x5E0817, 0x9A1429, 0x5E0817, 0x8E1226].map { Color(hex: $0) }, startPoint: .leading, endPoint: .trailing)).frame(width: 40) } }
struct Stages: View { let n: [UInt32] = [0x0E0A26, 0x3A2468], d: [UInt32] = [0x5BA4DA, 0xCFE8F4], e: [UInt32] = [0x2A2050, 0xC86A4A]
    var body: some View { VStack(spacing: 10) {
        HStack(spacing: 10) { Stage(k: .fox, pose: .hang, hello: "Good evening", sky: e); Stage(k: .sloth, pose: .hang, hello: "Good evening", sky: e) }
        HStack(spacing: 10) { Stage(k: .fox, pose: .eat, wear: .christmas, hello: "Good afternoon", sky: d); Stage(k: .sloth, pose: .eat, wear: .christmas, hello: "Good afternoon", sky: d) }
        HStack(spacing: 10) { Stage(k: .fox, pose: .hang, wear: .winter, hello: "Good morning", sky: d); Stage(k: .sloth, pose: .hang, wear: .awards, hello: "Good evening", sky: n) }
        HStack(spacing: 10) { Stage(k: .fox, pose: .sleep, wear: .pyjamas, hello: "Good night", sky: n); Stage(k: .sloth, pose: .sleep, wear: .pyjamas, hello: "Good night", sky: n) }
    }.padding(14).background(.white) } }
@main struct M { @MainActor static func save<V: View>(_ v: V, _ n: String) { let r = ImageRenderer(content: v); r.scale = 2
    try! NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: n)) }
    @MainActor static func main() { save(Poses(), "poses.png"); save(Stages(), "stages.png"); save(Clothes(r: 0..<7), "clothes1.png"); save(Clothes(r: 7..<14), "clothes2.png") } }
