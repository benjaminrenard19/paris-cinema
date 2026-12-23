import SwiftUI

// MARK: - Actors and directors: their best-known films, from every film the app knows (2015 to now)

enum PersonRole: String, Hashable {
    case actor, director

    var title: String {
        self == .actor ? String(localized: "Actor") : String(localized: "Director")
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

    /// The films with this person, best known first.
    func films(with name: String, as role: PersonRole, limit: Int = 12) -> [Film] {
        let key = name.folded
        // An actor's films from the full casts too: the listings only name the two or three leads
        let cast = role == .actor ? casts.films(with: name) : []
        let all = index.values.filter { f in
            if cast.contains(f.id) { return true }
            let list = role == .actor ? Store.names(f.cast) : Store.names(f.dir)
            return list.contains { $0.folded == key }
        }
        return Array(all.sorted { a, b in
            let fa = fame(a), fb = fame(b)
            return fa != fb ? fa > fb : a.date > b.date
        }.prefix(limit))
    }

    func filmCount(with name: String, as role: PersonRole) -> Int {
        let key = name.folded
        return index.values.reduce(0) { n, f in
            let list = role == .actor ? Store.names(f.cast) : Store.names(f.dir)
            return n + (list.contains { $0.folded == key } ? 1 : 0)
        }
    }
}

/// One actor or director: the films of theirs that the app knows, best known first.
struct PersonView: View {
    @Environment(Store.self) private var store
    let name: String
    let role: PersonRole

    var body: some View {
        let list = store.films(with: name, as: role)
        let seenCount = store.films(with: name, as: role, limit: 500).filter { store.seen[$0.id] != nil }.count
        List {
            Section {
                ForEach(list) { f in
                    NavigationLink(value: f.id) {
                        HStack(spacing: 12) {
                            PosterTile(title: f.title, cat: f.category, width: 40, url: f.poster, year: f.year, orig: f.orig)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(f.title).font(.headline).lineLimit(2)
                                Text([f.year, f.genres.first.map { Film.genreLabel($0) }].compactMap { $0 }.joined(separator: " · "))
                                    .font(.caption).foregroundStyle(.secondary)
                                HStack(spacing: 6) {
                                    if let a = f.spect { Text(String(localized: "Audience \(String(format: "%.1f", a))")) }
                                    if let w = store.boxOffice[f.id]?.last {
                                        Text(String(localized: "\(w.total.grouped) admissions"))
                                    }
                                }
                                .font(.caption2).foregroundStyle(.secondary)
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
                Text("Best-known films")
            } footer: {
                Text(seenCount == 0 ? String(localized: "Films released in France since 2015 that Sloth Cinema knows, the most seen first.")
                                    : String(localized: "You've seen \(seenCount) of them. Films released in France since 2015 that Sloth Cinema knows, the most seen first."))
            }
        }
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The credits lines of a film page: one row per name, each opening their best-known films.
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
                    if i == 0 { Text(LocalizedStringKey(label)).font(.caption).foregroundStyle(.secondary) }
                    Text(n)
                }
            }
            .accessibilityHint(String(localized: "Shows their best-known films"))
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
