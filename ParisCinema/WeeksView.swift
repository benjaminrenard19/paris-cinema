import SwiftUI

/// How the Films page orders a week (chosen at the first launch, changed with the ⇅ button).
enum WeekSort: String, CaseIterable, Identifiable {
    case standard = "Biggest releases first"
    case az = "Name A–Z"
    case za = "Name Z–A"
    case press = "Critics rating"
    case spect = "Audience rating"
    case avg = "Average of both ratings"
    case short = "Running time, shortest first"
    case long = "Running time, longest first"
    case community = "Sloth Cinema users' rating"
    var id: String { rawValue }

    /// The orders on offer: users' ratings only when they're shown.
    static var visibleCases: [WeekSort] { allCases.filter { $0 != .community || CommunityCache.visible } }
    var label: String { NSLocalizedString(rawValue, comment: "Sort order") }

    static var current: WeekSort { WeekSort(rawValue: UserDefaults.standard.string(forKey: "weekSort") ?? "") ?? .standard }

    /// Films without the value being sorted on go last.
    func apply(_ list: [Film]) -> [Film] {
        func highFirst(_ key: (Film) -> Double?) -> [Film] {
            list.sorted { a, b in
                switch (key(a), key(b)) {
                case let (x?, y?): return x > y
                case (.some, .none): return true
                default: return false
                }
            }
        }
        func lowFirst(_ key: (Film) -> Double?) -> [Film] {
            list.sorted { a, b in
                switch (key(a), key(b)) {
                case let (x?, y?): return x < y
                case (.some, .none): return true
                default: return false
                }
            }
        }
        switch self {
        case .standard: return list
        case .az: return list.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        case .za: return list.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedDescending }
        case .press: return highFirst { $0.press }
        case .spect: return highFirst { $0.spect }
        case .avg: return highFirst { $0.average }
        case .short: return lowFirst { $0.duration.map { Double($0) } }
        case .long: return highFirst { $0.duration.map { Double($0) } }
        case .community:
            guard CommunityCache.visible else { return list }
            return highFirst { CommunityCache.ratings[$0.id]?.average }
        }
    }
}

/// Which films the Films page shows (chosen at the first launch, changed with its button or in My profile).
enum FilmsShow: String, CaseIterable, Identifiable {
    case new, recent, classics, all
    var id: String { rawValue }

    static var current: FilmsShow { FilmsShow(rawValue: UserDefaults.standard.string(forKey: "filmsShow") ?? "") ?? .recent }

    var label: String {
        switch self {
        case .new: return String(localized: "New this week")
        case .recent: return String(localized: "New releases in cinemas")
        case .classics: return String(localized: "Classics & old blockbusters")
        case .all: return String(localized: "Everything")
        }
    }
    var short: String {
        switch self {
        case .new: return String(localized: "New this week")
        case .recent: return String(localized: "New releases")
        case .classics: return String(localized: "Classics")
        case .all: return String(localized: "Everything")
        }
    }
    var hint: String {
        switch self {
        case .new: return String(localized: "Out since Wednesday")
        case .recent: return String(localized: "Recent films still showing")
        case .classics: return String(localized: "Older films back on screen")
        case .all: return String(localized: "New and old, all showing this week")
        }
    }

    @MainActor
    func includes(_ f: Film, store: Store) -> Bool {
        switch self {
        case .new: return f.isFirstRelease && f.date >= store.currentWeek && f.date <= D.addDays(store.currentWeek, 6)
        case .recent: return f.isFirstRelease
        case .classics: return !f.isFirstRelease
        case .all: return true
        }
    }
}

/// Opens the films page on the stage, with the search bar tucked away just above it: a small pull down shows it.
/// SwiftUI has no way to ask for this (scrolling to the first row leaves the bar out), so the list is moved by the bar's height.
private struct SearchBarTuck: UIViewRepresentable {
    func makeUIView(context: Context) -> Probe { Probe() }
    func updateUIView(_ view: Probe, context: Context) {}

