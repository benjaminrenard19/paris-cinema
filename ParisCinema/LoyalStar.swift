import SwiftUI

// MARK: - Your loyal star
// The actor you've seen every year for the longest: one film or more each year, up to the story's year.

struct LoyalStar: Hashable, Identifiable {
    let star: YearStar
    /// The first year of the run.
    let since: Int
    /// For each year of the run, the latest first: the film of theirs you rated best.
    let years: [Year]
    var id: String { star.name }

    struct Year: Hashable, Identifiable {
        let year: Int
        let film: RatedFilm
        var id: Int { year }
    }
}

extension Store {
    /// Up to three, the longest run first; then the most films, the best rated, the biggest parts.
    /// A run is two years or more, without a gap.
    func loyalStars(year: Int) -> [LoyalStar] {
        struct Seen { let name: String; var films: [Int: [WatchedFilm]] = [:]; var parts = 0 }
        var found: [String: Seen] = [:]
        for (id, entry) in seen {
            guard let y = Int(entry.d.prefix(4)), y <= year else { continue }
            let film = WatchedFilm(id: id, entry: entry, film: index[id])
            var done = Set<String>()
            for (place, name) in actors(in: film).enumerated() where done.insert(name.folded).inserted {
                var e = found[name.folded] ?? Seen(name: name)
                e.films[y, default: []].append(film)
                e.parts += place
                found[name.folded] = e
            }
        }
        struct Run { let key: String; let seen: Seen; let since: Int; let films: [WatchedFilm]; let stars: Double }
        var runs: [Run] = []
        for (key, e) in found where e.films[year] != nil && e.films[year - 1] != nil {
            var since = year
            while e.films[since - 1] != nil { since -= 1 }
            let films = (since...year).flatMap { e.films[$0] ?? [] }
            runs.append(Run(key: key, seen: e, since: since, films: films, stars: films.reduce(0) { $0 + $1.entry.value }))
        }
        runs.sort { a, b in
            if a.since != b.since { return a.since < b.since }
            if a.films.count != b.films.count { return a.films.count > b.films.count }
            if a.stars != b.stars { return a.stars > b.stars }
            if a.seen.parts != b.seen.parts { return a.seen.parts < b.seen.parts }
            return a.key < b.key
        }
        return runs.prefix(3).map { r in
            let years = (r.since...year).reversed().compactMap { y -> LoyalStar.Year? in
                let best = (r.seen.films[y] ?? []).min { a, b in
                    a.entry.value != b.entry.value ? a.entry.value > b.entry.value : (a.entry.d, a.id) < (b.entry.d, b.id)
                }
                return best.map { .init(year: y, film: RatedFilm($0)) }
            }
            return LoyalStar(star: YearStar(name: r.seen.name, count: r.films.count, minutes: nil, face: casts.face(r.seen.name)),
                             since: r.since, years: years)
        }
    }
}

/// Their face in a gold star and a film for each year, then the silver and bronze ones.
struct LoyalStoryPage: View {
    let stars: [LoyalStar]
    let pictures: [String: UIImage]
    let onStage: Bool

    var body: some View {
        VStack(spacing: onStage ? 5 : 16) {
            Spacer(minLength: 0)
            Text("Your loyal star").font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            if let first = stars.first {
                HStack(spacing: 10) {
                    ActorStar(star: first.star, faces: pictures, size: 78, color: StudioStoryPage.metals[0], line: 3.5)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(first.star.name).font(.system(size: 19, weight: .black, design: .rounded))
                            .lineLimit(2).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true)
                        Text("Seen every year since \(String(first.since))").font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(StudioStoryPage.metals[0]).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                        Text(first.star.summary).font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .frame(maxWidth: 140, alignment: .leading)
                }
                // Oldest on the left, up to this year
                HStack(alignment: .top, spacing: 7) {
                    ForEach(first.years.prefix(5).reversed()) { y in
                        RatedPoster(film: y.film, posters: pictures, width: 40, caption: String(y.year))
                    }
                }
            }
            HStack(alignment: .top, spacing: 10) {
                ForEach(Array(stars.enumerated().dropFirst()), id: \.element.id) { i, s in
                    VStack(spacing: 3) {
                        HStack(spacing: 5) {
                            ActorStar(star: s.star, faces: pictures, size: 40, color: StudioStoryPage.metals[i], line: 2)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(s.star.name).font(.system(size: 11, weight: .bold)).lineLimit(2).minimumScaleFactor(0.7)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("since \(String(s.since))").font(.system(size: 10.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(StudioStoryPage.metals[i]).lineLimit(1)
                            }
                        }
                        HStack(alignment: .top, spacing: 5) {
                            ForEach(s.years.prefix(3).reversed()) { y in
                                RatedPoster(film: y.film, posters: pictures, width: 28, caption: String(y.year))
                            }
                        }
                    }
                    .frame(maxWidth: 128)
                }
            }
            .overlay(alignment: .bottom) {
                Text("Photos: TMDB").font(.system(size: 9)).opacity(0.7).fixedSize().offset(y: 15)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}
