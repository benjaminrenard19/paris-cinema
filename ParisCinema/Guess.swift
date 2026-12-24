import SwiftUI

// MARK: - Film of the day: find a well-known film (1975 on, animated films 1937 on) from what your guesses share with it.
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
    let c: [String]         // every well-known actor in it, best-known first
    let k: [String]         // country ids (see GuessCatalog.countries)
    let p: Int              // fame: how many Wikipedias have a page on it
    let i: String?          // AlloCiné poster
    let r: Double?          // AlloCiné press rating, out of 5
    let a: Double?          // AlloCiné audience rating, out of 5
    let b: Int?             // worldwide box office, US dollars
    let n: Int?             // admissions in France (films from the app's own listings)
    let w: [String]?        // big awards: "palme", "oscar", "cesar", "bear"
    let l: [String]?        // original languages, as codes ("en", "fr")
    let s: String?          // plot summary in English, title hidden (planned answers only)
    let sf: String?         // the same in French

    /// A film from Sloth Cinema's own listings (its id is the app's film id), not from Wikidata.
    var fromListings: Bool { id.contains("_") }

    var title: String { D.isFrench ? t : e }
    /// The title in the other language, when it differs.
    var otherTitle: String? { let o = D.isFrench ? e : t; return o.folded == title.folded ? nil : o }
    var search: String { (t + " " + e).folded }
    /// The plot summary in the app's language, else the other one.
    var synopsis: String? { D.isFrench ? (sf ?? s) : (s ?? sf) }

    /// Its countries' English names, so a language gets the right flag (English → 🇺🇸 for an American film).
    @MainActor var countryNames: [String] { k.compactMap { Guess.shared.catalog?.countries[$0]?.last } }
    @MainActor func language(_ code: String) -> String { "\(Languages.flag(code, countries: countryNames)) \(Languages.name(code))" }
}

struct GuessCatalog: Decodable {
    /// Film #1's day; film n is `daily[(n - 1) % daily.count]`.
    let start: String
    let daily: [String]
    let films: [GuessFilm]
    /// When the list was made ("2026-12-10T20:30"): an older download never replaces a newer list.
    let built: String?
    /// Country id: [French name, English name].
    let countries: [String: [String]]
    /// Days whose film was replaced after people had played them → when ("2026-12-20T12:00"): the games
    /// already played those days (and their points) are dropped, so everyone plays the new film.
    let resets: [String: String]?
    /// Actor's name → TMDB portrait, without the "/" and ".jpg" around it, or a whole address (Wikimedia Commons).
    let faces: [String: String]?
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
    /// Your place among the Sloth Cinema players who found it on the day (1 = first), and how many found it so far.
    var order: Int?
    var finders: Int?
    /// How many times you asked for help before giving up: a clue, a second one, then the synopsis. Clues are kept as shown.
    var help: Int?
    var clue: String?
    /// What the clue gave away, so "What you know" counts it: "g:drama", "d:Name", "c:Name", "k:Q30", "l:en", "y",
    /// "y:2021-2023", "y:1994-1994" (the year itself), "m:100-119" (minutes), "t:M" (its title's first letter), "w:oscar".
    var clueKey: String?
    /// The second clue, the same way.
    var clue2: String?
    var clueKey2: String?
    /// Played together with a friend (FilmDuo.swift): their name. No points, no ranking.
    var with: String?

