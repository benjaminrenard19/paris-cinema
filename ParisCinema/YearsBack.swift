import SwiftUI

// MARK: - The year against the ones before, then all time
// The end of the year's story: films and ratings year by year, what changed since last time, then the
// same pages as the year's for everything you've watched up to then. Both need an earlier year of 3 films or more.

struct YearFigures: Hashable, Identifiable {
    let year: Int
    let count: Int
    /// Of these, those entered as seen at the cinema and as watched at home; the others have no place.
    let cinemaCount: Int
    let homeCount: Int
    /// Your average rating, once 3 of its films are rated.
    let average: Double?
    /// Nil when the length of more than one film in ten isn't known: the total would be wrong.
    let hours: Int?
    let fives: Int
    let category: String?
    let actor: String?
    let cinema: String?
    let month: Int?
    /// Its three films you rated best, in your Hall of Fame's order. Empty when you rated none that year.
    let top: [RatedFilm]
    var id: Int { year }
}

struct LookBack: Hashable {
    /// The oldest first, the story's year last.
    let years: [YearFigures]

    var now: YearFigures { years[years.count - 1] }
    var before: YearFigures { years[years.count - 2] }
    var rated: [YearFigures] { years.filter { $0.average != nil } }
    /// The years compared by number of films: only those with films you rated, unless you rated none this year.
    var counted: [YearFigures] { now.top.isEmpty ? years : years.filter { !$0.top.isEmpty } }

    /// The three years with the most films (the first to get there wins a tie), when the story's year is one of them.
    var podium: [YearFigures]? {
        guard !now.top.isEmpty else { return nil }
        let best = Array(counted.sorted { $0.count != $1.count ? $0.count > $1.count : $0.year < $1.year }.prefix(3))
        return best.contains(now) ? best : nil
    }

    var countLine: String {
        // The record to beat; nil in your first year of ratings
        guard let r = counted.dropLast().max(by: { ($0.count, -$0.year) < ($1.count, -$1.year) }) else {
            return String(localized: "Your first year of ratings: the podium is all yours 🥇")
        }
        if now.count > r.count {
            return String(localized: "Your biggest year ever! \(String(r.year)) held the record with \(r.count) films. Your sofa must feel lonely 🛋️")
        }
        if now.count == r.count {
            return String(localized: "Neck and neck with \(String(r.year)), your record year. One more film and it was yours 🎟️")
        }
        return String(localized: "\(String(r.year)) keeps the record with \(r.count) films. The popcorn is waiting for your comeback 🍿")
    }

    var ratingLine: String? {
        guard now.average != nil, rated.count >= 2, let a = now.average else { return nil }
        let last = rated[rated.count - 2]
        guard let b = last.average else { return nil }
        let then = StoryText.one(b) + "★", y = String(last.year)
        // Compared as written, with one decimal
        let gap = (a * 10).rounded() - (b * 10).rounded()
        if gap >= 2 { return String(localized: "Kinder than in \(y) (\(then)). Better films, or a softer heart? 💛") }
        if gap <= -2 { return String(localized: "Tougher than in \(y) (\(then)). The critic in you has woken up 🧐") }
        return String(localized: "Steady as a projector: about the same as in \(y) (\(then)) 🎯")
    }

    /// Label, then the year before and this year. Only what's known for both.
    var changes: [Change] {
        let a = before, b = now
        func row(_ label: String, _ x: String?, _ y: String?) -> Change? {
            guard let x, let y else { return nil }
            return Change(label: label, before: x, now: y)
        }
        func month(_ m: Int?) -> String? { m.map { D.fmtCap(String(format: "2026-%02d-01", $0), "LLLL") } }
        return [
            row(String(localized: "Hours of films"), a.hours.map { "\($0)" }, b.hours.map { "\($0)" }),
            !a.top.isEmpty && !b.top.isEmpty && a.fives + b.fives > 0 ? row(String(localized: "Films you gave 5★"), "\(a.fives)", "\(b.fives)") : nil,
            row(String(localized: "Favourite kind of film"), a.category, b.category),
            row(String(localized: "Most-seen actor"), a.actor, b.actor),
            row(String(localized: "Your cinema"), a.cinema, b.cinema),
            row(String(localized: "Busiest month"), month(a.month), month(b.month)),
        ].compactMap { $0 }
    }

    struct Change: Hashable, Identifiable {
        let label: String
        let before: String
        let now: String
        var id: String { label }
    }
}

