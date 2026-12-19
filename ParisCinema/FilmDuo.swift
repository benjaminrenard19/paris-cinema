import SwiftUI

// MARK: - Film of the day with a friend
//
//   Together: one shared board. A guess from either of you counts, and once the film is found (or one of you
//   gives up) the day is done for both. A shared game earns no leaderboard points and stays out of the
//   Sloth Cinema rankings, so playing as a pair is never a way to climb them.
//   Race: you each play your own game of the same day (your real one, points included) and see the other's
//   tries live. Whoever finds it in fewer tries wins, then whoever used fewer clues, then whoever found it first.
//
// On the server (database.rules.json):
//   duos/<id> = {o: who started it, p: the friend, d: day, m: "team" or "race", n/a: {uid: name / animal},
//                g: {push key: {u, f: film id, ts}} (together), e: {w: false, u, ts} (together, gave up),
//                r: {uid: {t: tries, w: found, h: clues, at: when it ended}} (race), ts}
//   Only the two of you can read it. The friend hears of it through a "d" note in their mailbox,
//   and each of you through another one when the other finishes.

struct DuoRef: Codable, Identifiable, Hashable {
    let id: String
    let day: String
    /// "team" or "race".
    let mode: String
    /// The friend's id.
    let friend: String
    var name: String
    var animal: String
    var created: Date
    var isTeam: Bool { mode == "team" }
}

struct DuoGuess: Hashable {
    let user: String
    let film: String
}

struct DuoRacer: Hashable {
    var tries = 0
    var won: Bool?
    var help = 0
    var at: Double?
    var finished: Bool { won != nil }
}

/// A duo as last read from the server.
struct DuoState: Hashable {
    /// Together: every film tried, in order, each counted once.
    var guesses: [DuoGuess] = []
    /// Together: who gave up.
    var gaveUp: String?
    var racers: [String: DuoRacer] = [:]
    var names: [String: String] = [:]
    var animals: [String: String] = [:]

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

@Observable @MainActor
final class FilmDuos {
    static let shared = FilmDuos()

    var duos: [DuoRef] = [] { didSet { save() } }
    var states: [String: DuoState] = [:]
    var problem: String?

    @ObservationIgnored private var pushing: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private let key = "filmDuos"

    init() {
        if let s = UserDefaults.standard.string(forKey: key), let d = s.data(using: .utf8),
           let list = try? JSONDecoder().decode([DuoRef].self, from: d) {
            // Two months is plenty
            let oldest = D.addDays(D.today, -60)
            duos = list.filter { $0.day >= oldest }
        }
        #if DEBUG
        if demo {
            duos = []
            if !FriendsHub.shared.friends.contains(where: { $0.id == Self.demoFriend }) {
                FriendsHub.shared.friends.append(Friend(id: Self.demoFriend, name: "Camille", animal: "🦊", added: Date()))
            }
        }
        #endif
    }

    #if DEBUG
    /// SLOTH_DEMO_DUO=1: no server; a made-up friend, Camille, plays along a few seconds apart.
    var demo: Bool { ProcessInfo.processInfo.environment["SLOTH_DEMO_DUO"] == "1" }
    static let demoFriend = "demoFriendCamille01"
    @ObservationIgnored private var demoTicks: [String: Int] = [:]

