import SwiftUI

// MARK: - The people on a film's page, with their photos
// data/people.json (scripts/people.py): the well-known cast, the directors and the producers of each film, from TMDB.

/// A file of names the app downloads, with the time it was made.
protocol CreditsFile: Decodable, Sendable {
    var built: String { get }
    var isEmpty: Bool { get }
}

struct PeopleBook: CreditsFile {
    var built = ""
    /// [name, portrait: a TMDB path without the "/" and ".jpg" around it, or ""]
    private var people: [[String]] = []
    /// Film id → its cast, directors and producers, as places in `people`.
    private var films: [String: [[Int]]] = [:]
    /// Folded name → places in `people`, worked out once when the file is read (off the main thread).
    private var places: [String: [Int]] = [:]

    enum Part: Int { case cast, directors, producers }

    var isEmpty: Bool { films.isEmpty }

    private enum CodingKeys: String, CodingKey { case built, people, films }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        built = try c.decode(String.self, forKey: .built)
        people = try c.decode([[String]].self, forKey: .people)
        films = try c.decode([String: [[Int]]].self, forKey: .films)
        for (i, p) in people.enumerated() {
            if let n = p.first { places[n.folded, default: []].append(i) }
        }
    }

    private func credit(_ i: Int) -> Credit? {
        guard people.indices.contains(i), people[i].count == 2 else { return nil }
        return Credit(name: people[i][0], face: people[i][1].isEmpty ? nil : "https://image.tmdb.org/t/p/w185/\(people[i][1]).jpg")
    }

    func credits(_ film: String, _ part: Part) -> [Credit] {
        guard let lists = films[film], lists.indices.contains(part.rawValue) else { return [] }
        return lists[part.rawValue].compactMap(credit)
    }

    /// The photo of someone only known by name: none when two people have that name.
    func face(_ name: String) -> String? {
        guard let found = places[name.folded], found.count == 1 else { return nil }
        return credit(found[0])?.face
    }
}

/// One name in a film's credits.
struct Credit: Hashable {
    let name: String
    let face: String?
}

extension Store {
    /// The people and the voices: the copies on this iPhone, then fresh ones every other day.
    func loadPeople() async {
        await freshen("people", \.people)
        await freshen("voices", \.voices)
    }

    /// The studios and the countries (FilmLabels.swift), on their own: they don't wait for the bigger lists.
    func loadStudios() async { await freshen("studios", \.studios) }

    private func freshen<Book: CreditsFile>(_ name: String, _ kept: ReferenceWritableKeyPath<Store, Book>) async {
        func read(_ data: Data) async -> Book? {
            await Task.detached(priority: .utility) { try? JSONDecoder().decode(Book.self, from: data) }.value
        }
        let copy = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("\(name).json")
        if self[keyPath: kept].isEmpty, let data = try? Data(contentsOf: copy), let book = await read(data) { self[keyPath: kept] = book }
        let checked = "\(name)CheckedAt"
        guard self[keyPath: kept].isEmpty || Date().timeIntervalSince1970 - UserDefaults.standard.double(forKey: checked) > 2 * 86_400,
              let remote = URL(string: "https://raw.githubusercontent.com/\(Feed.repo)/main/data/\(name).json"),
              let (data, response) = try? await URLSession.shared.data(from: remote),
              (response as? HTTPURLResponse)?.statusCode == 200, let book = await read(data), !book.isEmpty else { return }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: checked)
        guard book.built > self[keyPath: kept].built else { return }
        try? data.write(to: copy, options: .atomic)
        self[keyPath: kept] = book
    }

    /// Who plays in a film, the biggest parts first, and any name only the listings have.
    func cast(of f: Film) -> [Credit] {
        var known = people.credits(f.id, .cast)
        if known.isEmpty { known = (casts.actors(f.id) ?? []).map { Credit(name: $0, face: casts.face($0)) } }
        return Self.merge(known, Store.names(f.cast).prefix(6).map { Credit(name: $0, face: people.face($0) ?? casts.face($0)) })
    }

    func directors(of f: Film) -> [Credit] {
        let known = people.credits(f.id, .directors)
        return known.isEmpty ? Store.names(f.dir).prefix(4).map { Credit(name: $0, face: people.face($0)) } : known
    }

    func producers(of f: Film) -> [Credit] { people.credits(f.id, .producers) }

    /// `known`, then the listed names it lacks. "Bong Joon Ho" is "Bong Joon-ho", "Tony Leung" is "Tony Leung Chiu-wai".
    private static func merge(_ known: [Credit], _ listed: [Credit]) -> [Credit] {
        func words(_ s: String) -> Set<Substring> { Set(s.folded.lowercased().split { !$0.isLetter && !$0.isNumber }) }
        var out: [Credit] = [], taken: [(letters: String, words: Set<Substring>)] = []
        for c in known + listed {
            let l = c.name.lettersOnly, w = words(c.name)
            if taken.contains(where: { $0.letters == l || (min(w.count, $0.words.count) > 1 && (w.isSubset(of: $0.words) || $0.words.isSubset(of: w))) }) { continue }
            out.append(c)
            taken.append((l, w))
        }
        return out
    }
}

/// A round photo, or the person's initials when there is none (or until it's there).
struct CreditPhoto: View {
    let credit: Credit
    var size: CGFloat = 44
    @State private var loaded: UIImage?

    var body: some View {
        ZStack {
            if let img = PosterCache.shared.memory(credit.face) ?? loaded {
                // Portraits are upright, the face in the upper half: the top is trimmed a little so the chin fits
                Image(uiImage: img).resizable().scaledToFill().frame(width: size, height: size, alignment: .top)
                    .offset(y: -size * 0.07)
            } else {
                GuessInitials(name: credit.name, width: size, height: size).foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
        .task(id: credit.face) {
            loaded = nil
            if let u = credit.face { loaded = await PosterCache.shared.image(u) }
        }
    }
}

/// The credits lines of a film page: one row per person with their photo, each opening their films. The first
/// `limit` show, the others on demand.
struct CreditRows: View {
    let label: LocalizedStringKey
    let people: [Credit]
    /// Nil: the row opens nothing.
    let role: PersonRole?
    var limit = 6
    @State private var all = false

    var body: some View {
        // One more row isn't worth a button
        let short = !all && people.count > limit + 1
        ForEach(Array((short ? Array(people.prefix(limit)) : people).enumerated()), id: \.offset) { i, c in
            if let role {
                NavigationLink { PersonView(name: c.name, role: role) } label: { line(c, first: i == 0) }
                    .accessibilityHint(String(localized: "Shows all their films"))
            } else {
                line(c, first: i == 0)
            }
        }
        if short {
            Button { withAnimation { all = true } } label: {
                Text("Show \(people.count - limit) more")
            }
        }
    }

    private func line(_ c: Credit, first: Bool) -> some View {
        HStack(spacing: 12) {
            CreditPhoto(credit: c)
            VStack(alignment: .leading, spacing: 2) {
                if first { Text(label).font(.caption).foregroundStyle(.secondary) }
                Text(c.name)
            }
        }
        .accessibilityElement(children: .combine)
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] + 56 }  // below the name, photo or not
    }
}
