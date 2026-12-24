import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - My list (favourites and watch plans)

struct MyListView: View {
    @Environment(Store.self) private var store
    @State private var expanded: Set<Int> = [Calendar.current.component(.year, from: Date())]
    @State private var showAll: Set<Int> = []
    @State private var path: [String] = []
    /// One To Watch as a slideshow (like the week's releases) or as a list.
    @AppStorage("otwSlides") private var slides = true
    /// Cinema and home lists: kept apart with the 📺 button, or merged (Settings).
    @AppStorage(PlaceLists.key) private var apart = true
    @AppStorage("otwPlace") private var placeRaw = WatchPlace.all.rawValue
    @State private var addingHome = false
    private static let preview = 6

    private var place: WatchPlace { apart ? WatchPlace(rawValue: placeRaw) ?? .all : .all }

    /// OTW at home films the app knows, not watched yet (for the slideshow).
    private var homeFilms: [Film] {
        store.homeWishes.filter { store.seen[$0.id] == nil && !store.isFav($0.id) }.compactMap { store.index[$0.id] }
    }

    /// Films still to see: planned ones first by date, then the others by release date.
    private var toWatch: [Film] {
        let list = store.favs.compactMap { store.index[$0] }.filter { store.seen[$0.id] == nil }
        return list.sorted { a, b in
            let pa = store.plans[a.id], pb = store.plans[b.id]
            if (pa != nil) != (pb != nil) { return pa != nil }
            if let pa, let pb { return (pa.d + pa.t) < (pb.d + pb.t) }
            return a.date > b.date
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if place == .home {
                    List { HomeWatchlistSections(adding: $addingHome) }
                } else if slides {
                    let films = place == .all ? toWatch + homeFilms : toWatch
                    ZStack {
                        Color.black.ignoresSafeArea()
                        if films.isEmpty {
                            ContentUnavailableView("Nothing left to watch", systemImage: "popcorn",
                                                   description: Text("Tap the popcorn on a film to add it to One To Watch."))
                                .foregroundStyle(.white)
                        } else {
                            FilmSlides(films: films, paused: !path.isEmpty) { path.append($0) }
                        }
                    }
                    .toolbarBackground(.black, for: .navigationBar)
                    .toolbarColorScheme(.dark, for: .navigationBar)
                } else {
                    listBody
                }
            }
            .navigationTitle(place == .home ? "🛋️ " + String(localized: "OTW at home") : "🍿 One To Watch")
            .navigationBarTitleDisplayMode(slides && place != .home ? .inline : .large)
            .navigationDestination(for: String.self) { id in
                if id == HomeCatalogueView.route { HomeCatalogueView() } else { FilmDetailView(id: id) }
            }
            .sheet(isPresented: $addingHome) { AddHomeWishView().environment(store) }
            .toolbar {
                if apart {
                    ToolbarItem(placement: .topBarLeading) { PlaceButton(raw: $placeRaw) }
                }
                if place == .home {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { addingHome = true } label: { Image(systemName: "plus") }
                            .accessibilityLabel("Add a film to watch at home")
                    }
                } else {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { withAnimation { slides.toggle() } } label: {
                            Image(systemName: slides ? "list.bullet" : "play.rectangle.on.rectangle")
                        }
                        .accessibilityLabel(slides ? String(localized: "Show as a list") : String(localized: "Show as a slideshow"))
                    }
                }
            }
        }
    }

    private var listBody: some View {
            List {
                let groups = yearGroups
                if groups.isEmpty {
                    ContentUnavailableView("Nothing left to watch", systemImage: "popcorn",
                                           description: Text("Tap the popcorn on a film. Films you haven't seen get a provisional day to watch them, which you can send to your calendar."))
                }
                ForEach(groups, id: \.year) { g in
                    let c = store.yearCounts(g.year)
                    let open = expanded.contains(g.year)
                    let limit = showAll.contains(g.year) ? Int.max : Self.preview
                    let planned = Array(g.planned.prefix(open ? limit : 0))
                    let unplanned = Array(g.unplanned.prefix(open ? max(0, limit - planned.count) : 0))
                    let watched = Array(g.watched.prefix(open ? max(0, limit - planned.count - unplanned.count) : 0))
                    let total = g.planned.count + g.unplanned.count + g.watched.count
                    Section {
                        ForEach(planned, id: \.0.id) { item in
                            NavigationLink(value: item.0.id) {
                                VStack(alignment: .leading, spacing: 4) {
                                    FilmRow(film: item.0, showDate: true)
                                    Label("\(D.fmt(item.1.d, "EEE d MMM")) · \(item.1.t) · \(item.1.cn)", systemImage: "calendar")
                                        .font(.footnote.weight(.medium))
                                        .foregroundStyle(item.1.d < D.today ? Color.red : Color.themeInk)
                                }
                            }
                            .swipeActions { unfav(item.0) }
                        }
                        ForEach(unplanned) { f in
                            NavigationLink(value: f.id) { FilmRow(film: f, showDate: true) }
                                .swipeActions { unfav(f) }
                        }
                        ForEach(watched) { f in
                            NavigationLink(value: f.id) { FilmRow(film: f, showDate: true) }
                                .swipeActions { unfav(f) }
                        }
                        if open && total > Self.preview {
                            Button(showAll.contains(g.year) ? String(localized: "Show fewer") : String(localized: "Show all \(total) films")) {
                                withAnimation {
                                    if showAll.contains(g.year) { showAll.remove(g.year) } else { showAll.insert(g.year) }
                                }
                            }
                            .font(.subheadline.weight(.semibold))
                        }
                    } header: {
                        Button {
                            withAnimation {
                                if open { expanded.remove(g.year) } else { expanded.insert(g.year) }
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "chevron.right")
                                    .font(.subheadline.weight(.bold))
                                    .rotationEffect(.degrees(open ? 90 : 0))
                                Text(String(g.year)).font(.title3.weight(.bold))
                                Spacer()
                                Text("\(c.watched) (\(c.total))").font(.headline.monospacedDigit())
                            }
                            .foregroundStyle(.primary)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .textCase(nil)
                        .accessibilityHint(open ? String(localized: "Hides this year") : String(localized: "Shows this year"))
                    } footer: {
                        Text(D.oneSeen(c.watched, String(localized: "\(c.watched) watched in \(String(g.year)), \(c.total - c.watched) more planned.")) + " "
                             + (total == 1 ? String(localized: "1 in OTW.") : String(localized: "\(total) in OTW.")))
                    }
                }
                if place == .all { HomeWatchlistSections(adding: $addingHome) }
            }
    }

    private struct YearGroup {
        let year: Int
        var planned: [(Film, Plan)] = []
        var unplanned: [Film] = []
        var watched: [Film] = []
    }

    /// Favourites by year: planned films by the planned day, unplanned ones by release date,
    /// and watched favourites by the day you watched them. Newest year first.
    private var yearGroups: [YearGroup] {
        var byYear: [Int: YearGroup] = [:]
        func year(_ day: String) -> Int { Int(day.prefix(4)) ?? D.cal.component(.year, from: Date()) }
        for item in store.plannedFilms where store.seen[item.0.id] == nil {
            let y = year(item.1.d)
            byYear[y, default: YearGroup(year: y)].planned.append(item)
        }
        for f in store.favs.compactMap({ store.index[$0] }).sorted(by: { $0.date > $1.date }) {
            if let s = store.seen[f.id] {
                let y = year(s.d)
                byYear[y, default: YearGroup(year: y)].watched.append(f)
            } else if store.plans[f.id] == nil {
                let y = year(f.date)
                byYear[y, default: YearGroup(year: y)].unplanned.append(f)
            }
        }
        return byYear.values.sorted { $0.year > $1.year }
    }

    private func unfav(_ f: Film) -> some View {
        Button(role: .destructive) { store.toggleFav(f) } label: { Label("Remove", systemImage: "xmark.circle") }
    }
}

