import SwiftUI

// MARK: - A film page's small pictures: genre emojis, country flags, studio logos
// data/studios.json (scripts/studios.py): the studios' logos and each film's countries, from TMDB.

struct StudioBook: CreditsFile {
    var built = ""
    /// [name, logo: a TMDB path without the "/" and ".png" around it, or ""], the studios with the most films first.
    private var studios: [[String]] = []
    /// Film id → its countries, two letters each, the main one first ("FRUS"), and its studios.
    private var films: [String: Entry] = [:]
    /// Studio's name (`lettersOnly`) → its logo, worked out once when the file is read (off the main thread).
    private var logos: [String: String] = [:]

    /// ["FRUS", 12, 40]: the countries, then places in `studios`.
    private struct Entry: Decodable {
        let countries: String
        var studios: [Int] = []

        init(from decoder: Decoder) throws {
            var c = try decoder.unkeyedContainer()
            countries = try c.decode(String.self)
            while !c.isAtEnd { studios.append(try c.decode(Int.self)) }
        }
    }

    var isEmpty: Bool { films.isEmpty }

    private enum CodingKeys: String, CodingKey { case built, studios, films }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        built = try c.decode(String.self, forKey: .built)
        studios = try c.decode([[String]].self, forKey: .studios)
        films = try c.decode([String: Entry].self, forKey: .films)
        for s in studios where s.count == 2 && !s[1].isEmpty {
            let key = s[0].lettersOnly
            if logos[key] == nil { logos[key] = s[1] }
        }
    }

    /// The studios of a film, with their own logos.
    func studios(of film: String) -> [StudioName] {
        (films[film]?.studios ?? []).compactMap { i in
            guard studios.indices.contains(i), studios[i].count == 2 else { return nil }
            return StudioName(name: studios[i][0], logo: studios[i][1].isEmpty ? nil : Self.url(studios[i][1]))
        }
    }

    private static func url(_ path: String) -> String { "https://image.tmdb.org/t/p/w185/\(path).png" }

    /// The name some studios have in the listings → the one that has the logo.
    private static let otherNames = [
        "warnerbros": "warnerbrospictures", "waltdisney": "waltdisneypictures", "mgm": "metrogoldwynmayer",
        "legendary": "legendarypictures", "marvel": "marvelstudios", "paramount": "paramountpictures",
        "dreamworks": "dreamworkspictures", "sonypictures": "sonypicturesentertainment", "lucasfilm": "lucasfilmltd",
        "film4": "film4productions", "universal": "universalpictures", "nikkatsu": "nikkatsucorporation",
        "shawbrothersstudio": "shawbrothers", "zentropa": "zentropaentertainments", "huayibrothers": "huayibrothersmedia",
    ]

    /// The logo of a studio only known by name.
    func logo(_ studio: String) -> String? {
        let family = Studio.names([studio]).first ?? studio
        for name in [studio.lettersOnly, family.lettersOnly] {
            if let path = logos[name] ?? Self.otherNames[name].flatMap({ logos[$0] }) {
                return Self.url(path)
            }
        }
        return nil
    }

    func countries(of film: String) -> [String] {
        let letters = Array(films[film]?.countries ?? "")
        return stride(from: 0, to: letters.count - 1, by: 2).map { String(letters[$0...$0 + 1]) }
    }
}

extension Film {
    private static let genreEmojis = [
        "action": "💥", "adventure": "🧭", "animation": "🎨", "art": "🖼️", "ballet": "🩰", "biopic": "👤", "bollywood": "🪷",
        "classic": "🎞️", "comedy": "😂", "comedy show": "🎤", "concert": "🎸", "courtroom": "⚖️", "crime": "🕵️",
        "documentary": "🎥", "drama": "🎭", "e-sports": "🎮", "erotic": "💋", "experimental": "🧪", "family": "👨‍👩‍👧‍👦",
        "fantasy": "🧙", "historical": "📜", "history": "📜", "horror": "👻", "horror comedy": "🧟", "indian film": "🪷",
        "judiciaire": "⚖️", "kids": "🧸", "legal": "⚖️", "live event": "📡", "martial arts": "🥋", "motorsport": "🏎️",
        "movie night": "🍿", "music": "🎵", "musical": "🎶", "musical comedy": "🎶", "musical theatre": "🎶", "mystery": "🔎",
        "opera": "🎼", "peplum": "🏛️", "reality tv": "📺", "romance": "❤️", "sci-fi": "🚀", "shorts": "⏱️", "show": "🎪",
        "special screening": "🎟️", "sport": "⚽️", "sports event": "🏟️", "spy": "🕶️", "spy thriller": "🕶️", "theatre": "🎟️",
        "thriller": "🔪", "travel": "🧳", "war": "🪖", "web series": "📱", "western": "🤠",
    ]

    /// "🎭 Drama · 😂 Comedy"
    func genreLine(limit: Int = .max) -> String? {
        let all = genres.prefix(limit).map { g in [Self.genreEmojis[g], Film.genreLabel(g)].compactMap { $0 }.joined(separator: " ") }
        return all.isEmpty ? nil : all.joined(separator: " · ")
    }
}

struct StudioName: Hashable {
    let name: String
    let logo: String?
}

