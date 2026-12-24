import Foundation

// MARK: - Everyone behind every film: the search and the people pages
// data/credits.json (scripts/credits.py): the whole cast, the directors, the producers and the studios of each film,
// from TMDB. The lists themselves only name two or three actors, and casts.json only the well-known ones.

/// Names one after the other in a single block of text, to go through 100,000s of them as you type.
struct NameList: Sendable {
    private var bytes: [UInt8] = [10]
    private var starts: [Int32] = []
    /// The names as they're written, and where every 16th one starts.
    private var written: [UInt8] = []
    private var marks: [Int32] = []

    /// The names, one a line.
    init(_ names: String) {
        guard !names.isEmpty else { return }
        bytes.append(contentsOf: Self.key(names).utf8)
        bytes.append(10)
        for (i, b) in bytes.enumerated() where b == 10 && i < bytes.count - 1 { starts.append(Int32(i + 1)) }
        written = Array(names.utf8)
        marks = [0]
        var line = 0
        for (i, b) in written.enumerated() where b == 10 {
            line += 1
            if line % 16 == 0 { marks.append(Int32(i + 1)) }
        }
    }

    var count: Int { starts.count }

    /// A name as it's written: "Éric Rohmer".
    func name(_ i: Int) -> String {
        guard marks.indices.contains(i / 16) else { return "" }
        var rest = written[Int(marks[i / 16])...]
        for _ in 0..<(i % 16) { rest = rest.drop { $0 != 10 }.dropFirst() }
        return String(decoding: rest.prefix { $0 != 10 }, as: UTF8.self)
    }

    static func key(_ s: String) -> String { s.folded.replacingOccurrences(of: "’", with: "'") }

    /// The places of the names that are exactly this one, accents and capitals aside.
    func places(of name: String) -> [Int] {
        let key = Array(Self.key(name).utf8)
        guard !key.isEmpty else { return [] }
        return scan([10] + key + [10]) { at, _ in at + 1 }
    }

    /// The places of the names with all these words. Whole words, except the last of several, still being typed:
    /// "heat" isn't Heather, "nicolas ca" is Nicolas Cage.
    func places(with words: [String]) -> [Int] {
        let keys = words.map { Array(Self.key($0).utf8) }.filter { !$0.isEmpty }
        guard let longest = keys.max(by: { $0.count < $1.count }), keys.count > 1 || longest.count > 2 else { return [] }
        return scan(longest) { at, line in
            keys.enumerated().allSatisfy { i, k in has(k, in: line, whole: keys.count == 1 || i < keys.count - 1) } ? line.lowerBound : nil
        }
    }

    /// Goes from one `needle` to the next, each name at most once. `check` gives where the name found starts.
    private func scan(_ needle: [UInt8], _ check: (Int, Range<Int>) -> Int?) -> [Int] {
        var out: [Int] = []
        bytes.withUnsafeBytes { all in
            var from = 0
            while from < all.count, let hit = memmem(all.baseAddress! + from, all.count - from, needle, needle.count) {
                let at = all.baseAddress!.distance(to: UnsafeRawPointer(hit))
                let i = place(at + (needle.first == 10 ? 1 : 0))
                let start = Int(starts[i]), end = i + 1 < starts.count ? Int(starts[i + 1]) - 1 : bytes.count - 1
                if check(at, start..<end) != nil { out.append(i) }
                from = end
            }
        }
        return out
    }

    /// Which name the byte at `at` is in.
    private func place(_ at: Int) -> Int {
        var low = 0, high = starts.count - 1
        while low < high {
            let mid = (low + high + 1) / 2
            if Int(starts[mid]) <= at { low = mid } else { high = mid - 1 }
        }
        return low
    }

    private func has(_ word: [UInt8], in line: Range<Int>, whole: Bool) -> Bool {
        func inWord(_ i: Int) -> Bool {
            guard line.contains(i) else { return false }
            let b = bytes[i]
            return b >= 0x80 || (b >= 48 && b <= 57) || (b >= 97 && b <= 122)
        }
        guard line.count >= word.count else { return false }
        for at in line.lowerBound...(line.upperBound - word.count) where bytes[at] == word[0] && !inWord(at - 1) {
            if (!whole || !inWord(at + word.count)) && bytes[at..<at + word.count].elementsEqual(word) { return true }
        }
        return false
    }
}

