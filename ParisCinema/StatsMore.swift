import Foundation
import SwiftUI

// MARK: - More figures for a period: the world, the critics, when and where, your habits

/// Figures worked out from the same films as `StatsSummary` (every film watched in the period).
struct StatsExtras {
    // Around the world
    var countries: [(region: String, count: Int)] = []
    var withCountry = 0
    var frenchMade = 0
    var languages: [(code: String, count: Int)] = []
    var withLanguage = 0
    var notInFrench = 0
    // Blockbusters and hidden gems (France's admissions)
    var niche: (film: WatchedFilm, total: Int)?
    var typicalAdmissions: Int?
    // You and the others: your rating minus theirs, on average
    var criticsGap: Double?
    var audienceGap: Double?
    var communityGap: Double?
    /// Films rated 1★ … 5★ (a half star counts with the star below).
    var stars = [0, 0, 0, 0, 0]
    // When
    var timed = 0
    var slots = [0, 0, 0, 0]        // before 14:00, 14–18, 18–21, from 21:00
    var lateShare: Int?             // % of sessions starting at 20:00 or later
    var earliest: (time: String, film: WatchedFilm)?
    var latest: (time: String, film: WatchedFilm)?
    var averageDaysAfter: Int?
    var previews = 0
    var weekRun = 0
    var longestGap: Int?
    var busiestWeek: (start: String, count: Int)?
    // Where
    var chains: [(name: String, count: Int)] = []
    var arrondissements: [Int] = []
    var farthest: (name: String, km: Double)?
    // Habits
    var plansKept = 0
    var plansMissed = 0
    var solo = 0
    var together = 0
    var newBuddies: [String] = []
    var averageLength: Int?
    var shortest: WatchedFilm?
    var longest: WatchedFilm?
    var first: WatchedFilm?
    var last: WatchedFilm?
    var busiestMonth: Int?
    var previous: (period: StatsPeriod, count: Int)?

    var plansShare: Int? { plansKept + plansMissed >= 3 ? Int((100 * Double(plansKept) / Double(plansKept + plansMissed)).rounded()) : nil }
    var notInFrenchShare: Int? { withLanguage >= 3 ? Int((100 * Double(notInFrench) / Double(withLanguage)).rounded()) : nil }
    var frenchMadeShare: Int? { withCountry >= 3 ? Int((100 * Double(frenchMade) / Double(withCountry)).rounded()) : nil }

    /// "Generous", "Picky" or "Balanced", from how your stars spread.
    var ratingStyle: String? {
        let n = stars.reduce(0, +)
        guard n >= 4 else { return nil }
        let high = Double(stars[3] + stars[4]) / Double(n), low = Double(stars[0] + stars[1]) / Double(n)
        if high >= 0.6 { return String(localized: "Generous 😇") }
        if low >= 0.4 { return String(localized: "Picky 🧐") }
        return String(localized: "Balanced ⚖️")
    }

    /// "0.6★ harsher than the critics", "0.4★ more generous than the audience", nil when within 0.1★.
    static func gapText(_ gap: Double?, _ who: String) -> String? {
        guard let g = gap else { return nil }
        if abs(g) < 0.1 { return String(localized: "Right in line with \(who)") }
        let n = StoryText.one(abs(g))
        return g < 0 ? String(localized: "\(n)★ harsher than \(who)") : String(localized: "\(n)★ more generous than \(who)")
    }

    static let slotNames = [String(localized: "Before 14:00"), String(localized: "14:00–18:00"),
                            String(localized: "18:00–21:00"), String(localized: "From 21:00")]
    static func slot(_ time: String) -> Int {
        let h = Int(time.prefix(2)) ?? 0
        return h < 14 ? 0 : h < 18 ? 1 : h < 21 ? 2 : 3
    }
}

