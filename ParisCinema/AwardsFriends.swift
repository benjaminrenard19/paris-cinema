import SwiftUI

// MARK: - Your friends' picks: the friends' tournament, will win against should win

/// A friend's ballot (or yours) for a ceremony.
struct FriendBallot: Identifiable, Hashable {
    let id: String
    let name: String
    let animal: String
    let ballot: Ballot
    let isMe: Bool
}

/// One row of the friends' tournament.
struct TournamentRow: Identifiable, Hashable {
    let entry: FriendBallot
    let score: BallotScore
    let rank: Int
    var id: String { entry.id }
}

@Observable @MainActor
final class AwardsFriends {
    static let shared = AwardsFriends()

    /// Ceremony key → your friends' ballots (not yours).
    private(set) var ballots: [String: [FriendBallot]] = [:]
    private(set) var loading = false
    var problem: String?
    @ObservationIgnored private var pending: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private var lastRead: [String: Date] = [:]

    // MARK: Publishing yours

    /// A few seconds after your last pick, so a burst of taps makes one upload.
    func publishSoon(_ c: Ceremony) {
        pending[c.key]?.cancel()
        pending[c.key] = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            await publish(c)
        }
    }

    func publish(_ c: Ceremony) async {
        guard FirebaseConfig.isSet else { return }
        let b = Awards.shared.ballot(c)
        guard let data = try? JSONEncoder().encode(b), let text = String(data: data, encoding: .utf8) else { return }
        let hub = FriendsHub.shared
        Tournaments.shared.pushSoon(game: c.key)
        _ = await Community.shared.putBallot(c.key, ["n": hub.myName, "a": hub.myAnimal, "b": text,
                                                     "ts": Int(Date().timeIntervalSince1970 * 1000)])
    }

    /// Every ballot you filled (your name or animal may have changed).
    func publishAll() async {
        for c in Awards.shared.ceremonies where !Awards.shared.ballot(c).isEmpty { await publish(c) }
    }

    // MARK: Reading theirs

    /// Your friends' ballots for a ceremony, at most every 5 minutes unless forced.
    func refresh(_ c: Ceremony, force: Bool = false) async {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SLOTH_DEMO_LEADERBOARD"] == "1" { demo(c); return }
        #endif
        guard FirebaseConfig.isSet else { return }
        if !force, let d = lastRead[c.key], Date().timeIntervalSince(d) < 300 { return }
        loading = true
        defer { loading = false }
        var out: [FriendBallot] = [], failed = false
        let hub = FriendsHub.shared
        for f in hub.friends {
            guard let j = await Community.shared.ballot(of: f.id, c.key) else { failed = true; continue }
            guard let text = j["b"] as? String, let data = text.data(using: .utf8),
                  let b = try? JSONDecoder().decode(Ballot.self, from: data), !b.isEmpty else { continue }
            let name = (j["n"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? hub.displayName(f)
            out.append(FriendBallot(id: f.id, name: name, animal: j["a"] as? String ?? hub.animal(f), ballot: b, isMe: false))
        }
        ballots[c.key] = out
        lastRead[c.key] = Date()
        problem = failed ? String(localized: "Couldn't reach some of your friends' picks. Pull to try again.") : nil
    }

    /// You and your friends who made picks.
    func everyone(_ c: Ceremony) -> [FriendBallot] {
        let hub = FriendsHub.shared
        let me = FriendBallot(id: Community.shared.myId ?? "me", name: hub.myName.isEmpty ? String(localized: "You") : hub.myName,
                              animal: hub.myAnimal, ballot: Awards.shared.ballot(c), isMe: true)
        return [me] + (ballots[c.key] ?? [])
    }

    /// The tournament: most right picks first; before the night, most picks made.
    func tournament(_ c: Ceremony) -> [TournamentRow] {
        let rows = everyone(c).filter { !$0.ballot.isEmpty }.map { ($0, c.score($0.ballot)) }
            .sorted { a, b in
                if a.1.right != b.1.right { return a.1.right > b.1.right }
                if a.1.heart != b.1.heart { return a.1.heart > b.1.heart }
                if a.1.picked != b.1.picked { return a.1.picked > b.1.picked }
                return a.0.isMe && !b.0.isMe
            }
        var out: [TournamentRow] = []
        for (i, r) in rows.enumerated() {
            let tie = i > 0 && rows[i - 1].1.right == r.1.right && rows[i - 1].1.heart == r.1.heart && c.winnersKnown > 0
            out.append(TournamentRow(entry: r.0, score: r.1, rank: tie ? out[i - 1].rank : i + 1))
        }
        return out
    }

    /// For one category: who picked each nominee to win (●) and who loves it (♥).
    func votes(_ c: Ceremony, _ cat: AwardCategory) -> [String: (will: [FriendBallot], should: [FriendBallot])] {
        var out: [String: (will: [FriendBallot], should: [FriendBallot])] = [:]
        for e in everyone(c) {
            if let w = e.ballot[cat.id]?.will { out[w, default: ([], [])].will.append(e) }
            if let s = e.ballot[cat.id]?.should { out[s, default: ([], [])].should.append(e) }
        }
        return out
    }

    /// Categories where your head and your heart disagree, and where a friend's do.
    func splits(_ c: Ceremony, _ e: FriendBallot) -> Int {
        e.ballot.values.filter { $0.will != nil && $0.should != nil && $0.will != $0.should }.count
    }

    /// How often you and a friend picked the same winner.
    func agreement(_ c: Ceremony, _ a: FriendBallot, _ b: FriendBallot) -> (same: Int, both: Int) {
        var same = 0, both = 0
        for cat in c.categories {
            guard let x = a.ballot[cat.id]?.will, let y = b.ballot[cat.id]?.will else { continue }
            both += 1
            if x == y { same += 1 }
        }
        return (same, both)
    }

    #if DEBUG
    /// Made-up friends (SLOTH_DEMO_LEADERBOARD=1), to check the screens without the server. Five ways of playing,
    /// so the screens show friends who agree and friends who don't:
    /// Camille copies your picks, Léo backs the most nominated film every time, Inès too but her heart goes
    /// elsewhere, Hugo always bets on the outsider, Zoé has only done half her ballot, like Léo's.
    private func demo(_ c: Ceremony) {
        let mine = Awards.shared.ballot(c)
        func favourite(_ cat: AwardCategory) -> Nominee {
            cat.nominees.max { (c.film($0.film)?.nominations ?? 0) < (c.film($1.film)?.nominations ?? 0) } ?? cat.nominees[0]
        }
        func ballot(_ pick: (Int, AwardCategory) -> AwardPick?) -> Ballot {
            var b: Ballot = [:]
            for (k, cat) in c.categories.enumerated() where !cat.nominees.isEmpty { b[cat.id] = pick(k, cat) }
            return b
        }
        let favourites = ballot { _, cat in AwardPick(will: favourite(cat).id, should: favourite(cat).id) }
        let friends: [(String, String, Ballot)] = [
            ("Camille", "🦊", mine.isEmpty ? favourites : mine),
            ("Léo", "🐼", favourites),
            ("Inès", "🦉", ballot { _, cat in AwardPick(will: favourite(cat).id, should: cat.nominees.last?.id) }),
            ("Hugo", "🐯", ballot { _, cat in AwardPick(will: cat.nominees.last?.id, should: nil) }),
            ("Zoé", "🐨", ballot { k, cat in k % 2 == 0 ? AwardPick(will: favourite(cat).id, should: nil) : nil }),
        ]
        ballots[c.key] = friends.enumerated().map { i, f in
            FriendBallot(id: "demo\(i)", name: f.0, animal: f.1, ballot: f.2, isMe: false)
        }
    }
    #endif
}
