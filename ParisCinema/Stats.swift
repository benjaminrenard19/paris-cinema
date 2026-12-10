import Foundation
import SwiftUI
import UIKit

// MARK: - Periods and figures

/// A month, a year or all time.
enum StatsPeriod: Hashable, Identifiable {
    case month(Int, Int)    // year, month 1–12
    case year(Int)
    case all

    var id: String {
        switch self {
        case let .month(y, m): return String(format: "%04d-%02d", y, m)
        case let .year(y): return String(y)
        case .all: return "all"
        }
    }

    static var thisMonth: StatsPeriod {
        let c = D.cal.dateComponents([.year, .month], from: Date())
        return .month(c.year ?? 2026, c.month ?? 1)
    }

    /// "yyyy-MM-dd" days of this period start with this.
    var prefix: String {
        switch self {
        case let .month(y, m): return String(format: "%04d-%02d", y, m)
        case let .year(y): return String(y)
        case .all: return ""
        }
    }

    func contains(_ day: String) -> Bool { day.hasPrefix(prefix) }

    /// "November 2026", "2026", "All time".
    var title: String {
        switch self {
        case let .month(y, m): return D.fmtCap(String(format: "%04d-%02d-01", y, m), "LLLL yyyy")
        case let .year(y): return String(y)
        case .all: return String(localized: "All time")
        }
    }

    /// "November", "2026", "all time" — for sentences.
    var name: String {
        switch self {
        case let .month(y, m): return D.fmtCap(String(format: "%04d-%02d-01", y, m), "LLLL")
        case let .year(y): return String(y)
        case .all: return String(localized: "all time")
        }
    }
}

/// One film you watched, with what the app knows about it.
struct WatchedFilm: Identifiable {
    let id: String
    let entry: SeenEntry
    let film: Film?

    var title: String { entry.t ?? film?.title ?? String(localized: "Film") }
    var poster: String? { film?.poster ?? entry.p }
    var duration: Int? { film?.duration }
    var category: Cat { film?.category ?? Cat.from(entry.c) }
    var release: String? { film?.date ?? entry.fd }
    var director: String? { (film?.dir ?? entry.dir)?.components(separatedBy: ",").first?.trimmingCharacters(in: .whitespaces).nilIfEmpty }
    /// Days between release and the day you saw it (0: opening day).
    var daysAfterRelease: Int? { release.flatMap { D.daysBetween($0, entry.d) } }
}

/// How early you saw a film compared with everyone in France (CBO admissions, week by week).
struct EarlyBird {
    let title: String
    let poster: String?
    let week: Int          // 0: its first week
    let weekEntries: Int   // admissions in France the week you went
    let percent: Int       // you were among the first …% of its viewers so far
    let total: Int         // its admissions in France so far
    let weeks: Int         // weeks of figures

    /// "26%", and "74%" for those who saw it after you (kept out of the translated text).
    var pct: String { "\(percent)%" }
    var afterPct: String { "\(100 - percent)%" }

    var text: String {
        let people = weekEntries.formatted(), all = total.formatted()
        return week == 0
            ? String(localized: "You saw \(title) in its first week, one of \(people) people in France. That's the first \(pct) of its \(all) viewers so far 🐦")
            : String(localized: "You saw \(title) before \(afterPct) of the \(all) people in France who've seen it so far 🐦")
    }
}

struct StatsSummary {
    let period: StatsPeriod
    var films: [WatchedFilm] = []
    var minutes = 0
    var averageRating: Double?
    var topRated: WatchedFilm?
    var cinemas: [(name: String, count: Int)] = []
    var categories: [(cat: Cat, count: Int)] = []
    var weekdays: [(day: Int, count: Int)] = []
    var months: [(month: Int, count: Int)] = []
    var planned = 0
    /// A month counts only films released that month: how many others you saw then (older films).
    var olderLeftOut = 0
    var facts: [String] = []
    var early: EarlyBird?
    var buddies: [(name: String, count: Int)] = []
    var actors: [(name: String, count: Int)] = []
    var directors: [(name: String, count: Int)] = []
    var producers: [(name: String, count: Int)] = []
    var genres: [(name: String, count: Int)] = []
    /// The year's release Sloth Cinema users rated best (year recaps, when shared ratings are shown).
    var communityBest: (film: Film, rating: CommunityRating)?

    var count: Int { films.count }
    var hours: Int { Int((Double(minutes) / 60).rounded()) }
}

