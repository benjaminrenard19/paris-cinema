import SwiftUI

// MARK: - Animated films: who voices the main characters, in the original version and in French
// data/voices.json (scripts/voices.py): the French voices from French Wikipedia, the original ones from there and TMDB.

struct VoiceBook: CreditsFile {
    var built = ""
    private var people: [[String]] = []
    private var films: [String: [Part]] = [:]

    var isEmpty: Bool { films.isEmpty }

    /// [character, its English name when it's another, original voice, French voice], voices as places in `people` (-1: not known)
    private struct Part: Decodable, Sendable {
        let name: String, english: String
        let original: Int, french: Int

        init(from decoder: Decoder) throws {
            var c = try decoder.unkeyedContainer()
            name = try c.decode(String.self)
            english = try c.decode(String.self)
            original = try c.decode(Int.self)
            french = try c.decode(Int.self)
        }
    }

    private enum CodingKeys: String, CodingKey { case built, people, films }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        built = try c.decode(String.self, forKey: .built)
        people = try c.decode([[String]].self, forKey: .people)
        films = try c.decode([String: [Part]].self, forKey: .films)
    }

    private func credit(_ i: Int, _ face: (String) -> String?) -> Credit? {
        guard people.indices.contains(i), people[i].count == 2 else { return nil }
        let name = people[i][0], photo = people[i][1]
        return Credit(name: name, face: photo.isEmpty ? face(name) : "https://image.tmdb.org/t/p/w185/\(photo).jpg")
    }

    /// The main characters of a film. `face` finds the photo of a voice that has none here.
    func voices(_ film: String, inFrench: Bool, face: (String) -> String?) -> [Voice] {
        (films[film] ?? []).map {
            Voice(character: inFrench || $0.english.isEmpty ? $0.name : $0.english, original: credit($0.original, face), french: credit($0.french, face))
        }
    }
}

struct Voice: Hashable {
    let character: String
    let original: Credit?
    let french: Credit?
}

/// One row per main character: the voice of the original version and the French one, side by side.
struct VoicesSection: View {
    @Environment(Store.self) private var store
    let filmId: String

    var body: some View {
        let french = Bundle.main.preferredLocalizations.first?.hasPrefix("fr") == true
        let list = store.voices.voices(filmId, inFrench: french) { store.people.face($0) }
        if !list.isEmpty {
            Section {
                ForEach(Array(list.enumerated()), id: \.offset) { _, v in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(v.character).font(.headline)
                        HStack(alignment: .top, spacing: 12) {
                            if let o = v.original { voice(o, String(localized: "Original version")) }
                            if let f = v.french { voice(f, String(localized: "French version")) }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text("Main voices")
            } footer: {
                Text(list.contains { $0.french != nil } ? String(localized: "Photos: TMDB. French voices: Wikipedia.") : String(localized: "Photos: TMDB"))
            }
        }
    }

    private func voice(_ c: Credit, _ version: String) -> some View {
        HStack(spacing: 8) {
            CreditPhoto(credit: c, size: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text(version).font(.caption2).foregroundStyle(.secondary)
                Text(c.name).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