    final class Probe: UIView {
        /// Once per launch: coming back to the page or clearing a search leaves the list where it is.
        private static var done = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            isUserInteractionEnabled = false
            guard window != nil, !Self.done else { return }
            Task { @MainActor [weak self] in
                // The list and its search bar take a moment to be laid out
                for _ in 0..<40 {
                    guard let self, !Self.done else { return }
                    if self.tuck() { return }
                    try? await Task.sleep(for: .milliseconds(25))
                }
            }
        }

        private func tuck() -> Bool {
            var up: UIView? = superview
            while let v = up, !(v is UIScrollView) { up = v.superview }
            guard let list = up as? UIScrollView, let bar = searchBar, bar.window != nil, bar.bounds.height > 0 else { return false }
            let top = -list.adjustedContentInset.top
            // Already scrolled or searching: leave it alone
            if list.isTracking || list.contentOffset.y > top + 1 || bar.isFirstResponder { Self.done = true; return true }
            guard list.contentSize.height > list.bounds.height else { return false }
            Self.done = true
            list.setContentOffset(CGPoint(x: list.contentOffset.x, y: top + bar.bounds.height), animated: false)
            // Folding the bar also shrinks the list's top margin: settle on the new top, or the stage slides under the buttons
            Task { @MainActor [weak list] in
                for _ in 0..<20 {
                    try? await Task.sleep(for: .milliseconds(16))
                    guard let list, !list.isTracking else { return }
                    let folded = -list.adjustedContentInset.top
                    guard folded > top + 1 else { continue }
                    list.setContentOffset(CGPoint(x: list.contentOffset.x, y: folded), animated: false)
                    return
                }
            }
            return true
        }

        private var searchBar: UISearchBar? {
            var next: UIResponder? = self
            while let n = next {
                if let c = n as? UIViewController, let s = c.navigationItem.searchController { return s.searchBar }
                next = n.next
            }
            return nil
        }
    }
}

struct WeeksView: View {
    @Environment(Store.self) private var store
    @State private var week = ""
    @State private var cats: Set<Cat> = []
    @State private var genres: Set<String> = []
    @State private var path: [String] = []
    @State private var cinemasFor: Film?
    @AppStorage("filmsShow") private var showRaw = FilmsShow.recent.rawValue
    @Environment(\.openURL) private var openURL
    @State private var favOnly = false
    @State private var query = ""
    @State private var showData = false
    @State private var showStats = false
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var showInbox = false
    @AppStorage("weekSort") private var sortRaw = WeekSort.standard.rawValue
    @AppStorage("userName") private var userName = ""
    @AppStorage("filmsMode") private var modeRaw = "now"
    @AppStorage("hideSeen") private var hideSeen = true
    @State private var showSeenResults = false
    @State private var found = FilmsFound()
    /// How many films each part of the results shows ("Show more" adds a page).
    @State private var shown = WeeksView.page
    private static let page = 150
    /// The people found: the first ones, then all of them on demand.
    @State private var allPeople = false
    private static let fewPeople = 3
    @State private var slideshow: EditTarget?

    /// "now": every film with sessions this week; "week": releases of one week.
    private var nowMode: Bool { modeRaw != "week" }
    private var show: FilmsShow { FilmsShow(rawValue: showRaw) ?? .recent }
    private var source: [Film] {
        // A week's releases: films out for the first time (re-releases and classics are under Classics)
        if !nowMode { return store.films(in: week).filter { $0.isFirstRelease } }
        return store.nowShowing.filter { show.includes($0, store: store) }.sorted { a, b in
            let ra = a.category == .R ? 1 : 0, rb = b.category == .R ? 1 : 0
            if ra != rb { return ra < rb }
            if a.releaseSize.rank != b.releaseSize.rank { return a.releaseSize.rank < b.releaseSize.rank }
            return a.date > b.date
        }
    }
    private var nowEnd: String { max(D.addDays(store.currentWeek, 6), D.addDays(D.today, 6)) }

    /// Searches again when the words change, or when more films or credits have arrived.
    private struct SearchKey: Equatable { let query: String, films: Int, credits: String }

