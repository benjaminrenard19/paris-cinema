import SwiftUI

// MARK: - Ratings in half stars

/// Five stars to tap: the left half of a star gives a half (3.5), tapping the same value again clears it.
struct HalfStarPicker: View {
    @Binding var value: Double
    var size: CGFloat = 22
    var label: LocalizedStringKey = "Your rating"

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { i in
                let full = value >= Double(i)
                let half = !full && value >= Double(i) - 0.5
                Image(systemName: full ? "star.fill" : half ? "star.leadinghalf.filled" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(full || half ? Color(hex: 0xE0A800) : Color.secondary)
                    .overlay {
                        HStack(spacing: 0) {
                            Color.clear.contentShape(Rectangle()).onTapGesture { set(Double(i) - 0.5) }
                            Color.clear.contentShape(Rectangle()).onTapGesture { set(Double(i)) }
                        }
                    }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(value == 0 ? String(localized: "Not rated") : String(localized: "\(String(format: "%.1f", locale: StoryText.locale, value)) out of 5"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(5, value + 0.5)
            case .decrement: value = max(0, value - 0.5)
            @unknown default: break
            }
        }
    }

    private func set(_ v: Double) { value = value == v ? 0 : v }
}

// MARK: - Who you went with

struct CompanionPicker: View {
    @Environment(Store.self) private var store
    @Binding var selected: [String]
    var title: LocalizedStringKey = "Seen with"
    @State private var adding = false
    @State private var newName = ""
    @AppStorage("companionSort") private var sort = "often"

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                // The same setting as in My profile › Companions
                Menu {
                    Picker("Order", selection: $sort) {
                        Text("Most often first").tag("often")
                        Text("By name").tag("name")
                        Text("My order").tag("mine")
                    }
                } label: {
                    Label(sort == "name" ? String(localized: "By name") : sort == "mine" ? String(localized: "My order") : String(localized: "Most often first"),
                          systemImage: "arrow.up.arrow.down")
                        .font(.caption)
                }
                .accessibilityLabel("Order")
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    // Your usual people, then anyone ticked who isn't in that list (from an invitation, say)
                    ForEach(store.companionsSorted + selected.filter { !store.companions.contains($0) }, id: \.self) { name in
                        let on = selected.contains(name)
                        Button {
                            if on { selected.removeAll { $0 == name } } else { selected.append(name) }
                        } label: {
                            Text(name)
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(on ? Color.theme : Color.secondary.opacity(0.15), in: Capsule())
                                .foregroundStyle(on ? Color.white : Color.primary)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                    Button { newName = ""; adding = true } label: {
                        Label("Add someone", systemImage: "plus")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .overlay(Capsule().strokeBorder(Color.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [4])))
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
        .alert("Add someone", isPresented: $adding) {
            TextField("First name", text: $newName)
            Button("Add") {
                let n = newName.trimmingCharacters(in: .whitespaces)
                guard !n.isEmpty else { return }
                store.addCompanion(n)
                if !selected.contains(n) { selected.append(n) }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

/// The people you usually go with (first launch and My profile).
struct CompanionsEditor: View {
    @Environment(Store.self) private var store
    @AppStorage("companionSort") private var sort = "often"
    @State private var newName = ""

    var body: some View {
        @Bindable var model = store
        List {
            Section {
                Picker("Order", selection: $sort) {
                    Text("Most often first").tag("often")
                    Text("By name").tag("name")
                    Text("My order").tag("mine")
                }
            } footer: {
                Text(sort == "mine" ? String(localized: "Drag the names below into the order you like.")
                                    : String(localized: "The order of the names when you tick who you went with."))
            }
            Section {
                ForEach(store.companions, id: \.self) { Text($0) }
                    .onDelete { model.companions.remove(atOffsets: $0) }
                    .onMove { model.companions.move(fromOffsets: $0, toOffset: $1) }
                HStack {
                    TextField("First name", text: $newName)
                        .submitLabel(.done)
                        .onSubmit(add)
                    Button("Add", action: add)
                        .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            } footer: {
                Text("Tick them when you mark a film as seen. Your stats and year review then name your best cinema buddy.")
            }
        }
    }

    private func add() {
        let n = newName.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty, !store.companions.contains(n) else { return }
        store.companions.append(n)
        newName = ""
    }
}

// MARK: - Hall of Fame: podium, top 10 and every film by your rating

struct HallOfFameView: View {
    @Environment(Store.self) private var store
    @State private var year: Int? = Calendar.current.component(.year, from: Date())
    @State private var path: [String] = []
    @State private var adding = false
    @State private var importing = false
    @State private var editing: String?
    @State private var reordering = false

    @AppStorage(PlaceLists.key) private var apart = true
    /// The button left of the +: the actors instead of the films.
    @State private var actorsOnly = false
    @State private var person: YearStar?
    @AppStorage("hallPlace") private var placeRaw = WatchPlace.all.rawValue
    private var place: WatchPlace { apart ? WatchPlace(rawValue: placeRaw) ?? .all : .all }

    private var items: [(String, SeenEntry)] {
        let all = store.hallRanking(year: year)
        return place == .all ? all : all.filter { place.includes(atHome: store.atHome($0.0)) }
    }

    /// Some films share a rating, so their order is yours to choose.
    private var hasTies: Bool {
        let values = items.map { $0.1.value }
        return Set(values).count < values.count
    }

    private var years: [Int] {
        var ys = Set(store.seenYears)
        ys.insert(Calendar.current.component(.year, from: Date()))
        return ys.sorted(by: >)
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                let list = items
                Section {
                    if years.count <= 3 {
                        periodPicker.pickerStyle(.segmented)
                    } else {
                        periodPicker.pickerStyle(.menu)
                    }
                    LabeledContent("Films watched", value: "\(list.count)")
                    let rated = list.map { $0.1.value }.filter { $0 > 0 }
                    if !rated.isEmpty {
                        LabeledContent("Average rating", value: String(format: "%.1f ★", locale: StoryText.locale, rated.reduce(0, +) / Double(rated.count)))
                    }
                }
                if list.isEmpty {
                    ContentUnavailableView("Nothing watched yet", systemImage: "trophy",
                                           description: Text("Mark films as watched and rate them: your favourites climb onto the podium."))
                } else if actorsOnly {
                    actorSections(store.allStars(list, limit: 10))
                } else {
                    Section {
                        podium(Array(list.prefix(3)))
                            .listRowInsets(EdgeInsets(top: 12, leading: 8, bottom: 0, trailing: 8))
                            .listRowBackground(Color.clear)
                    }
                    if list.count > 3 {
                        Section("Top 10") {
                            ForEach(Array(list.dropFirst(3).prefix(7).enumerated()), id: \.element.0) { i, item in
                                link(item, rank: i + 4)
                            }
                        }
                    }
                    if list.count > 10 {
                        Section(year.map { String(localized: "All \(String($0)) films, by your rating") } ?? String(localized: "Every film, by your rating")) {
                            ForEach(Array(list.dropFirst(10)), id: \.0) { item in link(item, rank: nil) }
                        }
                    }
                }
            }
            .navigationTitle("🏆 Hall of Fame")
            .navigationDestination(for: String.self) { id in FilmDetailView(id: id) }
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    if apart { PlaceButton(raw: $placeRaw) }
                    if hasTies && !actorsOnly {
                        Button { reordering = true } label: { Image(systemName: "arrow.up.arrow.down") }
                            .accessibilityLabel("Order films with the same rating")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { withAnimation { actorsOnly.toggle() } } label: { Image(systemName: actorsOnly ? "star.fill" : "star") }
                        .accessibilityLabel(actorsOnly ? "Show the films" : "Show the actors")
                    Menu {
                        Button { adding = true } label: { Label("Add a film you watched", systemImage: "plus") }
                        Button { importing = true } label: { Label("Import from a screen recording", systemImage: "video.badge.plus") }
                    } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Add films you watched")
                }
            }
            .sheet(isPresented: $adding) { AddWatchedView().environment(store) }
            .sheet(item: $person) { p in
                NavigationStack {
                    PersonView(name: p.name, role: .actor)
                        .navigationDestination(for: String.self) { id in FilmDetailView(id: id) }
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { person = nil } } }
                }
                .environment(store)
            }
            .sheet(isPresented: $reordering) { HallTiesView(year: year).environment(store) }
            .sheet(isPresented: $importing) { VideoImportView().environment(store) }
            .sheet(item: Binding(get: { editing.map { EditTarget(id: $0) } }, set: { editing = $0?.id })) { t in
                AddWatchedView(editingId: t.id).environment(store)
            }
        }
    }

    /// Instead of the films: the podium of your all-stars, then the next ones up to ten.
    @ViewBuilder
    private func actorSections(_ stars: [YearStar]) -> some View {
        if stars.isEmpty {
            ContentUnavailableView("No all-stars yet", systemImage: "star",
                                   description: Text("Actors you meet in at least two films you gave 3 stars or more show up here."))
        } else {
            Section {
                ActorPodium(stars: Array(stars.prefix(3)), scale: 1.25) { person = $0 }
                    .frame(maxWidth: .infinity)
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 0, trailing: 8))
                    .listRowBackground(Color.clear)
            } header: {
                Text("Your all-stars")
            } footer: {
                Text("Actors you meet again among the films you rated best: your top 5 first, then the top 10 and so on until the podium is full. On the steps: the one you rated best. Photos: TMDB")
            }
            if stars.count > 3 {
                Section("Top 10") {
                    ForEach(Array(stars.dropFirst(3).enumerated()), id: \.element.id) { i, star in
                        Button { person = star } label: {
                            HStack(spacing: 12) {
                                Text("\(i + 4)").font(.headline.weight(.heavy)).foregroundStyle(Color.secondary).frame(width: 24)
                                ActorStar(star: star, size: 58, color: Color(hex: 0xE0A800), line: 2)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(star.name).font(.headline)
                                    Text(star.summary).font(.caption).foregroundStyle(Color.secondary)
                                    if let title = star.bestTitle {
                                        Text(title).font(.caption).foregroundStyle(Color.secondary).lineLimit(1)
                                    }
                                }
                            }
                        }
                        .foregroundStyle(.primary)
                    }
                }
            }
        }
    }

    private var periodPicker: some View {
        Picker("Period", selection: $year) {
            ForEach(years, id: \.self) { y in Text(String(y)).tag(Optional(y)) }
            Text("All time").tag(Int?.none)
        }
    }

    private func open(_ id: String) {
        if store.index[id] != nil { path.append(id) } else { editing = id }
    }

    /// Second, first and third, the first in the middle and highest.
    private func podium(_ top: [(String, SeenEntry)]) -> some View {
        let order: [(Int, (String, SeenEntry))] = [1, 0, 2].compactMap { i in top.indices.contains(i) ? (i, top[i]) : nil }
        return HStack(alignment: .bottom, spacing: 10) {
            ForEach(order, id: \.1.0) { rank, item in
                let medal = rank == 0 ? Color(hex: 0xFFD60A) : rank == 1 ? Color(hex: 0xC0C0C0) : Color(hex: 0xCD7F32)
                let width: CGFloat = rank == 0 ? 96 : 78
                Button { open(item.0) } label: {
                    VStack(spacing: 6) {
                        PosterTile(title: title(item), cat: Cat.from(item.1.c), width: width, url: store.index[item.0]?.poster ?? item.1.p)
                            .overlay(RoundedRectangle(cornerRadius: width * 0.12, style: .continuous).strokeBorder(medal, lineWidth: 3))
                            .shadow(color: medal.opacity(rank == 0 ? 0.55 : 0.3), radius: 14)
                        Text(title(item)).font(.caption.weight(.bold)).multilineTextAlignment(.center).lineLimit(2)
                            .foregroundStyle(Color.primary)   // .primary alone takes the button's colour
                        RatingStars(value: item.1.value, size: 11)
                        Text("\(rank + 1)")
                            .font(.title2.weight(.black))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: rank == 0 ? 70 : rank == 1 ? 50 : 36, alignment: .top)
                            .padding(.top, 4)
                            .background(LinearGradient(colors: [medal, medal.opacity(0.25)], startPoint: .top, endPoint: .bottom),
                                        in: UnevenRoundedRectangle(topLeadingRadius: 10, topTrailingRadius: 10))
                    }
                }
                .buttonStyle(.borderless)
                .frame(maxWidth: .infinity)
                .contextMenu { swapMenu(item.0) }
                .accessibilityLabel(String(localized: "Number \(rank + 1): \(title(item))"))
            }
        }
    }

    private func title(_ item: (String, SeenEntry)) -> String {
        item.1.t ?? store.index[item.0]?.title ?? String(localized: "Film")
    }

    @ViewBuilder
    private func link(_ item: (String, SeenEntry), rank: Int?) -> some View {
        Group {
            if store.index[item.0] != nil {
                NavigationLink(value: item.0) { row(item, rank: rank) }
            } else {
                Button { editing = item.0 } label: { row(item, rank: rank) }
                    .foregroundStyle(.primary)
            }
        }
        .swipeActions {
            Button(role: .destructive) { store.removeSeen(item.0) } label: { Label("Remove", systemImage: "trash") }
        }
        .contextMenu { swapMenu(item.0) }
    }

    /// Swap with the film just above or below that has the same rating.
    @ViewBuilder
    private func swapMenu(_ id: String) -> some View {
        if store.canSwapInHall(year: year, id: id, up: true) {
            Button { withAnimation { store.swapInHall(year: year, id: id, up: true) } } label: {
                Label("Move up (same rating)", systemImage: "arrow.up")
            }
        }
        if store.canSwapInHall(year: year, id: id, up: false) {
            Button { withAnimation { store.swapInHall(year: year, id: id, up: false) } } label: {
                Label("Move down (same rating)", systemImage: "arrow.down")
            }
        }
    }

    private func row(_ item: (String, SeenEntry), rank: Int?) -> some View {
        let s = item.1
        let with = (s.w ?? []).joined(separator: ", ")
        return HStack(spacing: 12) {
            if let rank {
                Text("\(rank)").font(.headline.weight(.heavy)).foregroundStyle(.secondary).frame(width: 24)
            }
            PosterTile(title: title(item), cat: Cat.from(s.c), width: 36, url: store.index[item.0]?.poster ?? s.p)
            VStack(alignment: .leading, spacing: 3) {
                Text(title(item)).font(.headline).lineLimit(2)
                Text(String(localized: "Watched \(D.fmt(s.d, "d MMM yyyy"))") + (with.isEmpty ? "" : " · " + String(localized: "with \(with)")))
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                RatingStars(value: s.value, size: 11)
            }
        }
    }
}

