import SwiftUI

// MARK: - My films: the week (as before), a month (calendar or list), a year (sortable list)

enum FilmsScope: String, CaseIterable, Identifiable {
    case week, month, year
    var id: String { rawValue }
    var title: String {
        switch self {
        case .week: return String(localized: "Week")
        case .month: return String(localized: "Month")
        case .year: return String(localized: "Year")
        }
    }
}

/// One line of My films: a film seen (✓ and stars) or planned.
struct FilmDay: Identifiable, Hashable {
    let id: String          // film id
    let day: String
    let time: String?
    let cinema: String?
    let seen: SeenEntry?
    let plan: Plan?
    var again = false       // a later viewing of a film already seen (Rewatch.swift)
}

extension Store {
    /// Films seen and films planned (not yet seen) between two days, both included.
    /// `place`: all films, those seen at the cinema (and your plans), or those seen at home.
    func filmDays(from: String, to: String, place: WatchPlace = .all) -> [FilmDay] {
        let s = seen.filter { $0.value.d >= from && $0.value.d <= to && place.includes(atHome: atHome($0.key)) }
            .map { FilmDay(id: $0.key, day: $0.value.d, time: $0.value.tm, cinema: $0.value.cn, seen: $0.value, plan: nil) }
        // Watched again: each later viewing on its own day
        var again: [FilmDay] = []
        for (id, e) in seen {
            for v in e.ag ?? [] where v.d >= from && v.d <= to && place.includes(atHome: v.hm ?? false) {
                var copy = e
                copy.d = v.d; copy.cn = v.cn; copy.tm = v.tm; copy.hm = v.hm; copy.w = v.w
                again.append(FilmDay(id: id, day: v.d, time: v.tm, cinema: v.cn, seen: copy, plan: nil, again: true))
            }
        }
        let p = place == .home ? [] : plans.filter { $0.value.d >= from && $0.value.d <= to && seen[$0.key] == nil }
            .map { FilmDay(id: $0.key, day: $0.value.d, time: $0.value.t, cinema: $0.value.cn, seen: nil, plan: $0.value) }
        return (s + again + p).sorted { ($0.day, $0.time ?? "99") < ($1.day, $1.time ?? "99") }
    }

    /// "3 seen · (2) OTW to see" for a period.
    func periodCounts(from: String, to: String, place: WatchPlace = .all) -> String {
        let list = filmDays(from: from, to: to, place: place)
        let seenCount = Set(list.filter { $0.seen != nil }.map(\.id)).count
        let again = list.filter(\.again).count
        let toSee = list.filter { $0.seen == nil && favs.contains($0.id) }.count
        let base = D.oneSeen(seenCount, String(localized: "\(seenCount) seen · (\(toSee)) OTW to see"))
        return again == 0 ? base : base + " · " + (again == 1 ? String(localized: "1 rewatch") : String(localized: "\(again) rewatches"))
    }

    func filmTitle(_ id: String) -> String { index[id]?.title ?? seen[id]?.t ?? "" }
}

/// A seen or planned film, as a row.
struct FilmDayRow: View {
    @Environment(Store.self) private var store
    let item: FilmDay
    var showDate = false