/// Everything you've watched, up to the end of the story's year.
struct AllTime {
    let year: Int
    let since: Int
    let count: Int
    let hours: Int
    let average: Double?
    let recordYear: (year: Int, count: Int)
    /// "2026-06" and its films.
    let recordMonth: (month: String, count: Int)
    /// Your five best, in your Hall of Fame's order, with the year you saw each.
    let top: [Top]
    let stars: [YearStar]
    let allStars: [YearStar]
    let studios: YearStudios?

    struct Top: Identifiable {
        let film: RatedFilm
        let year: Int
        var id: String { film.id }
    }

    var posters: [String] {
        top.compactMap(\.film.poster) + (stars + allStars).compactMap(\.bestPoster)
            + (studios?.studios.flatMap { $0.films.prefix(4).compactMap(\.poster) } ?? [])
    }
}

extension StatsSummary {
    /// Posters of films from other years.
    var olderPosters: [String] { loyal.flatMap { $0.years.compactMap(\.film.poster) } + (ever?.posters ?? [])
        + (back?.podium?.flatMap { $0.top.compactMap(\.poster) } ?? []) }
}

extension Store {
    /// The podium of the actors seen in the most films (two at least). The same rule for a year and for all time.
    func castPodium(_ ranked: [(name: String, count: Int)], in films: [WatchedFilm]) -> [YearStar] {
        ranked.prefix(3).filter { $0.count >= 2 }.map { a in
            let key = a.name.folded
            let theirs = films.filter { w in actors(in: w).contains { $0.folded == key } }
            let lengths = theirs.map(\.duration)
            // Only when every one of their films has a running time: a part of the total would be wrong
            let minutes = lengths.contains(nil) ? nil : lengths.compactMap { $0 }.reduce(0, +)
            // Critics and audience together (AlloCiné), not your own stars
            let best = theirs.filter { $0.film?.average != nil }.max { ($0.film?.average ?? 0) < ($1.film?.average ?? 0) }
            return YearStar(name: a.name, count: a.count, minutes: minutes, face: casts.face(a.name),
                            bestTitle: best?.title, bestPoster: best?.poster, bestRating: best?.film?.average)
        }
    }

    /// Nil without an earlier year of 3 films or more to compare with.
    func lookBack(_ year: Int) -> (LookBack, AllTime)? {
        let films = watched(.all).filter { (Int($0.entry.d.prefix(4)) ?? .max) <= year }
        let byYear = Dictionary(grouping: films) { Int($0.entry.d.prefix(4)) ?? 0 }
        let years = byYear.keys.filter { $0 == year || (byYear[$0]?.count ?? 0) >= 3 }.sorted()
        guard years.count >= 2, years.last == year else { return nil }
        /// The most frequent; the first met wins a tie, as on the year's own pages.
        func most(_ list: [String]) -> (String, Int)? {
            var n: [String: Int] = [:], best: (String, Int)?
            for x in list { n[x, default: 0] += 1 }
            for x in list where n[x]! > (best?.1 ?? 0) { best = (x, n[x]!) }
            return best
        }
        let ranking = hallRanking(year: nil).filter { (Int($0.1.d.prefix(4)) ?? .max) <= year }
        func best(_ list: [(String, SeenEntry)], _ n: Int) -> [WatchedFilm] {
            list.filter { $0.1.value > 0 }.prefix(n).map { WatchedFilm(id: $0.0, entry: $0.1, film: index[$0.0]) }
        }
        let back = LookBack(years: years.map { y in
            let list = byYear[y] ?? []
            let rated = list.map(\.entry.value).filter { $0 > 0 }
            let lengths = list.compactMap(\.duration)
            let actor = Store.rankedNames(list.map { actors(in: $0) }, billing: true).first
            return YearFigures(
                year: y, count: list.count,
                cinemaCount: list.filter { enteredPlace($0.entry, in: String(y)) == .cinema }.count,
                homeCount: list.filter { enteredPlace($0.entry, in: String(y)) == .home }.count,
                average: rated.count >= 3 ? rated.reduce(0, +) / Double(rated.count) : nil,
                hours: lengths.count * 10 >= list.count * 9 ? Int((Double(lengths.reduce(0, +)) / 60).rounded()) : nil,
                fives: rated.filter { $0 == 5 }.count,
                category: most(list.map(\.category.label))?.0,
                actor: actor.flatMap { $0.count >= 2 ? $0.name : nil },
                cinema: most(list.compactMap { $0.entry.cn?.nilIfEmpty })?.0,
                month: most(list.map { String($0.entry.d.dropFirst(5).prefix(2)) }).flatMap { $0.1 >= 2 ? Int($0.0) : nil },
                top: best(ranking.filter { $0.1.d.hasPrefix(String(y)) }, 3).map(RatedFilm.init))
        })
        let rated = films.map(\.entry.value).filter { $0 > 0 }
        let topYear = back.years.max { ($0.count, -$0.year) < ($1.count, -$1.year) } ?? back.now
        let month = most(films.map { String($0.entry.d.prefix(7)) }) ?? ("", 0)
        return (back, AllTime(
            year: year, since: byYear.keys.min() ?? year, count: films.count,
            hours: Int((Double(films.compactMap(\.duration).reduce(0, +)) / 60).rounded()),
            average: rated.isEmpty ? nil : rated.reduce(0, +) / Double(rated.count),
            recordYear: (topYear.year, topYear.count), recordMonth: (month.0, month.1),
            top: best(ranking, 5).map { .init(film: RatedFilm($0), year: Int($0.entry.d.prefix(4)) ?? year) },
            stars: castPodium(Store.rankedNames(films.map { actors(in: $0) }, billing: true), in: films),
            allStars: allStars(ranking), studios: yearStudios(films)))
    }
}