    @ViewBuilder
    private func past(_ list: [Film], title: String) -> some View {
        if !list.isEmpty {
            Section("\(title) · \(list.count)") {
                ForEach(list.prefix(shown)) { f in
                    NavigationLink(value: f.id) { FilmRow(film: f, showDate: true) }
                }
                moreButton(list.count)
            }
        }
    }

    @ViewBuilder
    private func moreButton(_ count: Int) -> some View {
        if count > shown {
            Button(String(localized: "Show more (\(count - shown) left)")) { shown += Self.page }
        }
    }

    /// The people the search finds, above their films: each opens their page.
    @ViewBuilder
    private var peopleFound: some View {
        // One more row isn't worth a button
        let short = !allPeople && found.people.count > Self.fewPeople + 1
        if !found.people.isEmpty {
            Section("People") {
                ForEach(short ? Array(found.people.prefix(Self.fewPeople)) : found.people) { p in
                    NavigationLink { PersonView(name: p.name, role: p.role, namesake: p.namesake) } label: { PersonFoundRow(person: p) }
                }
                if short {
                    Button("Show \(found.people.count - Self.fewPeople) more") { withAnimation { allPeople = true } }
                }
            }
        }
    }

    private var sort: WeekSort { WeekSort(rawValue: sortRaw) ?? .standard }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if query.isEmpty {
                    // The app opens here; the search bar is just above, a small pull down away.
                    Section {
                        StageHeader(name: userName, cinemaCount: store.seenThisYear.cinema, homeCount: store.seenThisYear.home, advent: true)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                            .background(SearchBarTuck())
                    }
                    Section {
                        Picker("Show", selection: $modeRaw) {
                            Text("Showing this week").tag("now")
                            Text("Releases by week").tag("week")
                        }
                        .pickerStyle(.segmented)
                        if nowMode { nowHeader } else {
                            weekHeader
                            if !store.releases(in: week).isEmpty {
                                Button { slideshow = EditTarget(id: week) } label: {
                                    Label("Swipe through this week's posters", systemImage: "play.rectangle.on.rectangle")
                                }
                            }
                        }
                    }
                    Section {
                        filterBar
                            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    }
                    Section {
                        if visible.isEmpty {
                            Text(source.isEmpty ? (nowMode ? "No session times loaded yet. Pull down to refresh." : "No films loaded for this week yet.") : "No films match these filters.")
                                .foregroundStyle(.secondary)
                        }
                        ForEach(visible) { f in
                            NavigationLink(value: f.id) { FilmRow(film: f, showDate: nowMode) }
                                .swipeActions(edge: .trailing) { favButton(f) }
                                .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                    Button { cinemasFor = f } label: { Label("Cinemas", systemImage: "mappin.and.ellipse") }
                                        .tint(Color.theme)
                                    if let u = f.trailerURL {
                                        Button { openURL(u) } label: { Label("Trailer", systemImage: "play.rectangle.fill") }
                                            .tint(.indigo)
                                    }
                                    Button { path.append(f.id) } label: { Label("Info", systemImage: "info.circle") }
                                        .tint(.gray)
                                }
                        }
                    } header: {
                        Text((visible.count == 1 ? String(localized: "1 film") : String(localized: "\(visible.count) films")) + (sort == .standard ? "" : " · " + sort.label))
                    } footer: {
                        if nowMode && hideSeen {
                            Text("Films you've seen are hidden. Change this in My profile.")
                        }
                    }
                } else {
                    let all = found.current
                    let hidden = hideSeen && !showSeenResults ? all.filter { store.seen[$0.id] != nil } : []
                    let results = hidden.isEmpty ? all : all.filter { store.seen[$0.id] == nil }
                    if found.query.isEmpty {
                        Section { Text("Searching…").foregroundStyle(.secondary) }
                    } else if all.isEmpty && found.older.isEmpty && found.home.isEmpty {
                        Section { Text("No film found").foregroundStyle(.secondary) }
                    }
                    peopleFound
                    if !all.isEmpty {
                        Section(String(localized: "This year in cinemas") + " · \(all.count)") {
                            ForEach(results.prefix(shown)) { f in
                                NavigationLink(value: f.id) { FilmRow(film: f, showDate: true) }
                            }
                            moreButton(results.count)
                            if !hidden.isEmpty {
                                Button(hidden.count == 1 ? String(localized: "Show 1 film you've seen") : String(localized: "Show \(hidden.count) films you've seen")) {
                                    showSeenResults = true
                                }
                            }
                        }
                    }
                    // Not in cinemas now, but there to find, rate and mark as seen: since 2015, then all the others.
                    past(found.older, title: String(localized: "All time · not in cinemas now"))
                    past(found.home, title: String(localized: "All other films"))
                }
            }
            .listStyle(.insetGrouped)
            .onChange(of: query) { _, q in
                shown = Self.page
                allPeople = false
                if q.isEmpty { showSeenResults = false }
            }
            .task(id: SearchKey(query: query, films: store.index.count, credits: store.credits.built)) {
                guard !query.isEmpty else { found = FilmsFound(); return }
                try? await Task.sleep(for: .milliseconds(150))  // still typing
                guard !Task.isCancelled else { return }
                let answer = await store.findEverywhere(query)
                if !Task.isCancelled { found = answer }
            }
            .refreshable { await store.refreshFromFeed(force: true) }
            .navigationTitle("Sloth Cinema")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: "Title, actor, director, producer")
            .navigationDestination(for: String.self) { id in FilmDetailView(id: id) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("Sort films", selection: $sortRaw) {
                            ForEach(WeekSort.visibleCases) { s in Text(s.label).tag(s.rawValue) }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down.circle")
                    }
                    .accessibilityLabel("Sort")
                }
                ToolbarItem(placement: .topBarLeading) { GuessButton() }
                ToolbarItem(placement: .principal) {
                    Button { showStats = true } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chart.bar.fill").font(.caption)
                            // On an iPhone there's no room for the words: with them, iOS left the whole button out
                            if sizeClass == .regular {
                                Text(String(localized: "Stats \(D.monthShort(D.today))"))
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                            }
                        }
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Color.theme.opacity(0.15), in: Capsule())
                        .foregroundStyle(Color.themeReadable)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "Stats \(D.monthShort(D.today))"))
                    .accessibilityHint("Your month at the cinema, as a story to share")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    FriendsButton()
                    InboxButton(count: store.inboxBadge) { showInbox = true }
                    Button { showData = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showData) { DataView().environment(store) }
            .sheet(item: $cinemasFor) { f in FilmCinemasSheet(film: f).environment(store) }
            .sheet(isPresented: $showInbox) { InboxView().environment(store) }
            .fullScreenCover(isPresented: $showStats) { StoryView(period: .thisMonth).environment(store) }
            .fullScreenCover(item: $slideshow) { t in ReleasesSlideshowView(week: t.id).environment(store) }
            .onAppear { if week.isEmpty || store.byWeek[week] == nil { week = store.defaultWeek } }
            .onChange(of: store.weeks) { _, _ in if store.byWeek[week] == nil { week = store.defaultWeek } }
        }
    }

    private var visible: [Film] {
        sort.apply(source.filter { f in
            (cats.isEmpty || cats.contains(f.category)) && (!favOnly || store.isFav(f.id))
                && (genres.isEmpty || !genres.isDisjoint(with: f.genres))
        })
    }

    /// Genres of the films on the page, most common first.
    private var genreChoices: [(String, Int)] {
        var count: [String: Int] = [:]
        for f in source { for g in f.genres { count[g, default: 0] += 1 } }
        return count.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    private var nowHeader: some View {
        VStack(spacing: 2) {
            Text("This week").font(.title2.weight(.bold))
            Text(String(localized: "Every film with sessions, today to \(D.fmt(nowEnd, "EEEE d MMMM"))"))
                .font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }

    private var position: Int? { store.weeks.firstIndex(of: week) }

    private var weekHeader: some View {
        HStack(spacing: 8) {
            Button { step(-1) } label: { Image(systemName: "chevron.left").font(.title3.weight(.semibold)) }
                .disabled((position ?? 0) <= 0)
                .accessibilityLabel("Previous week")
            Menu {
                if store.byWeek[store.currentWeek] != nil {
                    Button("This week") { week = store.currentWeek }
                }
                ForEach(months, id: \.0) { item in
                    Menu(item.0) {
                        ForEach(item.1, id: \.self) { w in
                            Button(String(localized: "\(D.fmt(w, "d MMM")) · \(store.films(in: w).filter { $0.isFirstRelease }.count) films")) { week = w }
                        }
                    }
                }
            } label: {
                VStack(spacing: 2) {
                    Text(week == store.currentWeek ? String(localized: "This week") : String(localized: "Week of \(D.fmt(week, "d MMMM yyyy"))"))
                        .font(.title2.weight(.bold))
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Text(D.weekRange(week)).font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            Button { step(1) } label: { Image(systemName: "chevron.right").font(.title3.weight(.semibold)) }
                .disabled(position == nil || position! >= store.weeks.count - 1)
                .accessibilityLabel("Next week")
        }
        .buttonStyle(.borderless)
        .padding(.vertical, 4)
    }

    private var months: [(String, [String])] {
        var out: [(String, [String])] = []
        for w in store.weeks {
            let m = D.fmt(w, "MMMM yyyy")
            if out.last?.0 == m { out[out.count - 1].1.append(w) } else { out.append((m, [w])) }
        }
        return out
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if nowMode {
                    Menu {
                        let now = store.nowShowing
                        Picker("Show", selection: $showRaw) {
                            ForEach(FilmsShow.allCases) { m in
                                Text("\(m.label) (\(now.filter { m.includes($0, store: store) }.count))\n\(m.hint)").tag(m.rawValue)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(show.short).font(.subheadline.weight(.semibold))
                            Image(systemName: "chevron.down").font(.caption2.weight(.bold))
                        }
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Color.theme, in: Capsule())
                        .foregroundStyle(.white)
                    }
                    .accessibilityLabel(String(localized: "Films to show: \(show.label)"))
                }
                let choices = genreChoices
                if choices.count > 1 {
                    Menu {
                        ForEach(choices, id: \.0) { item in
                            Button {
                                if genres.contains(item.0) { genres.remove(item.0) } else { genres.insert(item.0) }
                            } label: {
                                if genres.contains(item.0) {
                                    Label("\(Film.genreLabel(item.0)) \(item.1)", systemImage: "checkmark")
                                } else {
                                    Text("\(Film.genreLabel(item.0)) \(item.1)")
                                }
                            }
                        }
                        if !genres.isEmpty {
                            Divider()
                            Button("All genres") { genres = [] }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "theatermasks").font(.caption)
                            Text(genres.isEmpty ? String(localized: "Genres") : genres.map { Film.genreLabel($0) }.sorted().joined(separator: ", "))
                                .font(.subheadline.weight(.medium)).lineLimit(1)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(genres.isEmpty ? Color.secondary.opacity(0.12) : Color.primary, in: Capsule())
                        .foregroundStyle(genres.isEmpty ? Color.primary : Color(.systemBackground))
                    }
                }
                chip("OTW", symbol: "popcorn.fill", on: favOnly, color: .otw) { favOnly.toggle() }
                ForEach(Cat.allCases) { c in
                    let n = source.filter { $0.category == c }.count
                    if n > 0 {
                        chip("\(c.short) \(n)", symbol: nil, on: cats.contains(c), color: c.color) {
                            if cats.contains(c) { cats.remove(c) } else { cats.insert(c) }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func chip(_ text: String, symbol: String?, on: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let symbol { Image(systemName: symbol).font(.caption) }
                Text(text).font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(on ? color : color.opacity(0.12), in: Capsule())
            .foregroundStyle(on ? (color == .otw ? Color(.systemBackground) : Color.white) : Color.ink(color))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func favButton(_ f: Film) -> some View {
        Button { store.toggleFav(f) } label: {
            Label(store.isFav(f.id) ? "Remove from OTW" : "Add to OTW", systemImage: store.isFav(f.id) ? "xmark.circle" : "popcorn")
        }
        .tint(Color(hex: 0x8A6100))
    }

    private func step(_ d: Int) {
        guard let i = position else { week = store.defaultWeek; return }
        let j = i + d
        if store.weeks.indices.contains(j) { week = store.weeks[j] }
    }
}
