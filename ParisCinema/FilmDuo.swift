import SwiftUI

// MARK: - Film of the day with friends (up to 9 players)
//
//   Together: one shared board. A guess from any of you counts, and once the film is found (or one of you
//   gives up) the day is done for everyone. A shared game earns no leaderboard points and stays out of the
//   Sloth Cinema rankings, so playing as a group is never a way to climb them.
//     Live: anyone guesses, any time. Turn by turn: one guess each in turn, starting with whoever the player
//     inviting chose; the order is worked out the same way on every phone (turnOrder). If the one chosen
//     to start doesn't join, the next in the order starts.
//   While the app is open, a film a friend adds to a shared board is announced: on the board itself when
//   it's on screen, otherwise with a notification (announce).
//   Race: you each play your own game of the same day (your real one, points included) and see the others'
//   tries live. Whoever finds it in fewer tries wins, then whoever used fewer clues, then whoever found it first.
//
//   Starting: no time limit. If everyone answers, it starts with whoever joined. Until then the players who
//   are in can keep waiting (close the page, come back later) or, once one friend is in, any of them can go
//   ahead without those who haven't answered. Whoever started it can also cancel. The first decision counts,
//   and the server takes no answer after it. A game nobody starts closes after a day.
//   Messages: everyone invited can write to the others, while waiting and while playing.
//   A closed app hears nothing until it's opened: "Tell them first" sends friends a message with a link before you start.
//   Every phone works this out by itself from what the server holds, so nobody has to be online to "start" it.
//
// On the server (database.rules.json):
//   duos/<id> = {o: who started it, p: {uid: true} the friends invited, d: day, m: "team" or "race",
//                ts: server time it was created (it can wait a day),
//                j: {uid: true joined / false said no} (until it starts),
//                v: {uid: true go ahead / false cancel} (one entry: the first decision),
//                c: {push key: {u, t: text, ts}} (the messages),
//                n/a: {uid: name / animal},
//                f: uid of who starts (together, turn by turn only),
//                g: {push key: {u, f: film id, ts}} (together; turn by turn the keys are t000, t001…, so a turn
//                can only be taken once), e: {w: false, u, ts} (together, gave up),
//                r: {uid: {t: tries, w: found, h: clues, at: when it ended}} (race)}
//   Only the people in it can read it. Each friend hears of it through a "d" note in their mailbox,
//   and every player through another one when someone finishes. While the app is open the mailbox
//   is read every 5 seconds; when it's closed, the server pushes the invitation (Push.swift, functions/index.js).

struct DuoRef: Codable, Identifiable, Hashable {
    let id: String
    let day: String
    /// "team" or "race".
    let mode: String
    /// Who started it.
    let owner: String
    /// Everyone else invited.
    let invited: [String]
    var names: [String: String]
    var animals: [String: String]
    var created: Date
    /// Together, turn by turn: who starts. nil when it's live.
    var first: String? = nil
    var isTeam: Bool { mode == "team" }
    var isTurns: Bool { isTeam && first != nil }
    var everyone: [String] { [owner] + invited }
}

struct DuoGuess: Hashable {
    let user: String
    let film: String
}

/// A film a friend just added, shown on the board for a few seconds.
struct DuoNews: Identifiable, Equatable {
    let id = UUID()
    let duo: String
    let film: GuessFilm?
    let title: String
    let body: String
    static func == (a: DuoNews, b: DuoNews) -> Bool { a.id == b.id }
}

/// A message between the players.
struct DuoMessage: Hashable, Identifiable {
    /// The server's key: in the order they were sent.
    let id: String
    let user: String
    let text: String
    let at: Date
    static let maxLength = 300
}

struct DuoRacer: Hashable {
    var tries = 0
    var won: Bool?
    var help = 0
    /// Counted up to 2, the most the database takes: the same on every phone, so all see the same winner.
    static func count(_ help: Int?) -> Int { min(2, help ?? 0) }
    var at: Double?
    var finished: Bool { won != nil }
}

/// A game with friends as last read from the server.
struct DuoState: Hashable {
    /// Together: every film tried, in order, each counted once.
    var guesses: [DuoGuess] = []
    /// Together: who gave up.
    var gaveUp: String?
    var racers: [String: DuoRacer] = [:]
    var names: [String: String] = [:]
    var animals: [String: String] = [:]
    /// Invited friends' answers: true joined, false said no.
    var answers: [String: Bool] = [:]
    /// The decision: true go ahead without those who didn't answer, false cancel.
    var votes: [String: Bool] = [:]
    var messages: [DuoMessage] = []
    /// When it was created, by the server's clock.
    var created: Date?

    /// Together: the guesses up to the one that found it.
    func board(answer: String) -> [DuoGuess] {
        if let i = guesses.firstIndex(where: { $0.film == answer }) { return Array(guesses[...i]) }
        return guesses
    }

    /// Together: true found, false gave up, nil still playing.
    func won(answer: String) -> Bool? {
        guesses.contains { $0.film == answer } ? true : (gaveUp != nil ? false : nil)
    }

    static func parse(_ j: [String: Any]) -> DuoState {
        var s = DuoState()
        s.names = (j["n"] as? [String: Any] ?? [:]).compactMapValues { $0 as? String }
        s.animals = (j["a"] as? [String: Any] ?? [:]).compactMapValues { $0 as? String }
        s.answers = (j["j"] as? [String: Any] ?? [:]).compactMapValues { $0 as? Bool }
        s.votes = (j["v"] as? [String: Any] ?? [:]).compactMapValues { $0 as? Bool }
        if let ts = (j["ts"] as? NSNumber)?.doubleValue { s.created = Date(timeIntervalSince1970: ts / 1000) }
        s.messages = (j["c"] as? [String: Any] ?? [:]).sorted { $0.key < $1.key }.compactMap { k, v in
            guard let d = v as? [String: Any], let u = d["u"] as? String, let t = d["t"] as? String else { return nil }
            return DuoMessage(id: k, user: u, text: String(t.prefix(DuoMessage.maxLength)),
                              at: Date(timeIntervalSince1970: ((d["ts"] as? NSNumber)?.doubleValue ?? 0) / 1000))
        }
        var seen = Set<String>()
        for (_, v) in (j["g"] as? [String: Any] ?? [:]).sorted(by: { $0.key < $1.key }) {
            guard let d = v as? [String: Any], let u = d["u"] as? String, let f = d["f"] as? String, !seen.contains(f) else { continue }
            seen.insert(f)
            s.guesses.append(DuoGuess(user: u, film: f))
        }
        if let e = j["e"] as? [String: Any], (e["w"] as? Bool) == false { s.gaveUp = e["u"] as? String ?? "" }
        for (u, v) in j["r"] as? [String: Any] ?? [:] {
            guard let d = v as? [String: Any] else { continue }
            s.racers[u] = DuoRacer(tries: (d["t"] as? NSNumber)?.intValue ?? 0, won: d["w"] as? Bool,
                                   help: (d["h"] as? NSNumber)?.intValue ?? 0, at: (d["at"] as? NSNumber)?.doubleValue)
        }
        return s
    }
}

/// Where a game with friends stands.
enum DuoPhase: Equatable {
    /// Not read yet.
    case loading
    /// Waiting for these friends to answer, for as long as the players who are in want.
    case lobby(missing: [String])
    /// On, with these players (who started it first).
    case started([String])
    /// Called off by this player; nil: nobody joined, or nobody started it within a day.
    case cancelled(by: String?)
}

@Observable @MainActor
final class FilmDuos {
    static let shared = FilmDuos()
    /// Friends you can invite to one game (9 players with you).
    static let maxFriends = 8
    /// A game nobody starts closes after this long (database.rules.json has the same).
    static let waitLimit: TimeInterval = 86_400

    var duos: [DuoRef] = [] { didSet { save() } }
    var states: [String: DuoState] = [:]
    var problem: String?
    /// Moves on every read while a screen watches: the phases depend on the time.
    var clock = Date()

    /// The film a friend just added to the board on screen.
    var news: DuoNews?
    /// The game together whose board is on screen.
    @ObservationIgnored var onBoard: String?
    /// Films already announced (or yours), by game: a game starts being followed when you start or join it.
    @ObservationIgnored private var known: [String: Set<String>] = [:] {
        didSet { if known != oldValue { UserDefaults.standard.set(known.mapValues { Array($0) }, forKey: knownKey) } }
    }
    @ObservationIgnored private let knownKey = "filmDuosKnown"
    /// The game whose waiting page is on screen, and the one whose messages are.
    @ObservationIgnored var onLobby: String?
    @ObservationIgnored var onChat: String?
    /// Games you're in that hadn't started when last read: you're told when they do.
    @ObservationIgnored private var awaiting = Set(UserDefaults.standard.stringArray(forKey: "filmDuosAwaiting") ?? []) {
        didSet { if awaiting != oldValue { UserDefaults.standard.set(Array(awaiting), forKey: "filmDuosAwaiting") } }
    }
    /// The last message you've read, and the last one you were told about, by game.
    private var readUpTo = UserDefaults.standard.dictionary(forKey: "filmDuosRead") as? [String: String] ?? [:] {
        didSet { if readUpTo != oldValue { UserDefaults.standard.set(readUpTo, forKey: "filmDuosRead") } }
    }
    @ObservationIgnored private var toldUpTo = UserDefaults.standard.dictionary(forKey: "filmDuosTold") as? [String: String] ?? [:] {
        didSet { if toldUpTo != oldValue { UserDefaults.standard.set(toldUpTo, forKey: "filmDuosTold") } }
    }

