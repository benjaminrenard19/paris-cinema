import SwiftUI

// MARK: - The first invite pictures, kept as the "Poster" choice

/// The milestone on the poster pictures: one gold line.
private struct ClassicMilestone: View {
    let text: String
    var body: some View {
        Text("🎉 " + text).font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(Color(hex: 0xFFD27A))
            .lineLimit(1).minimumScaleFactor(0.65)
    }
}

/// The original one-film invite picture: the app's colours, the poster, the session.
struct ClassicInviteCard: View {

    let film: Film
    let plan: Plan
    let address: String
    let poster: UIImage?
    let version: String?
    let accent: Color
    let deep: Color
    var milestone: String? = nil

    var body: some View {
        ZStack {
            LinearGradient(colors: [accent, deep, .black], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 8) {
                Text("Would you join me?")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                if let milestone { ClassicMilestone(text: milestone) }
                Group {
                    if let poster {
                        Image(uiImage: poster).resizable().scaledToFill()
                    } else {
                        PosterTile(title: film.title, cat: film.category, width: 160, url: film.poster, year: film.year, orig: film.orig)
                    }
                }
                .frame(width: 160, height: 232)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: .black.opacity(0.4), radius: 10, y: 4)
                .padding(.vertical, 4)
                Text(film.title)
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .lineLimit(2).minimumScaleFactor(0.7)
                Text(D.fmtCap(plan.d, "EEEE d MMMM"))
                    .font(.system(size: 16, weight: .semibold))
                HStack(spacing: 8) {
                    Text(plan.t).font(.system(size: 28, weight: .black, design: .rounded))
                    if let v = VersionPrefs.label(version) {
                        Text(v).font(.system(size: 12, weight: .bold))
                            .padding(.horizontal, 7).padding(.vertical, 3)
                            .background(.white.opacity(0.2), in: Capsule())
                    }
                    if let d = film.durationText { Text(d).font(.system(size: 13, weight: .medium)).opacity(0.8) }
                }
                VStack(spacing: 2) {
                    Text(plan.cn).font(.system(size: 15, weight: .semibold))
                    if !address.isEmpty { Text("📍 " + address).font(.system(size: 12)).opacity(0.85) }
                }
                .multilineTextAlignment(.center)
                Spacer(minLength: 0)
                Text("Sloth Cinema").font(.caption2.weight(.semibold)).opacity(0.7)
            }
            .padding(20)
        }
        .foregroundStyle(.white)
    }
}

/// The original week invite picture: the app's colours, the films in rows or a grid.
struct ClassicWeekInviteCard: View {
    typealias Item = WeekInviteCard.Item

    let items: [Item]
    var extra = 0
    let posters: [String: UIImage]
    let range: String
    let accent: Color
    let deep: Color
    var milestone: String? = nil

    static func height(_ n: Int, extra: Int = 0, milestone: Bool = false) -> CGFloat {
        let more: CGFloat = milestone ? 26 : 0
        switch n {
        case ...1: return 500 + more
        // Padding, title and footer, then each row (a 70-wide poster) and the gaps: no empty band at the bottom
        case 2...3: return 138 + CGFloat(n) * 116 + more
        default: return 110 + CGFloat((n + 1) / 2) * 226 + 30 + (extra > 0 ? 30 : 0) + (milestone ? 40 : 0)   // "+ 2 more" takes a line
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [accent, deep, .black], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cinema this week?")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                    Text(range).font(.system(size: 13, weight: .semibold)).opacity(0.85)
                    if let milestone { ClassicMilestone(text: milestone).padding(.top, 4) }
                }
                if items.count == 1, let item = items.first {
                    single(item)
                } else if items.count <= 3 {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in row(item) }
                } else {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)],
                              alignment: .leading, spacing: 14) {
                        ForEach(Array(items.enumerated()), id: \.offset) { _, item in cell(item) }
                    }
                }
                if extra > 0 {
                    Text("+ \(extra) more").font(.caption.weight(.semibold)).opacity(0.85)
                }
                Spacer(minLength: 0)
                Text("Sloth Cinema").font(.caption2.weight(.semibold)).opacity(0.7)
                    .frame(maxWidth: .infinity)
            }
            .padding(22)
        }
        .foregroundStyle(.white)
    }

    private func poster(_ item: Item, width: CGFloat) -> some View {
        Group {
            if let ui = posters[item.film.id] {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                PosterTile(title: item.film.title, cat: item.film.category, width: width, url: item.film.poster, year: item.film.year, orig: item.film.orig)
            }
        }
        .frame(width: width, height: width * 1.45)
        .clipShape(RoundedRectangle(cornerRadius: width * 0.1, style: .continuous))
    }

    private func when(_ item: Item) -> String { "\(D.fmtCap(item.plan.d, "EEE d")) · \(item.plan.t)" }

    private func single(_ item: Item) -> some View {
        VStack(spacing: 10) {
            poster(item, width: 170).shadow(color: .black.opacity(0.4), radius: 10, y: 4)
            Text(item.film.title).font(.system(size: 22, weight: .bold, design: .serif)).multilineTextAlignment(.center).lineLimit(2)
            Text(when(item)).font(.system(size: 20, weight: .black, design: .rounded))
            VStack(spacing: 2) {
                Text(item.plan.cn).font(.system(size: 14, weight: .semibold))
                if let a = item.address { Text("📍 " + a).font(.system(size: 12)).opacity(0.85) }
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    private func row(_ item: Item) -> some View {
        HStack(spacing: 12) {
            poster(item, width: 70)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.film.title).font(.system(size: 17, weight: .bold, design: .serif)).lineLimit(2).minimumScaleFactor(0.8)
                Text(when(item)).font(.system(size: 15, weight: .black, design: .rounded))
                Text(item.plan.cn).font(.system(size: 12, weight: .semibold)).opacity(0.9).lineLimit(1)
                if let a = item.address { Text("📍 " + a).font(.system(size: 11)).opacity(0.8).lineLimit(1).minimumScaleFactor(0.8) }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private func cell(_ item: Item) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            poster(item, width: 92)
            Text(item.film.title).font(.system(size: 14, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(0.7)
            Text(when(item)).font(.system(size: 13, weight: .black, design: .rounded))
            Text(item.plan.cn).font(.system(size: 11, weight: .semibold)).opacity(0.9).lineLimit(1)
            if let a = item.address { Text("📍 " + a).font(.system(size: 10)).opacity(0.8).lineLimit(2) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
