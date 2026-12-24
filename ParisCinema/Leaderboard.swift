import SwiftUI

// MARK: - Points and the Sloth Cinema leaderboard (film of the day)

/// Points for one film of the day: the fewer tries, the more points.
///   found in 1 try: 100, each extra try −10 (20 at least)
///   a clue −20, a second one −20 more, the synopsis −20 more (10 at least once found)
///   found on the day itself: +10
///   gave up: 0
enum GuessPoints {
    static func of(_ g: GuessGame, day: String) -> Int {
        guard g.won == true, g.with == nil else { return 0 }
        var p = max(20, 100 - 10 * (g.tries - 1))
        p = max(10, p - 20 * (g.help ?? 0))
        if g.ended == day { p += 10 }
        return p
    }
}

struct LeaderPlayer: Identifiable, Hashable {
    let id: String
    let name: String
    let animal: String
    /// Film day ("2026-12-09") → points.
    let scores: [String: Int]
}

struct Standing: Identifiable, Hashable {
    let player: LeaderPlayer
    let points: Int
    let games: Int
    let rank: Int
    var id: String { player.id }
}

/// How you did in a month or a year: rank, best rank, places won or lost.
struct LeaderRecap {
    let rank: Int
    let players: Int
    let points: Int
    let bestRank: Int
    let bestDay: String?
    /// Your final rank the period before (last month, last year).
    let previousRank: Int?
    /// Days (months for a year) spent at the top.
    let daysFirst: Int
    var isFirst: Bool { rank == 1 }
}

@Observable @MainActor
final class Leaderboard {
    static let shared = Leaderboard()

    private(set) var players: [LeaderPlayer] = []
    private(set) var lastSync: Date?
    var problem: String?

    static let joinedKey = "leaderboardJoined"
    static let nameKey = "leaderboardName"
    var joined: Bool { demoJoined || UserDefaults.standard.bool(forKey: Self.joinedKey) }
    /// Demo mode counts you in without saving it.
    private var demoJoined = false
    var myId: String? { Community.shared.myId }

    // MARK: Sync