    @ObservationIgnored private var pushing: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private var raced = Set<String>()
    @ObservationIgnored private var named = Set<String>()
    @ObservationIgnored private let key = "filmDuos2"

    init() {
        if let s = UserDefaults.standard.string(forKey: key), let d = s.data(using: .utf8),
           let list = try? JSONDecoder().decode([DuoRef].self, from: d) {
            // Two months is plenty
            let oldest = D.addDays(D.today, -60)
            duos = list.filter { $0.day >= oldest }
        }
        let kept = Set(duos.map(\.id))
        known = (UserDefaults.standard.dictionary(forKey: knownKey) as? [String: [String]] ?? [:])
            .filter { kept.contains($0.key) }.mapValues { Set($0) }
        awaiting.formIntersection(kept)
        readUpTo = readUpTo.filter { kept.contains($0.key) }
        toldUpTo = toldUpTo.filter { kept.contains($0.key) }
        #if DEBUG
        if demo {
            duos = []
            for (id, name, animal) in Self.demoFriends where !FriendsHub.shared.friends.contains(where: { $0.id == id }) {
                FriendsHub.shared.friends.append(Friend(id: id, name: name, animal: animal, added: Date()))
            }
        }
        #endif
    }

    // MARK: Demo

    #if DEBUG
    /// SLOTH_DEMO_DUO=1: no server; made-up friends play along. Camille joins after 3 seconds and Léo after 6;
    /// Inès never answers (SLOTH_DEMO_DUO_ALL=1: she joins after 9), and whoever joined answers your messages.
    /// When Camille invited you, she goes ahead after 25 seconds with SLOTH_DEMO_DUO_GO=1, or cancels with SLOTH_DEMO_DUO_NO=1. SLOTH_DEMO_DUO_INVITE=race or team: Camille invites you,
    /// Léo and Inès 5 seconds after launch (SLOTH_DEMO_DUO_INVITE_AFTER: that many seconds);
    /// SLOTH_DEMO_DUO_TURNS=1: that invitation is turn by turn and Léo starts.
    var demo: Bool { env("SLOTH_DEMO_DUO") == "1" }
    private func env(_ k: String) -> String? { ProcessInfo.processInfo.environment[k] }
    static let demoFriends = [("demoFriendCamille01", "Camille", "🦊"), ("demoFriendLeo00001", "Léo", "🐻"),
                              ("demoFriendInes0001", "Inès", "🐼")]
    @ObservationIgnored private var demoTicks: [String: Int] = [:]
    @ObservationIgnored private var demoInvited = false
    @ObservationIgnored private let demoLaunch = Date()

    private func demoStep(_ ref: DuoRef) {
        let me = myId
        var s = states[ref.id] ?? DuoState(created: ref.created)
        let t = Date().timeIntervalSince(s.created ?? ref.created)
        for (i, b) in ref.invited.enumerated() where b != me && s.answers[b] == nil && s.votes.isEmpty {
            if b == "demoFriendInes0001" && env("SLOTH_DEMO_DUO_ALL") != "1" { continue }
            if t >= Double(3 * (i + 1)) { s.answers[b] = true }
        }
        if ref.owner != me, t >= 25, s.votes.isEmpty, s.answers.count < ref.invited.count {
            if env("SLOTH_DEMO_DUO_GO") == "1" { s.votes[ref.owner] = true }
            if env("SLOTH_DEMO_DUO_NO") == "1" { s.votes[ref.owner] = false }
        }
        if let last = s.messages.last, last.user == me, Date().timeIntervalSince(last.at) >= 3,
           let b = ref.everyone.first(where: { $0 != me && ($0 == ref.owner || s.answers[$0] == true) }) {
            s.messages.append(DuoMessage(id: demoKey(s), user: b, text: "OK, 2 min !", at: Date()))
        }
        states[ref.id] = s
        clock = Date()
        guard case .started(let players) = phase(ref), let answer = Guess.shared.answer(ref.day) else { return }
        let n = demoTicks[ref.id, default: 0] + 1
        demoTicks[ref.id] = n
        let bots = players.filter { $0 != me }
        guard n % 2 == 0, !bots.isEmpty else { return }
        if ref.isTeam {
            // In turn; the fourth of theirs is the film
            guard s.won(answer: answer.id) == nil else { return }
            if ref.isTurns, turn(ref) == me { return }
            let theirs = s.guesses.filter { $0.user != me }.count
            let film = theirs >= 3 ? answer.id
                : Guess.shared.catalog?.films.filter { f in f.id != answer.id && !s.guesses.contains { $0.film == f.id } && f.p > 60 }.randomElement()?.id
            if let film { s.guesses.append(DuoGuess(user: turn(ref) ?? bots[theirs % bots.count], film: film)) }
        } else {
            // A try each every other tick: Inès finds it on her 3rd, Camille her 5th, Léo his 7th
            let goal = ["demoFriendInes0001": 3, "demoFriendCamille01": 5, "demoFriendLeo00001": 7]
            for b in bots {
                var r = s.racers[b] ?? DuoRacer()
                guard !r.finished else { continue }
                r.tries += 1
                if r.tries >= goal[b, default: 6] { r.won = true; r.at = Date().timeIntervalSince1970 * 1000 }
                s.racers[b] = r
            }
        }
        states[ref.id] = s
    }

    private func demoKey(_ s: DuoState) -> String { String(format: "-demo%05d", s.messages.count) }

    private func demoInvite() {
        guard !demoInvited, let mode = env("SLOTH_DEMO_DUO_INVITE"), mode == "race" || mode == "team", let me = myId,
              Date().timeIntervalSince(demoLaunch) >= Double(env("SLOTH_DEMO_DUO_INVITE_AFTER") ?? "") ?? 0 else { return }
        demoInvited = true
        // The latest day you haven't finished, so you can join
        let day = (0..<30).map { D.addDays(D.today, -$0) }.first { !Guess.shared.game($0).finished && Guess.shared.answer($0) != nil } ?? D.today
        let ref = DuoRef(id: "demoInvite" + UUID().uuidString.prefix(8), day: day, mode: mode, owner: "demoFriendCamille01",
                         invited: [me, "demoFriendLeo00001", "demoFriendInes0001"], names: [:], animals: [:], created: Date(),
                         first: mode == "team" && env("SLOTH_DEMO_DUO_TURNS") == "1" ? "demoFriendLeo00001" : nil)
        duos.append(ref)
        states[ref.id] = DuoState(created: ref.created)
        notifyInvite(ref, key: ref.id)
    }
    #endif