// MARK: - Same rating: your order

extension Store {
    /// Your watched films for a year (nil: all time), best first. Films with the same rating follow
    /// your own order, then the most recently watched first. There is one order for all time: a year
    /// shows its films in the same order as the all-time ranking.
    func hallRanking(year: Int?) -> [(String, SeenEntry)] {
        var pos: [String: Int] = [:]
        for (i, id) in (hallOrder["all"] ?? []).enumerated() where pos[id] == nil { pos[id] = i }
        let prefix = year.map { String($0) }
        return seen
            .filter { prefix == nil || $0.value.d.hasPrefix(prefix!) }
            .sorted { a, b in
                if a.value.value != b.value.value { return a.value.value > b.value.value }
                let pa = pos[a.key] ?? Int.max, pb = pos[b.key] ?? Int.max
                if pa != pb { return pa < pb }
                return a.value.d != b.value.d ? a.value.d > b.value.d : a.key < b.key
            }
            .map { ($0.key, $0.value) }
    }

    /// Where a film stands among all-time films with the same rating (for sorting ties elsewhere).
    func hallPosition() -> [String: Int] {
        var pos: [String: Int] = [:]
        for (i, item) in hallRanking(year: nil).enumerated() { pos[item.0] = i }
        return pos
    }

    /// Moves films within one rating. A year's films take each other's places in the all-time
    /// order, so the year and all time always show the same order.
    func moveInHall(year: Int?, rating: Double, from: IndexSet, to: Int) {
        var moved = hallRanking(year: year).filter { $0.1.value == rating }.map(\.0)
        moved.move(fromOffsets: from, toOffset: to)
        var group = hallRanking(year: nil).filter { $0.1.value == rating }.map(\.0)
        let members = Set(moved)
        var next = moved.makeIterator()
        for i in group.indices where members.contains(group[i]) { group[i] = next.next()! }
        var order = (hallOrder["all"] ?? []).filter { !group.contains($0) }
        order.append(contentsOf: group)
        hallOrder = ["all": order]
    }