    var tries: Int { guesses.count }
    var finished: Bool { won != nil }
    var clueKeys: [String] { [clueKey, clueKey2].compactMap { $0 } }
    /// Help beyond the clues is the synopsis (games from before the second clue have it at 2).
    var sawSynopsis: Bool { (help ?? 0) > [clue, clue2].compactMap { $0 }.count }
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
    let languages: Set<String>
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
        languages = Set(g.l ?? []).intersection(a.l ?? [])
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

/// What all your guesses so far tell you about the mystery film: everything a guess row shows, put together.
struct GuessKnowledge {
    /// The oldest year a film of the day can have: Snow White (1937), as animated films count from then.
    static let firstYear = 1937
    var yearMin = GuessKnowledge.firstYear, yearMax: Int
    var yearExact: Int?
    var minMin: Int?, minMax: Int?
    var minExact: Int?
    var genres: [String] = []
    var notGenres: [String] = []
    var directors: [String] = [], notDirectors: [String] = []
    var cast: [String] = [], notCast: [String] = []
    var countries: [String] = [], notCountries: [String] = []
    var languages: [String] = [], notLanguages: [String] = []
    /// Box office and audience rating: above the first, below the second, or the exact value once a guess matched it.
    var boxMin: Int?, boxMax: Int?, boxExact: Int?
    var audMin: Double?, audMax: Double?, audExact: Double?
    let answer: GuessFilm
    /// The guesses it was worked out from, in the order they were played.
    let guesses: [GuessFilm]

    init(guesses: [GuessFilm], answer a: GuessFilm, lastYear: Int, clueKeys: [String] = []) {
        answer = a
        self.guesses = guesses
        yearMax = lastYear
        var gIn = Set<String>(), gOut = Set<String>()
        func sort(_ x: String, in answer: [String], _ yes: inout [String], _ no: inout [String]) {
            if answer.contains(x) { if !yes.contains(x) { yes.append(x) } } else if !no.contains(x) { no.append(x) }
        }
        for g in guesses {
            let clue = GuessClue(g, answer: a)
            if g.y == a.y { yearExact = a.y } else if g.y < a.y { yearMin = max(yearMin, g.y + 1) } else { yearMax = min(yearMax, g.y - 1) }
            if let gm = g.m, let am = a.m {
                if gm == am { minExact = am } else if gm < am { minMin = max(minMin ?? 0, gm + 1) } else { minMax = min(minMax ?? 999, gm - 1) }
            }
            for x in g.g { if a.g.contains(x) { gIn.insert(x) } else { gOut.insert(x) } }
            // The same people, countries and languages a guess row shows
            for x in g.d.prefix(2) { sort(x, in: a.d, &directors, &notDirectors) }
            for x in g.c { sort(x, in: a.c, &cast, &notCast) }
            for x in g.k.prefix(2) { sort(x, in: a.k, &countries, &notCountries) }
            for x in (g.l ?? []).prefix(2) { sort(x, in: a.l ?? [], &languages, &notLanguages) }
            if let b = g.b, let ab = a.b {
                switch clue.boxOffice {
                case .same: boxExact = ab
                case .up: boxMin = max(boxMin ?? 0, b)
                case .down: boxMax = min(boxMax ?? .max, b)
                case nil: break
                }
            }
            if let r = g.a, let ar = a.a {
                switch clue.audience {
                case .same: audExact = ar
                case .up: audMin = max(audMin ?? 0, r)
                case .down: audMax = min(audMax ?? 5, r)
                case nil: break
                }
            }
        }
        // The clues you asked for count as found
        for key in clueKeys {
            let v = String(key.dropFirst(2))
            switch key.prefix(2) {
            case "g:": gIn.insert(v)
            case "d:": if !directors.contains(v) { directors.append(v) }
            case "c:": if !cast.contains(v) { cast.append(v) }
            case "k:": if !countries.contains(v) { countries.append(v) }
            case "l:": if !languages.contains(v) { languages.append(v) }
            case "y:":
                // A span of years inside the decade you already knew: "2021-2023"
                let ends = v.split(separator: "-").compactMap { Int($0) }
                if ends.count == 2 {
                    yearMin = max(yearMin, ends[0]); yearMax = min(yearMax, ends[1])
                    if ends[0] == ends[1] { yearExact = ends[0] }   // the year itself
                }
            case "m:":
                let ends = v.split(separator: "-").compactMap { Int($0) }
                if ends.count == 2 { minMin = max(minMin ?? 0, ends[0]); minMax = min(minMax ?? 999, ends[1]) }
            case "t:", "w:": break   // only shown with the help
            default:
                // The decade
                yearMin = max(yearMin, a.y / 10 * 10)
                yearMax = min(yearMax, a.y / 10 * 10 + 9)
            }
        }
        genres = a.g.filter { gIn.contains($0) }
        notGenres = gOut.subtracting(gIn).sorted()
    }