    /// Reads everyone, at most every 2 minutes unless forced.
    func refresh(force: Bool = false) async {
        #if DEBUG
        // SLOTH_DEMO_LEADERBOARD=1: made-up players around you, to check the screens without the server
        if ProcessInfo.processInfo.environment["SLOTH_DEMO_LEADERBOARD"] == "1" { demo(); return }
        #endif
        guard FirebaseConfig.isSet else { return }
        if !force, let d = lastSync, Date().timeIntervalSince(d) < 120 { return }
        guard let all = await Community.shared.players() else {
            problem = String(localized: "Couldn't reach the leaderboard. It'll update next time.")
            return
        }
        problem = nil
        lastSync = Date()
        players = all.compactMap { uid, v in
            guard let d = v as? [String: Any] else { return nil }
            let s = (d["s"] as? [String: Any] ?? [:]).compactMapValues { ($0 as? NSNumber)?.intValue }
            let name = (d["n"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return LeaderPlayer(id: uid, name: name, animal: d["a"] as? String ?? Animal.sloth, scores: s)
        }
    }

    /// Sends your points (every film of the day you finished), name and animal.
    func upload() async {
        guard FirebaseConfig.isSet, UserDefaults.standard.bool(forKey: Self.joinedKey) else { await refresh(); return }
        let g = Guess.shared
        var s: [String: Int] = [:]
        for (day, game) in g.games where game.finished && game.with == nil { s[day] = GuessPoints.of(game, day: day) }
        let d = UserDefaults.standard
        let name = String((d.string(forKey: Self.nameKey) ?? d.string(forKey: "userName") ?? "").prefix(24))
        let doc: [String: Any] = ["n": name, "a": d.string(forKey: "animal") ?? Animal.sloth, "s": s,
                                  "ts": Int(Date().timeIntervalSince1970 * 1000)]
        if await Community.shared.putPlayer(doc) { await refresh(force: true) }
    }

    func join(name: String) async {
        UserDefaults.standard.set(name, forKey: Self.nameKey)
        UserDefaults.standard.set(true, forKey: Self.joinedKey)
        await upload()
    }

    func leave() async {
        UserDefaults.standard.set(false, forKey: Self.joinedKey)
        await Community.shared.deletePlayer()
        await refresh(force: true)
    }

    #if DEBUG
    private func demo() {
        demoJoined = true
        var mine: [String: Int] = [:]
        for (day, g) in Guess.shared.games where g.finished { mine[day] = GuessPoints.of(g, day: day) }
        let names = [("Camille", "🦊"), ("Léo", "🐼"), ("Inès", "🦉"), ("Hugo", "🐯"), ("Manon", "🐸"), ("", "🐙"), ("Jules", "🦁")]
        var out = [LeaderPlayer(id: myId ?? "me", name: UserDefaults.standard.string(forKey: Self.nameKey) ?? "Me",
                                animal: UserDefaults.standard.string(forKey: "animal") ?? Animal.sloth, scores: mine)]
        for (i, n) in names.enumerated() {
            var s: [String: Int] = [:]
            var day = "2026-10-20"
            var k = i * 7 + 3
            while day <= D.today {
                k = (k * 31 + 17) % 101
                if k % 3 != 0 { s[day] = [110, 90, 80, 70, 60, 40, 0, 100, 50][k % 9] }
                day = D.addDays(day, 1)
            }
            out.append(LeaderPlayer(id: "demo\(i)", name: n.0, animal: n.1, scores: s))
        }
        players = out
        lastSync = Date()
    }
    #endif

    // MARK: Standings

    /// The ranking for days starting with `prefix` ("2026-12", "2026"), counting days up to `asOf`.
    /// Same points, same rank; fewer games played goes first (a better average).
    func standings(_ prefix: String, asOf: String = D.today) -> [Standing] {
        let rows = players.compactMap { p -> (LeaderPlayer, Int, Int)? in
            let days = p.scores.filter { $0.key.hasPrefix(prefix) && $0.key <= asOf }
            guard !days.isEmpty else { return nil }
            return (p, days.values.reduce(0, +), days.count)
        }
        .sorted { a, b in
            a.1 != b.1 ? a.1 > b.1 : (a.2 != b.2 ? a.2 < b.2 : a.0.name.localizedCompare(b.0.name) == .orderedAscending)
        }
        var out: [Standing] = []
        for (i, r) in rows.enumerated() {
            let rank = (i > 0 && rows[i - 1].1 == r.1 && rows[i - 1].2 == r.2) ? out[i - 1].rank : i + 1
            out.append(Standing(player: r.0, points: r.1, games: r.2, rank: rank))
        }
        return out
    }

    /// Places won (+) or lost (−) since yesterday in this ranking; nil for a newcomer or on the first day.
    func movement(_ id: String, prefix: String) -> Int? {
        let yesterday = D.addDays(D.today, -1)
        guard yesterday.hasPrefix(prefix) else { return nil }
        guard let before = standings(prefix, asOf: yesterday).first(where: { $0.id == id })?.rank,
              let now = standings(prefix).first(where: { $0.id == id })?.rank else { return nil }
        return before - now
    }

    /// Who leads the month (👑) and the year (🏆).
    func leader(_ prefix: String) -> String? {
        guard let top = standings(prefix).first, top.points > 0 else { return nil }
        // A shared first place: no crown
        return standings(prefix).filter { $0.rank == 1 }.count == 1 ? top.id : nil
    }

    var monthLeader: String? { leader(String(D.today.prefix(7))) }
    var yearLeader: String? { leader(String(D.today.prefix(4))) }
    var iLeadMonth: Bool { joined && myId != nil && monthLeader == myId }
    var iLeadYear: Bool { joined && myId != nil && yearLeader == myId }

    /// Last month's winner.
    var lastMonthChampion: Standing? {
        let first = String(D.today.prefix(7)) + "-01"
        let prev = String(D.addDays(first, -1).prefix(7))
        let s = standings(prev, asOf: prev + "-31")
        guard let top = s.first, top.points > 0, s.filter({ $0.rank == 1 }).count == 1 else { return nil }
        return top
    }

    /// Your month or year: rank, best rank and when, places won since the period before, days at the top.
    func recap(_ prefix: String) -> LeaderRecap? {
        guard joined, let me = myId, prefix.count == 4 || prefix.count == 7 else { return nil }
        let isMonth = prefix.count == 7
        let first = isMonth ? prefix + "-01" : prefix + "-01-01"
        let last = isMonth ? String(D.addDays(String(D.addDays(first, 32).prefix(7)) + "-01", -1)) : prefix + "-12-31"
        let end = min(last, D.today)
        guard end >= first else { return nil }
        let final = standings(prefix, asOf: end)
        guard let mine = final.first(where: { $0.id == me }) else { return nil }
        var best = mine.rank, bestDay: String? = end, daysFirst = 0
        var day = first
        while day <= end {
            if let r = standings(prefix, asOf: day).first(where: { $0.id == me })?.rank {
                if r < best || (r == best && bestDay == end) { best = r; bestDay = day }
                if r == 1 { daysFirst += 1 }
            }
            day = D.addDays(day, 1)
        }
        let prevPrefix = isMonth ? String(D.addDays(first, -1).prefix(7)) : String((Int(prefix) ?? 2026) - 1)
        let prevEnd = isMonth ? D.addDays(first, -1) : prevPrefix + "-12-31"
        let prev = standings(prevPrefix, asOf: prevEnd).first { $0.id == me }?.rank
        return LeaderRecap(rank: mine.rank, players: final.count, points: mine.points, bestRank: best,
                           bestDay: bestDay, previousRank: prev, daysFirst: daysFirst)
    }
}

// MARK: - Views

/// An animal with its honours: a crown for the month's leader, a trophy in its paws for the year's.
struct HonouredAnimal: View {
    let emoji: String
    var size: CGFloat = 28
    var crown = false
    var trophy = false
    /// What it wears on the stage. A crown leaves no room for a hat.
    var outfit: Outfit? = nil

    var body: some View {
        Group {
            if let o = outfit, !(crown && o.spot == .head && o != .flower && o != .bow) {
                DressedAnimal(size: size, outfit: o, emoji: emoji)
            } else {
                Text(emoji).font(.system(size: size))
            }
        }
            .overlay(alignment: .top) {
                if crown {
                    Text("👑").font(.system(size: size * 0.55)).rotationEffect(.degrees(-14))
                        .offset(x: -size * 0.08, y: -size * 0.42)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if trophy {
                    Text("🏆").font(.system(size: size * 0.5)).offset(x: size * 0.2, y: size * 0.05)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(crown && trophy ? String(localized: "Leader of the month and of the year")
                                     : crown ? String(localized: "Leader of the month")
                                     : trophy ? String(localized: "Leader of the year") : ""))
    }
}

/// ▲ 3 in green, ▼ 2 in red, – when nothing moved, NEW for a newcomer.
struct RankMove: View {
    let move: Int?
    var isNew = false

    var body: some View {
        Group {
            if let m = move, m > 0 {
                Label("\(m)", systemImage: "arrowtriangle.up.fill").foregroundStyle(.green)
                    .accessibilityLabel(String(localized: "Up \(m)"))
            } else if let m = move, m < 0 {
                Label("\(-m)", systemImage: "arrowtriangle.down.fill").foregroundStyle(.red)
                    .accessibilityLabel(String(localized: "Down \(-m)"))
            } else if isNew {
                Text("NEW").foregroundStyle(.blue)
            } else {
                Text("–").foregroundStyle(.secondary).accessibilityLabel(String(localized: "No change"))
            }
        }
        .font(.caption2.weight(.bold).monospacedDigit())
        .labelStyle(CompactLabel())
    }
}

private struct CompactLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 2) { configuration.icon.imageScale(.small); configuration.title }
    }
}

struct LeaderboardView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var period = 0   // 0 month, 1 year, 2 all time
    @State private var nameField = ""
    @State private var showHow = false
    @AppStorage(Leaderboard.joinedKey) private var joined = false
    @AppStorage("animal") private var animal = Animal.sloth