extension Store {
    func extras(_ s: StatsSummary) -> StatsExtras {
        var x = StatsExtras()
        let films = s.films
        // Ties go to the one met first, like the other rankings
        func ranked(_ keys: [String]) -> [(String, Int)] {
            var counts: [String: Int] = [:], order: [String] = []
            for k in keys {
                if counts[k] == nil { order.append(k) }
                counts[k, default: 0] += 1
            }
            return order.enumerated().sorted { a, b in
                let ca = counts[a.element]!, cb = counts[b.element]!
                return ca != cb ? ca > cb : a.offset < b.offset
            }.map { ($0.element, counts[$0.element]!) }
        }

        // Around the world
        let regions = films.map { Languages.regions(ofCountries: $0.film?.origin ?? $0.entry.o) }
        x.withCountry = regions.filter { !$0.isEmpty }.count
        x.frenchMade = regions.filter { $0.contains("FR") }.count
        x.countries = ranked(regions.flatMap { $0 }).map { (region: $0.0, count: $0.1) }
        let langs = films.compactMap { $0.film?.lang }.filter { !$0.isEmpty }
        x.withLanguage = langs.count
        x.notInFrench = langs.filter { !$0.contains("fr") }.count
        x.languages = ranked(langs.flatMap { $0 }).map { (code: $0.0, count: $0.1) }

        // Blockbusters and hidden gems
        let admissions = films.compactMap { w -> (WatchedFilm, Int)? in
            guard let t = boxOffice[w.id]?.last?.total, t > 0 else { return nil }
            return (w, t)
        }
        if let n = admissions.min(by: { $0.1 < $1.1 }) { x.niche = (film: n.0, total: n.1) }
        if admissions.count >= 3 {
            let sorted = admissions.map(\.1).sorted()
            x.typicalAdmissions = sorted[sorted.count / 2]
        }

        // You and the others
        let rated = films.filter { $0.entry.value > 0 }
        func gap(_ other: (WatchedFilm) -> Double?) -> Double? {
            let pairs = rated.compactMap { w in other(w).map { w.entry.value - $0 } }
            return pairs.count >= 3 ? pairs.reduce(0, +) / Double(pairs.count) : nil
        }
        x.criticsGap = gap { $0.film?.press }
        x.audienceGap = gap { $0.film?.spect }
        x.communityGap = gap { self.communityRating($0.id)?.average }
        for w in rated { x.stars[max(1, min(5, w.entry.r)) - 1] += 1 }

        // When
        let timed = films.compactMap { w in w.entry.tm.flatMap { $0.count == 5 ? ($0, w) : nil } }
        x.timed = timed.count
        for (t, _) in timed { x.slots[StatsExtras.slot(t)] += 1 }
        if timed.count >= 3 {
            x.lateShare = Int((100 * Double(timed.filter { $0.0 >= "20:00" }.count) / Double(timed.count)).rounded())
            x.earliest = timed.min { $0.0 < $1.0 }.map { (time: $0.0, film: $0.1) }
            x.latest = timed.max { $0.0 < $1.0 }.map { (time: $0.0, film: $0.1) }
        }
        // Films seen around their release (six months either way): one older film would drown the average
        let after = films.compactMap(\.daysAfterRelease).filter { abs($0) <= 183 }
        if !after.isEmpty { x.averageDaysAfter = Int((Double(after.reduce(0, +)) / Double(after.count)).rounded()) }
        x.previews = after.filter { $0 < 0 }.count
        // Cinema weeks start on Wednesday, the day films come out
        let weeks = Set(films.map { D.weekOf($0.entry.d) }).sorted()
        var run = 0, prev: String?
        for w in weeks {
            run = prev.map { D.addDays($0, 7) == w } == true ? run + 1 : 1
            x.weekRun = max(x.weekRun, run)
            prev = w
        }
        let days = films.map(\.entry.d)
        x.longestGap = zip(days, days.dropFirst()).compactMap { D.daysBetween($0, $1) }.max()
        if let w = ranked(films.map { D.weekOf($0.entry.d) }).first, w.1 >= 2 { x.busiestWeek = (start: w.0, count: w.1) }

        // Where
        let places = films.compactMap { w in w.entry.cn.flatMap { n in cinemas.first { $0.name == n } } }
        x.chains = ranked(places.map(\.company)).map { (name: $0.0, count: $0.1) }
        x.arrondissements = Set(places.compactMap { c -> Int? in
            guard let r = c.address.range(of: #"750\d\d|75116"#, options: .regularExpression) else { return nil }
            let code = String(c.address[r])
            return code == "75116" ? 16 : Int(code.suffix(2))
        }).filter { (1...20).contains($0) }.sorted()
        // Distance from Châtelet, the middle of Paris
        func km(_ c: Cinema) -> Double {
            let dLat = (c.lat - 48.8584) * 111.2, dLng = (c.lng - 2.3470) * 111.2 * cos(48.8584 * .pi / 180)
            return (dLat * dLat + dLng * dLng).squareRoot()
        }
        if let far = places.max(by: { km($0) < km($1) }) { x.farthest = (name: far.name, km: km(far)) }

        // Outings
        x.plansKept = films.filter { $0.entry.tm != nil }.count
        x.plansMissed = plans.filter { $0.value.d < D.today && s.period.contains($0.value.d) && seen[$0.key] == nil }.count
        x.together = films.filter { !($0.entry.w ?? []).isEmpty }.count
        x.solo = films.count - x.together
        var met: [String: String] = [:]
        for e in seen.values { for n in e.w ?? [] where met[n].map({ e.d < $0 }) ?? true { met[n] = e.d } }
        x.newBuddies = s.buddies.map(\.name).filter { met[$0].map(s.period.contains) ?? false }
        let lengths = films.compactMap(\.duration)
        if !lengths.isEmpty { x.averageLength = lengths.reduce(0, +) / lengths.count }
        x.shortest = films.filter { $0.duration != nil }.min { ($0.duration ?? 0) < ($1.duration ?? 0) }
        x.longest = films.filter { $0.duration != nil }.max { ($0.duration ?? 0) < ($1.duration ?? 0) }
        x.first = films.first
        x.last = films.last
        let most = s.months.map(\.count).max() ?? 0
        if most >= 2, s.months.filter({ $0.count == most }).count == 1 { x.busiestMonth = s.months.first { $0.count == most }?.month }
        let before: StatsPeriod? = {
            switch s.period {
            case let .month(y, m): return m == 1 ? .month(y - 1, 12) : .month(y, m - 1)
            case let .year(y): return .year(y - 1)
            case .all: return nil
            }
        }()
        if let b = before {
            let n = watched(b).count
            if n > 0 { x.previous = (period: b, count: n) }
        }
        return x
    }

    /// Fun facts from the new figures, mixed in with the others by `funFacts`.
    func moreFacts(_ s: StatsSummary) -> [String] {
        let x = extras(s)
        var out: [String] = []
        if x.countries.count >= 3 {
            out.append(String(localized: "Films from \(x.countries.count) countries. A world tour without leaving Paris 🌍"))
        }
        if let n = x.niche, n.total < 60_000 {
            out.append(String(localized: "Only \(n.total.grouped) people in France saw \(StoryText.quoted(n.film.title)). You were one of them 💎"))
        }
        // Times are only known for sessions planned in the app: "your sessions" needs them for half the films
        let timesKnown = x.timed * 2 >= s.count
        if timesKnown, let late = x.lateShare, late >= 50 {
            let share = "\(late)%"
            out.append(String(localized: "\(share) of your sessions start at 20:00 or later. A true night owl 🦉"))
        } else if timesKnown, x.timed >= 3, x.slots[0] * 2 >= x.timed {
            out.append(String(localized: "Half your sessions start before 14:00. Morning cinema, the best kind ☀️"))
        }
        if x.languages.count >= 3, let n = x.notInFrenchShare {
            let share = "\(n)%"
            out.append(String(localized: "\(x.languages.count) languages heard, and \(share) of your films weren't in French 🗣️"))
        }
        if let g = x.criticsGap, abs(g) >= 0.3 {
            let n = StoryText.one(abs(g))
            out.append(g < 0 ? String(localized: "On average you're \(n)★ harsher than the critics. Tough crowd 🧐")
                             : String(localized: "On average you're \(n)★ more generous than the critics 😇"))
        }
        if let p = x.plansShare {
            let share = "\(p)%"
            out.append(p >= 80 ? String(localized: "You saw \(share) of the films you planned. A person of your word ✅")
                               : String(localized: "You saw \(share) of the films you planned. The others are still waiting 😉"))
        }
        if x.weekRun >= 3 {
            out.append(String(localized: "\(x.weekRun) weeks in a row with a film. Never a week off 🔁"))
        }
        if let c = x.chains.first, s.count >= 3, c.count * 10 >= s.count * 6, c.name != "Independent" {
            out.append(String(localized: "\(c.name) all the way: \(c.count) of your \(s.count) films 🎟️"))
        }
        if x.arrondissements.count >= 3 {
            out.append(String(localized: "Cinemas in \(x.arrondissements.count) arrondissements. You know your Paris 🗺️"))
        }
        if let d = x.averageDaysAfter, s.count >= 3, d <= 7 {
            out.append(String(localized: "On average you see a film \(d) days after it comes out ⏱️"))
        }
        if let p = x.previous, s.count != p.count {
            let diff = s.count - p.count
            out.append(diff > 0 ? String(localized: "\(diff) more films than in \(p.period.name) 📈")
                                : String(localized: "\(-diff) fewer films than in \(p.period.name). Time to catch up 📉"))
        }
        return out
    }
}

// MARK: - In the stats list (My profile)

/// The new figures as list sections, under the existing ones.
struct StatsMoreSections: View {
    @Environment(Store.self) private var store
    let stats: StatsSummary