extension Store {
    func stats(_ period: StatsPeriod) -> StatsSummary {
        var s = StatsSummary(period: period)
        s.films = seen.filter { period.contains($0.value.d) }
            .map { WatchedFilm(id: $0.key, entry: $0.value, film: index[$0.key]) }
            .sorted { $0.entry.d < $1.entry.d }
        // A month's review: only films that were out in cinemas the day you watched them (from a
        // preview up to a month before release, to a month after it); older films are left out
        if case .month = period {
            let all = s.films.count
            s.films = s.films.filter { $0.daysAfterRelease.map { $0 >= -30 && $0 <= 31 } ?? false }
            s.olderLeftOut = all - s.films.count
        }
        s.planned = plans.filter { period.contains($0.value.d) && seen[$0.key] == nil }.count
        s.minutes = s.films.compactMap { $0.duration }.reduce(0, +)
        let rated = s.films.filter { $0.entry.value > 0 }
        if !rated.isEmpty {
            s.averageRating = rated.map { $0.entry.value }.reduce(0, +) / Double(rated.count)
            s.topRated = rated.max { a, b in
                a.entry.value != b.entry.value ? a.entry.value < b.entry.value : (a.film?.average ?? 0) < (b.film?.average ?? 0)
            }
        }
        func ranked<K: Hashable>(_ keys: [K]) -> [(K, Int)] {
            Dictionary(keys.map { ($0, 1) }, uniquingKeysWith: +).sorted { $0.value > $1.value }.map { ($0.key, $0.value) }
        }
        s.cinemas = ranked(s.films.compactMap { $0.entry.cn?.nilIfEmpty }).map { (name: $0.0, count: $0.1) }
        s.categories = ranked(s.films.map { $0.category }).map { (cat: $0.0, count: $0.1) }
        s.weekdays = ranked(s.films.map { D.weekday($0.entry.d) }).map { (day: $0.0, count: $0.1) }
        let monthCounts = Dictionary(s.films.compactMap { Int($0.entry.d.dropFirst(5).prefix(2)) }.map { ($0, 1) }, uniquingKeysWith: +)
        s.months = (1...12).map { (month: $0, count: monthCounts[$0] ?? 0) }
        s.buddies = ranked(s.films.flatMap { $0.entry.w ?? [] }).map { (name: $0.0, count: $0.1) }
        // Who and what you watch most: the main cast (4 first names), directors, producers, genres
        s.actors = ranked(s.films.flatMap { Array(Store.names($0.film?.cast).prefix(4)) }).map { (name: $0.0, count: $0.1) }
        s.directors = ranked(s.films.compactMap { $0.director }).map { (name: $0.0, count: $0.1) }
        s.producers = ranked(s.films.flatMap { Store.names($0.film?.prod) }).map { (name: $0.0, count: $0.1) }
        s.genres = ranked(s.films.flatMap { $0.film?.genres ?? [] }).map { (name: Film.genreLabel($0.0), count: $0.1) }
        if case let .year(y) = period { s.communityBest = communityBest(year: y) }
        s.early = earlyBird(s)
        s.facts = funFacts(s)
        if let e = s.early { s.facts.insert(e.text, at: 0) }
        return s
    }

    /// The film you saw earliest in its run, measured against France's weekly admissions.
    private func earlyBird(_ s: StatsSummary) -> EarlyBird? {
        var best: EarlyBird?
        var bestShare = 2.0
        for w in s.films {
            guard let weeks = boxOffice[w.id], let last = weeks.last, last.total >= 1000 else { continue }
            guard let i = weeks.firstIndex(where: { w.entry.d >= $0.start && w.entry.d <= D.addDays($0.start, 6) }) else { continue }
            let share = Double(weeks[i].total) / Double(last.total)
            if share < bestShare {
                bestShare = share
                best = EarlyBird(title: w.title, poster: w.poster, week: i, weekEntries: weeks[i].entries,
                                 percent: max(1, Int((share * 100).rounded(.up))), total: last.total, weeks: weeks.count)
            }
        }
        return bestShare <= 0.6 ? best : nil
    }

    /// Fun facts from your own outings and AlloCiné's ratings.
    private func funFacts(_ s: StatsSummary) -> [String] {
        var out: [String] = []
        if let first = s.films.first(where: { $0.daysAfterRelease == 0 && $0.film != nil }) {
            out.append(String(localized: "First day out for \(first.title): you saw it on opening day! 🎟️ Most people wait weeks, nicely done 😉"))
        }
        let early = s.films.filter { ($0.daysAfterRelease ?? 99) >= 0 && ($0.daysAfterRelease ?? 99) <= 6 }
        if early.count >= 2 {
            out.append(String(localized: "\(early.count) films seen in their first week in cinemas. You don't hang around 🏃"))
        }
        let gaps: [(WatchedFilm, Double, Double)] = s.films.compactMap { w in
            guard w.entry.value > 0, let p = w.film?.press else { return nil }
            return (w, w.entry.value, p)
        }
        if let rebel = gaps.max(by: { abs($0.1 - $0.2) < abs($1.1 - $1.2) }), abs(rebel.1 - rebel.2) >= 1.5 {
            let critics = String(format: "%.1f", rebel.2)
            out.append(String(localized: "You gave \(rebel.0.title) \(Int(rebel.1))★ when critics gave it \(critics). You know what you like 😎"))
        } else if let twin = gaps.min(by: { abs($0.1 - $0.2) < abs($1.1 - $1.2) }), abs(twin.1 - twin.2) <= 0.3 {
            out.append(String(localized: "You and the critics agreed on \(twin.0.title) 🤝"))
        }
        if let longest = s.films.filter({ $0.duration != nil }).max(by: { ($0.duration ?? 0) < ($1.duration ?? 0) }),
           let d = longest.duration, d >= 140 {
            out.append(String(localized: "Longest sit: \(longest.title), \(d / 60)h\(String(format: "%02d", d % 60)). Popcorn refill needed 🍿"))
        }
        let byDay = Dictionary(grouping: s.films, by: { $0.entry.d })
        if let double = byDay.filter({ $0.value.count >= 2 }).max(by: { $0.value.count < $1.value.count }) {
            out.append(String(localized: "Double feature on \(D.fmt(double.key, "EEEE d MMMM")): \(double.value.count) films in one day 🎬"))
        }
        if let wd = s.weekdays.first, s.count >= 3 {
            out.append(String(localized: "\(D.fmtCap(D.addDays("2026-11-29", wd.day - 1), "EEEE")) is your cinema day 📅"))
        }
        let directors = Dictionary(s.films.compactMap { $0.director }.map { ($0, 1) }, uniquingKeysWith: +)
        if let fan = directors.max(by: { $0.value < $1.value }), fan.value >= 2 {
            out.append(String(localized: "Big fan of \(fan.key): \(fan.value) of their films 🎥"))
        }
        if let b = s.buddies.first, b.count >= 2 {
            out.append(String(localized: "Best cinema buddy: \(b.name), \(b.count) films together 🍿"))
        }
        if s.cinemas.count >= 3 {
            out.append(String(localized: "\(s.cinemas.count) different cinemas. A true Paris explorer 🗺️"))
        }
        if s.hours >= 10 {
            out.append(String(localized: "\(s.hours) hours in front of the big screen 🍿"))
        }
        return out
    }

