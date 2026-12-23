import SwiftUI

// MARK: - Fun facts on a film's page, below its cast and producers
// data/facts.json (scripts/facts.py): stories from the making of the best-known films, and for the others their
// prizes and nominations, the book or film they come from, where they were filmed… from Wikidata.

struct FilmFactLine: Decodable, Hashable {
    let emoji: String
    let en: String
    let fr: String

    /// ["🏆", English, French]
    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        emoji = try c.decode(String.self)
        en = try c.decode(String.self)
        fr = try c.decode(String.self)
    }

    var text: String { D.isFrench ? fr : en }
}

struct FactBook: Decodable {
    var built = ""
    /// Film id → its facts, the best first.
    var films: [String: [FilmFactLine]] = [:]
}

extension Store {
    private static let factsRemote = URL(string: "https://raw.githubusercontent.com/\(Feed.repo)/main/data/facts.json")!
    private static var factsURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("facts.json")
    }

    /// The newer of the downloaded facts and the ones shipped with the app, then a fresh copy once a day.
    func loadFacts() async {
        func read(_ data: Data) async -> FactBook? {
            await Task.detached(priority: .utility) { try? JSONDecoder().decode(FactBook.self, from: data) }.value
        }
        if facts.films.isEmpty {
            for url in [Bundle.main.url(forResource: "facts", withExtension: "json"), Self.factsURL].compactMap({ $0 }) {
                if let data = try? Data(contentsOf: url), let book = await read(data), book.built > facts.built { facts = book }
            }
        }
        let last = UserDefaults.standard.double(forKey: "factsCheckedAt")
        guard Date().timeIntervalSince1970 - last > 86_400,
              let (data, response) = try? await URLSession.shared.data(from: Self.factsRemote),
              (response as? HTTPURLResponse)?.statusCode == 200, let book = await read(data), !book.films.isEmpty else { return }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "factsCheckedAt")
        guard book.built > facts.built else { return }
        try? data.write(to: Self.factsURL, options: .atomic)
        facts = book
    }
}

/// "Did you know?", on a film's page. Nothing at all for a film without a fact.
struct FilmFactsSection: View {
    @Environment(Store.self) private var store
    let filmId: String

    var body: some View {
        if let facts = store.facts.films[filmId], !facts.isEmpty {
            Section("Did you know?") {
                ForEach(facts, id: \.self) { fact in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(fact.emoji).accessibilityHidden(true)
                        Text(fact.text).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
