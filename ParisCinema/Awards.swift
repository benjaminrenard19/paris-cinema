import SwiftUI

// MARK: - Awards season: the César and the Oscars
//
// data/awards.json (scripts/awards.py) lists the season's two ceremonies: dates, every category's nominees,
// the winners once known, and each nominated film with its app film, poster and where to watch it in France.
// The app downloads it from GitHub, keeps a copy, and starts from the one in the app.
//
// From the César nominations to the César night, then to the Oscars night, the Films page's stage is
// themed (AwardsStage.swift) and opens a calendar with a door a day (AwardsCalendar.swift).
// Your picks (AwardsBallot.swift) stay on the phone and, for your friends, in ballots/<your id>/<ceremony>
// (AwardsFriends.swift).

struct AwardsFile: Codable {
    var format: Int
    var updatedAt: String?
    var ceremonies: [Ceremony]
}

struct Ceremony: Codable, Identifiable, Hashable {
    let key: String
    let kind: String
    let number: Int
    let year: Int
    let nominations: String?
    let date: String?
    let start: String?
    let announced: Bool
    let calendarFrom: String?
    let calendarTo: String?
    let categories: [AwardCategory]
    let films: [String: AwardFilm]
    /// Fun facts about this season's nominees, from data/awards-facts.json (the doors' other third).
    let facts: [AwardFact]
    /// The calendar's days, first to last (the last is the ceremony). Worked out once, when the file is read:
    /// every door asks for them, and building them each time froze the calendar for a second.
    let calendarDays: [String]
    /// Nominated film ids, most nominations first (the doors' spotlights).
    let filmOrder: [String]

    private enum CodingKeys: String, CodingKey {
        case key, kind, number, year, nominations, date, start, announced, calendarFrom, calendarTo, categories, films, facts
    }

    init(from decoder: Decoder) throws {
        let k = try decoder.container(keyedBy: CodingKeys.self)
        key = try k.decode(String.self, forKey: .key)
        kind = try k.decode(String.self, forKey: .kind)
        number = try k.decode(Int.self, forKey: .number)
        year = try k.decode(Int.self, forKey: .year)
        nominations = try k.decodeIfPresent(String.self, forKey: .nominations)
        date = try k.decodeIfPresent(String.self, forKey: .date)
        start = try k.decodeIfPresent(String.self, forKey: .start)
        announced = try k.decode(Bool.self, forKey: .announced)
        calendarFrom = try k.decodeIfPresent(String.self, forKey: .calendarFrom)
        calendarTo = try k.decodeIfPresent(String.self, forKey: .calendarTo)
        categories = try k.decode([AwardCategory].self, forKey: .categories)
        films = try k.decode([String: AwardFilm].self, forKey: .films)
        facts = (try? k.decodeIfPresent([AwardFact].self, forKey: .facts)) ?? []
        calendarDays = Self.days(from: calendarFrom, to: calendarTo)
        filmOrder = films.sorted { $0.value.nominations != $1.value.nominations ? $0.value.nominations > $1.value.nominations
                                                                                : $0.value.title < $1.value.title }.map(\.key)
    }

    private static func days(from: String?, to: String?) -> [String] {
        guard let from, let to, from <= to else { return [] }
        var out: [String] = [], d = from
        while d <= to && out.count < 60 { out.append(d); d = D.addDays(d, 1) }
        return out
    }

    var id: String { key }
    var isCesar: Bool { kind == "cesar" }

    /// "César 2027", "Oscars 2027".
    var name: String { (isCesar ? "César " : "Oscars ") + String(year) }
    /// "the César", "the Oscars", for sentences.
    var shortName: String { isCesar ? String(localized: "the César") : String(localized: "the Oscars") }
    /// "52nd César", "99th Oscars".
    var numbered: String {
        D.isFrench ? "\(number)e cérémonie des " + (isCesar ? "César" : "Oscars")
                   : "\(number.ordinal) " + (isCesar ? "César Awards" : "Academy Awards")
    }

    private static let iso = ISO8601DateFormatter()

    /// When the ballot closes: the start of the show.
    var startDate: Date? {
        if let s = start, let d = Self.iso.date(from: s) { return d }
        return date.flatMap { D.date($0) }.flatMap { D.cal.date(byAdding: .hour, value: 21, to: $0) }
    }

    var locked: Bool {
        #if DEBUG
        if let l = ProcessInfo.processInfo.environment["SLOTH_AWARDS_LOCKED"] { return l == "1" }
        #endif
        return startDate.map { Date() >= $0 } ?? false
    }

    var winnersKnown: Int { categories.filter { $0.winner != nil }.count }
    /// Every winner is in.
    var finished: Bool { !categories.isEmpty && winnersKnown == categories.count }

    func film(_ id: String?) -> AwardFilm? { id.flatMap { films[$0] } }