    /// Periods for the list: this year's months back to January, this year, then each past year
    /// (a finished year shows its year stats only).
    var statsPeriods: (thisYear: [StatsPeriod], pastYears: [StatsPeriod]) {
        let c = D.cal.dateComponents([.year, .month], from: Date())
        let y = c.year ?? 2026, m = c.month ?? 1
        let months = (1...m).reversed().map { StatsPeriod.month(y, $0) }
        let years = Set(seen.values.compactMap { Int($0.d.prefix(4)) }).filter { $0 < y }.sorted(by: >)
        return (months + [StatsPeriod.year(y)], years.map { StatsPeriod.year($0) } + [StatsPeriod.all])
    }
}

// MARK: - Story (Instagram story format, 9:16)

enum StoryPage: Hashable {
    case intro, numbers, topFilm, earlyBird, buddy, cinemas, genres, fact(Int), months, guess, community, recap
}

/// One 9:16 card of the story. Posters are passed as images so the card can be saved as a picture.
struct StoryCard: View {
    let page: StoryPage
    let stats: StatsSummary
    let name: String
    let posters: [String: UIImage]
    let accent: Color
    let deep: Color

    var body: some View {
        ZStack {
            StoryBackground(page: page, accent: accent, deep: deep, poster: backdrop)
            content
                .padding(.horizontal, 26)
                .padding(.vertical, 40)
            VStack {
                Spacer()
                Text("🦥 Sloth Cinema").font(.system(size: 13, weight: .semibold, design: .rounded)).opacity(0.75)
                    .padding(.bottom, 16)
            }
        }
        .foregroundStyle(.white)
        .aspectRatio(9.0 / 16.0, contentMode: .fit)
    }

