import SwiftUI

// MARK: - The recap quiz: friends guess your year at the cinema

/// The quiz travels in the link itself (docs/quiz.html on GitHub Pages reads it): nothing is stored anywhere.
/// Each question is [kind, right answer, wrong answers…]; the page shuffles the answers and writes the questions
/// in the friend's language.
extension Store {
    static let quizWeb = "https://benjaminrenard19.github.io/paris-cinema/quiz.html"

    func quizQuestions(_ s: StatsSummary) -> [[String]] {
        guard s.count >= 3 else { return [] }
        var out: [[String]] = []

        // Other films to mix in: your other films, then the year's best-known films
        let year = String(s.films.last?.entry.d.prefix(4) ?? D.today.prefix(4))
        let popular = films.filter { $0.date.hasPrefix(year) && $0.spect != nil }
            .sorted { ($0.spect ?? 0) > ($1.spect ?? 0) }.map { $0.title }
        func titles(besides right: String, from mine: [String]) -> [String] {
            var pool = mine.filter { $0 != right }.shuffled()
            for t in popular where !pool.contains(t) && t != right && pool.count < 12 { pool.append(t) }
            return Array(pool.prefix(3))
        }
        func names(besides right: String, from mine: [String], extra: [String]) -> [String] {
            var pool = mine.filter { $0 != right }
            for n in extra.shuffled() where !pool.contains(n) && n != right { pool.append(n) }
            return Array(pool.prefix(3))
        }
        func add(_ kind: String, _ right: String, _ wrong: [String]) {
            guard wrong.count >= 2 else { return }
            out.append([kind, right] + wrong)
        }
        /// A clear winner only: a tie would have two right answers.
        func winner(_ list: [(name: String, count: Int)], min: Int = 1) -> String? {
            guard let a = list.first, a.count >= min, a.count > (list.dropFirst().first?.count ?? 0) else { return nil }
            return a.name
        }

        add("count", String(s.count), Store.near(s.count))
        if let top = s.topRated {
            let lower = s.films.filter { $0.entry.value > 0 && $0.entry.value < top.entry.value }.map { $0.title }
            add("top", top.title, titles(besides: top.title, from: lower))
        }
        if let c = winner(s.cinemas) {
            let known = s.cinemas.map { $0.name } + myCinemas
            add("cinema", c, names(besides: c, from: Array(known.dropFirst()), extra: cinemas.prefix(30).map { $0.name }))
        }
        if let g = winner(s.genres) {
            let common = Dictionary(films.flatMap { $0.genres }.map { ($0, 1) }, uniquingKeysWith: +)
                .sorted { $0.value > $1.value }.prefix(14).map { Film.genreLabel($0.key) }
            add("genre", g, names(besides: g, from: s.genres.dropFirst().map { $0.name }, extra: common))
        }
        if let a = winner(s.actors, min: 2) {
            let cast = films.filter { $0.date.hasPrefix(year) }.flatMap { Array(Store.names($0.cast).prefix(2)) }
            add("actor", a, names(besides: a, from: s.actors.dropFirst().prefix(6).map { $0.name }, extra: Array(Set(cast)).prefix(40).map { $0 }))
        }
        if let d = s.weekdays.first, d.count > (s.weekdays.dropFirst().first?.count ?? 0) {
            let others = (1...7).filter { $0 != d.day }.shuffled().prefix(3).map { String($0) }
            add("day", String(d.day), others)
        }
        if let dir = winner(s.directors, min: 2) {
            let more = films.filter { $0.date.hasPrefix(year) }.compactMap { $0.dir?.components(separatedBy: ",").first?.trimmingCharacters(in: .whitespaces) }
            add("director", dir, names(besides: dir, from: s.directors.dropFirst().prefix(6).map { $0.name }, extra: Array(Set(more)).prefix(40).map { $0 }))
        }
        if s.count >= 4, let first = s.films.first {
            add("first", first.title, titles(besides: first.title, from: s.films.dropFirst().map { $0.title }))
        }
        if s.hours >= 4 { add("hours", String(s.hours), Store.near(s.hours)) }
        if let avg = s.averageRating {
            let r = (avg * 10).rounded() / 10
            let wrong = [r - 1, r - 0.5, r + 0.5, r + 1].filter { $0 >= 0.5 && $0 <= 5 }.shuffled().prefix(3)
            add("rating", String(format: "%.1f", r), wrong.map { String(format: "%.1f", $0) })
        }
        // Newer questions
        let x = extras(s)
        if let b = winner(s.buddies) {
            add("buddy", b, names(besides: b, from: s.buddies.dropFirst().map { $0.name }, extra: companions))
        }
        let rated = s.films.filter { $0.entry.value > 0 }
        if rated.count >= 4, let low = rated.min(by: { $0.entry.value < $1.entry.value }),
           rated.filter({ $0.entry.value == low.entry.value }).count == 1 {
            add("lowest", low.title, titles(besides: low.title, from: rated.filter { $0.entry.value > low.entry.value }.map { $0.title }))
        }
        if x.timed >= 3, let most = x.slots.max(), x.slots.filter({ $0 == most }).count == 1, let i = x.slots.firstIndex(of: most) {
            add("time", String(i), (0..<4).filter { $0 != i }.map { String($0) })
        }
        if let c = x.countries.first, c.count > (x.countries.dropFirst().first?.count ?? 0), x.withCountry >= 3 {
            let common = ["FR", "US", "GB", "JP", "KR", "IT", "ES", "DE", "IN", "BE"]
            var pool = x.countries.dropFirst().map(\.region)
            for r in common.shuffled() where r != c.region && !pool.contains(r) { pool.append(r) }
            add("country", c.region, Array(pool.prefix(3)))
        }
        if let n = x.niche {
            let bigger = s.films.filter { ($0.id != n.film.id) && (boxOffice[$0.id]?.last?.total ?? 0) > n.total * 2 }.map { $0.title }
            add("niche", n.film.title, Array(bigger.shuffled().prefix(3)))
        }
        if let m = x.busiestMonth, s.count >= 5 {
            add("month", String(m), (1...12).filter { $0 != m }.shuffled().prefix(3).map { String($0) })
        }
        if s.count >= 4, let l = x.longest, let d = l.duration {
            add("longest", l.title, Array(s.films.filter { ($0.duration ?? 999) < d - 10 }.map { $0.title }.shuffled().prefix(3)))
        }
        if s.count >= 4, let last = x.last, last.id != s.films.first?.id {
            add("last", last.title, titles(besides: last.title, from: s.films.dropLast().map { $0.title }))
        }
        let gaps = rated.compactMap { w in w.film?.press.map { (w, $0 - w.entry.value) } }
        if let snub = gaps.max(by: { $0.1 < $1.1 }), snub.1 >= 1 {
            let others = gaps.filter { $0.1 < snub.1 - 0.5 }.map { $0.0.title }
            add("snub", snub.0.title, Array(others.shuffled().prefix(3)))
        }
        // Guess my rating: a film that isn't already the answer to another question
        let used = Set(out.flatMap { [$0[1]] })
        if let g = rated.filter({ !used.contains($0.title) }).shuffled().first {
            out.append(["stars", String(format: "%.1f", g.entry.value), g.title])
        }
        // Which of these did I not see: a well-known film of the year, among three of yours
        let mine = Set(s.films.map { $0.title })
        if s.count >= 3, let other = films.filter({ $0.date.hasPrefix(year) && $0.isFirstRelease && seen[$0.id] == nil && !mine.contains($0.title) && $0.spect != nil })
            .sorted(by: { ($0.spect ?? 0) > ($1.spect ?? 0) }).prefix(15).shuffled().first {
            out.append(["unseen", other.title] + Array(s.films.map { $0.title }.shuffled().prefix(3)))
        }
        // Higher or lower than the critics
        if let h = gaps.filter({ abs($0.1) >= 0.5 && !used.contains($0.0.title) }).shuffled().first {
            let higher = h.1 < 0
            out.append(["critics", higher ? "h" : "l", higher ? "l" : "h", h.0.title, String(format: "%.1f", h.0.film?.press ?? 0)])
        }
        // Three films from favourite to least favourite (all different ratings)
        var trio: [WatchedFilm] = []
        for w in rated.shuffled() where !trio.contains(where: { $0.entry.value == w.entry.value }) && trio.count < 3 { trio.append(w) }
        if trio.count == 3 {
            out.append(["order"] + trio.sorted { $0.entry.value > $1.entry.value }.map { $0.title })
        }

        // The count first, then a mix of the rest
        guard let head = out.first else { return [] }
        return [head] + Array(out.dropFirst().shuffled().prefix(9))
    }