    /// Nominated films, most nominations first.
    var filmsByNominations: [(id: String, film: AwardFilm)] {
        filmOrder.compactMap { id in films[id].map { (id, $0) } }
    }

    /// The categories a film is nominated in.
    func categories(of filmId: String) -> [AwardCategory] {
        categories.filter { c in c.nominees.contains { $0.film == filmId } }
    }

}

struct AwardCategory: Codable, Identifiable, Hashable {
    let id: String
    let en: String
    let fr: String
    let nominees: [Nominee]

    var name: String { D.isFrench ? fr : en }
    var winner: Nominee? { nominees.first { $0.winner == true } }
    /// A category that names people (actors, directors, writers…) rather than films.
    var namesPeople: Bool { nominees.contains { $0.who != nil } }
}

struct Nominee: Codable, Hashable, Identifiable {
    let film: String?
    let who: String?
    let whoAlt: String?
    let winner: Bool?
    let sources: Int
    /// The people behind it, with a portrait: the actor or director named, or a best film's producers.
    let faces: [AwardFace]?

    /// The same nominee whatever the order of the list.
    var id: String { (film ?? "") + "|" + (who ?? "") }
    var won: Bool { winner == true }
    /// Who, in the app's language when the other Wikipedia writes it differently (a song's title, say).
    func person(_ c: Ceremony) -> String? {
        guard let w = who else { return nil }
        let mainIsFrench = c.isCesar
        if let alt = whoAlt, D.isFrench != mainIsFrench { return alt }
        return w
    }
    /// The line shown for a nominee: the person and the film, or the film alone.
    func title(_ c: Ceremony) -> String {
        person(c) ?? c.film(film)?.title ?? "?"
    }
    func subtitle(_ c: Ceremony) -> String? {
        person(c) != nil ? c.film(film)?.title : nil
    }
}

/// A nominated person's name and portrait (Wikimedia Commons).
struct AwardFace: Codable, Hashable {
    let n: String
    let p: String?
}

struct AwardFilm: Codable, Hashable {
    let fr: String?
    let en: String?
    let year: Int?
    let nominations: Int
    let wins: Int?
    let app: String?
    let poster: String?
    let ac: Int?
    let imdb: String?
    let watch: [WatchOffer]?
    let justwatch: String?

    var title: String { (D.isFrench ? fr ?? en : en ?? fr) ?? "?" }
}

/// Where to watch a film in France: a platform, and how (subscription, free, rent, buy).
struct WatchOffer: Codable, Hashable, Identifiable {
    let name: String
    let type: String
    let url: String?
    var id: String { name + type }

    var kind: String {
        switch type {
        case "sub": return String(localized: "subscription")
        case "free": return String(localized: "free")
        case "rent": return String(localized: "rent")
        default: return String(localized: "buy")
        }
    }
}

extension Int {
    /// 1st, 2nd, 52nd (English only; French writes 52e).
    var ordinal: String {
        let n = self % 100
        let suffix = (11...13).contains(n) ? "th" : [1: "st", 2: "nd", 3: "rd"][self % 10] ?? "th"
        return "\(self)\(suffix)"
    }
}

// MARK: - Your picks

/// Your picks for one category: who will win (●) and who should (♥), by nominee id.
struct AwardPick: Codable, Hashable {
    var will: String?
    var should: String?
    var isEmpty: Bool { will == nil && should == nil }
}

/// A ballot: category id → your picks.
typealias Ballot = [String: AwardPick]

/// How a ballot did: right "will win" picks out of the winners known.
struct BallotScore: Hashable {
    let right: Int
    let known: Int
    let picked: Int
    let total: Int
    /// Your heart agreed with the winner.
    let heart: Int
    var ratio: Double { known > 0 ? Double(right) / Double(known) : 0 }
}

extension Ceremony {
    func score(_ b: Ballot) -> BallotScore {
        var right = 0, known = 0, heart = 0
        for c in categories {
            guard let w = c.winner else { continue }
            known += 1
            if b[c.id]?.will == w.id { right += 1 }
            if b[c.id]?.should == w.id { heart += 1 }
        }
        return BallotScore(right: right, known: known, picked: categories.filter { b[$0.id]?.will != nil }.count,
                           total: categories.count, heart: heart)
    }
}

// MARK: - The season

@Observable @MainActor
final class Awards {
    static let shared = Awards()
    static let url = URL(string: "https://raw.githubusercontent.com/\(Feed.repo)/main/data/awards.json")!

    private(set) var ceremonies: [Ceremony] = []
    private(set) var updatedAt: String?
    /// Your ballots: ceremony key → ballot.
    private(set) var ballots: [String: Ballot] = [:]
    /// The calendars' opened doors: "cesar-2027" → door numbers.
    private(set) var opened: [String: Set<Int>] = [:]
    @ObservationIgnored private var lastFetch: Date?

