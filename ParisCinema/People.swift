import SwiftUI

// MARK: - Actors and directors: all their films that the app knows

enum PersonRole: String, Hashable, CaseIterable, Sendable {
    case actor, director, producer

    /// What they did, short enough for the switch on their page.
    var work: String {
        switch self {
        case .actor: return String(localized: "Acting")
        case .director: return String(localized: "Directing")
        case .producer: return String(localized: "Producing")
        }
    }

    /// Which role someone is known for: a director also plays small parts and produces a lot.
    var weight: Int { self == .director ? 6 : self == .actor ? 3 : 1 }

    var title: String {
        switch self {
        case .actor: return String(localized: "Actor")
        case .director: return String(localized: "Director")
        case .producer: return String(localized: "Producer")
        }
    }
}

extension Store {
    /// "A, B, C" → ["A", "B", "C"], trimmed, empty ones dropped.
    nonisolated static func names(_ s: String?) -> [String] {
        (s ?? "").components(separatedBy: CharacterSet(charactersIn: ",/"))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// How well known and liked a film is: its audience rating, a bonus for big hits in France.
    /// (Admissions are only known for recent films, so they only add a little.)
    func fame(_ f: Film) -> Double {
        var score = f.spect ?? f.average ?? 2.5
        if let total = boxOffice[f.id]?.last?.total {
            score += total >= 1_000_000 ? 0.5 : total >= 300_000 ? 0.25 : 0
        }
        return score
    }

    /// Every film with this person, best known first. `namesake`: 1, 2… for the others with that name.
    /// `among`: the listings to look in, when they're known; else all of them.
    func films(with name: String, as role: PersonRole, namesake: Int = 0, among: [Film]? = nil) -> [Film] {
        let key = name.folded
        func listed(_ f: Film) -> Bool {
            // "Two People (Their Company)": anyone named there
            let names = role == .actor ? f.cast : role == .director ? f.dir : f.prod?.replacingOccurrences(of: "[()]", with: ",", options: .regularExpression)
            return Store.names(names).contains { $0.folded == key }
        }
        let all: [Film]
        if credits.isEmpty {
            // Until the credits are downloaded: the names in the lists, and the well-known actors
            let cast = role == .actor ? casts.films(with: name) : []
            all = index.values.filter { cast.contains($0.id) || listed($0) }
        } else {
            // The credits, and the films they don't have (this week's new ones), but not a namesake's
            let (theirs, namesakes) = credits.films(of: name, as: role, namesake: namesake)
            all = theirs.compactMap { index[$0] }
                + (namesake > 0 ? [] : among ?? films + history).filter { !theirs.contains($0.id) && !namesakes.contains($0.id) && listed($0) }.compactMap { index[$0.id] }
        }
        // How many people rated a film is only known in the catalogue: a film back in cinemas takes its copy's
        let copies = Dictionary(grouping: all) { $0.title.lettersOnly }
        func votes(_ f: Film) -> Int {
            homeById[f.id]?.v ?? (copies[f.title.lettersOnly] ?? []).filter { same($0, f) }.compactMap { homeById[$0.id]?.v }.max() ?? 0
        }
        return once(all).map { ($0, votes($0), fame($0)) }
            .sorted { a, b in (a.1, a.2, a.0.date) > (b.1, b.2, b.0.date) }.map(\.0)
    }

    /// Each film once: a film can be in several lists (in cinemas again, released since 2015, to watch at home)
    /// under different ids. The one kept is the one you've seen or put in OTW, then the one from the cinema lists.
    /// In a search, one that's in cinemas now comes before them all: it's the one with the session times.
    func once(_ list: [Film], playingFirst: Bool = false) -> [Film] {
        func rank(_ f: Film) -> Int {
            if playingFirst, currentIds.contains(f.id), inCinemasNow(f) { return -1 }
            return seen[f.id] != nil ? 0 : favs.contains(f.id) ? 1 : currentIds.contains(f.id) ? 2 : isCatalogueOnly(f.id) ? 4 : 3
        }
        var out: [Film] = []
        for (_, copies) in Dictionary(grouping: list, by: { $0.title.lettersOnly }) {
            if copies.count == 1 { out += copies; continue }
            var kept: [Film] = []
            for f in copies.sorted(by: { (rank($0), fame($1), $0.id) < (rank($1), fame($0), $1.id) })
            where !kept.contains(where: { same($0, f) }) {
                kept.append(f)
            }
            out += kept
        }
        return out
    }

    private func same(_ a: Film, _ b: Film) -> Bool {
        if isCatalogueOnly(a.id), isCatalogueOnly(b.id), let x = homeById[a.id], let y = homeById[b.id] { return Store.sameInCatalogue(x, y) }
        return Store.sameFilm(a, b)
    }

    /// Search results, each film once across the lists, in their order.
    func searchOnce(_ lists: [Film]...) -> [[Film]] {
        let kept = Set(once(lists.flatMap { $0 }, playingFirst: true).map(\.id))
        return lists.map { $0.filter { kept.contains($0.id) } }
    }

    /// Two entries with the same title that are one film, and not a remake or the short film it grew from
    /// (The Killer by John Woo, 1989 and 2024).
    nonisolated static func sameFilm(_ a: Film, _ b: Film) -> Bool {
        if let x = a.ac, let y = b.ac { return x == y }
        guard sameDirector(a.dir, b.dir) else { return false }
        if let x = a.duration, let y = b.duration, abs(x - y) * 5 > max(x, y) { return false }
        let ca = nameWords(a.cast), cb = nameWords(b.cast)
        guard !ca.isEmpty, !cb.isEmpty, ca.isDisjoint(with: cb) else { return true }
        if otherActors.contains(a.id) || otherActors.contains(b.id) { return true }
        // No actor in common: names written in another alphabet, if it's from the same years
        let foreign = [a.cast, b.cast].contains { ($0 ?? "").folded.unicodeScalars.contains { $0.value > 0x2FF && $0.properties.isAlphabetic } }
        if let x = a.duration, let y = b.duration, abs(x - y) > 5 { return false }  // filmed twice, in two languages
        return foreign && abs((Int(a.firstYear) ?? 0) - (Int(b.firstYear) ?? 9999)) <= 3
    }

    /// A director in common: "Bong Joon Ho" and "Bong Joon-ho", but not John Ford and John Huston.
    nonisolated static func sameDirector(_ a: String?, _ b: String?) -> Bool {
        let na = names(a).map { ($0.folded, nameWords($0)) }, nb = names(b).map { ($0.folded, nameWords($0)) }
        return na.contains { x in
            nb.contains { y in x.0 == y.0 || (x.1.count > 1 && (x.1 == y.1 || x.1.intersection(y.1).count > 1)) }
        }
    }

    /// Checked by hand: one film whose two lists name other actors (the French voices, or the supporting parts).
    private nonisolated static let otherActors: Set<String> = [
        "2026-08-12_l-ile",
        "rep-222799",
        "2023-10-25_chambre-666",
        "2022-11-30_meurtre-dans-un-jardin-anglais",
        "2019-06-19_dans-les-tenebres",
        "2025-11-26_un-ete-chez-grand-pere",
        "2023-04-19_pompoko",
        "2018-03-14_l-ami-americain",
        "2018-03-14_l-etat-des-choses",
        "2015-03-18_before-we-go",
        "2025-11-05_hotel-de-france",
        "2017-11-22_le-consul-de-bordeaux",
        "2018-05-09_leo-et-les-extra-terrestres",
        "2019-11-20_l-audition",
        "2020-01-29_la-bataille-geante-de-boules-de-neige-2-l-incroyable-course-de-luge",
        "2021-07-07_fritzi",
        "2021-11-10_empathie",
        "2022-02-16_la-nuit-des-femmes",
        "2022-11-16_qui-a-peur-de-pauline-kael",
        "2025-07-16_confusion-chez-confucius",
        "2025-07-16_mahjong",
    ]

    /// "Bong Joon-ho" → ["bong", "joon"]
    private nonisolated static func nameWords(_ s: String?) -> Set<String> {
        Set((s ?? "").folded.lowercased().split { !("a"..."z").contains($0) }.map(String.init).filter { $0.count > 2 })
    }

    func filmCount(with name: String, as role: PersonRole) -> Int {
        let key = name.folded
        return index.values.reduce(0) { n, f in
            let list = role == .actor ? Store.names(f.cast) : Store.names(f.dir)
            return n + (list.contains { $0.folded == key } ? 1 : 0)
        }
    }
}

extension String {
    /// "Star Wars : Episode III" and "Star Wars, épisode III" → the same letters
    var lettersOnly: String {
        let s = folded.lowercased().filter { $0.isLetter || $0.isNumber }
        return s.isEmpty ? self : s
    }
}

extension Film {
    /// The year it was made, for an old film back in cinemas (whose date is this year's).
    var firstYear: String {
        if isRepertory || category == .R, let o = orig, o.count == 4, Int(o) != nil { return o }
        return year
    }
}

/// One actor or director: every film of theirs that the app knows, best known or newest first.
struct PersonView: View {
    @Environment(Store.self) private var store
    let name: String
    let role: PersonRole
    var namesake = 0
    /// Another of their roles, picked at the top of the page.
    @State private var picked: PersonRole?
    @State private var roles: [PersonFound] = []
    @State private var films: [Film]?
    @State private var newest = false

