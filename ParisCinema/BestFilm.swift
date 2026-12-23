import SwiftUI

// MARK: - Your star's best film
// For the actors you saw most this year (the cast of your year), the film of theirs you rated best.

struct StarBest: Hashable, Identifiable {
    /// Their step on the cast of the year: 0 is gold.
    let rank: Int
    let star: YearStar
    let best: RatedFilm
    /// Their other films you rated this year, the best first.
    let others: [RatedFilm]
    var id: String { star.name }
}

extension Store {
    /// Empty when you rated none of the films of the actor you saw most.
    func bestFilms(of stars: [YearStar], in films: [WatchedFilm]) -> [StarBest] {
        let out = stars.enumerated().compactMap { i, star -> StarBest? in
            let key = star.name.folded
            let rated = films.filter { w in w.entry.value > 0 && actors(in: w).contains { $0.folded == key } }.sorted { a, b in
                if a.entry.value != b.entry.value { return a.entry.value > b.entry.value }
                // The same stars from you: the better reviewed first
                let ra = a.film?.average ?? 0, rb = b.film?.average ?? 0
                return ra != rb ? ra > rb : (a.entry.d, a.id) < (b.entry.d, b.id)
            }
            guard let best = rated.first else { return nil }
            return StarBest(rank: i, star: star, best: RatedFilm(best), others: rated.dropFirst().map(RatedFilm.init))
        }
        return out.first?.rank == 0 ? out : []
    }
}

/// The film large next to the actor, their others small; then the same for the silver and bronze actors.
struct BestFilmStoryPage: View {
    let bests: [StarBest]
    let pictures: [String: UIImage]
    let onStage: Bool

    var body: some View {
        VStack(spacing: onStage ? 6 : 16) {
            Spacer(minLength: 0)
            Text("Your star's best film").font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            if let first = bests.first {
                HStack(alignment: .center, spacing: 12) {
                    RatedPoster(film: first.best, posters: pictures, width: 90)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 7) {
                            ActorStar(star: first.star, faces: pictures, size: 58, color: StudioStoryPage.metals[0], line: 3)
                            Text(first.star.name).font(.system(size: 16, weight: .black, design: .rounded))
                                .lineLimit(2).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true)
                        }
                        Text(first.best.title).font(.system(size: 13, weight: .bold)).foregroundStyle(StudioStoryPage.metals[0])
                            .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                        if !first.others.isEmpty {
                            HStack(alignment: .top, spacing: 6) {
                                ForEach(first.others.prefix(4)) { RatedPoster(film: $0, posters: pictures, width: 27) }
                            }
                        }
                    }
                    .frame(width: 148, alignment: .leading)
                }
            }
            HStack(alignment: .top, spacing: 8) {
                ForEach(bests.dropFirst()) { b in
                    HStack(alignment: .top, spacing: 6) {
                        RatedPoster(film: b.best, posters: pictures, width: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            ActorStar(star: b.star, faces: pictures, size: 36, color: StudioStoryPage.metals[b.rank], line: 2)
                            Text(b.star.name).font(.system(size: 11, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                            Text(b.best.title).font(.system(size: 10, weight: .semibold)).foregroundStyle(StudioStoryPage.metals[b.rank])
                                .lineLimit(3).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: 124, alignment: .leading)
                }
            }
            .padding(.top, 2)
            .overlay(alignment: .bottom) {
                Text("Photos: TMDB").font(.system(size: 9)).opacity(0.7).fixedSize().offset(y: 15)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}