    /// Poster shown blurred behind the favourite-film and community pages.
    private var backdrop: UIImage? {
        switch page {
        case .topFilm: return stats.topRated?.poster.flatMap { posters[$0] }
        case .community: return stats.communityBest?.film.poster.flatMap { posters[$0] }
        case .recap: return stats.films.last?.poster.flatMap { posters[$0] }
        default: return nil
        }
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        case .intro:
            VStack(spacing: 18) {
                Spacer()
                Text("🦥🎭").font(.system(size: 80))
                Text(name.isEmpty ? stats.period.title : String(localized: "\(name)'s \(stats.period.name)"))
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                Text(stats.period.prefix.isEmpty ? String(localized: "at the cinema, since the start") : String(localized: "at the cinema"))
                    .font(.system(size: 22, weight: .medium, design: .serif)).opacity(0.9)
                Spacer()
                Text(stats.period.title).font(.headline).opacity(0.8)
                Spacer()
            }
        case .numbers:
            VStack(spacing: 22) {
                Spacer()
                big("\(stats.count)", stats.count == 1 ? String(localized: "film watched") : String(localized: "films watched"))
                if stats.hours > 0 { big("\(stats.hours)", String(localized: "hours in the dark")) }
                if let a = stats.averageRating { big(String(format: "%.1f★", a), String(localized: "your average rating")) }
                if stats.planned > 0 { big("+\(stats.planned)", String(localized: "planned, still to see")) }
                Spacer()
            }
        case .topFilm:
            VStack(spacing: 16) {
                Text("Your favourite").font(.system(size: 26, weight: .heavy, design: .rounded))
                if let top = stats.topRated {
                    poster(top, width: 190)
                    Text(top.title).font(.system(size: 24, weight: .bold, design: .serif)).multilineTextAlignment(.center)
                    RatingStars(value: top.entry.value, size: 30)
                } else {
                    Text("Rate the films you watch to find out 😉").multilineTextAlignment(.center)
                }
            }
        case .cinemas:
            VStack(spacing: 18) {
                Spacer()
                Text("🍿").font(.system(size: 70))
                if let top = stats.cinemas.first {
                    Text("Your cinema").font(.system(size: 22, weight: .medium, design: .serif)).opacity(0.9)
                    Text(top.name).font(.system(size: 30, weight: .heavy, design: .rounded)).multilineTextAlignment(.center)
                    Text(top.count == 1 ? String(localized: "1 visit") : String(localized: "\(top.count) visits")).font(.title3)
                    if stats.cinemas.count > 1 {
                        Text(String(localized: "\(stats.cinemas.count) cinemas in all")).font(.headline).opacity(0.8)
                    }
                } else {
                    Text("Plan your films in the app and it will remember where you went.")
                        .font(.title3).multilineTextAlignment(.center)
                }
                Spacer()
            }
        case .genres:
            VStack(alignment: .leading, spacing: 14) {
                Text("What you watched").font(.system(size: 26, weight: .heavy, design: .rounded))
                let top = Array(stats.categories.prefix(5))
                let most = max(1, top.first?.count ?? 1)
                ForEach(top.indices, id: \.self) { i in
                    let item = top[i]
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(item.cat.label) · \(item.count)").font(.headline)
                        GeometryReader { g in
                            Capsule().fill(.white.opacity(0.9))
                                .frame(width: max(18, g.size.width * CGFloat(item.count) / CGFloat(most)))
                        }
                        .frame(height: 12)
                    }
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .earlyBird:
            VStack(alignment: .leading, spacing: 18) {
                Spacer()
                Text("Early bird").font(.system(size: 16, weight: .bold)).textCase(.uppercase).tracking(3)
                    .foregroundStyle(Color(hex: 0xFFD27A))
                if let e = stats.early {
                    Text(e.week == 0 ? String(localized: "You saw \(e.title) in its first week") : String(localized: "You saw \(e.title) early"))
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.weekEntries.formatted()).font(.system(size: 52, weight: .black, design: .rounded))
                            .foregroundStyle(Color(hex: 0xFFD27A)).minimumScaleFactor(0.5)
                        Text(e.week == 0 ? String(localized: "people in France saw it that week. You were one of them.")
                                         : String(localized: "people in France saw it the week you did."))
                            .font(.system(size: 17, weight: .medium)).opacity(0.9)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "first \(e.pct)")).font(.system(size: 52, weight: .black, design: .rounded))
                            .foregroundStyle(Color(hex: 0xFFD27A)).minimumScaleFactor(0.5)
                        Text(String(localized: "of the \(e.total.formatted()) people who've seen it in France so far"))
                            .font(.system(size: 17, weight: .medium)).opacity(0.9)
                    }
                    Text("Admissions: CBO Box-Office, via AlloCiné").font(.caption).opacity(0.7)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .buddy:
            VStack(spacing: 18) {
                Spacer()
                Text("Best cinema buddy").font(.system(size: 18, weight: .semibold)).textCase(.uppercase).tracking(3).opacity(0.85)
                if let b = stats.buddies.first {
                    Text(b.name).font(.system(size: 54, weight: .black, design: .rounded)).minimumScaleFactor(0.5)
                    Text(b.count == 1 ? String(localized: "1 film together") : String(localized: "\(b.count) films together"))
                        .font(.system(size: 22, weight: .medium))
                    if stats.buddies.count > 1 {
                        Text(stats.buddies.dropFirst().prefix(3).map { "\($0.name) · \($0.count)" }.joined(separator: "   "))
                            .font(.subheadline).opacity(0.8)
                    }
                }
                Spacer()
            }
        case .community:
            VStack(spacing: 14) {
                Spacer()
                Text("The app's favourite").font(.system(size: 18, weight: .semibold)).textCase(.uppercase).tracking(3).opacity(0.85)
                if let b = stats.communityBest {
                    Group {
                        if let u = b.film.poster, let img = posters[u] {
                            Image(uiImage: img).resizable().scaledToFill()
                        } else {
                            PosterTile(title: b.film.title, cat: b.film.category, width: 150, url: b.film.poster, year: b.film.year, orig: b.film.orig)
                        }
                    }
                    .frame(width: 150, height: 218)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(radius: 10)
                    Text(b.film.title).font(.system(size: 26, weight: .bold, design: .serif)).multilineTextAlignment(.center).lineLimit(3)
                    Text(String(format: "%.1f★", b.rating.average)).font(.system(size: 40, weight: .black, design: .rounded))
                    Text(b.rating.count == 1 ? String(localized: "from 1 Sloth Cinema user") : String(localized: "from \(b.rating.count) Sloth Cinema users"))
                        .font(.system(size: 17, weight: .medium)).opacity(0.9)
                    if let mine = stats.films.first(where: { $0.id == b.film.id }) {
                        Text(mine.entry.value > 0 ? String(localized: "You gave it \(String(format: "%g", mine.entry.value))★") : String(localized: "You saw it too"))
                            .font(.subheadline.weight(.semibold)).opacity(0.85)
                    } else {
                        Text("Not seen yet: one for your list?").font(.subheadline.weight(.semibold)).opacity(0.85)
                    }
                }
                Spacer()
            }
        case .fact(let i):
            VStack(spacing: 20) {
                Spacer()
                Text("Fun fact").font(.system(size: 18, weight: .semibold)).textCase(.uppercase).tracking(3).opacity(0.85)
                Text(stats.facts.indices.contains(i) ? stats.facts[i] : "")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                Spacer()
            }
        case .months:
            VStack(alignment: .leading, spacing: 10) {
                Text("Month by month").font(.system(size: 26, weight: .heavy, design: .rounded))
                let most = max(1, stats.months.map { $0.count }.max() ?? 1)
                HStack(alignment: .bottom, spacing: 5) {
                    ForEach(stats.months.indices, id: \.self) { i in
                        let m = stats.months[i]
                        VStack(spacing: 4) {
                            if m.count > 0 { Text("\(m.count)").font(.system(size: 10, weight: .bold)) }
                            RoundedRectangle(cornerRadius: 3).fill(.white.opacity(m.count > 0 ? 0.9 : 0.25))
                                .frame(height: max(4, 220 * CGFloat(m.count) / CGFloat(most)))
                            Text(D.fmt(String(format: "2026-%02d-01", m.month), "LLLLL")).font(.system(size: 11, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 260, alignment: .bottom)
                Spacer()
            }
        case .guess:
            GuessStoryPage(period: stats.period)
        case .recap:
            VStack(spacing: 14) {
                Text(name.isEmpty ? stats.period.title : String(localized: "\(name)'s \(stats.period.name)"))
                    .font(.system(size: 26, weight: .heavy, design: .rounded)).multilineTextAlignment(.center)
                let shown = Array(stats.films.suffix(6).reversed())
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(shown) { w in poster(w, width: 88) }
                }
                HStack(spacing: 18) {
                    small("\(stats.count)", String(localized: "films"))
                    small("\(stats.hours)", String(localized: "hours"))
                    if let a = stats.averageRating { small(String(format: "%.1f★", a), String(localized: "average")) }
                }
                if let c = stats.cinemas.first { Text("📍 \(c.name)").font(.subheadline.weight(.semibold)) }
                Spacer()
            }
        }
    }

    private func big(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 64, weight: .black, design: .rounded)).minimumScaleFactor(0.5)
            Text(label).font(.system(size: 18, weight: .medium)).opacity(0.9)
        }
    }

    private func small(_ value: String, _ label: String) -> some View {
        VStack(spacing: 0) {
            Text(value).font(.system(size: 26, weight: .black, design: .rounded))
            Text(label).font(.caption).opacity(0.85)
        }
    }

    @ViewBuilder
    private func poster(_ w: WatchedFilm, width: CGFloat) -> some View {
        if let url = w.poster, let img = posters[url] {
            Image(uiImage: img).resizable().scaledToFill()
                .frame(width: width, height: width * 1.45)
                .clipShape(RoundedRectangle(cornerRadius: width * 0.08, style: .continuous))
                .shadow(radius: 8)
        } else {
            PosterTile(title: w.title, cat: w.category, width: width, url: w.poster, year: w.release.map { String($0.prefix(4)) }, orig: w.film?.orig ?? w.entry.orig)
        }
    }
}