    private func demoStep(_ ref: DuoRef) {
        guard let answer = Guess.shared.answer(ref.day) else { return }
        let n = demoTicks[ref.id, default: 0] + 1
        demoTicks[ref.id] = n
        var s = state(ref)
        if ref.isTeam {
            // A guess every other tick; the fourth of hers is the film
            guard n % 2 == 0, s.won(answer: answer.id) == nil else { return }
            let mine = s.guesses.filter { $0.user == ref.friend }.count
            let film = mine >= 3 ? answer.id
                : Guess.shared.catalog?.films.filter { f in f.id != answer.id && !s.guesses.contains { $0.film == f.id } && f.p > 60 }.randomElement()?.id
            if let film { s.guesses.append(DuoGuess(user: ref.friend, film: film)) }
        } else {
            // One try every other tick, found on the fifth
            var r = s.racers[ref.friend] ?? DuoRacer()
            guard n % 2 == 0, !r.finished else { return }
            r.tries += 1
            if r.tries == 5 { r.won = true; r.at = Date().timeIntervalSince1970 * 1000 }
            s.racers[ref.friend] = r
        }
        states[ref.id] = s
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

    /// The friend's name: from your friends list, else what they wrote in the duo, else the invitation.
    func name(_ ref: DuoRef) -> String {
        if let f = FriendsHub.shared.friends.first(where: { $0.id == ref.friend }) { return FriendsHub.shared.displayName(f) }
        let n = (states[ref.id]?.names[ref.friend] ?? ref.name).trimmingCharacters(in: .whitespaces)
        return n.isEmpty ? String(localized: "A friend") : n
    }

    func animal(_ ref: DuoRef) -> String {
        if let f = FriendsHub.shared.friends.first(where: { $0.id == ref.friend }) { return FriendsHub.shared.animal(f) }
        return states[ref.id]?.animals[ref.friend] ?? ref.animal
    }

    // MARK: Starting one

    /// Creates the duo, then leaves the friend a note. nil when the server couldn't be reached.
    func start(with friend: Friend, mode: String, day: String) async -> DuoRef? {
        #if DEBUG
        if demo {
            let ref = DuoRef(id: "demo" + UUID().uuidString.prefix(12), day: day, mode: mode, friend: friend.id,
                             name: friend.name, animal: friend.animal, created: Date())
            duos.append(ref)
            states[ref.id] = DuoState()
            return ref
        }
        #endif
        guard let me = await Community.shared.ensureId() else { problem = String(localized: "Couldn't reach Sloth Cinema. Check your connection."); return nil }
        let id = String((0..<16).map { _ in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789".randomElement()! })
        let hub = FriendsHub.shared
        let doc: [String: Any] = ["o": me, "p": friend.id, "d": day, "m": mode,
                                  "n": [me: hub.myName], "a": [me: hub.myAnimal],
                                  "ts": Int(Date().timeIntervalSince1970 * 1000)]
        guard await Community.shared.write("duos/" + id, .put, doc) else {
            problem = String(localized: "Couldn't reach Sloth Cinema. Check your connection.")
            return nil
        }
        problem = nil
        let ref = DuoRef(id: id, day: day, mode: mode, friend: friend.id, name: hub.displayName(friend),
                         animal: hub.animal(friend), created: Date())
        duos.append(ref)
        _ = await Community.shared.sendMail(to: friend.id, ["k": "d", "d": id, "m": mode, "n": hub.myName, "a": hub.myAnimal])
        await refresh(ref)
        if !ref.isTeam { await pushRace(day) }
        return ref
    }

    // MARK: Mailbox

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
            let who = name(ref)
            let tries = (m["s"] as? NSNumber)?.intValue ?? 0
            let title: String, body: String
            if ref.isTeam {
                checkTeamEnd(ref)
                title = kind == "found" ? String(localized: "🎉 \(who) found your film together") : String(localized: "🏳️ \(who) gave up on your film together")
                body = kind == "found" ? String(localized: "Found in \(tries) tries between you. The day is done for both of you.")
                                       : String(localized: "Open it to see which film it was.")
            } else {
                let mineDone = Guess.shared.game(ref.day).finished
                title = kind == "found" ? String(localized: "🏁 \(who) found it in \(tries) tries") : String(localized: "🏳️ \(who) gave up")
                body = mineDone ? String(localized: "Open the film of the day to see who won the race.")
                    : (kind == "found" ? String(localized: "Your turn: can you do better?") : String(localized: "Find it and the race is yours."))
            }
            Notifier.shared.notifyNow(id: "duo-" + key, title: title, body: body, info: ["type": "duo", "value": id])
            return
        }
        guard kind == "team" || kind == "race", !duos.contains(where: { $0.id == id }) else { return }
        // Only from the one who started it, to you, as the server has it
        guard case .data(let doc) = await Community.shared.read("duos/" + id), let day = doc["d"] as? String,
              let mode = doc["m"] as? String, mode == kind, doc["o"] as? String == from, doc["p"] as? String == myId else { return }
        let ref = DuoRef(id: id, day: day, mode: mode, friend: from, name: n, animal: a, created: Date())
        duos.append(ref)
        states[id] = DuoState.parse(doc)
        FriendsHub.shared.add(from, name: n, animal: a, tell: false)
        let who = name(ref)
        let when = day == D.today ? String(localized: "Today's film of the day") : String(localized: "Film of the day, \(D.fmtCap(day, "d MMMM"))")
        if ref.isTeam {
            Notifier.shared.notifyNow(id: "duo-" + key, title: String(localized: "🤝 \(who) wants to find the film with you"),
                                      body: String(localized: "\(when): guess together, every try counts for both."),
                                      info: ["type": "duo", "value": id])
        } else {
            Notifier.shared.notifyNow(id: "duo-" + key, title: String(localized: "🏁 \(who) challenges you to a race"),
                                      body: String(localized: "\(when): who finds it in fewer tries?"),
                                      info: ["type": "duo", "value": id])
            await pushRace(day)
        }
    }

    // MARK: Reading

    func refresh(_ ref: DuoRef) async {
        #if DEBUG
        if demo { demoStep(ref); return }
        #endif
        guard case .data(let doc) = await Community.shared.read("duos/" + ref.id), !doc.isEmpty else { return }
        let s = DuoState.parse(doc)
        if states[ref.id] != s { states[ref.id] = s }
        // Your name and animal, once, so the friend sees them even if you're not in their list
        if let me = myId, s.names[me] == nil {
            let hub = FriendsHub.shared
            _ = await Community.shared.write("duos/\(ref.id)/n/\(me)", .put, hub.myName)
            _ = await Community.shared.write("duos/\(ref.id)/a/\(me)", .put, hub.myAnimal)
        }
    }

    /// While a day's film of the day is open: its duos, every few seconds.
    func watch(_ day: String) async {
        guard !duos(day).isEmpty else { return }
        await pushRace(day)
        while !Task.isCancelled {
            for ref in duos(day) {
                await refresh(ref)
                if ref.isTeam { checkTeamEnd(ref) }
            }
            try? await Task.sleep(for: .seconds(4))
        }
    }

    /// While a game together is open: every 3 seconds.
    func watch(team ref: DuoRef) async {
        while !Task.isCancelled {
            await refresh(ref)
            checkTeamEnd(ref)
            try? await Task.sleep(for: .seconds(3))
        }
    }

    // MARK: Together

    /// Adds a guess to the shared board; true when it's the film.
    @discardableResult
    func guess(_ film: GuessFilm, in ref: DuoRef) async -> Bool {
        guard let me = myId, let answer = Guess.shared.answer(ref.day) else { return false }
        var s = state(ref)
        guard s.won(answer: answer.id) == nil, !s.guesses.contains(where: { $0.film == film.id }) else { return false }
        s.guesses.append(DuoGuess(user: me, film: film.id))
        states[ref.id] = s
        let found = film.id == answer.id
        #if DEBUG
        if demo { checkTeamEnd(ref); return found }
        #endif
        _ = await Community.shared.post("duos/\(ref.id)/g", ["f": film.id, "ts": [".sv": "timestamp"]])
        await refresh(ref)
        checkTeamEnd(ref)
        if found {
            let tries = state(ref).board(answer: answer.id).count
            _ = await Community.shared.sendMail(to: ref.friend, ["k": "d", "d": ref.id, "m": "found", "s": min(tries, 50),
                                                                 "n": FriendsHub.shared.myName, "a": FriendsHub.shared.myAnimal])
        }
        return found
    }

    func giveUp(_ ref: DuoRef) async {
        guard let me = myId else { return }
        #if DEBUG
        if demo { states[ref.id, default: DuoState()].gaveUp = me; checkTeamEnd(ref); return }
        #endif
        _ = await Community.shared.write("duos/\(ref.id)/e", .put, ["w": false, "u": me, "ts": Int(Date().timeIntervalSince1970 * 1000)])
        await refresh(ref)
        checkTeamEnd(ref)
        _ = await Community.shared.sendMail(to: ref.friend, ["k": "d", "d": ref.id, "m": "gaveup", "s": 0,
                                                             "n": FriendsHub.shared.myName, "a": FriendsHub.shared.myAnimal])
    }

    /// Once a game together is over, the day is done on your side too (unless you had already played it).
    func checkTeamEnd(_ ref: DuoRef) {
        guard ref.isTeam, let answer = Guess.shared.answer(ref.day) else { return }
        let s = state(ref)
        guard let won = s.won(answer: answer.id) else { return }
        Guess.shared.finishTogether(ref.day, guesses: s.board(answer: answer.id).map(\.film), won: won, with: name(ref))
    }

    // MARK: Race

    /// Your game of a day changed: a moment later, tell every friend you race that day.
    func gameChanged(_ day: String) {
        guard duos.contains(where: { $0.day == day && !$0.isTeam }) else { return }
        pushing[day]?.cancel()
        pushing[day] = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await pushRace(day)
        }
    }