/// The words of a search, compared byte by byte: 25 times faster than Swift's text over 100,000 films.
struct SearchWords: Sendable {
    private let words: [[UInt8]]

    init(_ words: [String]) { self.words = words.map { Array($0.utf8) } }

    /// Every word starts a word of the film's text ("heat" isn't in "theatre"), or is anywhere in its title.
    /// `text` is already folded.
    func match(_ text: String, title: @autoclosure () -> String) -> Bool {
        var text = text, inside: [[UInt8]] = []
        let there = text.withUTF8 { t in
            words.allSatisfy { w in
                switch Self.look(for: w, in: t) {
                case nil: return false
                case true?: return true
                case false?: inside.append(w); return true
                }
            }
        }
        guard there, !inside.isEmpty else { return there }
        var name = title().folded
        return name.withUTF8 { t in inside.allSatisfy { Self.look(for: $0, in: t) != nil } }
    }

    /// 0 when every word starts a word of the title, 1 when they're anywhere in it ("heat" in "théâtre"), else 2.
    func rank(_ title: String) -> Int {
        var name = title.folded
        return name.withUTF8 { t in
            words.reduce(0) { worst, w in
                let there = Self.look(for: w, in: t)
                return max(worst, there == nil ? 2 : there == true ? 0 : 1)
            }
        }
    }

    /// True at the start of a word, false only inside one, nil when it isn't there.
    private static func look(for w: [UInt8], in t: UnsafeBufferPointer<UInt8>) -> Bool? {
        guard let base = t.baseAddress, !w.isEmpty else { return nil }
        var from = 0, seen = false
        while from < t.count, let hit = memmem(base + from, t.count - from, w, w.count) {
            let at = UnsafeRawPointer(base).distance(to: UnsafeRawPointer(hit))
            let before = at == 0 ? 32 : t[at - 1]
            if before < 0x80, !(48...57).contains(before), !(97...122).contains(before) { return true }
            seen = true
            from = at + 1
        }
        return seen ? false : nil
    }
}

struct CreditBook: Decodable, Sendable {
    var built = ""
    private var films: [String] = []
    private var roles: [String: Role] = [:]

    var isEmpty: Bool { films.isEmpty }

    private struct Role: Decodable, Sendable {
        let names: NameList
        /// The films of all the names, one after the other; name i's are from ends[i - 1] to ends[i].
        private var ends: [Int32] = []
        private var films: [Int32] = []

        /// Who each name is: their number in an earlier role, -1 when they have none. Empty in the files made before it.
        private var who: [Int32] = []

        private enum CodingKeys: String, CodingKey { case n, f, w }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            names = NameList(try c.decode(String.self, forKey: .n))
            if let w = try c.decodeIfPresent(String.self, forKey: .w) {
                who = w.split(separator: "\n", omittingEmptySubsequences: false).map { Int32($0) ?? -1 }
            }
            // Text, read by hand: a list for each name takes seconds to decode.
            var text = try c.decode(String.self, forKey: .f)
            guard !text.isEmpty else { return }
            text.withUTF8 { t in
                var n: Int32 = 0
                for b in t {
                    if b >= 48 && b <= 57 { n = n &* 10 &+ Int32(b - 48); continue }
                    films.append(n)
                    n = 0
                    if b == 10 { ends.append(Int32(films.count)) }
                }
                films.append(n)
                ends.append(Int32(films.count))
            }
        }

        func count(_ i: Int) -> Int { films(i).count }

        /// Nil when the file doesn't say.
        func earlier(_ i: Int) -> Int? { who.indices.contains(i) ? Int(who[i]) : nil }