/// Countries of origin, each with its flag.
enum Origins {
    /// Countries that are no more, and Northern Ireland, as TMDB codes them: their names, and today's flag when it's the same one.
    private static let former: [String: (en: String, fr: String, flag: String?)] = [
        "SU": ("USSR", "URSS", nil), "YU": ("Yugoslavia", "Yougoslavie", nil), "XG": ("East Germany", "Allemagne de l’Est", nil),
        "XI": ("Northern Ireland", "Irlande du Nord", "GB"),
        "XC": ("Czechoslovakia", "Tchécoslovaquie", "CZ"), "CS": ("Serbia and Montenegro", "Serbie-et-Monténégro", nil),
    ]
    /// Shorter than the system's names, as in the listings.
    private static let short: [String: (en: String, fr: String)] = [
        "US": ("USA", "États-Unis"), "GB": ("UK", "Royaume-Uni"), "HK": ("Hong Kong", "Hong Kong"),
        "MO": ("Macao", "Macao"), "PS": ("Palestine", "Palestine"), "CZ": ("Czech Republic", "République tchèque"),
    ]
    /// Names in the listings that the system doesn't know, and the ones whose flag was another.
    private static let listed = ["egypte": "EG", "hong-kong": "HK", "bénin": "BJ", "tchécoslovaquie": "XC", "czechoslovakia": "XC",
                                 "ussr": "SU", "soviet union": "SU", "yugoslavia": "YU", "east germany": "XG"]

    static func line(_ codes: [String]) -> String? {
        let all = codes.map { code in
            if let f = former[code] { return "\(f.flag.map { Languages.flag(region: $0) } ?? "🌍") \(D.isFrench ? f.fr : f.en)" }
            if let s = short[code] { return "\(Languages.flag(region: code)) \(D.isFrench ? s.fr : s.en)" }
            return Languages.country(code)
        }
        return all.isEmpty ? nil : all.joined(separator: " · ")
    }

    /// The listing's own countries: "France, Italy" → "🇫🇷 France · 🇮🇹 Italy".
    static func line(listing: String) -> String? {
        let all = Store.names(listing).map { name in
            if let code = listed[name.lowercased()] { return line([code]) ?? name }
            let flag = Languages.regions(ofCountries: name).first.map { Languages.flag(region: $0) } ?? "🌍"
            return "\(flag) \(Film.localizedList(name, lowerAfterFirst: false))"
        }
        return all.isEmpty ? nil : all.joined(separator: " · ")
    }
}

extension Store {
    /// The listing's countries, else TMDB's.
    func originLine(_ f: Film) -> String? {
        f.origin.flatMap { Origins.line(listing: $0) } ?? Origins.line(studios.countries(of: f.id))
    }
}

extension Store {
    /// TMDB's studios, else the companies the listing names. The listing also names people: not the ones already shown.
    func companies(of f: Film, besides people: [Credit]) -> [StudioName] {
        let known = studios.studios(of: f.id)
        if !known.isEmpty { return known }
        let shown = Set(people.map(\.name.lettersOnly))
        return Store.names(f.prod).filter { !shown.contains($0.lettersOnly) && !Studio.scraps.contains($0.folded) }
            .map { StudioName(name: $0, logo: studios.logo($0)) }
    }
}

/// The companies behind a film, one a line, with their logos.
struct StudioRows: View {
    let label: LocalizedStringKey
    let studios: [StudioName]

    var body: some View {
        let some = studios.contains { $0.logo != nil }
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            ForEach(studios, id: \.self) { studio in
                HStack(spacing: 12) {
                    if some { StudioLogo(url: studio.logo) }
                    Text(studio.name)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A logo on a white plate, or a dark one when the logo itself is light. A film symbol when there is none.
struct StudioLogo: View {
    let url: String?
    @State private var loaded: (image: UIImage, white: Bool)?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(loaded.map { $0.white ? Color(white: 0.15) : .white } ?? Color(.tertiarySystemFill))
            if let loaded {
                Image(uiImage: loaded.image).resizable().scaledToFit().padding(.horizontal, 6).padding(.vertical, 5)
            } else {
                Image(systemName: "film").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(width: 68, height: 38)
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.primary.opacity(0.1)))
        .accessibilityHidden(true)
        .task(id: url) {
            loaded = nil
            if let image = await PosterCache.shared.image(url), !Task.isCancelled { loaded = (image, Self.isWhite(image)) }
        }
    }

    /// Whether what is drawn (not the see-through part) is too light for a white plate.
    private static func isWhite(_ image: UIImage) -> Bool {
        guard let cg = image.cgImage else { return false }
        let side = 32
        var px = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = px.withUnsafeMutableBytes { raw -> Bool in
            guard let c = CGContext(data: raw.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            c.draw(cg, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return false }
        var light = 0.0, alpha = 0.0
        for i in stride(from: 0, to: px.count, by: 4) {
            light += 0.3 * Double(px[i]) + 0.59 * Double(px[i + 1]) + 0.11 * Double(px[i + 2])  // already times alpha
            alpha += Double(px[i + 3])
        }
        // A picture with no see-through part brings its own background
        return alpha > 0 && alpha < Double(side * side) * 250 && light / alpha > 0.62
    }
}