    /// Three wrong numbers around the right one.
    static func near(_ n: Int) -> [String] {
        let d = Double(n)
        var out: [Int] = []
        for x in [Int(d * 0.6), Int(d * 1.45), Int(d * 1.9), n + 3, n - 2, n + 7, n * 3] where x > 0 && x != n && !out.contains(x) {
            out.append(x)
        }
        return out.prefix(3).map { String($0) }
    }

    /// https://…/quiz.html#z… with the questions packed in the address (after the #, so no server ever
    /// sees them): name, period and questions as plain text, compressed, so the link stays short enough
    /// for every messaging app to make it tappable.
    func quizLink(_ s: StatsSummary, name: String) -> URL? {
        let q = quizQuestions(s)
        guard q.count >= 3 else { return nil }
        let codes = ["count": "c", "top": "t", "cinema": "m", "genre": "g", "actor": "a", "day": "d",
                     "director": "r", "first": "f", "hours": "h", "rating": "s",
                     "buddy": "b", "lowest": "l", "time": "k", "country": "o", "niche": "n", "month": "x",
                     "longest": "y", "last": "e", "snub": "i", "stars": "v", "unseen": "u", "critics": "p", "order": "q"]
        func clean(_ t: String) -> String {
            t.replacingOccurrences(of: "\u{1D}", with: " ").replacingOccurrences(of: "\u{1E}", with: " ")
                .replacingOccurrences(of: "\u{1F}", with: " ")
        }
        let body = q.compactMap { item -> String? in
            guard let k = codes[item[0]] else { return nil }
            return ([k] + item.dropFirst().map(clean)).joined(separator: "\u{1D}")
        }.joined(separator: "\u{1E}")
        let text = [clean(name.trimmingCharacters(in: .whitespaces)), clean(s.period.name), body].joined(separator: "\u{1F}")
        // Apple's zlib is raw DEFLATE, which the page reads with DecompressionStream("deflate-raw")
        guard let raw = text.data(using: .utf8), let packed = try? (raw as NSData).compressed(using: .zlib) as Data else { return nil }
        let code = packed.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        return URL(string: Store.quizWeb + "#z" + code)
    }
}

/// Pops up on the recap's last card: send the quiz to friends.
struct QuizOffer: View {
    let url: URL
    let period: String
    let questions: Int
    let close: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top) {
                Text("🎯").font(.system(size: 34))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Quiz your friends").font(.headline)
                    Text("\(questions) questions about your \(period) at the cinema. Who knows you best?")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Button(action: close) { Image(systemName: "xmark.circle.fill").font(.title3).foregroundStyle(.secondary) }
                    .accessibilityLabel("Not now")
            }
            ShareLink(item: url, subject: Text("Quiz your friends"),
                      message: Text("How well do you know my \(period) at the cinema? Take my quiz 🍿")) {
                Label("Send the quiz", systemImage: "paperplane.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.theme, in: Capsule())
                    .foregroundStyle(.white)
            }
            Link("Try it yourself", destination: url).font(.footnote)
        }
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(radius: 16)
        .padding(.horizontal, 16)
    }
}