        func films(_ i: Int) -> ArraySlice<Int32> {
            ends.indices.contains(i) ? films[(i == 0 ? 0 : Int(ends[i - 1]))..<Int(ends[i])] : []
        }
    }

    private enum CodingKeys: String, CodingKey { case built, films, actor, director, producer, studio }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        built = try c.decode(String.self, forKey: .built)
        films = try c.decode([String].self, forKey: .films)
        for k in [CodingKeys.actor, .director, .producer, .studio] {
            roles[k.stringValue] = try c.decode(Role.self, forKey: k)
        }
    }

    private func ids(_ places: ArraySlice<Int32>) -> [String] {
        places.compactMap { films.indices.contains(Int($0)) ? films[Int($0)] : nil }
    }

    /// The films of every actor, director, producer or studio whose name has these words.
    func films(matching words: [String]) -> Set<String> {
        var out = Set<String>()
        for role in roles.values {
            for i in role.names.places(with: words) { out.formUnion(ids(role.films(i))) }
        }
        return out
    }

    /// The films of this person, and those of others with the same name. The one meant is the one with the most films
    /// (`namesake` 0); 1 is the next one, and so on.
    func films(of name: String, as role: PersonRole, namesake: Int = 0) -> (theirs: Set<String>, namesakes: Set<String>) {
        guard let book = roles[role.rawValue] else { return ([], []) }
        var found = Self.byFilms(book.names.places(of: name), in: book).map { Set(ids(book.films($0))) }
        guard found.indices.contains(namesake) else { return ([], []) }
        let theirs = found.remove(at: namesake)
        return (theirs, found.reduce(into: Set()) { $0.formUnion($1) }.subtracting(theirs))
    }

    /// The most films first, always in the same order.
    private static func byFilms(_ places: [Int], in book: Role) -> [Int] {
        places.sorted { (book.count($0), $1) > (book.count($1), $0) }
    }

    /// Someone in one role. `who` is the same for all the roles of one person.
    private struct Entry { let role: PersonRole, place: Int, namesake: Int, films: Int, who: String }

    /// The people with these names, in each role. `places` gives where they are in a role's names.
    private func entries(_ places: (NameList) -> [Int]) -> [Entry] {
        var out: [Entry] = [], first = 0
        for role in PersonRole.allCases {
            guard let book = roles[role.rawValue] else { continue }
            for (key, same) in Dictionary(grouping: places(book.names), by: { NameList.key(book.names.name($0)) }) {
                for (n, i) in Self.byFilms(same, in: book).enumerated() {
                    // A file that doesn't say who's who: the one with the most films in each role is taken for one person
                    let who = book.earlier(i).map { "\($0 >= 0 ? $0 : first + i)" } ?? (role == .actor && linked ? "\(i)" : n == 0 ? key : "\(key) \(role) \(n)")
                    out.append(Entry(role: role, place: i, namesake: n, films: book.count(i), who: who))
                }
            }
            first += book.names.count
        }
        return out
    }

    private var linked: Bool { roles[PersonRole.director.rawValue]?.earlier(0) != nil }

    /// All the roles of someone, what they're best known for first.
    func roles(of name: String, as role: PersonRole, namesake: Int) -> [PersonFound] {
        let all = entries { $0.places(of: name) }
        guard let who = all.first(where: { $0.role == role && $0.namesake == namesake })?.who else { return [] }
        return all.filter { $0.who == who }.sorted { $0.films * $0.role.weight > $1.films * $1.role.weight }
            .map { PersonFound(name: name, role: $0.role, namesake: $0.namesake) }
    }

    /// The people whose name has these words, the best known first: `votes` gives how many people rated a film.
    /// One line for each person, in the role they're best known for.
    func people(matching words: [String], limit: Int, current: Set<String> = [], votes: (String) -> Int) -> [PersonFound] {
        var out: [(person: PersonFound, fame: Double)] = []
        for one in Dictionary(grouping: entries { $0.places(with: words) }, by: \.who).values {
            guard let main = one.max(by: { $0.films * $0.role.weight < $1.films * $1.role.weight }), let book = roles[main.role.rawValue] else { continue }
            // Someone with one film, for one word: the film itself is in the results
            if words.count == 1, main.films < 2 { continue }
            // Fewer people know a film's producers than its actors
            let theirs = ids(book.films(main.place))
            // A film is its director's more than a supporting actor's. A film out this year brings them forward: votes come mostly from abroad, long after
            let now = main.role != .producer && theirs.contains(where: current.contains)
            let fame = theirs.reduce(0.0) { $0 + 1 + Double(votes($1)).squareRoot() } * (main.role == .producer ? 0.3 : main.role == .director ? 5 : 1) * (now ? 2 : 1)
            out.append((PersonFound(name: book.names.name(main.place), role: main.role, namesake: main.namesake), fame))
        }
        return out.sorted { ($0.fame, $1.person.id) > ($1.fame, $0.person.id) }.prefix(limit).map(\.person)
    }
}

