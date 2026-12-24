import SwiftUI

// MARK: - Films at home, since 1930
// data/home-films.json (scripts/tmdb.py): every film from 1980 to now known in France, and the ones from 1930 to
// 1979 that a French platform has (subscription, free, rent or buy), with the platforms that
// have it in a subscription or for free, from TMDB (whose platforms come from JustWatch), refreshed every week.
// Newest year first, blockbusters (most IMDb votes) first inside a year. Films the app already knows keep their
// id; the others are "jw…" (from the first JustWatch catalogue) or "tm…" (TMDB).

struct HomePackage: Decodable, Hashable {
    let name: String
    let icon: String?

    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        name = try c.decode(String.self)
        icon = try c.decodeIfPresent(String.self)
    }

    var iconURL: URL? {
        icon.flatMap {
            $0.hasPrefix("http") ? URL(string: $0)   // TMDB's logos are whole addresses
                : URL(string: "https://images.justwatch.com" + $0.replacingOccurrences(of: "{profile}", with: "s100")
                    .replacingOccurrences(of: "{format}", with: "png"))
        }
    }
}

/// A class, so that the lists made from the catalogue (by year, A to Z, by id…) share each film instead of
/// copying it: there are nearly 90,000.
final class HomeFilm: Decodable, Identifiable, Hashable, Sendable {
    static func == (a: HomeFilm, b: HomeFilm) -> Bool { a === b }
    func hash(into h: inout Hasher) { h.combine(id) }

    let id: String
    let jw: Int?
    let tm: Int?          // TMDB id
    let pt: String?       // TMDB poster path
    let pu: String?       // poster address, when TMDB and JustWatch have none
    let ps: String?       // else a picture from the film on TMDB (path)
    let t: String
    let o: String?
    let y: Int?
    let r: Int?
    let g: [String]?
    let d: String?
    let i: String?        // IMDb id
    let c: String?        // cast
    let pr: String?       // producers
    let sy: String?       // synopsis, English
    let syf: String?      // synopsis, French
    let v: Int?
    let s: Double?
    let tv: Int?          // TMDB votes
    let ts: Double?       // TMDB score, shown when IMDb has none
    let p: Int?
    let u: String?
    let w: [String]?      // in a subscription
    let f: [String]?      // free
    let rb: Int?          // can be rented or bought
    let n: [String: String]?
    let b: Bool?
    /// The same film as the app's other films, for its page and your lists.
    let film: Film
    /// Title, original title, director, cast and producers, folded, for search.
    let searchText: String
    /// The title for A to Z (folded, no leading article or punctuation), computed once.
    let azKey: String
    /// The letters of the title only, to find the same film listed twice.
    let titleKey: String