    var body: some View {
        let known = films ?? []
        let list = newest ? known.sorted { ($0.firstYear, $0.date) > ($1.firstYear, $1.date) } : known
        let seenCount = known.filter { store.seen[$0.id] != nil }.count
        List {
            if roles.count > 1 {
                Picker("Role", selection: Binding { picked ?? role } set: { picked = $0 }) {
                    ForEach(roles) { Text($0.role.work).tag($0.role) }
                }
                .pickerStyle(.segmented)
            }
            if known.count > 1 {
                Picker("Sort", selection: $newest) {
                    Text("Best known").tag(false)
                    Text("Newest").tag(true)
                }
                .pickerStyle(.segmented)
            }
            Section {
                ForEach(list) { f in
                    // Not `value:`: this page is opened as a view, and a film pushed by value would go under it
                    NavigationLink { FilmDetailView(id: f.id) } label: {
                        HStack(spacing: 12) {
                            PosterTile(title: f.title, cat: f.category, width: 40, url: f.poster, year: f.year, orig: f.orig)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(f.title).font(.headline).lineLimit(2)
                                Text([f.firstYear, f.genres.first.map { Film.genreLabel($0) }].compactMap { $0 }.joined(separator: " · "))
                                    .font(.caption).foregroundStyle(Color.secondary)
                                HStack(spacing: 6) {
                                    if let a = f.spect { Text(String(localized: "Audience \(String(format: "%.1f", locale: StoryText.locale, a))")) }
                                    if let w = store.boxOffice[f.id]?.last {
                                        Text(String(localized: "\(w.total.grouped) admissions"))
                                    }
                                }
                                .font(.caption2).foregroundStyle(Color.secondary)
                            }
                            Spacer()
                            if store.seen[f.id] != nil {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                    .accessibilityLabel(String(localized: "Seen"))
                            }
                        }
                    }
                }
            } header: {
                if films != nil { Text(list.count == 1 ? String(localized: "1 film") : String(localized: "\(list.count) films")) }
            } footer: {
                if films != nil {
                    Text(seenCount == 0 ? String(localized: "Every film of theirs that Sloth Cinema knows.")
                                        : String(localized: "You've seen \(seenCount) of them. Every film of theirs that Sloth Cinema knows."))
                }
            }
        }
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: [store.credits.built, (picked ?? role).rawValue]) {
            roles = store.credits.roles(of: name, as: role, namesake: namesake)
            let now = roles.first { $0.role == picked }
            films = store.films(with: name, as: now?.role ?? role, namesake: now?.namesake ?? namesake)
        }
    }
}

