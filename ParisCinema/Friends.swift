import SwiftUI
import WebKit

// MARK: - Friends: add each other with a friend link, try each other's quiz, hear how well they did
//
// On the server (Community.swift):
//   friends/<your id> = your quiz card (name, animal, the quiz as in a #z… link, period), read by your friends.
//   mail/<your id>/<key> = notes for you: "f" someone added you, "s" someone finished your quiz.
// The app reads its mailbox when it opens and in background refreshes, turns each note into a
// notification, then deletes it. Nothing is published until you open Friends or add someone.

struct Friend: Codable, Identifiable, Hashable {
    let id: String
    var name: String
    var animal: String
    var added: Date
}

/// A friend's published quiz card.
struct FriendCard: Hashable {
    let name: String
    let animal: String
    let period: String
    let questions: Int
    var hasQuiz: Bool { questions > 0 }
}

/// A score someone got on your quiz.
struct QuizScore: Codable, Identifiable, Hashable {
    let id: String
    var name: String
    var animal: String
    var from: String?
    var score: Int
    var count: Int
    var date: Date
    var ratio: Double { count > 0 ? Double(score) / Double(count) : 0 }
}

/// Someone's friend link, opened in the app: asks before adding them.
struct FriendRequest: Identifiable, Hashable {
    let id: String
    let name: String
    let animal: String
}

@Observable @MainActor
final class FriendsHub {
    static let shared = FriendsHub()
    static let web = "https://benjaminrenard19.github.io/paris-cinema/"

    @ObservationIgnored private let d = UserDefaults.standard
    @ObservationIgnored weak var store: Store?

    var friends: [Friend] = [] { didSet { save(friends, "friendsList") } }
    /// Scores friends got on your quiz, newest last.
    var received: [QuizScore] = [] { didSet { save(received, "friendsScores") } }
    /// Your best score on each friend's quiz: friend id → [score, questions].
    var mine: [String: [Int]] = [:] { didSet { d.set(mine, forKey: "friendsMine") } }
    var cards: [String: FriendCard] = [:]
    var problem: String?
    /// The mailbox is being read (the app opening and the 5-second check for invitations can overlap).
    @ObservationIgnored private var checking = false

    init() {
        friends = load("friendsList") ?? []
        received = load("friendsScores") ?? []
        mine = (d.dictionary(forKey: "friendsMine") as? [String: [Int]]) ?? [:]
    }

    /// Your quiz is only published once you've opened Friends or have a friend.
    var active: Bool { d.bool(forKey: "friendsOn") || !friends.isEmpty }