    private func save() {
        if let d = try? JSONEncoder().encode(duos), let s = String(data: d, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: key)
        }
    }

    var myId: String? {
        #if DEBUG
        if demo { return Community.shared.myId ?? "demoMe" }
        #endif
        return Community.shared.myId
    }

    func duos(_ day: String) -> [DuoRef] { duos.filter { $0.day == day }.sorted { $0.created < $1.created } }

    func state(_ ref: DuoRef) -> DuoState { states[ref.id] ?? DuoState() }

    // MARK: Who

    func name(_ uid: String, in ref: DuoRef) -> String {
        if uid == myId { return String(localized: "You") }
        if let f = FriendsHub.shared.friends.first(where: { $0.id == uid }) { return FriendsHub.shared.displayName(f) }
        let n = (states[ref.id]?.names[uid] ?? ref.names[uid] ?? "").trimmingCharacters(in: .whitespaces)
        return n.isEmpty ? String(localized: "A friend") : n
    }

    func animal(_ uid: String, in ref: DuoRef) -> String {
        if uid == myId { return FriendsHub.shared.myAnimal }
        if let f = FriendsHub.shared.friends.first(where: { $0.id == uid }) { return FriendsHub.shared.animal(f) }
        return states[ref.id]?.animals[uid] ?? ref.animals[uid] ?? Animal.sloth
    }

    /// "Camille, Léo and Inès", or "Camille, Léo and 4 others".
    func names(_ uids: [String], in ref: DuoRef) -> String {
        let list = uids.map { name($0, in: ref) }
        if list.count <= 3 { return ListFormatter.localizedString(byJoining: list) }
        return String(localized: "\(list[0]), \(list[1]) and \(list.count - 2) others")
    }

    /// Everyone you play with: once it's on, the other players; before, everyone else invited.
    func company(_ ref: DuoRef) -> String {
        let p = players(ref)
        return names((p.isEmpty ? ref.everyone : p).filter { $0 != myId }, in: ref)
    }

    // MARK: Phase

    func phase(_ ref: DuoRef) -> DuoPhase {
        guard let s = states[ref.id] else { return .loading }
        let joined = ref.invited.filter { s.answers[$0] == true }
        let pending = ref.invited.filter { s.answers[$0] == nil }
        let players = [ref.owner] + joined
        if pending.isEmpty { return joined.isEmpty ? .cancelled(by: nil) : .started(players) }
        if let no = players.first(where: { s.votes[$0] == false }) { return .cancelled(by: no) }
        // Someone went ahead, or it was already played (games from before there was no time limit)
        let begun = s.votes.values.contains(true) || !s.guesses.isEmpty || !s.racers.isEmpty || s.gaveUp != nil
        if begun { return joined.isEmpty ? .cancelled(by: nil) : .started(players) }
        if clock >= (s.created ?? ref.created).addingTimeInterval(Self.waitLimit) { return .cancelled(by: nil) }
        return .lobby(missing: pending)
    }

    /// The players once it's on, else nobody.
    func players(_ ref: DuoRef) -> [String] {
        if case .started(let p) = phase(ref) { return p }
        return []
    }

    func playing(_ ref: DuoRef) -> Bool { myId.map { players(ref).contains($0) } ?? false }

    /// The other players, once it's on.
    func others(_ ref: DuoRef) -> [String] { players(ref).filter { $0 != myId } }

    func deciding(_ ref: DuoRef) -> Bool {
        switch phase(ref) {
        case .loading, .lobby: return true
        default: return false
        }
    }

    /// You're in a race of that day that hasn't started yet: hold off playing.
    func waitingRace(_ day: String) -> Bool {
        guard let me = myId else { return false }
        return duos(day).contains { ref in
            !ref.isTeam && (ref.owner == me || state(ref).answers[me] == true) && deciding(ref)
        }
    }

    // MARK: Starting one

    /// Creates the game, then leaves each friend a note. nil when the server couldn't be reached.
    /// first: who starts, for a game together turn by turn (nil: live).
    func start(with friends: [Friend], mode: String, day: String, first: String? = nil) async -> DuoRef? {
        let hub = FriendsHub.shared
        let picked = Array(friends.prefix(Self.maxFriends))
        guard !picked.isEmpty else { return nil }
        var names: [String: String] = [:], animals: [String: String] = [:]
        for f in picked {
            names[f.id] = hub.displayName(f)
            animals[f.id] = hub.animal(f)
        }
        #if DEBUG
        if demo {
            let ref = DuoRef(id: "demo" + UUID().uuidString.prefix(12), day: day, mode: mode, owner: myId ?? "demoMe",
                             invited: picked.map(\.id), names: names, animals: animals, created: Date(), first: first)
            duos.append(ref)
            known[ref.id] = []
            awaiting.insert(ref.id)
            states[ref.id] = DuoState(created: ref.created)
            clock = Date()
            return ref
        }
        #endif
        guard let me = await Community.shared.ensureId() else { problem = String(localized: "Couldn't reach Sloth Cinema. Check your connection."); return nil }
        let id = String((0..<16).map { _ in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789".randomElement()! })
        // Names as each friend calls themself, for the others who don't know them
        var docNames: [String: String] = [me: hub.myName], docAnimals: [String: String] = [me: hub.myAnimal]
        for f in picked {
            let n = f.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !n.isEmpty { docNames[f.id] = String(n.prefix(24)) }
            docAnimals[f.id] = String(f.animal.prefix(16))
        }
        // You may only have got your id just now: then "you" is whoever isn't one of the friends picked
        let starter = mode == "team" ? first.map { f in picked.contains { $0.id == f } ? f : me } : nil
        var doc: [String: Any] = ["o": me, "p": Dictionary(uniqueKeysWithValues: picked.map { ($0.id, true) }), "d": day, "m": mode,
                                  "n": docNames, "a": docAnimals, "ts": [".sv": "timestamp"]]
        if let starter { doc["f"] = starter }
        guard await Community.shared.write("duos/" + id, .put, doc) else {
            problem = String(localized: "Couldn't reach Sloth Cinema. Check your connection.")
            return nil
        }
        problem = nil
        let ref = DuoRef(id: id, day: day, mode: mode, owner: me, invited: picked.map(\.id), names: names, animals: animals, created: Date(), first: starter)
        duos.append(ref)
        known[id] = []
        awaiting.insert(id)
        named.insert(id)
        await refresh(ref)
        for f in picked {
            _ = await Community.shared.sendMail(to: f.id, ["k": "d", "d": id, "m": mode, "c": picked.count,
                                                           "n": hub.myName, "a": hub.myAnimal])
        }
        return ref
    }

    /// An invited friend: in, or not this time. false when it couldn't be sent (too late, or no connection).
    func answer(_ ref: DuoRef, join: Bool) async -> Bool {
        guard let me = myId else { return false }
        if join, known[ref.id] == nil { known[ref.id] = [] }
        #if DEBUG
        if demo { states[ref.id, default: DuoState(created: ref.created)].answers[me] = join; if join { awaiting.insert(ref.id) }; clock = Date(); return true }
        #endif
        guard await Community.shared.write("duos/\(ref.id)/j/\(me)", .put, join) else {
            problem = String(localized: "Couldn't send your answer: it may be too late.")
            await refresh(ref)
            return false
        }
        problem = nil
        states[ref.id, default: DuoState(created: ref.created)].answers[me] = join
        if join { awaiting.insert(ref.id) }
        await refresh(ref)
        return true
    }

    /// Go ahead without those who haven't answered (true), or cancel the game (false). The first decision counts.
    func decide(_ ref: DuoRef, go: Bool) async -> Bool {
        guard let me = myId else { return false }
        #if DEBUG
        if demo { states[ref.id, default: DuoState(created: ref.created)].votes[me] = go; clock = Date(); return true }
        #endif
        guard await Community.shared.write("duos/\(ref.id)/v/\(me)", .put, go) else {
            // Refused when someone decided first, or the last friend has just answered: then there's nothing left to say
            await refresh(ref)
            clock = Date()
            problem = deciding(ref) ? String(localized: "That didn't go through. Check your connection and try again.") : nil
            return !deciding(ref)
        }
        problem = nil
        states[ref.id, default: DuoState(created: ref.created)].votes[me] = go
        await refresh(ref)
        return true
    }

    // MARK: Mailbox

    /// While the app is open: the mailbox every 5 seconds, so invitations and messages arrive quickly.
    func listen() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(5))
            #if DEBUG
            if demo { demoInvite(); await follow(); continue }
            #endif
            guard UIApplication.shared.applicationState == .active, FirebaseConfig.isSet else { continue }
            if !FriendsHub.shared.friends.isEmpty { await FriendsHub.shared.checkMail() }
            await follow()
        }
    }

    /// The games you're in that are waiting or still on, so a start, a film a friend adds or a message
    /// is announced wherever you are in the app. The page on screen reads its own.
    private func follow() async {
        for ref in duos where follows(ref) && ref.id != onBoard && ref.id != onLobby && ref.id != onChat {
            await refresh(ref)
            clock = Date()
            settle(ref)
        }
    }

    private func follows(_ ref: DuoRef) -> Bool {
        let age = Date().timeIntervalSince(ref.created)
        guard age < 7 * 86_400 else { return false }
        if awaiting.contains(ref.id) { return true }
        guard age < (ref.isTeam ? 7 : 2) * 86_400 else { return false }
        guard states[ref.id] != nil else { return true }
        if deciding(ref) { return canWrite(ref) }
        guard playing(ref) else { return false }
        // Over: its messages for a day
        if age < 86_400 { return true }
        if ref.isTeam { return Guess.shared.answer(ref.day).map { state(ref).won(answer: $0.id) == nil } ?? false }
        return !raceOver(ref)
    }

    /// A game you were waiting for has started, or was called off, while its page wasn't on screen.
    private func announceStart(_ ref: DuoRef) {
        guard awaiting.contains(ref.id), states[ref.id] != nil, !deciding(ref) else { return }
        awaiting.remove(ref.id)
        guard onLobby != ref.id else { return }
        let info = ["type": "duo", "value": ref.id]
        if playing(ref) {
            Notifier.shared.notifyNow(id: "duo-start-" + ref.id,
                                      title: ref.isTeam ? String(localized: "🤝 It's on!") : String(localized: "🏁 Your race is on!"),
                                      body: String(localized: "With \(company(ref)). Tap to play."), info: info)
        } else if case .cancelled(let by?) = phase(ref), by != myId {
            Notifier.shared.notifyNow(id: "duo-start-" + ref.id, title: String(localized: "Game cancelled"),
                                      body: String(localized: "\(name(by, in: ref)) cancelled the film of the day game."), info: info)
        }
    }

    // MARK: Messages

    /// You're invited and haven't said no.
    func canWrite(_ ref: DuoRef) -> Bool { myId.map { ref.everyone.contains($0) && state(ref).answers[$0] != false } ?? false }

    func unread(_ ref: DuoRef) -> Int {
        let last = readUpTo[ref.id] ?? ""
        return state(ref).messages.filter { $0.user != myId && $0.id > last }.count
    }

    func markRead(_ ref: DuoRef) {
        guard let last = state(ref).messages.last?.id, last > readUpTo[ref.id] ?? "" else { return }
        readUpTo[ref.id] = last
    }

    /// false when it couldn't be sent.
    func say(_ text: String, in ref: DuoRef) async -> Bool {
        let t = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(DuoMessage.maxLength))
        guard !t.isEmpty, let me = myId else { return false }
        #if DEBUG
        if demo {
            var s = state(ref)
            s.messages.append(DuoMessage(id: demoKey(s), user: me, text: t, at: Date()))
            states[ref.id] = s
            return true
        }
        #endif
        guard await Community.shared.post("duos/\(ref.id)/c", ["t": t, "ts": [".sv": "timestamp"]]) else { return false }
        await refresh(ref)
        return true
    }

    /// Messages from the others since last time, unless they're on screen.
    private func announceMessages(_ ref: DuoRef) {
        guard canWrite(ref), onChat != ref.id else { return }
        let last = max(readUpTo[ref.id] ?? "", toldUpTo[ref.id] ?? "")
        let fresh = state(ref).messages.filter { $0.user != myId && $0.id > last }
        guard let m = fresh.last else { return }
        toldUpTo[ref.id] = m.id
        Notifier.shared.notifyNow(id: "duo-chat-" + ref.id, title: "💬 " + name(m.user, in: ref), body: m.text,
                                  info: ["type": "duo", "value": ref.id])
    }

    /// Films friends added to a shared board since last time: on the board when it's on screen, otherwise
    /// a notification. Nothing once the game is over: that has its own.
    private func announce(_ ref: DuoRef) {
        guard ref.isTeam, let me = myId, let before = known[ref.id] else { return }
        let s = state(ref)
        let fresh = s.guesses.filter { !before.contains($0.film) }
        guard !fresh.isEmpty else { return }
        known[ref.id] = before.union(fresh.map(\.film))
        let theirs = fresh.filter { $0.user != me }
        guard let last = theirs.last, let answer = Guess.shared.answer(ref.day), s.won(answer: answer.id) == nil else { return }
        clock = Date()
        let film = Guess.shared.byId[last.film]
        let who = name(last.user, in: ref), what = film?.title ?? String(localized: "a film")
        let title = theirs.count == 1 ? String(localized: "🎬 \(who) tried \(what)")
                                      : String(localized: "🎬 \(theirs.count) new films on your board")
        var lines: [String] = []
        if theirs.count > 1 { lines.append(String(localized: "Latest: \(what), by \(who).")) }
        if let t = turn(ref) {
            lines.append(t == me ? String(localized: "It's your turn.") : String(localized: "Next: \(name(t, in: ref))."))
        } else {
            lines.append(String(localized: "Tries between you: \(s.guesses.count)."))
        }
        let body = lines.joined(separator: " ")
        if onBoard == ref.id {
            news = DuoNews(duo: ref.id, film: film, title: title, body: body)
        } else {
            // One per game: the latest replaces the one before
            Notifier.shared.notifyNow(id: "duo-film-" + ref.id, title: title, body: body, info: ["type": "duo", "value": ref.id])
        }
    }

    /// A "d" note: a friend invited you (m: "team" / "race"), or finished (m: "found" / "gaveup", s: tries).
    func received(_ m: [String: Any], key: String) async {
        guard let id = m["d"] as? String, (12...24).contains(id.count),
              let from = m["u"] as? String, Community.validId(from) else { return }
        let n = String((m["n"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
        let a = m["a"] as? String ?? Animal.sloth
        let kind = m["m"] as? String ?? ""
        if kind == "found" || kind == "gaveup" {
            guard let ref = duos.first(where: { $0.id == id }) else { return }
            await refresh(ref)
            clock = Date()
            let who = name(from, in: ref)
            let tries = (m["s"] as? NSNumber)?.intValue ?? 0
            let title: String, body: String
            if ref.isTeam {
                checkTeamEnd(ref)
                title = kind == "found" ? String(localized: "🎉 \(who) found your film together") : String(localized: "🏳️ \(who) gave up on your film together")
                body = kind == "found" ? String(localized: "Found in \(tries) tries between you. The day is done for all of you.")
                                       : String(localized: "Open it to see which film it was.")
            } else {
                let mineDone = Guess.shared.game(ref.day).finished
                title = kind == "found" ? String(localized: "🏁 \(who) found it in \(tries) tries") : String(localized: "🏳️ \(who) gave up")
                body = mineDone ? String(localized: "Open the film of the day to see the race.")
                    : (kind == "found" ? String(localized: "Your turn: can you do better?") : String(localized: "One less in the race: keep going."))
            }
            Notifier.shared.notifyNow(id: "duo-" + key, title: title, body: body, info: ["type": "duo", "value": id])
            return
        }
        guard kind == "team" || kind == "race", !duos.contains(where: { $0.id == id }), let me = myId else { return }
        // Only from the one who started it, to you, as the server has it
        guard case .data(let doc) = await Community.shared.read("duos/" + id), let day = doc["d"] as? String,
              let mode = doc["m"] as? String, mode == kind, doc["o"] as? String == from,
              let invited = doc["p"] as? [String: Any], invited[me] != nil else { return }
        let s = DuoState.parse(doc)
        var names = s.names, animals = s.animals
        if !n.isEmpty { names[from] = n }
        animals[from] = a
        let ref = DuoRef(id: id, day: day, mode: mode, owner: from, invited: invited.keys.sorted(),
                         names: names, animals: animals, created: s.created ?? Date(),
                         first: mode == "team" ? doc["f"] as? String : nil)
        duos.append(ref)
        states[id] = s
        clock = Date()
        FriendsHub.shared.add(from, name: n, animal: a, tell: false)
        // Too late to answer: it's on the day's page, without a ping. Already pushed (Push.swift): once is enough.
        guard deciding(ref), !(await Notifier.shared.wasPushed(key)) else { return }
        notifyInvite(ref, key: key)
    }

    private func notifyInvite(_ ref: DuoRef, key: String) {
        let who = name(ref.owner, in: ref)
        let more = ref.invited.count - 1
        let when = ref.day == D.today ? String(localized: "Today's film of the day") : String(localized: "Film of the day, \(D.fmtCap(ref.day, "d MMMM"))")
        let title: String
        if ref.isTeam {
            title = more > 0 ? String(localized: "🤝 \(who) wants to find the film with you and \(more) others")
                             : String(localized: "🤝 \(who) wants to find the film with you")
        } else {
            title = more > 0 ? String(localized: "🏁 \(who) challenges you and \(more) others to a race")
                             : String(localized: "🏁 \(who) challenges you to a race")
        }
        Notifier.shared.notifyNow(id: "duo-" + key, title: title,
                                  body: ref.isTurns ? String(localized: "\(when), turn by turn: tap to join.")
                                                    : String(localized: "\(when): tap to join."),
                                  info: ["type": "duo", "value": ref.id])
    }

    // MARK: Reading

    func refresh(_ ref: DuoRef) async {
        #if DEBUG
        if demo { demoStep(ref); announce(ref); announceStart(ref); announceMessages(ref); return }
        #endif
        guard case .data(let doc) = await Community.shared.read("duos/" + ref.id), !doc.isEmpty else { return }
        let s = DuoState.parse(doc)
        if states[ref.id] != s { states[ref.id] = s }
        announce(ref)
        announceStart(ref)
        announceMessages(ref)
        // Your name and animal as you set them, once, for the players who don't have you as a friend
        if let me = myId, !named.contains(ref.id) {
            named.insert(ref.id)
            let hub = FriendsHub.shared
            if s.names[me] != hub.myName { _ = await Community.shared.write("duos/\(ref.id)/n/\(me)", .put, hub.myName) }
            if s.animals[me] != hub.myAnimal { _ = await Community.shared.write("duos/\(ref.id)/a/\(me)", .put, hub.myAnimal) }
        }
    }

    /// What follows from the phase: once it's on, your race result goes up, a game together may be over.
    private func settle(_ ref: DuoRef) {
        guard playing(ref) else { return }
        if ref.isTeam {
            checkTeamEnd(ref)
        } else if !raced.contains(ref.id) {
            raced.insert(ref.id)
            Task { await pushRace(ref.day) }
        }
    }

    /// While a day's film of the day is open: its games with friends, every few seconds.
    func watch(_ day: String) async {
        guard !duos(day).isEmpty else { return }
        await pushRace(day)
        while !Task.isCancelled {
            for ref in duos(day) {
                if case .cancelled = phase(ref) { continue }
                await refresh(ref)
                clock = Date()
                settle(ref)
            }
            clock = Date()
            try? await Task.sleep(for: .seconds(duos(day).contains { deciding($0) } ? 1.5 : 4))
        }
    }

    /// While a game's own screen is open.
    func watch(_ ref: DuoRef) async {
        while !Task.isCancelled {
            await refresh(ref)
            clock = Date()
            settle(ref)
            try? await Task.sleep(for: .seconds(deciding(ref) ? 1.5 : 3))
        }
    }

    private func mailOthers(_ ref: DuoRef, _ doc: [String: Any]) async {
        let hub = FriendsHub.shared
        for uid in others(ref) {
            _ = await Community.shared.sendMail(to: uid, doc.merging(["k": "d", "d": ref.id, "n": hub.myName, "a": hub.myAnimal]) { a, _ in a })
        }
    }

    // MARK: Turn by turn

    /// The players in the order they guess: the one chosen to start, then the others by id, the same on every phone.
    func turnOrder(_ ref: DuoRef) -> [String] {
        guard ref.isTurns, let first = ref.first else { return [] }
        let playing = players(ref)
        return ([first] + ref.everyone.filter { $0 != first }.sorted()).filter { playing.contains($0) }
    }

    /// Whose turn it is; nil when the game is live, not on yet, or over.
    func turn(_ ref: DuoRef) -> String? {
        let order = turnOrder(ref), s = state(ref)
        guard !order.isEmpty, let answer = Guess.shared.answer(ref.day), s.won(answer: answer.id) == nil else { return nil }
        return order[s.guesses.count % order.count]
    }

    // MARK: Together

    /// Adds a guess to the shared board; true when it's the film.
    @discardableResult
    func guess(_ film: GuessFilm, in ref: DuoRef) async -> Bool {
        guard let me = myId, playing(ref), let answer = Guess.shared.answer(ref.day) else { return false }
        var s = state(ref)
        guard s.won(answer: answer.id) == nil, !s.guesses.contains(where: { $0.film == film.id }) else { return false }
        guard !ref.isTurns || turn(ref) == me else { return false }
        let before = s
        problem = nil
        s.guesses.append(DuoGuess(user: me, film: film.id))
        states[ref.id] = s
        let found = film.id == answer.id
        #if DEBUG
        if demo { checkTeamEnd(ref); return found }
        #endif
        if ref.isTurns {
            // The turn's own place on the board, which the server lets nobody write twice
            let place = String(format: "t%03d", before.guesses.count)
            guard await Community.shared.write("duos/\(ref.id)/g/\(place)", .put,
                                               ["u": me, "f": film.id, "ts": [".sv": "timestamp"]]) else {
                states[ref.id] = before
                await refresh(ref)
                // It may have arrived even so (only the answer got lost)
                if state(ref).guesses.contains(where: { $0.film == film.id }) {
                    checkTeamEnd(ref)
                    if found { await mailOthers(ref, ["m": "found", "s": min(state(ref).board(answer: answer.id).count, 50)]) }
                    return found
                }
                problem = String(localized: "Your guess didn't go through. Try again.")
                return false
            }
        } else {
            _ = await Community.shared.post("duos/\(ref.id)/g", ["f": film.id, "ts": [".sv": "timestamp"]])
        }
        await refresh(ref)
        checkTeamEnd(ref)
        if found {
            await mailOthers(ref, ["m": "found", "s": min(state(ref).board(answer: answer.id).count, 50)])
        }
        return found
    }

    func giveUp(_ ref: DuoRef) async {
        guard let me = myId, playing(ref) else { return }
        #if DEBUG
        if demo { states[ref.id, default: DuoState()].gaveUp = me; checkTeamEnd(ref); return }
        #endif
        _ = await Community.shared.write("duos/\(ref.id)/e", .put, ["w": false, "u": me, "ts": Int(Date().timeIntervalSince1970 * 1000)])
        await refresh(ref)
        checkTeamEnd(ref)
        await mailOthers(ref, ["m": "gaveup", "s": 0])
    }

    /// Once a game together is over, the day is done on your side too (unless you had already played it).
    func checkTeamEnd(_ ref: DuoRef) {
        guard ref.isTeam, playing(ref), let answer = Guess.shared.answer(ref.day) else { return }
        let s = state(ref)
        guard let won = s.won(answer: answer.id) else { return }
        Guess.shared.finishTogether(ref.day, guesses: s.board(answer: answer.id).map(\.film), won: won,
                                    with: names(others(ref), in: ref))
    }

    // MARK: Race

    /// Your game of a day changed: a moment later, tell everyone you race that day.
    func gameChanged(_ day: String) {
        guard duos.contains(where: { $0.day == day && !$0.isTeam }) else { return }
        pushing[day]?.cancel()
        pushing[day] = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await pushRace(day)
        }
    }

    /// r/<your id> = your tries, clues and result; a note to the others the moment you finish.
    func pushRace(_ day: String) async {
        guard let me = myId else { return }
        let g = Guess.shared.game(day)
        for ref in duos where ref.day == day && !ref.isTeam && playing(ref) {
            let prev = states[ref.id]?.racers[me]
            var mine = DuoRacer(tries: g.tries, won: g.won, help: DuoRacer.count(g.help), at: prev?.at)
            if prev == mine || (prev != nil && prev?.finished == true) { continue }
            #if DEBUG
            if demo {
                if mine.finished { mine.at = Date().timeIntervalSince1970 * 1000 }
                states[ref.id, default: DuoState()].racers[me] = mine
                continue
            }
            #endif
            var doc: [String: Any] = ["t": mine.tries, "h": mine.help]
            if let w = mine.won {
                doc["w"] = w
                doc["at"] = [".sv": "timestamp"]
            }
            guard await Community.shared.write("duos/\(ref.id)/r/\(me)", .put, doc) else { continue }
            if mine.finished { mine.at = Date().timeIntervalSince1970 * 1000 }
            states[ref.id, default: DuoState()].racers[me] = mine
            if mine.finished {
                await mailOthers(ref, ["m": mine.won == true ? "found" : "gaveup", "s": min(mine.tries, 50)])
            }
            await refresh(ref)
        }
    }

    struct RaceRow: Hashable {
        let user: String
        let racer: DuoRacer
    }

    func racer(_ uid: String, in ref: DuoRef) -> DuoRacer {
        if uid == myId {
            let g = Guess.shared.game(ref.day)
            return DuoRacer(tries: g.tries, won: g.won, help: DuoRacer.count(g.help), at: states[ref.id]?.racers[uid]?.at)
        }
        return states[ref.id]?.racers[uid] ?? DuoRacer()
    }

    /// Best first: found (fewest tries, then clues, then earliest), still playing, gave up.
    func ranking(_ ref: DuoRef) -> [RaceRow] {
        players(ref).map { RaceRow(user: $0, racer: racer($0, in: ref)) }.sorted { Self.better($0.racer, $1.racer) }
    }

    static func better(_ a: DuoRacer, _ b: DuoRacer) -> Bool {
        func rank(_ r: DuoRacer) -> Int { r.won == true ? 0 : (r.finished ? 2 : 1) }
        if rank(a) != rank(b) { return rank(a) < rank(b) }
        guard a.won == true else { return a.tries > b.tries }
        if a.tries != b.tries { return a.tries < b.tries }
        if a.help != b.help { return a.help < b.help }
        return (a.at ?? .infinity) < (b.at ?? .infinity)
    }

    /// Someone still playing could still do better than this finder.
    static func canBeat(_ u: DuoRacer, _ leader: DuoRacer) -> Bool {
        !u.finished && (u.tries + 1 < leader.tries || (u.tries + 1 == leader.tries && u.help < leader.help))
    }

    /// The winner, once nobody can catch them; nil while open, on a tie or when nobody found it.
    func winner(_ ref: DuoRef) -> String? {
        let rows = ranking(ref)
        guard let lead = rows.first, lead.racer.won == true else { return nil }
        for r in rows.dropFirst() {
            if r.racer.won == true, !Self.better(lead.racer, r.racer) { return nil }
            if Self.canBeat(r.racer, lead.racer) { return nil }
        }
        return lead.user
    }

    func raceOver(_ ref: DuoRef) -> Bool { !players(ref).isEmpty && ranking(ref).allSatisfy { $0.racer.finished } }

    func verdict(_ ref: DuoRef) -> String {
        let rows = ranking(ref)
        if let w = winner(ref) { return w == myId ? String(localized: "You win the race!") : String(localized: "\(name(w, in: ref)) wins the race.") }
        if raceOver(ref) { return rows.first?.racer.won == true ? String(localized: "It's a draw.") : String(localized: "Nobody found it.") }
        if let lead = rows.first, lead.racer.won == true {
            if lead.user == myId { return String(localized: "Found in \(lead.racer.tries)! Waiting for the others…") }
            return String(localized: "\(name(lead.user, in: ref)) found it in \(lead.racer.tries): find it in fewer to win.")
        }
        if racer(myId ?? "", in: ref).finished { return String(localized: "Waiting for the others…") }
        return String(localized: "Live: the fewest tries wins.")
    }
}

// MARK: - Screens

/// Film of the day toolbar: play the day with friends.
struct DuoButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) { Image(systemName: "person.2") }
            .accessibilityLabel("Play with friends")
    }
}