/// Someone a search finds, with their page to open.
struct PersonFound: Hashable, Identifiable, Sendable {
    let name: String
    let role: PersonRole
    /// 0, or 1, 2… for the others with the same name and fewer films.
    var namesake = 0
    var face: String?
    /// Their films in the app, and the best known one.
    var films = 0
    var knownFor: String?

    var id: String { "\(role.rawValue) \(namesake) \(name)" }
}

/// What a search finds on the Films page: the people, then this year's films, the ones since 2015, then all the others.
struct FilmsFound {
    var query = ""
    var people: [PersonFound] = []
    var current: [Film] = [], older: [Film] = [], home: [Film] = []
}

extension Store {
    private static let creditsRemote = URL(string: "https://raw.githubusercontent.com/\(Feed.repo)/main/data/credits.json")!
    private static var creditsURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("credits.json")
    }

    /// The copy on this iPhone, then a fresh one once a week.
    func loadCredits() async {
        func read(_ data: Data) async -> CreditBook? {
            await Task.detached(priority: .utility) { try? JSONDecoder().decode(CreditBook.self, from: data) }.value
        }
        if credits.isEmpty, let data = try? Data(contentsOf: Self.creditsURL), let book = await read(data) { credits = book }
        let last = UserDefaults.standard.double(forKey: "creditsCheckedAt")
        guard credits.isEmpty || Date().timeIntervalSince1970 - last > 7 * 86_400,
              let data = await Feed.big(Self.creditsRemote, have: !credits.isEmpty, checked: last), let book = await read(data), !book.isEmpty else { return }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "creditsCheckedAt")
        guard book.built > credits.built else { return }
        try? data.write(to: Self.creditsURL, options: .atomic)
        credits = book
    }

    /// Every film the app knows whose title, people or studios match: titles first, then the newest.
    func findEverywhere(_ query: String) async -> FilmsFound {
        let words = query.folded.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return FilmsFound(query: query) }
        let films = films, history = history, home = home, byId = homeById, credits = credits, current = currentIds, past = historyIds
        let (lists, names) = await Task.detached(priority: .userInitiated) {
            let credited = credits.films(matching: words), search = SearchWords(words)
            func matches(_ list: [Film]) -> [Film] {
                list.filter { f in
                    credited.contains(f.id) || search.match(f.searchText, title: [f.title, f.orig ?? "", (f.aka ?? []).joined(separator: " ")].joined(separator: " "))
                }
            }
            func ordered(_ list: [Film]) -> [Film] {
                list.map { ($0, search.rank($0.title + " " + ($0.orig ?? ""))) }
                    .sorted { $0.1 != $1.1 ? $0.1 < $1.1 : ($0.0.date, $1.0.id) > ($1.0.date, $0.0.id) }.map(\.0)
            }
            let people = credits.people(matching: words, limit: 20, current: current) { byId[$0]?.v ?? 0 }
            let lists = [ordered(matches(films)), ordered(matches(history.filter { !current.contains($0.id) })),
                    ordered(home.filter { h in
                        !current.contains(h.id) && !past.contains(h.id)
                            && (credited.contains(h.id) || search.match(h.searchText, title: h.t + " " + (h.o ?? "")))
                    }.map(\.film))]
            return (lists, people)
        }.value
        // Their films, as on their page. The listings that name them are all in the results.
        let listed = lists[0] + lists[1]
        let people = names.compactMap { p -> PersonFound? in
            let theirs = self.films(with: p.name, as: p.role, namesake: p.namesake, among: listed)
            guard let best = theirs.first else { return nil }
            var p = p
            p.films = theirs.count
            p.knownFor = best.title
            p.face = self.face(of: p, in: theirs)
            return p
        }
        let once = searchOnce(lists[0], lists[1], lists[2])
        return FilmsFound(query: query, people: people, current: once[0], older: once[1], home: once[2])
    }
}

private extension Store {
    /// Their photo, from the credits of their own films: someone else's with the same name isn't theirs.
    func face(of p: PersonFound, in films: [Film]) -> String? {
        let part: PeopleBook.Part = p.role == .actor ? .cast : p.role == .director ? .directors : .producers
        for f in films.prefix(40) {
            if let c = people.credits(f.id, part).first(where: { $0.name == p.name }), let face = c.face { return face }
        }
        return nil
    }
}