    /// r/<your id> = your tries, clues and result; a note to the friend the moment you finish.
    func pushRace(_ day: String) async {
        guard let me = myId else { return }
        let g = Guess.shared.game(day)
        for ref in duos where ref.day == day && !ref.isTeam {
            let prev = states[ref.id]?.racers[me]
            var mine = DuoRacer(tries: g.tries, won: g.won, help: g.help ?? 0, at: prev?.at)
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
                _ = await Community.shared.sendMail(to: ref.friend, ["k": "d", "d": ref.id, "m": mine.won == true ? "found" : "gaveup",
                                                                     "s": min(mine.tries, 50),
                                                                     "n": FriendsHub.shared.myName, "a": FriendsHub.shared.myAnimal])
            }
            await refresh(ref)
        }
    }

    enum RaceResult: Equatable { case open, youWin, theyWin, draw }

    func result(_ ref: DuoRef) -> RaceResult {
        guard let me = myId else { return .open }
        let s = state(ref)
        let a = s.racers[me] ?? DuoRacer(tries: Guess.shared.game(ref.day).tries, won: Guess.shared.game(ref.day).won)
        let b = s.racers[ref.friend] ?? DuoRacer()
        switch Self.winner(a, b) {
        case true?: return .youWin
        case false?: return .theyWin
        case nil: return a.finished && b.finished ? .draw : .open
        }
    }