    var body: some View {
        let f = store.index[item.id]
        let title = store.filmTitle(item.id)
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                if showDate { Text(D.fmt(item.day, "EEE d")).font(.caption2).foregroundStyle(.secondary) }
                Text(item.time ?? (item.seen != nil ? "✓" : "")).font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(item.seen != nil ? .secondary : .primary)
            }
            .frame(width: 52, alignment: .leading)
            PosterTile(title: title, cat: f?.category ?? Cat.from(item.seen?.c), width: 32, url: f?.poster ?? item.seen?.p)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline).lineLimit(2)
                if let s = item.seen {
                    HStack(spacing: 6) {
                        Label(item.again ? String(localized: "Seen again") : String(localized: "Seen"),
                              systemImage: item.again ? "arrow.counterclockwise.circle.fill" : "checkmark.circle.fill")
                            .font(.caption.weight(.semibold)).foregroundStyle(.green)
                        if s.r > 0 { Stars(rating: s.r, size: 10) }
                    }
                } else if item.plan?.ok != true {
                    Text("Provisional").font(.caption).foregroundStyle(.orange)
                }
                if let c = item.cinema, !c.isEmpty { Text(c).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: Month

struct MonthFilmsSections: View {
    @Environment(Store.self) private var store
    @Binding var month: String             // "yyyy-MM-01"
    var place: WatchPlace = .all
    @AppStorage("monthStyle") private var style = "calendar"
    @State private var picked: String?

    private var days: [String] {
        guard let d = D.date(month), let range = D.cal.range(of: .day, in: .month, for: d) else { return [] }
        return range.map { D.addDays(month, $0 - 1) }
    }

    private func shift(_ n: Int) {
        guard let d = D.date(month), let m = D.cal.date(byAdding: .month, value: n, to: d) else { return }
        month = String(D.str(m).prefix(8)) + "01"
        picked = nil
    }

    var body: some View {
        let list = days
        let first = list.first ?? month, last = list.last ?? month
        let items = store.filmDays(from: first, to: last, place: place)
        Section {
            HStack {
                Button { shift(-1) } label: { Image(systemName: "chevron.left").font(.title3.weight(.semibold)) }
                    .accessibilityLabel("Previous month")
                Spacer()
                VStack(spacing: 2) {
                    Text(D.fmtCap(month, "LLLL yyyy")).font(.headline)
                    Text(store.periodCounts(from: first, to: last, place: place)).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button { shift(1) } label: { Image(systemName: "chevron.right").font(.title3.weight(.semibold)) }
                    .accessibilityLabel("Next month")
            }
            .buttonStyle(.borderless)
            Picker("Show as", selection: $style) {
                Text("Calendar").tag("calendar")
                Text("List").tag("list")
            }
            .pickerStyle(.segmented)
        }
        if style == "calendar" {
            Section {
                calendar(list, items)
            }
            let shown = picked.map { p in items.filter { $0.day == p } } ?? []
            if let p = picked {
                Section(D.fmtCap(p, "EEEE d MMMM")) {
                    if shown.isEmpty { Text("Nothing that day.").foregroundStyle(.secondary) }
                    ForEach(shown, id: \.self) { item in link(item) }
                }
            }
        } else {
            Section {
                if items.isEmpty { Text("No film this month yet.").foregroundStyle(.secondary) }
                ForEach(items, id: \.self) { item in link(item, showDate: true) }
            }
        }
    }

    @ViewBuilder
    private func link(_ item: FilmDay, showDate: Bool = false) -> some View {
        if store.index[item.id] != nil {
            NavigationLink(value: item.id) { FilmDayRow(item: item, showDate: showDate) }
        } else {
            FilmDayRow(item: item, showDate: showDate)
        }
    }

    /// Monday-first grid; a green dot per film seen, a coloured dot per film planned.
    private func calendar(_ list: [String], _ items: [FilmDay]) -> some View {
        let lead = (D.weekday(list.first ?? month) + 5) % 7      // blanks before the 1st (Monday first)
        let cells: [String?] = Array(repeating: nil, count: lead) + list.map { Optional($0) }
        let cols = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        return VStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { w in
                    Text(String(D.weekdayName(w).prefix(1)).uppercased())
                        .font(.caption2.weight(.semibold)).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: cols, spacing: 4) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        let here = items.filter { $0.day == day }
                        Button { picked = (picked == day ? nil : day) } label: {
                            VStack(spacing: 3) {
                                Text(D.fmt(day, "d"))
                                    .font(.subheadline.weight(day == D.today ? .bold : .regular))
                                    .foregroundStyle(day == D.today ? Color.themeInk : .primary)
                                HStack(spacing: 2) {
                                    ForEach(Array(here.prefix(3).enumerated()), id: \.offset) { _, it in
                                        Circle().fill(it.seen != nil ? Color.green : Color.theme).frame(width: 6, height: 6)
                                    }
                                }
                                .frame(height: 6)
                            }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(picked == day ? Color.theme.opacity(0.15) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(D.fmt(day, "EEEE d MMMM") + (here.isEmpty ? "" : ", " + here.map { store.filmTitle($0.id) }.joined(separator: ", ")))
                    } else {
                        Color.clear.frame(height: 44)
                    }
                }
            }
            HStack(spacing: 14) {
                Label { Text("Seen") } icon: { Circle().fill(Color.green).frame(width: 7, height: 7) }
                Label { Text("Planned") } icon: { Circle().fill(Color.theme).frame(width: 7, height: 7) }
            }
            .font(.caption2).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: Year

enum YearSort: String, CaseIterable, Identifiable {
    case lastSeen, firstSeen, rating, title, release, community
    var id: String { rawValue }
    static var visibleCases: [YearSort] { allCases.filter { $0 != .community || CommunityCache.visible } }
    var label: String {
        switch self {
        case .lastSeen: return String(localized: "Last seen first")
        case .firstSeen: return String(localized: "First seen first")
        case .rating: return String(localized: "Your rating")
        case .title: return String(localized: "Title")
        case .release: return String(localized: "Release date")
        case .community: return String(localized: "Sloth Cinema users' rating")
        }
    }
}

struct YearFilmsSections: View {
    @Environment(Store.self) private var store
    @Binding var year: Int
    var place: WatchPlace = .all
    @AppStorage("yearSort") private var sortRaw = YearSort.lastSeen.rawValue

    var body: some View {
        let from = "\(year)-01-01", to = "\(year)-12-31"
        let items = store.filmDays(from: from, to: to, place: place)
        let sort = YearSort(rawValue: sortRaw) ?? .lastSeen
        let seenItems = sorted(items.filter { $0.seen != nil }, by: sort)
        let toSee = items.filter { $0.seen == nil }
        Section {
            HStack {
                Button { year -= 1 } label: { Image(systemName: "chevron.left").font(.title3.weight(.semibold)) }
                    .accessibilityLabel("Previous year")
                Spacer()
                VStack(spacing: 2) {
                    Text(verbatim: String(year)).font(.headline)
                    Text(store.periodCounts(from: from, to: to, place: place)).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button { year += 1 } label: { Image(systemName: "chevron.right").font(.title3.weight(.semibold)) }
                    .accessibilityLabel("Next year")
            }
            .buttonStyle(.borderless)
            Picker("Sort", selection: $sortRaw) {
                ForEach(YearSort.visibleCases) { s in Text(s.label).tag(s.rawValue) }
            }
        }
        Section(String(localized: "Seen (\(Set(seenItems.map(\.id)).count))")) {
            if seenItems.isEmpty { Text("No film seen this year yet.").foregroundStyle(.secondary) }
            ForEach(seenItems, id: \.self) { item in row(item) }
        }
        if !toSee.isEmpty {
            Section(String(localized: "Planned, still to see (\(toSee.count))")) {
                ForEach(toSee) { item in row(item) }
            }
        }
    }

    @ViewBuilder
    private func row(_ item: FilmDay) -> some View {
        if store.index[item.id] != nil {
            NavigationLink(value: item.id) { FilmDayRow(item: item, showDate: true) }
        } else {
            FilmDayRow(item: item, showDate: true)
        }
    }

    private func sorted(_ list: [FilmDay], by s: YearSort) -> [FilmDay] {
        switch s {
        case .lastSeen: return list.sorted { $0.day > $1.day }
        case .firstSeen: return list.sorted { $0.day < $1.day }
        case .rating:
            // Same rating: the order of your all-time ranking
            let pos = store.hallPosition()
            return list.sorted { a, b in
                let va = a.seen?.value ?? 0, vb = b.seen?.value ?? 0
                if va != vb { return va > vb }
                let pa = pos[a.id] ?? Int.max, pb = pos[b.id] ?? Int.max
                return pa != pb ? pa < pb : a.day > b.day
            }
        case .title: return list.sorted { store.filmTitle($0.id).localizedCompare(store.filmTitle($1.id)) == .orderedAscending }
        case .release:
            func rel(_ i: FilmDay) -> String { store.index[i.id]?.date ?? i.seen?.fd ?? "" }
            return list.sorted { rel($0) > rel($1) }
        case .community:
            return list.sorted { (CommunityCache.ratings[$0.id]?.average ?? 0) > (CommunityCache.ratings[$1.id]?.average ?? 0) }
        }
    }
}