    /// Swaps a film with its neighbour above (or below) when both have the same rating.
    func swapInHall(year: Int?, id: String, up: Bool) {
        guard let rating = seen[id]?.value else { return }
        let group = hallRanking(year: year).filter { $0.1.value == rating }.map(\.0)
        guard let i = group.firstIndex(of: id) else { return }
        let j = up ? i - 1 : i + 1
        guard group.indices.contains(j) else { return }
        moveInHall(year: year, rating: rating, from: IndexSet(integer: i), to: up ? j : j + 1)
    }

    /// Whether a film can move up (or down) among films with the same rating.
    func canSwapInHall(year: Int?, id: String, up: Bool) -> Bool {
        guard let rating = seen[id]?.value else { return false }
        let group = hallRanking(year: year).filter { $0.1.value == rating }.map(\.0)
        guard let i = group.firstIndex(of: id) else { return false }
        return group.indices.contains(up ? i - 1 : i + 1)
    }

    /// Back to the usual order, everywhere (there is one order for all time and every year).
    func resetHallOrder() {
        hallOrder = [:]
    }
}

/// Drag films that share a rating into the order you like; the podium and top 10 follow.
struct HallTiesView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let year: Int?

    var body: some View {
        let ranking = store.hallRanking(year: year)
        let values = Array(Set(ranking.map { $0.1.value })).sorted(by: >)
        let groups = values.map { v in (v, ranking.filter { $0.1.value == v }) }.filter { $0.1.count > 1 }
        NavigationStack {
            List {
                Section {
                    Text("Films with the same rating: drag them into the order you like. The podium and the top 10 follow.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                ForEach(groups, id: \.0) { group in
                    Section {
                        ForEach(group.1, id: \.0) { item in
                            HStack(spacing: 12) {
                                PosterTile(title: store.index[item.0]?.title ?? item.1.t ?? "?", cat: Cat.from(item.1.c), width: 30,
                                           url: store.index[item.0]?.poster ?? item.1.p)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(store.index[item.0]?.title ?? item.1.t ?? "?").font(.subheadline.weight(.semibold))
                                    Text(D.fmt(item.1.d, "d MMM yyyy")).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onMove { from, to in store.moveInHall(year: year, rating: group.0, from: from, to: to) }
                    } header: {
                        HStack {
                            RatingStars(value: group.0, size: 11)
                            Text("\(group.1.count) films")
                        }
                    }
                }
                Section {
                    if store.hallOrder["all"] != nil {
                        Button("Back to the usual order (latest watched first)", role: .destructive) { store.resetHallOrder() }
                    }
                } footer: {
                    Text("The order is the same for all time and for every year.")
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(year.map { String(localized: "Same ratings · \(String($0))") } ?? String(localized: "Same ratings · All time"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

extension Store {
    /// How many films you've seen with each person.
    var companionCounts: [String: Int] {
        var out: [String: Int] = [:]
        for e in seen.values { for n in e.w ?? [] { out[n, default: 0] += 1 } }
        return out
    }

    /// The people you go with, in the order chosen in My profile: most often first (default), by name, or your own order.
    var companionsSorted: [String] {
        switch UserDefaults.standard.string(forKey: "companionSort") ?? "often" {
        case "name":
            return companions.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
        case "mine":
            return companions
        default:
            let counts = companionCounts
            return companions.enumerated().sorted { a, b in
                let ca = counts[a.element] ?? 0, cb = counts[b.element] ?? 0
                return ca != cb ? ca > cb : a.offset < b.offset
            }.map(\.element)
        }
    }
}
