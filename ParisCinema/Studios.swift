import SwiftUI

// MARK: - Your studio of the year
// The production company behind the most films you watched in the year, with the next two.
// Everyone who paid for a film counts, TV channels and public funds included.

struct YearStudios: Hashable {
    /// Up to three, the most films first; each with at least two of your films.
    let studios: [Entry]

    struct Entry: Hashable, Identifiable {
        let star: YearStar
        /// Its films, the one you rated best first.
        let films: [RatedFilm]
        var id: String { star.name }
    }
}

/// A film on a page of the story, with your rating (0: none).
struct RatedFilm: Hashable, Identifiable {
    let id: String
    let title: String
    let poster: String?
    let rating: Double

    init(_ w: WatchedFilm) { id = w.id; title = w.title; poster = w.poster; rating = w.entry.value }
}

/// Its poster, and your rating (or another line) under it.
struct RatedPoster: View {
    let film: RatedFilm
    let posters: [String: UIImage]
    let width: CGFloat
    var caption: String? = nil

    var body: some View {
        VStack(spacing: 2) {
            Group {
                if let img = film.poster.flatMap({ posters[$0] }) {
                    Image(uiImage: img).resizable().scaledToFill()
                } else {
                    // No poster: its title
                    Text(film.title).font(.system(size: 8, weight: .semibold)).multilineTextAlignment(.center).padding(3)
                        .frame(maxWidth: .infinity, maxHeight: .infinity).background(.white.opacity(0.15))
                }
            }
            .frame(width: width, height: width * 1.45)
            .clipShape(RoundedRectangle(cornerRadius: width * 0.08, style: .continuous)).shadow(radius: 2)
            if let line = caption ?? (film.rating > 0 ? StoryText.one(film.rating) + "★" : nil) {
                Text(line).font(.system(size: 10, weight: .black, design: .rounded)).lineLimit(1).fixedSize()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([film.title, caption, film.rating > 0 ? StoryText.one(film.rating) + "★" : nil].compactMap { $0 }.joined(separator: ", "))
    }
}

enum Studio {
    /// One name for a studio listed under several: what a name starts with (folded) → the name to show.
    private static let families: [(start: String, name: String)] = [
        ("warner bros", "Warner Bros."), ("walt disney", "Walt Disney"), ("legendary ", "Legendary"), ("gaumont", "Gaumont"),
        ("studiocanal", "StudioCanal"), ("lionsgate", "Lionsgate"), ("universal pictures", "Universal Pictures"),
        ("paramount", "Paramount"), ("marvel ", "Marvel"), ("illumination", "Illumination"), ("sony pictures", "Sony Pictures"),
        ("dreamworks", "DreamWorks"), ("pathe", "Pathé"), ("metro-goldwyn-mayer", "MGM"), ("netflix", "Netflix"),
        ("20th century", "20th Century Studios"), ("twentieth century", "20th Century Studios"),
    ]

    /// Ends of company names, cut off by the commas of the list.
    private static let scraps: Set<String> = ["inc.", "ltd.", "llc", "l.l.c."]

    /// The studios in a list of companies, each once, under the name to show.
    static func names(_ companies: [String]) -> [String] {
        var done = Set<String>()
        return companies.compactMap { company in
            let key = company.folded
            guard !scraps.contains(key) else { return nil }
            let name = families.first { key.hasPrefix($0.start) || key == $0.start.trimmingCharacters(in: .whitespaces) }?.name ?? company
            return done.insert(name.folded).inserted ? name : nil
        }
    }
}

extension Store {
    /// Between two studios with as many films: the films you rated best, then the first by name.
    func yearStudios(_ films: [WatchedFilm]) -> YearStudios? {
        var found: [String: (name: String, films: [WatchedFilm])] = [:]
        for film in films {
            // The home catalogue lists companies; the cinema listing often lists people
            let companies = homeById[film.id]?.pr.map { Store.names($0) } ?? Store.producers(film.film?.prod)
            for name in Studio.names(companies) { found[name.folded, default: (name: name, films: [])].films.append(film) }
        }
        func stars(_ list: [WatchedFilm]) -> Double { list.reduce(0) { $0 + $1.entry.value } }
        let ranked = found.values.filter { $0.films.count >= 2 }.sorted { a, b in
            if a.films.count != b.films.count { return a.films.count > b.films.count }
            let x = stars(a.films), y = stars(b.films)
            return x != y ? x > y : a.name.folded < b.name.folded
        }
        guard !ranked.isEmpty else { return nil }
        return YearStudios(studios: ranked.prefix(3).map { s in
            let lengths = s.films.map(\.duration)
            let minutes = lengths.contains(nil) ? nil : lengths.compactMap { $0 }.reduce(0, +)
            let best = s.films.sorted { $0.entry.value != $1.entry.value ? $0.entry.value > $1.entry.value : $0.entry.d < $1.entry.d }
            return .init(star: YearStar(name: s.name, count: s.films.count, minutes: minutes, face: nil), films: best.map(RatedFilm.init))
        })
    }
}

/// The studio of the year with its films, then the silver and bronze ones with theirs: your best rated first.
struct StudioStoryPage: View {
    var title = String(localized: "Your studio of the year")
    let year: YearStudios
    let posters: [String: UIImage]
    let onStage: Bool

    static let metals = [Color(hex: 0xFFC83D), Color(hex: 0xD3DAE3), Color(hex: 0xD98B4F)]

    var body: some View {
        VStack(spacing: onStage ? 5 : 16) {
            Spacer(minLength: 0)
            Text(title).font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            if let first = year.studios.first {
                HStack(spacing: 7) {
                    RankStar(rank: 0, size: 30)
                    Text(first.star.name).font(.system(size: 24, weight: .black, design: .rounded)).lineLimit(1).minimumScaleFactor(0.5)
                }
                .foregroundStyle(Self.metals[0])
                Text(first.star.summary).font(.system(size: 13, weight: .bold, design: .rounded))
                HStack(alignment: .top, spacing: 7) {
                    ForEach(first.films.prefix(4)) { RatedPoster(film: $0, posters: posters, width: 48) }
                }
            }
            HStack(alignment: .top, spacing: 6) {
                ForEach(Array(year.studios.enumerated().dropFirst()), id: \.element.id) { i, s in
                    VStack(spacing: 2) {
                        HStack(spacing: 4) {
                            RankStar(rank: i, size: 18)
                            Text(s.star.name).font(.system(size: 13, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
                        }
                        Text(s.star.summary).font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(Self.metals[i])
                        HStack(alignment: .top, spacing: 5) {
                            ForEach(s.films.prefix(3)) { RatedPoster(film: $0, posters: posters, width: 34) }
                        }
                    }
                    .frame(maxWidth: 126)
                }
            }
            .padding(.top, 3)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

/// A gold, silver or bronze star with its number.
struct RankStar: View {
    let rank: Int
    let size: CGFloat

    var body: some View {
        PodiumStar().fill(StudioStoryPage.metals[rank]).frame(width: size, height: size)
            .overlay {
                Text("\(rank + 1)").font(.system(size: size * 0.42, weight: .black, design: .rounded))
                    .foregroundStyle(Color.black.opacity(0.8)).offset(y: size * 0.05)
            }
    }
}
