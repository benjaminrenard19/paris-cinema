import SwiftUI

// MARK: - At the cinema or at home
// Films you watched or want to watch out of cinemas (Netflix, Prime Video, a DVD…), kept apart from cinema
// films or merged with them (Settings › Films and ratings). When apart, a 📺 button at the top left of
// My films, OTW and the Hall of Fame goes from all films to cinema only to home only.

enum WatchPlace: String, CaseIterable, Identifiable {
    case all, cinema, home
    var id: String { rawValue }

    var next: WatchPlace {
        switch self {
        case .all: return .cinema
        case .cinema: return .home
        case .home: return .all
        }
    }

    var symbol: String {
        switch self {
        case .all: return "tv"
        case .cinema: return "film"
        case .home: return "sofa.fill"
        }
    }

    var short: String {
        switch self {
        case .all: return String(localized: "All")
        case .cinema: return String(localized: "Cinema")
        case .home: return String(localized: "Home")
        }
    }

    var spoken: String {
        switch self {
        case .all: return String(localized: "All films")
        case .cinema: return String(localized: "Only films seen at the cinema")
        case .home: return String(localized: "Only films seen out of cinemas")
        }
    }

    func includes(atHome: Bool) -> Bool {
        switch self {
        case .all: return true
        case .cinema: return !atHome
        case .home: return atHome
        }
    }
}

enum PlaceLists {
    /// true: cinema and home films kept apart, with the 📺 button; false: always merged.
    static let key = "placeListsApart"
}

/// The film count on the stage: cinema films, with home films on a sign of their own, or one grand total.
enum StageCount {
    /// true: a second sign for the films watched at home.
    static let homeKey = "stageCountHome"
    /// true: a single number, cinema and home together.
    static let totalKey = "stageCountTotal"
    /// The home sign's colour (0: a shade of the app's). December and the awards have their own.
    static let homeHexKey = "stageHomeHex"
    /// The update note that asks whether you want the home sign (whats-new.json).
    static let noteID = "2026-12-home-sign"

    static func homeTint(_ hex: Int) -> Color {
        hex == 0 ? FilmMarquee.shade(Theme.shared.color) : FilmMarquee.lit(Color(hex: UInt32(truncatingIfNeeded: hex)))
    }
    static var grandTotal: Bool { UserDefaults.standard.bool(forKey: totalKey) }
}

/// Settings: what the film count on the stage includes.
struct StageCountSettings: View {
    @AppStorage("stageCount") private var show = true
    @AppStorage(StageCount.homeKey) private var home = true
    @AppStorage(StageCount.totalKey) private var total = false

    var body: some View {
        Section {
            Toggle("My film count on the stage", isOn: $show.animation())
            if show {
                Toggle("Add home films to the total", isOn: $total.animation())
                if !total {
                    Toggle("Separate count for home films", isOn: $home.animation())
                    if home { HomeSignColour() }
                }
            }
        } header: {
            Text("Film count")
        } footer: {
            if show {
                Text(total ? String(localized: "One number for all your films of the year, at the cinema and at home.")
                     : home ? String(localized: "The main number only counts films seen at the cinema this year. Films watched at home have their own, smaller count.")
                     : String(localized: "Only films seen at the cinema this year are counted."))
            }
        }
    }
}