/// The story for a period: swipe through the cards, share one or all as pictures (1080 × 1920).
struct StoryView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("userName") private var userName = ""
    @State var period: StatsPeriod
    @State private var page = 0
    @State private var posters: [String: UIImage] = [:]
    @State private var images: [Image] = []
    @State private var choosing = false
    @State private var quizURL: URL?
    @State private var quizCount = 0
    @State private var showQuiz = false
    @State private var quizClosed = false

    private var stats: StatsSummary { store.stats(period) }

    private var pages: [StoryPage] {
        let s = stats
        var out: [StoryPage] = [.intro, .numbers]
        if s.count > 0 {
            out.append(.topFilm)
            if s.early != nil { out.append(.earlyBird) }
            if (s.buddies.first?.count ?? 0) >= 2 { out.append(.buddy) }
            out.append(.cinemas)
            if s.categories.count > 1 { out.append(.genres) }
            if case .month = period {} else if s.count > 2 { out.append(.months) }
            for i in s.facts.indices.filter({ s.facts[$0] != s.early?.text && !s.facts[$0].contains("🍿") }).prefix(3) { out.append(.fact(i)) }
            if s.communityBest != nil { out.append(.community) }
            out.append(.recap)
        }
        if Guess.shared.summary(month: period.prefix.isEmpty ? nil : period.prefix).played > 0 {
            out.insert(.guess, at: out.last == .recap ? out.count - 1 : out.count)
        }
        return out
    }

    var body: some View {
        let s = stats
        NavigationStack {
            VStack(spacing: 12) {
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { i in
                        card(pages[i], s)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .padding(.horizontal, 22)
                            .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                if s.count == 0 {
                    Text(s.planned > 0 ? String(localized: "Nothing watched yet, \(s.planned) planned. See you at the cinema!")
                                       : String(localized: "Nothing watched in this period yet."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if !images.isEmpty {
                    ShareLink(items: images, preview: { img in SharePreview(Text(period.title), image: img) }) {
                        Label("Share all as story pictures", systemImage: "square.and.arrow.up.on.square")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.theme, in: Capsule())
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 22)
                }
            }
            .padding(.bottom, 8)
            .background(Color.black.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Close")
                }
                ToolbarItem(placement: .principal) {
                    Button { choosing = true } label: {
                        HStack(spacing: 4) {
                            Text(period.title).font(.headline)
                            Image(systemName: "chevron.down").font(.caption.weight(.bold))
                        }
                    }
                    .accessibilityLabel("Choose another month or year")
                }
                ToolbarItem(placement: .confirmationAction) {
                    if images.indices.contains(page) {
                        ShareLink(item: images[page], preview: SharePreview(Text(period.title), image: images[page])) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .accessibilityLabel("Share this card")
                    }
                }
            }
            .toolbarBackground(.black, for: .navigationBar)
            // The last card ends with the quiz for friends
            .overlay(alignment: .bottom) {
                if showQuiz, let url = quizURL {
                    QuizOffer(url: url, period: period.name, questions: quizCount) {
                        withAnimation(.spring) { showQuiz = false; quizClosed = true }
                    }
                    .padding(.bottom, 6)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .onChange(of: page) { _, p in
                guard p == pages.count - 1, pages.last == .recap, quizURL != nil, !quizClosed else { return }
                Task {
                    try? await Task.sleep(for: .seconds(1.2))
                    if page == pages.count - 1 { withAnimation(.spring) { showQuiz = true } }
                }
            }
            .sheet(isPresented: $choosing) {
                PeriodListView(selected: $period).environment(store)
            }
            .task(id: period.id) { await prepare() }
        }
        .environment(\.colorScheme, .dark)
    }

    private func card(_ p: StoryPage, _ s: StatsSummary) -> StoryCard {
        StoryCard(page: p, stats: s, name: userName, posters: posters, accent: Theme.shared.color, deep: Theme.shared.deep)
    }

    /// Loads the posters, then draws each card as a 1080 × 1920 picture for sharing.
    @MainActor
    private func prepare() async {
        page = 0
        images = []
        showQuiz = false
        quizClosed = false
        let s = stats
        quizCount = store.quizQuestions(s).count
        quizURL = store.quizLink(s, name: userName)
        // With the shared database: a short link (quiz.html?k=abc1234) instead of the whole quiz in the link
        if FirebaseConfig.isSet, let code = quizURL?.fragment,
           let key = await Community.shared.shortQuiz(code) {
            quizURL = URL(string: Store.quizWeb + "?k=" + key)
        }
        let urls = Set(s.films.compactMap { $0.poster } + [s.communityBest?.film.poster].compactMap { $0 }).subtracting(posters.keys)
        for u in urls {
            // The poster cache keeps files on disk, so the story still has its posters offline
            if let img = await PosterCache.shared.image(u) { posters[u] = img }
        }
        var out: [Image] = []
        for p in pages {
            let renderer = ImageRenderer(content: card(p, s).frame(width: 360, height: 640).environment(\.colorScheme, .dark))
            renderer.scale = 3
            if let ui = renderer.uiImage { out.append(Image(uiImage: ui)) }
        }
        images = out
    }
}

/// This year's months back to January and the whole year; earlier years show their year stats only.
struct PeriodListView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Binding var selected: StatsPeriod

    var body: some View {
        NavigationStack {
            List {
                let periods = store.statsPeriods
                Section("This year") {
                    ForEach(periods.thisYear) { p in row(p) }
                }
                Section("Earlier") {
                    ForEach(periods.pastYears) { p in row(p) }
                }
            }
            .navigationTitle("My stats")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    private func row(_ p: StatsPeriod) -> some View {
        let n = store.stats(p).count
        return Button {
            selected = p
            dismiss()
        } label: {
            HStack {
                Text(p.title).foregroundStyle(.primary)
                Spacer()
                Text(n == 1 ? String(localized: "1 film") : String(localized: "\(n) films")).foregroundStyle(.secondary)
                if p == selected { Image(systemName: "checkmark").foregroundStyle(Color.theme) }
            }
        }
    }
}

// MARK: - Stats as a list (Settings › My profile)

struct StatsList: View {
    let stats: StatsSummary

    /// The top 3 of a ranking, one row each with "2 films" after; people open their films.
    @ViewBuilder
    private func top(_ title: String, _ list: [(name: String, count: Int)], role: PersonRole?) -> some View {
        let best = Array(list.prefix(3))
        ForEach(Array(best.enumerated()), id: \.offset) { i, e in
            let line = HStack {
                VStack(alignment: .leading, spacing: 2) {
                    if i == 0 { Text(title).font(.caption).foregroundStyle(.secondary) }
                    Text("\(i + 1). \(e.name)")
                }
                Spacer()
                Text(e.count == 1 ? String(localized: "1 film") : String(localized: "\(e.count) films"))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            if let role {
                NavigationLink { PersonView(name: e.name, role: role) } label: { line }
            } else {
                line
            }
        }
    }

    var body: some View {
        Group {
            Section {
                LabeledContent("Films watched", value: "\(stats.count)")
                LabeledContent("Hours at the cinema", value: "\(stats.hours)")
                if let a = stats.averageRating { LabeledContent("Average rating", value: String(format: "%.1f ★", a)) }
                if stats.planned > 0 { LabeledContent("Planned, still to see", value: "\(stats.planned)") }
                if let t = stats.topRated { LabeledContent("Favourite", value: t.title) }
                if let c = stats.cinemas.first { LabeledContent("Your cinema", value: c.name) }
                if let b = stats.buddies.first { LabeledContent("Best cinema buddy", value: "\(b.name) · \(b.count)") }
                if let g = stats.categories.first { LabeledContent("Favourite genre", value: g.cat.label) }
                if let w = stats.weekdays.first, stats.count >= 3 {
                    LabeledContent("Your cinema day", value: D.fmtCap(D.addDays("2026-11-29", w.day - 1), "EEEE"))
                }
            } header: {
                Text(stats.period.title)
            } footer: {
                if case .month = stats.period {
                    Text(stats.olderLeftOut == 0 ? String(localized: "Films you saw while they were out in cinemas (up to a month after release).")
                         : stats.olderLeftOut == 1 ? String(localized: "Films you saw while they were out in cinemas (up to a month after release): 1 older film isn't counted.")
                         : String(localized: "Films you saw while they were out in cinemas (up to a month after release): \(stats.olderLeftOut) older films aren't counted."))
                }
            }
            if stats.count >= 2 {
                Section {
                    top(String(localized: "Actors"), stats.actors, role: .actor)
                    top(String(localized: "Directors"), stats.directors, role: .director)
                    top(String(localized: "Producers"), stats.producers, role: nil)
                    top(String(localized: "Genres"), stats.genres, role: nil)
                } header: {
                    Text("Who and what you watch most")
                } footer: {
                    Text("Films seen in this period. Tap a name for their best-known films.")
                }
            }
            if !stats.facts.isEmpty {
                Section("Fun facts") {
                    ForEach(stats.facts, id: \.self) { Text($0) }
                }
            }
        }
    }
}

// MARK: - Story backgrounds

/// A different look for each story page. Plain shapes and gradients only, so the card still renders as a shared picture.
struct StoryBackground: View {
    let page: StoryPage
    let accent: Color
    let deep: Color
    let poster: UIImage?

    var body: some View {
        GeometryReader { g in
            let s = g.size
            ZStack {
                switch page {
                case .intro:
                    LinearGradient(colors: [accent, deep, .black], startPoint: .top, endPoint: .bottom)
                    RadialGradient(colors: [.white.opacity(0.35), .clear], center: .init(x: 0.5, y: 0.0), startRadius: 0, endRadius: s.height * 0.6)
                    VStack { FilmStrip(horizontal: true); Spacer(); FilmStrip(horizontal: true) }
                case .numbers:
                    LinearGradient(colors: [Color(hex: 0x1C2E66), Color(hex: 0x0A1030), Color(hex: 0x03040C)], startPoint: .top, endPoint: .bottom)
                    StoryStars(size: s)
                    Text("#").font(.system(size: s.width * 1.1, weight: .black, design: .rounded))
                        .foregroundStyle(.white.opacity(0.05)).rotationEffect(.degrees(-12)).offset(x: s.width * 0.25, y: s.height * 0.12)
                case .topFilm:
                    PosterBackdrop(poster: poster, tint: Color(hex: 0x2A1600))
                    RadialGradient(colors: [Color(hex: 0xFFD27A).opacity(0.45), .clear], center: .init(x: 0.5, y: 0.08), startRadius: 0, endRadius: s.width * 0.9)
                case .earlyBird:
                    LinearGradient(colors: [Color(hex: 0x2A0E3D), Color(hex: 0xB8336A), Color(hex: 0xFF8A3D)], startPoint: .top, endPoint: .bottom)
                    ZStack {
                        ForEach(0..<12, id: \.self) { i in
                            Capsule().fill(.white.opacity(0.10)).frame(width: 6, height: s.height * 0.5)
                                .offset(y: -s.height * 0.25).rotationEffect(.degrees(Double(i) * 15 - 82.5))
                        }
                        Circle().fill(LinearGradient(colors: [Color(hex: 0xFFE3A3), Color(hex: 0xFFB347)], startPoint: .top, endPoint: .bottom))
                            .frame(width: s.width * 0.7)
                    }
                    .position(x: s.width * 0.5, y: s.height * 1.02)
                case .buddy:
                    LinearGradient(colors: [Color(hex: 0x5B1E9E), Color(hex: 0x1B0B33)], startPoint: .top, endPoint: .bottom)
                    Circle().fill(Color(hex: 0xFF5FA2).opacity(0.45)).frame(width: s.width * 0.9).position(x: s.width * 0.3, y: s.height * 0.2)
                    Circle().fill(Color(hex: 0x4FA3FF).opacity(0.40)).frame(width: s.width * 0.9).position(x: s.width * 0.72, y: s.height * 0.27)
                    LinearGradient(colors: [.clear, .black.opacity(0.5)], startPoint: .center, endPoint: .bottom)
                case .cinemas:
                    LinearGradient(colors: [Color(hex: 0x4A0C12), Color(hex: 0x1A0306), .black], startPoint: .top, endPoint: .bottom)
                    RadialGradient(colors: [Color(hex: 0xFFC95C).opacity(0.25), .clear], center: .center, startRadius: 0, endRadius: s.width * 0.7)
                    Bulbs(size: s)
                case .genres:
                    LinearGradient(colors: [Color(hex: 0x14807A), Color(hex: 0x063A37), Color(hex: 0x021413)], startPoint: .topLeading, endPoint: .bottom)
                    Stripes().stroke(.white.opacity(0.06), lineWidth: 14)
                case .fact:
                    LinearGradient(colors: [Color(hex: 0x4B2BB0), Color(hex: 0x1D0F4A), Color(hex: 0x0A0520)], startPoint: .top, endPoint: .bottom)
                    Text("?").font(.system(size: s.width * 1.2, weight: .black, design: .rounded))
                        .foregroundStyle(.white.opacity(0.07)).rotationEffect(.degrees(14)).offset(x: s.width * 0.28, y: -s.height * 0.18)
                    Text("“").font(.system(size: s.width * 0.9, weight: .black, design: .serif))
                        .foregroundStyle(.white.opacity(0.06)).offset(x: -s.width * 0.25, y: s.height * 0.3)
                case .months:
                    LinearGradient(colors: [Color(hex: 0x1D4FA0), Color(hex: 0x0A1F45), Color(hex: 0x040A18)], startPoint: .top, endPoint: .bottom)
                    CalendarGrid(columns: 7, rows: 10).stroke(.white.opacity(0.06), lineWidth: 1)
                case .guess:
                    LinearGradient(colors: [Color(hex: 0x3A2A08), Color(hex: 0x16110A), .black], startPoint: .top, endPoint: .bottom)
                    GuessTiles(size: s)
                case .community:
                    LinearGradient(colors: [Color(hex: 0x2E8A4E), Color(hex: 0x0E3A1E), Color(hex: 0x041209)], startPoint: .top, endPoint: .bottom)
                    PosterBackdrop(poster: poster, tint: Color(hex: 0x0E3A1E)).opacity(poster == nil ? 0 : 0.6)
                    SlothPattern(size: s)
                case .recap:
                    PosterBackdrop(poster: poster, tint: .black)
                    LinearGradient(colors: [accent.opacity(0.55), .clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom)
                    HStack { FilmStrip(horizontal: false); Spacer(); FilmStrip(horizontal: false) }
                }
            }
            .frame(width: s.width, height: s.height)
            .clipped()
        }
    }
}

/// A poster blown up and blurred, darkened enough for white text.
private struct PosterBackdrop: View {
    let poster: UIImage?
    let tint: Color
    var body: some View {
        GeometryReader { g in
            ZStack {
                tint
                if let poster {
                    Image(uiImage: poster).resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height).clipped()
                        .blur(radius: 28).scaleEffect(1.2).opacity(0.85)
                }
                LinearGradient(colors: [.black.opacity(0.35), .black.opacity(0.55), .black.opacity(0.9)], startPoint: .top, endPoint: .bottom)
            }
        }
    }
}

/// A strip of 35 mm film along one edge.
private struct FilmStrip: View {
    let horizontal: Bool
    var body: some View {
        let holes = ForEach(0..<14, id: \.self) { _ in
            RoundedRectangle(cornerRadius: 2).fill(.white.opacity(0.75)).frame(width: horizontal ? 9 : 7, height: horizontal ? 7 : 9)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        ZStack {
            Color.black.opacity(0.85)
            if horizontal { HStack(spacing: 0) { holes } } else { VStack(spacing: 0) { holes } }
        }
        .frame(width: horizontal ? nil : 16, height: horizontal ? 16 : nil)
    }
}

/// Small stars at fixed places, so the shared picture matches the screen.
private struct StoryStars: View {
    let size: CGSize
    var body: some View {
        Canvas { ctx, s in
            var seed: UInt64 = 7
            for _ in 0..<70 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = CGFloat(seed >> 40 & 0xFFFF) / 65535 * s.width
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let y = CGFloat(seed >> 40 & 0xFFFF) / 65535 * s.height
                let r = CGFloat(seed >> 20 & 0x3) * 0.5 + 0.7
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.white.opacity(Double(r) / 3)))
            }
        }
    }
}

/// Marquee light bulbs around the card.
private struct Bulbs: View {
    let size: CGSize
    var body: some View {
        Canvas { ctx, s in
            let inset: CGFloat = 9, step: CGFloat = 24, r: CGFloat = 2.5
            func bulb(_ x: CGFloat, _ y: CGFloat) {
                ctx.fill(Path(ellipseIn: CGRect(x: x - r * 2, y: y - r * 2, width: r * 4, height: r * 4)), with: .color(Color(hex: 0xFFC95C).opacity(0.18)))
                ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: 0xFFE7A8)))
            }
            var x = inset
            while x <= s.width - inset { bulb(x, inset); bulb(x, s.height - inset); x += step }
            var y = inset + step
            while y < s.height - inset { bulb(inset, y); bulb(s.width - inset, y); y += step }
        }
    }
}