    private var lb: Leaderboard { Leaderboard.shared }
    private var prefix: String { period == 0 ? String(D.today.prefix(7)) : period == 1 ? String(D.today.prefix(4)) : "" }

    var body: some View {
        let rows = lb.standings(prefix)
        let me = lb.myId
        NavigationStack {
            List {
                Section {
                    Picker("Period", selection: $period) {
                        Text(D.fmtCap(D.today, "MMMM")).tag(0)
                        Text(String(D.today.prefix(4))).tag(1)
                        Text("All time").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                if !FirebaseConfig.isSet || !CommunityCache.sharing {
                    Section {
                        Text("The leaderboard needs \"Share my ratings, anonymously\" on in Settings.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                } else if !joined && !lb.joined {
                    joinCard
                } else if let mine = rows.first(where: { $0.id == me }) {
                    myCard(mine, rows: rows)
                }
                if period == 0, let champ = lb.lastMonthChampion {
                    Section {
                        HStack(spacing: 12) {
                            HonouredAnimal(emoji: champ.player.animal, size: 30, crown: true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Champion of \(D.fmt(D.addDays(String(D.today.prefix(7)) + "-01", -1), "MMMM"))")
                                    .font(.caption).foregroundStyle(.secondary)
                                Text(display(champ.player)).font(.headline)
                            }
                            Spacer()
                            Text("\(champ.points) pts").font(.subheadline.weight(.bold).monospacedDigit())
                        }
                    }
                }
                Section {
                    if rows.isEmpty {
                        Text(lb.lastSync == nil ? lb.problem ?? String(localized: "Loading…") : String(localized: "No points yet for this period. Play today's film to open the ranking!"))
                            .foregroundStyle(.secondary)
                    }
                    ForEach(rows) { r in row(r, isMe: r.id == me) }
                } header: {
                    Text(lb.lastSync == nil ? String(localized: "Players") : rows.count == 1 ? String(localized: "1 player") : String(localized: "\(rows.count) players"))
                } footer: {
                    if let p = lb.problem, lb.lastSync != nil { Text(p) }
                }
                Section {
                    NavigationLink { TournamentsView(embedded: true) } label: {
                        Label("Private tournaments", systemImage: "trophy")
                    }
                } footer: {
                    Text("Your own ranking between two dates, for the people you invite.")
                }
                Section {
                    DisclosureGroup("How points work", isExpanded: $showHow) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Found on the 1st try: 100 points, then 10 fewer for each extra try (20 at least).")
                            Text("Each clue costs 20 points, the synopsis 20 more.")
                            Text("Found on the day itself: +10 points. Giving up: 0.")
                            Text("👑 leads the month, 🏆 leads the year. The arrows show places won or lost since yesterday.")
                        }
                        .font(.footnote).foregroundStyle(.secondary)
                    }
                    if joined {
                        Button("Leave the leaderboard", role: .destructive) { Task { await lb.leave() } }
                    }
                }
            }
            .navigationTitle("Leaderboard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .refreshable { await lb.refresh(force: true) }
            .task { await lb.refresh() }
        }
    }

    private func display(_ p: LeaderPlayer) -> String {
        p.name.isEmpty ? String(localized: "Anonymous \(p.animal)") : p.name
    }

    private func row(_ r: Standing, isMe: Bool) -> some View {
        let move = period == 2 ? nil : lb.movement(r.id, prefix: prefix)
        let isNew = period != 2 && move == nil && D.addDays(D.today, -1).hasPrefix(prefix)
            && lb.standings(prefix, asOf: D.addDays(D.today, -1)).first(where: { $0.id == r.id }) == nil
        return HStack(spacing: 10) {
            VStack(spacing: 2) {
                Text(r.rank <= 3 ? ["🥇", "🥈", "🥉"][r.rank - 1] : "\(r.rank)")
                    .font(r.rank <= 3 ? .title3 : .headline.monospacedDigit())
                if period != 2 { RankMove(move: move, isNew: isNew) }
            }
            .frame(width: 40)
            HonouredAnimal(emoji: r.player.animal, size: 28,
                           crown: r.id == lb.monthLeader, trophy: r.id == lb.yearLeader)
                .frame(width: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(display(r.player) + (isMe ? String(localized: " (you)") : ""))
                    .font(.subheadline.weight(isMe ? .bold : .semibold)).lineLimit(1)
                Text(r.games == 1 ? String(localized: "1 film") : String(localized: "\(r.games) films"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(r.points)").font(.headline.monospacedDigit())
            Text("pts").font(.caption).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
        .listRowBackground(isMe ? Color.theme.opacity(0.15) : nil)
        .accessibilityElement(children: .combine)
    }

    private func myCard(_ mine: Standing, rows: [Standing]) -> some View {
        let above = rows.last { $0.rank < mine.rank }
        let move = period == 2 ? nil : lb.movement(mine.id, prefix: prefix)
        return Section {
            HStack(spacing: 14) {
                HonouredAnimal(emoji: animal, size: 44, crown: lb.iLeadMonth, trophy: lb.iLeadYear)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("#\(mine.rank)").font(.system(size: 34, weight: .black, design: .rounded))
                        Text("of \(rows.count)").font(.subheadline).foregroundStyle(.secondary)
                        if period != 2 { RankMove(move: move).font(.subheadline) }
                    }
                    Text("\(mine.points) points").font(.subheadline.weight(.semibold))
                    if let above {
                        Text("\(above.points - mine.points + 1) points to pass \(display(above.player))")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("You're in the lead. Hold on!").font(.caption.weight(.semibold)).foregroundStyle(.green)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var joinCard: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Text("Join the leaderboard").font(.headline)
                Text("Your name, your animal and your points become visible to other Sloth Cinema players. Nothing else.")
                    .font(.subheadline).foregroundStyle(.secondary)
                TextField("Name shown to others", text: $nameField)
                    .textFieldStyle(.roundedBorder)
                    .onAppear {
                        if nameField.isEmpty { nameField = UserDefaults.standard.string(forKey: "userName") ?? "" }
                    }
                Button {
                    Task { await lb.join(name: nameField.trimmingCharacters(in: .whitespaces)) }
                } label: {
                    Label("Join with \(animal)", systemImage: "trophy").labelStyle(.titleAndIcon).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.vertical, 4)
        }
    }
}

/// Toolbar button for the leaderboard, with your crown when you lead.
struct LeaderboardButton: View {
    @State private var show = false

    var body: some View {
        Button { show = true } label: { Image(systemName: "trophy") }
            .accessibilityLabel("Leaderboard")
            .sheet(isPresented: $show) { LeaderboardView() }
    }
}

/// Recap block for the month or year story: rank, arrows against the period before, best rank, time at the top.
struct LeaderStoryBlock: View {
    let prefix: String

    var body: some View {
        if let r = Leaderboard.shared.recap(prefix) {
            let isMonth = prefix.count == 7
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    Text(r.isFirst ? (isMonth ? "👑" : "🏆") : "🏅").font(.system(size: 30))
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("#\(r.rank)").font(.system(size: 30, weight: .black, design: .rounded))
                            Text("of \(r.players)").font(.system(size: 15, weight: .semibold)).opacity(0.75)
                        }
                        Text("\(r.points) points").font(.system(size: 14, weight: .semibold)).opacity(0.85)
                    }
                    if let prev = r.previousRank {
                        let m = prev - r.rank
                        VStack(spacing: 0) {
                            Image(systemName: m > 0 ? "arrowtriangle.up.fill" : m < 0 ? "arrowtriangle.down.fill" : "equal")
                                .foregroundStyle(m > 0 ? Color.green : m < 0 ? Color.red : Color.white.opacity(0.7))
                            Text(m == 0 ? "=" : "\(abs(m))").font(.system(size: 13, weight: .bold))
                        }
                        .padding(.leading, 6)
                    }
                }
                Group {
                    if let prev = r.previousRank {
                        let m = prev - r.rank
                        Text(m > 0 ? String(localized: "\(m) places gained since #\(prev)")
                             : m < 0 ? String(localized: "\(-m) places lost since #\(prev)")
                             : String(localized: "Same rank as before: #\(prev)"))
                    }
                    if r.bestRank < r.rank, let d = r.bestDay {
                        Text("Best position: #\(r.bestRank) on \(D.fmt(d, "d MMMM"))")
                    }
                    if r.daysFirst > 0 {
                        Text(r.daysFirst == 1 ? String(localized: "1 day at the top") : String(localized: "\(r.daysFirst) days at the top"))
                    }
                }
                .font(.system(size: 13, weight: .medium)).opacity(0.85)
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
        }
    }
}
