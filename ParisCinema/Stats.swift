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
            ? String(localized: "You saw \(StoryText.quoted(title)) in its first week, one of \(people) people in France. That's the first \(pct) of its \(all) viewers so far 🐦")
            : String(localized: "You saw \(StoryText.quoted(title)) before \(afterPct) of the \(all) people in France who've seen it so far 🐦")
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
    /// Only films seen while they were out in cinemas count: how many others you saw then (older films).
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
        (s.films, s.olderLeftOut) = watched(period)
        s.planned = plans.filter { period.contains($0.value.d) && seen[$0.key] == nil }.count
        s.minutes = s.films.compactMap { $0.duration }.reduce(0, +)
        let rated = s.films.filter { $0.entry.value > 0 }
        if !rated.isEmpty {
            s.averageRating = rated.map { $0.entry.value }.reduce(0, +) / Double(rated.count)
            s.topRated = rated.max { a, b in
                a.entry.value != b.entry.value ? a.entry.value < b.entry.value : (a.film?.average ?? 0) < (b.film?.average ?? 0)
            }
        }
        // Ties go to the one met first in the period, so the same pick shows on every page and picture
        func ranked<K: Hashable>(_ keys: [K]) -> [(K, Int)] {
            var counts: [K: Int] = [:], order: [K] = []
            for k in keys {
                if counts[k] == nil { order.append(k) }
                counts[k, default: 0] += 1
            }
            return order.enumerated().sorted { a, b in
                let ca = counts[a.element]!, cb = counts[b.element]!
                return ca != cb ? ca > cb : a.offset < b.offset
            }.map { ($0.element, counts[$0.element]!) }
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

    /// The films of a period that count, in the order you saw them: only those out in cinemas the
    /// day you watched them (from a preview up to a month before release, to a month after it).
    /// Older films are left out, the same way for a month, a year and all time, so the months add up
    /// to the year. Also how many were left out.
    func watched(_ period: StatsPeriod) -> (films: [WatchedFilm], olderLeftOut: Int) {
        let all = seen.filter { period.contains($0.value.d) }
            .map { WatchedFilm(id: $0.key, entry: $0.value, film: index[$0.key]) }
            .sorted { ($0.entry.d, $0.id) < ($1.entry.d, $1.id) }
        let films = all.filter { $0.daysAfterRelease.map { $0 >= -30 && $0 <= 31 } ?? false }
        return (films, all.count - films.count)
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
            out.append(String(localized: "First day out for \(StoryText.quoted(first.title)): you saw it on opening day! 🎟️ Most people wait weeks, nicely done 😉"))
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
            let critics = StoryText.one(rebel.2)
            out.append(String(localized: "You gave \(StoryText.quoted(rebel.0.title)) \(Int(rebel.1))★ when critics gave it \(critics). You know what you like 😎"))
        } else if let twin = gaps.min(by: { abs($0.1 - $0.2) < abs($1.1 - $1.2) }), abs(twin.1 - twin.2) <= 0.3 {
            out.append(String(localized: "You and the critics agreed on \(StoryText.quoted(twin.0.title)) 🤝"))
        }
        if let longest = s.films.filter({ $0.duration != nil }).max(by: { ($0.duration ?? 0) < ($1.duration ?? 0) }),
           let d = longest.duration, d >= 140 {
            out.append(String(localized: "Longest sit: \(StoryText.quoted(longest.title)), \(d / 60)h\(String(format: "%02d", d % 60)). Popcorn refill needed 🍿"))
        }
        let byDay = Dictionary(grouping: s.films, by: { $0.entry.d })
        if let double = byDay.filter({ $0.value.count >= 2 }).max(by: { ($0.value.count, $1.key) < ($1.value.count, $0.key) }) {
            out.append(String(localized: "Double feature on \(D.fmt(double.key, "EEEE d MMMM")): \(double.value.count) films in one day 🎬"))
        }
        if let wd = s.weekdays.first, s.count >= 3 {
            out.append(String(localized: "\(D.fmtCap(D.addDays("2026-11-29", wd.day - 1), "EEEE")) is your cinema day 📅"))
        }
        if let fan = s.directors.first, fan.count >= 2 {
            out.append(String(localized: "Big fan of \(fan.name): \(fan.count) of their films 🎥"))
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

/// Numbers and titles written the way the app's language does it (3.5 in English, 3,5 in French).
enum StoryText {
    static var locale: Locale { Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en") }
    static var french: Bool { (Bundle.main.preferredLocalizations.first ?? "en").hasPrefix("fr") }
    static func one(_ x: Double) -> String { x.formatted(.number.precision(.fractionLength(1)).locale(locale)) }
    /// A film title set apart from the sentence around it, so a title with its own colon still reads well.
    static func quoted(_ t: String) -> String { french ? "«\u{00A0}\(t)\u{00A0}»" : "“\(t)”" }
    /// Ties the last word to the one before it, so an emoji never ends up alone on a line.
    static func keepLastWord(_ t: String) -> String {
        guard let r = t.range(of: " ", options: .backwards) else { return t }
        return t.replacingCharacters(in: r, with: "\u{00A0}")
    }
}

/// Each month's look for the story: the season, and the holiday or event of that month in Paris.
/// A month's story wears its own month; a year or all time wears this month's.
struct StoryTheme: Hashable {
    let month: Int  // 1–12

    static func of(_ period: StatsPeriod) -> StoryTheme {
        if case let .month(_, m) = period { return StoryTheme(month: m) }
        return StoryTheme(month: D.cal.component(.month, from: Date()))
    }

    static let all = (1...12).map { StoryTheme(month: $0) }

    var emoji: String {
        ["🥂", "❤️", "🌱", "🌸", "🌴", "🎶", "🇫🇷", "☀️", "🌾", "🎃", "🌨️", "🎄"][(month - 1) % 12]
    }
}

/// One 9:16 card of the story. Posters are passed as images so the card can be saved as a picture.
struct StoryCard: View {
    let page: StoryPage
    let stats: StatsSummary
    let name: String
    let posters: [String: UIImage]
    let accent: Color
    let deep: Color
    /// Left out: the period's own month.
    var theme: StoryTheme? = nil

    private var theTheme: StoryTheme { theme ?? .of(stats.period) }

    /// Instagram covers about the top 14 % of a story (profile, progress bar) and the bottom 18 %
    /// (reply bar): text stays between them, on a 360 × 640 card.
    static let safeTop: CGFloat = 92
    static let safeBottom: CGFloat = 148

    var body: some View {
        ZStack {
            StoryBackground(page: page, accent: accent, deep: deep, poster: backdrop, theme: theTheme)
            content
                .padding(.horizontal, 26)
                .padding(.top, Self.safeTop)
                .padding(.bottom, Self.safeBottom)
            VStack {
                Spacer()
                Text("🦥 Sloth Cinema").font(.system(size: 13, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(.black.opacity(0.28), in: Capsule())
                    .padding(.bottom, 118)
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
                Text("🦥" + theTheme.emoji).font(.system(size: 80))
                Text(name.isEmpty ? stats.period.title : String(localized: "\(name)'s \(stats.period.name)"))
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                Text(stats.period.prefix.isEmpty ? String(localized: "at the cinema, since the start") : String(localized: "at the cinema"))
                    .font(.system(size: 22, weight: .medium, design: .serif)).opacity(0.9)
                // A month's title names the month only: the year goes underneath (a year's title already says it)
                if case .month = stats.period, !name.isEmpty {
                    Text(stats.period.title).font(.headline).opacity(0.8).padding(.top, 20)
                }
                Spacer()
            }
        case .numbers:
            VStack(spacing: 16) {
                Spacer()
                big("\(stats.count)", stats.count == 1 ? String(localized: "film watched") : String(localized: "films watched"))
                if stats.hours > 0 { big("\(stats.hours)", stats.hours == 1 ? String(localized: "hour in the dark") : String(localized: "hours in the dark")) }
                if let a = stats.averageRating { big(StoryText.one(a) + "★", String(localized: "your average rating")) }
                if stats.planned > 0 { big("+\(stats.planned)", String(localized: "planned, still to see")) }
                Spacer()
            }
        case .topFilm:
            VStack(spacing: 12) {
                Spacer(minLength: 0)
                Text("Your favourite").font(.system(size: 26, weight: .heavy, design: .rounded))
                if let top = stats.topRated {
                    poster(top, width: 150)
                    Text(top.title).font(.system(size: 24, weight: .bold, design: .serif)).multilineTextAlignment(.center).lineLimit(2)
                    RatingStars(value: top.entry.value, size: 28)
                    Text(([String(localized: "Seen on \(D.fmt(top.entry.d, "d MMMM"))")] + [top.entry.cn?.nilIfEmpty].compactMap { $0 }).joined(separator: " · "))
                        .font(.system(size: 15, weight: .medium)).opacity(0.85).multilineTextAlignment(.center)
                } else {
                    Text("Rate the films you watch to find out 😉").multilineTextAlignment(.center)
                }
                Spacer(minLength: 0)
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
            VStack(alignment: .leading, spacing: 18) {
                Spacer(minLength: 0)
                Text("What you watched").font(.system(size: 26, weight: .heavy, design: .rounded))
                let top = Array(stats.categories.prefix(5))
                let most = max(1, top.first?.count ?? 1)
                ForEach(top.indices, id: \.self) { i in
                    let item = top[i]
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(item.cat.label).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                            Spacer()
                            Text("\(item.count)").font(.system(size: 20, weight: .black, design: .rounded))
                        }
                        GeometryReader { g in
                            Capsule().fill(i == 0 ? Color(hex: 0xFFD27A) : .white.opacity(0.9 - 0.12 * Double(i)))
                                .frame(width: max(18, g.size.width * CGFloat(item.count) / CGFloat(most)))
                        }
                        .frame(height: 14)
                    }
                }
                Spacer(minLength: 0)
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
            VStack(spacing: 10) {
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
                    .frame(width: 130, height: 189)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(radius: 10)
                    Text(b.film.title).font(.system(size: 26, weight: .bold, design: .serif)).multilineTextAlignment(.center).lineLimit(2)
                    Text(StoryText.one(b.rating.average) + "★").font(.system(size: 40, weight: .black, design: .rounded))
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
                Text(StoryText.keepLastWord(stats.facts.indices.contains(i) ? stats.facts[i] : ""))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                Spacer()
            }
        case .months:
            VStack(alignment: .leading, spacing: 16) {
                Spacer(minLength: 0)
                Text("Month by month").font(.system(size: 26, weight: .heavy, design: .rounded))
                let most = max(1, stats.months.map { $0.count }.max() ?? 1)
                HStack(alignment: .bottom, spacing: 5) {
                    ForEach(stats.months.indices, id: \.self) { i in
                        let m = stats.months[i]
                        VStack(spacing: 4) {
                            if m.count > 0 { Text("\(m.count)").font(.system(size: 10, weight: .bold)) }
                            RoundedRectangle(cornerRadius: 3)
                                .fill(m.count == most ? Color(hex: 0xFFD27A) : .white.opacity(m.count > 0 ? 0.9 : 0.25))
                                .frame(height: max(4, 200 * CGFloat(m.count) / CGFloat(most)))
                            Text(D.fmt(String(format: "2026-%02d-01", m.month), "LLLLL")).font(.system(size: 11, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 240, alignment: .bottom)
                if let best = stats.months.first(where: { $0.count == most }), most >= 2 {
                    Text(String(localized: "Busiest month: \(D.fmt(String(format: "2026-%02d-01", best.month), "MMMM")), \(best.count) films"))
                        .font(.system(size: 18, weight: .semibold))
                }
                Spacer(minLength: 0)
            }
        case .guess:
            GuessStoryPage(period: stats.period)
        case .recap:
            VStack(spacing: 14) {
                Spacer(minLength: 0)
                Text(name.isEmpty ? stats.period.title : String(localized: "\(name)'s \(stats.period.name)"))
                    .font(.system(size: 26, weight: .heavy, design: .rounded)).multilineTextAlignment(.center)
                // Rows of three, centred; one or two films get bigger posters
                let shown = Array(stats.films.suffix(6).reversed())
                let width: CGFloat = shown.count == 1 ? 150 : shown.count == 2 ? 120 : 80
                VStack(spacing: 8) {
                    ForEach(Array(stride(from: 0, to: shown.count, by: 3)), id: \.self) { start in
                        HStack(spacing: 8) {
                            ForEach(shown[start..<min(start + 3, shown.count)]) { w in poster(w, width: width) }
                        }
                    }
                }
                HStack(spacing: 18) {
                    small("\(stats.count)", stats.count == 1 ? String(localized: "film") : String(localized: "films"))
                    small("\(stats.hours)", stats.hours == 1 ? String(localized: "hour") : String(localized: "hours"))
                    if let a = stats.averageRating { small(StoryText.one(a) + "★", String(localized: "average")) }
                }
                if let c = stats.cinemas.first { Text("📍 \(c.name)").font(.subheadline.weight(.semibold)) }
                Spacer(minLength: 0)
            }
        }
    }

    private func big(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 58, weight: .black, design: .rounded)).minimumScaleFactor(0.5)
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

    /// The pages a period's story shows, in order.
    static func pages(_ s: StatsSummary) -> [StoryPage] {
        let period = s.period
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
        // Worked out once per draw: every page and picture reads the same figures
        let s = stats
        let pages = Self.pages(s)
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
        for p in Self.pages(s) {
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
        let n = store.watched(p).films.count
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
                if stats.count + stats.olderLeftOut > 0 {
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
    let theme: StoryTheme

    var body: some View {
        GeometryReader { g in
            let s = g.size
            ZStack {
                pageBackground(s)
                MonthLayer(month: theme.month)
            }
            .frame(width: s.width, height: s.height)
            .clipped()
        }
    }

    @ViewBuilder
    private func pageBackground(_ s: CGSize) -> some View {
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
    }
}

/// The month's decoration over a page, faint enough to keep the text readable.
/// Drawn at fixed places, so the shared picture matches the screen.
private struct MonthLayer: View {
    let month: Int

    var body: some View {
        Canvas { ctx, s in
            var seed = UInt64(month * 7919 + 23)
            func rnd() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return CGFloat(seed >> 40 & 0xFFFF) / 65535
            }
            func glow(_ c: Color, _ o: Double, at p: CGPoint, _ radius: CGFloat) {
                ctx.fill(Path(CGRect(origin: .zero, size: s)), with: .radialGradient(
                    Gradient(colors: [c.opacity(o), .clear]), center: p, startRadius: 0, endRadius: radius))
            }
            func dots(_ n: Int, _ c: Color, _ size: ClosedRange<CGFloat>, _ o: ClosedRange<Double>) {
                for _ in 0..<n {
                    let r = size.lowerBound + rnd() * (size.upperBound - size.lowerBound)
                    let rect = CGRect(x: rnd() * s.width - r, y: rnd() * s.height - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(c.opacity(o.lowerBound + Double(rnd()) * (o.upperBound - o.lowerBound))))
                }
            }
            /// SF Symbols scattered and turned; y from 0 (top) to 1, `low` pushes them down the page.
            func symbols(_ name: String, _ n: Int, _ colors: [Color], _ size: ClosedRange<CGFloat>, _ o: ClosedRange<Double>,
                         turn: Double = 360, low: CGFloat = 1) {
                for i in 0..<n {
                    var img = ctx.resolve(Image(systemName: name))
                    img.shading = .color(colors[i % colors.count].opacity(o.lowerBound + Double(rnd()) * (o.upperBound - o.lowerBound)))
                    let w = size.lowerBound + rnd() * (size.upperBound - size.lowerBound)
                    let x = rnd() * s.width, y = (low == 1 ? rnd() : 1 - pow(rnd(), low)) * s.height * 0.94
                    ctx.drawLayer { l in
                        l.translateBy(x: x, y: y)
                        l.rotate(by: .degrees((Double(rnd()) - 0.5) * turn))
                        l.draw(img, in: CGRect(x: -w / 2, y: -w / 2, width: w, height: w))
                    }
                }
            }
            func emoji(_ e: String, _ n: Int, _ size: ClosedRange<CGFloat>, _ o: Double, low: CGFloat = 1) {
                for _ in 0..<n {
                    let w = size.lowerBound + rnd() * (size.upperBound - size.lowerBound)
                    let x = rnd() * s.width, y = (low == 1 ? rnd() : 1 - pow(rnd(), low)) * s.height * 0.9
                    ctx.drawLayer { l in
                        l.opacity = o
                        l.translateBy(x: x, y: y)
                        l.rotate(by: .degrees((Double(rnd()) - 0.5) * 50))
                        l.draw(Text(e).font(.system(size: w)), at: .zero)
                    }
                }
            }
            func confetti(_ n: Int, _ colors: [Color]) {
                for i in 0..<n {
                    let w = rnd() * 5 + 4, x = rnd() * s.width, y = rnd() * s.height
                    ctx.drawLayer { l in
                        l.translateBy(x: x, y: y)
                        l.rotate(by: .degrees(Double(rnd()) * 180))
                        l.fill(Path(roundedRect: CGRect(x: -w / 2, y: -w / 4, width: w, height: w / 2), cornerRadius: 1),
                               with: .color(colors[i % colors.count].opacity(0.45 + Double(rnd()) * 0.3)))
                    }
                }
            }
            func petals(_ n: Int, _ colors: [Color]) {
                for i in 0..<n {
                    let side = rnd() < 0.5 ? rnd() * 0.35 : 1 - rnd() * 0.35
                    let x = side * s.width, y = pow(rnd(), 1.6) * s.height, w = rnd() * 6 + 7
                    ctx.drawLayer { l in
                        l.translateBy(x: x, y: y)
                        l.rotate(by: .degrees(Double(rnd()) * 180))
                        l.fill(Path(ellipseIn: CGRect(x: -w / 2, y: -w / 3.2, width: w, height: w / 1.6)),
                               with: .color(colors[i % colors.count].opacity(0.35 + Double(rnd()) * 0.35)))
                    }
                }
            }
            func burst(at p: CGPoint, _ radius: CGFloat, _ c: Color) {
                for k in 0..<16 {
                    let a = Double(k) / 16 * 2 * .pi
                    var path = Path()
                    path.move(to: CGPoint(x: p.x + cos(a) * radius * 0.35, y: p.y + sin(a) * radius * 0.35))
                    path.addLine(to: CGPoint(x: p.x + cos(a) * radius, y: p.y + sin(a) * radius))
                    ctx.stroke(path, with: .color(c.opacity(0.45)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x + cos(a) * radius * 1.12 - 1.5, y: p.y + sin(a) * radius * 1.12 - 1.5, width: 3, height: 3)),
                             with: .color(c.opacity(0.6)))
                }
            }
            func lights(_ y: CGFloat) {
                // A string of bulbs hanging across the page
                var wire = Path()
                wire.move(to: CGPoint(x: -10, y: y))
                wire.addQuadCurve(to: CGPoint(x: s.width + 10, y: y), control: CGPoint(x: s.width / 2, y: y + 70))
                ctx.stroke(wire, with: .color(.black.opacity(0.35)), lineWidth: 1.5)
                let colors = [Color(hex: 0xFF4D4D), Color(hex: 0xFFD24D), Color(hex: 0x4DD97A), Color(hex: 0x4DA6FF)]
                for k in 0..<11 {
                    let t = (CGFloat(k) + 0.5) / 11
                    let x = -10 + t * (s.width + 20), yy = y + 2 * t * (1 - t) * 70
                    let c = colors[k % 4]
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 9, y: yy - 3, width: 18, height: 18)), with: .color(c.opacity(0.22)))
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 3.5, y: yy + 2, width: 7, height: 9)), with: .color(c.opacity(0.9)))
                }
            }
            let gold = Color(hex: 0xFFD27A), white = Color.white
            switch month {
            case 1:   // New Year: gold confetti and sparkles
                glow(gold, 0.22, at: CGPoint(x: s.width / 2, y: 0), s.width)
                confetti(46, [gold, white, Color(hex: 0xE6C06A), Color(hex: 0xC9D6FF)])
                symbols("sparkle", 10, [gold, white], 10...22, 0.3...0.6, turn: 0)
            case 2:   // Valentine's and the last snow
                dots(45, white, 0.8...2.2, 0.25...0.6)
                symbols("heart.fill", 14, [Color(hex: 0xFF5C8A), Color(hex: 0xFF9DB8)], 10...24, 0.22...0.45, turn: 50)
            case 3:   // First shoots: fresh green light and new leaves
                glow(Color(hex: 0x9BE07A), 0.2, at: CGPoint(x: 0, y: s.height), s.width * 1.2)
                symbols("leaf.fill", 16, [Color(hex: 0xA8F07E), Color(hex: 0xDDFFA8)], 10...20, 0.45...0.7, low: 1.6)
                dots(16, Color(hex: 0xBFE8FF), 1...2, 0.25...0.4)
            case 4:   // Cherry blossom
                glow(Color(hex: 0xFFB7D5), 0.18, at: .zero, s.width)
                petals(36, [Color(hex: 0xFFB7D5), Color(hex: 0xFFD6E8), white])
            case 5:   // Cannes: gold palm leaves and spotlights
                glow(gold, 0.18, at: CGPoint(x: s.width * 0.15, y: 0), s.width * 0.9)
                glow(gold, 0.14, at: CGPoint(x: s.width * 0.85, y: 0), s.width * 0.9)
                symbols("leaf.fill", 14, [gold, Color(hex: 0xE6B450)], 12...26, 0.3...0.5, turn: 120)
                symbols("sparkle", 8, [gold], 8...16, 0.35...0.6, turn: 0)
            case 6:   // Fête de la musique
                glow(Color(hex: 0xFFC14D), 0.2, at: CGPoint(x: s.width, y: 0), s.width)
                symbols("music.note", 9, [white, gold], 14...26, 0.2...0.4, turn: 40)
                symbols("music.quarternote.3", 5, [white, Color(hex: 0xFF9DB8)], 18...28, 0.2...0.35, turn: 30)
            case 7:   // 14 juillet fireworks, bleu blanc rouge
                burst(at: CGPoint(x: s.width * 0.2, y: s.height * 0.12), 42, Color(hex: 0x6FA8FF))
                burst(at: CGPoint(x: s.width * 0.82, y: s.height * 0.08), 34, white)
                burst(at: CGPoint(x: s.width * 0.75, y: s.height * 0.86), 40, Color(hex: 0xFF5A5A))
                burst(at: CGPoint(x: s.width * 0.14, y: s.height * 0.8), 26, gold)
                dots(24, white, 0.6...1.4, 0.3...0.6)
            case 8:   // Full summer sun
                glow(Color(hex: 0xFFC14D), 0.4, at: CGPoint(x: s.width * 0.95, y: 0), s.width * 1.1)
                dots(14, Color(hex: 0xFFE08A), 10...36, 0.05...0.12)
            case 9:   // Late summer turning: warm light, first yellow leaves
                glow(Color(hex: 0xFFB347), 0.22, at: CGPoint(x: s.width, y: 0), s.width)
                symbols("leaf.fill", 10, [Color(hex: 0xE9C44C), Color(hex: 0xC9B04A)], 10...20, 0.3...0.5, low: 1.5)
            case 10:  // Halloween: bats, pumpkins, an orange moon
                // A big orange moon with bats flying across it
                let moon = CGPoint(x: s.width * 0.78, y: s.height * 0.2)
                glow(Color(hex: 0xFF7A1A), 0.35, at: moon, s.width * 0.75)
                ctx.fill(Path(ellipseIn: CGRect(x: moon.x - 52, y: moon.y - 52, width: 104, height: 104)), with: .color(Color(hex: 0xFFB04D).opacity(0.55)))
                for (dx, dy, w) in [(-30.0, -18.0, 22.0), (8, 10, 16), (-64, 34, 18), (30, -44, 14), (-110, -6, 20)] as [(CGFloat, CGFloat, CGFloat)] {
                    ctx.draw(Text("🦇").font(.system(size: w)), at: CGPoint(x: moon.x + dx, y: moon.y + dy))
                }
                emoji("🎃", 4, 22...30, 0.6, low: 4)
                symbols("leaf.fill", 8, [Color(hex: 0xE8772E), Color(hex: 0x9A5B2E)], 10...18, 0.3...0.5, low: 3)
            case 11:  // Start of winter: fallen leaves below, first flakes above
                ctx.fill(Path(CGRect(origin: .zero, size: s)), with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xBFE3FF).opacity(0.12), .clear]), startPoint: .zero, endPoint: CGPoint(x: 0, y: s.height * 0.4)))
                dots(40, white, 0.8...2, 0.25...0.55)
                symbols("snowflake", 5, [white], 12...20, 0.18...0.3)
                symbols("leaf.fill", 12, [Color(hex: 0xC8402A), Color(hex: 0x9A5B2E), Color(hex: 0xE8772E)], 10...20, 0.3...0.5, low: 4)
            default:  // 12, Christmas: lights, snow, stars
                dots(70, white, 0.8...2.4, 0.3...0.7)
                symbols("snowflake", 7, [white], 12...26, 0.18...0.3)
                symbols("star.fill", 6, [gold], 8...14, 0.35...0.6, turn: 30)
                lights(s.height * 0.06)
            }
        }
        .allowsHitTesting(false)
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
        let leader = Leaderboard.shared.recap(period.prefix) != nil
        VStack(spacing: 12) {
            Spacer(minLength: 0)
            Text("Film of the day").font(.system(size: 18, weight: .semibold)).textCase(.uppercase).tracking(3)
                .foregroundStyle(Color(hex: 0xFFD27A))
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(s.won)").font(.system(size: 64, weight: .black, design: .rounded))
                Text("/ \(s.played)").font(.system(size: 30, weight: .bold, design: .rounded)).opacity(0.7)
            }
            Text(s.won == 1 ? String(localized: "film found") : String(localized: "films found"))
                .font(.system(size: 20, weight: .medium)).opacity(0.9).padding(.top, -10)
            HStack(spacing: 22) {
                if let a = s.averageTries {
                    stat(StoryText.one(a), String(localized: "tries on average"))
                }
                if let b = s.best { stat("\(b)", String(localized: "best")) }
                if g.bestStreak > 1 { stat("🔥\(g.bestStreak)", String(localized: "best streak")) }
            }
            // With the leaderboard block there's no room for the chart as well
            if !s.distribution.isEmpty && !leader {
                let most = max(1, s.distribution.values.max() ?? 1)
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(1...7, id: \.self) { t in
                        let n = s.distribution[t] ?? 0
                        VStack(spacing: 3) {
                            if n > 0 { Text("\(n)").font(.system(size: 10, weight: .bold)) }
                            RoundedRectangle(cornerRadius: 3)
                                .fill(n == 0 ? Color.white.opacity(0.2) : t <= 3 ? Color(hex: 0x6BCB77) : Color(hex: 0xFFD27A))
                                .frame(height: max(4, 60 * CGFloat(n) / CGFloat(most)))
                            Text(t == 7 ? "7+" : "\(t)").font(.system(size: 11, weight: .semibold)).opacity(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 84, alignment: .bottom)
                .padding(.horizontal, 10)
            }
            if leader {
                LeaderStoryBlock(prefix: period.prefix)
            } else if let top = s.averageTop, top <= 50 {
                Text(String(localized: "Top \(top) % of Sloth Cinema players on average"))
                    .font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
            }
            if !badges.isEmpty {
                HStack(spacing: 8) {
                    Text(badges.prefix(6).map(\.emoji).joined(separator: " ")).font(.system(size: 24))
                    Text(badges.count == 1 ? String(localized: "1 badge") : String(localized: "\(badges.count) badges"))
                        .font(.caption.weight(.semibold)).opacity(0.8)
                }
            }
            Spacer(minLength: 0)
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


// MARK: - Debug: sample films and story pictures

#if DEBUG
extension Store {
    /// SLOTH_DEMO_STORY=1: about 26 of this year's films marked as watched (never saved), to check the story.
    var demoStory: Bool { ProcessInfo.processInfo.environment["SLOTH_DEMO_STORY"] == "1" }

    func seedDemoStory() {
        guard demoStory else { return }
        let today = D.today
        let pool = films.filter { !$0.isRepertory && $0.poster != nil && $0.date.hasPrefix("2026") && $0.date <= today }
        guard !pool.isEmpty else { return }
        let names = cinemas.prefix(6).map(\.name)
        let buddies: [[String]] = [["Camille"], ["Camille", "Léo"], [], ["Inès"], [], ["Camille"]]
        let step = max(1, pool.count / 26)
        var out: [String: SeenEntry] = [:]
        for (n, f) in stride(from: 0, to: pool.count, by: step).map({ pool[$0] }).prefix(26).enumerated() {
            let offset = [0, 3, 0, 9, 14, 1, 6, 21][n % 8]
            let d = min(D.addDays(f.date, offset), today)
            out[f.id] = SeenEntry(d: d, r: [4, 5, 3, 2, 4, 5, 1, 3, 4][n % 9], t: nil, fd: f.date, c: f.category.rawValue,
                                  dir: nil, o: nil, orig: nil, cn: names.isEmpty ? nil : names[[0, 0, 1, 2, 0, 3, 1, 4, 5][n % 9] % names.count],
                                  h: n % 4 == 1, w: buddies[n % buddies.count].isEmpty ? nil : buddies[n % buddies.count])
        }
        seen = out
    }
}

/// SLOTH_DUMP_STORY=1: draws every story page of this year and last month to Documents/story/*.png.
@MainActor
enum StoryDump {
    static func run(_ store: Store) async {
        guard ProcessInfo.processInfo.environment["SLOTH_DUMP_STORY"] == "1" else { return }
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("story", isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let c = D.cal.dateComponents([.year, .month], from: Date())
        let y = c.year ?? 2026, m = c.month ?? 1
        let name = ProcessInfo.processInfo.environment["SLOTH_DEMO_NAME"] ?? (UserDefaults.standard.string(forKey: "userName") ?? "")
        let env = ProcessInfo.processInfo.environment
        // SLOTH_DUMP_PAGES=intro,numbers: only these pages; SLOTH_DUMP_SEASONS=1: each of them in all twelve months' looks
        let only = Set((env["SLOTH_DUMP_PAGES"] ?? "").split(separator: ",").map(String.init))
        let themes: [StoryTheme?] = env["SLOTH_DUMP_SEASONS"] == "1" ? StoryTheme.all : [nil]
        for period in themes.count > 1 ? [StatsPeriod.year(y)] : [StatsPeriod.year(y), .month(y, max(1, m - 1))] {
            let s = store.stats(period)
            var posters: [String: UIImage] = [:]
            for u in Set(s.films.compactMap { $0.poster } + [s.communityBest?.film.poster].compactMap { $0 }) {
                if let img = await PosterCache.shared.image(u) { posters[u] = img }
            }
            for (i, p) in StoryView.pages(s).enumerated() {
              let label = "\(p)".replacingOccurrences(of: "(", with: "").replacingOccurrences(of: ")", with: "")
              if !only.isEmpty && !only.contains(label) { continue }
              for theme in themes {
                var card = StoryCard(page: p, stats: s, name: name, posters: posters, accent: Theme.shared.color, deep: Theme.shared.deep)
                card.theme = theme
                let r = ImageRenderer(content: card.frame(width: 360, height: 640).environment(\.colorScheme, .dark))
                r.scale = 3
                if let data = r.uiImage?.pngData() {
                    let file = String(format: "%@-%02d-%@", period.id, i, label) + (theme.map { String(format: "-m%02d", $0.month) } ?? "") + ".png"
                    try? data.write(to: dir.appendingPathComponent(file))
                }
              }
            }
        }
        try? Data().write(to: dir.appendingPathComponent("done"))
    }
}
#endif