private struct Stripes: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        var x = -r.height
        while x < r.width {
            p.move(to: CGPoint(x: x, y: r.height)); p.addLine(to: CGPoint(x: x + r.height, y: 0)); x += 46
        }
        return p
    }
}

private struct CalendarGrid: Shape {
    let columns: Int, rows: Int
    func path(in r: CGRect) -> Path {
        var p = Path()
        for i in 1..<columns { let x = r.width * CGFloat(i) / CGFloat(columns); p.move(to: .init(x: x, y: 0)); p.addLine(to: .init(x: x, y: r.height)) }
        for j in 1..<rows { let y = r.height * CGFloat(j) / CGFloat(rows); p.move(to: .init(x: 0, y: y)); p.addLine(to: .init(x: r.width, y: y)) }
        return p
    }
}

/// Faint sloths scattered over the community page.
private struct SlothPattern: View {
    let size: CGSize
    var body: some View {
        let cols = 4, rows = 7
        ForEach(0..<(cols * rows), id: \.self) { i in
            let c = i % cols, row = i / cols
            Text("🦥").font(.system(size: 26)).opacity(0.10)
                .rotationEffect(.degrees(row % 2 == 0 ? -15 : 15))
                .position(x: size.width * (CGFloat(c) + (row % 2 == 0 ? 0.25 : 0.75)) / CGFloat(cols),
                          y: size.height * (CGFloat(row) + 0.5) / CGFloat(rows))
        }
    }
}


