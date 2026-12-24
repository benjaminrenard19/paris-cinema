import SwiftUI
import AppKit
struct Cell: View { let n: String; let k: FullBody.Kind; var pose = BodyPose.stand; var wear = Wear.none; var w: CGFloat = 170; var scale: CGFloat = 0.76; var old = false
    var body: some View { VStack(spacing: 2) { FullBody(kind: k, pose: pose, wear: wear, bodyScale: scale, oldHead: old).frame(width: w, height: w * 1.25)
        .background(alignment: .top) { if pose.hanging { Capsule().fill(Color(hex: 0xE8B931)).frame(height: w * 0.05).offset(y: w * 0.05) } }
        Text(n).fixedSize().font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.85)) } } }
let bg = LinearGradient(colors: [Color(hex: 0x3A2A5A), Color(hex: 0x1C1230)], startPoint: .top, endPoint: .bottom)
let kinds: [FullBody.Kind] = [.fox, .sloth]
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

func grid(_ rows: [[Cell]]) -> some View { VStack(spacing: 14) { ForEach(0..<rows.count, id: \.self) { r in HStack(spacing: 6) { ForEach(0..<rows[r].count, id: \.self) { i in rows[r][i] } } } }.padding(20).background(bg) }
@main struct M { @MainActor static func save<V: View>(_ v: V, _ n: String) { let r = ImageRenderer(content: v); r.scale = 2
    try! NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: n)) }
  @MainActor static func main() {
    let flower: BodyPose = { var b = BodyPose.holding("🌷", 38, p(-9, -12), hand: p(130, 109), tilt: 8); b.elbows.1 = p(156, 134); return b }()
    save(grid([[Cell(n: "Before", k: .fox, pose: .wave, w: 220, scale: 1), Cell(n: "Smaller body", k: .fox, pose: .wave, w: 220), Cell(n: "Before", k: .sloth, pose: .wave, w: 220, scale: 1, old: true), Cell(n: "Smaller body, new head", k: .sloth, pose: .wave, w: 220)]]), "before.png")
    save(grid(kinds.map { k in [Cell(n: "Hanging", k: k, pose: .hang), Cell(n: "Sitting", k: k, pose: .sit), Cell(n: "Eating", k: k, pose: .eat), Cell(n: "Celebrating", k: k, pose: .jump), Cell(n: "Asleep", k: k, pose: .sleep), Cell(n: "Spring", k: k, pose: flower, wear: .spring), Cell(n: "Oscars", k: k, pose: .holding("🏆", 36, p(4, -20)), wear: .awards)] }), "upright.png")
    save(grid([[Cell(n: "Sitting", k: .fox, pose: .nat(.foxSit)), Cell(n: "Standing", k: .fox, pose: .nat(.foxStand)), Cell(n: "Eating", k: .fox, pose: .nat(.foxEat)), Cell(n: "Leaping (celebration)", k: .fox, pose: .nat(.foxPounce)), Cell(n: "Stretching (morning)", k: .fox, pose: .nat(.foxStretch)), Cell(n: "Asleep", k: .fox, pose: .nat(.foxSleep))],
      [Cell(n: "Hanging", k: .sloth, pose: .nat(.slothHang)), Cell(n: "Waving (tap)", k: .sloth, pose: .nat(.slothWave)), Cell(n: "Eating", k: .sloth, pose: .nat(.slothEat)), Cell(n: "Sitting", k: .sloth, pose: .nat(.slothSit)), Cell(n: "Crawling", k: .sloth, pose: .nat(.slothCrawl)), Cell(n: "Asleep", k: .sloth, pose: .nat(.slothSleep))]]), "animal.png")
    save(grid([[Cell(n: "Winter", k: .fox, pose: .nat(.foxStand), wear: .winter), Cell(n: "Christmas", k: .fox, pose: .nat(.foxSit), wear: .christmas), Cell(n: "Oscars", k: .fox, pose: .nat(.foxSit), wear: .awards), Cell(n: "14 July", k: .fox, pose: .nat(.foxStand), wear: .bastille), Cell(n: "Birthday", k: .fox, pose: .nat(.foxPounce), wear: .birthday)],
      [Cell(n: "Winter", k: .sloth, pose: .nat(.slothHang), wear: .winter), Cell(n: "Christmas", k: .sloth, pose: .nat(.slothSit), wear: .christmas), Cell(n: "Oscars", k: .sloth, pose: .nat(.slothSit), wear: .awards), Cell(n: "14 July", k: .sloth, pose: .nat(.slothHang), wear: .bastille), Cell(n: "Birthday", k: .sloth, pose: .nat(.slothWave), wear: .birthday)]]), "animalclothes.png")
    let e: [UInt32] = [0x2A2050, 0xC86A4A], n: [UInt32] = [0x0E0A26, 0x3A2468]
    save(VStack(spacing: 10) {
      HStack(spacing: 10) { Stage(k: .fox, pose: .hang, hello: "Upright", sky: e); Stage(k: .sloth, pose: .hang, hello: "Upright", sky: e) }
      HStack(spacing: 10) { Stage(k: .fox, pose: .nat(.foxSit), hello: "Real animal", sky: e); Stage(k: .sloth, pose: .nat(.slothHang), hello: "Real animal", sky: e) }
      HStack(spacing: 10) { Stage(k: .fox, pose: .nat(.foxSleep), hello: "Good night", sky: n); Stage(k: .sloth, pose: .nat(.slothSleep), hello: "Good night", sky: n) }
    }.padding(14).background(.white), "stage.png")
  } }
