import SwiftUI

// MARK: - Film of the day: find a well-known film (1975 on) from what your guesses share with it.
// You propose any film; each guess tells you whether the mystery film is older or newer, longer or
// shorter, and which genres, director, actors and countries the two have in common.

/// One film the game knows, from guess-films.json (built from Wikidata by scripts/guess_films.py).
struct GuessFilm: Decodable, Identifiable, Hashable {
    let id: String          // Wikidata id, e.g. "Q189600"
    let t: String           // French title
    let e: String           // English title
    let y: Int              // year
    let m: Int?             // minutes
    let g: [String]         // genre keys (see GuessGenre)
    let d: [String]         // directors
    let c: [String]         // main cast, top billing first
    let k: [String]         // country ids (see GuessCatalog.countries)
    let p: Int              // fame: how many Wikipedias have a page on it
    let i: String?          // AlloCiné poster
    let r: Double?          // AlloCiné press rating, out of 5
    let a: Double?          // AlloCiné audience rating, out of 5
    let b: Int?             // worldwide box office, US dollars
    let n: Int?             // admissions in France (films from the app's own listings)
    let w: [String]?        // big awards: "palme", "oscar", "cesar", "bear"

    /// A film from Sloth Cinema's own listings (its id is the app's film id), not from Wikidata.
    var fromListings: Bool { id.contains("_") }

    var title: String { D.isFrench ? t : e }
    /// The title in the other language, when it differs.
    var otherTitle: String? { let o = D.isFrench ? e : t; return o.folded == title.folded ? nil : o }
    var search: String { (t + " " + e).folded }
}

struct GuessCatalog: Decodable {
    /// Film #1's day; film n is `daily[(n - 1) % daily.count]`.
    let start: String
    let daily: [String]
    let films: [GuessFilm]
    /// Country id: [French name, English name].
    let countries: [String: [String]]
}

enum GuessGenre {
    static func label(_ key: String) -> String {
        switch key {
        case "drama": return String(localized: "Drama")
        case "comedy": return String(localized: "Comedy")
        case "action": return String(localized: "Action")
        case "adventure": return String(localized: "Adventure")
        case "thriller": return String(localized: "Thriller")
        case "horror": return String(localized: "Horror")
        case "scifi": return String(localized: "Science fiction")
        case "fantasy": return String(localized: "Fantasy")
        case "animation": return String(localized: "Animation")
        case "romance": return String(localized: "Romance")
        case "crime": return String(localized: "Crime")
        case "war": return String(localized: "War")
        case "western": return String(localized: "Western")
        case "musical": return String(localized: "Musical")
        case "documentary": return String(localized: "Documentary")
        case "family": return String(localized: "Family")
        case "mystery": return String(localized: "Mystery")
        case "biopic": return String(localized: "Biopic")
        case "history": return String(localized: "Historical")
        case "sport": return String(localized: "Sport")
        case "superhero": return String(localized: "Superhero")
        default: return key.capitalized
        }
    }
}

/// One day's game, kept on the phone (and in the backup).
struct GuessGame: Codable, Equatable {
    var guesses: [String] = []
    /// nil while playing; true found, false gave up.
    var won: Bool?
    /// The day it ended (to count games played in a month).
    var ended: String?
    /// Your rank among Sloth Cinema players that day, as "top x %", once known.
    var top: Int?
    var players: Int?

    var tries: Int { guesses.count }
    var finished: Bool { won != nil }
}

/// How a guess compares with the mystery film.
struct GuessClue {
    enum Number { case same, up, down }
    let year: Number
    let yearClose: Bool
    let minutes: Number?
    let minutesClose: Bool
    let genres: Set<String>
    let directors: Set<String>
    let cast: [String]
    let countries: Set<String>
    /// Worldwide box office and audience rating, when both films have one.
    let boxOffice: Number?
    let boxOfficeClose: Bool
    let audience: Number?
    let audienceClose: Bool
    let isAnswer: Bool