    private var docsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("awards.json")
    }

    init() {
        let d = UserDefaults.standard
        if let s = d.string(forKey: "awardsBallots"), let data = s.data(using: .utf8),
           let b = try? JSONDecoder().decode([String: Ballot].self, from: data) { ballots = b }
        if let o = d.dictionary(forKey: "awardsOpened") as? [String: [Int]] { opened = o.mapValues(Set.init) }
        load()
    }

    /// The file on the phone (downloaded before), or the one in the app. Debug: SLOTH_AWARDS_FILE=/path/awards.json.
    private func load() {
        var sources: [URL] = [docsURL]
        #if DEBUG
        if let p = ProcessInfo.processInfo.environment["SLOTH_AWARDS_FILE"] { sources = [URL(fileURLWithPath: p)] }
        #endif
        if let b = Bundle.main.url(forResource: "awards", withExtension: "json") { sources.append(b) }
        for u in sources {
            if let data = try? Data(contentsOf: u), let f = try? JSONDecoder().decode(AwardsFile.self, from: data) {
                apply(f)
                break
            }
        }
        #if DEBUG
        // SLOTH_DUMP_DOORS=1: what's behind every door, in the console
        if ProcessInfo.processInfo.environment["SLOTH_DUMP_DOORS"] == "1" {
            for c in ceremonies {
                print("DOORS \(c.key):", (1...max(1, c.calendarDays.count)).map { n -> String in
                    switch c.door(n) {
                    case .spotlight(let id): return "\(n):FILM[\(c.film(id)?.title ?? id)]"
                    case .fact(let i): return "\(n):" + (i < AwardFact.all(cesar: c.isCesar).count ? "HIST" : "NOMINEE") + "#\(i)"
                    case .ballot: return "\(n):BALLOT"
                    case .night: return "\(n):NIGHT"
                    }
                }.joined(separator: " "))
            }
        }
        #endif
    }

    private func apply(_ f: AwardsFile) {
        // Whatever comes in, only newer lists replace the ones on the phone
        if let mine = updatedAt, let theirs = f.updatedAt, theirs < mine, !ceremonies.isEmpty { return }
        ceremonies = f.ceremonies
        updatedAt = f.updatedAt
    }

    /// Downloads the latest list (nominees, winners), at most every 20 minutes unless forced.
    func refresh(force: Bool = false) async {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SLOTH_AWARDS_FILE"] != nil { return }
        #endif
        if !force, let l = lastFetch, Date().timeIntervalSince(l) < 1200 { return }
        lastFetch = Date()
        var req = URLRequest(url: Self.url)
        req.cachePolicy = .reloadIgnoringLocalCacheData
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let f = try? JSONDecoder().decode(AwardsFile.self, from: data) else { return }
        let before = ceremonies.map(\.winnersKnown)
        apply(f)
        try? data.write(to: docsURL, options: .atomic)
        scheduleNotifications()
        if before != ceremonies.map(\.winnersKnown) { await AwardsFriends.shared.publishAll() }
    }

    func ceremony(_ key: String) -> Ceremony? { ceremonies.first { $0.key == key } }

    // MARK: Which ceremony is on stage

    /// The ceremony whose calendar runs today, and today's door (1 is the first day).
    /// Debug: SLOTH_AWARDS=cesar:12 or oscars:17 (door 12 of the César, the Oscars night).
    var today: (ceremony: Ceremony, door: Int)? {
        #if DEBUG
        if let v = ProcessInfo.processInfo.environment["SLOTH_AWARDS"] {
            let parts = v.split(separator: ":")
            if let c = ceremonies.first(where: { $0.kind == String(parts[0]) }) {
                let n = parts.count > 1 ? Int(parts[1]) ?? 1 : 1
                return (c, min(max(1, n), max(1, c.calendarDays.count)))
            }
        }
        if ProcessInfo.processInfo.environment["SLOTH_ADVENT_DAY"] != nil || ProcessInfo.processInfo.environment["SLOTH_HALLOWEEN"] != nil { return nil }
        #endif
        let t = D.today
        for c in ceremonies {
            if let i = c.calendarDays.firstIndex(of: t) { return (c, i + 1) }
        }
        return nil
    }

    /// The ceremony to show outside the calendar (the ballot from Settings, the recaps): the next one, or the last one.
    var featured: Ceremony? {
        if let t = today { return t.ceremony }
        let t = D.today
        return ceremonies.filter { $0.announced && ($0.date ?? "") >= t }.min { ($0.date ?? "") < ($1.date ?? "") }
            ?? ceremonies.filter(\.announced).max { ($0.date ?? "") < ($1.date ?? "") }
    }

    // MARK: The red-carpet arrival

    /// Ceremonies whose arrival you've watched.
    @ObservationIgnored private var premieresSeen = Set(UserDefaults.standard.stringArray(forKey: "awardsPremieres") ?? [])

    /// The ceremony whose red-carpet arrival (AwardsPremiere.swift) opens the app: once, while its calendar runs,
    /// as long as you haven't made a pick. Debug: SLOTH_PREMIERE=1 shows it whatever.
    var premiereDue: Ceremony? {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SLOTH_PREMIERE"] == "1" { return today?.ceremony ?? featured }
        #endif
        guard let c = today?.ceremony, c.announced, !c.categories.isEmpty, !c.locked,
              ballot(c).isEmpty, !premieresSeen.contains(c.key) else { return nil }
        return c
    }

    func premiereSeen(_ c: Ceremony) {
        premieresSeen.insert(c.key)
        UserDefaults.standard.set(premieresSeen.sorted(), forKey: "awardsPremieres")
    }

    // MARK: Doors

    func isOpen(_ c: Ceremony, _ door: Int) -> Bool { opened[c.key]?.contains(door) == true }

    func open(_ c: Ceremony, _ door: Int) {
        guard !isOpen(c, door) else { return }
        opened[c.key, default: []].insert(door)
        UserDefaults.standard.set(opened.mapValues { Array($0).sorted() }, forKey: "awardsOpened")
    }

    // MARK: Ballots

    func ballot(_ c: Ceremony) -> Ballot { ballots[c.key] ?? [:] }

    /// ● will win: tap again to take it back.
    func pickWill(_ c: Ceremony, _ cat: AwardCategory, _ n: Nominee) {
        guard !c.locked else { return }
        var b = ballot(c)
        var p = b[cat.id] ?? AwardPick()
        p.will = p.will == n.id ? nil : n.id
        b[cat.id] = p.isEmpty ? nil : p
        save(c, b)
    }

    /// ♥ should win: tap again to take it back.
    func pickShould(_ c: Ceremony, _ cat: AwardCategory, _ n: Nominee) {
        guard !c.locked else { return }
        var b = ballot(c)
        var p = b[cat.id] ?? AwardPick()
        p.should = p.should == n.id ? nil : n.id
        b[cat.id] = p.isEmpty ? nil : p
        save(c, b)
    }

    private func save(_ c: Ceremony, _ b: Ballot) {
        ballots[c.key] = b.isEmpty ? nil : b
        if let data = try? JSONEncoder().encode(ballots), let s = String(data: data, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: "awardsBallots")
        }
        AwardsFriends.shared.publishSoon(c)
    }

    /// Replaces your ballots (from a backup).
    func restore(_ b: [String: Ballot]) {
        ballots = b
        if let data = try? JSONEncoder().encode(b), let s = String(data: data, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: "awardsBallots")
        }
    }

    /// Ceremonies you filled a ballot for, whose night falls in a period ("2027-02", "2027").
    func played(in prefix: String) -> [Ceremony] {
        ceremonies.filter { ($0.date ?? "").hasPrefix(prefix) && !(ballots[$0.key] ?? [:]).isEmpty }
    }

    // MARK: Notifications

    /// Nomination day (check the list), the day before the night (fill your ballot), the morning after (your score).
    func scheduleNotifications() {
        var items: [(id: String, at: Date, title: String, body: String, key: String)] = []
        for c in ceremonies {
            if let n = c.nominations, let day = D.date(n), let at = D.cal.date(byAdding: .hour, value: 18, to: day) {
                items.append(("awards-nom-" + c.key, at,
                              c.isCesar ? String(localized: "🏆 The César nominations are out") : String(localized: "🏆 The Oscar nominations are out"),
                              String(localized: "Check the list, then make your picks for every prize before your friends do."), c.key))
            }
            if let s = c.startDate {
                let eve = s.addingTimeInterval(-26 * 3600)
                let hour = s.addingTimeInterval(-3600)
                let picked = ballot(c).values.filter { $0.will != nil }.count
                let left = c.categories.count - picked
                if left > 0 || c.categories.isEmpty {
                    items.append(("awards-eve-" + c.key, eve,
                                  String(localized: "🎟️ \(c.name): tomorrow night"),
                                  String(localized: "Your ballot locks when the show starts. Who will win, who should?"), c.key))
                }
                items.append(("awards-hour-" + c.key, hour,
                              String(localized: "⏳ One hour before \(c.shortName)"),
                              String(localized: "Last call for your picks: the ballot locks when the show starts."), c.key))
                if let after = D.cal.date(bySettingHour: 9, minute: 30, second: 0, of: s.addingTimeInterval(12 * 3600)) {
                    items.append(("awards-after-" + c.key, after,
                                  String(localized: "🏆 \(c.name): the results"),
                                  String(localized: "See your score and how your friends did."), c.key))
                }
            }
        }
        Notifier.shared.scheduleAwards(items.filter { $0.at > Date() })
    }
}
