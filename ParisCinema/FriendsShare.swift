import SwiftUI
import LinkPresentation

// MARK: - Share previews for Friends: the quiz result picture and the friend link's header

/// What the quiz page hands over when you share your result.
struct QuizResult {
    let friend: Friend
    let score: Int
    let count: Int
    /// The page's verdict line ("You follow their screenings closely 👀"), if it sent one.
    let verdict: String?
    /// Right or wrong, question by question.
    let marks: [Bool]
    let text: String
}

/// The shared picture, story-sized: whose quiz, the score, the verdict, one dot per question.
struct QuizShareCard: View {
    let result: QuizResult
    let name: String
    let period: String?
    let accent: Color
    let deep: Color

    var body: some View {
        ZStack {
            LinearGradient(colors: [accent, deep, .black], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 14) {
                Text("🎯 Cinema quiz")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                Spacer(minLength: 0)
                Text(result.friend.animal)
                    .font(.system(size: 64))
                    .frame(width: 116, height: 116)
                    .background(.white.opacity(0.14), in: Circle())
                    .overlay(Circle().stroke(.white.opacity(0.35), lineWidth: 2))
                Text(period.map { String(localized: "\(name)'s \($0) at the cinema") } ?? String(localized: "\(name)'s quiz"))
                    .font(.system(size: 17, weight: .bold))
                    .opacity(0.9)
                    .multilineTextAlignment(.center)
                Text("\(result.score)/\(result.count)")
                    .font(.system(size: 104, weight: .black, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .shadow(radius: 8)
                if let v = result.verdict, !v.isEmpty {
                    Text(v)
                        .font(.system(size: 18, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 10)
                }
                if !result.marks.isEmpty && result.marks.count <= 20 {
                    HStack(spacing: result.marks.count > 12 ? 5 : 8) {
                        ForEach(Array(result.marks.enumerated()), id: \.offset) { _, ok in
                            Circle()
                                .fill(ok ? Color(red: 0.13, green: 0.63, blue: 0.33) : .white.opacity(0.22))
                                .overlay(Circle().stroke(.white.opacity(0.5), lineWidth: 1))
                                .frame(width: result.marks.count > 12 ? 12 : 16, height: result.marks.count > 12 ? 12 : 16)
                        }
                    }
                    .padding(.top, 4)
                }
                Spacer(minLength: 0)
                Text("Can you beat me?")
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .italic()
                Text("Sloth Cinema · iPhone").font(.system(size: 11, weight: .semibold)).opacity(0.7)
            }
            .foregroundStyle(.white)
            .padding(.vertical, 30).padding(.horizontal, 22)
        }
    }

    /// The card as a picture, at 3× (1080 × 1920).
    @MainActor
    static func image(_ result: QuizResult) -> UIImage? {
        let hub = FriendsHub.shared
        let card = QuizShareCard(result: result, name: hub.displayName(result.friend),
                                 period: hub.cards[result.friend.id]?.period,
                                 accent: Theme.shared.color, deep: Theme.shared.deep)
            .frame(width: 360, height: 640)
            .environment(\.colorScheme, .dark)
        let r = ImageRenderer(content: card)
        r.scale = 3
        return r.uiImage
    }
}

/// A picture for the share sheet, with a real title and thumbnail in its header
/// instead of the plain "text" icon.
final class PreviewedImage: NSObject, UIActivityItemSource {
    let image: UIImage
    let title: String

    init(_ image: UIImage, title: String) {
        self.image = image
        self.title = title
    }

    func activityViewControllerPlaceholderItem(_ vc: UIActivityViewController) -> Any { image }

    func activityViewController(_ vc: UIActivityViewController, itemForActivityType type: UIActivity.ActivityType?) -> Any? { image }

    func activityViewController(_ vc: UIActivityViewController, subjectForActivityType type: UIActivity.ActivityType?) -> String { title }

    func activityViewControllerLinkMetadata(_ vc: UIActivityViewController) -> LPLinkMetadata? {
        let m = LPLinkMetadata()
        m.title = title
        m.originalURL = URL(fileURLWithPath: "Sloth Cinema")
        m.imageProvider = NSItemProvider(object: image)
        m.iconProvider = NSItemProvider(object: image)
        return m
    }
}

/// Your animal in a coloured circle: the picture in the friend link's share header.
struct FriendLinkIcon: View {
    let animal: String

    var body: some View {
        Text(animal)
            .font(.system(size: 120))
            .frame(width: 200, height: 200)
            .background(LinearGradient(colors: [Theme.shared.color, Theme.shared.deep], startPoint: .top, endPoint: .bottom))
    }

    @MainActor
    static func image(_ animal: String) -> Image {
        let r = ImageRenderer(content: FriendLinkIcon(animal: animal))
        r.scale = 2
        return r.uiImage.map { Image(uiImage: $0) } ?? Image(systemName: "person.2.fill")
    }
}