/// Someone in the search results: their photo, what they do, how many films, and one to tell them by.
struct PersonFoundRow: View {
    @Environment(Store.self) private var store
    let person: PersonFound

    var body: some View {
        HStack(spacing: 12) {
            CreditPhoto(credit: Credit(name: person.name, face: person.face))
            VStack(alignment: .leading, spacing: 2) {
                Text(person.name).font(.headline)
                Text(person.role.title + " · " + (person.films == 1 ? String(localized: "1 film") : String(localized: "\(person.films) films")))
                    .font(.subheadline).foregroundStyle(.secondary)
                if let t = person.knownFor { Text(t).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(String(localized: "Shows all their films"))
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] + 56 }
    }
}

/// The credits lines of a film page: one row per name, each opening all their films.
struct PeopleLinks: View {
    let label: String
    let names: String?
    let role: PersonRole
    var limit = 6

    var body: some View {
        let list = Array(Store.names(names).prefix(limit))
        ForEach(Array(list.enumerated()), id: \.element) { i, n in
            NavigationLink {
                PersonView(name: n, role: role)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    if i == 0 { Text(LocalizedStringKey(label)).font(.caption).foregroundStyle(Color.secondary) }
                    Text(n)
                }
            }
            .accessibilityHint(String(localized: "Shows all their films"))
        }
    }
}

// MARK: - Posters kept on the phone

extension Store {
    /// Downloads the posters of last week's, this week's and the next two weeks' releases, plus your OTW films,
    /// so slideshows and film pages show them straight away, even without a connection.
    func prefetchPosters() {
        let from = D.addDays(D.today, -7), to = D.addDays(D.today, 14)
        var list = films.filter { $0.date >= from && $0.date <= to }.compactMap { $0.poster }
        list += favs.compactMap { index[$0]?.poster }
        let urls = Array(Set(list.compactMap { URL(string: $0) }).prefix(160))
        Task.detached(priority: .utility) {
            for u in urls {
                let req = URLRequest(url: u)
                if URLCache.shared.cachedResponse(for: req) != nil { continue }
                guard let (data, resp) = try? await URLSession.shared.data(for: req),
                      (resp as? HTTPURLResponse)?.statusCode == 200 else { continue }
                URLCache.shared.storeCachedResponse(CachedURLResponse(response: resp, data: data), for: req)
            }
        }
    }
}
