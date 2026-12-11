import Foundation

/// Languages spoken in a film, shown as a flag and a name: "🇺🇸 English · 🇪🇸 Spanish".
/// The flag follows the film's own country when that country speaks the language
/// (English in an American film is 🇺🇸, in a British one 🇬🇧).
enum Languages {
    /// Language code → its usual country first, then other countries that speak it.
    private static let regions: [String: [String]] = [
        "en": ["GB", "US", "IE", "AU", "NZ", "CA", "ZA", "IN", "NG", "JM"],
        "fr": ["FR", "BE", "CH", "CA", "LU", "SN", "CI", "ML", "CM", "HT", "MA", "DZ", "TN"],
        "es": ["ES", "MX", "AR", "CO", "CL", "CU", "PE", "VE", "UY", "BO", "EC", "GT", "PY", "DO"],
        "pt": ["PT", "BR", "AO", "MZ", "CV"],
        "de": ["DE", "AT", "CH", "LU"],
        "it": ["IT", "CH"],
        "nl": ["NL", "BE"],
        "zh": ["CN", "TW", "HK", "SG"], "cmn": ["CN", "TW"], "yue": ["HK", "CN"],
        "ar": ["EG", "MA", "DZ", "TN", "LB", "SY", "IQ", "JO", "PS", "SA", "AE", "QA", "LY", "SD", "YE"],
        "ru": ["RU", "BY", "KZ"],
        "sv": ["SE", "FI"], "ko": ["KR", "KP"], "ro": ["RO", "MD"], "sr": ["RS", "BA", "ME"],
        "sh": ["RS", "HR", "BA"], "fa": ["IR", "AF"], "ta": ["IN", "LK"], "bn": ["BD", "IN"],
        "ja": ["JP"], "hi": ["IN"], "te": ["IN"], "pa": ["IN", "PK"], "gu": ["IN"], "bho": ["IN"], "raj": ["IN"],
        "ur": ["PK", "IN"], "tr": ["TR", "CY"], "he": ["IL"], "yi": ["IL"], "pl": ["PL"], "da": ["DK"], "no": ["NO"],
        "fi": ["FI"], "is": ["IS"], "el": ["GR", "CY"], "hu": ["HU"], "cs": ["CZ"], "sk": ["SK"], "hr": ["HR"],
        "bs": ["BA"], "bg": ["BG"], "uk": ["UA"], "be": ["BY"], "ka": ["GE"], "hy": ["AM"], "ku": ["IQ", "TR"],
        "th": ["TH"], "vi": ["VN"], "id": ["ID"], "ms": ["MY"], "tl": ["PH"], "km": ["KH"], "mn": ["MN"],
        "lt": ["LT"], "lv": ["LV"], "et": ["EE"], "sq": ["AL", "XK"], "mk": ["MK"], "sl": ["SI"],
        "wo": ["SN"], "sw": ["KE", "TZ"], "am": ["ET"], "so": ["SO"], "af": ["ZA"], "ps": ["AF"],
        "ca": ["ES", "AD"], "eu": ["ES"], "br": ["FR"], "co": ["FR"], "oc": ["FR"], "ga": ["IE"],
        "scn": ["IT"], "qu": ["PE", "BO"], "myn": ["MX", "GT"], "haw": ["US"], "ht": ["HT"],
        "ce": ["RU"], "tpi": ["PG"], "bo": ["CN"], "ber": ["MA", "DZ"],
    ]
    /// Languages without a country flag of their own.
    private static let special: [String: String] = [
        "la": "🏛️", "egy": "🏺", "tlh": "🖖", "sgn": "🤟", "mul": "🌐",
        "cy": "🏴󠁧󠁢󠁷󠁬󠁳󠁿", "gd": "🏴󠁧󠁢󠁳󠁣󠁴󠁿",
    ]

    /// English country names as the listings and the game write them → region codes.
    private static let regionByName: [String: String] = {
        var out = ["USA": "US", "UK": "GB", "United States": "US", "United Kingdom": "GB", "Czech Republic": "CZ",
                   "South Korea": "KR", "North Korea": "KP", "Russia": "RU", "Hong Kong": "HK", "Taiwan": "TW",
                   "Palestine": "PS", "Ivory Coast": "CI", "Soviet Union": "RU", "West Germany": "DE", "Kosovo": "XK",
                   "China": "CN", "Turkey": "TR", "USSR": "RU", "Grande-bretagne": "GB"]
        let en = Locale(identifier: "en_US")
        for r in Locale.Region.isoRegions {
            if let name = en.localizedString(forRegionCode: r.identifier), out[name] == nil { out[name] = r.identifier }
        }
        return out
    }()

    /// Region codes of a film's countries ("France, Italy" → ["FR", "IT"]), unknown names left out.
    static func regions(ofCountries s: String?) -> [String] {
        var out: [String] = []
        for raw in (s ?? "").components(separatedBy: CharacterSet(charactersIn: ",/")) {
            let t = raw.trimmingCharacters(in: .whitespaces)
            let r = regionByName[t]
            if let r, !out.contains(r) { out.append(r) }
        }
        return out
    }

    /// "🇮🇹 Italy" in the app's language.
    static func country(_ region: String) -> String {
        let loc = Locale(identifier: D.isFrench ? "fr_FR" : "en_GB")
        return "\(flag(region: region)) \(loc.localizedString(forRegionCode: region) ?? region)"
    }

    static func flag(region: String) -> String {
        String(String.UnicodeScalarView(region.uppercased().unicodeScalars.compactMap { UnicodeScalar(127397 + $0.value) }))
    }

    /// The flag for a language, preferring a country the film comes from.
    static func flag(_ code: String, countries: [String] = []) -> String {
        if let s = special[code] { return s }
        guard let rs = regions[code], let first = rs.first else { return "🌐" }
        let film = countries.compactMap { regionByName[$0.trimmingCharacters(in: .whitespaces)] }
        return flag(region: film.first(where: rs.contains) ?? first)
    }

    /// The language's name in the app's language: "English", "anglais" → "Anglais".
    static func name(_ code: String) -> String {
        if code == "sh" { return D.isFrench ? "Serbo-croate" : "Serbo-Croatian" }
        if code == "tlh" { return "Klingon" }
        if code == "sgn" { return D.isFrench ? "Langue des signes" : "Sign language" }
        let n = Locale.current.localizedString(forLanguageCode: code) ?? code
        return n.prefix(1).uppercased() + n.dropFirst()
    }

    /// "🇺🇸 English · 🇪🇸 Spanish"
    static func text(_ codes: [String]?, countries: [String] = []) -> String? {
        guard let codes, !codes.isEmpty else { return nil }
        return codes.map { "\(flag($0, countries: countries)) \(name($0))" }.joined(separator: " · ")
    }
}