// MARK: - Pages

/// A bar for each year, the story's in gold, and a line about it.
struct YearBarsPage: View {
    let title: String
    /// The latest six: year, height from 0 to 1, figure.
    let bars: [(year: Int, height: Double, text: String)]
    let line: String
    let onStage: Bool

    var body: some View {
        let tall: CGFloat = onStage ? 122 : 190
        VStack(spacing: onStage ? 12 : 20) {
            Spacer(minLength: 0)
            Text(title).font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            HStack(alignment: .bottom, spacing: 9) {
                ForEach(bars.suffix(6), id: \.year) { b in
                    let mine = b.year == bars.last?.year
                    VStack(spacing: 4) {
                        Text(b.text).font(.system(size: mine ? 17 : 13, weight: .black, design: .rounded)).lineLimit(1).fixedSize()
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(mine ? StudioStoryPage.metals[0] : .white.opacity(0.75))
                            .frame(height: max(5, (tall - 40) * b.height))
                        Text(String(b.year)).font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(mine ? StudioStoryPage.metals[0] : .white)
                    .frame(maxWidth: 52)
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(height: tall, alignment: .bottom)
            Text(StoryText.keepLastWord(line)).font(.system(size: onStage ? 16 : 19, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The three years with the most films on their steps, each with the three films you rated best that year.
struct YearPodiumPage: View {
    let podium: [YearFigures]
    let year: Int
    let line: String
    let posters: [String: UIImage]
    let onStage: Bool

    var body: some View {
        VStack(spacing: onStage ? 8 : 18) {
            Spacer(minLength: 0)
            Text("Your films, year by year").font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            HStack(alignment: .bottom, spacing: 4) {
                // Silver, gold, bronze: as on a real podium
                ForEach([1, 0, 2].filter { podium.indices.contains($0) }, id: \.self) { column($0) }
            }
            Text(StoryText.keepLastWord(line)).font(.system(size: onStage ? 14 : 18, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }

    private func column(_ rank: Int) -> some View {
        let y = podium[rank], metal = StudioStoryPage.metals[rank], alone = podium.count == 1
        return VStack(spacing: 1) {
            RankStar(rank: rank, size: rank == 0 ? 32 : 26)
            Text(String(y.year)).font(.system(size: y.year == year ? 19 : 16, weight: .black, design: .rounded))
                .foregroundStyle(y.year == year ? StudioStoryPage.metals[0] : .white)
            Text(y.count == 1 ? String(localized: "1 film") : String(localized: "\(y.count) films"))
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
            // The places entered, once a year has films at home; a year with none keeps the line's room
            if podium.contains(where: { $0.homeCount > 0 }) {
                let known = [y.cinemaCount > 0 ? "🍿\(y.cinemaCount)" : nil, y.homeCount > 0 ? "🛋️\(y.homeCount)" : nil].compactMap { $0 }
                Text(known.isEmpty ? " " : known.joined(separator: " ")).font(.system(size: 10.5, weight: .bold, design: .rounded)).opacity(0.9)
                    .lineLimit(1).fixedSize()
                    .accessibilityLabel("\(String(localized: "\(y.cinemaCount) at the cinema")), \(String(localized: "\(y.homeCount) at home"))")
            }
            Color.clear.frame(height: 2)
            Group {
                if alone {
                    HStack(spacing: 8) { ForEach(y.top) { RatedPoster(film: $0, posters: posters, width: 58) } }
                } else {
                    VStack(spacing: 3) {
                        if let first = y.top.first { RatedPoster(film: first, posters: posters, width: 40) }
                        HStack(spacing: 6) {
                            ForEach(y.top.dropFirst()) { RatedPoster(film: $0, posters: posters, width: 27) }
                        }
                    }
                }
            }
            .padding(.top, 7)
            .frame(maxWidth: .infinity)
            .frame(height: alone ? 118 : [150, 142, 135][rank], alignment: .top)
            .background(LinearGradient(colors: [metal.opacity(0.65), metal.opacity(0.2)], startPoint: .top, endPoint: .bottom))
            .overlay(alignment: .top) { metal.frame(height: 3) }
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 5, topTrailingRadius: 5))
        }
        .frame(maxWidth: alone ? 220 : 86)
    }
}

/// Last time and this year side by side.
struct ChangesPage: View {
    let back: LookBack
    let onStage: Bool

    var body: some View {
        VStack(spacing: onStage ? 7 : 14) {
            Spacer(minLength: 0)
            Text("What changed").font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
            pair(String(back.before.year), String(back.now.year), size: 19)
            ForEach(back.changes) { c in
                VStack(spacing: 1) {
                    Text(c.label).font(.system(size: 10, weight: .semibold)).opacity(0.75)
                    pair(c.before, c.now, size: 14)
                }
                .accessibilityElement(children: .combine)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }

    private func pair(_ a: String, _ b: String, size: CGFloat) -> some View {
        HStack(spacing: 6) {
            Text(a).frame(maxWidth: .infinity, alignment: .trailing).opacity(0.85)
            Image(systemName: "arrow.right").font(.system(size: size * 0.6, weight: .black)).opacity(0.6)
            Text(b).frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(StudioStoryPage.metals[0])
        }
        .font(.system(size: size, weight: .black, design: .rounded))
        .lineLimit(1).minimumScaleFactor(0.55)
    }
}

/// Opens the all-time pages: your totals and your records.
struct EverNumbersPage: View {
    let ever: AllTime
    let onStage: Bool

    var body: some View {
        VStack(spacing: onStage ? 7 : 16) {
            Spacer(minLength: 0)
            Text("And since \(String(ever.since))…").font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            VStack(spacing: 0) {
                Text("\(ever.count.grouped)").font(.system(size: 54, weight: .black, design: .rounded)).foregroundStyle(StudioStoryPage.metals[0])
                Text("films watched").font(.system(size: 16, weight: .medium))
            }
            HStack(spacing: 22) {
                figure(ever.hours.grouped, String(localized: "hours of films"))
                if let a = ever.average { figure(StoryText.one(a) + "★", String(localized: "your average rating")) }
            }
            VStack(spacing: 4) {
                Text("🏆 Record year: \(String(ever.recordYear.year)), \(ever.recordYear.count) films")
                if ever.recordMonth.count >= 2 {
                    Text("📅 Record month: \(D.fmt(ever.recordMonth.month + "-01", "LLLL yyyy")), \(ever.recordMonth.count) films")
                }
            }
            .font(.system(size: 14, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7).padding(.top, 4)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }

    private func figure(_ value: String, _ label: String) -> some View {
        VStack(spacing: 0) {
            Text(value).font(.system(size: 28, weight: .black, design: .rounded))
            Text(label).font(.system(size: 12, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

/// Closes the story: the five films at the top of your Hall of Fame.
struct EverFilmsPage: View {
    let ever: AllTime
    let posters: [String: UIImage]
    let onStage: Bool

    var body: some View {
        let new = ever.top.filter { $0.year == ever.year }.count
        VStack(spacing: onStage ? 6 : 16) {
            Spacer(minLength: 0)
            Text("Your all-time top 5").font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            if let first = ever.top.first {
                HStack(spacing: 12) {
                    RatedPoster(film: first.film, posters: posters, width: 78)
                    VStack(alignment: .leading, spacing: 4) {
                        RankStar(rank: 0, size: 34)
                        Text(first.film.title).font(.system(size: 17, weight: .black, design: .rounded))
                            .lineLimit(3).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true)
                        Text("Seen in \(String(first.year))").font(.system(size: 12, weight: .bold)).foregroundStyle(StudioStoryPage.metals[0])
                    }
                    .frame(maxWidth: 150, alignment: .leading)
                }
            }
            HStack(alignment: .top, spacing: 10) {
                ForEach(ever.top.dropFirst()) { t in
                    VStack(spacing: 0) {
                        RatedPoster(film: t.film, posters: posters, width: 46)
                        Text(String(t.year)).font(.system(size: 10, weight: .semibold)).opacity(0.8)
                    }
                }
            }
            Text(new == 0 ? String(localized: "The classics hold on: nobody new this year 🏛️")
                 : String(localized: "New this year in your top 5: \(new) 🎉"))
                .font(.system(size: 13, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}