    enum CodingKeys: String, CodingKey { case id, jw, tm, pt, pu, ps, t, o, y, r, g, d, i, c, pr, sy, syf, v, s, tv, ts, p, u, w, f, rb, n, b }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        jw = try c.decodeIfPresent(Int.self, forKey: .jw)
        tm = try c.decodeIfPresent(Int.self, forKey: .tm)
        pt = try c.decodeIfPresent(String.self, forKey: .pt)
        pu = try c.decodeIfPresent(String.self, forKey: .pu)
        ps = try c.decodeIfPresent(String.self, forKey: .ps)
        t = try c.decode(String.self, forKey: .t)
        o = try c.decodeIfPresent(String.self, forKey: .o)
        y = try c.decodeIfPresent(Int.self, forKey: .y)
        r = try c.decodeIfPresent(Int.self, forKey: .r)
        g = try c.decodeIfPresent([String].self, forKey: .g)
        d = try c.decodeIfPresent(String.self, forKey: .d)
        i = try c.decodeIfPresent(String.self, forKey: .i)
        self.c = try c.decodeIfPresent(String.self, forKey: .c)
        pr = try c.decodeIfPresent(String.self, forKey: .pr)
        sy = try c.decodeIfPresent(String.self, forKey: .sy)
        syf = try c.decodeIfPresent(String.self, forKey: .syf)
        v = try c.decodeIfPresent(Int.self, forKey: .v)
        s = try c.decodeIfPresent(Double.self, forKey: .s)
        tv = try c.decodeIfPresent(Int.self, forKey: .tv)
        ts = try c.decodeIfPresent(Double.self, forKey: .ts)
        p = try c.decodeIfPresent(Int.self, forKey: .p)
        u = try c.decodeIfPresent(String.self, forKey: .u)
        w = try c.decodeIfPresent([String].self, forKey: .w)
        f = try c.decodeIfPresent([String].self, forKey: .f)
        rb = try c.decodeIfPresent(Int.self, forKey: .rb)
        n = try c.decodeIfPresent([String: String].self, forKey: .n)
        b = try c.decodeIfPresent(Bool.self, forKey: .b)
        searchText = [t, o ?? "", d ?? "", self.c ?? "", pr ?? ""].joined(separator: " ").folded
        azKey = HomeCatalogueView.sortKey(t)
        titleKey = t.lettersOnly
        var film = Film(home: id, title: t, orig: o, year: y, minutes: r, genres: g ?? [], director: d, blockbuster: b == true,
                    poster: pt.map { "https://image.tmdb.org/t/p/w342\($0)" } ?? p.map { "https://images.justwatch.com/poster/\($0)/s332/poster.jpg" }
                        ?? pu ?? ps.map { "https://image.tmdb.org/t/p/w780\($0)" })
        film.cast = self.c
        film.prod = pr
        film.syn = sy
        film.synFr = syf
        self.film = film
    }

    var posterURL: String? { film.poster }
    /// Its rating out of 10 and who it's from: IMDb's, or TMDB's for a film IMDb hasn't rated.
    var rating: (source: String, score: Double, votes: Int)? {
        if let s { return ("IMDb", s, v ?? 0) }
        if let ts, let tv, tv > 0, ts > 0 { return ("TMDB", ts, tv) }
        return nil
    }
    /// "IMDb 7.4" in the lists; a TMDB score only from 5 votes, as there's no room there to say how few.
    var listRating: String? {
        rating.flatMap { $0.source == "IMDb" || $0.votes >= 5 ? "\($0.source) " + String(format: "%.1f", locale: StoryText.locale, $0.score) : nil }
    }
    var imdbURL: URL? { i.flatMap { URL(string: "https://www.imdb.com/title/\($0)/") } }
    var page: URL? {
        if let tm { return URL(string: "https://www.themoviedb.org/movie/\(tm)/watch?locale=FR") }
        return u.flatMap { URL(string: "https://www.justwatch.com" + $0) }
    }
    /// Platforms where it's in a subscription or free.
    var platforms: [String] { (w ?? []) + (f ?? []).filter { !(w ?? []).contains($0) } }
    func isOn(_ codes: Set<String>) -> Bool { platforms.contains(where: codes.contains) }
    /// What a film from the app's lists lacks (cast, producers, synopsis, running time), from this one.
    func fill(_ f: inout Film) {
        if f.cast == nil { f.cast = c }
        if f.prod == nil { f.prod = pr }
        if f.syn == nil { f.syn = sy }
        if f.synFr == nil { f.synFr = syf }
        if f.duration == nil { f.duration = r }
    }

    /// Arrived on one of these platforms in the last 8 days.
    func arrivedRecently(on codes: Set<String>?) -> Bool {
        let since = D.str(Date().addingTimeInterval(-8 * 86_400))
        return (n ?? [:]).contains { code, day in day >= since && (codes == nil || codes!.contains(code)) }
    }
}

struct HomeFile: Decodable {
    let updatedAt: String?
    let packages: [String: HomePackage]
    let films: [HomeFilm]
}