    var myName: String { String((d.string(forKey: "userName") ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(24)) }
    var myAnimal: String { d.string(forKey: "animal") ?? Animal.sloth }

    // MARK: Links

    /// https://…/f.html#u=<your id>&n=<name>&a=<animal>: opens the app on "add as a friend", or the quiz without it.
    func friendLink() async -> URL? {
        guard let id = await Community.shared.ensureId() else { return nil }
        return URL(string: Self.web + "f.html#u=\(id)&n=\(Self.enc(myName))&a=\(Self.enc(myAnimal))")
    }

    /// A friend's quiz page, read from their card.
    static func quizURL(_ id: String) -> URL? { URL(string: web + "quiz.html?u=" + id) }

    static func enc(_ s: String) -> String { s.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "" }

    // MARK: Friends

    func turnOn() {
        guard !d.bool(forKey: "friendsOn") else { return }
        d.set(true, forKey: "friendsOn")
        Task { await publish(force: true) }
    }

    /// Adds someone (true when they're new). `tell` leaves them a note so they add you back.
    @discardableResult
    func add(_ id: String, name: String, animal: String, tell: Bool) -> Bool {
        guard Community.validId(id), id != Community.shared.myId else { return false }
        turnOn()
        let n = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
        let a = animal.isEmpty ? Animal.sloth : String(animal.prefix(8))
        if let i = friends.firstIndex(where: { $0.id == id }) {
            if !n.isEmpty { friends[i].name = n }
            return false
        }
        friends.append(Friend(id: id, name: n, animal: a, added: Date()))
        Task {
            if tell { await Community.shared.sendMailSurely(to: id, ["k": "f", "n": myName, "a": myAnimal]) }
            await refreshCards()
        }
        return true
    }

    func remove(_ ids: [String]) {
        friends.removeAll { ids.contains($0.id) }
    }

    func displayName(_ f: Friend) -> String {
        let n = cards[f.id]?.name ?? f.name
        return n.isEmpty ? String(localized: "A friend") : n
    }

    func animal(_ f: Friend) -> String { cards[f.id]?.animal ?? f.animal }

    // MARK: Scores

    /// You finished a friend's quiz in the app: keep your best and tell them.
    func played(_ f: Friend, score: Int, of count: Int) {
        guard count > 0 else { return }
        if let best = mine[f.id], best.count == 2, Double(best[0]) / Double(max(best[1], 1)) > Double(score) / Double(count) {
            // Keep the better one
        } else {
            mine[f.id] = [score, count]
        }
        Task { await Community.shared.sendMailSurely(to: f.id, ["k": "s", "n": myName, "a": myAnimal, "s": score, "c": count]) }
    }

    /// Who knows you best: each person's best score on your quiz, best first (earlier wins a tie).
    var ranking: [QuizScore] {
        let byPerson = Dictionary(grouping: received) { $0.from ?? $0.name.lowercased() }
        return byPerson.values.compactMap { list in
            list.max { a, b in a.ratio != b.ratio ? a.ratio < b.ratio : a.date > b.date }
        }
        .sorted { a, b in a.ratio != b.ratio ? a.ratio > b.ratio : a.date < b.date }
    }

    func name(of s: QuizScore) -> String {
        if let u = s.from, let f = friends.first(where: { $0.id == u }) { return displayName(f) }
        return s.name.isEmpty ? String(localized: "Someone") : s.name
    }

    static func verdict(_ ratio: Double) -> String {
        ratio >= 0.85 ? String(localized: "they know your cinema year by heart 🏆")
            : ratio >= 0.6 ? String(localized: "they follow your screenings closely 👀")
            : ratio >= 0.35 ? String(localized: "not bad, they should come along more often 🎟️")
            : String(localized: "ouch. A cinema date is in order 😅")
    }

    // MARK: Sync

    /// When the app opens: mailbox, your card, your friends' cards.
    func sync() async {
        guard FirebaseConfig.isSet else { return }
        await Community.shared.sendWaitingMail()
        await checkMail()
        guard active else { return }
        await publish()
        await refreshCards()
    }

    /// Reads your mailbox: a notification for each note, then the note goes.
    func checkMail() async {
        guard !checking else { return }
        checking = true
        defer { checking = false }
        guard FirebaseConfig.isSet, let box = await Community.shared.mail(), !box.isEmpty else { return }
        let notes = box.sorted { ($0.value["ts"] as? NSNumber)?.doubleValue ?? 0 < ($1.value["ts"] as? NSNumber)?.doubleValue ?? 0 }
        for (key, m) in notes {
            let n = String((m["n"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
            let a = m["a"] as? String ?? Animal.sloth
            let from = (m["u"] as? String).flatMap { Community.validId($0) ? $0 : nil }
            let shown = n.isEmpty ? String(localized: "Someone") : n
            switch m["k"] as? String {
            case "f":
                if let from, add(from, name: n, animal: a, tell: false) {
                    Notifier.shared.notifyNow(id: "friend-" + key, title: String(localized: "👥 \(shown) added you as a friend"),
                                              body: String(localized: "Try their cinema quiz and see how well you know them."),
                                              info: ["type": "friends"])
                }
            case "s":
                let s = (m["s"] as? NSNumber)?.intValue ?? 0, c = (m["c"] as? NSNumber)?.intValue ?? 0
                if c > 0, s >= 0, s <= c, !received.contains(where: { $0.id == key }) {
                    let ms = (m["ts"] as? NSNumber)?.doubleValue ?? Date().timeIntervalSince1970 * 1000
                    let item = QuizScore(id: key, name: n, animal: a, from: from, score: s, count: c, date: Date(timeIntervalSince1970: ms / 1000))
                    received.append(item)
                    if received.count > 200 { received.removeFirst(received.count - 200) }
                    let who = name(of: item)
                    Notifier.shared.notifyNow(id: "quiz-" + key, title: String(localized: "🎯 \(who) took your quiz"),
                                              body: "\(s)/\(c) — " + Self.verdict(item.ratio), info: ["type": "friends"])
                }
            case "t":
                Tournaments.shared.received(m, key: key)
            case "d":
                await FilmDuos.shared.received(m, key: key)
            default: break
            }
            await Community.shared.deleteMail(key)
        }
    }

    /// Publishes your quiz card (this year's quiz, or last year's in the first weeks), at most once a day
    /// unless your films, name or animal changed.
    func publish(force: Bool = false) async {
        guard active, FirebaseConfig.isSet, let store else { return }
        let y = D.cal.component(.year, from: Date())
        var s = store.stats(.year(y))
        if s.count < 3 { s = store.stats(.year(y - 1)) }
        let stamp = "\(D.today)|\(s.count)|\(myName)|\(myAnimal)"
        if !force, d.string(forKey: "friendsPublished") == stamp { return }
        var doc: [String: Any] = ["n": myName, "a": myAnimal, "ts": Int(Date().timeIntervalSince1970 * 1000)]
        let count = store.quizQuestions(s).count
        if count >= 3, let code = store.quizLink(s, name: myName)?.fragment {
            doc["q"] = code
            doc["p"] = String(s.period.name.prefix(40))
            doc["c"] = count
        }
        if await Community.shared.putFriendCard(doc) { d.set(stamp, forKey: "friendsPublished") }
    }

    func refreshCards() async {
        var failed = false
        for f in friends {
            guard let j = await Community.shared.friendCard(f.id) else { failed = true; continue }
            // Nothing published yet: not a problem, the row says their quiz isn't online
            if j.isEmpty { cards[f.id] = nil; continue }
            cards[f.id] = FriendCard(name: (j["n"] as? String ?? "").trimmingCharacters(in: .whitespaces),
                                     animal: j["a"] as? String ?? f.animal,
                                     period: j["p"] as? String ?? "",
                                     questions: j["q"] is String ? ((j["c"] as? NSNumber)?.intValue ?? 10) : 0)
        }
        problem = failed ? String(localized: "Couldn't reach your friends' quizzes. Pull to try again.") : nil
    }

    // MARK: Saving

    private func save<T: Encodable>(_ v: T, _ key: String) {
        if let data = try? JSONEncoder().encode(v), let s = String(data: data, encoding: .utf8) { d.set(s, forKey: key) }
    }

    private func load<T: Decodable>(_ key: String) -> T? {
        guard let s = d.string(forKey: key), let data = s.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}

extension Store {
    /// A friend link, asking before adding them: the f.html page itself (https://…/f.html#u=<id>&n=<name>&a=<animal>,
    /// opened straight in the app as a universal link, e.g. from AirDrop or Messages), or
    /// slothcinema://friend?u=…&n=…&a=… (the page's "Add in Sloth Cinema" button).
    func openFriendLink(_ url: URL) -> Bool {
        let items: [URLQueryItem]
        if url.scheme?.lowercased() == Store.inviteScheme, url.host?.lowercased() == "friend" {
            items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        } else if url.absoluteString.hasPrefix(FriendsHub.web + "f.html") {
            // The details are after the #, written like a query
            var c = URLComponents()
            c.percentEncodedQuery = url.fragment(percentEncoded: true)
            items = c.queryItems ?? []
        } else {
            return false
        }
        func value(_ k: String) -> String { items.first { $0.name == k }?.value ?? "" }
        let id = value("u")
        guard Community.validId(id) else { badLink = true; return true }
        if id == Community.shared.myId || FriendsHub.shared.friends.contains(where: { $0.id == id }) {
            showFriends = true
        } else {
            friendRequest = FriendRequest(id: id, name: String(value("n").prefix(24)), animal: String(value("a").prefix(8)))
        }
        return true
    }
}

// MARK: - Screens

/// The 👥 button on the Films page.
struct FriendsButton: View {
    @Environment(Store.self) private var store

    var body: some View {
        Button { store.showFriends = true } label: { Image(systemName: "person.2") }
            .accessibilityLabel("Friends")
    }
}

struct FriendsView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var link: URL?
    @State private var noLink = false
    @State private var playing: Friend?

    private var hub: FriendsHub { FriendsHub.shared }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let link {
                        ShareLink(item: link, subject: Text("Sloth Cinema"),
                                  message: Text("Add me as a friend on Sloth Cinema 🦥 and try my cinema quiz"),
                                  preview: SharePreview(Text("Be my cinema friend"),
                                                        image: FriendLinkIcon.image(hub.myAnimal))) {
                            Label("Add a friend", systemImage: "person.badge.plus").font(.headline)
                        }
                    } else if noLink {
                        Text("Couldn't make your friend link. Check your connection and try again.").foregroundStyle(.secondary)
                    } else {
                        HStack { ProgressView(); Text("Getting your friend link…").foregroundStyle(.secondary) }
                    }
                } footer: {
                    Text("Send your friend link. When they open it with Sloth Cinema, you're added to each other and can try each other's quiz about the year at the cinema. Your quiz is shared only through this link.")
                }

                Section("My friends") {
                    if hub.friends.isEmpty {
                        Text("No friends yet. Send your link to get started.").foregroundStyle(.secondary)
                    }
                    ForEach(hub.friends) { f in friendRow(f) }
                        .onDelete { set in hub.remove(set.map { hub.friends[$0].id }) }
                }

                if !hub.ranking.isEmpty {
                    Section {
                        ForEach(Array(hub.ranking.enumerated()), id: \.element.id) { i, s in rankRow(i, s) }
                    } header: {
                        Text("Who knows me best")
                    } footer: {
                        Text("Each person's best score on your quiz. You get a notification every time someone finishes it.")
                    }
                }

                if let p = hub.problem {
                    Section { Text(p).font(.footnote).foregroundStyle(.secondary) }
                }
            }
            .navigationTitle("Friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .refreshable { await hub.checkMail(); await hub.refreshCards() }
            .task {
                hub.store = store
                hub.turnOn()
                link = await hub.friendLink()
                noLink = link == nil
                await hub.checkMail()
                await hub.refreshCards()
            }
            .sheet(item: $playing) { f in QuizPlayerView(friend: f) }
        }
    }

    private func friendRow(_ f: Friend) -> some View {
        let card = hub.cards[f.id]
        return HStack(spacing: 12) {
            Text(hub.animal(f)).font(.title2)
            VStack(alignment: .leading, spacing: 3) {
                Text(hub.displayName(f)).font(.headline)
                if let card, card.hasQuiz {
                    Text("\(card.period) quiz · \(card.questions) questions").font(.subheadline).foregroundStyle(.secondary)
                } else if card != nil {
                    Text("No quiz yet: it needs 3 films this year").font(.subheadline).foregroundStyle(.secondary)
                } else {
                    Text("Their quiz isn't online yet").font(.subheadline).foregroundStyle(.secondary)
                }
                if let m = hub.mine[f.id], m.count == 2 {
                    Text("You: \(m[0])/\(m[1])").font(.caption.weight(.semibold)).foregroundStyle(Color.themeInk)
                } else if card?.hasQuiz == true {
                    Text("Not played yet").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            Button { playing = f } label: { Label("Play the quiz", systemImage: "play.fill").labelStyle(.titleAndIcon) }
                .buttonStyle(.borderedProminent)
                .tint(Color.themeInk)
                .disabled(card?.hasQuiz != true)
        }
        .padding(.vertical, 2)
    }

    private func rankRow(_ i: Int, _ s: QuizScore) -> some View {
        HStack(spacing: 10) {
            Text(i < 3 ? ["🥇", "🥈", "🥉"][i] : "\(i + 1).").font(.title3).frame(width: 30)
            Text(s.animal)
            Text(hub.name(of: s)).font(.body.weight(.medium)).lineLimit(1)
            Spacer()
            Text("\(s.score)/\(s.count)").font(.body.weight(.bold)).monospacedDigit()
            Text(s.date, format: .relative(presentation: .named)).font(.caption).foregroundStyle(.secondary)
                .frame(minWidth: 70, alignment: .trailing)
        }
    }
}

/// A friend's quiz, played on the quiz page inside the app. The page tells the app the score
/// (sent to the friend from here, with your id) and asks it for the share sheet.
struct QuizPlayerView: View {
    let friend: Friend
    @Environment(\.dismiss) private var dismiss
    @State private var share: ShareItems?
    /// The score the page reported, for a result picture even if its share message has none.
    @State private var played: (Int, Int)?

    var body: some View {
        NavigationStack {
            Group {
                if let url = FriendsHub.quizURL(friend.id) {
                    QuizWebView(url: url,
                                onScore: { s, c in played = (s, c); FriendsHub.shared.played(friend, score: s, of: c) },
                                onShare: { d in share = shareItems(d) })
                        .ignoresSafeArea(edges: .bottom)
                }
            }
            .background(Color.black)
            .navigationTitle(FriendsHub.shared.displayName(friend))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .sheet(item: $share) { s in
                ActivitySheet(items: s.items) { _ in share = nil }.presentationDetents([.medium, .large])
            }
        }
        .environment(\.colorScheme, .dark)
    }

    /// The result picture (when the page sent the score) with the text and the quiz link.
    private func shareItems(_ d: [String: Any]) -> ShareItems? {
        guard let text = d["text"] as? String else { return nil }
        guard let s = (d["s"] as? NSNumber)?.intValue ?? played?.0, let c = (d["c"] as? NSNumber)?.intValue ?? played?.1, c > 0 else {
            return ShareItems(items: [text])
        }
        let marks = (d["r"] as? [Any])?.map { ($0 as? NSNumber)?.boolValue ?? false } ?? []
        let result = QuizResult(friend: friend, score: s, count: c, verdict: d["v"] as? String, marks: marks, text: text)
        guard let img = QuizShareCard.image(result) else { return ShareItems(items: [text]) }
        let title = String(localized: "I got \(s)/\(c) on \(FriendsHub.shared.displayName(friend))'s cinema quiz")
        return ShareItems(items: [PreviewedImage(img, title: title), text])
    }
}

struct QuizWebView: UIViewRepresentable {
    let url: URL
    let onScore: (Int, Int) -> Void
    let onShare: ([String: Any]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "sloth")
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.backgroundColor = .black
        web.load(URLRequest(url: url))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) { context.coordinator.parent = self }

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "sloth")
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        var parent: QuizWebView
        init(_ parent: QuizWebView) { self.parent = parent }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let d = message.body as? [String: Any] else { return }
            switch d["type"] as? String {
            case "score":
                if let s = (d["s"] as? NSNumber)?.intValue, let c = (d["c"] as? NSNumber)?.intValue { parent.onScore(s, c) }
            case "share":
                parent.onShare(d)
            default: break
            }
        }
    }
}
