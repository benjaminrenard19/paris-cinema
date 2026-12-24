import SwiftUI
import AppKit
struct Cell: View { let n: String; let k: FullBody.Kind; var pose = BodyPose.stand; var wear = Wear.none; var w: CGFloat = 170; var scale: CGFloat = 0.76; var old = false; var oldFox = false
    var body: some View { VStack(spacing: 2) { FullBody(kind: k, pose: pose, wear: wear, bodyScale: scale, oldHead: old, oldFox: oldFox).frame(width: w, height: w * 1.25)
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
    let fx: [(String, Natural)] = [("Sitting", .foxSit), ("Standing", .foxStand), ("Eating", .foxEat), ("Leaping", .foxPounce), ("Stretching", .foxStretch), ("Asleep (unchanged)", .foxSleep)]
    save(grid([fx.map { Cell(n: $0.0 == "Asleep (unchanged)" ? $0.0 : $0.0 + ", before", k: .fox, pose: .nat($0.1), oldFox: true) }, fx.map { Cell(n: $0.0 == "Asleep (unchanged)" ? $0.0 : $0.0 + ", new", k: .fox, pose: .nat($0.1)) }]), "fox.png")
    let o: [(String, Wear, Natural, Natural)] = [("Winter", .winter, .foxStand, .slothHang), ("Spring", .spring, .foxSit, .slothHang), ("Summer", .summer, .foxSit, .slothHang), ("Autumn", .autumn, .foxStand, .slothHang), ("Night", .pyjamas, .foxSleep, .slothSleep), ("Birthday", .birthday, .foxPounce, .slothWave), ("Valentine's", .valentine, .foxSit, .slothHang),
      ("Christmas", .christmas, .foxSit, .slothHang), ("New Year", .newYear, .foxSit, .slothWave), ("14 July", .bastille, .foxStand, .slothHang), ("Halloween", .halloween, .foxSit, .slothHang), ("Cannes", .cannes, .foxSit, .slothWave), ("César, Oscars", .awards, .foxSit, .slothHang), ("Fête du Cinéma", .feteCinema, .foxSit, .slothEat)]
    for (i, r) in [0..<7, 7..<14].enumerated() { save(grid([r.map { Cell(n: o[$0].0, k: .fox, pose: .nat(o[$0].2), wear: o[$0].1) }, r.map { Cell(n: o[$0].0, k: .sloth, pose: .nat(o[$0].3), wear: o[$0].1) }]), "clothes\(i + 1).png") }
    let e: [UInt32] = [0x2A2050, 0xC86A4A], n: [UInt32] = [0x0E0A26, 0x3A2468], d: [UInt32] = [0x2C6CA8, 0x8FBEDC]
    save(VStack(spacing: 10) {
      HStack(spacing: 10) { Stage(k: .fox, pose: .nat(.foxSit), hello: "Good evening", sky: e); Stage(k: .sloth, pose: .nat(.slothHang), hello: "Good evening", sky: e) }
      HStack(spacing: 10) { Stage(k: .fox, pose: .nat(.foxEat), wear: .christmas, hello: "Good afternoon", sky: d); Stage(k: .sloth, pose: .nat(.slothEat), wear: .christmas, hello: "Good afternoon", sky: d) }
      HStack(spacing: 10) { Stage(k: .fox, pose: .nat(.foxSleep), hello: "Good night", sky: n); Stage(k: .sloth, pose: .nat(.slothSleep), hello: "Good night", sky: n) }
    }.padding(14).background(.white), "stage.png")
  } }