extension Film {
    /// A film known only from the home catalogue.
    init(home id: String, title: String, orig: String?, year: Int?, minutes: Int?, genres: [String], director: String?,
         blockbuster: Bool, poster: String?) {
        self.id = id
        let day = "\(year ?? 1900)-01-01"
        date = day
        week = D.weekOf(day)
        self.title = title
        self.orig = orig
        size = "L"
        dir = director
        duration = minutes
        self.poster = poster
        aka = orig.map { [$0] }
        let names = ["act": "Action", "ani": "Animation", "cmy": "Comedy", "crm": "Crime", "doc": "Documentary", "drm": "Drama",
                     "fml": "Family", "fnt": "Fantasy", "hst": "History", "hrr": "Horror", "msc": "Music", "rma": "Romance",
                     "scf": "Sci-fi", "spt": "Sport", "trl": "Thriller", "war": "War", "wsn": "Western", "rly": "Reality TV"]
        let labels = genres.compactMap { names[$0] }
        genre = labels.isEmpty ? nil : labels.prefix(3).joined(separator: ", ")
        let g = Set(genres)
        if blockbuster { cat = "B" }
        else if !g.isDisjoint(with: ["ani", "fml"]) { cat = "A" }
        else if g.contains("doc") { cat = "V" }
        else if g.contains("msc") { cat = "M" }
        else if !g.isDisjoint(with: ["act", "scf", "trl", "hrr", "crm", "war", "wsn", "fnt"]) { cat = "T" }
        else if g.contains("cmy") { cat = "C" }
        else if !g.isDisjoint(with: ["drm", "rma", "hst"]) { cat = "D" }
        else { cat = "O" }
    }
}

extension Store {
    /// A film known only from the home catalogue (no AlloCiné page in the app).
    func isCatalogueOnly(_ id: String) -> Bool { (id.hasPrefix("jw") || id.hasPrefix("tm")) && homeById[id] != nil }

    static let homeRemote = URL(string: "https://raw.githubusercontent.com/benjaminrenard19/paris-cinema/main/data/home-films.json")!

    private static var homeBusy = false

    private var homeURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("home-films.json")
    }

    /// The copy on this iPhone, then a fresh one from GitHub every 3 days (platforms change every week).
    func loadHome(force: Bool = false) async {
        guard !Self.homeBusy else { return }
        Self.homeBusy = true
        defer { Self.homeBusy = false }
        let url = homeURL
        if home.isEmpty, let data = try? Data(contentsOf: url),
           let file = await Task.detached(priority: .utility, operation: { try? JSONDecoder().decode(HomeFile.self, from: data) }).value {
            setHome(file)
        }
        let last = UserDefaults.standard.double(forKey: "homeCheckedAt")
        guard force || home.isEmpty || Date().timeIntervalSince1970 - last > 3 * 86_400 else { return }
        guard let data = await Feed.big(Store.homeRemote, have: !home.isEmpty, checked: last, asked: force),
              let file = await Task.detached(priority: .utility, operation: { try? JSONDecoder().decode(HomeFile.self, from: data) }).value,
              !file.films.isEmpty else { return }
        try? data.write(to: url, options: .atomic)
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "homeCheckedAt")
        setHome(file)
    }

    /// Two entries of the catalogue with the same title that are one film. Stricter than between two lists:
    /// here another length, year or IMDb page is a sequel, a new version or another production.
    nonisolated static func sameInCatalogue(_ a: HomeFilm, _ b: HomeFilm) -> Bool {
        if let x = a.i, let y = b.i { return x == y }
        guard sameDirector(a.d, b.d), let ya = a.y, let yb = b.y, abs(ya - yb) <= 1 else { return false }
        if let x = a.r, let y = b.r { return abs(x - y) <= 2 }
        return a.o == nil && b.o == nil
    }

    /// The catalogue without the films it has twice: the copy you've seen or want to watch, else the most watched,
    /// else the one on more platforms.
    func homeOnce() -> [HomeFilm] {
        let wishes = Set(homeWishes.map(\.id))
        func score(_ h: HomeFilm) -> (Int, Int, Int) { (seen[h.id] != nil ? 2 : wishes.contains(h.id) ? 1 : 0, h.v ?? 0, h.platforms.count) }
        var dropped: Set<String> = []
        for (_, same) in Dictionary(grouping: home, by: \.titleKey) where same.count > 1 {
            var kept: [HomeFilm] = []
            for h in same.sorted(by: { score($0) > score($1) }) {
                if kept.contains(where: { Store.sameInCatalogue($0, h) }) { dropped.insert(h.id) } else { kept.append(h) }
            }
        }
        return dropped.isEmpty ? home : home.filter { !dropped.contains($0.id) }
    }

    /// Home films matching a search that aren't this year's or the older films' (searched separately).
    func searchHome(_ q: String, limit: Int = 40) -> [Film] {
        let words = q.folded.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return [] }
        var out: [Film] = []
        for h in home where !currentIds.contains(h.id) && !historyIds.contains(h.id) {
            if words.allSatisfy(h.searchText.contains) {
                out.append(h.film)
                if out.count >= limit { break }
            }
        }
        return out
    }
}