/// Choose friends and how to play.
struct FilmDuoStartView: View {
    let day: String
    let started: (DuoRef) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var mode = "race"
    @State private var picked: [String] = []
    @State private var sending = false
    /// Together: "live" or "turns".
    @State private var pace = "live"
    /// Turn by turn: the friend who starts, nil for you.
    @State private var first: String?

    private var hub: FriendsHub { FriendsHub.shared }
    private var duos: FilmDuos { FilmDuos.shared }

    private func busy(_ f: Friend) -> Bool {
        duos.duos(day).contains { ref in
            guard ref.mode == mode, ref.everyone.contains(f.id) else { return false }
            if case .cancelled = duos.phase(ref) { return false }
            return true
        }
    }

    var body: some View {
        let mine = Guess.shared.game(day)
        let raceBlocked = mode == "race" && !mine.guesses.isEmpty
        let teamBlocked = mode == "team" && mine.finished
        let full = picked.count >= FilmDuos.maxFriends
        NavigationStack {
            Form {
                Section {
                    Picker("How", selection: $mode) {
                        Text("🏁 Race").tag("race")
                        Text("🤝 Together").tag("team")
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text(mode == "race"
                         ? "Everyone plays their own game of the same film and sees the others' tries live. Fewer tries wins, then fewer clues, then whoever found it first. Your points count as usual."
                         : "One board for everyone: a guess from any of you counts. Once the film is found, the day is done for all of you. A game together earns no leaderboard points.")
                }
                if mode == "team" {
                    Section {
                        Picker("Pace", selection: $pace) {
                            Text("⚡️ Live").tag("live")
                            Text("🔁 Turn by turn").tag("turns")
                        }
                        .pickerStyle(.segmented)
                        if pace == "turns" {
                            Picker("Who starts", selection: $first) {
                                Text("\(hub.myAnimal) You").tag(String?.none)
                                ForEach(hub.friends.filter { picked.contains($0.id) }) { f in
                                    Text(verbatim: "\(hub.animal(f)) \(hub.displayName(f))").tag(String?.some(f.id))
                                }
                            }
                        }
                    } footer: {
                        Text(pace == "live"
                             ? "Anyone can guess at any time."
                             : "One guess each, in turn: the game waits for whoever's turn it is. Pick your friends below, then choose who starts.")
                    }
                }
                Section {
                    if hub.friends.isEmpty {
                        Text("No friends yet. Add some with the 👥 button on the Films page, then come back.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(hub.friends) { f in
                        let isBusy = busy(f)
                        let on = picked.contains(f.id)
                        Button {
                            if on { picked.removeAll { $0 == f.id } } else if !full { picked.append(f.id) }
                        } label: {
                            HStack(spacing: 12) {
                                Text(hub.animal(f)).font(.title2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(hub.displayName(f)).foregroundStyle(Color.primary)
                                    if isBusy {
                                        Text(mode == "race" ? "Already racing this day" : "Already playing this day together")
                                            .font(.caption).foregroundStyle(Color.secondary)
                                    }
                                }
                                Spacer()
                                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(on ? Color.themeInk : Color.secondary)
                            }
                        }
                        .disabled(isBusy || (full && !on))
                    }
                } header: {
                    Text(picked.isEmpty ? String(localized: "With") : String(localized: "With (\(picked.count))"))
                } footer: {
                    Text("Up to 8 friends. There's no time limit: wait for everyone, or go ahead without those who haven't answered.")
                }
                if !picked.isEmpty && !raceBlocked && !teamBlocked {
                    Section {
                        ShareLink(item: heads + "\n" + Guess.inviteURL(day).absoluteString) {
                            Label("Tell them first", systemImage: "message")
                        }
                    } footer: {
                        Text("If a friend doesn't have notifications on, they only see the invitation when they open Sloth Cinema.")
                    }
                }
                if raceBlocked {
                    Section {
                        Text("You've already started this film: a race needs a fresh start. Play it together instead, or race on another day.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                } else if teamBlocked {
                    Section {
                        Text("You've already finished this film. Pick a day you haven't played yet.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                if let p = duos.problem {
                    Section { Text(p).font(.footnote).foregroundStyle(.red) }
                }
            }
            .navigationTitle("Play with friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if sending { ProgressView() } else {
                        Button("Send") { send() }
                            .disabled(picked.isEmpty || raceBlocked || teamBlocked)
                    }
                }
            }
            .onChange(of: picked) { _, now in
                if let f = first, !now.contains(f) { first = nil }
            }
            .onChange(of: mode) { _, _ in
                picked.removeAll { id in hub.friends.first { $0.id == id }.map(busy) ?? true }
            }
        }
    }

    /// The message that gets your friends to open the app before you start. The link goes inside it: some apps drop a separate one.
    private var heads: String {
        mode == "race"
            ? String(localized: "🏁 Film of the day race? Open Sloth Cinema and wait for my invitation before you guess.")
            : String(localized: "🤝 Shall we find the film of the day together? Open Sloth Cinema and wait for my invitation.")
    }

    private func send() {
        let friends = picked.compactMap { id in hub.friends.first { $0.id == id } }
        guard !friends.isEmpty else { return }
        sending = true
        Task {
            let starter = mode == "team" && pace == "turns" ? first ?? duos.myId ?? "me" : nil
            let ref = await duos.start(with: friends, mode: mode, day: day, first: starter)
            sending = false
            if let ref {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                dismiss()
                started(ref)
            }
        }
    }
}

/// On a day's film of the day: your races (live) and games together.
struct FilmDuoStrip: View {
    let day: String
    let open: (DuoRef) -> Void
    @State private var chat: DuoRef?

    private var duos: FilmDuos { FilmDuos.shared }

    var body: some View {
        let list = duos.duos(day)
        if !list.isEmpty {
            VStack(spacing: 10) {
                ForEach(list) { ref in card(ref) }
            }
            .sheet(item: $chat) { DuoChatView(ref: $0).tint(Color.themeInk) }
        }
    }

    @ViewBuilder private func card(_ ref: DuoRef) -> some View {
        let title = ref.isTeam ? String(localized: "🤝 Together with \(duos.company(ref))") : String(localized: "🏁 Race with \(duos.company(ref))")
        switch duos.phase(ref) {
        case .loading:
            EmptyView()
        case .lobby:
            waiting(ref, title: title)
        case .cancelled:
            quiet(title, String(localized: "Cancelled"))
        case .started(let players):
            if !players.contains(duos.myId ?? "") {
                quiet(title, String(localized: "Started without you"))
            } else if ref.isTeam {
                team(ref, title: title)
            } else {
                race(ref, title: title)
            }
        }
    }

    private func waiting(_ ref: DuoRef, title: String) -> some View {
        let me = duos.myId ?? ""
        let invitedMe = ref.owner != me && duos.state(ref).answers[me] == nil
        let line: String
        if invitedMe {
            line = String(localized: "\(duos.name(ref.owner, in: ref)) invites you: tap to join")
        } else if case .lobby(let missing) = duos.phase(ref) {
            line = String(localized: "Waiting for \(duos.names(missing, in: ref))")
        } else {
            line = String(localized: "Waiting for everyone to join…")
        }
        let unread = duos.unread(ref)
        return Button { open(ref) } label: {
            HStack(spacing: 12) {
                ProgressView()
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.bold)).foregroundStyle(Color.primary).lineLimit(2)
                    Text(line).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if unread > 0 { DuoUnread(count: unread) }
                Text("Open").font(.subheadline.weight(.semibold))
                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(Color.yellow.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.yellow.opacity(0.4)))
        }
        .buttonStyle(.plain)
    }

    private func quiet(_ title: String, _ line: String) -> some View {
        HStack {
            Text(title).font(.caption.weight(.semibold)).lineLimit(1)
            Spacer()
            Text(line).font(.caption)
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func race(_ ref: DuoRef, title: String) -> some View {
        let rows = duos.ranking(ref)
        let winner = duos.winner(ref)
        let me = duos.myId
        return VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.bold))
            VStack(spacing: 4) {
                ForEach(Array(rows.enumerated()), id: \.element.user) { i, row in
                    HStack(spacing: 10) {
                        Text(winner == row.user ? "🏆" : (row.racer.won == true ? "\(i + 1)." : "·"))
                            .font(.subheadline.weight(.bold)).monospacedDigit().frame(width: 28)
                        Text(duos.animal(row.user, in: ref))
                        Text(duos.name(row.user, in: ref)).font(.subheadline.weight(row.user == me ? .bold : .regular)).lineLimit(1)
                        Spacer()
                        Text(status(row.racer)).font(.caption).foregroundStyle(.secondary).monospacedDigit()
                    }
                    .padding(.horizontal, 8).padding(.vertical, 6)
                    .background(winner == row.user ? Color.green.opacity(0.15)
                                : (row.user == me ? Color(.secondarySystemGroupedBackground) : Color.clear),
                                in: RoundedRectangle(cornerRadius: 10))
                }
            }
            let mineWon = winner == me
            Text(duos.verdict(ref))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(mineWon ? Color.green : (winner != nil ? Color.orange : Color.secondary))
            }
            .accessibilityElement(children: .combine)
            Button { chat = ref } label: {
                HStack(spacing: 6) {
                    Label("Messages", systemImage: "bubble.left.and.bubble.right")
                    if duos.unread(ref) > 0 { DuoUnread(count: duos.unread(ref)) }
                }
                .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.orange.opacity(0.3)))
    }

