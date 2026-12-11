import SwiftUI

// MARK: - Handwriting on the story pages: notes, arrows, circles and a signature, as if written by hand on Instagram

/// The hands available. All of them ship with iOS.
enum Hand: String, CaseIterable {
    /// A neat pen note.
    case pen
    /// A felt marker, round and bold.
    case marker
    /// A quick scribble, like a pencil.
    case scribble
    /// Joined-up writing, for the signature.
    case script

    func font(_ size: CGFloat) -> Font {
        switch self {
        case .pen: return .custom("BradleyHandITCTT-Bold", size: size)
        case .marker: return .custom("MarkerFelt-Wide", size: size * 0.92)
        case .scribble: return .custom("Noteworthy-Bold", size: size * 0.9)
        case .script: return .custom("SnellRoundhand-Black", size: size * 1.15)
        }
    }
}

/// A short note in handwriting, a little tilted, with an optional wobbly underline.
struct HandNote: View {
    let text: String
    var hand: Hand = .pen
    var size: CGFloat = 22
    var color: Color = .white
    var angle: Double = -4
    var underline = false

    var body: some View {
        Text(text)
            .font(hand.font(size))
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .fixedSize()
            .padding(.bottom, underline ? size * 0.3 : 0)
            .overlay(alignment: .bottom) {
                if underline {
                    HandLine(seed: text.count).stroke(color, style: StrokeStyle(lineWidth: max(1.6, size * 0.09), lineCap: .round, lineJoin: .round))
                        .frame(height: size * 0.3).padding(.horizontal, -4)
                }
            }
        .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
        .rotationEffect(.degrees(angle))
    }
}

/// A line drawn by hand: a slight wave, slightly rising, ending with a flick.
struct HandLine: Shape {
    var seed = 0
    func path(in r: CGRect) -> Path {
        var p = Path()
        let y = r.midY, j = CGFloat(seed % 5) * 0.4
        p.move(to: CGPoint(x: r.minX, y: y + 2))
        p.addCurve(to: CGPoint(x: r.maxX * 0.94, y: y - 1 + j),
                   control1: CGPoint(x: r.width * 0.3, y: y - 3), control2: CGPoint(x: r.width * 0.6, y: y + 3))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: y - 4), control: CGPoint(x: r.maxX * 0.98, y: y))
        return p
    }
}

/// A hand-drawn arrow from `from` to `to` (points in the view), bending to one side, with an open head.
struct HandArrow: Shape {
    let from: CGPoint
    let to: CGPoint
    var bend: CGFloat = 0.3

    func path(in r: CGRect) -> Path {
        var p = Path()
        let dx = to.x - from.x, dy = to.y - from.y
        let mid = CGPoint(x: (from.x + to.x) / 2 - dy * bend, y: (from.y + to.y) / 2 + dx * bend)
        p.move(to: from)
        p.addQuadCurve(to: to, control: mid)
        // The head, along the end of the curve
        let a = atan2(to.y - mid.y, to.x - mid.x), len: CGFloat = 11
        for s in [-0.5, 0.45] {
            p.move(to: to)
            p.addLine(to: CGPoint(x: to.x - cos(a + s) * len, y: to.y - sin(a + s) * len))
        }
        return p
    }
}

/// A loop drawn around something, overlapping where it closes, like a quick circle with a pen.
struct HandCircle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY), rx = r.width / 2, ry = r.height / 2
        let steps = 60
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2.15 * .pi - 0.5
            let wobble = 1 + 0.05 * sin(t * 3) + 0.04 * Double(i) / Double(steps)
            let pt = CGPoint(x: c.x + CGFloat(cos(t) * wobble) * rx, y: c.y + CGFloat(sin(t) * wobble) * ry * 0.96)
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        return p
    }
}

/// Instagram's text with a background: each line on its own rounded colour block.
struct StoryLabel: View {
    let lines: [String]
    var background: Color = .white
    var foreground: Color = .black
    var size: CGFloat = 17
    var angle: Double = -3

    var body: some View {
        VStack(spacing: -3) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, l in
                Text(l)
                    .font(.system(size: size, weight: .heavy, design: .rounded))
                    .foregroundStyle(foreground)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(background, in: RoundedRectangle(cornerRadius: 7))
                    .fixedSize()
            }
        }
        .rotationEffect(.degrees(angle))
    }
}

/// "— Ben" in joined-up writing, with a little flourish, at the end of a story.
struct HandSignature: View {
    let name: String
    var color: Color = .white
    var size: CGFloat = 30

    var body: some View {
        VStack(alignment: .trailing, spacing: -size * 0.25) {
            Text(name.isEmpty ? StoryAnimal.emoji : "— " + name)
                .font(Hand.script.font(size))
                .foregroundStyle(color)
                .fixedSize()
            HandLine(seed: name.count)
                .stroke(color.opacity(0.85), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                .frame(width: size * 2.4, height: size * 0.3)
        }
        .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
        .rotationEffect(.degrees(-5))
    }
}

/// The inks for the handwriting on a page: marker for the headline notes, pen for the comments and the marks.
/// Pages take turns between gold and white, all gold, all white, and a colour of the month, so a story never looks
/// the same page after page. Every ink stays light enough to read on the dark top of the scenes.
struct StoryInk {
    let headline: Color
    let comment: Color

    static let gold = Color(hex: 0xFFD27A)

    /// The month's own ink: holly red, rose, spring green, sky blue, pumpkin orange…
    static func monthColor(_ month: Int) -> Color {
        Color(hex: [0xFFE29A, 0xFF8FB1, 0xFFD27A, 0xFFB3C8, 0x7FE0D0, 0xB9A2FF,
                    0x8FC1FF, 0xFFC46B, 0xF2C46D, 0xFFA94D, 0xC9DDF2, 0xFF7B7B][max(1, min(12, month)) - 1])
    }

    static func of(month: Int, page: Int) -> StoryInk {
        switch page % 4 {
        case 0: return StoryInk(headline: gold, comment: .white)
        case 1: return StoryInk(headline: .white, comment: .white)
        case 2: return StoryInk(headline: monthColor(month), comment: .white)
        default: return StoryInk(headline: gold, comment: gold)
        }
    }
}