// MARK: - Film of the day in the story

/// Your film-of-the-day games for the period: played, found, tries, streak, rank and badges.
struct GuessStoryPage: View {
    let period: StatsPeriod

    var body: some View {
        let g = Guess.shared
        let s = g.summary(month: period.prefix.isEmpty ? nil : period.prefix)
        let badges = g.badges.filter(\.earned)
        VStack(spacing: 18) {
            Spacer()
            Text("Film of the day").font(.system(size: 18, weight: .semibold)).textCase(.uppercase).tracking(3)
                .foregroundStyle(Color(hex: 0xFFD27A))
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(s.won)").font(.system(size: 72, weight: .black, design: .rounded))
                Text("/ \(s.played)").font(.system(size: 30, weight: .bold, design: .rounded)).opacity(0.7)
            }
            Text(s.won == 1 ? String(localized: "film found") : String(localized: "films found"))
                .font(.system(size: 20, weight: .medium)).opacity(0.9).padding(.top, -14)
            HStack(spacing: 22) {
                if let a = s.averageTries {
                    stat(a.formatted(.number.precision(.fractionLength(1))), String(localized: "tries on average"))
                }
                if let b = s.best { stat("\(b)", String(localized: "best")) }
                if g.bestStreak > 1 { stat("🔥\(g.bestStreak)", String(localized: "best streak")) }
            }
            if !s.distribution.isEmpty {
                let most = max(1, s.distribution.values.max() ?? 1)
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(1...7, id: \.self) { t in
                        let n = s.distribution[t] ?? 0
                        VStack(spacing: 3) {
                            if n > 0 { Text("\(n)").font(.system(size: 10, weight: .bold)) }
                            RoundedRectangle(cornerRadius: 3)
                                .fill(t <= 3 ? Color(hex: 0x6BCB77) : Color(hex: 0xFFD27A)).opacity(n > 0 ? 1 : 0.25)
                                .frame(height: max(4, 70 * CGFloat(n) / CGFloat(most)))
                            Text(t == 7 ? "7+" : "\(t)").font(.system(size: 11, weight: .semibold)).opacity(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 100, alignment: .bottom)
                .padding(.horizontal, 10)
            }
            if Leaderboard.shared.recap(period.prefix) != nil {
                LeaderStoryBlock(prefix: period.prefix)
            } else if let top = s.averageTop {
                Text(String(localized: "Top \(top) % of Sloth Cinema players on average"))
                    .font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
            }
            if !badges.isEmpty {
                Text(badges.map(\.emoji).joined(separator: " ")).font(.system(size: 26))
                Text(badges.count == 1 ? String(localized: "1 badge") : String(localized: "\(badges.count) badges"))
                    .font(.caption.weight(.semibold)).opacity(0.8)
            }
            Spacer()
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 0) {
            Text(value).font(.system(size: 26, weight: .black, design: .rounded))
            Text(label).font(.caption).opacity(0.85)
        }
    }
}

/// Faint green and yellow squares, like a shared result.
private struct GuessTiles: View {
    let size: CGSize
    var body: some View {
        Canvas { ctx, s in
            let side: CGFloat = 22, gap: CGFloat = 8
            var seed: UInt64 = 11
            var y: CGFloat = 10
            while y < s.height {
                var x: CGFloat = 10
                while x < s.width {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let pick = seed >> 61
                    let color: Color = pick < 3 ? Color(hex: 0x6BCB77) : (pick < 5 ? Color(hex: 0xFFD27A) : .white)
                    ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: side, height: side), cornerRadius: 5),
                             with: .color(color.opacity(pick < 5 ? 0.055 : 0.025)))
                    x += side + gap
                }
                y += side + gap
            }
        }
    }
}