    /// Whether a film could still be the mystery film, from what you know. `people` false: whoever is in it or made it.
    func fits(_ f: GuessFilm, people: Bool = true) -> Bool {
        guard f.y >= yearMin, f.y <= yearMax, yearExact == nil || f.y == yearExact else { return false }
        if let m = f.m {
            if let minExact, m != minExact { return false }
            if m < minMin ?? 0 || m > minMax ?? 999 { return false }
        }
        func matches(_ all: [String], _ yes: [String], _ no: [String]) -> Bool {
            yes.allSatisfy(all.contains) && !no.contains(where: all.contains)
        }
        return matches(f.g, genres, notGenres) && matches(f.k, countries, notCountries)
            && matches(f.l ?? [], languages, notLanguages)
            && (!people || (matches(f.d, directors, notDirectors) && matches(f.c, cast, notCast)))
    }

    var isEmpty: Bool {
        yearExact == nil && yearMin == GuessKnowledge.firstYear && minMin == nil && minMax == nil && minExact == nil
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
    private let resetsKey = "guessResetsDone"
    private let seenBadgesKey = "guessBadgesSeen"
    static let reminderKey = "guessReminder"
    static let reminderTimeKey = "guessReminderTime"   // minutes after midnight

    init() {
        reloadGames()
        // The latest downloaded list, else the one shipped with the app
        // The newer of the downloaded list and the one shipped with the app
        for url in [Bundle.main.url(forResource: "guess-films", withExtension: "json"), Self.cacheURL].compactMap({ $0 }) {
            if let data = try? Data(contentsOf: url) { use(data) }
        }
        applyResets()
    }

    #if DEBUG
    /// SLOTH_SHARE_DEMO=1: yesterday's game shown as found in 5 tries, in memory only, to check the share screen.
    func shareDemo() -> String? {
        guard ProcessInfo.processInfo.environment["SLOTH_SHARE_DEMO"] == "1" else { return nil }
        let day = D.addDays(D.today, -1)
        guard let a = answer(day) else { return nil }
        let others = (catalog?.films ?? []).filter { $0.id != a.id }
        let pick = [others.first { $0.d.first != a.d.first && $0.y < a.y - 10 },
                    others.first { !Set($0.g).isDisjoint(with: a.g) && $0.y != a.y },
                    others.first { $0.d.first == a.d.first && $0.id != a.id },
                    others.first { !Set($0.c).isDisjoint(with: a.c) && abs($0.y - a.y) <= 3 }].compactMap { $0 }
        var ids: [String] = []
        for f in pick where !ids.contains(f.id) { ids.append(f.id) }
        games[day] = GuessGame(guesses: ids + [a.id], won: true, ended: day, help: 1)
        return day
    }
    #endif

    /// Your games as saved (after a backup is restored, too).
    func reloadGames() {
        if let s = UserDefaults.standard.string(forKey: gamesKey), let d = s.data(using: .utf8),
           let g = try? JSONDecoder().decode([String: GuessGame].self, from: d) {
            games = g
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
        guard let c = try? JSONDecoder().decode(GuessCatalog.self, from: data), !c.daily.isEmpty,
              (c.built ?? "") >= (catalog?.built ?? "") else { return false }
        catalog = c
        byId = Dictionary(c.films.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return true
    }

    /// A day whose film was replaced: the game you had played that day goes, with its points (leaderboard,
    /// tournaments) and your shared result, so you can play the new film. Done once per replacement.
    private func applyResets() {
        guard let resets = catalog?.resets, !resets.isEmpty else { return }
        var done = Set(UserDefaults.standard.stringArray(forKey: resetsKey) ?? [])
        var dropped: [String] = []
        for (day, when) in resets where !done.contains("\(day)@\(when)") {
            done.insert("\(day)@\(when)")
            if games.removeValue(forKey: day) != nil { dropped.append(day) }
        }
        UserDefaults.standard.set(done.sorted(), forKey: resetsKey)
        guard !dropped.isEmpty else { return }
        if let d = try? JSONEncoder().encode(games), let s = String(data: d, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: gamesKey)
        }
        Task {
            unsent.subtract(dropped)
            for day in dropped { await Community.shared.deleteGuess(day: day) }
            await Leaderboard.shared.upload()
            Tournaments.shared.pushSoon(game: "guess")
        }
        checkBadges()
        scheduleReminders()
    }

    /// Downloads the latest list (new films join it every week), at most every 6 hours.
    func refresh() async {
        if let last = lastRefresh, Date().timeIntervalSince(last) < 6 * 3600 { return }
        guard let (data, resp) = try? await URLSession.shared.data(from: Self.remoteURL),
              (resp as? HTTPURLResponse)?.statusCode == 200 else { return }
        lastRefresh = Date()      // only once it answered: without a connection, the next opening tries again
        guard use(data) else { return }
        try? data.write(to: Self.cacheURL, options: .atomic)
        applyResets()
    }

    /// Every poster of the game, kept on the phone: each day's film first (today's, then the next and
    /// past days, nearest first), then all the other films you could guess.
    var offlinePosterURLs: [String] {
        guard let c = catalog, !c.daily.isEmpty else { return [] }
        var urls: [String] = []
        let today = max(0, number(D.today) - 1)
        let count = c.daily.count
        for k in 0..<count {
            // 0, +1, -1, +2, -2… around today
            let offset = k % 2 == 0 ? -(k / 2) : (k + 1) / 2
            let n = ((today + offset) % count + count) % count
            if let p = byId[c.daily[n]]?.i { urls.append(p) }
        }
        urls += c.films.compactMap(\.i)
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

    /// An actor's portrait, when there is one.
    func face(_ actor: String) -> String? {
        catalog?.faces?[actor].map { $0.hasPrefix("https:") ? $0 : "https://image.tmdb.org/t/p/w185/\($0).jpg" }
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

    // MARK: Help before giving up

    /// A clue about the mystery film, and which films it is true of.
    private struct Clue {
        let key: String
        let text: String
        let holds: (GuessFilm) -> Bool
    }

    /// The clues you haven't found or been given yet: a director, a main actor, a genre, a country, a language or the years. Once you
    /// have the director, two main actors or two genres, the clue is the film's year; when you know that too, more
    /// of the same is left out, and the length, an award and the title's first letter join in.
    private func clues(_ a: GuessFilm, _ k: GuessKnowledge, given: [String]) -> [Clue] {
        allClues(a, k).filter { !given.contains($0.key) }
    }

    private func allClues(_ a: GuessFilm, _ k: GuessKnowledge) -> [Clue] {
        let main = Array(a.c.prefix(4))
        let hasDirector = !k.directors.isEmpty
        let hasCast = !main.isEmpty && main.filter(k.cast.contains).count >= min(2, main.count)
        let hasGenres = !a.g.isEmpty && k.genres.count >= min(2, a.g.count)
        if hasDirector || hasCast || hasGenres, k.yearExact == nil, k.yearMin < k.yearMax {
            return [Clue(key: "y:\(a.y)-\(a.y)", text: String(localized: "📅 Released in \(String(a.y))")) { $0.y == a.y }]
        }
        var list: [Clue] = []
        if !hasDirector {
            list += a.d.map { d in Clue(key: "d:" + d, text: String(localized: "🎬 Directed by \(d)")) { $0.d.contains(d) } }
        }
        if !hasCast {
            // Someone you already found as its director is no news as an actor
            list += main.filter { !k.cast.contains($0) && !k.directors.contains($0) }.map { c in
                Clue(key: "c:" + c, text: String(localized: "⭐️ \(c) is in it")) { $0.c.contains(c) }
            }
        }
        if !hasGenres {
            list += a.g.filter { !k.genres.contains($0) }.map { g in
                Clue(key: "g:" + g, text: String(localized: "🎭 One of its genres: \(GuessGenre.label(g))")) { $0.g.contains(g) }
            }
        }
        list += a.k.filter { !k.countries.contains($0) }.map { c in
            Clue(key: "k:" + c, text: String(localized: "🌍 Made in \(country(c))")) { $0.k.contains(c) }
        }
        list += (a.l ?? []).prefix(2).filter { !k.languages.contains($0) }.map { l in
            Clue(key: "l:" + l, text: String(localized: "🗣️ Spoken in \(a.language(l))")) { $0.l?.contains(l) == true }
        }
        if let year = yearClue(a, k) { list.append(year) }
        guard hasDirector || hasCast || hasGenres || list.isEmpty else { return list }
        if let m = a.m, k.minExact == nil {
            // The 20 minutes it falls in, within what you know
            let lo = max(m / 20 * 20, k.minMin ?? 0), hi = min(m / 20 * 20 + 19, k.minMax ?? 999)
            if hi > lo, lo > k.minMin ?? 0 || hi < k.minMax ?? 999 {
                list.append(Clue(key: "m:\(lo)-\(hi)", text: String(localized: "⏱️ It lasts between \(GuessText.minutes(lo)) and \(GuessText.minutes(hi))")) {
                    $0.m.map { $0 >= lo && $0 <= hi } ?? false
                })
            }
        }
        for w in a.w ?? [] {
            if let name = GuessText.award(w) {
                list.append(Clue(key: "w:" + w, text: String(localized: "One of its awards: \(name)")) { $0.w?.contains(w) == true })
            }
        }
        if let first = a.title.first(where: { $0.isLetter || $0.isNumber }) {
            let letter = String(first).uppercased(), plain = letter.folded
            list.append(Clue(key: "t:" + letter, text: String(localized: "🔤 Its title starts with “\(letter)”")) {
                $0.title.first { $0.isLetter || $0.isNumber }.map { String($0).folded == plain } ?? false
            })
        }
        return list
    }

    /// A clue worth its points: picked at random among those that rule out at least half of the films it could
    /// still be ("Spoken in English" says nothing once you know it's American), else the one that rules out the most.
    func usefulClue(_ day: String) -> (key: String, text: String)? {
        guard let a = answer(day), let films = catalog?.films else { return nil }
        let k = knowledge(day, answer: a)
        var left = films.filter { k.fits($0) }
        // Too few to compare (a rare director, say): the films like it, whoever made them
        if left.count < 4 { left = films.filter { k.fits($0, people: false) } }
        let scored = clues(a, k, given: game(day).clueKeys).map { c in (clue: c, count: left.filter(c.holds).count) }
        let useful = scored.filter { $0.count * 2 <= left.count }
        let pick = useful.randomElement() ?? scored.min { $0.count < $1.count }
        return pick.map { (key: $0.clue.key, text: $0.clue.text) }
    }

    /// A year clue that tells you something new: the decade while your guesses still span more than one,
    /// then half of the years left once you know the decade (never "the 2020s" when you already know 2025 – 2026).
    private func yearClue(_ a: GuessFilm, _ k: GuessKnowledge) -> Clue? {
        guard k.yearExact == nil, k.yearMax > k.yearMin else { return nil }
        let decade = a.y / 10 * 10
        if k.yearMin < decade || k.yearMax > decade + 9 {
            return Clue(key: "y", text: String(localized: "📅 Released in the \(String(decade))s")) { $0.y / 10 * 10 == decade }
        }
        // Three years or fewer left: saying which half would give the year away
        guard k.yearMax - k.yearMin >= 3 else { return nil }
        let mid = (k.yearMin + k.yearMax) / 2
        let (lo, hi) = a.y <= mid ? (k.yearMin, mid) : (mid + 1, k.yearMax)
        return Clue(key: "y:\(lo)-\(hi)", text: String(localized: "📅 Released between \(String(lo)) and \(String(hi))")) { $0.y >= lo && $0.y <= hi }
    }

    /// Everything your guesses (and the clues you asked for) tell you so far.
    func knowledge(_ day: String, answer a: GuessFilm) -> GuessKnowledge {
        let g = game(day)
        return GuessKnowledge(guesses: g.guesses.compactMap { byId[$0] }, answer: a,
                              lastYear: Int(day.prefix(4)) ?? 2026, clueKeys: g.clueKeys)
    }

    enum Help { case clue, secondClue, synopsis }

    /// The help still to ask for before giving up: a clue, a second one, then the synopsis.
    func nextHelp(_ day: String) -> Help? {
        let g = game(day)
        guard let a = answer(day), !g.sawSynopsis else { return nil }
        if g.clue2 == nil, !clues(a, knowledge(day, answer: a), given: g.clueKeys).isEmpty {
            return g.clue == nil ? .clue : .secondClue
        }
        return a.synopsis != nil ? .synopsis : nil
    }

    func takeHelp(_ day: String) {
        var g = game(day)
        guard !g.finished, let step = nextHelp(day) else { return }
        if step != .synopsis {
            guard let c = usefulClue(day) else { return }
            if step == .clue { g.clue = c.text; g.clueKey = c.key } else { g.clue2 = c.text; g.clueKey2 = c.key }
        }
        g.help = (g.help ?? 0) + 1
        save(day, g)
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
        FilmDuos.shared.gameChanged(day)
    }

    /// A game together with a friend is over: the day is done for you too, unless you had already finished it.
    func finishTogether(_ day: String, guesses: [String], won: Bool, with name: String) {
        guard !game(day).finished else { return }
        save(day, GuessGame(guesses: guesses, won: won, ended: D.today, with: name))
        checkBadges()
        scheduleReminders()
    }

    private func finished(_ day: String) {
        Task { await Leaderboard.shared.upload() }
        Tournaments.shared.pushSoon(game: "guess")
        checkBadges()
        scheduleReminders()
        if game(day).finished, game(day).with == nil { unsent.insert(day) }
        Task { await refreshRank(day, post: true) }
    }

    /// Days whose result hasn't reached the server yet (finished offline).
    private var unsent: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: "guessUnsent") ?? []) }
        set { UserDefaults.standard.set(newValue.sorted(), forKey: "guessUnsent") }
    }