/// Your platforms, as JustWatch codes ("nfx,amp,cpd").
enum MyPlatforms {
    static let key = "homePlatforms"
    static func codes(_ raw: String) -> Set<String> { Set(raw.split(separator: ",").map(String.init)) }
}

/// Browse every film since 1930 to watch at home: year by year, blockbusters first, on your platforms or all.
struct HomeCatalogueView: View {
    /// The navigation value that opens it (OTW at home's stacks).
    static let route = "route:home-catalogue"
    @Environment(Store.self) private var store
    @AppStorage(MyPlatforms.key) private var mineRaw = ""
    @AppStorage("homeOnlyMine") private var onlyMine = false
    @State private var period: Period = .all
    @State private var shown = 200           // "All time" shows the films 200 at a time
    @AppStorage("homeGenre") private var genre = ""      // a genre code ("cmy"), or "" for all
    @State private var query = ""
    @State private var choosing = false
    @AppStorage("homeSearchStreaming") private var streamingOnly = false
    @AppStorage("homeSortAZ") private var az = false     // films A to Z instead of most-watched first

    private var mine: Set<String> { MyPlatforms.codes(mineRaw) }
    private var years: [Int] { store.homeYears }

    /// All time (the default), new on the platforms this week, or one year.
    enum Period: Hashable { case all, new, year(Int) }

    /// The genres you can filter on, A to Z in your language.
    static let genres: [(code: String, name: String)] = [
        ("act", String(localized: "Action")), ("ani", String(localized: "Animation")), ("cmy", String(localized: "Comedy")),
        ("crm", String(localized: "Crime")), ("doc", String(localized: "Documentary")), ("drm", String(localized: "Drama")),
        ("fml", String(localized: "Family")), ("fnt", String(localized: "Fantasy")), ("hst", String(localized: "History")),
        ("hrr", String(localized: "Horror")), ("msc", String(localized: "Music")), ("rma", String(localized: "Romance")),
        ("scf", String(localized: "Sci-fi")), ("trl", String(localized: "Thriller")), ("war", String(localized: "War")),
        ("wsn", String(localized: "Western")),
    ].sorted { $0.1.localizedCompare($1.1) == .orderedAscending }

