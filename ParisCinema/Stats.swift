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
    /// All of them: a film by two directors counts for both.
    var directors: [String] { Store.names(film?.dir ?? entry.dir) }
    /// Days between release and the day you saw it (0: opening day). Classics back on screen have none:
    /// their date is the day they're showing, not their release.
    var daysAfterRelease: Int? {
        guard !id.hasPrefix("rep-"), film?.isRepertory != true else { return nil }
        return release.flatMap { D.daysBetween($0, entry.d) }
    }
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
        let people = weekEntries.grouped, all = total.grouped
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
    var facts: [String] = []
    var early: EarlyBird?
    var buddies: [(name: String, count: Int)] = []
    var actors: [(name: String, count: Int)] = []
    /// The year's story: the podium of actors, each seen in at least two films.
    var stars: [YearStar] = []
    /// The year's story: the actors you meet again among the films you rated best.
    var allStars: [YearStar] = []
    /// The year's story: the two actors you saw together in the most films.
    var duo: ScreenDuo?
    /// The year's story: every well-known actor you saw, and a wall of their faces.
    var faces: YearFaces?
    /// The year's story: the studios behind the most films you watched.
    var studios: YearStudios?
    /// The year's story: the actors you've seen every year for the longest.
    var loyal: [LoyalStar] = []
    /// The year's story: the film you rated best with each actor of the year's cast.
    var bests: [StarBest] = []
    /// The year's story: the year against the ones before, then everything you've watched (YearsBack.swift).
    var back: LookBack?
    var ever: AllTime?
    /// The year's story: the same figures for the films seen at the cinema and for those watched at home.
    /// Only films whose place was entered. Empty when all are on one side: the year's own pages say it all.
    var places: [WatchPlace: StatsSummary] = [:]
    /// False when some of the year's films weren't entered as seen at the cinema. Always true for a month.
    var cinemaOnly = true
    /// The films facts about the cinema can speak of.
    var atCinema: StatsSummary { cinemaOnly ? self : places[.cinema] ?? StatsSummary(period: period) }
    /// Films of the year with no place entered.
    var unplaced: Int { places.isEmpty ? 0 : count - places.values.map(\.count).reduce(0, +) }
    var directors: [(name: String, count: Int)] = []
    var producers: [(name: String, count: Int)] = []
    var genres: [(name: String, count: Int)] = []
    /// The words you picked for the period's films (Words.swift), most used first, and the facts they make.
    var words: [(name: String, count: Int)] = []
    var wordFacts: [String] = []
    /// The year's release Sloth Cinema users rated best (year recaps, when shared ratings are shown).
    var communityBest: (film: Film, rating: CommunityRating)?

    var count: Int { films.count }
    var hours: Int { Int((Double(minutes) / 60).rounded()) }
}

/// Everything a period's figures are worked out from.
struct StatsKey: Equatable {
    let period: StatsPeriod
    let seen: [String: SeenEntry]
    let plans: [String: Plan]
    let order: [String: [String]]
    let index: Int
    let casts: String
    let ratings: [String: CommunityRating]
    let users: Int
    let shown: Bool
}

extension Store {
    /// The same figures as `stats`, worked out again only when something behind them changed: the story asks for
    /// them at every swipe, and hundreds of films take a while.
    func statsKept(_ period: StatsPeriod) -> StatsSummary {
        let key = StatsKey(period: period, seen: seen, plans: plans, order: hallOrder, index: indexVersion,
                           casts: "\(casts.built) \(casts.films.count)", ratings: Community.shared.ratings,
                           users: Community.shared.users, shown: CommunityCache.visible)
        if let k = keptStats, k.key == key { return k.stats }
        let s = stats(period)
        keptStats = (key: key, stats: s)
        return s
    }

    func stats(_ period: StatsPeriod) -> StatsSummary {
        var s = StatsSummary(period: period)
        s.films = watched(period)
        fillBasics(&s)
        s.planned = plans.filter { period.contains($0.value.d) && seen[$0.key] == nil }.count
        s.cinemas = Store.tally(s.films.compactMap { $0.entry.cn?.nilIfEmpty }).map { (name: $0.0, count: $0.1) }
        s.categories = Store.tally(s.films.map { $0.category }).map { (cat: $0.0, count: $0.1) }
        s.weekdays = Store.tally(s.films.map { D.weekday($0.entry.d) }).map { (day: $0.0, count: $0.1) }
        let monthCounts = Dictionary(s.films.compactMap { Int($0.entry.d.dropFirst(5).prefix(2)) }.map { ($0, 1) }, uniquingKeysWith: +)
        s.months = (1...12).map { (month: $0, count: monthCounts[$0] ?? 0) }
        s.buddies = Store.tally(s.films.flatMap { $0.entry.w ?? [] }).map { (name: $0.0, count: $0.1) }
        // Who and what you watch most: the well-known actors (Casts.swift), directors, producers, genres
        s.actors = Store.rankedNames(s.films.map { actors(in: $0) }, billing: true)
        s.directors = Store.rankedNames(s.films.map(\.directors))
        s.producers = Store.rankedNames(s.films.map { Store.producers($0.film?.prod) })
        if case let .year(y) = period {
            s.stars = castPodium(s.actors, in: s.films)
            s.bests = bestFilms(of: s.stars, in: s.films)
            s.allStars = allStars(hallRanking(year: y))
            s.duo = duo(s.films)
            s.faces = yearFaces(s.actors, year: y)
            s.studios = yearStudios(s.films)
            s.loyal = loyalStars(year: y)
            if let (back, ever) = lookBack(y) { s.back = back; s.ever = ever }
            s.places = placeFigures(s)
            s.cinemaOnly = s.films.allSatisfy { enteredPlace($0.entry, in: period.prefix) == .cinema }
        }
        s.genres = Store.tally(s.films.flatMap { $0.film?.genres ?? [] }).map { (name: Film.genreLabel($0.0), count: $0.1) }
        s.words = Store.tally(s.films.flatMap { $0.entry.k ?? [] }).map { (name: $0.0, count: $0.1) }
        if case let .year(y) = period { s.communityBest = communityBest(year: y) }
        s.wordFacts = wordFacts(s)
        s.early = earlyBird(s.atCinema)
        s.facts = funFacts(s)
        if let e = s.early { s.facts.insert(e.text, at: 0) }
        return s
    }

    /// Total length, average rating and favourite of the films in `s`.
    private func fillBasics(_ s: inout StatsSummary) {
        s.minutes = s.films.compactMap { $0.duration }.reduce(0, +)
        let rated = s.films.filter { $0.entry.value > 0 }
        if !rated.isEmpty {
            s.averageRating = rated.map { $0.entry.value }.reduce(0, +) / Double(rated.count)
            s.topRated = rated.max { a, b in
                a.entry.value != b.entry.value ? a.entry.value < b.entry.value : (a.film?.average ?? 0) < (b.film?.average ?? 0)
            }
        }
    }

    /// Where you watched a film in a period, only from what was entered: the place you picked, or the cinema of a
    /// session you planned. Nil when neither says: the year's story never guesses.
    func enteredPlace(_ s: SeenEntry, in period: String) -> WatchPlace? {
        if (s.ag ?? []).contains(where: { $0.d.hasPrefix(period) && ($0.hm == false || $0.cn?.nilIfEmpty != nil) }) { return .cinema }
        if let home = s.hm { return home ? .home : .cinema }
        return s.cn?.nilIfEmpty != nil ? .cinema : nil
    }

