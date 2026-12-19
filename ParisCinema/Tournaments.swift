import SwiftUI

// MARK: - Private tournaments: anyone makes one, for the film of the day (between two dates) or a César or
// Oscars ballot, invites whoever they like, and only those invited see the standings. When one ends, its final
// standings are kept on the phone for the monthly and yearly recaps, and can be shared as a picture.

struct TournamentMember: Codable, Identifiable, Hashable {
    let id: String
    var name: String
    var animal: String
}

struct Tournament: Codable, Identifiable, Hashable {
    let id: String
    let owner: String
    let name: String
    /// "guess", or a ceremony key ("cesar-2027").
    let game: String
    let from: String
    let to: String
    let code: String
    var members: [TournamentMember]
    var invited: [String]
    /// Film of the day: member id → day → points.
    var scores: [String: [String: Int]]
    /// Awards: member id → ballot as JSON.
    var ballots: [String: String]

    var isGuess: Bool { game == "guess" }
    @MainActor var ceremony: Ceremony? { isGuess ? nil : Awards.shared.ceremony(game) }
    @MainActor var isMine: Bool { owner == Community.shared.myId }

    /// "Film of the day · 1–31 December", "César 2027".
    @MainActor var gameName: String {
        if let c = ceremony { return c.name }
        return String(localized: "Film of the day") + " · " + Tournament.span(from, to)
    }

    static func span(_ from: String, _ to: String) -> String {
        if from.prefix(7) == to.prefix(7) { return D.fmt(from, "d") + "–" + D.fmt(to, "d MMMM") }
        return D.fmt(from, "d MMM") + " – " + D.fmt(to, "d MMM yyyy")
    }

    var started: Bool { D.today >= from }

    /// Over: the last day has passed (film of the day), or every winner is in, or the day after the night.
    @MainActor var over: Bool {
        if let c = ceremony {
            let s = c.score([:])
            return (s.total > 0 && c.winnersKnown == s.total) || D.today > D.addDays(c.date ?? to, 1)
        }
        return D.today > to
    }
}

/// One line of a tournament's standings.
struct TournamentStanding: Identifiable, Hashable {
    let member: TournamentMember
    let rank: Int
    /// Points (film of the day) or winners guessed right (awards).
    let score: Int
    /// Films played, or prizes picked.
    let played: Int
    /// Awards: hearts that won.
    let hearts: Int
    var id: String { member.id }
}

/// A finished tournament, kept on the phone for the recaps.
struct TournamentResult: Codable, Identifiable, Hashable {
    struct Place: Codable, Hashable {
        let name: String
        let animal: String
        let score: Int
        let rank: Int
        let isMe: Bool
    }
    let id: String
    let name: String
    let game: String
    let gameName: String
    let from: String
    let to: String
    let players: Int
    let myRank: Int?
    let myScore: Int?
    /// Everyone, best first.
    let places: [Place]
    let ended: String

    var isGuess: Bool { game == "guess" }
    var unit: String { isGuess ? String(localized: "pts") : String(localized: "right") }
    var winner: Place? { places.first }
}

/// An invitation you received, waiting for yes or no.
struct TournamentInvite: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let from: String
    let animal: String
    /// Set for an invite link (the code lets you in).
    var code: String?
}

@Observable @MainActor
final class Tournaments {
    static let shared = Tournaments()
    static let web = FriendsHub.web + "t.html"

    @ObservationIgnored private let d = UserDefaults.standard

    /// Tournaments you're in (or own), as last read.
    var list: [Tournament] = [] { didSet { save(list, "tournaments") } }
    var invites: [TournamentInvite] = [] { didSet { save(invites, "tournamentInvites") } }
    /// Finished tournaments, newest last: kept for good, even if the tournament is deleted later.
    var results: [TournamentResult] = [] { didSet { save(results, "tournamentResults") } }
    /// An invite link just opened, asking before joining.
    var linkInvite: TournamentInvite?
    var problem: String?
    var busy = false
    @ObservationIgnored private var lastRead: Date?

