import SwiftUI

extension Store {
    /// Every session of a film in Paris from now on: day, then cinema. Your cinemas first, then the soonest.
    func parisShowtimes(_ id: String) -> [String: [CinemaListingRow]] {
        let today = D.today
        let days = Set((showtimes[id]?.cinemas ?? []).flatMap { ($0.times ?? [:]).keys }).filter { $0 >= today }
        var names: [String] = []
        for n in (showtimes[id]?.cinemas ?? []).compactMap(\.name) where !n.isEmpty {
            if !names.contains(where: { sameCinema($0, n) }) { names.append(n) }
        }
        var out: [String: [CinemaListingRow]] = [:]
        for n in names {
            let mine = myCinemas.contains { sameCinema($0, n) }
            for d in days {
                let s = sessions(id, at: n, on: d)
                if !s.isEmpty { out[d, default: []].append(CinemaListingRow(cinema: n, day: d, sessions: s, mine: mine)) }
            }
        }
        return out.mapValues { rows in
            rows.map { ($0, $0.sessions.map(\.time).min() ?? "") }
                .sorted { a, b in
                    if a.0.mine != b.0.mine { return a.0.mine }
                    return a.1 != b.1 ? a.1 < b.1 : a.0.cinema < b.0.cinema
                }
                .map(\.0)
        }
    }
}

/// "All showtimes in Paris" on a film's page: pick a day, see every cinema showing it with all its times.
struct ParisShowtimesView: View {
    @Environment(Store.self) private var store
    let film: Film
    @State private var picked: String?
    @State private var clashAsk: ClashQuestion?

    var body: some View {
        let all = store.parisShowtimes(film.id)
        let days = all.keys.sorted()
        // The day you tapped, while it still has sessions; else the first one that has some
        let day = picked.flatMap { all[$0] == nil ? nil : $0 } ?? days.first
        List {
            if let day, let rows = all[day] {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(days, id: \.self) { d in
                                Button { picked = d } label: { dayChip(d, selected: d == day) }
                                    .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 5)   // clear of the row's rounded corners
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                Section {
                    ForEach(rows) { r in row(r) }
                } header: {
                    Text(verbatim: D.fmtCap(day, "EEEE d MMMM") + " · " + (rows.count == 1 ? String(localized: "1 cinema") : String(localized: "\(rows.count) cinemas")))
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Your cinemas in gold. Tap a time to plan it.")
                        if day > D.today { Text("Some cinemas only give their times on the day itself.") }
                        if hidesVersions { Text("Only sessions in your version are listed. Change this in Settings.") }
                        if let when = D.when(store.showtimes[film.id]?.updatedAt) { Text("Showtimes checked \(when).") }
                    }
                }
            } else {
                ContentUnavailableView("No sessions known yet", systemImage: "clock",
                                       description: Text("Pull down on the Films page to get the latest showtimes."))
            }
        }
        .navigationTitle("All showtimes in Paris")
        .navigationBarTitleDisplayMode(.inline)
        .clashQuestion($clashAsk)
    }

    /// Your version is a must: the other sessions are left out, here like everywhere.
    private var hidesVersions: Bool {
        VersionPrefs.must(for: film) && VersionPrefs.pref(for: film) != "any" && !film.isFrench
    }

    private func dayChip(_ d: String, selected: Bool) -> some View {
        VStack(spacing: 3) {
            Text(d == D.today ? String(localized: "Today") : D.fmt(d, "EEE")).font(.caption2)
            Text(D.fmt(d, "d")).font(.headline)
        }
        .frame(minWidth: 50, minHeight: 54)
        .padding(.horizontal, 4)
        .background(selected ? Color.theme : Color.secondary.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
        .foregroundStyle(selected ? Color.white : Color.primary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(D.fmt(d, "EEEE d MMMM"))
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    private func row(_ r: CinemaListingRow) -> some View {
        let plan = store.plans[film.id]
        return VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    if r.mine { Image(systemName: "star.fill").font(.caption2).foregroundStyle(Color.otw) }
                    Text(r.cinema)
                        .font(.subheadline.weight(r.mine ? .bold : .semibold))
                        .foregroundStyle(r.mine ? Color.otw : Color.primary)
                }
                if let a = store.cinema(named: r.cinema)?.address, !a.isEmpty {
                    Text(a).font(.caption).foregroundStyle(.secondary)
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 8)], alignment: .leading, spacing: 8) {
                ForEach(r.sessions) { s in
                    Button {
                        clashAsk = store.requestPlan(film, day: r.day, time: s.time, cinemaName: r.cinema)
                    } label: {
                        TimeChip(time: s.time,
                                 selected: plan.map { $0.ok == true && $0.d == r.day && $0.t == s.time && store.sameCinema($0.cn, r.cinema) } ?? false,
                                 version: s.version,
                                 clash: !store.clashes(film.id, day: r.day, time: s.time, cinema: r.cinema).isEmpty)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