    private func status(_ r: DuoRacer) -> String {
        if r.won == true { return r.tries == 1 ? String(localized: "✅ 1 try") : String(localized: "✅ \(r.tries) tries") }
        if r.won == false { return String(localized: "🏳️ Gave up") }
        if r.tries == 0 { return String(localized: "Not started") }
        return r.tries == 1 ? String(localized: "1 try so far") : String(localized: "\(r.tries) tries so far")
    }

    private func team(_ ref: DuoRef, title: String) -> some View {
        let s = duos.state(ref)
        let answer = Guess.shared.answer(day)
        let won = answer.flatMap { s.won(answer: $0.id) }
        let count = answer.map { s.board(answer: $0.id).count } ?? s.guesses.count
        let turn = duos.turn(ref)
        return Button { open(ref) } label: {
            HStack(spacing: 12) {
                Text("🤝").font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.bold)).foregroundStyle(Color.primary).lineLimit(2)
                    Text(won == true ? String(localized: "Found together in \(count) tries")
                         : won == false ? String(localized: "Gave up")
                         : turn != nil ? (turn == duos.myId ? String(localized: "🔁 It's your turn") : String(localized: "🔁 Waiting for \(duos.name(turn ?? "", in: ref))"))
                         : count == 0 ? String(localized: "No guess yet: make the first one")
                         : String(localized: "\(count) guesses between you"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if duos.unread(ref) > 0 { DuoUnread(count: duos.unread(ref)) }
                Text(won == nil ? "Play it" : "See").font(.subheadline.weight(.semibold))
                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(Color.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.blue.opacity(0.3)))
        }
        .buttonStyle(.plain)
    }
}