    /// true when a beats b, false when b beats a, nil for a draw or while it's still open.
    static func winner(_ a: DuoRacer, _ b: DuoRacer) -> Bool? {
        if let wa = a.won, let wb = b.won {
            switch (wa, wb) {
            case (true, false): return true
            case (false, true): return false
            case (false, false): return nil
            case (true, true):
                if a.tries != b.tries { return a.tries < b.tries }
                if a.help != b.help { return a.help < b.help }
                if let x = a.at, let y = b.at, x != y { return x < y }
                return nil
            }
        }
        // One found it and the other can no longer do as well
        if a.won == true, !b.finished, b.tries >= a.tries { return true }
        if b.won == true, !a.finished, a.tries >= b.tries { return false }
        return nil
    }
}

// MARK: - Screens

/// Film of the day toolbar: play the day with a friend.
struct DuoButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) { Image(systemName: "person.2") }
            .accessibilityLabel("Play with a friend")
    }
}

/// Choose a friend and how to play.
struct FilmDuoStartView: View {
    let day: String
    let started: (DuoRef) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var mode = "race"
    @State private var friendId: String?
    @State private var sending = false

    private var hub: FriendsHub { FriendsHub.shared }
    private var duos: FilmDuos { FilmDuos.shared }

    var body: some View {
        let mine = Guess.shared.game(day)
        let raceBlocked = mode == "race" && !mine.guesses.isEmpty
        let teamBlocked = mode == "team" && mine.finished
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
                         ? "You each play your own game of the same film and see each other's tries live. Fewer tries wins, then fewer clues, then whoever found it first. Your points count as usual."
                         : "One board for both of you: a guess from either of you counts. Once the film is found, the day is done for both. A game together earns no leaderboard points.")
                }
                Section("With") {
                    if hub.friends.isEmpty {
                        Text("No friends yet. Add some with the 👥 button on the Films page, then come back.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(hub.friends) { f in
                        let busy = duos.duos(day).contains { $0.friend == f.id && $0.mode == mode }
                        Button { friendId = f.id } label: {
                            HStack(spacing: 12) {
                                Text(hub.animal(f)).font(.title2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(hub.displayName(f)).foregroundStyle(Color.primary)
                                    if busy {
                                        Text(mode == "race" ? "Already racing this day" : "Already playing this day together")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if friendId == f.id { Image(systemName: "checkmark").foregroundStyle(Color.themeInk) }
                            }
                        }
                        .disabled(busy)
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
            .navigationTitle("Play with a friend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if sending { ProgressView() } else {
                        Button("Send") { send() }
                            .disabled(friendId == nil || raceBlocked || teamBlocked)
                    }
                }
            }
            .onChange(of: mode) { _, _ in
                if let id = friendId, duos.duos(day).contains(where: { $0.friend == id && $0.mode == mode }) { friendId = nil }
            }
        }
    }

    private func send() {
        guard let f = hub.friends.first(where: { $0.id == friendId }) else { return }
        sending = true
        Task {
            let ref = await duos.start(with: f, mode: mode, day: day)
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
    let openTeam: (DuoRef) -> Void

    private var duos: FilmDuos { FilmDuos.shared }

    var body: some View {
        let list = duos.duos(day)
        if !list.isEmpty {
            VStack(spacing: 10) {
                ForEach(list) { ref in
                    if ref.isTeam { team(ref) } else { race(ref) }
                }
            }
        }
    }

    private func race(_ ref: DuoRef) -> some View {
        let s = duos.state(ref)
        let g = Guess.shared.game(day)
        let me = DuoRacer(tries: g.tries, won: g.won, help: g.help ?? 0)
        let them = s.racers[ref.friend]
        let result = duos.result(ref)
        return VStack(alignment: .leading, spacing: 10) {
            Text("🏁 Race with \(duos.name(ref))").font(.subheadline.weight(.bold))
            HStack(spacing: 10) {
                racer(FriendsHub.shared.myAnimal, String(localized: "You"), me, lead: result == .youWin)
                Text("vs").font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                racer(duos.animal(ref), duos.name(ref), them, lead: result == .theyWin)
            }
            Text(verdict(result, me: me, them: them, name: duos.name(ref)))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(result == .youWin ? Color.green : (result == .theyWin ? Color.orange : Color.secondary))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.orange.opacity(0.3)))
        .accessibilityElement(children: .combine)
    }

    private func racer(_ animal: String, _ name: String, _ r: DuoRacer?, lead: Bool) -> some View {
        VStack(spacing: 3) {
            Text(animal).font(.title2)
            Text(name).font(.caption.weight(.semibold)).lineLimit(1)
            Group {
                if let r {
                    if r.won == true {
                        Text(r.tries == 1 ? String(localized: "✅ 1 try") : String(localized: "✅ \(r.tries) tries"))
                    } else if r.won == false {
                        Text("🏳️ Gave up")
                    } else if r.tries == 0 {
                        Text("Not started")
                    } else {
                        Text(r.tries == 1 ? String(localized: "1 try so far") : String(localized: "\(r.tries) tries so far"))
                    }
                } else {
                    Text("Not started")
                }
            }
            .font(.caption).foregroundStyle(.secondary).monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(lead ? Color.green.opacity(0.15) : Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
        .overlay(alignment: .topTrailing) { if lead { Text("🏆").padding(4) } }
    }

    private func verdict(_ r: FilmDuos.RaceResult, me: DuoRacer, them: DuoRacer?, name: String) -> String {
        switch r {
        case .youWin: return String(localized: "You win the race!")
        case .theyWin: return String(localized: "\(name) wins the race.")
        case .draw: return String(localized: "It's a draw.")
        case .open:
            if let t = them, t.won == true { return String(localized: "\(name) found it in \(t.tries): find it in fewer to win.") }
            if me.won == true { return String(localized: "Found in \(me.tries)! Waiting for \(name)…") }
            if me.finished { return String(localized: "Waiting for \(name)…") }
            return String(localized: "Live: the first to find it in the fewest tries wins.")
        }
    }

    private func team(_ ref: DuoRef) -> some View {
        let s = duos.state(ref)
        let answer = Guess.shared.answer(day)
        let won = answer.flatMap { s.won(answer: $0.id) }
        let count = answer.map { s.board(answer: $0.id).count } ?? s.guesses.count
        return Button { openTeam(ref) } label: {
            HStack(spacing: 12) {
                Text(duos.animal(ref)).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text("🤝 Together with \(duos.name(ref))").font(.subheadline.weight(.bold)).foregroundStyle(Color.primary)
                    Text(won == true ? String(localized: "Found together in \(count) tries")
                         : won == false ? String(localized: "Gave up")
                         : count == 0 ? String(localized: "No guess yet: make the first one")
                         : String(localized: "\(count) guesses between you"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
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

/// The shared board of a game together.
struct FilmDuoTeamView: View {
    let ref: DuoRef
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var shake = 0
    @State private var confirmGiveUp = false
    @FocusState private var typing: Bool

    private var duos: FilmDuos { FilmDuos.shared }

    var body: some View {
        let s = duos.state(ref)
        let answer = Guess.shared.answer(ref.day)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(ref.day == D.today ? String(localized: "Today's film") : D.fmtCap(ref.day, "EEEE d MMMM yyyy"))
                            .font(.caption.weight(.semibold)).foregroundStyle(.secondary).textCase(.uppercase)
                        Text("\(duos.animal(ref)) Together with \(duos.name(ref))").font(.title2.weight(.bold))
                        Text("Every guess shows up on both phones. Find it between you in as few tries as you can.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    if let answer {
                        let board = s.board(answer: answer.id)
                        let films = board.compactMap { Guess.shared.byId[$0.film] }
                        if let won = s.won(answer: answer.id) {
                            result(won: won, answer: answer, board: board, gaveUp: s.gaveUp)
                        } else {
                            GuessSearchBox(text: $text, excluding: board.map(\.film), nextTry: board.count + 1,
                                           shake: shake, typing: $typing) { submit($0) }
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
                                        Text(who(g.user)).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                        GuessRow(film: f, clue: GuessClue(f, answer: answer), number: i + 1)
                                    }
                                }
                            }
                        }
                        if s.won(answer: answer.id) == nil, !board.isEmpty {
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
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Together")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }.accessibilityLabel("Close")
                }
            }
            .confirmationDialog("Give up?", isPresented: $confirmGiveUp, titleVisibility: .visible) {
                Button("Give up and see the film", role: .destructive) { Task { await duos.giveUp(ref) } }
            } message: {
                Text("The game counts as not found, for both of you.")
            }
            .task { await duos.watch(team: ref) }
        }
    }

    private func who(_ user: String) -> String {
        user == duos.myId ? "\(FriendsHub.shared.myAnimal) " + String(localized: "You") : "\(duos.animal(ref)) \(duos.name(ref))"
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
                Label(last.user == duos.myId ? String(localized: "You found it") : String(localized: "\(duos.name(ref)) found it"),
                      systemImage: "star.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.themeInk)
                let mine = board.filter { $0.user == duos.myId }.count
                Text("Your guesses: \(mine) · \(duos.name(ref))'s: \(board.count - mine)")
                    .font(.caption).foregroundStyle(.secondary)
            } else if let g = gaveUp {
                Text(g == duos.myId ? String(localized: "You gave up") : String(localized: "\(duos.name(ref)) gave up"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            GuessFacts(film: answer)
            Text("The day is done for both of you.").font(.caption).foregroundStyle(.secondary)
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