    init(_ g: GuessFilm, answer a: GuessFilm) {
        func cmp(_ x: Int, _ y: Int) -> Number { x == y ? .same : (y > x ? .up : .down) }
        year = cmp(g.y, a.y)
        yearClose = abs(g.y - a.y) <= 3
        if let gm = g.m, let am = a.m {
            minutes = cmp(gm, am)
            minutesClose = abs(gm - am) <= 10
        } else {
            minutes = nil
            minutesClose = false
        }
        genres = Set(g.g).intersection(a.g)
        directors = Set(g.d).intersection(a.d)
        cast = g.c.filter { a.c.contains($0) }
        countries = Set(g.k).intersection(a.k)
        if let gb = g.b, let ab = a.b {
            // the same within 5 %, close within a factor of 1.5
            boxOffice = abs(Double(gb - ab)) <= 0.05 * Double(ab) ? .same : (ab > gb ? .up : .down)
            boxOfficeClose = Double(max(gb, ab)) <= 1.5 * Double(min(gb, ab))
        } else {
            boxOffice = nil
            boxOfficeClose = false
        }
        if let ga = g.a, let aa = a.a {
            audience = abs(ga - aa) < 0.05 ? .same : (aa > ga ? .up : .down)
            audienceClose = abs(ga - aa) <= 0.3
        } else {
            audience = nil
            audienceClose = false
        }
        isAnswer = g.id == a.id
    }

    /// One emoji line for sharing: year, length, genres, director, cast.
    var emoji: String {
        if isAnswer { return "🟩🟩🟩🟩🟩" }
        func num(_ n: Number?, _ close: Bool) -> String { n == .same ? "🟩" : (close ? "🟨" : "⬜️") }
        let parts = [num(year, yearClose), num(minutes, minutesClose),
                     genres.isEmpty ? "⬜️" : "🟨", directors.isEmpty ? "⬜️" : "🟩",
                     cast.isEmpty ? "⬜️" : (cast.count > 1 ? "🟩" : "🟨")]
        return parts.joined()
    }
}

/// What all your guesses so far tell you about the mystery film.
struct GuessKnowledge {
    var yearMin = 1975, yearMax: Int
    var yearExact: Int?
    var minMin: Int?, minMax: Int?
    var minExact: Int?
    var genres: [String] = []
    var notGenres: [String] = []
    var directors: [String] = []
    var cast: [String] = []
    var countries: [String] = []

    init(guesses: [GuessFilm], answer a: GuessFilm, lastYear: Int) {
        yearMax = lastYear
        var gIn = Set<String>(), gOut = Set<String>()
        for g in guesses {
            if g.y == a.y { yearExact = a.y } else if g.y < a.y { yearMin = max(yearMin, g.y + 1) } else { yearMax = min(yearMax, g.y - 1) }
            if let gm = g.m, let am = a.m {
                if gm == am { minExact = am } else if gm < am { minMin = max(minMin ?? 0, gm + 1) } else { minMax = min(minMax ?? 999, gm - 1) }
            }
            for x in g.g { if a.g.contains(x) { gIn.insert(x) } else { gOut.insert(x) } }
            for x in g.d where a.d.contains(x) && !directors.contains(x) { directors.append(x) }
            for x in g.c where a.c.contains(x) && !cast.contains(x) { cast.append(x) }
            for x in g.k where a.k.contains(x) && !countries.contains(x) { countries.append(x) }
        }
        genres = a.g.filter { gIn.contains($0) }
        notGenres = gOut.sorted()
    }

    var isEmpty: Bool {
        yearExact == nil && yearMin == 1975 && minMin == nil && minMax == nil && minExact == nil
            && genres.isEmpty && notGenres.isEmpty && directors.isEmpty && cast.isEmpty && countries.isEmpty
    }
}

/// A badge for the film of the day.
struct GuessBadge: Identifiable {
    let id: String
    let emoji: String
    let title: String
    let detail: String
    let earned: Bool
}

@Observable @MainActor
final class Guess {
    static let shared = Guess()