    /// The year's films entered as seen at the cinema, and those entered as watched at home. Empty when all the
    /// year's films are on one side, or when no place was entered.
    private func placeFigures(_ s: StatsSummary) -> [WatchPlace: StatsSummary] {
        let sides = Dictionary(grouping: s.films) { enteredPlace($0.entry, in: s.period.prefix) }
        guard sides.count > 1 else { return [:] }
        var out: [WatchPlace: StatsSummary] = [:]
        for place in [WatchPlace.cinema, .home] {
            guard let films = sides[place] else { continue }
            var p = StatsSummary(period: s.period)
            p.films = films
            fillBasics(&p)
            p.categories = Store.tally(films.map(\.category)).map { (cat: $0.0, count: $0.1) }
            p.weekdays = Store.tally(films.map { D.weekday($0.entry.d) }).map { (day: $0.0, count: $0.1) }
            p.actors = Store.rankedNames(films.map { actors(in: $0) }, billing: true)
            p.stars = castPodium(p.actors, in: films)
            p.studios = yearStudios(films)
            if place == .cinema { p.planned = s.planned }
            out[place] = p
        }
        return out
    }

    /// The most frequent first; ties go to the one met first, so the same pick shows on every page and picture.
    static func tally<K: Hashable>(_ keys: [K]) -> [(K, Int)] {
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

    /// Every film you watched in a period, in the order you saw them: whenever it came out, alone or with
    /// friends, from the film list or added by hand. The same rule for a month, a year and all time, so the
    /// months add up to the year. Worked out from `seen` each time, so it follows any change.
    func watched(_ period: StatsPeriod) -> [WatchedFilm] {
        seen.filter { period.contains($0.value.d) }
            .map { WatchedFilm(id: $0.key, entry: $0.value, film: index[$0.key]) }
            .sorted { ($0.entry.d, $0.id) < ($1.entry.d, $1.id) }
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
        // Opening days, the cinema day and the big screen: only films entered as seen at the cinema, for a year
        let cinema = s.atCinema
        if let first = cinema.films.first(where: { $0.daysAfterRelease == 0 && $0.film != nil }) {
            out.append(String(localized: "First day out for \(StoryText.quoted(first.title)): you saw it on opening day! 🎟️ Most people wait weeks, nicely done 😉"))
        }
        // Watched again in this period
        let again = seen.values.filter { ($0.ag ?? []).contains { s.period.contains($0.d) } }
        if let fav = again.max(by: { ($0.ag ?? []).count < ($1.ag ?? []).count }), let t = fav.t {
            let times = again.reduce(0) { $0 + ($1.ag ?? []).filter { s.period.contains($0.d) }.count }
            out.append(again.count == 1
                ? String(localized: "You watched \(StoryText.quoted(t)) again. Some films are worth a second look 🔁")
                : String(localized: "\(again.count) films watched again, \(times) rewatches in all. Your favourite comeback: \(StoryText.quoted(t)) 🔁"))
        }
        let early = cinema.films.filter { ($0.daysAfterRelease ?? 99) >= 0 && ($0.daysAfterRelease ?? 99) <= 6 }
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
        if let wd = cinema.weekdays.first, cinema.count >= 3 {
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
        if cinema.hours >= 10 {
            out.append(String(localized: "\(cinema.hours) hours in front of the big screen 🍿"))
        }
        // The newer facts come first, so the story's few fact pages show them
        return moreFacts(s) + s.wordFacts + out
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
    case intro, numbers, topFilm, earlyBird, buddy, cinemas, genres, cast, bestFilm, allStars, duo, faces, loyal, studio, words, fact(Int), months, guess, awards, tournaments, community, recap
    case yearCounts, yearRatings, changes, everNumbers, everCast, everAllStars, everStudio, everFilms
    /// One of the year's pages for the cinema only, or for home only.
    case part(WatchPlace, Part)

    enum Part: String { case numbers, topFilm, genres, cast, studio }

    /// A short name for the picture's file.
    var label: String {
        switch self {
        case let .part(place, part): return place.rawValue + "-" + part.rawValue
        case let .fact(i): return "fact\(i)"
        default: return "\(self)"
        }
    }
}

extension Int {
    /// Thousands set apart the same way everywhere (1 707 as well as 42 218).
    var grouped: String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.usesGroupingSeparator = true
        f.groupingSize = 3
        let plain = String(abs(self))
        guard plain.count > 3 else { return String(self) }
        // A thin space disappears in small text: a plain no-break space shows at every size
        let raw = f.groupingSeparator ?? ","
        let sep = raw.allSatisfy(\.isWhitespace) ? "\u{00A0}" : raw
        var out = "", n = 0
        for ch in plain.reversed() {
            if n > 0 && n % 3 == 0 { out.append(contentsOf: sep.reversed()) }
            out.append(ch); n += 1
        }
        return (self < 0 ? "-" : "") + String(out.reversed())
    }
}

/// The animal you picked in your profile: it signs your story in place of the sloth.
enum StoryAnimal {
    static var emoji: String { UserDefaults.standard.string(forKey: "animal") ?? Animal.sloth }
    /// Your birthday's month ("MM-dd" in your profile), nil when you haven't said.
    static var birthdayMonth: Int? { (UserDefaults.standard.string(forKey: "birthday")?.prefix(2)).flatMap { Int($0) } }
}

/// Sloth Cinema's mark on a story: the app icon in your colour, on its own.
struct StoryLogo: View {
    var size: CGFloat = 40

    private var image: String {
        let icon = Theme.iconName(for: Theme.shared.hex) ?? "AppIcon"
        return icon.replacingOccurrences(of: "AppIcon", with: "Logo")
    }

    var body: some View {
        let corner = size * 0.225
        Image(image).resizable().frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            // A light edge, so the icon's red tile stands out from the red pelmet
            .overlay(RoundedRectangle(cornerRadius: corner, style: .continuous).stroke(.white.opacity(0.75), lineWidth: 1))
            .shadow(color: .black.opacity(0.45), radius: 4, y: 2)
            .accessibilityLabel("Sloth Cinema")
    }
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

    var emoji: String {
        ["🥂", "❤️", "🏆", "🌸", "🎬", "🌴", "🇫🇷", "☀️", "🌾", "🎃", "🌧️", "🎄"][(month - 1) % 12]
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
    /// The scene behind the page (a landmark, Cannes, the Oscars, your cinema). Left out: the page's own background.
    var scene: SceneKind? = nil
    /// The posters on your cinema's front, for the cinema scene.
    var facade: [Image] = []
    /// The page's place in the story, so the handwriting's ink changes from page to page.
    var index = 0
    /// For a picture to share: the lighthouse beam stops where it looks best.
    var still = false

    private var theTheme: StoryTheme { .of(stats.period) }
    /// The month of a month's story; nil for a year or all time, which get a party instead.
    private var ownMonth: Int? { if case let .month(_, m) = stats.period { return m } else { return nil } }

    /// Instagram covers about the top 14 % of a story (profile, progress bar) and the bottom 18 %
    /// (reply bar): text stays between them, on a 360 × 640 card.
    static let safeTop: CGFloat = 92
    static let safeBottom: CGFloat = 148
    /// With a scene, the text stops above the landmark, which stands in the bottom third.
    static let sceneBottom: CGFloat = 212

    var body: some View {
        // The card keeps its 9:16 size whatever the content asks for, so the badge never slides off the bottom
        Color.clear
            .aspectRatio(9.0 / 16.0, contentMode: .fit)
            .overlay { card }
            .clipped()
    }

    private var card: some View {
        ZStack {
            if let scene {
                StoryScene(month: theTheme.month, kind: scene, posters: facade, lighthouse: true, seasons: true, still: still)
                // A soft shade behind the text, so the page reads well on any scenery
                LinearGradient(stops: [.init(color: .black.opacity(0), location: 0.08), .init(color: .black.opacity(0.32), location: 0.3),
                                       .init(color: .black.opacity(0.32), location: 0.55), .init(color: .black.opacity(0), location: 0.75)],
                               startPoint: .top, endPoint: .bottom)
                if page == .intro {
                    if ownMonth == nil || ownMonth == StoryAnimal.birthdayMonth { StoryParty(birthday: ownMonth != nil, still: still) }
                    // December: Santa's sleigh flies past the Eiffel Tower, as on the Advent calendar
                    if ownMonth == 12 {
                        GeometryReader { g in
                            FlyingSleigh(crossing: 9, pause: 4, still: still ? 0.32 : nil, scale: 0.62 * g.size.width / 360)
                                .frame(width: g.size.width, height: g.size.height * 0.14)
                                .position(x: g.size.width / 2, y: g.size.height * 0.76)
                        }
                    }
                }
                StoryStageFrame(month: theTheme.month, color: accent, deep: deep, sloth: false)
            } else {
                StoryBackground(page: page, accent: accent, deep: deep, poster: backdrop, theme: theTheme)
            }
            content
                .padding(.horizontal, sides)
                .padding(.top, Self.safeTop)
                .padding(.bottom, scene != nil ? Self.sceneBottom : Self.safeBottom)
            // Up in the pelmet: the year on the cover (which has the logo in the middle), the app's logo on the others
            if page == .intro {
                GeometryReader { g in
                    Text(stats.period.prefix.prefix(4))
                        .font(.system(size: g.size.width * 0.095, weight: .heavy, design: .serif)).tracking(g.size.width * 0.012)
                        .foregroundStyle(onCurtain)
                        .position(x: g.size.width / 2, y: g.size.height * 0.04)
                }
            } else {
                GeometryReader { g in
                    StoryLogo(size: g.size.width * 0.11).position(x: g.size.width / 2, y: g.size.height * 0.042)
                }
            }
            if scene != nil {
                StoryNotes(page: page, stats: stats, name: name, ink: .of(month: theTheme.month, page: index))
            }
        }
        .foregroundStyle(.white)
    }

    /// On a stage the page stays between the curtains, gathered furthest in at the top (the cover and the quiz keep their own margins).
    private var sides: CGFloat {
        guard scene != nil else { return 26 }
        switch page {
        case .intro, .guess: return 26
        default: return 46
        }
    }

    /// Cream or near-black, whichever stands out more on the curtains' colour.
    private var onCurtain: Color {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        UIColor(accent).getRed(&r, green: &g, blue: &b, alpha: nil)
        func linear(_ c: CGFloat) -> CGFloat { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        let light = 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
        return light > 0.3 ? Color(hex: 0x1C0B08) : Color(hex: 0xFFE9B8)
    }

    /// Poster shown blurred behind the favourite-film and community pages.
    private var backdrop: UIImage? {
        switch page {
        case .topFilm: return stats.topRated?.poster.flatMap { posters[$0] }
        case .part(let place, .topFilm): return stats.places[place]?.topRated?.poster.flatMap { posters[$0] }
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
                StoryCoverLogo(size: ownMonth != nil ? 88 : 110, month: ownMonth)
                Text(name.isEmpty ? (ownMonth != nil ? stats.period.name : stats.period.title) : String(localized: "\(name)'s \(stats.period.name)"))
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .padding(.horizontal, 18)  // clear of the curtains
                Spacer()
            }
            // Higher on a month's cover: the Oscar and the Palme d'or stand taller than the monuments
            .padding(.bottom, ownMonth != nil && scene != nil ? 80 : 0)
        case .numbers: numbersPage(stats, title: stats.places.isEmpty ? nil : String(localized: "Your whole year"))
        case .topFilm: topFilmPage(stats, stats.places.isEmpty ? String(localized: "Your favourite") : String(localized: "Your favourite of the year"))
        case let .part(place, part):
            if let s = stats.places[place] { partPage(s, atHome: place == .home, part) }
        case .cinemas:
            VStack(spacing: scene != nil ? 12 : 18) {
                Spacer()
                Text("🍿").font(.system(size: scene != nil ? 52 : 70))
                if let top = stats.cinemas.first {
                    Text("Your cinema").font(.system(size: 22, weight: .medium, design: .serif)).opacity(0.9)
                    Text(top.name).font(.system(size: 30, weight: .heavy, design: .rounded)).multilineTextAlignment(.center)
                        .lineLimit(2).minimumScaleFactor(0.75).fixedSize(horizontal: false, vertical: true)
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
        case .genres: genresPage(stats, String(localized: "What you watched"))
        case .earlyBird:
            let big: CGFloat = scene != nil ? 42 : 52
            VStack(alignment: .leading, spacing: scene != nil ? 10 : 18) {
                Spacer()
                Text("Early bird").font(.system(size: 16, weight: .bold)).textCase(.uppercase).tracking(3)
                    .foregroundStyle(Color(hex: 0xFFD27A))
                if let e = stats.early {
                    Text(e.week == 0 ? String(localized: "You saw \(e.title) in its first week") : String(localized: "You saw \(e.title) early"))
                        .font(.system(size: scene != nil ? 26 : 30, weight: .heavy, design: .rounded))
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.weekEntries.grouped).font(.system(size: big, weight: .black, design: .rounded))
                            .foregroundStyle(Color(hex: 0xFFD27A)).minimumScaleFactor(0.5)
                        Text(e.week == 0 ? String(localized: "people in France saw it that week. You were one of them.")
                                         : String(localized: "people in France saw it the week you did."))
                            .font(.system(size: 17, weight: .medium)).opacity(0.9).fixedSize(horizontal: false, vertical: true)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "first \(e.pct)")).font(.system(size: big, weight: .black, design: .rounded))
                            .foregroundStyle(Color(hex: 0xFFD27A)).minimumScaleFactor(0.5)
                        Text(String(localized: "of the \(e.total.grouped) people who've seen it in France so far"))
                            .font(.system(size: 17, weight: .medium)).opacity(0.9).fixedSize(horizontal: false, vertical: true)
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
                    .frame(width: scene != nil ? 106 : 130, height: scene != nil ? 154 : 189)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(radius: 10)
                    Text(b.film.title).font(.system(size: scene != nil ? 22 : 26, weight: .bold, design: .serif)).multilineTextAlignment(.center).lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(StoryText.one(b.rating.average) + "★").font(.system(size: 40, weight: .black, design: .rounded))
                    Text(b.rating.count == 1 ? String(localized: "from 1 Sloth Cinema user") : String(localized: "from \(b.rating.count) Sloth Cinema users"))
                        .font(.system(size: 17, weight: .medium)).opacity(0.9)
                    if let mine = stats.films.first(where: { $0.id == b.film.id }) {
                        Text(mine.entry.value > 0 ? String(localized: "You gave it \(String(format: "%g", mine.entry.value))★") : String(localized: "You saw it too"))
                            .font(.subheadline.weight(.semibold)).opacity(0.85)
                    } else {
                        Text("Not seen yet: one for your list?").font(.subheadline.weight(.semibold)).opacity(0.85)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
                Spacer()
            }
        case .cast:
            CastStoryPage(title: String(localized: "The cast of your year"), caption: String(localized: "On the steps: their best-reviewed film"),
                          stars: stats.stars, faces: posters, onStage: scene != nil)
        case .bestFilm:
            BestFilmStoryPage(bests: stats.bests, pictures: posters, onStage: scene != nil)
        case .allStars:
            CastStoryPage(title: String(localized: "Your all-stars of the year"), caption: String(localized: "On the steps: the one you rated best"),
                          stars: stats.allStars, faces: posters, onStage: scene != nil)
        case .duo:
            if let duo = stats.duo { DuoStoryPage(duo: duo, faces: posters, onStage: scene != nil) }
        case .faces:
            if let wall = stats.faces { FacesStoryPage(wall: wall, faces: posters, onStage: scene != nil) }
        case .loyal:
            LoyalStoryPage(stars: stats.loyal, pictures: posters, onStage: scene != nil)
        case .studio:
            if let studios = stats.studios { StudioStoryPage(year: studios, posters: posters, onStage: scene != nil) }
        case .yearCounts:
            if let back = stats.back, let podium = back.podium {
                YearPodiumPage(podium: podium, year: back.now.year, line: back.countLine, posters: posters, onStage: scene != nil)
            } else if let back = stats.back {
                let most = Double(back.counted.map(\.count).max() ?? 1)
                YearBarsPage(title: String(localized: "Your films, year by year"),
                             bars: back.counted.map { ($0.year, Double($0.count) / most, "\($0.count)") }, line: back.countLine, onStage: scene != nil)
            }
        case .yearRatings:
            if let back = stats.back {
                YearBarsPage(title: String(localized: "Your ratings, year by year"),
                             bars: back.rated.map { ($0.year, ($0.average ?? 0) / 5, StoryText.one($0.average ?? 0) + "★") },
                             line: back.ratingLine ?? "", onStage: scene != nil)
            }
        case .changes:
            if let back = stats.back { ChangesPage(back: back, onStage: scene != nil) }
        case .everNumbers:
            if let ever = stats.ever { EverNumbersPage(ever: ever, onStage: scene != nil) }
        case .everCast:
            CastStoryPage(title: String(localized: "Your all-time cast"), caption: String(localized: "On the steps: their best-reviewed film"),
                          stars: stats.ever?.stars ?? [], faces: posters, onStage: scene != nil)
        case .everAllStars:
            CastStoryPage(title: String(localized: "Your all-time all-stars"), caption: String(localized: "On the steps: the one you rated best"),
                          stars: stats.ever?.allStars ?? [], faces: posters, onStage: scene != nil)
        case .everStudio:
            if let studios = stats.ever?.studios {
                StudioStoryPage(title: String(localized: "Your all-time studio"), year: studios, posters: posters, onStage: scene != nil)
            }
        case .everFilms:
            if let ever = stats.ever { EverFilmsPage(ever: ever, posters: posters, onStage: scene != nil) }
        case .words:
            StoryWordsPage(stats: stats, onStage: scene != nil)
        case .fact(let i):
            VStack(spacing: 20) {
                Spacer()
                Text("Fun fact").font(.system(size: 18, weight: .semibold)).textCase(.uppercase).tracking(3).opacity(0.85)
                Text(StoryText.keepLastWord(stats.facts.indices.contains(i) ? stats.facts[i] : ""))
                    .font(.system(size: scene != nil ? 25 : 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                Spacer()
            }
        case .months:
            let tall: CGFloat = scene != nil ? 150 : 200
            VStack(alignment: .leading, spacing: scene != nil ? 12 : 16) {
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
                                .frame(height: max(4, tall * CGFloat(m.count) / CGFloat(most)))
                            Text(D.fmt(String(format: "2026-%02d-01", m.month), "LLLLL")).font(.system(size: 11, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: tall + 40, alignment: .bottom)
                if let best = stats.months.first(where: { $0.count == most }), most >= 2 {
                    Text(String(localized: "Busiest month: \(D.fmt(String(format: "2026-%02d-01", best.month), "MMMM")), \(best.count) films"))
                        .font(.system(size: 18, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
            }
        case .guess:
            GuessStoryPage(period: stats.period)
        case .awards:
            AwardsStoryPage(period: stats.period)
        case .tournaments:
            TournamentsStoryPage(period: stats.period)
        case .recap:
            VStack(spacing: scene != nil ? 10 : 14) {
                Spacer(minLength: 0)
                Text(name.isEmpty ? stats.period.title : String(localized: "\(name)'s \(stats.period.name)"))
                    .font(.system(size: 26, weight: .heavy, design: .rounded)).multilineTextAlignment(.center)
                // Rows of three, centred; one or two films get bigger posters
                let shown = Array(stats.films.suffix(6).reversed())
                let width: CGFloat = scene != nil ? (shown.count == 1 ? 112 : shown.count == 2 ? 100 : 66) : (shown.count == 1 ? 150 : shown.count == 2 ? 120 : 80)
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

    private func heading(_ title: String) -> some View {
        Text(title).font(.system(size: 26, weight: .heavy, design: .rounded)).lineLimit(1).minimumScaleFactor(0.6)
    }

    /// The cinema's or the home's own version of the year's pages.
    @ViewBuilder
    private func partPage(_ s: StatsSummary, atHome: Bool, _ part: StoryPage.Part) -> some View {
        switch part {
        case .numbers:
            numbersPage(s, title: atHome ? "🛋️ " + String(localized: "At home") : "🍿 " + String(localized: "At the cinema"), atHome: atHome)
        case .topFilm:
            topFilmPage(s, atHome ? String(localized: "Your favourite at home") : String(localized: "Your favourite at the cinema"))
        case .genres:
            genresPage(s, atHome ? String(localized: "What you watched at home") : String(localized: "What you saw at the cinema"))
        case .cast:
            CastStoryPage(title: atHome ? String(localized: "Your cast at home") : String(localized: "Your cast at the cinema"),
                          caption: String(localized: "On the steps: their best-reviewed film"), stars: s.stars, faces: posters, onStage: scene != nil)
        case .studio:
            if let studios = s.studios {
                StudioStoryPage(title: atHome ? String(localized: "Your studio at home") : String(localized: "Your studio at the cinema"),
                                year: studios, posters: posters, onStage: scene != nil)
            }
        }
    }

    @ViewBuilder
    private func numbersPage(_ s: StatsSummary, title: String?, atHome: Bool = false) -> some View {
        // Films watched at home weren't all seen in the dark
        let sofa = atHome || !s.cinemaOnly
        let hour = atHome ? String(localized: "hour on the sofa") : sofa ? String(localized: "hour of films") : String(localized: "hour in the dark")
        let hours = atHome ? String(localized: "hours on the sofa") : sofa ? String(localized: "hours of films") : String(localized: "hours in the dark")
        // Smaller figures when four of them share the space above a landmark
        let rows = (title == nil ? 2 : 3) + (s.hours > 0 ? 1 : 0) + (s.planned > 0 && s.places.isEmpty ? 1 : 0) - (s.averageRating == nil ? 1 : 0)
        let tight = scene != nil && rows >= 4
        VStack(spacing: scene != nil ? 8 : 16) {
            Spacer()
            if let title { heading(title) }
            big("\(s.count)", s.count == 1 ? String(localized: "film watched") : String(localized: "films watched"), tight: tight)
            if !s.places.isEmpty {
                let parts = [s.places[.cinema].map { "🍿 " + String(localized: "\($0.count) at the cinema") },
                             s.places[.home].map { "🛋️ " + String(localized: "\($0.count) at home") }].compactMap { $0 }
                VStack(spacing: 1) {
                    Text(parts.joined(separator: " · "))
                        .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(Color(hex: 0xFFD27A))
                    if s.unplaced > 0 {
                        Text("\(s.unplaced) with no place entered").font(.system(size: 12, weight: .semibold)).opacity(0.85)
                    }
                }
                .lineLimit(1).minimumScaleFactor(0.7)
            }
            if s.hours > 0 { big("\(s.hours)", s.hours == 1 ? hour : hours, tight: tight) }
            if let a = s.averageRating { big(StoryText.one(a) + "★", String(localized: "your average rating"), tight: tight) }
            if s.planned > 0, s.places.isEmpty { big("+\(s.planned)", String(localized: "planned, still to see"), tight: tight) }
            Spacer()
        }
    }

    private func topFilmPage(_ s: StatsSummary, _ title: String) -> some View {
        VStack(spacing: scene != nil ? 9 : 12) {
            Spacer(minLength: 0)
            heading(title)
            if let top = s.topRated {
                poster(top, width: scene != nil ? 112 : 150)
                Text(top.title).font(.system(size: scene != nil && top.title.count > 20 ? 20 : 24, weight: .bold, design: .serif))
                    .multilineTextAlignment(.center).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                RatingStars(value: top.entry.value, size: 28)
                // The date and the cinema on lines of their own, so a long cinema name isn't cut
                VStack(spacing: 2) {
                    Text(String(localized: "Seen on \(D.fmt(top.entry.d, "d MMMM"))"))
                    if let cn = top.entry.cn?.nilIfEmpty { Text(cn).lineLimit(1).minimumScaleFactor(0.8) }
                }
                .font(.system(size: 15, weight: .medium)).opacity(0.85).multilineTextAlignment(.center)
            } else {
                Text("Rate the films you watch to find out 😉").multilineTextAlignment(.center)
            }
            Spacer(minLength: 0)
        }
    }

    private func genresPage(_ s: StatsSummary, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: scene != nil ? 13 : 18) {
            Spacer(minLength: 0)
            heading(title)
            let top = Array(s.categories.prefix(5))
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
    }

    private func big(_ value: String, _ label: String, tight: Bool = false) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: tight ? 44 : 58, weight: .black, design: .rounded)).minimumScaleFactor(0.5)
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
    @State private var facade: [Image] = []
    @State private var scenery = false
    @State private var choosing = false
    @State private var quizURL: URL?
    @State private var quizCount = 0
    @State private var showQuiz = false
    @State private var quizClosed = false

    private var stats: StatsSummary { store.statsKept(period) }

    /// The pages a period's story shows, in order.
    static func pages(_ s: StatsSummary) -> [StoryPage] {
        let period = s.period
        var out: [StoryPage] = [.intro]
        // A year with both: the cinema first, then home, then the two together. A page that would say the same thing
        // for the whole year is left to the whole year.
        for place in [WatchPlace.cinema, .home] {
            guard let p = s.places[place] else { continue }
            out.append(.part(place, .numbers))
            if p.topRated != nil { out.append(.part(place, .topFilm)) }
            if place == .cinema {
                if s.early != nil { out.append(.earlyBird) }
                if !s.cinemas.isEmpty { out.append(.cinemas) }
            }
            if p.categories.count > 1, p.categories.map(\.count) != s.categories.map(\.count) { out.append(.part(place, .genres)) }
            if !p.stars.isEmpty, p.stars != s.stars { out.append(.part(place, .cast)) }
            if let studios = p.studios, studios != s.studios { out.append(.part(place, .studio)) }
        }
        let split = !s.places.isEmpty
        out.append(.numbers)
        if s.count > 0 {
            out.append(.topFilm)
            if s.early != nil, !split { out.append(.earlyBird) }
            if (s.buddies.first?.count ?? 0) >= 2 { out.append(.buddy) }
            if !split { out.append(.cinemas) }
            if s.categories.count > 1 { out.append(.genres) }
            if !s.stars.isEmpty { out.append(.cast) }
            if !s.bests.isEmpty { out.append(.bestFilm) }
            if !s.allStars.isEmpty { out.append(.allStars) }
            if s.duo != nil { out.append(.duo) }
            if s.faces != nil { out.append(.faces) }
            if !s.loyal.isEmpty { out.append(.loyal) }
            if s.studios != nil { out.append(.studio) }
            // Your words, once at least two films have some
            let described = s.films.filter { !($0.entry.k ?? []).isEmpty }.count
            let words = described >= 2 && !s.words.isEmpty
            if words { out.append(.words) }
            if case .month = period {} else if s.count > 2 { out.append(.months) }
            for i in s.facts.indices.filter({ s.facts[$0] != s.early?.text && !s.facts[$0].contains("🍿") && !(words && s.wordFacts.contains(s.facts[$0])) }).prefix(3) {
                out.append(.fact(i))
            }
            if s.communityBest != nil { out.append(.community) }
            out.append(.recap)
        }
        if Guess.shared.summary(month: period.prefix.isEmpty ? nil : period.prefix).played > 0 {
            out.insert(.guess, at: out.last == .recap ? out.count - 1 : out.count)
        }
        // The César (February) or the Oscars (March), and both in the year: your picks and your score
        if !period.prefix.isEmpty, !Awards.shared.played(in: period.prefix).isEmpty {
            out.insert(.awards, at: out.last == .recap ? out.count - 1 : out.count)
        }
        // Private tournaments that ended in the month or the year: how you finished, and the podium
        if !period.prefix.isEmpty, !Tournaments.shared.results(in: period.prefix).isEmpty {
            out.insert(.tournaments, at: out.last == .recap ? out.count - 1 : out.count)
        }
        // The year is told: how it compares with the ones before
        if s.count > 0, let back = s.back {
            out.append(.yearCounts)
            if back.ratingLine != nil { out.append(.yearRatings) }
            if back.changes.count >= 2 { out.append(.changes) }
        }
        // Then everything you've watched
        if s.count > 0, let ever = s.ever {
            out.append(.everNumbers)
            if !ever.stars.isEmpty { out.append(.everCast) }
            if !ever.allStars.isEmpty { out.append(.everAllStars) }
            if ever.studios != nil { out.append(.everStudio) }
            if ever.top.count >= 3 { out.append(.everFilms) }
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
                        card(i, pages, s)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .padding(.horizontal, 22)
                            .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .id(period.id)  // another period opens on its cover, wherever you were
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
                        .tint(StoryInk.gold)
                        .accessibilityLabel("Close")
                }
                ToolbarItem(placement: .principal) {
                    Button { choosing = true } label: {
                        HStack(spacing: 4) {
                            Text(period.title).font(.headline)
                            Image(systemName: "chevron.down").font(.caption.weight(.bold))
                        }
                    }
                    .tint(StoryInk.gold)
                    .accessibilityLabel("Choose another month or year")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { scenery = true } label: { Image(systemName: "building.columns") }
                        .tint(StoryInk.gold)
                        .accessibilityLabel("Scenery")
                }
                ToolbarItem(placement: .confirmationAction) {
                    if images.indices.contains(page) {
                        ShareLink(item: images[page], preview: SharePreview(Text(period.title), image: images[page])) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .tint(StoryInk.gold)
                        .accessibilityLabel("Share this card")
                    }
                }
            }
            .toolbarBackground(.black, for: .navigationBar)
            // The year's last card ends with the quiz for friends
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
                guard pages.indices.contains(p), pages[p] == .recap else {
                    if showQuiz { withAnimation(.spring) { showQuiz = false } }  // on to the all-time pages
                    return
                }
                guard quizURL != nil, !quizClosed else { return }
                Task {
                    try? await Task.sleep(for: .seconds(1.2))
                    if page == p { withAnimation(.spring) { showQuiz = true } }
                }
            }
            .sheet(isPresented: $choosing) {
                PeriodListView(selected: Binding(get: { period }, set: { if $0 != period { page = 0 }; period = $0 })).environment(store)
            }
            .sheet(isPresented: $scenery, onDismiss: { Task { await prepare() } }) {
                ScenerySettingsView()
            }
            .task(id: period.id) { await prepare() }
            // Opened right after launch: the older films and the ones at home arrive a moment later, with their posters
            .onChange(of: [store.history.count, store.home.count]) { _, _ in Task { await prepare(again: true) } }
        }
        .environment(\.colorScheme, .dark)
    }

    /// A period's first page as a still picture.
    @MainActor
    static func cover(_ period: StatsPeriod, store: Store, name: String) -> UIImage? {
        let s = store.stats(period), pages = pages(s)
        var c = StoryCard(page: .intro, stats: s, name: name, posters: [:], accent: Theme.shared.color, deep: Theme.shared.deep)
        c.scene = StoryScenery.scenes(pages, s)[0]
        c.still = true
        let r = ImageRenderer(content: c.frame(width: 360, height: 640).environment(\.colorScheme, .dark))
        r.scale = 3
        return r.uiImage
    }

    private func card(_ i: Int, _ pages: [StoryPage], _ s: StatsSummary) -> StoryCard {
        var c = StoryCard(page: pages[i], stats: s, name: userName, posters: posters, accent: Theme.shared.color, deep: Theme.shared.deep)
        c.scene = StoryScenery.scenes(pages, s)[i]
        c.facade = facade
        c.index = i
        return c
    }

    /// Loads the posters, then draws each card as a 1080 × 1920 picture for sharing.
    @MainActor
    private func prepare(again: Bool = false) async {
        if !again {
            page = 0
            images = []
            showQuiz = false
            quizClosed = false
        }
        let s = stats
        quizCount = store.quizQuestions(s).count
        quizURL = store.quizLink(s, name: userName)
        // With the shared database: a short link (quiz.html?k=abc1234) instead of the whole quiz in the link
        if FirebaseConfig.isSet, let code = quizURL?.fragment,
           let key = await Community.shared.shortQuiz(code) {
            quizURL = URL(string: Store.quizWeb + "?k=" + key + (Community.shared.myId.map { "&o=" + $0 } ?? ""))
        }
        let portraits = Set(s.portraits.compactMap(\.face))
        let urls = Set(s.films.compactMap { $0.poster } + [s.communityBest?.film.poster].compactMap { $0 } + s.olderPosters + portraits).subtracting(posters.keys)
        // A few at a time: each change draws the pages again
        var loaded: [String: UIImage] = [:]
        for u in urls {
            // The poster cache keeps files on disk, so the story still has its posters offline
            if let img = await PosterCache.shared.image(u) {
                if portraits.contains(u) { await FaceFinder.find(u, in: img) }
                loaded[u] = img
                if loaded.count == 12 { posters.merge(loaded) { $1 }; loaded = [:] }
            }
        }
        if !loaded.isEmpty { posters.merge(loaded) { $1 } }
        if let c = s.cinemas.first?.name { facade = await store.facadePosters(at: c) }
        var out: [Image] = []
        let pages = Self.pages(s)
        for i in pages.indices {
            var picture = card(i, pages, s)
            picture.still = true
            let renderer = ImageRenderer(content: picture.frame(width: 360, height: 640).environment(\.colorScheme, .dark))
            renderer.scale = 3
            if let ui = renderer.uiImage { out.append(Image(uiImage: ui)) }
            // Swipes go through between two pictures
            try? await Task.sleep(for: .milliseconds(20))
        }
        // Another period chosen meanwhile has its own pictures on the way
        if s.period == period { images = out }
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
        let n = store.watched(p).count
        return Button {
            selected = p
            dismiss()
        } label: {
            HStack {
                Text(p.title).foregroundStyle(.primary)
                Spacer()
                Text(n == 1 ? String(localized: "1 film") : String(localized: "\(n) films")).foregroundStyle(Color.secondary)
                if p == selected { Image(systemName: "checkmark").foregroundStyle(Color.themeInk) }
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
                if let a = stats.averageRating { LabeledContent("Average rating", value: String(format: "%.1f ★", locale: StoryText.locale, a)) }
                if stats.planned > 0 { LabeledContent("Planned, still to see", value: "\(stats.planned)") }
                if let t = stats.topRated { LabeledContent("Favourite", value: t.title) }
                if let c = stats.cinemas.first { LabeledContent("Your cinema", value: c.name) }
                if let b = stats.buddies.first { LabeledContent("Best cinema buddy", value: "\(b.name) · \(b.count)") }
                if let g = stats.genres.first { LabeledContent("Favourite genre", value: g.name) }
                if let w = stats.words.first { LabeledContent("Your word", value: "\(FilmWord.label(w.name)) · \(w.count)") }
                if let w = stats.weekdays.first, stats.count >= 3 {
                    LabeledContent("Your cinema day", value: D.fmtCap(D.addDays("2026-11-29", w.day - 1), "EEEE"))
                }
            } header: {
                Text(stats.period.title)
            } footer: {
                Text("Every film you've marked as watched. The figures update as soon as you add, change or remove one.")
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
                    Text("Films seen in this period. Tap a name for all their films.")
                }
            }
            if stats.words.count >= 2 {
                Section {
                    ForEach(Array(stats.words.prefix(6).enumerated()), id: \.offset) { _, w in
                        LabeledContent(FilmWord.label(w.name), value: w.count == 1 ? String(localized: "1 film") : String(localized: "\(w.count) films"))
                    }
                } header: {
                    Text("In your words")
                } footer: {
                    Text("The words you picked after rating your films.")
                }
            }
            StatsMoreSections(stats: stats)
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
                case .numbers, .everNumbers, .part(_, .numbers):
                    LinearGradient(colors: [Color(hex: 0x1C2E66), Color(hex: 0x0A1030), Color(hex: 0x03040C)], startPoint: .top, endPoint: .bottom)
                    StoryStars(size: s)
                    Text("#").font(.system(size: s.width * 1.1, weight: .black, design: .rounded))
                        .foregroundStyle(.white.opacity(0.05)).rotationEffect(.degrees(-12)).offset(x: s.width * 0.25, y: s.height * 0.12)
                case .topFilm, .part(_, .topFilm):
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
                case .genres, .part(_, .genres):
                    LinearGradient(colors: [Color(hex: 0x14807A), Color(hex: 0x063A37), Color(hex: 0x021413)], startPoint: .topLeading, endPoint: .bottom)
                    Stripes().stroke(.white.opacity(0.06), lineWidth: 14)
                case .cast, .bestFilm, .allStars, .duo, .faces, .loyal, .studio, .everCast, .everAllStars, .everStudio, .everFilms, .part(_, .cast), .part(_, .studio):
                    LinearGradient(colors: [Color(hex: 0x7A1230), Color(hex: 0x33081F), Color(hex: 0x0D0209)], startPoint: .top, endPoint: .bottom)
                    RadialGradient(colors: [Color(hex: 0xFFD27A).opacity(0.35), .clear], center: .init(x: 0.5, y: 0.35), startRadius: 0, endRadius: s.width * 0.8)
                case .words:
                    LinearGradient(colors: [Color(hex: 0xC2410C), Color(hex: 0x7A1F3D), Color(hex: 0x200818)], startPoint: .topLeading, endPoint: .bottom)
                    Text("Aa").font(.system(size: s.width * 0.8, weight: .black, design: .serif))
                        .foregroundStyle(.white.opacity(0.06)).rotationEffect(.degrees(-10)).offset(x: s.width * 0.22, y: s.height * 0.28)
                case .fact:
                    LinearGradient(colors: [Color(hex: 0x4B2BB0), Color(hex: 0x1D0F4A), Color(hex: 0x0A0520)], startPoint: .top, endPoint: .bottom)
                    Text("?").font(.system(size: s.width * 1.2, weight: .black, design: .rounded))
                        .foregroundStyle(.white.opacity(0.07)).rotationEffect(.degrees(14)).offset(x: s.width * 0.28, y: -s.height * 0.18)
                    Text("“").font(.system(size: s.width * 0.9, weight: .black, design: .serif))
                        .foregroundStyle(.white.opacity(0.06)).offset(x: -s.width * 0.25, y: s.height * 0.3)
                case .months, .yearCounts, .yearRatings, .changes:
                    LinearGradient(colors: [Color(hex: 0x1D4FA0), Color(hex: 0x0A1F45), Color(hex: 0x040A18)], startPoint: .top, endPoint: .bottom)
                    CalendarGrid(columns: 7, rows: 10).stroke(.white.opacity(0.06), lineWidth: 1)
                case .guess:
                    LinearGradient(colors: [Color(hex: 0x3A2A08), Color(hex: 0x16110A), .black], startPoint: .top, endPoint: .bottom)
                    GuessTiles(size: s)
                case .awards:
                    LinearGradient(colors: [Color(hex: 0x6E0E1C), Color(hex: 0x2B1A08), .black], startPoint: .top, endPoint: .bottom)
                    AwardsLights(cesar: false, still: true)
                case .tournaments:
                    LinearGradient(colors: [Color(hex: 0x3B2A6E), Color(hex: 0x16102E), .black], startPoint: .top, endPoint: .bottom)
                    AwardsLights(cesar: true, still: true)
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
            if let early = earlyLine(s) {
                Text(early).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if leader {
                LeaderStoryBlock(prefix: period.prefix)
            } else if let top = s.averageTop, top <= 50 {
                Text(String(localized: "Top \(top) % of Sloth Cinema players on average"))
                    .font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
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

    /// How often you were among the first players to find the film, on the day it came out.
    private func earlyLine(_ s: Guess.Summary) -> String? {
        let n = Guess.earlyPlaces
        if s.firstFinds > 0 && s.earlyFinds > s.firstFinds {
            return String(localized: "🐓 First to find it \(s.firstFinds)×, among the first \(n) \(s.earlyFinds)×")
        }
        if s.firstFinds > 0 {
            return s.firstFinds == 1 ? String(localized: "🐓 First Sloth Cinema player to find it once")
                                     : String(localized: "🐓 First Sloth Cinema player to find it \(s.firstFinds) times")
        }
        if s.earlyFinds > 0 {
            return s.earlyFinds == 1 ? String(localized: "🐓 Among the first \(n) players to find it once")
                                     : String(localized: "🐓 Among the first \(n) players to find it \(s.earlyFinds) times")
        }
        return nil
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
        let demoWords: [[String]?] = [["funny", "feelgood"], ["moving", "masterpiece", "beautiful", "tearjerker"], nil, ["slow", "boring"],
                                      ["funny"], ["gripping", "epic"], ["weird", "Wes-Andersonesque"], nil, ["funny", "clever"]]
        let step = max(1, pool.count / 26)
        var out: [String: SeenEntry] = [:]
        for (n, f) in stride(from: 0, to: pool.count, by: step).map({ pool[$0] }).prefix(26).enumerated() {
            let offset = [0, 3, 0, 9, 14, 1, 6, 21][n % 8]
            let d = min(D.addDays(f.date, offset), today)
            out[f.id] = SeenEntry(d: d, r: [4, 5, 3, 2, 4, 5, 1, 3, 4][n % 9], t: nil, fd: f.date, c: f.category.rawValue,
                                  dir: nil, o: nil, orig: nil, cn: names.isEmpty ? nil : names[[0, 0, 1, 2, 0, 3, 1, 4, 5][n % 9] % names.count],
                                  h: n % 4 == 1, w: buddies[n % buddies.count].isEmpty ? nil : buddies[n % buddies.count],
                                  k: demoWords[n % demoWords.count])
        }
        seen = out
    }
}

/// SLOTH_DUMP_STORY=1: draws every story page of this year and last month to Documents/story/*.png.
@MainActor
enum StoryDump {
    static func run(_ store: Store) async {
        guard ProcessInfo.processInfo.environment["SLOTH_DUMP_STORY"] == "1" else { return }
        // The studios need the home catalogue, which takes a few seconds to load
        let asked = ProcessInfo.processInfo.environment["SLOTH_DUMP_PAGES"] ?? "studio"
        for _ in 0..<100 where asked.lowercased().contains("studio") && store.home.isEmpty || store.history.isEmpty { try? await Task.sleep(for: .milliseconds(500)) }
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("story", isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let c = D.cal.dateComponents([.year, .month], from: Date())
        let y = c.year ?? 2026, m = c.month ?? 1
        let name = ProcessInfo.processInfo.environment["SLOTH_DEMO_NAME"] ?? (UserDefaults.standard.string(forKey: "userName") ?? "")
        let env = ProcessInfo.processInfo.environment
        // SLOTH_DUMP_PAGES=intro,numbers: only these pages; SLOTH_DUMP_SEASONS=1: the year, then each of its twelve months
        let only = Set((env["SLOTH_DUMP_PAGES"] ?? "").split(separator: ",").map(String.init))
        let months = env["SLOTH_DUMP_SEASONS"] == "1" ? Array(1...12) : [max(1, m - 1)]
        for period in [StatsPeriod.year(y)] + months.map({ .month(y, $0) }) {
            let s = store.stats(period)
            var posters: [String: UIImage] = [:]
            let portraits = Set(s.portraits.compactMap(\.face))
            for u in Set(s.films.compactMap { $0.poster } + [s.communityBest?.film.poster].compactMap { $0 } + s.olderPosters + portraits) {
                if let img = await PosterCache.shared.image(u) {
                    if portraits.contains(u) { await FaceFinder.find(u, in: img) }
                    posters[u] = img
                }
            }
            let facade = await store.facadePosters(at: s.cinemas.first?.name ?? "")
            let allPages = StoryView.pages(s)
            for (i, p) in allPages.enumerated() {
              let label = p.label
              if !only.isEmpty && !only.contains(label) { continue }
                var card = StoryCard(page: p, stats: s, name: name, posters: posters, accent: Theme.shared.color, deep: Theme.shared.deep)
                card.scene = StoryScenery.scenes(allPages, s)[i]
                card.facade = facade
                card.index = i
                card.still = true
                let r = ImageRenderer(content: card.frame(width: 360, height: 640).environment(\.colorScheme, .dark))
                r.scale = 3
                if let data = r.uiImage?.pngData() {
                    let file = String(format: "%@-%02d-%@", period.id, i, label) + ".png"
                    try? data.write(to: dir.appendingPathComponent(file))
                }
            }
        }
        try? Data().write(to: dir.appendingPathComponent("done"))
    }
}
#endif


// MARK: - Scenery for the story: which landmark behind which page

/// Your choice of scenery for the story: the landmarks you like, in order, shuffled, or always the same one.
/// A month's story opens on that month's own scene; your cinema stands behind the cinema page.
enum StoryScenery {
    enum Mode: String, CaseIterable, Identifiable {
        case order, random, one
        var id: String { rawValue }
        var label: LocalizedStringKey {
            switch self {
            case .order: return "In order"
            case .random: return "Shuffled"
            case .one: return "Always the same"
            }
        }
    }

    static var mode: Mode { Mode(rawValue: UserDefaults.standard.string(forKey: "storySceneryMode") ?? "") ?? .order }
    /// The landmarks you picked (all of Paris when you haven't chosen).
    static var chosen: [Landmark] {
        let raw = UserDefaults.standard.string(forKey: "storyLandmarks") ?? ""
        let list = raw.split(separator: ",").compactMap { Landmark(rawValue: String($0)) }
        return list.isEmpty ? Landmark.paris : list
    }
    static var favourite: Landmark { Landmark(rawValue: UserDefaults.standard.string(forKey: "storyLandmark") ?? "") ?? .eiffel }

    /// Each month's own scene: New Year on the Champs-Élysées, Montmartre for Valentine's, the Oscars, the Tuileries
    /// in bloom, Cannes, music at the Opéra, 14 July at the Bastille, the Seine in summer, back to school in the
    /// Latin Quarter, gargoyles for Halloween, 11 November at Les Invalides, Christmas at the Eiffel Tower.
    static func monthScene(_ month: Int) -> SceneKind {
        let all: [SceneKind] = [.landmark(.arc), .landmark(.sacreCoeur), .oscars, .landmark(.louvre), .cannes, .landmark(.opera),
                                .landmark(.bastille), .landmark(.pontNeuf), .landmark(.pantheon), .landmark(.notreDame),
                                .landmark(.invalides), .landmark(.eiffel)]
        return all[(month - 1) % 12]
    }

    static func scenes(_ pages: [StoryPage], _ s: StatsSummary) -> [SceneKind] {
        var list: [Landmark]
        switch mode {
        case .one: list = [favourite]
        case .order:
            list = chosen
            // Each month starts from its own monument (unless you left it out) and goes on from there, so the pages
            // of two months in a row stand in front of different ones. March and May open on a festival instead.
            if case let .month(_, m) = s.period {
                var first = m == 3 ? Landmark.orsay : .grandPalais
                if case let .landmark(l) = monthScene(m) { first = l }
                if let i = list.firstIndex(of: first) { list = Array(list[i...] + list[..<i]) }
            }
        case .random:
            // Shuffled the same way every time for the same period, so a picture matches what you saw
            var seed = UInt64(truncatingIfNeeded: s.period.id.hashValue == 0 ? 1 : s.period.id.unicodeScalars.reduce(7) { $0 &* 31 &+ Int($1.value) })
            list = chosen
            for i in stride(from: list.count - 1, to: 0, by: -1) {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                list.swapAt(i, Int(seed >> 33) % (i + 1))
            }
        }
        var next = 0
        return pages.map { p in
            switch p {
            case .cinemas:
                if let c = s.cinemas.first { return .cinema(c.name) }
            case .community, .awards, .tournaments:
                return .oscars
            case .intro:
                // March opens on the Oscars, May on Cannes
                if case let .month(_, m) = s.period, m == 3 || m == 5 { return monthScene(m) }
            default: break
            }
            defer { next += 1 }
            return .landmark(list[next % list.count])
        }
    }
}

/// Choosing the story's scenery: which landmarks, and in what order.
struct ScenerySettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("storySceneryMode") private var mode = StoryScenery.Mode.order.rawValue
    @AppStorage("storyLandmarks") private var picked = ""
    @AppStorage("storyLandmark") private var favourite = Landmark.eiffel.rawValue

    private var set: Set<String> {
        let s = Set(picked.split(separator: ",").map(String.init))
        return s.isEmpty ? Set(Landmark.paris.map(\.rawValue)) : s
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Landmarks", selection: $mode) {
                        ForEach(StoryScenery.Mode.allCases) { Text($0.label).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text("In order, each month opens on its own monument: the Arc de Triomphe in January, the Eiffel Tower in December… March opens on the Oscars, May on the Cannes Festival. Your cinema stands behind the cinema page.")
                }
                Section(mode == StoryScenery.Mode.one.rawValue ? "Your landmark" : "Your landmarks") {
                    ForEach(Landmark.paris) { l in
                        Button {
                            if mode == StoryScenery.Mode.one.rawValue { favourite = l.rawValue; return }
                            var s = set
                            if s.contains(l.rawValue) { if s.count > 1 { s.remove(l.rawValue) } } else { s.insert(l.rawValue) }
                            picked = Landmark.paris.map(\.rawValue).filter { s.contains($0) }.joined(separator: ",")
                        } label: {
                            HStack(spacing: 12) {
                                LandmarkView(landmark: l, color: Color.theme)
                                    .frame(width: 44, height: 36)
                                Text(l.name).foregroundStyle(.primary)
                                Spacer()
                                let on = mode == StoryScenery.Mode.one.rawValue ? favourite == l.rawValue : set.contains(l.rawValue)
                                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(on ? Color.themeInk : .secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Scenery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

// MARK: - Handwritten notes on the story pages

/// A few words written by hand on some pages, as you'd add them yourself on Instagram: a marker headline,
/// a pen comment, an arrow, a circle, and your signature on the last page. The words come from your figures.
struct StoryNotes: View {
    let page: StoryPage
    let stats: StatsSummary
    let name: String
    let ink: StoryInk

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height, k = w / 360
            ZStack {
                switch page {
                case .intro:
                    // Up between the garland and the logo, clear of every landmark
                    let birthday: Bool = { if case let .month(_, m) = stats.period { return m == StoryAnimal.birthdayMonth } else { return false } }()
                    pen(birthday ? "happy birthday!" : "grab the popcorn 🍿", w * 0.38, h * 0.175, k, angle: -5)
                case .numbers where !stats.places.isEmpty:
                    // Its title and its two counts take the room: one note, above them
                    HandNote(text: numbersHeadline, hand: .marker, size: 17 * k, color: ink.headline, angle: -5, underline: true)
                        .frame(width: w * 0.5, alignment: .leading).position(x: w * 0.4, y: h * 0.135)
                case .numbers:
                    // Both start just inside the left curtain, whatever their length; a long one is written smaller
                    HandNote(text: numbersHeadline, hand: .marker, size: (numbersHeadline.count > 12 ? 18 : 23) * k, color: ink.headline, angle: -6, underline: true)
                        .frame(width: w * 0.5, alignment: .leading).position(x: w * 0.4, y: h * 0.16)
                    if stats.hours >= 10, stats.planned == 0 {
                        HandNote(text: String(localized: "that's a lot\nof popcorn 🍿"), hand: .pen, size: 17 * k, color: ink.comment, angle: -6)
                            .frame(width: w * 0.5, alignment: .leading).position(x: w * 0.36, y: h * 0.395)
                    }
                case .topFilm:
                    if let top = stats.topRated {
                        marker(top.entry.value >= 5 ? "10/10!" : top.entry.value >= 4 ? "loved it ♥" : "my pick!", w * 0.205, h * 0.3, k * 0.85, angle: -10)
                        arrow(CGPoint(x: w * 0.17, y: h * 0.33), CGPoint(x: w * 0.31, y: h * 0.39), k, ink.headline, bend: 0.35)
                    }
                case .cinemas:
                    // (a single visit doesn't make it a home)
                    if let top = stats.cinemas.first, top.count >= 3 {
                        pen("my second\nhome 🏠", w * 0.72, h * 0.25, k * 0.85, angle: 6)
                    }
                case .earlyBird:
                    pen("ahead of\nthe crowd 🐦", w * 0.7, h * 0.16, k * 0.85, angle: 5)
                case .buddy:
                    pen("thanks for coming 🫶", w * 0.62, h * 0.72, k, angle: -5)
                case .recap:
                    if name.isEmpty {
                        pen("see you at the cinema!", w * 0.6, h * 0.7, k, angle: -5)
                    } else {
                        // Its right edge kept inside the curtains, however long the name
                        HandSignature(name: name, color: ink.headline, size: 22 * k)
                            .frame(width: w * 0.74, alignment: .trailing)
                            .position(x: w * 0.5, y: h * 0.7)
                    }
                default:
                    EmptyView()
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var numbersHeadline: String {
        switch stats.count {
        case 100...: return String(localized: "cinema addict!")
        case 50..<100: return String(localized: "impressive!")
        case 20..<50: return String(localized: "not bad!")
        default: return String(localized: "every film counts")
        }
    }

    private func marker(_ t: String, _ x: CGFloat, _ y: CGFloat, _ k: CGFloat, angle: Double, underline: Bool = false) -> some View {
        HandNote(text: String(localized: String.LocalizationValue(t)), hand: .marker, size: 23 * k, color: ink.headline, angle: angle, underline: underline)
            .position(x: x, y: y)
    }

    private func pen(_ t: String, _ x: CGFloat, _ y: CGFloat, _ k: CGFloat, angle: Double) -> some View {
        HandNote(text: String(localized: String.LocalizationValue(t)), hand: .pen, size: 20 * k, color: ink.comment, angle: angle)
            .position(x: x, y: y)
    }

    private func arrow(_ a: CGPoint, _ b: CGPoint, _ k: CGFloat, _ c: Color, bend: CGFloat) -> some View {
        HandArrow(from: a, to: b, bend: bend)
            .stroke(c, style: StrokeStyle(lineWidth: 2.6 * k, lineCap: .round, lineJoin: .round))
            .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
    }
}