/// A game with friends: who's in while it's being decided, then the shared board (together)
/// or straight to your own game (race).
struct FilmDuoScreen: View {
    let ref: DuoRef
    /// A race is on: go play that day.
    var play: (String) -> Void = { _ in }
    @Environment(\.dismiss) private var dismiss
    @State private var sending = false
    @State private var went = false
    @State private var chat = false
    @State private var confirmCancel = false

    private var duos: FilmDuos { FilmDuos.shared }

    var body: some View {
        let phase = duos.phase(ref)
        let me = duos.myId ?? ""
        NavigationStack {
            Group {
                if ref.isTeam, case .started(let players) = phase, players.contains(me) {
                    FilmDuoBoard(ref: ref)
                } else {
                    lobby(phase, me: me)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(ref.isTeam ? String(localized: "Together") : String(localized: "Race"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }.accessibilityLabel("Close")
                }
                if duos.canWrite(ref) {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { chat = true } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "bubble.left.and.bubble.right")
                                if duos.unread(ref) > 0 { DuoUnread(count: duos.unread(ref)) }
                            }
                        }
                        .accessibilityLabel("Messages")
                    }
                }
            }
            .task { await duos.watch(ref) }
            .onChange(of: phase, initial: true) { _, p in go(p) }
            .onAppear { duos.onLobby = ref.id; duos.problem = nil }
            .onDisappear { if duos.onLobby == ref.id { duos.onLobby = nil } }
            .sheet(isPresented: $chat) { DuoChatView(ref: ref).tint(Color.themeInk) }
            .confirmationDialog("Cancel the game?", isPresented: $confirmCancel, titleVisibility: .visible) {
                Button("Cancel the game", role: .destructive) { send { await duos.decide(ref, go: false) } }
                Button("Keep waiting", role: .cancel) {}
            } message: {
                Text("It's cancelled for everyone.")
            }
        }
    }

    /// A race that's on, with you in it: off to your game.
    private func go(_ p: DuoPhase) {
        guard !ref.isTeam, !went, case .started(let players) = p, let me = duos.myId, players.contains(me) else { return }
        went = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            chat = false
            dismiss()
            play(ref.day)
        }
    }

    private func lobby(_ phase: DuoPhase, me: String) -> some View {
        let s = duos.state(ref)
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(ref.day == D.today ? String(localized: "Today's film") : D.fmtCap(ref.day, "EEEE d MMMM yyyy"))
                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary).textCase(.uppercase)
                    Text(ref.isTeam ? String(localized: "🤝 Find it together") : String(localized: "🏁 Race"))
                        .font(.title2.weight(.bold))
                    Text(ref.owner == me ? String(localized: "You started it") : String(localized: "Started by \(duos.name(ref.owner, in: ref))"))
                        .font(.subheadline).foregroundStyle(.secondary)
                    if ref.isTurns, let first = ref.first {
                        Text(first == me ? String(localized: "🔁 Turn by turn: you start") : String(localized: "🔁 Turn by turn: \(duos.name(first, in: ref)) starts"))
                            .font(.subheadline.weight(.semibold))
                    }
                }
                banner(phase, me: me, s: s)
                VStack(spacing: 0) {
                    ForEach(ref.everyone, id: \.self) { uid in
                        row(uid, phase: phase, s: s)
                        if uid != ref.everyone.last { Divider().padding(.leading, 52) }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                actions(phase, me: me, s: s)
                if let p = duos.problem {
                    Text(p).font(.footnote).foregroundStyle(.red)
                }
            }
            .padding()
        }
    }

    @ViewBuilder private func banner(_ phase: DuoPhase, me: String, s: DuoState) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            switch phase {
            case .loading:
                ProgressView().frame(maxWidth: .infinity)
            case .lobby(let missing):
                if missing.contains(me) {
                    Label("\(duos.name(ref.owner, in: ref)) invites you", systemImage: "envelope.open").font(.headline)
                } else {
                    Label("Waiting for \(duos.names(missing, in: ref))", systemImage: "hourglass").font(.headline)
                }
                Text(s.answers.values.contains(true)
                     ? "There's no time limit. It starts once everyone has answered, or as soon as one of you goes ahead."
                     : "There's no time limit. Once a friend is in, you can go ahead without the others.")
                    .font(.footnote).foregroundStyle(.secondary)
            case .cancelled(let by):
                Text(by == nil ? (s.answers.values.contains(true) ? String(localized: "Closed: nobody started it within a day.")
                                                                  : String(localized: "Cancelled: nobody joined."))
                     : by == me ? String(localized: "You cancelled this game.")
                     : String(localized: "\(duos.name(by ?? "", in: ref)) cancelled this game."))
                    .font(.headline)
            case .started(let players):
                if players.contains(me) {
                    Text(ref.isTeam ? String(localized: "🤝 It's on!") : String(localized: "🏁 Go! Your game starts now."))
                        .font(.headline)
                } else {
                    Text(s.answers[me] == false ? String(localized: "You said no to this one.") : String(localized: "It started without you."))
                        .font(.headline)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.yellow.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
    }

    private func row(_ uid: String, phase: DuoPhase, s: DuoState) -> some View {
        let answered = uid == ref.owner ? true : s.answers[uid]
        let deciding: Bool = { if case .lobby = phase { return true }; return false }()
        let state: String
        switch answered {
        case true?: state = uid == ref.owner ? String(localized: "✅ Started it") : String(localized: "✅ In")
        case false?: state = String(localized: "❌ Not this time")
        case nil: state = deciding ? String(localized: "⏳ Waiting…") : String(localized: "💤 No answer")
        }
        return HStack(spacing: 12) {
            Text(duos.animal(uid, in: ref)).font(.title2).frame(width: 28)
            Text(duos.name(uid, in: ref)).fontWeight(uid == duos.myId ? .bold : .regular).lineLimit(1)
            Spacer()
            Text(state).font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
    }

    @ViewBuilder private func actions(_ phase: DuoPhase, me: String, s: DuoState) -> some View {
        let mine = Guess.shared.game(ref.day)
        switch phase {
        case .lobby where ref.invited.contains(me) && s.answers[me] == nil:
            let blocked = ref.isTeam ? mine.finished : !mine.guesses.isEmpty
            VStack(spacing: 10) {
                Button { send { await duos.answer(ref, join: true) } } label: {
                    Text("Join").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(blocked || sending)
                Button { send { await duos.answer(ref, join: false) } } label: {
                    Text("Not this time").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(sending)
                if blocked {
                    Text(ref.isTeam ? "You've already finished this film, so you can't play it together."
                                    : "You've already started this film, so you can't race on it.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        case .lobby(let missing) where ref.owner == me || s.answers[me] == true:
            VStack(spacing: 10) {
                if s.answers.values.contains(true) {
                    Button { send { await duos.decide(ref, go: true) } } label: {
                        Text("Go ahead without \(duos.names(missing, in: ref))")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                }
                Button { dismiss() } label: {
                    Label("Keep waiting", systemImage: "pause.fill").frame(maxWidth: .infinity).padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                Text("You can close this page: while the app is open, you're told when the game starts.")
                    .font(.footnote).foregroundStyle(.secondary)
                if ref.owner == me {
                    Button("Cancel the game", role: .destructive) { confirmCancel = true }.padding(.top, 4)
                }
            }
            .disabled(sending)
        case .cancelled, .started:
            if !duos.playing(ref) {
                Button { dismiss() } label: { Text("Close").frame(maxWidth: .infinity) }
                    .buttonStyle(.bordered)
            }
        default:
            EmptyView()
        }
    }

    private func send(_ work: @escaping () async -> Bool) {
        sending = true
        Task {
            if await work() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            sending = false
        }
    }
}

/// How many messages you haven't read.
struct DuoUnread: View {
    let count: Int
    var body: some View {
        Text(verbatim: "\(count)")
            .font(.caption2.weight(.bold)).monospacedDigit().foregroundStyle(.white)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(Color.red, in: Capsule())
            .accessibilityLabel("\(count) unread messages")
    }
}

/// The messages between the players of a game.
struct DuoChatView: View {
    let ref: DuoRef
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var sending = false
    @State private var failed = false
    @FocusState private var typing: Bool

    private var duos: FilmDuos { FilmDuos.shared }
    private var ready: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !sending }

    var body: some View {
        let messages = duos.state(ref).messages
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(messages) { bubble($0) }
                }
                .padding()
            }
            .defaultScrollAnchor(.bottom)
            .scrollDismissesKeyboard(.interactively)
            .overlay {
                if messages.isEmpty {
                    ContentUnavailableView("No messages yet", systemImage: "bubble.left.and.bubble.right",
                                           description: Text("Only the players invited to this game can read them."))
                }
            }
            .safeAreaInset(edge: .bottom) { composer }
            .navigationTitle("Messages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
        .onAppear { duos.onChat = ref.id; duos.markRead(ref) }
        .onDisappear { if duos.onChat == ref.id { duos.onChat = nil } }
        .onChange(of: messages.last?.id) { _, _ in duos.markRead(ref) }
        .task {
            while !Task.isCancelled {
                await duos.refresh(ref)
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    private func bubble(_ m: DuoMessage) -> some View {
        let mine = m.user == duos.myId
        return VStack(alignment: mine ? .trailing : .leading, spacing: 3) {
            if !mine {
                Text(verbatim: "\(duos.animal(m.user, in: ref)) \(duos.name(m.user, in: ref))")
                    .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }
            Text(verbatim: m.text)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(mine ? Color.themeInk.opacity(0.18) : Color(.secondarySystemFill), in: RoundedRectangle(cornerRadius: 16))
            Text(m.at, style: .time).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
        .padding(mine ? .leading : .trailing, 48)
        .accessibilityElement(children: .combine)
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 6) {
            if failed {
                Text("Your message wasn't sent. Try again.").font(.footnote).foregroundStyle(.red)
            }
            HStack(alignment: .bottom, spacing: 10) {
                TextField("Message", text: $text, axis: .vertical)
                    .lineLimit(1...4).focused($typing)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Color(.secondarySystemFill), in: RoundedRectangle(cornerRadius: 18))
                    .onChange(of: text) { _, t in
                        if t.count > DuoMessage.maxLength { text = String(t.prefix(DuoMessage.maxLength)) }
                    }
                Button { send() } label: { Image(systemName: "arrow.up.circle.fill").font(.title) }
                    .disabled(!ready).accessibilityLabel("Send")
            }
        }
        .padding(.horizontal).padding(.vertical, 8)
        .background(.bar)
    }

    private func send() {
        let t = text
        sending = true
        failed = false
        Task {
            let ok = await duos.say(t, in: ref)
            if ok { if text == t { text = "" } } else { failed = true }
            sending = false
        }
    }
}

/// The shared board of a game together.
struct FilmDuoBoard: View {
    let ref: DuoRef
    @State private var text = ""
    @State private var shake = 0
    @State private var confirmGiveUp = false
    @FocusState private var typing: Bool

    private var duos: FilmDuos { FilmDuos.shared }

    var body: some View {
        let s = duos.state(ref)
        let answer = Guess.shared.answer(ref.day)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(ref.day == D.today ? String(localized: "Today's film") : D.fmtCap(ref.day, "EEEE d MMMM yyyy"))
                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary).textCase(.uppercase)
                    Text("🤝 Together with \(duos.company(ref))").font(.title2.weight(.bold))
                    Text(ref.isTurns ? "One guess each, in turn. Find it between you in as few tries as you can."
                                     : "Every guess shows up on everyone's phone. Find it between you in as few tries as you can.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                if let answer {
                    let board = s.board(answer: answer.id)
                    let films = board.compactMap { Guess.shared.byId[$0.film] }
                    if let won = s.won(answer: answer.id) {
                        result(won: won, answer: answer, board: board, gaveUp: s.gaveUp)
                    } else {
                        let turn = duos.turn(ref)
                        if let turn { turns(turn) }
                        if turn == nil || turn == duos.myId {
                            GuessSearchBox(text: $text, excluding: board.map(\.film), nextTry: board.count + 1,
                                           shake: shake, typing: $typing) { submit($0) }
                        }
                        if let p = duos.problem {
                            Text(p).font(.footnote).foregroundStyle(.red)
                        }
                        if !films.isEmpty {
                            GuessKnowledgeCard(knowledge: GuessKnowledge(guesses: films, answer: answer,
                                                                         lastYear: Int(ref.day.prefix(4)) ?? 2026))
                        }
                    }
                    if !board.isEmpty {
                        Text("Your guesses, latest first").font(.headline).padding(.top, 4)
                        ForEach(Array(board.enumerated().reversed()), id: \.element) { i, g in
                            if let f = Guess.shared.byId[g.film] {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("\(duos.animal(g.user, in: ref)) \(duos.name(g.user, in: ref))")
                                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                    GuessRow(film: f, clue: GuessClue(f, answer: answer), number: i + 1)
                                }
                            }
                        }
                    }
                    // Turn by turn, from the start: the player everyone waits for may never come back
                    if s.won(answer: answer.id) == nil, !board.isEmpty || ref.isTurns {
                        Button(role: .destructive) { confirmGiveUp = true } label: {
                            Label("Give up and see the film", systemImage: "flag").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered).padding(.top, 8)
                    }
                } else {
                    ContentUnavailableView("No film today", systemImage: "film",
                                           description: Text("The list of films couldn't be loaded."))
                }
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .overlay(alignment: .top) { newsBanner }
        .animation(.spring(duration: 0.35), value: duos.news)
        .onAppear { duos.onBoard = ref.id; duos.news = nil; duos.problem = nil }
        .onDisappear { if duos.onBoard == ref.id { duos.onBoard = nil } }
        .task(id: duos.news?.id) {
            guard let n = duos.news, n.duo == ref.id else { return }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            AccessibilityNotification.Announcement(n.title + ". " + n.body).post()
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled, duos.news?.id == n.id { duos.news = nil }
        }
        .confirmationDialog("Give up?", isPresented: $confirmGiveUp, titleVisibility: .visible) {
            Button("Give up and see the film", role: .destructive) { Task { await duos.giveUp(ref) } }
        } message: {
            Text("The game counts as not found, for all of you.")
        }
    }

    /// The film a friend just added, for a few seconds. A tap puts it away.
    @ViewBuilder private var newsBanner: some View {
        if let n = duos.news, n.duo == ref.id {
            Button { duos.news = nil } label: {
                HStack(spacing: 12) {
                    if let f = n.film { PosterTile(title: f.title, cat: .O, width: 34, url: f.i, year: String(f.y), orig: f.e) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(n.title).font(.subheadline.weight(.bold)).foregroundStyle(Color.primary).lineLimit(2)
                        Text(n.body).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .multilineTextAlignment(.leading)
                .padding(12)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
                .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
            }
            .buttonStyle(.plain)
            .padding(.horizontal).padding(.top, 6)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    /// Turn by turn: whose turn it is, and the order.
    private func turns(_ turn: String) -> some View {
        let mine = turn == duos.myId
        return VStack(alignment: .leading, spacing: 10) {
            Text(mine ? String(localized: "🔁 It's your turn") : String(localized: "⏳ Waiting for \(duos.name(turn, in: ref)) to guess"))
                .font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(duos.turnOrder(ref).enumerated()), id: \.element) { i, uid in
                        if i > 0 { Image(systemName: "chevron.right").font(.caption2.weight(.bold)).foregroundStyle(.tertiary) }
                        Text("\(duos.animal(uid, in: ref)) \(duos.name(uid, in: ref))")
                            .font(.caption.weight(uid == turn ? .bold : .regular))
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(uid == turn ? Color.theme.opacity(0.2) : Color(.tertiarySystemFill), in: Capsule())
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background((mine ? Color.green : Color.yellow).opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
    }

    private func result(won: Bool, answer: GuessFilm, board: [DuoGuess], gaveUp: String?) -> some View {
        VStack(spacing: 10) {
            Text(won ? "🎉" : "🦥").font(.system(size: 44))
            Text(won ? String(localized: "Found together in \(board.count) tries!") : String(localized: "The film was…"))
                .font(.title3.weight(.bold))
            PosterTile(title: answer.title, cat: .O, width: 140, url: answer.i, year: String(answer.y), orig: answer.e)
            Text(answer.title).font(.headline).multilineTextAlignment(.center)
            Text(([String(answer.y)] + answer.d.prefix(1) + [answer.m.map(GuessText.minutes)].compactMap { $0 }).joined(separator: " · "))
                .font(.subheadline).foregroundStyle(.secondary)
            if won, let last = board.last {
                Label(last.user == duos.myId ? String(localized: "You found it") : String(localized: "\(duos.name(last.user, in: ref)) found it"),
                      systemImage: "star.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.themeInk)
                Text(duos.players(ref).map { uid in "\(duos.name(uid, in: ref)) \(board.filter { $0.user == uid }.count)" }
                        .joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            } else if let g = gaveUp {
                Text(g == duos.myId ? String(localized: "You gave up") : String(localized: "\(duos.name(g, in: ref)) gave up"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            GuessFacts(film: answer)
            Text("The day is done for all of you.").font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private func submit(_ f: GuessFilm) {
        text = ""
        Task {
            let found = await duos.guess(f, in: ref)
            if found {
                typing = false
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } else {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(.default) { shake += 1 }
            }
        }
    }
}