    var body: some View {
        List {
            if store.home.isEmpty {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Downloading films since 1930…").foregroundStyle(.secondary)
                }
            } else {
                Section {
                    Toggle(isOn: $onlyMine) {
                        Label(mine.isEmpty ? String(localized: "Only on my platforms (none chosen)") : String(localized: "Only on my platforms"),
                              systemImage: "play.tv")
                    }
                    .disabled(mine.isEmpty)
                    Button { choosing = true } label: {
                        // Your platforms as their logos, in name order
                        HStack {
                          VStack(alignment: .leading, spacing: 8) {
                            Text("My platforms")
                            if mine.isEmpty {
                                Text("Choose").foregroundStyle(Color.secondary)
                            } else {
                                let codes = mine.sorted { (store.homePackages[$0]?.name ?? $0) < (store.homePackages[$1]?.name ?? $1) }
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 30, maximum: 30), spacing: 8, alignment: .leading)],
                                          alignment: .leading, spacing: 8) {
                                  ForEach(codes, id: \.self) { code in
                                    AsyncImage(url: store.homePackages[code]?.iconURL) { img in img.resizable().scaledToFit() } placeholder: {
                                        Text(store.homePackages[code]?.name.prefix(2) ?? "").font(.caption2)
                                    }
                                    .frame(width: 30, height: 30)
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                    .accessibilityLabel(store.homePackages[code]?.name ?? code)
                                  }
                                }
                            }
                          }
                          Spacer()
                          Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                        }
                    }
                    .foregroundStyle(.primary)
                }
                let q = query.trimmingCharacters(in: .whitespaces)
                if q.count >= 2 {
                    let words = q.folded.split(separator: " ").map(String.init)
                    // Each film ranked once, then the 80 best: title matches first, the most-watched first
                    let hits = store.homeAllTime.compactMap { h -> (HomeFilm, Int)? in
                        guard words.allSatisfy(h.searchText.contains), passes(h), !streamingOnly || !h.platforms.isEmpty else { return nil }
                        return (h, Self.rank(h, words))
                    }
                    .sorted { $0.1 != $1.1 ? $0.1 < $1.1
                              : az ? $0.0.azKey < $1.0.azKey : ($0.0.v ?? 0) > ($1.0.v ?? 0) }
                    .prefix(80).map(\.0)
                    Section(hits.isEmpty ? String(localized: "No film found") : String(localized: "\(hits.count) films")) {
                        ForEach(hits) { h in row(h) }
                    }
                } else {
                    Section {
                        yearPicker
                            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                        Picker("Sort", selection: $az) {
                            Text("Most watched").tag(false)
                            Text("A to Z").tag(true)
                        }
                        .pickerStyle(.segmented)
                        Picker(selection: $genre) {
                            Text("All genres").tag("")
                            ForEach(Self.genres, id: \.code) { g in Text(g.name).tag(g.code) }
                        } label: {
                            Label("Genre", systemImage: "theatermasks")
                        }
                        .pickerStyle(.menu)
                    }
                    switch period {
                    case .all:
                        // Every film, most-watched first or A to Z, a page at a time
                        let list = (az ? store.homeAZ : store.homeAllTime).filter(passes)
                        Section {
                            ForEach(list.prefix(shown)) { h in row(h) }
                            if list.count > shown {
                                Button(String(localized: "Show more (\(list.count - shown) left)")) { shown += 200 }
                            }
                        } header: {
                            Text(String(localized: "All time · \(list.count) films"))
                        } footer: {
                            Text(az ? String(localized: "A to Z. Platforms: subscription or free, in France.")
                                 : String(localized: "Most-watched first (IMDb votes). Platforms: subscription or free, in France."))
                        }
                    case .year(let year):
                        let list = sorted((store.homeByYear[year] ?? []).filter(passes))
                        Section {
                            ForEach(list) { h in row(h) }
                        } header: {
                            Text(String(localized: "\(String(year)) · \(list.count) films"))
                        } footer: {
                            Text(az ? String(localized: "A to Z. Platforms: subscription or free, in France.")
                                 : String(localized: "Most-watched first (IMDb votes). Platforms: subscription or free, in France."))
                        }
                    case .new:
                        let codes: Set<String>? = onlyMine && !mine.isEmpty ? mine : nil
                        let list = sorted((codes == nil ? store.homeNew : store.homeNew.filter { $0.arrivedRecently(on: codes) }).filter(inGenre))
                        Section {
                            if list.isEmpty {
                                Text("Nothing new spotted on the platforms this week. The list is checked every week.")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            ForEach(list.prefix(300)) { h in row(h, new: true) }
                        } header: {
                            Text("New on the platforms this week")
                        }
                    }
                }
                if let at = store.homeUpdatedAt {
                    Section {} footer: {
                        Text(String(localized: "\(store.homeAllTime.count) films since 1930. Platforms checked on \(D.fmt(at, "d MMMM yyyy")), from TMDB and JustWatch.")
                             + "\n" + String(localized: "This app uses the TMDB API but is not endorsed or certified by TMDB."))
                    }
                }
            }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Film, original title or director"))
        // Search all films, or only those streaming in France (subscription or free)
        .searchScopes($streamingOnly, activation: .onSearchPresentation) {
            Text("All films").tag(false)
            Text("Streaming only").tag(true)
        }
        .navigationTitle("Films at home")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $choosing) { PlatformChooser(raw: $mineRaw).environment(store) }
        .onChange(of: period) { shown = 200 }
        .onChange(of: genre) { shown = 200 }
        .onChange(of: onlyMine) { shown = 200 }
        .task {
            await store.loadHome()
            // Nothing yet (no connection, or Low Data Mode): asked for by opening this screen, tried until it comes
            while store.home.isEmpty, !Task.isCancelled {
                await store.loadHome(force: true)
                if store.home.isEmpty { try? await Task.sleep(for: .seconds(4)) }
            }
        }
    }

    /// 0: a word of the title (or original title) starts with each word typed; 1: the title has them;
    /// 2: only the director or the cast. Inside a rank, the most-watched first.
    static func rank(_ h: HomeFilm, _ words: [String]) -> Int {
        let title = (h.t + " " + (h.o ?? "")).folded
        let starts = title.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        if words.allSatisfy({ w in starts.contains { $0.hasPrefix(w) } }) { return 0 }
        return words.allSatisfy(title.contains) ? 1 : 2
    }

    /// A to Z when chosen (accents and "Le", "The"… don't count), else as it comes (most-watched first).
    private func sorted(_ list: [HomeFilm]) -> [HomeFilm] { az ? list.sorted { $0.azKey < $1.azKey } : list }

    static func sortKey(_ title: String) -> String {
        // Leading quotes, "#", "¡"… don't count
        let trim = { (s: Substring) in String(s.drop { !$0.isLetter && !$0.isNumber }) }
        let t = trim(Substring(title.folded))
        for article in ["the ", "le ", "la ", "les ", "l'", "l’", "un ", "une ", "a ", "an "] where t.hasPrefix(article) && t.count > article.count {
            return trim(t.dropFirst(article.count))   // "La  Femme", "L’ Indomptable": no space left in front
        }
        return t
    }

    /// On your platforms (when asked) and in the chosen genre.
    private func passes(_ h: HomeFilm) -> Bool { (!onlyMine || mine.isEmpty || h.isOn(mine)) && inGenre(h) }
    private func inGenre(_ h: HomeFilm) -> Bool { genre.isEmpty || (h.g ?? []).contains(genre) }

    private var yearPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(String(localized: "All time"), selected: period == .all) { period = .all }
                chip(String(localized: "New"), selected: period == .new) { period = .new }
                ForEach(years, id: \.self) { y in
                    chip(String(y), selected: period == .year(y)) { period = .year(y) }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func chip(_ text: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).font(.subheadline.weight(.semibold))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(selected ? Color.themeInk : Color.secondary.opacity(0.14), in: Capsule())
                .foregroundStyle(selected ? Color.white : Color.primary)
        }
        .buttonStyle(.borderless)
    }

    private func row(_ h: HomeFilm, new: Bool = false) -> some View {
        HStack(spacing: 12) {
            NavigationLink(value: h.id) {
                HStack(spacing: 12) {
                    PosterTile(title: h.t, cat: h.film.category, width: 44, url: h.posterURL, year: h.y.map(String.init), orig: h.o)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Text(h.t).font(.headline).lineLimit(2)
                            if h.b == true { Image(systemName: "flame.fill").font(.caption).foregroundStyle(.orange).accessibilityLabel("Blockbuster") }
                        }
                        Text([h.y.map(String.init), h.d, h.listRating].compactMap { $0 }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        platformIcons(h, new: new)
                    }
                }
            }
            Button { store.toggleHomeWish(h.film) } label: {
                // Seen already: + becomes "watch again"
                Image(systemName: store.isHomeWish(h.id) ? "sofa.fill" : store.seen[h.id] != nil ? "arrow.counterclockwise.circle" : "plus.circle")
                    .font(.title3)
                    .foregroundStyle(store.seen[h.id] != nil && !store.isHomeWish(h.id) ? Color.green : Color.themeInk)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(store.isHomeWish(h.id) ? String(localized: "Remove from OTW at home") : String(localized: "Add to OTW at home"))
        }
    }

    @ViewBuilder
    private func platformIcons(_ h: HomeFilm, new: Bool) -> some View {
        let all = h.platforms
        let shown = (all.filter(mine.contains) + all.filter { !mine.contains($0) }).prefix(5)
        if shown.isEmpty {
            Text(h.rb == 1 ? String(localized: "To rent or buy") : String(localized: "Not on a platform right now"))
                .font(.caption2).foregroundStyle(.secondary)
        } else {
            HStack(spacing: 4) {
                ForEach(Array(shown), id: \.self) { code in
                    let isNew = new && h.arrivedRecently(on: [code])
                    AsyncImage(url: store.homePackages[code]?.iconURL) { img in img.resizable().scaledToFit() } placeholder: {
                        Text(store.homePackages[code]?.name.prefix(2) ?? "").font(.caption2)
                    }
                    .frame(width: 20, height: 20)
                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    .overlay(alignment: .topTrailing) {
                        if isNew { Circle().fill(Color.green).frame(width: 7, height: 7).offset(x: 2, y: -2) }
                    }
                    .opacity(mine.isEmpty || mine.contains(code) ? 1 : 0.45)
                    .accessibilityLabel(store.homePackages[code]?.name ?? code)
                }
                if all.count > shown.count { Text("+\(all.count - shown.count)").font(.caption2).foregroundStyle(.secondary) }
            }
        }
    }
}

