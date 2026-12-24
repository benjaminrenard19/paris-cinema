import Foundation
import Observation

/// Holds the film database and your lists (favourites, watched, plans).
/// Film data comes from the export of the Claude page "Paris Cinema Weeks";
/// your lists are saved on the phone in Documents/user.json (ListsFile.swift).
struct ScreeningRow {
    let cinema: String
    let times: [String]
    var sessions: [Session] = []
}

@MainActor
@Observable
final class Store {
    private(set) var films: [Film] = []
    private(set) var weeks: [String] = []
    private(set) var byWeek: [String: [Film]] = [:]
    private(set) var index: [String: Film] = [:]
    /// One more each time `index` changes: tells quickly whether figures worked out from it still hold.
    private(set) var indexVersion = 0
    /// The story's last figures (Stats.swift).
    @ObservationIgnored var keptStats: (key: StatsKey, stats: StatsSummary)?
    /// Films since 2015 (History.swift): in `index` for pages, search and imports, never on the Films page.
    private(set) var history: [Film] = []
    @ObservationIgnored var historyIds: Set<String> = []
    /// The full casts behind the actor stats (Casts.swift).
    var casts = CastBook()
    /// Everyone behind every film, for the search and the people pages (Credits.swift).
    var credits = CreditBook()
    /// Fun facts on the film pages (FilmFacts.swift).
    var facts = FactBook()
    /// The people on the film pages, with their photos (CreditFaces.swift).
    var people = PeopleBook()
    /// The voices of the animated films (Voices.swift).
    var voices = VoiceBook()
    /// The studios' logos and the films' countries (FilmLabels.swift).
    var studios = StudioBook()
    /// Films to watch at home since 1930 (HomeCatalogue.swift): also in `index`, so their pages open.
    /// A Sloth Cinema link that couldn't be read was opened.
    var badLink = false
    private(set) var home: [HomeFilm] = []
    private(set) var homePackages: [String: HomePackage] = [:]
    private(set) var homeUpdatedAt: String?
    @ObservationIgnored var homeById: [String: HomeFilm] = [:]
    /// The same films by year (newest first), and the ones that arrived on a platform in the last 8 days.
    private(set) var homeByYear: [Int: [HomeFilm]] = [:]
    private(set) var homeYears: [Int] = []
    private(set) var homeNew: [HomeFilm] = []
    /// Every film, most-watched first / A to Z (Films at home › All time).
    private(set) var homeAllTime: [HomeFilm] = []
    private(set) var homeAZ: [HomeFilm] = []
    @ObservationIgnored var currentIds: Set<String> = []
    private(set) var showtimes: [String: Showtimes] = [:]
    /// France admissions week by week, per film.
    private(set) var boxOffice: [String: [BOWeek]] = [:]
    private(set) var cinemas: [Cinema] = Cinema.defaults
    private(set) var exportedAt: String?
    private(set) var usingBundledData = true