// MARK: - Watched films by year

struct WatchedView: View {
    @Environment(Store.self) private var store
    @State private var year = Calendar.current.component(.year, from: Date())
    @State private var adding = false
    @State private var importing = false
    @State private var editing: String?

    var body: some View {
        NavigationStack {
            List {
                let items = store.watched(inYear: year)
                Section {
                    Picker("Year", selection: $year) {
                        ForEach(store.seenYears, id: \.self) { y in
                            let c = store.yearCounts(y)
                            Text("\(String(y)) — \(c.watched) (\(c.total))").tag(y)
                        }
                    }
                    let rated = items.map { $0.1.r }.filter { $0 > 0 }
                    let counts = store.yearCounts(year)
                    LabeledContent("Films watched", value: "\(counts.watched) (\(counts.total))")
                    if !rated.isEmpty {
                        LabeledContent("Average rating", value: String(format: "%.1f ★", locale: StoryText.locale, Double(rated.reduce(0, +)) / Double(rated.count)))
                    }
                }
                if items.isEmpty {
                    ContentUnavailableView("Nothing watched in \(String(year))", systemImage: "popcorn",
                                           description: Text("Open a film and mark it as watched, or add one with +."))
                }
                ForEach(items, id: \.0) { item in
                    Group {
                        if store.index[item.0] != nil {
                            NavigationLink(value: item.0) { watchedRow(item.0, item.1) }
                        } else {
                            Button { editing = item.0 } label: { watchedRow(item.0, item.1) }
                                .foregroundStyle(.primary)
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) { store.removeSeen(item.0) } label: { Label("Remove", systemImage: "trash") }
                    }
                }
            }
            .navigationTitle("Watched")
            .navigationDestination(for: String.self) { id in
                if id == HomeCatalogueView.route { HomeCatalogueView() } else { FilmDetailView(id: id) }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { adding = true } label: { Label("Add a film you watched", systemImage: "plus") }
                        Button { importing = true } label: { Label("Import from a screen recording", systemImage: "video.badge.plus") }
                    } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Add films you watched")
                }
            }
            .sheet(isPresented: $adding) { AddWatchedView().environment(store) }
            .sheet(isPresented: $importing) { VideoImportView().environment(store) }
            .sheet(item: Binding(get: { editing.map { EditTarget(id: $0) } }, set: { editing = $0?.id })) { t in
                AddWatchedView(editingId: t.id).environment(store)
            }
        }
    }

    private func watchedRow(_ id: String, _ s: SeenEntry) -> some View {
        let cat = Cat.from(s.c)
        let title = s.t ?? store.index[id]?.title ?? String(localized: "Film")
        return HStack(spacing: 12) {
            PosterTile(title: title, cat: cat, width: 40, url: store.index[id]?.poster ?? s.p)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline).lineLimit(2)
                Text(String(localized: "Watched \(D.fmt(s.d, "d MMM"))") + (s.cn.map { " · \($0)" } ?? s.dir.map { " · \($0)" } ?? ""))
                    .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                RatingStars(value: s.value)
            }
        }
    }
}