/// Pick the platforms you have: Netflix, Prime Video, Canal+…
struct PlatformChooser: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Binding var raw: String

    var body: some View {
        let counts = Dictionary(store.home.flatMap(\.platforms).map { ($0, 1) }, uniquingKeysWith: +)
        // Alphabetical, the way you look for a name
        let name = { (code: String) in store.homePackages[code]?.name ?? code }
        let codes = store.homePackages.keys.filter { (counts[$0] ?? 0) > 0 }
            .sorted { name($0).localizedCaseInsensitiveCompare(name($1)) == .orderedAscending }
        let mine = MyPlatforms.codes(raw)
        NavigationStack {
            List(codes, id: \.self) { code in
                Button {
                    var m = mine
                    if m.contains(code) { m.remove(code) } else { m.insert(code) }
                    raw = m.sorted().joined(separator: ",")
                } label: {
                    HStack(spacing: 12) {
                        AsyncImage(url: store.homePackages[code]?.iconURL) { img in img.resizable().scaledToFit() } placeholder: {
                            Image(systemName: "play.tv").foregroundStyle(Color.secondary)
                        }
                        .frame(width: 30, height: 30)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.homePackages[code]?.name ?? code).foregroundStyle(Color.primary)
                            Text(String(localized: "\(counts[code] ?? 0) films")).font(.caption).foregroundStyle(Color.secondary)
                        }
                        Spacer()
                        Image(systemName: mine.contains(code) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(mine.contains(code) ? Color.green : Color.secondary)
                    }
                }
            }
            .navigationTitle("My platforms")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