    var favs: Set<String> = []
    var seen: [String: SeenEntry] = [:]
    var plans: [String: Plan] = [:]
    /// OTW at home: films you'd like to watch that aren't in cinemas any more, ticked once watched.
    var homeWishes: [HomeWish] = []
    var myCinemas: [String] = []
    /// The people you usually go with, to tick when you mark a film as seen.
    var companions: [String] = UserDefaults.standard.stringArray(forKey: "companions") ?? [] {
        didSet { UserDefaults.standard.set(companions, forKey: "companions") }
    }
    /// Your own order for films with the same rating in the Hall of Fame: "all" for all time, or a year ("2026").
    var hallOrder: [String: [String]] = (UserDefaults.standard.data(forKey: "hallOrder").flatMap { try? JSONDecoder().decode([String: [String]].self, from: $0) }) ?? [:] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(hallOrder), forKey: "hallOrder") }
    }
    var extraCinemas: [Cinema] = []
    /// Words you made up to describe films (Words.swift), offered again for every film.
    var customWords: [String] = UserDefaults.standard.stringArray(forKey: "customWords") ?? [] {
        didSet { UserDefaults.standard.set(customWords, forKey: "customWords") }
    }

    var checkIn: CheckIn?
    /// Films read for you from a screen recording (PendingImport.swift): the questions about the doubtful ones.
    var showImportQuestions = false
    @ObservationIgnored var askedImportThisLaunch = false
    /// The week's releases slideshow, and a cinema, opened from a notification.
    var releasesWeek: EditTarget?
    var openCinema: EditTarget?
    /// The film of the day to open (from its notification or the Films page): a day, "2026-12-10".
    var openGuess: EditTarget?
    /// A game of the film of the day together with a friend (FilmDuo.swift), from its notification: the duo's id.
    var openDuo: EditTarget?
    /// Bumped when What's new items are hidden, so the list and the badge refresh.
    var inboxVersion = 0
    /// An invitation opened from a slothcinema://invite link, shown as a sheet.
    var receivedInvite: ReceivedInvite?
    /// Friends (Friends.swift): the screen, opened from the Films page or a notification, and a friend link to accept.
    var showFriends = false
    /// The awards season's calendar and ballot (Awards.swift), opened from a notification: a ceremony key.
    var openAwards: EditTarget?
    /// The red-carpet arrival on nomination day (AwardsPremiere.swift), and the ballot it leads to: a ceremony key.
    var openPremiere: EditTarget?
    var openBallot: EditTarget?
    var friendRequest: FriendRequest?
    /// Private tournaments (Tournaments.swift): the screen, with a tournament to open ("" for the list).
    var openTournaments: EditTarget?
    /// A milestone just reached (the 10th, 50th, 100th… film), shown full screen.
    var milestone: Milestone?
    var linkedFileName: String? = UserDefaults.standard.string(forKey: "linkedName")
    var message: String?
    var lastFeedCheck: Date? = UserDefaults.standard.object(forKey: "lastFeedCheck") as? Date
    var feedStatus: String?
    private var feedBusy = false

    private let bookmarkKey = "linkedBookmark"
    /// The automatic backup (Backup.swift): the pending write, and what was last written.
    @ObservationIgnored var backupTask: Task<Void, Never>?
    @ObservationIgnored var lastBackupContent: Data?
    /// A cloud backup bigger than what's on this phone, offered at first launch and in My profile › Backup.
    var cloudOffer: CloudBackupInfo?
    /// Your lists' file (ListsFile.swift) can't be opened for now: nothing is saved until it can.
    var listsLocked = false
    /// Your lists' file was damaged and so was its copy: true until you restore a backup or go on without them.
    var listsLost = UserDefaults.standard.bool(forKey: "listsLost")

    init() {
        loadUser()
        loadData()
        #if DEBUG
        seedDemoStory()
        #endif
        refreshFromLinkedFile()
        if !listsLocked { syncNotifications() }
        scheduleReleaseAlerts()
        watchSettingsForBackup()
    }

    // MARK: Files

    private var docs: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    private var dataURL: URL { docs.appendingPathComponent("paris-cinema.json") }
    var userURL: URL { docs.appendingPathComponent("user.json") }

    private func decode(_ data: Data) throws -> ExportFile {
        try JSONDecoder().decode(ExportFile.self, from: data)
    }

    private func loadData() {
        if let data = try? Data(contentsOf: dataURL), let f = try? decode(data), !f.films.isEmpty {
            apply(f); usingBundledData = false
        } else if let url = Bundle.main.url(forResource: "paris-cinema", withExtension: "json"),
                  let data = try? Data(contentsOf: url), let f = try? decode(data) {
            apply(f); usingBundledData = true
            // A full export dropped into the Xcode project also brings your lists.
            if favs.isEmpty && seen.isEmpty && plans.isEmpty, let u = f.user { merge(u) }
        }
    }

    private func apply(_ f: ExportFile) {
        var seenIds = Set<String>()
        var list: [Film] = []
        for film in f.films where D.isDay(film.date) && !film.title.isEmpty {
            if seenIds.insert(film.id).inserted { list.append(film) }
        }
        list.sort { a, b in
            let ra = a.category == .R ? 1 : 0, rb = b.category == .R ? 1 : 0
            if ra != rb { return ra < rb }
            if a.releaseSize.rank != b.releaseSize.rank { return a.releaseSize.rank < b.releaseSize.rank }
            if a.date != b.date { return a.date < b.date }
            return a.title.localizedCaseInsensitiveCompare(b.title) == .orderedAscending
        }
        films = list
        byWeek = Dictionary(grouping: list.filter { !$0.isRepertory }, by: { $0.week })
        weeks = byWeek.keys.sorted()
        rebuildIndex()
        showtimes = f.showtimes ?? [:]
        boxOffice = f.boxoffice ?? [:]
        if let c = f.cinemas, !c.isEmpty { cinemas = c }
        exportedAt = f.exportedAt
    }

    /// This year's films, then the older ones they don't already cover. What the listings lack (producers,
    /// cast, running time) comes from the films to watch at home.
    private func rebuildIndex() {
        var idx = Dictionary(films.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        currentIds = Set(idx.keys)
        for id in currentIds {
            if var f = idx[id], let h = homeById[id] { h.fill(&f); idx[id] = f }
        }
        for f in history where idx[f.id] == nil {
            var f = f
            homeById[f.id]?.fill(&f)
            idx[f.id] = f
        }
        for h in home where idx[h.id] == nil { idx[h.id] = h.film }
        index = idx
        indexVersion += 1
    }

    func setHome(_ file: HomeFile?) {
        home = file?.films ?? []
        homePackages = file?.packages ?? [:]
        homeUpdatedAt = file?.updatedAt
        homeById = Dictionary(home.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        // The lists to browse show each film once; the others stay in `home`, where a rating may be waiting for them
        let once = homeOnce()
        homeByYear = Dictionary(grouping: once.filter { ($0.y ?? 0) >= 1930 }, by: { $0.y ?? 0 })
        homeYears = homeByYear.keys.sorted(by: >)
        homeNew = once.filter { $0.arrivedRecently(on: nil) }.sorted { ($0.v ?? 0) > ($1.v ?? 0) }
        homeAllTime = once.sorted { ($0.v ?? 0) > ($1.v ?? 0) }
        homeAZ = once.sorted { $0.azKey < $1.azKey }
        rebuildIndex()
    }

    func setHistory(_ list: [Film]) {
        history = list
        historyIds = Set(list.map(\.id))
        rebuildIndex()
    }

    // MARK: Import

    @discardableResult
    func importFile(at url: URL, link: Bool) -> Bool {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            guard let f = try? decode(data) else {
                // Not a page export: maybe a backup or the "Share my lists" file
                return restoreBackup(from: url)
            }
            guard !f.films.isEmpty else { message = String(localized: "That file has no films in it."); return false }
            try data.write(to: dataURL, options: .atomic)
            apply(f)
            usingBundledData = false
            if let u = f.user { merge(u) }
            if link, let bm = try? url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil) {
                UserDefaults.standard.set(bm, forKey: bookmarkKey)
                UserDefaults.standard.set(url.lastPathComponent, forKey: "linkedName")
                linkedFileName = url.lastPathComponent
            }
            message = String(localized: "Loaded \(films.count) films across \(weeks.count) weeks.")
            return true
        } catch {
            message = String(localized: "This file couldn't be read. Export it again from the Claude page.")
            return false
        }
    }

    /// Re-reads the linked export (e.g. in iCloud Drive) if it is newer than what's loaded.
    func refreshFromLinkedFile(force: Bool = false) {
        guard let bm = UserDefaults.standard.data(forKey: bookmarkKey) else { return }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: bm, options: [], relativeTo: nil, bookmarkDataIsStale: &stale) else { return }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        var readError: NSError?
        var raw: Data?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &readError) { u in
            raw = try? Data(contentsOf: u)
        }
        guard let data = raw, let f = try? decode(data), !f.films.isEmpty else {
            if force { message = String(localized: "The linked file couldn't be opened. Import it again.") }
            return
        }
        if force || (f.exportedAt ?? "") > (exportedAt ?? "") {
            try? data.write(to: dataURL, options: .atomic)
            apply(f)
            usingBundledData = false
            if let u = f.user { merge(u) }
            message = String(localized: "Updated: \(films.count) films.")
        } else if force {
            message = String(localized: "Already up to date.")
        }
        if stale, let fresh = try? url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(fresh, forKey: bookmarkKey)
        }
    }

    // MARK: GitHub feed

    /// Downloads the latest films from GitHub (at most every 20 minutes unless forced).
    func refreshFromFeed(force: Bool = false) async {
        if feedBusy { return }
        if !force, let last = lastFeedCheck, Date().timeIntervalSince(last) < 20 * 60 { return }
        feedBusy = true
        defer { feedBusy = false }
        var req = URLRequest(url: Feed.url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
                feedStatus = String(localized: "GitHub didn't answer. Try again later.")
                return
            }
            let f = try decode(data)
            guard !f.films.isEmpty else { return }
            let now = Date()
            lastFeedCheck = now
            UserDefaults.standard.set(now, forKey: "lastFeedCheck")
            if force || usingBundledData || (f.exportedAt ?? "") > (exportedAt ?? "") {
                try? data.write(to: dataURL, options: .atomic)
                apply(f)
                usingBundledData = false
                feedStatus = String(localized: "Up to date: \(films.count) films.")
                updateDoneCinemas(notify: true)
                updateCinemaAlerts(notify: true)
            } else {
                feedStatus = String(localized: "Already up to date.")
            }
            scheduleReleaseAlerts()
            prefetchPosters()
            syncCommunity(now: true)
        } catch {
            feedStatus = String(localized: "Couldn't reach GitHub. Check your connection.")
        }
    }

    func unlinkFile() {
        UserDefaults.standard.removeObject(forKey: bookmarkKey)
        UserDefaults.standard.removeObject(forKey: "linkedName")
        linkedFileName = nil
    }

    // MARK: Your lists

    /// Adds anything from the page's lists that the phone doesn't have yet.
    private func merge(_ u: UserData) {
        for id in u.favs ?? [] { favs.insert(id) }
        for (k, v) in u.seen ?? [:] where seen[k] == nil && D.isDay(v.d) { seen[k] = v }
        for (k, v) in u.plans ?? [:] where plans[k] == nil && seen[k] == nil && D.isDay(v.d) { plans[k] = v }
        favs.subtract(seen.keys)
        saveUser()
    }

    func saveUser() {
        #if DEBUG
        if demoStory { return }  // sample films are never saved
        #endif
        if listsLocked {
            unlockLists()   // saves too, once the file can be read
            return
        }
        let u = UserData(favs: favs.sorted(), seen: seen, plans: plans, myCinemas: myCinemas, extraCinemas: extraCinemas,
                         home: homeWishes.isEmpty ? nil : homeWishes)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(u) { writeLists(data) }
        backupSoon()
        syncCommunity()
        syncNotifications()
        syncCalendar()
    }

    // MARK: Plans and notifications

    /// When the film should be over: trailers (about 10 to 20 minutes, by cinema) plus its running time (or 2 h 10).
    func planEnd(_ id: String, _ p: Plan) -> Date? {
        endOf(id, day: p.d, time: p.t, cinema: p.cn)
    }

    private func syncNotifications() {
        let alerts: [PlanAlert] = plans.compactMap { entry -> PlanAlert? in
            let p = entry.value
            guard p.ok == true, let end = planEnd(entry.key, p) else { return nil }
            return PlanAlert(id: entry.key, title: p.title ?? index[entry.key]?.title ?? String(localized: "your film"), cinema: p.cn, end: end)
        }
        // Reminders keep coming (and the app icon keeps its badge) until the film is rated or marked as seen
        Notifier.shared.schedule(alerts)
    }

    /// Mirrors confirmed plans into the calendar chosen in Settings (when turned on).
    func syncCalendar() {
        let items: [CalendarItem] = plans.compactMap { entry -> CalendarItem? in
            let p = entry.value
            guard p.ok == true, seen[entry.key] == nil, let start = D.stamp(day: p.d, time: p.t) else { return nil }
            let film = index[entry.key]
            let address = p.ca ?? cinema(named: p.cn)?.address ?? ""
            return CalendarItem(id: entry.key,
                                title: "🎬 " + (p.title ?? film?.title ?? "Cinema"),
                                start: start,
                                end: planEnd(entry.key, p) ?? start.addingTimeInterval(150 * 60),
                                location: address.isEmpty ? p.cn : p.cn + ", " + address,
                                notes: [film?.dir.map { String(localized: "Directed by \($0)") }, film?.story, String(localized: "Planned in Sloth Cinema")].compactMap { $0 }.joined(separator: "\n\n"))
        }
        CalendarSync.shared.sync(items)
    }

    // MARK: Showtimes

    func sameCinema(_ a: String, _ b: String) -> Bool {
        let x = a.folded, y = b.folded
        guard !x.isEmpty, !y.isEmpty else { return false }
        return x == y || x.contains(y) || y.contains(x)
    }

    /// Showtimes of a film at one cinema, from today on: [day: [times]].
    func showtimes(for id: String, at cinemaName: String) -> [String: [String]] {
        guard let list = showtimes[id]?.cinemas else { return [:] }
        let today = D.today
        var out: [String: Set<String>] = [:]
        for c in list where sameCinema(c.name ?? "", cinemaName) {
            for (day, times) in c.times ?? [:] where day >= today {
                out[day, default: []].formUnion(times)
            }
        }
        return out.mapValues { $0.sorted() }
    }

    /// The film's sessions at a cinema on a day, from now on, in the order you like them: your
    /// version first (or only, for foreign films, when you said it's a must).
    func sessions(_ id: String, at cinemaName: String, on day: String) -> [Session] {
        guard let list = showtimes[id]?.cinemas, !cinemaName.isEmpty, day >= D.today else { return [] }
        let now = D.stampString(Date()).time
        var times = Set<String>()
        var versions: [String: String] = [:]
        for c in list where sameCinema(c.name ?? "", cinemaName) {
            for t in c.times?[day] ?? [] where day > D.today || t >= now {
                times.insert(t)
                if let v = c.ver?[day]?[t] { versions[t] = v }
            }
        }
        let all = times.sorted().map { Session(time: $0, version: versions[$0]) }
        return ordered(all, for: id)
    }

    /// Applies your version preference to a film's sessions.
    func ordered(_ all: [Session], for id: String) -> [Session] {
        let pref = VersionPrefs.pref(for: index[id])
        guard pref != "any", index[id]?.isFrench != true else { return all }
        func wanted(_ s: Session) -> Bool { pref == "vo" ? s.isOriginal : s.version == "VF" }
        if VersionPrefs.must(for: index[id]) {
            return all.filter { $0.version == nil || wanted($0) }
        }
        return all.filter { wanted($0) } + all.filter { !wanted($0) }
    }

    /// Sessions in the version you prefer when there are some, otherwise all of them.
    func preferredPool(_ all: [Session], for id: String) -> [Session] {
        let pref = VersionPrefs.pref(for: index[id])
        guard pref != "any", index[id]?.isFrench != true else { return all }
        let mine = all.filter { pref == "vo" ? $0.isOriginal : $0.version == "VF" }
        return mine.isEmpty ? all : mine
    }

    /// The version of one session, when known.
    func version(_ id: String, at cinemaName: String, day: String, time: String) -> String? {
        for c in showtimes[id]?.cinemas ?? [] where sameCinema(c.name ?? "", cinemaName) {
            if let v = c.ver?[day]?[time] { return v }
        }
        return nil
    }

    /// Hide films you've seen from Films, cinemas and search (My profile).
    var hideSeen: Bool { UserDefaults.standard.object(forKey: "hideSeen") as? Bool ?? true }

    /// Every film with a session in the coming days (today to next Tuesday), for the Films page.
    var nowShowing: [Film] {
        let today = D.today
        // Worked out once: inside the loop it ran for every day of every cinema of every film
        let last = max(D.addDays(currentWeek, 6), D.addDays(today, 6))
        let ids = showtimes.compactMap { entry -> String? in
            let days = (entry.value.cinemas ?? []).flatMap { ($0.times ?? [:]).keys }
            return days.contains { $0 >= today && $0 <= last } ? entry.key : nil
        }
        let set = Set(ids)
        return films.filter { set.contains($0.id) && !(hideSeen && seen[$0.id] != nil) }
    }

    /// Films showing at a cinema, with their next day of sessions.
    func filmsShowing(at cinemaName: String) -> [Film] {
        let today = D.today
        return showtimes.compactMap { entry -> Film? in
            let shows = (entry.value.cinemas ?? []).contains { c in
                sameCinema(c.name ?? "", cinemaName) && (c.times ?? [:]).keys.contains { $0 >= today }
            }
            return shows ? index[entry.key] : nil
        }
    }

    /// The first day (from today) a film has sessions at a cinema, with them.
    func nextSessions(_ id: String, at cinemaName: String) -> (day: String, sessions: [Session])? {
        for i in 0..<14 {
            let d = D.addDays(D.today, i)
            let s = sessions(id, at: cinemaName, on: d)
            if !s.isEmpty { return (d, s) }
        }
        return nil
    }

    /// Today's remaining screenings of a film, at your cinemas if any show it, else anywhere.
    func todayScreenings(_ id: String) -> (rows: [ScreeningRow], mine: Bool) {
        guard let list = showtimes[id]?.cinemas else { return ([], false) }
        let today = D.today
        let now = D.stampString(Date()).time
        let rows: [ScreeningRow] = list.compactMap { c -> ScreeningRow? in
            guard let name = c.name, let times = c.times?[today] else { return nil }
            let left = ordered(times.filter { $0 >= now }.sorted().map { Session(time: $0, version: c.ver?[today]?[$0]) }, for: id)
            return left.isEmpty ? nil : ScreeningRow(cinema: name, times: left.map { $0.time }, sessions: left)
        }
        let mine = rows.filter { r in myCinemas.contains { sameCinema($0, r.cinema) } }
        return mine.isEmpty ? (Array(rows.prefix(8)), false) : (mine, true)
    }

    /// Plans you confirmed whose film has finished: time to say how it was.
    var duePlans: [(Film, Plan)] {
        let now = Date()
        return plannedFilms.filter { item in
            guard item.1.ok == true, let end = planEnd(item.0.id, item.1) else { return false }
            return end < now
        }
    }

    func planFilm(_ f: Film, day: String, time: String, cinemaName: String) {
        favs.insert(f.id)
        plans[f.id] = Plan(d: day, t: time, cn: cinemaName, ca: cinema(named: cinemaName)?.address, title: f.title, fd: f.date, ok: true,
                           w: plans[f.id]?.w)
        saveUser()
        Notifier.shared.requestPermission()
    }

    func confirmPlan(_ id: String) {
        guard var p = plans[id] else { return }
        p.ok = true
        plans[id] = p
        saveUser()
        Notifier.shared.requestPermission()
    }

    func removePlan(_ id: String) {
        plans[id] = nil
        saveUser()
    }

    /// "I'm not going to see it": drops the plan and the favourite.
    func dropPlan(_ id: String) {
        plans[id] = nil
        favs.remove(id)
        saveUser()
    }

    func openCheckIn(_ id: String, action: String) {
        guard index[id] != nil else { return }
        checkIn = CheckIn(id: id, action: action)
    }

    func setSeenDate(_ id: String, _ day: String) {
        guard var s = seen[id] else { return }
        s.d = day
        seen[id] = s
        saveUser()
    }

    func updateCustomSeen(_ id: String, title: String, day: String, rating: Int, category: Cat, poster: String? = nil, half: Bool = false) {
        guard var s = seen[id] else { return }
        s.t = title; s.d = day; s.r = max(0, min(5, rating)); s.c = category.rawValue
        s.h = half ? true : nil
        if let poster { s.p = poster }
        seen[id] = s
        saveUser()
    }

    func isFav(_ id: String) -> Bool { favs.contains(id) }

    func toggleFav(_ f: Film) {
        if favs.contains(f.id) {
            favs.remove(f.id)
            plans[f.id] = nil
        } else {
            favs.insert(f.id)
            ensurePlan(f)
        }
        saveUser()
    }

    /// Your cinemas first (one that suits the film if possible), then the ones you go to most,
    /// otherwise a typical one.
    func defaultCinema(for f: Film) -> Cinema {
        let mine = myCinemas.compactMap { cinema(named: $0) }
        if let c = mine.first(where: { $0.type == f.venueType }) ?? mine.first { return c }
        if let c = habits.cinemas.lazy.compactMap({ self.cinema(named: $0) }).first { return c }
        return cinemas.first { $0.type == f.venueType } ?? cinemas.first ?? Cinema.defaults[0]
    }

    /// The built-in cinemas plus any you added from Apple Maps.
    var allCinemas: [Cinema] {
        let names = Set(cinemas.map { $0.name })
        return cinemas + extraCinemas.filter { !names.contains($0.name) }
    }

    func cinema(named n: String) -> Cinema? { allCinemas.first { $0.name == n } }

    func isPreferred(_ name: String) -> Bool { myCinemas.contains(name) }

    func togglePreferred(_ c: Cinema) {
        if let i = myCinemas.firstIndex(of: c.name) {
            myCinemas.remove(at: i)
        } else {
            if cinema(named: c.name) == nil { extraCinemas.append(c) }
            myCinemas.append(c.name)
            AlertPrefs.setCinemaMode(c.name, 1)    // a starred cinema joins the notification list
        }
        saveUser()
    }

    /// Remembers a cinema found on Apple Maps so plans and directions can use it.
    func addExtra(_ c: Cinema) {
        guard cinema(named: c.name) == nil else { return }
        extraCinemas.append(c)
        saveUser()
    }

    /// A favourite you haven't seen gets a provisional plan: a session still to come at one of your cinemas,
    /// on the day and near the time you usually go (Saturday evening until the app knows your habits).
    /// Without any known session, a guess for that day at your usual cinema, never one already past.
    func ensurePlan(_ f: Film) {
        guard seen[f.id] == nil, plans[f.id] == nil else { return }
        let h = habits
        let usual = h.usualTime ?? "20:00"
        let start = f.date > D.today ? f.date : D.today
        var day = h.nextUsualDay(from: start)
        if day == D.today, usual <= D.stampString(Date()).time { day = h.nextUsualDay(from: D.addDays(day, 1)) }
        if let s = plannable(f, day: day, near: usual, h) {
            plans[f.id] = Plan(d: s.day, t: s.time, cn: s.cinema.name, ca: s.cinema.address, title: f.title, fd: f.date)
        } else {
            let c = defaultCinema(for: f)
            plans[f.id] = Plan(d: day, t: usual, cn: c.name, ca: c.address, title: f.title, fd: f.date)
        }
    }

    /// The session to suggest: at your starred cinemas, then the ones you go to most; on your usual day if one of
    /// them shows the film then, otherwise on the first day one does.
    private func plannable(_ f: Film, day: String, near usual: String, _ h: Habits) -> (cinema: Cinema, day: String, time: String)? {
        let mine = myCinemas.compactMap { cinema(named: $0) }
        let suited = mine.filter { $0.type == f.venueType } + mine.filter { $0.type != f.venueType }
        for list in [suited, h.cinemas.compactMap { cinema(named: $0) }] {
            for c in list {
                if let t = Habits.closest(sessions(f.id, at: c.name, on: day).map(\.time), to: usual) { return (c, day, t) }
            }
            let next = list.compactMap { c in nextSessions(f.id, at: c.name).map { (c, $0.day, $0.sessions) } }
            if let (c, d, s) = next.min(by: { $0.1 < $1.1 }), let t = Habits.closest(s.map(\.time), to: usual) { return (c, d, t) }
        }
        return nil
    }

    /// Whether a cinema's programme for a day is out: some only give the current day's sessions.
    func timesKnown(at cinemaName: String, on day: String) -> Bool {
        showtimes.values.contains { s in
            (s.cinemas ?? []).contains { sameCinema($0.name ?? "", cinemaName) && !($0.times?[day] ?? []).isEmpty }
        }
    }

    /// Any change you make to a plan confirms it.
    func updatePlan(_ id: String, _ p: Plan) {
        var np = p
        np.ok = true
        plans[id] = np
        saveUser()
        Notifier.shared.requestPermission()
    }

    func setSeen(_ f: Film, rating: Int, on day: String) {
        // Where and when you went (from your plan) teaches the app your habits.
        let p = plans[f.id]
        // A suggestion you never confirmed doesn't say where you went
        let went = p?.ok == true ? p : nil
        let old = seen[f.id]
        // Already seen, and back from a plan on another day: a rewatch, the first viewing stays as it was
        if let old, let p, day != old.d {
            recordRewatch(f, plan: p, day: day, rating: rating > 0 ? Double(rating) : nil)
            return
        }
        plans[f.id] = nil
        favs.remove(f.id)          // seen: it leaves One To Watch
        seen[f.id] = SeenEntry(d: day, r: max(0, min(5, rating)), t: f.title, fd: f.date, c: f.cat, dir: f.dir, o: f.origin, orig: f.orig,
                               cn: went?.cn ?? old?.cn, tm: went?.t ?? old?.tm, h: old?.r == rating ? old?.h : nil, w: old?.w ?? p?.w, k: old?.k, cr: old?.cr, hm: went != nil ? false : old?.hm)
        seen[f.id]?.ag = old?.ag
        saveUser()
        if old == nil { checkMilestones() }
        updateDoneCinemas(notify: false)
    }

    /// Records where you saw a film (from its page, when there was no plan).
    func setSeenCinema(_ id: String, _ name: String?) {
        guard var s = seen[id] else { return }
        s.cn = name?.nilIfEmpty
        if s.cn != nil { s.hm = false }
        seen[id] = s
        saveUser()
    }

    @discardableResult
    func addCustomSeen(title: String, day: String, rating: Int, category: Cat, poster: String? = nil, half: Bool = false) -> String? {
        let t = title.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return nil }
        let id = "custom_" + slug(t) + "_" + day
        seen[id] = SeenEntry(d: day, r: max(0, min(5, rating)), t: t, fd: nil, c: category.rawValue, dir: nil, o: nil, orig: nil, p: poster,
                             h: half ? true : nil)
        saveUser()
        checkMilestones()
        return id
    }

    /// Marks a film as seen with a rating in half stars (3.5 = three and a half).
    func setSeen(_ f: Film, value: Double, on day: String) {
        let v = max(0, min(5, value))
        if let old = seen[f.id], let p = plans[f.id], day != old.d {
            recordRewatch(f, plan: p, day: day, rating: v > 0 ? v : nil)
            return
        }
        setSeen(f, rating: Int(v), on: day)
        let half = v - Double(Int(v)) >= 0.5
        if seen[f.id]?.h != (half ? true : nil) {
            seen[f.id]?.h = half ? true : nil
            saveUser()
        }
    }

    /// Who's coming to a planned film.
    func setPlanCompanions(_ id: String, _ people: [String]) {
        guard plans[id] != nil else { return }
        plans[id]?.w = people.isEmpty ? nil : people
        saveUser()
    }

    /// Adds someone to the people you usually go with.
    func addCompanion(_ name: String) {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty, !companions.contains(where: { $0.caseInsensitiveCompare(n) == .orderedSame }) else { return }
        companions.append(n)
    }

    /// Who you saw a film with.
    func setCompanions(_ id: String, _ people: [String]) {
        guard seen[id] != nil else { return }
        seen[id]?.w = people.isEmpty ? nil : people
        saveUser()
    }

    /// A planned session of a film you'd already seen: one more viewing, and your new rating if you gave one.
    private func recordRewatch(_ f: Film, plan p: Plan, day: String, rating: Double?) {
        plans[f.id] = nil
        favs.remove(f.id)
        addViewing(f.id, Viewing(d: day, hm: false, cn: p.cn, tm: p.t, w: p.w))
        if let rating {
            seen[f.id]?.r = Int(rating)
            seen[f.id]?.h = rating - Double(Int(rating)) >= 0.5 ? true : nil
            seen[f.id]?.cr = nil
        }
        saveUser()
        updateDoneCinemas(notify: false)
    }

    func removeSeen(_ id: String) {
        seen[id] = nil
        if let f = index[id], favs.contains(id) { ensurePlan(f) }
        saveUser()
    }

    // MARK: Lookups

    var currentWeek: String { D.weekOf(D.today) }

    /// This week if loaded, otherwise the nearest loaded week.
    var defaultWeek: String {
        let w = currentWeek
        if byWeek[w] != nil { return w }
        return weeks.first { $0 >= w } ?? weeks.last ?? w
    }

    func films(in week: String) -> [Film] { byWeek[week] ?? [] }

    func search(_ q: String) -> [Film] {
        let words = q.folded.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return [] }
        return films.filter { f in
            let t = f.searchText
            return words.allSatisfy { t.contains($0) }
        }.sorted { $0.date > $1.date }
    }

    var plannedFilms: [(Film, Plan)] {
        plans.compactMap { k, p in index[k].map { ($0, p) } }
            .sorted { ($0.1.d + $0.1.t) < ($1.1.d + $1.1.t) }
    }

    var otherFavourites: [Film] {
        favs.compactMap { index[$0] }.filter { plans[$0.id] == nil }.sorted { $0.date > $1.date }
    }

    /// For a year: films watched, and watched plus films still planned that year ("25 (28)").
    func yearCounts(_ y: Int) -> (watched: Int, total: Int) {
        let prefix = String(y)
        let watched = seen.values.filter { $0.d.hasPrefix(prefix) }.count
        let planned = plans.filter { $0.value.d.hasPrefix(prefix) && seen[$0.key] == nil }.count
        return (watched, watched + planned)
    }

    var seenYears: [Int] {
        var ys = Set(seen.values.compactMap { Int($0.d.prefix(4)) })
        ys.formUnion(plans.values.compactMap { Int($0.d.prefix(4)) })
        ys.insert(D.cal.component(.year, from: Date()))
        return ys.sorted(by: >)
    }

    func watched(inYear y: Int) -> [(String, SeenEntry)] {
        seen.filter { $0.value.d.hasPrefix(String(y)) }
            .map { ($0.key, $0.value) }
            .sorted { $0.1.d > $1.1.d }
    }

    /// Showtimes from today on, earliest first.
    func showings(for id: String) -> [Showing] {
        guard let s = showtimes[id], let list = s.cinemas else { return [] }
        let today = D.today
        var out: [Showing] = []
        for c in list {
            for (day, times) in c.times ?? [:] where day >= today {
                for t in times { out.append(Showing(day: day, time: t, cinema: c.name ?? String(localized: "Cinema"), address: c.address ?? "")) }
            }
        }
        return out.sorted { ($0.day + $0.time) < ($1.day + $1.time) }
    }

    var dataSummary: String {
        guard let first = weeks.first, let last = weeks.last else { return String(localized: "No films loaded.") }
        return String(localized: "\(films.count) films · \(weeks.count) weeks · \(D.fmt(first, "d MMM yyyy")) to \(D.fmt(last, "d MMM yyyy"))")
    }
}
