import SwiftUI

// MARK: - Watched again
// A film keeps its first viewing in its SeenEntry (date, cinema, time, people, at home or not) and every later
// one in `ag`. The rating is the film's, the latest you gave. My films lists each viewing on its own day.

/// One more time you watched a film.
struct Viewing: Codable, Hashable {
    var d: String          // day
    var hm: Bool?          // at home (true) or at the cinema (false)
    var cn: String?        // cinema
    var tm: String?        // session time, HH:mm
    var w: [String]?       // who you went with
}

extension Store {
    /// Every viewing of a film, the first one first.
    func viewings(_ id: String) -> [Viewing] {
        guard let s = seen[id] else { return [] }
        let first = Viewing(d: s.d, hm: atHome(id), cn: s.cn, tm: s.tm, w: s.w)
        return [first] + (s.ag ?? []).sorted { ($0.d, $0.tm ?? "") < ($1.d, $1.tm ?? "") }
    }

    /// The day you last watched it.
    func lastViewed(_ id: String) -> String? { viewings(id).last?.d }

    func addViewing(_ id: String, _ v: Viewing) {
        guard var s = seen[id] else { return }
        var list = s.ag ?? []
        // The same day and place twice is a slip, not a rewatch
        guard !(s.d == v.d && (s.hm ?? false) == (v.hm ?? false)), !list.contains(where: { $0.d == v.d && $0.hm == v.hm }) else { return }
        list.append(v)
        s.ag = list
        seen[id] = s
        saveUser()
    }

    func removeViewing(_ id: String, _ v: Viewing) {
        guard var s = seen[id], var list = s.ag else { return }
        list.removeAll { $0 == v }
        s.ag = list.isEmpty ? nil : list
        seen[id] = s
        saveUser()
    }

    /// How many films you watched again, and how many times in all, between two days.
    func rewatchCount(from: String, to: String) -> Int {
        seen.values.reduce(0) { n, s in n + (s.ag ?? []).filter { $0.d >= from && $0.d <= to }.count }
    }
}

/// "Watched again": the day, at the cinema or at home, which cinema and who with.
struct WatchedAgainSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let film: Film
    @State private var day = Date()
    @State private var home = true
    @State private var cinema = ""
    @State private var people: [String] = []

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        PosterTile(title: film.title, cat: film.category, width: 50, url: film.poster, year: film.year, orig: film.orig)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(film.title).font(.headline)
                            Text(store.viewings(film.id).count == 1 ? String(localized: "Seen once so far")
                                 : String(localized: "Seen \(store.viewings(film.id).count) times so far")).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Section {
                    DatePicker("Watched on", selection: $day, in: ...Date(), displayedComponents: .date)
                        .environment(\.timeZone, D.paris)
                    Picker("Where", selection: $home) {
                        Label("At the cinema", systemImage: "film").tag(false)
                        Label("At home", systemImage: "sofa").tag(true)
                    }
                    .pickerStyle(.segmented)
                    if !home {
                        Picker("Cinema", selection: $cinema) {
                            Text("Not set").tag("")
                            ForEach(store.allCinemas.map(\.name).sorted { a, b in
                                let ma = store.isPreferred(a), mb = store.isPreferred(b)
                                return ma != mb ? ma : a.localizedCaseInsensitiveCompare(b) == .orderedAscending
                            }, id: \.self) { Text($0).tag($0) }
                        }
                    }
                    CompanionPicker(selected: $people)
                }
                Section {} footer: {
                    Text("Your first viewing stays as it was. Change your rating on the film's page: it's the film's, the latest you gave.")
                }
            }
            .navigationTitle("Watched again")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        store.addViewing(film.id, Viewing(d: D.str(day), hm: home, cn: home ? nil : cinema.nilIfEmpty, tm: nil,
                                                          w: people.isEmpty ? nil : people))
                        dismiss()
                    }
                }
            }
            .onAppear { home = !store.inCinemasNow(film) }
        }
    }
}

/// On a watched film's page: the times you watched it again, and the button to add one.
struct RewatchRows: View {
    @Environment(Store.self) private var store
    let film: Film
    @State private var adding = false

    var body: some View {
        let again = Array(store.viewings(film.id).dropFirst())
        ForEach(again, id: \.self) { v in
            HStack(spacing: 10) {
                Image(systemName: v.hm == true ? "sofa.fill" : "film").foregroundStyle(Color.themeInk).frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "Watched again, \(D.fmt(v.d, "d MMM yyyy"))"))
                    Text([v.hm == true ? String(localized: "At home") : (v.cn ?? String(localized: "At the cinema")),
                          (v.w ?? []).joined(separator: ", ").nilIfEmpty].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .swipeActions {
                Button(role: .destructive) { store.removeViewing(film.id, v) } label: { Label("Remove", systemImage: "xmark") }
            }
        }
        Button { adding = true } label: {
            Label(again.isEmpty ? String(localized: "Watched it again")
                  : String(localized: "Watched it again (seen \(again.count + 1) times)"), systemImage: "arrow.counterclockwise")
        }
        .sheet(isPresented: $adding) { WatchedAgainSheet(film: film).environment(store) }
    }
}