    /// Sends the results finished without a connection.
    func sendUnsent() async {
        for day in unsent {
            guard game(day).finished, game(day).with == nil else { unsent.remove(day); continue }
            await refreshRank(day, post: true)
            if unsent.contains(day) { return }   // still no connection
        }
    }

    // MARK: Sloth Cinema players

    /// Shares your result (tries, or 0 when you gave up) and reads everyone's to place you.
    func refreshRank(_ day: String, post: Bool = false) async {
        let g = game(day)
        guard g.finished, g.with == nil else { return }
        let foundOnTheDay = g.won == true && g.ended == day
        if post {
            var sent = await Community.shared.postGuess(day: day, tries: g.won == true ? g.tries : 0)
            // The order of finders goes by the server's clock: sent on another day, it would be wrong
            if sent, foundOnTheDay, day == D.today { sent = await Community.shared.postFound(day: day) }
            if sent { unsent.remove(day) }
        }
        if foundOnTheDay, let times = await Community.shared.foundTimes(day: day), let mine = times.mine {
            var updated = game(day)
            updated.order = times.all.filter { $0 < mine }.count + 1
            updated.finders = times.all.count
            if updated != game(day) { save(day, updated); checkBadges() }
        }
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
        /// Days you were the very first player to find the film, days among the first ten, and your best place.
        var firstFinds = 0, earlyFinds = 0
        var bestOrder: Int?
    }

    /// Among the first ten Sloth Cinema players to find the film of the day.
    static let earlyPlaces = 10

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
        let orders = wins.compactMap(\.order)
        s.firstFinds = orders.filter { $0 == 1 }.count
        s.earlyFinds = orders.filter { $0 <= Self.earlyPlaces }.count
        s.bestOrder = orders.min()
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
            b("early", "🐓", String(localized: "Early bird"), String(localized: "Be among the first 10 Sloth Cinema players to find the film"), wins.contains { ($0.order ?? 99) <= Self.earlyPlaces }),
            b("pioneer", "🥇", String(localized: "First on the scene"), String(localized: "Be the first Sloth Cinema player to find the film"), wins.contains { $0.order == 1 }),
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
}