    private(set) var catalog: GuessCatalog?
    private(set) var byId: [String: GuessFilm] = [:]
    private(set) var games: [String: GuessGame] = [:]
    /// Badges you earned but haven't been shown yet.
    var newBadges: [GuessBadge] = []

    private let gamesKey = "guessGames"
    private let seenBadgesKey = "guessBadgesSeen"
    static let reminderKey = "guessReminder"
    static let reminderTimeKey = "guessReminderTime"   // minutes after midnight

    init() {
        if let s = UserDefaults.standard.string(forKey: gamesKey), let d = s.data(using: .utf8),
           let g = try? JSONDecoder().decode([String: GuessGame].self, from: d) {
            games = g
        }
        // The latest downloaded list, else the one shipped with the app
        for url in [Self.cacheURL, Bundle.main.url(forResource: "guess-films", withExtension: "json")].compactMap({ $0 }) {
            if let data = try? Data(contentsOf: url), use(data) { break }
        }
    }

    /// Where the downloaded list is kept.
    private static var cacheURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("guess-films.json")
    }
    static let remoteURL = URL(string: "https://raw.githubusercontent.com/\(Feed.repo)/main/data/guess-films.json")!
    private var lastRefresh: Date?

    @discardableResult
    private func use(_ data: Data) -> Bool {
        guard let c = try? JSONDecoder().decode(GuessCatalog.self, from: data), !c.daily.isEmpty else { return false }
        catalog = c
        byId = Dictionary(c.films.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return true
    }

    /// Downloads the latest list (new films join it every week), at most every 6 hours.
    func refresh() async {
        if let last = lastRefresh, Date().timeIntervalSince(last) < 6 * 3600 { return }
        lastRefresh = Date()
        guard let (data, resp) = try? await URLSession.shared.data(from: Self.remoteURL),
              (resp as? HTTPURLResponse)?.statusCode == 200, use(data) else { return }
        try? data.write(to: Self.cacheURL, options: .atomic)
    }

    /// Posters of the films you guessed, and of the answers you've already found or seen.
    var offlinePosterURLs: [String] {
        var urls: [String] = []
        for (day, g) in games {
            urls += g.guesses.compactMap { byId[$0]?.i }
            if g.finished, let p = answer(day)?.i { urls.append(p) }
        }
        return urls
    }

    // MARK: Days

    var start: String { catalog?.start ?? "2026-11-01" }

    /// Film #n for a day (1 on the first day).
    func number(_ day: String) -> Int { (D.daysBetween(start, day) ?? 0) + 1 }

    func answer(_ day: String) -> GuessFilm? {
        guard let c = catalog, !c.daily.isEmpty else { return nil }
        let n = max(0, number(day) - 1)
        return byId[c.daily[n % c.daily.count]]
    }

    /// Every day you can play, today first.
    var days: [String] {
        let n = number(D.today)
        guard n >= 1 else { return [D.today] }
        return (0..<n).map { D.addDays(D.today, -$0) }
    }

    func country(_ id: String) -> String {
        guard let names = catalog?.countries[id], names.count == 2 else { return id }
        return D.isFrench ? names[0] : names[1]
    }

    // MARK: Playing

    func game(_ day: String) -> GuessGame { games[day] ?? GuessGame() }

    /// Films matching what you typed, best-known first, leaving out the ones you already tried.
    func suggestions(_ text: String, excluding: [String]) -> [GuessFilm] {
        let q = text.trimmingCharacters(in: .whitespaces).folded
        guard q.count >= 2, let films = catalog?.films else { return [] }
        let words = q.split(separator: " ").map(String.init)
        let skip = Set(excluding)
        let hits = films.filter { f in !skip.contains(f.id) && words.allSatisfy { f.search.contains($0) } }
        return hits.sorted { a, b in
            let ap = a.title.folded.hasPrefix(q) || a.otherTitle?.folded.hasPrefix(q) == true
            let bp = b.title.folded.hasPrefix(q) || b.otherTitle?.folded.hasPrefix(q) == true
            return ap != bp ? ap : a.p > b.p
        }.prefix(8).map { $0 }
    }

    /// Adds a guess; returns true when it's the film.
    @discardableResult
    func play(_ film: GuessFilm, day: String) -> Bool {
        var g = game(day)
        guard !g.finished, !g.guesses.contains(film.id), let a = answer(day) else { return false }
        g.guesses.append(film.id)
        let found = film.id == a.id
        if found { g.won = true; g.ended = D.today }
        save(day, g)
        if found { finished(day) }
        return found
    }

    func giveUp(_ day: String) {
        var g = game(day)
        guard !g.finished else { return }
        g.won = false
        g.ended = D.today
        save(day, g)
        finished(day)
    }

    private func save(_ day: String, _ g: GuessGame) {
        games[day] = g
        if let d = try? JSONEncoder().encode(games), let s = String(data: d, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: gamesKey)
        }
    }

    private func finished(_ day: String) {
        checkBadges()
        scheduleReminders()
        Task { await refreshRank(day, post: true) }
    }

    // MARK: Sloth Cinema players

    /// Shares your result (tries, or 0 when you gave up) and reads everyone's to place you.
    func refreshRank(_ day: String, post: Bool = false) async {
        let g = game(day)
        guard g.finished else { return }
        if post { await Community.shared.postGuess(day: day, tries: g.won == true ? g.tries : 0) }
        guard let all = await Community.shared.guessResults(day: day), !all.isEmpty else { return }
        var updated = game(day)
        updated.players = all.count
        if g.won == true {
            // Top x %: the share of players who did at least as well as you.
            let better = all.filter { $0 > 0 && $0 < g.tries }.count
            updated.top = max(1, Int((Double(better + 1) / Double(all.count) * 100).rounded(.up)))
        }
        if updated != g {
            save(day, updated)
            checkBadges()
        }
    }

    // MARK: Stats

    struct Summary {
        var played = 0, won = 0
        var averageTries: Double?
        var best: Int?
        var averageTop: Int?
        var distribution: [Int: Int] = [:]   // tries (7 = 7 or more) → games
    }

    /// Games that ended in a month ("2026-12"), or all of them.
    func summary(month: String?) -> Summary {
        let list = games.values.filter { g in g.finished && (month == nil || g.ended?.hasPrefix(month!) == true) }
        var s = Summary()
        s.played = list.count
        let wins = list.filter { $0.won == true }
        s.won = wins.count
        if !wins.isEmpty {
            s.averageTries = Double(wins.map(\.tries).reduce(0, +)) / Double(wins.count)
            s.best = wins.map(\.tries).min()
            for w in wins { s.distribution[min(w.tries, 7), default: 0] += 1 }
        }
        let tops = wins.compactMap(\.top)
        if !tops.isEmpty { s.averageTop = Int((Double(tops.reduce(0, +)) / Double(tops.count)).rounded()) }
        return s
    }

    /// Days in a row you found the film of the day, up to today (or yesterday, while today is still open).
    var streak: Int {
        var day = game(D.today).won == true ? D.today : D.addDays(D.today, -1)
        var n = 0
        while games[day]?.won == true && games[day]?.ended == day {
            n += 1
            day = D.addDays(day, -1)
        }
        return n
    }

    var bestStreak: Int {
        let days = games.filter { $0.value.won == true && $0.value.ended == $0.key }.keys.sorted()
        var best = 0, run = 0
        var prev: String?
        for d in days {
            run = (prev.map { D.addDays($0, 1) == d } ?? false) ? run + 1 : 1
            best = max(best, run)
            prev = d
        }
        return best
    }

    // MARK: Badges

    var badges: [GuessBadge] {
        let all = games.values.filter(\.finished)
        let wins = all.filter { $0.won == true }
        let monthly = Dictionary(grouping: all.compactMap(\.ended), by: { String($0.prefix(7)) }).values.map(\.count).max() ?? 0
        let pastDays = games.filter { $0.value.finished && $0.value.ended != $0.key }.count
        let streak = bestStreak
        func b(_ id: String, _ emoji: String, _ title: String, _ detail: String, _ ok: Bool) -> GuessBadge {
            GuessBadge(id: id, emoji: emoji, title: title, detail: detail, earned: ok)
        }
        return [
            b("first", "🎬", String(localized: "First find"), String(localized: "Find your first film of the day"), !wins.isEmpty),
            b("quick", "⚡️", String(localized: "Quick eye"), String(localized: "Find a film in 3 tries or fewer"), wins.contains { $0.tries <= 3 }),
            b("bullseye", "🎯", String(localized: "Bullseye"), String(localized: "Find a film on the first try"), wins.contains { $0.tries == 1 }),
            b("top10", "🏅", String(localized: "Top 10 %"), String(localized: "Finish in the top 10 % of Sloth Cinema players"), wins.contains { ($0.top ?? 100) <= 10 && ($0.players ?? 0) >= 5 }),
            b("streak3", "🔥", String(localized: "On a roll"), String(localized: "Find the film 3 days in a row"), streak >= 3),
            b("streak7", "📅", String(localized: "Week of cinema"), String(localized: "Find the film 7 days in a row"), streak >= 7),
            b("streak30", "🌕", String(localized: "Month of cinema"), String(localized: "Find the film 30 days in a row"), streak >= 30),
            b("regular", "🍿", String(localized: "Regular"), String(localized: "Play 20 films in one month"), monthly >= 20),
            b("archive", "⏪", String(localized: "Time traveller"), String(localized: "Play 10 past days"), pastDays >= 10),
            b("wins10", "🎟️", String(localized: "10 films found"), String(localized: "Find 10 films of the day"), wins.count >= 10),
            b("wins50", "🏆", String(localized: "50 films found"), String(localized: "Find 50 films of the day"), wins.count >= 50),
            b("wins100", "👑", String(localized: "100 films found"), String(localized: "Find 100 films of the day"), wins.count >= 100),
        ]
    }

    private func checkBadges() {
        var seen = Set(UserDefaults.standard.stringArray(forKey: seenBadgesKey) ?? [])
        let fresh = badges.filter { $0.earned && !seen.contains($0.id) }
        guard !fresh.isEmpty else { return }
        for b in fresh { seen.insert(b.id) }
        UserDefaults.standard.set(seen.sorted(), forKey: seenBadgesKey)
        newBadges.append(contentsOf: fresh)
    }

    // MARK: Reminders

    static var reminderOn: Bool { UserDefaults.standard.object(forKey: reminderKey) as? Bool ?? true }
    static var reminderMinutes: Int { UserDefaults.standard.object(forKey: reminderTimeKey) as? Int ?? 10 * 60 }

    /// One notification a day for the next two weeks, except days already played.
    func scheduleReminders() {
        guard catalog != nil else { return }
        var items: [(day: String, number: Int)] = []
        if Guess.reminderOn {
            for i in 0..<14 {
                let day = D.addDays(D.today, i)
                if game(day).finished { continue }
                items.append((day, number(day)))
            }
        }
        Notifier.shared.scheduleGuess(items, minutes: Guess.reminderMinutes)
    }

    /// The text to share once a game is over.
    func shareText(_ day: String) -> String? {
        let g = game(day)
        guard g.finished, let a = answer(day) else { return nil }
        let lines = g.guesses.compactMap { byId[$0] }.map { GuessClue($0, answer: a).emoji }
        var shown = lines.suffix(8).joined(separator: "\n")
        if lines.count > 8 { shown = "…\n" + shown }
        let head = g.won == true
            ? String(localized: "🦥 Sloth Cinema · Film #\(number(day)): found in \(g.tries) tries")
            : String(localized: "🦥 Sloth Cinema · Film #\(number(day)): not found this time")
        return head + "\n" + shown
    }
}