    init() {
        list = load("tournaments") ?? []
        invites = load("tournamentInvites") ?? []
        results = load("tournamentResults") ?? []
    }

    var myId: String? { Community.shared.myId }
    var ongoing: [Tournament] { list.filter { !$0.over }.sorted { $0.to < $1.to } }
    var finished: [Tournament] { list.filter(\.over).sorted { $0.to > $1.to } }

    private var me: TournamentMember {
        let hub = FriendsHub.shared
        let lb = d.string(forKey: Leaderboard.nameKey) ?? ""
        let n = hub.myName.isEmpty ? lb : hub.myName
        return TournamentMember(id: myId ?? "me", name: String(n.prefix(24)), animal: hub.myAnimal)
    }

    #if DEBUG
    private var demo: Bool { ProcessInfo.processInfo.environment["SLOTH_DEMO_LEADERBOARD"] == "1" }
    #else
    private let demo = false
    #endif

    // MARK: Names

    /// The key that keeps names unique: "Les Cinéphiles" and "les cinephiles " are the same name.
    static func fold(_ name: String) -> String {
        let f = name.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil).lowercased()
        var out = "", dash = false
        for ch in f {
            if ch.isASCII && (ch.isLetter || ch.isNumber) { out.append(ch); dash = false }
            else if !dash && !out.isEmpty { out.append("-"); dash = true }
        }
        if out.hasSuffix("-") { out.removeLast() }
        return String(out.prefix(60))
    }

    /// The name offered when you make one: "Ben's cup · December", "Ben's cup · César 2027".
    func defaultName(game: String, from: String) -> String {
        let what = game == "guess" ? D.fmtCap(from, "MMMM yyyy") : (Awards.shared.ceremony(game)?.name ?? "")
        let cup = me.name.isEmpty ? String(localized: "\(me.animal) cup") : String(localized: "\(me.name)'s cup")
        return String((cup + " · " + what).prefix(40))
    }

    // MARK: Making one

    enum CreateError: Error { case taken, offline, empty }

    /// Makes a tournament with you in it. With `autoNumber` (you kept the name offered), a taken name gets " 2", " 3"…
    func create(name: String, game: String, from: String, to: String, autoNumber: Bool) async -> Result<Tournament, CreateError> {
        let base = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        guard !Self.fold(base).isEmpty else { return .failure(.empty) }
        busy = true
        defer { busy = false }
        if !demo { guard await Community.shared.ensureId() != nil else { return .failure(.offline) } }
        for n in 1...(autoNumber ? 9 : 1) {
            let suffix = n == 1 ? "" : " \(n)"
            let title = String(base.prefix(40 - suffix.count)) + suffix
            let t = Tournament(id: Self.newId(), owner: me.id, name: title, game: game, from: from, to: to,
                               code: Self.newId(16), members: [me], invited: [], scores: [:], ballots: [:])
            if demo {
                if list.contains(where: { Self.fold($0.name) == Self.fold(title) }) { continue }
                list.append(withDemoPlayers(t))
                return .success(t)
            }
            let ms = Int(Date().timeIntervalSince1970 * 1000)
            let doc: [String: Any] = ["o": t.owner, "n": t.name, "g": game, "f": from, "t": to, "k": t.code, "ts": ms,
                                      "m": [t.owner: ["n": me.name, "a": me.animal, "ts": ms]]]
            if await Community.shared.write("", .patch, ["tournamentNames/" + Self.fold(title): t.id, "tournaments/" + t.id: doc]) {
                list.append(t)
                await pushMine(t)
                return .success(t)
            }
            // Refused: the name is taken (we're online, we just checked)
        }
        return .failure(.taken)
    }

    static func newId(_ n: Int = 14) -> String {
        let letters = Array("abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<n).map { _ in letters.randomElement()! })
    }

    // MARK: Inviting

    /// Lets these people in and leaves each a note in their mailbox.
    func invite(_ t: Tournament, _ people: [TournamentMember]) async -> Bool {
        let ids = people.map(\.id).filter { (demo || Community.validId($0)) && $0 != myId }
        guard !ids.isEmpty else { return true }
        if demo { update(t.id) { $0.invited += ids }; return true }
        var patch: [String: Any] = [:]
        for id in ids { patch[id] = true }
        guard await Community.shared.write("tournaments/\(t.id)/i", .patch, patch) else {
            problem = String(localized: "Couldn't send the invitations. Check your connection and try again.")
            return false
        }
        update(t.id) { $0.invited = Array(Set($0.invited + ids)) }
        for id in ids {
            _ = await Community.shared.sendMail(to: id, ["k": "t", "t": t.id, "m": t.name, "n": me.name, "a": me.animal])
        }
        return true
    }

    /// https://…/t.html#t=<id>&k=<code>&n=<name>: anyone who opens it can join.
    func link(_ t: Tournament) -> URL? {
        URL(string: Self.web + "#t=\(t.id)&k=\(t.code)&n=\(FriendsHub.enc(t.name))&a=\(FriendsHub.enc(me.animal))")
    }

    /// An invite link opened in the app, or its slothcinema://tournament?… form: nil when it isn't one,
    /// else the tournament to show ("" when the link asks first, or is broken).
    func open(_ url: URL) -> String? {
        let items: [URLQueryItem]
        if url.scheme?.lowercased() == Store.inviteScheme, url.host?.lowercased() == "tournament" {
            items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        } else if url.absoluteString.hasPrefix(Self.web) {
            var c = URLComponents()
            c.percentEncodedQuery = url.fragment(percentEncoded: true)
            items = c.queryItems ?? []
        } else {
            return nil
        }
        func value(_ k: String) -> String { items.first { $0.name == k }?.value ?? "" }
        let id = value("t"), code = value("k")
        guard (12...24).contains(id.count), (10...24).contains(code.count),
              (id + code).allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return "" }
        if list.contains(where: { $0.id == id }) { return id }
        linkInvite = TournamentInvite(id: id, name: String(value("n").prefix(40)), from: "", animal: String(value("a").prefix(8)), code: code)
        return ""
    }

    // MARK: Answering

    func accept(_ inv: TournamentInvite) async -> Bool {
        busy = true
        defer { busy = false }
        if demo {
            invites.removeAll { $0.id == inv.id }
            list.append(withDemoPlayers(Tournament(id: inv.id, owner: "demo0", name: inv.name.isEmpty ? "Demo" : inv.name, game: "guess",
                                                   from: String(D.today.prefix(7)) + "-01", to: D.addDays(D.today, 10),
                                                   code: "demo", members: [me], invited: [], scores: [:], ballots: [:])))
            return true
        }
        guard let uid = await Community.shared.ensureId() else { return false }
        var patch: [String: Any] = ["m/" + uid: ["n": me.name, "a": me.animal, "ts": Int(Date().timeIntervalSince1970 * 1000)]]
        if let k = inv.code { patch["i/" + uid] = k }
        guard await Community.shared.write("tournaments/" + inv.id, .patch, patch) else {
            problem = String(localized: "Couldn't join: the tournament may have been deleted, or you're offline.")
            return false
        }
        invites.removeAll { $0.id == inv.id }
        await refresh(force: true, only: inv.id)
        if let t = list.first(where: { $0.id == inv.id }) { await pushMine(t) }
        return true
    }

    func decline(_ inv: TournamentInvite) async {
        invites.removeAll { $0.id == inv.id }
        guard !demo, inv.code == nil, let uid = myId else { return }
        _ = await Community.shared.write("tournaments/\(inv.id)/i/\(uid)", .delete)
    }

    func leave(_ t: Tournament) async {
        list.removeAll { $0.id == t.id }
        guard !demo, let uid = myId else { return }
        _ = await Community.shared.write("tournaments/\(t.id)/m/\(uid)", .delete)
        _ = await Community.shared.write("tournaments/\(t.id)/i/\(uid)", .delete)
    }

    /// The owner deletes it for everyone (its result stays in each phone's recaps once it has ended).
    func delete(_ t: Tournament) async -> Bool {
        if !demo {
            guard await Community.shared.write("", .patch, ["tournamentNames/" + Self.fold(t.name): NSNull(), "tournaments/" + t.id: NSNull()]) else {
                problem = String(localized: "Couldn't delete it. Check your connection and try again.")
                return false
            }
        }
        list.removeAll { $0.id == t.id }
        return true
    }

    /// The owner takes someone out.
    func remove(_ t: Tournament, _ id: String) async {
        if !demo {
            _ = await Community.shared.write("tournaments/\(t.id)/m/\(id)", .delete)
            _ = await Community.shared.write("tournaments/\(t.id)/i/\(id)", .delete)
        }
        update(t.id) { $0.members.removeAll { $0.id == id }; $0.invited.removeAll { $0 == id }; $0.scores[id] = nil; $0.ballots[id] = nil }
    }

    // MARK: Mail

    /// A "t" note from your mailbox: someone invited you.
    func received(_ m: [String: Any], key: String) {
        guard let id = m["t"] as? String, (12...24).contains(id.count),
              !list.contains(where: { $0.id == id }), !invites.contains(where: { $0.id == id }) else { return }
        let name = String((m["m"] as? String ?? "").prefix(40))
        let from = String((m["n"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
        let who = from.isEmpty ? String(localized: "Someone") : from
        invites.append(TournamentInvite(id: id, name: name, from: from, animal: m["a"] as? String ?? Animal.sloth))
        Notifier.shared.notifyNow(id: "tournament-" + key, title: String(localized: "🏆 \(who) invited you to a tournament"),
                                  body: String(localized: "“\(name)”: join to see the standings and play along."),
                                  info: ["type": "tournaments"])
    }

    // MARK: Sync

    /// When the app opens and after a game or a pick: your scores out, everyone's in, and finished ones kept.
    func sync() async {
        await refresh()
        for t in ongoing { await pushMine(t) }
        archiveFinished()
    }

    /// Reads every tournament you're in, at most every minute unless forced.
    func refresh(force: Bool = false, only: String? = nil) async {
        // What has ended is kept before anything can be taken off the list
        archiveFinished()
        if demo { return }
        guard FirebaseConfig.isSet else { return }
        if !force, only == nil, let l = lastRead, Date().timeIntervalSince(l) < 60 { return }
        var ids = list.map(\.id)
        if let only, !ids.contains(only) { ids.append(only) }
        var failed = false
        for id in ids where only == nil || id == only {
            let j: [String: Any]
            switch await Community.shared.read("tournaments/" + id) {
            case .failed: failed = true; continue
            // Deleted, or you were taken out: it goes (a finished one stays in your results)
            case .refused: list.removeAll { $0.id == id }; continue
            case .data(let x): j = x
            }
            if j.isEmpty || (j["m"] as? [String: Any])?[myId ?? ""] == nil {
                list.removeAll { $0.id == id }
                continue
            }
            guard let t = Self.parse(id, j) else { continue }
            if let i = list.firstIndex(where: { $0.id == id }) { list[i] = t } else { list.append(t) }
        }
        lastRead = Date()
        problem = failed ? String(localized: "Couldn't reach some tournaments. Pull to try again.") : nil
        archiveFinished()
    }

    static func parse(_ id: String, _ j: [String: Any]) -> Tournament? {
        guard let o = j["o"] as? String, let n = j["n"] as? String, let g = j["g"] as? String,
              let f = j["f"] as? String, let to = j["t"] as? String else { return nil }
        let m = (j["m"] as? [String: Any] ?? [:]).compactMap { k, v -> TournamentMember? in
            guard let v = v as? [String: Any] else { return nil }
            return TournamentMember(id: k, name: (v["n"] as? String ?? "").trimmingCharacters(in: .whitespaces), animal: v["a"] as? String ?? Animal.sloth)
        }
        .sorted { a, b in a.id == o ? true : b.id == o ? false : a.name < b.name }
        let s = (j["s"] as? [String: Any] ?? [:]).compactMapValues { v -> [String: Int]? in
            (v as? [String: Any])?.compactMapValues { ($0 as? NSNumber)?.intValue }
        }
        let b = (j["b"] as? [String: Any] ?? [:]).compactMapValues { $0 as? String }
        let invited = (j["i"] as? [String: Any] ?? [:]).keys.filter { k in !m.contains { $0.id == k } }
        return Tournament(id: id, owner: o, name: n, game: g, from: f, to: to, code: j["k"] as? String ?? "",
                          members: m, invited: Array(invited), scores: s, ballots: b)
    }

    /// Sends your points for the tournament's days, or your ballot.
    func pushMine(_ t: Tournament) async {
        guard !t.over || D.today <= D.addDays(t.to, 2), let uid = myId else { return }
        if t.isGuess {
            var s: [String: Int] = [:]
            for (day, g) in Guess.shared.games where g.finished && g.with == nil && day >= t.from && day <= t.to {
                s[day] = GuessPoints.of(g, day: day)
            }
            guard s != t.scores[uid] ?? [:] else { return }
            let sent = demo ? true : await Community.shared.write("tournaments/\(t.id)/s/\(uid)", .put, s)
            if sent {
                update(t.id) { $0.scores[uid] = s }
            }
        } else if let c = t.ceremony {
            let b = Awards.shared.ballot(c)
            guard !b.isEmpty, let data = try? JSONEncoder().encode(b), let text = String(data: data, encoding: .utf8),
                  text != t.ballots[uid] else { return }
            let sent = demo ? true : await Community.shared.write("tournaments/\(t.id)/b/\(uid)", .put, text)
            if sent {
                update(t.id) { $0.ballots[uid] = text }
            }
        }
    }

    /// After a film of the day or a pick: send it to the tournaments it counts for.
    func pushSoon(game: String) {
        Task {
            for t in ongoing where t.game == game || (game == "guess" && t.isGuess) { await pushMine(t) }
        }
    }

    // MARK: Standings

    func standings(_ t: Tournament) -> [TournamentStanding] {
        var rows: [(TournamentMember, Int, Int, Int)] = []
        if let c = t.ceremony {
            for m in t.members {
                let b: Ballot = m.id == myId ? Awards.shared.ballot(c)
                    : (t.ballots[m.id]?.data(using: .utf8).flatMap { try? JSONDecoder().decode(Ballot.self, from: $0) } ?? [:])
                let s = c.score(b)
                rows.append((m, s.right, s.picked, s.heart))
            }
            rows.sort { a, b in
                a.1 != b.1 ? a.1 > b.1 : a.3 != b.3 ? a.3 > b.3 : a.2 != b.2 ? a.2 > b.2 : a.0.name.localizedCompare(b.0.name) == .orderedAscending
            }
        } else {
            for m in t.members {
                let s = t.scores[m.id] ?? [:]
                rows.append((m, s.values.reduce(0, +), s.count, 0))
            }
            rows.sort { a, b in
                a.1 != b.1 ? a.1 > b.1 : a.2 != b.2 ? a.2 < b.2 : a.0.name.localizedCompare(b.0.name) == .orderedAscending
            }
        }
        var out: [TournamentStanding] = []
        for (i, r) in rows.enumerated() {
            let prev = i > 0 ? rows[i - 1] : nil
            let tie = prev.map { $0.1 == r.1 && (t.isGuess ? $0.2 == r.2 : $0.3 == r.3) } ?? false
            out.append(TournamentStanding(member: r.0, rank: tie ? out[i - 1].rank : i + 1, score: r.1, played: r.2, hearts: r.3))
        }
        return out
    }

    func display(_ m: TournamentMember) -> String {
        if m.id == myId { return m.name.isEmpty ? String(localized: "You") : m.name }
        return m.name.isEmpty ? String(localized: "Anonymous \(m.animal)") : m.name
    }

    // MARK: The end

    /// Keeps the final standings of every tournament that has just ended, and says how you did.
    func archiveFinished() {
        for t in list where t.over && !results.contains(where: { $0.id == t.id }) {
            let rows = standings(t)
            guard !rows.isEmpty else { continue }
            let mine = rows.first { $0.id == myId }
            let places = rows.map { TournamentResult.Place(name: display($0.member), animal: $0.member.animal, score: $0.score,
                                                          rank: $0.rank, isMe: $0.id == myId) }
            let ended = t.ceremony?.date ?? t.to
            results.append(TournamentResult(id: t.id, name: t.name, game: t.game, gameName: t.gameName, from: t.from, to: t.to,
                                            players: rows.count, myRank: mine?.rank, myScore: mine?.score, places: places, ended: ended))
            if let mine, rows.count > 1 {
                let title = mine.rank == 1 ? String(localized: "🏆 You won “\(t.name)”!")
                    : String(localized: "🏁 “\(t.name)” is over: you finished \(mine.rank) of \(rows.count)")
                Notifier.shared.notifyNow(id: "tournament-end-" + t.id, title: title,
                                          body: String(localized: "See the final standings and share them."),
                                          info: ["type": "tournaments", "value": t.id])
            }
        }
    }

    /// Tournaments that ended in a month ("2026-12") or a year ("2026").
    func results(in prefix: String) -> [TournamentResult] {
        results.filter { prefix.isEmpty || $0.ended.hasPrefix(prefix) }.sorted { $0.ended < $1.ended }
    }

    // MARK: Saving

    private func update(_ id: String, _ change: (inout Tournament) -> Void) {
        guard let i = list.firstIndex(where: { $0.id == id }) else { return }
        change(&list[i])
    }

    private func save<T: Encodable>(_ v: T, _ key: String) {
        if let data = try? JSONEncoder().encode(v), let s = String(data: data, encoding: .utf8) { d.set(s, forKey: key) }
    }

    private func load<T: Decodable>(_ key: String) -> T? {
        guard let s = d.string(forKey: key), let data = s.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    // MARK: Demo

    /// SLOTH_DEMO_LEADERBOARD=1: made-up players, nothing sent, to check the screens without the server.
    private func withDemoPlayers(_ t: Tournament) -> Tournament {
        var t = t
        guard demo else { return t }
        let names = [("Camille", "🦊"), ("Léo", "🐼"), ("Inès", "🦉"), ("Hugo", "🐯")]
        for (i, n) in names.enumerated() {
            let id = "demo\(i)"
            t.members.append(TournamentMember(id: id, name: n.0, animal: n.1))
            var s: [String: Int] = [:]
            var day = t.from, k = i * 7 + 3
            while day <= min(t.to, D.today) {
                k = (k * 31 + 17) % 101
                if k % 3 != 0 { s[day] = [110, 90, 80, 70, 60, 40, 0, 100, 50][k % 9] }
                day = D.addDays(day, 1)
            }
            t.scores[id] = s
        }
        return t
    }

    #if DEBUG
    /// A finished demo tournament, to see the end, the share picture and the recap page.
    func addFinishedDemo() {
        let first = String(D.addDays(String(D.today.prefix(7)) + "-01", -1).prefix(7)) + "-01"
        let last = D.addDays(String(D.today.prefix(7)) + "-01", -1)
        var t = withDemoPlayers(Tournament(id: Self.newId(), owner: me.id, name: defaultName(game: "guess", from: first), game: "guess",
                                           from: first, to: last, code: "demo", members: [me], invited: [], scores: [:], ballots: [:]))
        t.scores[me.id] = Dictionary(uniqueKeysWithValues: stride(from: 0, to: 20, by: 1).map { (D.addDays(first, $0), 90) })
        list.append(t)
        archiveFinished()
    }
    #endif
}
