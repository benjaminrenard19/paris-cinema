import SwiftUI
struct PartyHat: View {
    var body: some View {
        Canvas { ctx, s in
            let w = s.width, h = s.height, top = CGPoint(x: w / 2, y: h * 0.14)
            var cone = Path()
            cone.move(to: top)
            cone.addLine(to: CGPoint(x: w * 0.95, y: h * 0.92))
            cone.addQuadCurve(to: CGPoint(x: w * 0.05, y: h * 0.92), control: CGPoint(x: w / 2, y: h * 1.06))
            cone.closeSubpath()
            ctx.fill(cone, with: .linearGradient(Gradient(colors: [Color(hex: 0xFF6FB1), Color(hex: 0xC2358A)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: w, y: h)))
            ctx.drawLayer { l in
                l.clip(to: cone)
                for y in [0.3, 0.55, 0.8] {
                    var stripe = Path()
                    stripe.move(to: CGPoint(x: 0, y: h * (y + 0.12)))
                    stripe.addLine(to: CGPoint(x: w, y: h * (y - 0.04)))
                    l.stroke(stripe, with: .color(Color(hex: 0xFFD54A)), lineWidth: h * 0.08)
                }
            }
            let r = w * 0.17
            ctx.fill(Path(ellipseIn: CGRect(x: top.x - r, y: top.y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: 0xFFF3B0)))
        }
        .accessibilityHidden(true)
    }
}
struct SantaHat: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            var cone = Path()
            cone.move(to: CGPoint(x: w * 0.08, y: h * 0.78))
            cone.addQuadCurve(to: CGPoint(x: w * 0.9, y: h * 0.22), control: CGPoint(x: w * 0.3, y: -h * 0.1))
            cone.addQuadCurve(to: CGPoint(x: w * 0.92, y: h * 0.78), control: CGPoint(x: w * 0.75, y: h * 0.45))
            cone.closeSubpath()
            ctx.fill(cone, with: .linearGradient(Gradient(colors: [Color(hex: 0xE5323F), Color(hex: 0x9E1520)]),
                                                 startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: w, y: h)))
            ctx.fill(Path(roundedRect: CGRect(x: 0, y: h * 0.7, width: w, height: h * 0.3), cornerRadius: h * 0.15), with: .color(.white))
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.8, y: h * 0.14, width: w * 0.2, height: w * 0.2)), with: .color(.white))
        }
        .accessibilityHidden(true)
    }
}
extension Color { init(hex: UInt32) { self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255) } }