/// The home sign's colour: a shade of the app's, one of the ready-made colours, or any other.
struct HomeSignColour: View {
    @AppStorage(StageCount.homeHexKey) private var hex = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Colour of the home sign")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 40), spacing: 8)], spacing: 8) {
                dot(0, String(localized: "A shade of my colour"))
                ForEach(Theme.presets.indices, id: \.self) { i in dot(Int(Theme.presets[i].hex), NSLocalizedString(Theme.presets[i].name, comment: "")) }
                ColorPicker("Another colour", selection: Binding(get: { StageCount.homeTint(hex) }, set: { hex = Int(Theme.hex(of: $0) ?? 0) }),
                            supportsOpacity: false)
                    .labelsHidden().frame(width: 40, height: 40)
            }
            Text(hex == 0 ? String(localized: "A shade of your app colour. December, the César and the Oscars keep their own colours.")
                 : String(localized: "Your second colour. December, the César and the Oscars keep their own colours."))
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    private func dot(_ value: Int, _ name: String) -> some View {
        Button { hex = value } label: {
            Circle().fill(StageCount.homeTint(value)).frame(width: 32, height: 32)
                .overlay { if value == 0 { Image(systemName: "circle.lefthalf.filled").font(.system(size: 14)).foregroundStyle(.white).shadow(radius: 1) } }
                .padding(4)
                .overlay(Circle().strokeBorder(hex == value ? Color.primary : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(hex == value ? .isSelected : [])
    }
}

/// "Do you want a sign for your home films?", asked on the first launch and in the update's note.
struct HomeSignQuestion: View {
    @AppStorage("stageCount") private var show = true
    @AppStorage(StageCount.homeKey) private var home = true
    @AppStorage(StageCount.totalKey) private var total = false
    @AppStorage(StageCount.homeHexKey) private var hex = 0

    private var wanted: Bool { show && home && !total }

    var body: some View {
        VStack(spacing: 16) {
            FilmMarquee(count: 37, home: wanted ? 11 : 0, tint: FilmMarquee.lit(Theme.shared.color), homeTint: StageCount.homeTint(hex))
                .frame(width: 90, height: 100, alignment: .bottom)
                .scaleEffect(1.4).frame(width: 150, height: 145)
                .frame(maxWidth: .infinity)
                .background(Color(hex: 0x1B1220), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            Text("Do you want a sign for the films you watch at home?").font(.headline).multilineTextAlignment(.center)
            HStack(spacing: 10) {
                answer(String(localized: "Yes, show it"), wanted) { show = true; home = true; total = false }
                answer(String(localized: "No, cinema only"), !home && !total) { home = false; total = false }
            }
            if wanted { HomeSignColour() }
            Text("You can change it any time in Settings › Colours and stage › Film count.").font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
    }

    private func answer(_ label: String, _ on: Bool, _ act: @escaping () -> Void) -> some View {
        Button { withAnimation { act() } } label: {
            Text(label).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity).padding(.vertical, 11).padding(.horizontal, 8)
                .background(on ? AnyShapeStyle(Color.theme) : AnyShapeStyle(Color.secondary.opacity(0.15)), in: Capsule())
                .foregroundStyle(on ? .white : .primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// The 📺 button: each tap goes to the next of all, cinema only and home only.
struct PlaceButton: View {
    @Binding var raw: String

    var body: some View {
        let place = WatchPlace(rawValue: raw) ?? .all
        Button {
            withAnimation { raw = place.next.rawValue }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "tv")
                // Cinema and Home: their icon only; All keeps its word
                if place == .all {
                    Text(place.short).font(.subheadline.weight(.semibold))
                } else {
                    Image(systemName: place.symbol).font(.subheadline.weight(.semibold))
                }
            }
        }
        .accessibilityLabel(place.spoken)
        .accessibilityHint(String(localized: "Shows the next choice: all films, cinema only, home only"))
    }
}

// MARK: - OTW at home

/// A film you'd like to watch out of cinemas. `id` is a film id, or "custom_…" for a title the app doesn't know.
struct HomeWish: Codable, Hashable, Identifiable {
    var id: String
    var t: String          // title
    var p: String?         // poster
    var y: String?         // year
    var a: String          // day added
    var re: Bool? = nil    // already seen when added: to watch again
}

extension Store {
    /// Where you watched a film: what you said, else where you saw it from, else this year's films (and the
    /// classics showing in Paris) at the cinema, older films and films added by hand at home.
    func atHome(_ id: String) -> Bool {
        guard let s = seen[id] else { return isHomeWish(id) }
        if let hm = s.hm { return hm }
        if let cn = s.cn, !cn.isEmpty { return false }
        if id.hasPrefix("custom_") { return true }
        if currentIds.isEmpty { return false }   // the films aren't loaded yet
        return !currentIds.contains(id)
    }

    func setAtHome(_ id: String, _ home: Bool) {
        guard var s = seen[id] else { return }
        s.hm = home
        if home { s.cn = nil; s.tm = nil }
        seen[id] = s
        saveUser()
    }

    /// Showing in a Paris cinema now (or coming soon): no need to look for it on a platform.
    func inCinemasNow(_ f: Film) -> Bool {
        if isOld(f.id) { return false }
        if f.date > D.today { return true }
        return !cinemaListing(f.id).isEmpty
    }

    func isHomeWish(_ id: String) -> Bool { homeWishes.contains { $0.id == id } }

    /// Ticked: seen, or for a film you'd already seen when you added it, watched again since.
    func watchedSince(_ w: HomeWish) -> Bool {
        guard seen[w.id] != nil else { return false }
        guard w.re == true else { return true }
        return (seen[w.id]?.ag ?? []).contains { $0.d >= w.a }
    }

    /// Unticks a film added to watch again: takes back the viewing since it was added.
    func untickRewatch(_ w: HomeWish) {
        guard let v = (seen[w.id]?.ag ?? []).last(where: { $0.d >= w.a }) else { return }
        removeViewing(w.id, v)
    }

    func toggleHomeWish(_ f: Film) {
        if isHomeWish(f.id) {
            homeWishes.removeAll { $0.id == f.id }
        } else {
            homeWishes.insert(HomeWish(id: f.id, t: f.title, p: f.poster, y: f.year, a: D.today, re: seen[f.id] != nil ? true : nil), at: 0)
        }
        saveUser()
    }

    /// A title the app doesn't know, with a poster from Apple's catalogue when there's one.
    func addHomeWish(title: String, poster: String?, year: String?) {
        let t = title.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        let id = "custom_" + slug(t) + (year.map { "_" + $0 } ?? "")
        guard !isHomeWish(id) else { return }
        homeWishes.insert(HomeWish(id: id, t: t, p: poster, y: year, a: D.today), at: 0)
        saveUser()
    }

    func removeHomeWish(_ id: String) {
        homeWishes.removeAll { $0.id == id }
        saveUser()
    }

    /// Ticked: watched at home today (or kept as it was if you'd already marked it).
    func tickHomeWish(_ w: HomeWish) {
        // Already seen before you put it on the list: one more viewing, at home, today
        if seen[w.id] != nil {
            guard w.re == true else { return }
            addViewing(w.id, Viewing(d: D.today, hm: true))
            return
        }
        if let f = index[w.id] {
            setSeen(f, rating: 0, on: D.today)
            seen[w.id]?.hm = true
            seen[w.id]?.cn = nil
            seen[w.id]?.tm = nil
            saveUser()
        } else {
            seen[w.id] = SeenEntry(d: D.today, r: 0, t: w.t, fd: w.y.map { "\($0)-01-01" }, c: Cat.O.rawValue, dir: nil, o: nil, orig: nil,
                                   p: w.p, hm: true)
            saveUser()
            checkMilestones()
        }
    }

    /// Your rating in half stars, for any watched film (one the app knows or one added by hand).
    func setRating(_ id: String, _ value: Double) {
        guard var s = seen[id] else { return }
        let v = max(0, min(5, value))
        s.r = Int(v)
        s.h = v - Double(Int(v)) >= 0.5 ? true : nil
        s.cr = nil
        seen[id] = s
        saveUser()
    }
}

/// OTW at home, as list sections: still to watch, then watched (ticked).
struct HomeWatchlistSections: View {
    @Environment(Store.self) private var store
    @Binding var adding: Bool
    @State private var rating: EditTarget?
    @State private var unticking: HomeWish?

    var body: some View {
        // Done once watched since you added it (a film seen before can be on the list to watch again)
        let todo = store.homeWishes.filter { !store.watchedSince($0) }
        let done = store.homeWishes.filter { store.watchedSince($0) }
            .sorted { (store.lastViewed($0.id) ?? "") > (store.lastViewed($1.id) ?? "") }
        Section {
            if todo.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Nothing to watch at home yet", systemImage: "sofa").font(.headline)
                    Text("Films that aren't in cinemas any more: add them with + or from a film's page, then tick them once watched.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            ForEach(todo) { w in row(w) }
            Button { adding = true } label: { Label("Add a film to watch at home", systemImage: "plus.circle") }
            NavigationLink(value: HomeCatalogueView.route) {
                Label("Browse films since 1930, by platform", systemImage: "play.tv")
            }
        } header: {
            Label(String(localized: "To watch at home (\(todo.count))"), systemImage: "sofa")
        } footer: {
            Text("Tick a film once you've watched it: it joins My films and the Hall of Fame, as watched at home.")
        }
        .sheet(item: $rating) { t in RateWatchedSheet(id: t.id).environment(store).presentationDetents([.medium]) }
            .confirmationDialog("Remove it from watched?", isPresented: Binding(get: { unticking != nil }, set: { if !$0 { unticking = nil } }),
                                titleVisibility: .visible, presenting: unticking) { w in
                Button("Remove from watched", role: .destructive) { store.removeSeen(w.id) }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text("Your rating and notes for it go too.")
            }
        if !done.isEmpty {
            Section(String(localized: "Watched at home (\(done.count))")) {
                ForEach(done) { w in row(w) }
            }
        }
    }

    @ViewBuilder
    private func row(_ w: HomeWish) -> some View {
        let ticked = store.watchedSince(w)
        let s = ticked ? store.seen[w.id] : nil
        let f = store.index[w.id]
        HStack(spacing: 12) {
            Button {
                if ticked {
                    if w.re == true { store.untickRewatch(w) }
                    else if let s, s.r > 0 || s.h == true || !(s.w ?? []).isEmpty { unticking = w } else { store.removeSeen(w.id) }
                } else {
                    store.tickHomeWish(w)
                    if w.re != true { rating = EditTarget(id: w.id) }
                }
            } label: {
                Image(systemName: ticked ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(ticked ? Color.green : Color.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(ticked ? String(localized: "Watched. Tap to untick") : String(localized: "Tick as watched"))

            Group {
                if f != nil {
                    NavigationLink(value: w.id) { label(w, f, s) }
                } else {
                    Button { if s != nil { rating = EditTarget(id: w.id) } } label: { label(w, f, s) }
                        .foregroundStyle(.primary)
                }
            }
        }
        .swipeActions {
            Button(role: .destructive) { store.removeHomeWish(w.id) } label: { Label("Remove", systemImage: "xmark.circle") }
        }
    }

    private func label(_ w: HomeWish, _ f: Film?, _ s: SeenEntry?) -> some View {
        HStack(spacing: 12) {
            PosterTile(title: f?.title ?? w.t, cat: f?.category ?? .O, width: 40, url: f?.poster ?? w.p, year: f?.year ?? w.y, orig: f?.orig)
            VStack(alignment: .leading, spacing: 3) {
                Text(f?.title ?? w.t).font(.headline).lineLimit(2)
                    .strikethrough(s != nil, color: .secondary)
                if let y = f?.year ?? w.y { Text(y).font(.caption).foregroundStyle(.secondary) }
                if let s {
                    HStack(spacing: 6) {
                        if w.re == true { Image(systemName: "arrow.counterclockwise").font(.caption2).foregroundStyle(.secondary) }
                        Text(D.fmt(store.lastViewed(w.id) ?? s.d, "d MMM yyyy")).font(.caption).foregroundStyle(.secondary)
                        if s.value > 0 { RatingStars(value: s.value, size: 9) } else { Text("Rate it").font(.caption.weight(.semibold)).foregroundStyle(Color.themeInk) }
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }
}

/// "How was it?" just after ticking a film watched at home.
struct RateWatchedSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let id: String

    var body: some View {
        let s = store.seen[id]
        let f = store.index[id]
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        PosterTile(title: f?.title ?? s?.t ?? "", cat: f?.category ?? .O, width: 56, url: f?.poster ?? s?.p, year: f?.year, orig: f?.orig)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(f?.title ?? s?.t ?? "").font(.headline)
                            Label("Watched at home", systemImage: "sofa.fill").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Section("How was it?") {
                    HStack {
                        Spacer()
                        HalfStarPicker(value: Binding(get: { store.seen[id]?.value ?? 0 }, set: { store.setRating(id, $0) }), size: 34)
                        Spacer()
                    }
                    .padding(.vertical, 6)
                    if s != nil {
                        DatePicker("Watched on", selection: Binding(get: { D.date(store.seen[id]?.d ?? D.today) ?? Date() },
                                                                    set: { store.setSeenDate(id, D.str($0)) }),
                                   in: ...Date(), displayedComponents: .date)
                            .environment(\.timeZone, D.paris)
                    }
                }
            }
            .navigationTitle("Watched")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

/// Search the app's films (this year's and older ones) or add any title.
struct AddHomeWishView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var adding = false

    var body: some View {
        NavigationStack {
            List {
                let q = query.trimmingCharacters(in: .whitespaces)
                if q.count >= 2 {
                    let hits = Array(store.searchOnce(store.search(q), store.searchHistory(q), store.searchHome(q)).joined().prefix(60))
                    Section {
                        ForEach(hits) { f in
                            Button { store.toggleHomeWish(f) } label: {
                                HStack(spacing: 12) {
                                    PosterTile(title: f.title, cat: f.category, width: 36, url: f.poster, year: f.year, orig: f.orig)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(f.title).font(.headline).foregroundStyle(Color.primary)
                                        Text([f.year, f.dir].compactMap { $0 }.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary)
                                        if store.seen[f.id] != nil { Text("Already watched").font(.caption2).foregroundStyle(.green) }
                                    }
                                    Spacer()
                                    Image(systemName: store.isHomeWish(f.id) ? "checkmark.circle.fill" : "plus.circle")
                                        .font(.title3)
                                        .foregroundStyle(store.isHomeWish(f.id) ? Color.green : Color.themeInk)
                                }
                            }
                        }
                        Button {
                            Task {
                                adding = true
                                let hit = await Artwork.shared.search(q).first
                                store.addHomeWish(title: q, poster: hit?.poster, year: hit?.year.nilIfEmpty)
                                adding = false
                                dismiss()
                            }
                        } label: {
                            Label(adding ? String(localized: "Adding…") : String(localized: "Add “\(q)” as it's written"), systemImage: "text.badge.plus")
                        }
                        .disabled(adding)
                    } footer: {
                        Text("Films released in France since 2015, and every film since 1930 on a French platform, are in the list. Any other title can be added as it's written.")
                    }
                } else {
                    Text("Type a title: a film you'd like to watch on a platform, on TV or on DVD.")
                        .foregroundStyle(.secondary)
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Film title"))
            .navigationTitle("Watch at home")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

// MARK: - Where to watch (French platforms, from JustWatch)

struct StreamOffer: Codable, Hashable, Identifiable {
    let name: String
    let type: String       // sub, free, rent, buy
    let url: String?
    let icon: String?
    var id: String { name + type }

    var kind: String {
        switch type {
        case "sub": return String(localized: "Subscription")
        case "free": return String(localized: "Free")
        case "rent": return String(localized: "Rent")
        default: return String(localized: "Buy")
        }
    }
}

@MainActor
@Observable
final class WatchProviders {
    static let shared = WatchProviders()

    struct Entry: Codable {
        var offers: [StreamOffer]
        var page: String?
        var at: Date
    }

    private(set) var entries: [String: Entry] = [:]
    private(set) var loading: Set<String> = []
    private(set) var failed: Set<String> = []
    private let key = "watchProviders"

    private init() {
        if let d = UserDefaults.standard.data(forKey: key), let e = try? JSONDecoder().decode([String: Entry].self, from: d) {
            entries = e.filter { Date().timeIntervalSince($0.value.at) < 3 * 86_400 }
        }
    }

    func load(_ f: Film) async {
        if let e = entries[f.id], Date().timeIntervalSince(e.at) < 3 * 86_400 { return }
        guard !loading.contains(f.id) else { return }
        loading.insert(f.id)
        failed.remove(f.id)
        defer { loading.remove(f.id) }
        var queries = [f.title]
        if let o = f.orig, !o.isEmpty, o.folded != f.title.folded { queries.append(o) }
        var reached = false
        for q in queries {
            guard let result = await search(q, for: f) else { continue }
            reached = true
            if let found = result {
                save(f.id, Entry(offers: found.0, page: found.1, at: Date()))
                return
            }
        }
        if reached { save(f.id, Entry(offers: [], page: nil, at: Date())) } else { failed.insert(f.id) }
    }

    private func save(_ id: String, _ e: Entry) {
        entries[id] = e
        if let d = try? JSONEncoder().encode(entries) { UserDefaults.standard.set(d, forKey: key) }
    }

    private static let query = """
    query S($q:String!){ popularTitles(country: FR, first: 6, filter:{searchQuery:$q, objectTypes:[MOVIE]}) {
     edges { node { content(country: FR, language: "fr") { title originalTitle originalReleaseYear fullPath }
     offers(country: FR, platform: WEB) { monetizationType package { clearName icon } standardWebURL } } } } }
    """
    private static let kinds = ["FLATRATE": "sub", "FREE": "free", "ADS": "free", "RENT": "rent", "BUY": "buy"]

    /// nil: JustWatch couldn't be reached. .some(nil): no matching film. Otherwise the offers and the JustWatch page.
    private func search(_ q: String, for f: Film) async -> (([StreamOffer], String?))?? {
        var req = URLRequest(url: URL(string: "https://apis.justwatch.com/graphql")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.timeoutInterval = 15
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["query": Self.query, "variables": ["q": q]])
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let edges = (((json["data"] as? [String: Any])?["popularTitles"] as? [String: Any])?["edges"] as? [[String: Any]]) ?? []
        let names = Set(([f.title, f.orig ?? ""] + (f.aka ?? [])).map(Self.key).filter { !$0.isEmpty })
        let year = Int(f.year) ?? 0
        func matches(_ c: [String: Any]) -> Bool {
            let titles = [c["title"] as? String, c["originalTitle"] as? String].compactMap { $0 }.map(Self.key)
            guard titles.contains(where: names.contains) else { return false }
            guard let y = c["originalReleaseYear"] as? Int, year > 0 else { return true }
            return f.isRepertory || abs(y - year) <= 2
        }
        guard let node = edges.compactMap({ $0["node"] as? [String: Any] })
            .first(where: { matches(($0["content"] as? [String: Any]) ?? [:]) }) else { return .some(nil) }
        var offers: [StreamOffer] = []
        var seen = Set<String>()
        for o in (node["offers"] as? [[String: Any]]) ?? [] {
            guard let kind = Self.kinds[o["monetizationType"] as? String ?? ""],
                  let pkg = o["package"] as? [String: Any],
                  let name = (pkg["clearName"] as? String)?.trimmingCharacters(in: .whitespaces), !name.isEmpty,
                  !seen.contains(name + kind) else { continue }
            seen.insert(name + kind)
            let icon = (pkg["icon"] as? String).map {
                "https://images.justwatch.com" + $0.replacingOccurrences(of: "{profile}", with: "s100").replacingOccurrences(of: "{format}", with: "png")
            }
            offers.append(StreamOffer(name: name, type: kind, url: o["standardWebURL"] as? String, icon: icon))
        }
        let order = ["free": 0, "sub": 1, "rent": 2, "buy": 3]
        offers.sort { (order[$0.type] ?? 9, $0.name.lowercased()) < (order[$1.type] ?? 9, $1.name.lowercased()) }
        let page = ((node["content"] as? [String: Any])?["fullPath"] as? String).map { "https://www.justwatch.com" + $0 }
        return .some((offers, page))
    }

    private static func key(_ s: String) -> String {
        s.folded.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }.map(String.init).joined()
    }
}

/// On a film's page, between the ratings and your film: the French platforms that have it.
struct WhereToWatchSection: View {
    @Environment(Store.self) private var store
    let film: Film
    private var providers: WatchProviders { WatchProviders.shared }

    var body: some View {
        let entry = providers.entries[film.id]
        Section {
            if let entry {
                if entry.offers.isEmpty, entry.page == nil, let h = store.homeById[film.id], !h.platforms.isEmpty || h.rb == 1 {
                    // JustWatch's search didn't find it under this title: this week's list knows where it is
                    weekly
                } else if entry.offers.isEmpty {
                    Label("Not on a French platform right now.", systemImage: "tv.slash")
                        .font(.subheadline).foregroundStyle(.secondary)
                } else {
                    ForEach(["free", "sub", "rent", "buy"], id: \.self) { type in
                        let list = entry.offers.filter { $0.type == type }
                        if let first = list.first {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(first.kind).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(list) { o in chip(o) }
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
                if let page = entry.page.flatMap(URL.init(string:)) {
                    Link(destination: page) { Label("All the offers on JustWatch", systemImage: "arrow.up.right.square") }
                        .font(.subheadline)
                }
            } else if providers.failed.contains(film.id) {
                // No answer from JustWatch now: the platforms from this week's list, when the film is in it
                weekly
                Button { Task { await providers.load(film) } } label: {
                    Label("Couldn't reach JustWatch. Try again", systemImage: "arrow.clockwise")
                }
            } else {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Looking on French platforms…").font(.subheadline).foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Where to watch")
        } footer: {
            Text("Streaming, rental and purchase in France, from JustWatch.")
        }
        .task(id: film.id) { await providers.load(film) }
    }

    /// Where this week's list (data/home-films.json) has the film.
    @ViewBuilder private var weekly: some View {
        if let h = store.homeById[film.id], !h.platforms.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Subscription or free, this week").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(h.platforms, id: \.self) { code in
                            let p = store.homePackages[code]
                            chip(StreamOffer(name: p?.name ?? code, type: (h.w ?? []).contains(code) ? "sub" : "free",
                                             url: h.page?.absoluteString, icon: p?.iconURL?.absoluteString))
                        }
                    }
                }
            }
            .padding(.vertical, 2)
        } else if let h = store.homeById[film.id], h.rb == 1 {
            Label("To rent or buy", systemImage: "tv").font(.subheadline).foregroundStyle(.secondary)
            if let u = h.page { Link(destination: u) { Label("Where to rent or buy it, on TMDB", systemImage: "arrow.up.right.square") }.font(.subheadline) }
        }
    }

    private func chip(_ o: StreamOffer) -> some View {
        let content = HStack(spacing: 7) {
            AsyncImage(url: o.icon.flatMap(URL.init(string:))) { img in
                img.resizable().scaledToFit()
            } placeholder: {
                Image(systemName: "play.tv").foregroundStyle(.secondary)
            }
            .frame(width: 30, height: 30)
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            Text(o.name).font(.subheadline.weight(.medium)).foregroundStyle(Color.primary).lineLimit(1)
        }
        .padding(.leading, 4).padding(.trailing, 10).padding(.vertical, 4)
        .background(Color.secondary.opacity(0.12), in: Capsule())
        return Group {
            if let u = o.url.flatMap(URL.init(string:)) {
                Link(destination: u) { content }.buttonStyle(.borderless)
            } else {
                content
            }
        }
        .accessibilityLabel("\(o.name), \(o.kind)")
    }
}