    private func films(_ n: Int) -> String { n == 1 ? String(localized: "1 film") : String(localized: "\(n) films") }
    private func pct(_ n: Int, _ of: Int) -> String { of == 0 ? "" : "\(Int((100 * Double(n) / Double(of)).rounded()))%" }

    var body: some View {
        let x = store.extras(stats)
        if stats.count >= 1 {
            if !x.countries.isEmpty || !x.languages.isEmpty {
                Section("Around the world") {
                    if !x.countries.isEmpty {
                        LabeledContent("Countries", value: "\(x.countries.count)")
                        ForEach(Array(x.countries.prefix(3).enumerated()), id: \.offset) { _, c in
                            LabeledContent(Languages.country(c.region), value: films(c.count))
                        }
                    }
                    if let f = x.frenchMadeShare { LabeledContent("French films", value: "\(f)%") }
                    if !x.languages.isEmpty {
                        LabeledContent("Languages heard", value: "\(x.languages.count)")
                        Text(x.languages.prefix(5).map { "\(Languages.flag($0.code)) \(Languages.name($0.code))" }.joined(separator: " · "))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    if let n = x.notInFrenchShare { LabeledContent("Not in French", value: "\(n)%") }
                }
            }
            Section("You and the others") {
                if let t = StatsExtras.gapText(x.criticsGap, String(localized: "the critics")) { LabeledContent("Critics", value: t) }
                if let t = StatsExtras.gapText(x.audienceGap, String(localized: "the audience")) { LabeledContent("Audience", value: t) }
                if let t = StatsExtras.gapText(x.communityGap, String(localized: "other Sloth Cinema users")) { LabeledContent("Sloth Cinema users", value: t) }
                if x.stars.reduce(0, +) > 0 {
                    LabeledContent("Your stars", value: (1...5).reversed().map { "\($0)★ \(x.stars[$0 - 1])" }.joined(separator: "  "))
                    if let style = x.ratingStyle { LabeledContent("Your style", value: style) }
                }
                if let n = x.niche {
                    LabeledContent("Most niche film") {
                        VStack(alignment: .trailing) {
                            Text(n.film.title)
                            Text(String(localized: "\(n.total.grouped) viewers in France")).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                if let t = x.typicalAdmissions {
                    LabeledContent("Your typical film", value: String(localized: "\(t.grouped) viewers"))
                }
            }
            Section("When and where") {
                if x.timed > 0 {
                    ForEach(0..<4, id: \.self) { i in
                        if x.slots[i] > 0 { LabeledContent(StatsExtras.slotNames[i], value: films(x.slots[i])) }
                    }
                }
                if let e = x.earliest, let l = x.latest, e.time != l.time {
                    LabeledContent("Earliest session", value: "\(e.time) · \(e.film.title)")
                    LabeledContent("Latest session", value: "\(l.time) · \(l.film.title)")
                }
                if let d = x.averageDaysAfter {
                    LabeledContent("Seen after release", value: d == 1 ? String(localized: "1 day on average") : String(localized: "\(d) days on average"))
                }
                if x.previews > 0 { LabeledContent("Previews", value: films(x.previews)) }
                if x.weekRun >= 2 { LabeledContent("Weeks in a row", value: "\(x.weekRun)") }
                if let w = x.busiestWeek {
                    LabeledContent("Busiest week", value: "\(D.fmt(w.start, "d MMM")) · \(films(w.count))")
                }
                if let g = x.longestGap, g >= 7 { LabeledContent("Longest break", value: String(localized: "\(g) days")) }
                if !x.chains.isEmpty {
                    LabeledContent("Cinema chains", value: x.chains.map { "\($0.name == "Independent" ? String(localized: "Independent") : $0.name) \(pct($0.count, x.chains.map(\.count).reduce(0, +)))" }.joined(separator: " · "))
                }
                if !x.arrondissements.isEmpty {
                    LabeledContent("Arrondissements", value: "\(x.arrondissements.count)")
                }
                if let f = x.farthest, f.km >= 1 {
                    LabeledContent("Farthest cinema", value: "\(f.name) · \(StoryText.one(f.km)) km")
                }
            }
            Section {
                if let p = x.plansShare { LabeledContent("Plans kept", value: "\(p)% · \(x.plansKept)/\(x.plansKept + x.plansMissed)") }
                LabeledContent("On your own", value: films(x.solo))
                if x.together > 0 { LabeledContent("With friends", value: films(x.together)) }
                if !x.newBuddies.isEmpty { LabeledContent("New cinema buddies", value: x.newBuddies.joined(separator: ", ")) }
                if let a = x.averageLength { LabeledContent("Average length", value: "\(a / 60)h\(String(format: "%02d", a % 60))") }
                if let f = x.shortest, let d = f.duration, stats.count >= 2 {
                    LabeledContent("Shortest film", value: "\(f.title) · \(d / 60)h\(String(format: "%02d", d % 60))")
                }
                if let f = x.first { LabeledContent("First film", value: f.title) }
                if let l = x.last, stats.count >= 2 { LabeledContent("Last film", value: l.title) }
                if let p = x.previous {
                    let diff = stats.count - p.count
                    LabeledContent(String(localized: "Compared with \(p.period.name)"),
                                   value: diff == 0 ? String(localized: "Same as before") : (diff > 0 ? "+\(diff)" : "\(diff)"))
                }
            } header: {
                Text("Your outings")
            }
        }
    }
}