struct EditTarget: Identifiable { let id: String }

/// Adds a film you saw elsewhere, or edits one you added (title, date, rating).
struct AddWatchedView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var editingId: String? = nil
    @State private var title = ""
    @State private var day = Date()
    @State private var rating = 0.0
    @State private var parts: [String: Double] = [:]
    @AppStorage(RatingMode.key) private var ratingMode = RatingMode.overall.rawValue
    @State private var with: [String] = []
    @State private var words: [String] = []
    @State private var cat: Cat = .D
    @State private var ready = false
    @State private var poster: String?
    @State private var hits: [ArtworkHit] = []
    @State private var searching = false
    @State private var atHome = true

    private var byCategory: Bool { ratingMode == RatingMode.categories.rawValue }
    /// The film as it was rated before this edit.
    private var saved: SeenEntry? { editingId.flatMap { store.seen[$0] } }
    private var previous: Double { saved?.plainRating ?? 0 }
    private var finalRating: Double { byCategory ? (parts.isEmpty ? previous : RatingPart.overall(parts)) : rating }
    /// With one overall rating, the categories go only if that rating changed.
    private var finalParts: [String: Double] { byCategory || rating == saved?.value ? parts : [:] }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                    .onSubmit { Task { await findPosters() } }
                Section {
                    HStack(spacing: 14) {
                        PosterTile(title: title.isEmpty ? "?" : title, cat: cat, width: 64, url: poster)
                        VStack(alignment: .leading, spacing: 8) {
                            Button { Task { await findPosters() } } label: {
                                Label(searching ? String(localized: "Searching…") : String(localized: "Find the poster"), systemImage: "magnifyingglass")
                            }
                            .disabled(title.trimmingCharacters(in: .whitespaces).count < 2 || searching)
                            if poster != nil {
                                Button("Remove poster", role: .destructive) { poster = nil }.font(.footnote)
                            }
                        }
                    }
                    if !hits.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(hits) { h in
                                    Button {
                                        poster = h.poster
                                    } label: {
                                        VStack(spacing: 4) {
                                            PosterTile(title: h.title, cat: cat, width: 70, url: h.poster)
                                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(poster == h.poster ? Color.theme : .clear, lineWidth: 3))
                                            Text(h.year).font(.caption2).foregroundStyle(.secondary)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                } header: {
                    Text("Poster")
                } footer: {
                    Text("Posters come from Apple's film catalogue. Tap one to use it.")
                }
                DatePicker("Watched on", selection: $day, in: ...Date(), displayedComponents: .date)
                Picker("Watched", selection: $atHome) {
                    Label("At the cinema", systemImage: "film").tag(false)
                    Label("At home", systemImage: "sofa").tag(true)
                }
                Picker("Category", selection: $cat) {
                    ForEach(Cat.allCases) { c in Text(c.label).tag(c) }
                }
                if byCategory {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Rating")
                        CategoryRatingPicker(parts: $parts, previous: previous)
                    }
                } else {
                    HStack {
                        Text("Rating")
                        Spacer()
                        HalfStarPicker(value: $rating, size: 20)
                    }
                }
                if finalRating > 0 { WordPicker(selected: $words, filmId: editingId) }
                CompanionPicker(selected: $with)
            }
            .navigationTitle(editingId == nil ? String(localized: "Add a film") : String(localized: "Edit"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(editingId == nil ? String(localized: "Add") : String(localized: "Save")) {
                        let rating = finalRating, parts = finalParts
                        if let id = editingId {
                            store.updateCustomSeen(id, title: title, day: D.str(day), rating: Int(rating), category: cat, poster: poster,
                                                   half: rating - Double(Int(rating)) >= 0.5)
                            store.setRatingParts(id, parts)
                            store.setCompanions(id, with)
                            store.setWords(id, rating > 0 ? words : [])
                            store.setAtHome(id, atHome)
                        } else if let id = store.addCustomSeen(title: title, day: D.str(day), rating: Int(rating), category: cat, poster: poster,
                                                               half: rating - Double(Int(rating)) >= 0.5) {
                            store.setRatingParts(id, parts)
                            store.setCompanions(id, with)
                            store.setWords(id, rating > 0 ? words : [])
                            store.setAtHome(id, atHome)
                        }
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                guard !ready else { return }
                ready = true
                if let id = editingId, let s = store.seen[id] {
                    title = s.t ?? ""
                    day = D.date(s.d) ?? Date()
                    rating = s.value
                    parts = s.cr ?? [:]
                    with = s.w ?? []
                    words = s.k ?? []
                    cat = Cat.from(s.c)
                    poster = s.p
                    atHome = store.atHome(id)
                }
            }
        }
    }

    private func findPosters() async {
        let t = title.trimmingCharacters(in: .whitespaces)
        guard t.count >= 2 else { return }
        searching = true
        hits = await Artwork.shared.search(t)
        searching = false
        if poster == nil { poster = hits.first?.poster }
    }
}
