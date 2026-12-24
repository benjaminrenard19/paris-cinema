import SwiftUI
import Security

// MARK: - Ratings shared between Sloth Cinema users (Firebase: anonymous sign-in + Realtime Database, over REST)

/// The Firebase project (console › Project settings › General). The web API key isn't a secret:
/// what protects the data is the database rules (each phone can only write its own ratings).
/// While the key is empty, everything about shared ratings stays hidden.
enum FirebaseConfig {
    static let projectId = "sloth-cinema"
    static let databaseURL = "https://sloth-cinema-default-rtdb.europe-west1.firebasedatabase.app"
    static let apiKey = "AIzaSyDhwNYb_7czm9aA0qL_mdWTstSP864TR_w"
    static var isSet: Bool { !projectId.isEmpty && !apiKey.isEmpty }
}

struct CommunityRating: Hashable {
    let average: Double
    let count: Int
}

/// The latest shared ratings, readable from anywhere (the sort orders use it).
enum CommunityCache {
    static var ratings: [String: CommunityRating] = [:]
    /// Shown, and offered as a sort order, when Firebase is set up and you haven't hidden them.
    static var visible: Bool {
        FirebaseConfig.isSet && (UserDefaults.standard.object(forKey: "communityShow") as? Bool ?? true)
    }
    static var sharing: Bool { UserDefaults.standard.object(forKey: "communityShare") as? Bool ?? true }
}

@Observable @MainActor
final class Community {
    static let shared = Community()

    var ratings: [String: CommunityRating] = [:]
    var users = 0
    var lastSync: Date?
    var problem: String?

    private var idToken: String?
    private var tokenExpiry = Date.distantPast
    private var pending: Task<Void, Never>?
    private var signingIn: Task<String, Error>?
    private var lastSent: [String: Double]?

    private let defaults = UserDefaults.standard
    /// Your anonymous id, also kept in the Keychain: it survives deleting the app and, with iCloud Keychain,
    /// moves to a new iPhone, so your weekly cloud backup can be found again.
    private var uid: String? {
        get { defaults.string(forKey: "communityUid") ?? Keychain.get("communityUid") }
        set { defaults.set(newValue, forKey: "communityUid"); Keychain.set(newValue, for: "communityUid") }
    }
    private var refreshToken: String? {
        get { defaults.string(forKey: "communityRefresh") ?? Keychain.get("communityRefresh") }
        set { defaults.set(newValue, forKey: "communityRefresh"); Keychain.set(newValue, for: "communityRefresh") }
    }

    /// Copies the id on this phone (e.g. just restored from a backup) into the Keychain.
    func rememberIdentity() {
        if let u = defaults.string(forKey: "communityUid") { Keychain.set(u, for: "communityUid") }
        if let r = defaults.string(forKey: "communityRefresh") { Keychain.set(r, for: "communityRefresh") }
    }

    /// True when an id from an earlier install exists: there may be a cloud backup to bring back.
    var hasIdentity: Bool { uid != nil }

    /// Syncs a few seconds after the last change, so a burst of ratings makes one upload.
    func scheduleSync(_ mine: [String: Double], keep: Bool = false, delay: Double = 3) {
        guard FirebaseConfig.isSet else { return }
        // Nothing new to send and fresh enough: no need to call
        if mine == lastSent, let d = lastSync, Date().timeIntervalSince(d) < 600 { return }
        pending?.cancel()
        pending = Task {
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            await sync(mine, keep: keep)
        }
    }

    /// Sends your ratings (or removes them when you stopped sharing), then reads everyone's.
    /// `keep`: your lists aren't settled on this iPhone, so what you shared before stays as it is.
    func sync(_ mine: [String: Double], keep: Bool = false) async {
        guard FirebaseConfig.isSet else { return }
        do {
            let token = try await signIn()
            guard let uid else { return }
            if keep {
                // Only read
            } else if CommunityCache.sharing, !mine.isEmpty {
                try await upload(mine, uid: uid, token: token)
                lastSent = mine
            } else {
                try await remove(uid: uid, token: token)
            }
            try await download(token: token)
            lastSync = Date()
            problem = nil
        } catch {
            problem = String(localized: "Couldn't reach the shared ratings. They'll update next time.")
        }
    }

    // MARK: Anonymous sign-in

    /// One sign-in at a time: everything that asks meanwhile waits for the same answer (two at once on a
    /// first launch would make two accounts).
    private func signIn() async throws -> String {
        if let t = idToken, tokenExpiry > Date().addingTimeInterval(60) { return t }
        if let signingIn { return try await signingIn.value }
        let task = Task { try await openSession() }
        signingIn = task
        defer { signingIn = nil }
        return try await task.value
    }

    /// Signs in to your account. A new one is made only when there is none yet, or when Firebase says yours no
    /// longer exists: a server error or a bad connection throws instead, and the next call tries again. A new
    /// account would lose the cloud backup, the friends and the leaderboard entry kept under the old id.
    private func openSession() async throws -> String {
        var known: [String] = []
        for r in [refreshToken, Keychain.get("communityRefresh")] {
            if let r, !known.contains(r) { known.append(r) }
        }
        for r in known {
            if let t = try await refreshSession(r) { return t }
        }
        let key = FirebaseConfig.apiKey
        var req = URLRequest(url: URL(string: "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=\(key)")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["returnSecureToken": true])
        let j = try await json(req)
        guard let t = j["idToken"] as? String, let u = j["localId"] as? String else { throw URLError(.userAuthenticationRequired) }
        idToken = t
        uid = u
        refreshToken = j["refreshToken"] as? String
        tokenExpiry = Date().addingTimeInterval(Double(j["expiresIn"] as? String ?? "3600") ?? 3600)
        // The old account's cloud backup is out of reach: this one needs its own
        if !known.isEmpty { Backup.cloudBackupAt = nil }
        return t
    }

    /// What Firebase answers when an account can't come back (deleted, or its token is no longer valid).
    private static let accountGone = ["USER_NOT_FOUND", "TOKEN_EXPIRED", "INVALID_REFRESH_TOKEN"]

    /// A new session for a saved account: nil when Firebase says that account is gone, an error for anything else.
    private func refreshSession(_ r: String) async throws -> String? {
        var req = URLRequest(url: URL(string: "https://securetoken.googleapis.com/v1/token?key=\(FirebaseConfig.apiKey)")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = "grant_type=refresh_token&refresh_token=\(r)".data(using: .utf8)
        let (data, resp) = try await URLSession.shared.data(for: req)
        let j = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        if status == 400, let m = (j["error"] as? [String: Any])?["message"] as? String,
           Self.accountGone.contains(where: { m.hasPrefix($0) }) { return nil }
        guard (200..<300).contains(status), let t = j["id_token"] as? String else { throw URLError(.badServerResponse) }
        idToken = t
        refreshToken = j["refresh_token"] as? String ?? r
        if let u = j["user_id"] as? String { uid = u }
        tokenExpiry = Date().addingTimeInterval(Double(j["expires_in"] as? String ?? "3600") ?? 3600)
        return t
    }

    // MARK: Realtime Database

    /// ratings/<your anonymous id>.json?auth=<token>
    private func url(_ path: String, token: String) -> URL? {
        var c = URLComponents(string: FirebaseConfig.databaseURL + "/" + path + ".json")
        c?.queryItems = [URLQueryItem(name: "auth", value: token)]
        return c?.url
    }

    /// ratings/<your anonymous id> = {r: {film id: stars}, ts: time in ms}
    private func upload(_ mine: [String: Double], uid: String, token: String) async throws {
        guard let u = url("ratings/" + uid, token: token) else { return }
        var req = URLRequest(url: u)
        req.httpMethod = "PUT"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["r": mine, "ts": Int(Date().timeIntervalSince1970 * 1000)])
        _ = try await json(req)
    }

    private func remove(uid: String, token: String) async throws {
        guard let u = url("ratings/" + uid, token: token) else { return }
        var req = URLRequest(url: u)
        req.httpMethod = "DELETE"
        _ = try? await json(req)
    }

    /// Reads every user's ratings in one go and averages them per film.
    private func download(token: String) async throws {
        guard let u = url("ratings", token: token) else { return }
        let all = try await json(URLRequest(url: u))
        var sums: [String: (Double, Int)] = [:]
        var people = 0
        for (_, doc) in all {
            guard let r = (doc as? [String: Any])?["r"] as? [String: Any], !r.isEmpty else { continue }
            people += 1
            for (id, v) in r {
                guard let x = (v as? NSNumber)?.doubleValue, x > 0, x <= 5 else { continue }
                let s = sums[id] ?? (0, 0)
                sums[id] = (s.0 + x, s.1 + 1)
            }
        }
        users = people
        ratings = sums.mapValues { CommunityRating(average: $0.0 / Double($0.1), count: $0.1) }
        CommunityCache.ratings = ratings
    }

    /// Saves a quiz under a short random name: quiz.html?k=<name> instead of the whole quiz in the link.
    func shortQuiz(_ code: String) async -> String? {
        guard FirebaseConfig.isSet, let token = try? await signIn() else { return nil }
        let letters = Array("abcdefghijkmnpqrstuvwxyz23456789")
        let key = String((0..<7).map { _ in letters.randomElement()! })
        guard let u = url("quizzes/" + key, token: token) else { return nil }
        var req = URLRequest(url: u)
        req.httpMethod = "PUT"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: code, options: .fragmentsAllowed)
        guard (try? await json(req)) != nil else { return nil }
        return key
    }

    // MARK: Film of the day

    /// guess/<day>/<your anonymous id> = tries (0 when you gave up). Only while you share anonymously. False when it couldn't be sent.
    func postGuess(day: String, tries: Int) async -> Bool {
        guard FirebaseConfig.isSet, CommunityCache.sharing else { return true }
        guard let token = try? await signIn(), let uid,
              let u = url("guess/\(day)/\(uid)", token: token) else { return false }
        var req = URLRequest(url: u)
        req.httpMethod = "PUT"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: tries, options: .fragmentsAllowed)
        return (try? await json(req)) != nil
    }

    /// Every player's result for a day: tries, or 0 for those who gave up.
    func guessResults(day: String) async -> [Int]? {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let u = url("guess/" + day, token: token),
              let all = try? await json(URLRequest(url: u)) else { return nil }
        return all.values.compactMap { ($0 as? NSNumber)?.intValue }
    }

    /// guessAt/<day>/<your anonymous id> = the server's time when you found the film, written once,
    /// and only when you found it on the day itself: it says in what order players found it.
    func postFound(day: String) async -> Bool {
        guard FirebaseConfig.isSet, CommunityCache.sharing else { return true }
        guard let token = try? await signIn(), let uid,
              let u = url("guessAt/\(day)/\(uid)", token: token) else { return false }
        var req = URLRequest(url: u)
        req.httpMethod = "PUT"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: [".sv": "timestamp"])
        return (try? await json(req)) != nil
    }

    /// Takes your result for a day back (its film was replaced): guess/<day>/<id> and guessAt/<day>/<id>.
    func deleteGuess(day: String) async {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let uid else { return }
        for path in ["guess/\(day)/\(uid)", "guessAt/\(day)/\(uid)"] {
            guard let u = url(path, token: token) else { continue }
            var req = URLRequest(url: u)
            req.httpMethod = "DELETE"
            _ = try? await json(req)
        }
    }

    /// When each player found a day's film (anonymous id → milliseconds), to place you in the order of finders.
    func foundTimes(day: String) async -> (mine: Double?, all: [Double])? {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let u = url("guessAt/" + day, token: token),
              let all = try? await json(URLRequest(url: u)) else { return nil }
        let mine = uid.flatMap { (all[$0] as? NSNumber)?.doubleValue }
        return (mine, all.values.compactMap { ($0 as? NSNumber)?.doubleValue })
    }

    // MARK: Leaderboard

    /// Your anonymous id, to find yourself in the leaderboard.
    var myId: String? { uid }

    /// players/<your anonymous id> = {n: name, a: animal, s: {day: points}, ts}
    func putPlayer(_ doc: [String: Any]) async -> Bool {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let uid,
              let u = url("players/" + uid, token: token) else { return false }
        var req = URLRequest(url: u)
        req.httpMethod = "PUT"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: doc)
        return (try? await json(req)) != nil
    }

    func deletePlayer() async {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let uid,
              let u = url("players/" + uid, token: token) else { return }
        var req = URLRequest(url: u)
        req.httpMethod = "DELETE"
        _ = try? await json(req)
    }

    /// Every player in the leaderboard.
    func players() async -> [String: Any]? {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let u = url("players", token: token) else { return nil }
        return try? await json(URLRequest(url: u))
    }

    // MARK: Weekly cloud backup: backups/<your anonymous id> = {j: the backup file as text, ts: time in ms}

    func uploadBackup(_ data: Data) async -> Bool {
        guard FirebaseConfig.isSet, let text = String(data: data, encoding: .utf8),
              let token = try? await signIn(), let uid, let u = url("backups/" + uid, token: token) else { return false }
        var req = URLRequest(url: u)
        req.httpMethod = "PUT"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["j": text, "ts": Int(Date().timeIntervalSince1970 * 1000)])
        return (try? await json(req)) != nil
    }

    /// failed: the server couldn't be asked, so there may well be a backup.
    enum CloudBackup { case found(data: Data, date: Date), none, failed }

    /// Your cloud backup and when it was made, if there is one. Never creates an id when there was none.
    func downloadBackup() async -> CloudBackup {
        guard FirebaseConfig.isSet, hasIdentity else { return .none }
        guard let token = try? await signIn(), let uid, let u = url("backups/" + uid, token: token),
              let j = try? await json(URLRequest(url: u)) else { return .failed }
        guard let text = j["j"] as? String, let data = text.data(using: .utf8) else { return .none }
        let ms = (j["ts"] as? NSNumber)?.doubleValue ?? 0
        return .found(data: data, date: Date(timeIntervalSince1970: ms / 1000))
    }

    func removeBackup() async {
        guard FirebaseConfig.isSet, hasIdentity, let token = try? await signIn(), let uid,
              let u = url("backups/" + uid, token: token) else { return }
        var req = URLRequest(url: u)
        req.httpMethod = "DELETE"
        _ = try? await json(req)
    }

    /// Adds a document under a new random key (path/<key>), with your anonymous id as u.
    func post(_ path: String, _ doc: [String: Any]) async -> Bool {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let uid, let u = url(path, token: token) else { return false }
        var req = URLRequest(url: u)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: doc.merging(["u": uid]) { a, _ in a })
        return (try? await json(req)) != nil
    }

    // MARK: Friends: friends/<your id> = your quiz card, mail/<your id>/<key> = scores and friend adds for you

    /// Publishes your quiz card: {n: name, a: animal, q: the quiz (as in a #z… link), p: period, c: questions, ts}.
    func putFriendCard(_ doc: [String: Any]) async -> Bool {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let uid,
              let u = url("friends/" + uid, token: token) else { return false }
        var req = URLRequest(url: u)
        req.httpMethod = "PUT"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: doc)
        return (try? await json(req)) != nil
    }

    /// A friend's quiz card: empty when they haven't published one, nil when the server can't be reached.
    func friendCard(_ id: String) async -> [String: Any]? {
        guard FirebaseConfig.isSet, Self.validId(id), let token = try? await signIn(),
              let u = url("friends/" + id, token: token), let j = try? await json(URLRequest(url: u)) else { return nil }
        return j
    }

    /// Leaves a note in a friend's mailbox: {k: "s" (score) or "f" (added you), n, a, s, c, u: your id, ts}.
    func sendMail(to id: String, _ doc: [String: Any]) async -> Bool {
        guard Self.validId(id), id != uid else { return false }
        return await post("mail/" + id, doc.merging(["ts": Int(Date().timeIntervalSince1970 * 1000)]) { a, _ in a })
    }

    /// Like `sendMail`, kept and sent again at the next launches when it can't leave now (two weeks at most).
    func sendMailSurely(to id: String, _ doc: [String: Any]) async {
        guard Self.validId(id), id != uid, !(await sendMail(to: id, doc)) else { return }
        let waiting = UserDefaults.standard.array(forKey: Self.mailKey) as? [[String: Any]] ?? []
        UserDefaults.standard.set(Array((waiting + [["to": id, "doc": doc, "at": Date()]]).suffix(50)), forKey: Self.mailKey)
    }

    private static let mailKey = "mailUnsent"

    func sendWaitingMail() async {
        guard let waiting = UserDefaults.standard.array(forKey: Self.mailKey) as? [[String: Any]], !waiting.isEmpty else { return }
        UserDefaults.standard.removeObject(forKey: Self.mailKey)
        for m in waiting {
            guard let id = m["to"] as? String, let doc = m["doc"] as? [String: Any], let at = m["at"] as? Date,
                  Date().timeIntervalSince(at) < 14 * 86_400 else { continue }
            if await sendMail(to: id, doc) { continue }
            let left = UserDefaults.standard.array(forKey: Self.mailKey) as? [[String: Any]] ?? []
            UserDefaults.standard.set(left + [m], forKey: Self.mailKey)
        }
    }

    /// What's in your mailbox, by key. Never creates an id.
    func mail() async -> [String: [String: Any]]? {
        guard FirebaseConfig.isSet, hasIdentity, let token = try? await signIn(), let uid,
              let u = url("mail/" + uid, token: token), let j = try? await json(URLRequest(url: u)) else { return nil }
        return j.compactMapValues { $0 as? [String: Any] }
    }

    func deleteMail(_ key: String) async {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let uid,
              let u = url("mail/\(uid)/\(key)", token: token) else { return }
        var req = URLRequest(url: u)
        req.httpMethod = "DELETE"
        _ = try? await json(req)
    }

    /// Makes sure you have an anonymous id (signing in once if needed), for your friend link.
    func ensureId() async -> String? {
        if let uid { return uid }
        guard FirebaseConfig.isSet else { return nil }
        _ = try? await signIn()
        return uid
    }

    /// Firebase ids are letters and digits; anything else in a link is refused.
    static func validId(_ s: String) -> Bool {
        (10...64).contains(s.count) && s.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
    }

    private func json(_ req: URLRequest) async throws -> [String: Any] {
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        return (try? JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)) as? [String: Any] ?? [:]
    }
}

extension Store {
    /// Your ratings for films the app knows (custom films stay on the phone).
    var ratingsToShare: [String: Double] {
        var out: [String: Double] = [:]
        for (id, s) in seen where s.value > 0 && index[id] != nil { out[id] = s.value }
        return out
    }

    func syncCommunity(now: Bool = false) {
        guard FirebaseConfig.isSet else { return }
        // Without your lists (damaged, or a new install whose backup is still to be restored), sending would take
        // your shared ratings away
        let mine = ratingsToShare
        let newInstall = Backup.cloudOn && Backup.cloudBackupAt == nil && !UserDefaults.standard.bool(forKey: "cloudReplaceOK")
        let keep = CommunityCache.sharing && (listsUnsure || newInstall && (mine.isEmpty || cloudOffer != nil)
                                              || mine.isEmpty && seen.values.contains { $0.value > 0 })
        if now {
            Task { await Community.shared.sync(mine, keep: keep) }
        } else {
            Community.shared.scheduleSync(mine, keep: keep)
        }
    }

    /// What Sloth Cinema users think of a film, when shown and rated by someone.
    func communityRating(_ id: String) -> CommunityRating? {
        guard CommunityCache.visible else { return nil }
        return Community.shared.ratings[id]
    }

    /// The film Sloth Cinema users rated best among that year's releases (2 ratings or more once
    /// the app has a few users).
    func communityBest(year: Int) -> (film: Film, rating: CommunityRating)? {
        guard CommunityCache.visible else { return nil }
        let minCount = Community.shared.users >= 4 ? 2 : 1
        let y = String(year)
        return Community.shared.ratings
            .compactMap { id, r -> (Film, CommunityRating)? in
                guard r.count >= minCount, let f = index[id], f.date.hasPrefix(y) else { return nil }
                return (f, r)
            }
            .max { a, b in a.1.average != b.1.average ? a.1.average < b.1.average : a.1.count < b.1.count }
            .map { (film: $0.0, rating: $0.1) }
    }
}

/// The fourth tile in a film's ratings: Sloth Cinema users.
struct CommunityLine: View {
    @Environment(Store.self) private var store
    let filmId: String

    var body: some View {
        if CommunityCache.visible {
            let r = store.communityRating(filmId)
            HStack(spacing: 10) {
                Text("🦥").font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sloth Cinema users").font(.subheadline.weight(.semibold))
                    Text(r.map { $0.count == 1 ? String(localized: "1 rating") : String(localized: "\($0.count) ratings") }
                         ?? String(localized: "No rating yet: be the first"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if let r {
                    Text(String(format: "%.1f", locale: StoryText.locale, r.average))
                        .font(.system(size: 26, weight: .bold, design: .rounded)).monospacedDigit()
                    RatingStars(value: r.average, size: 11)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// Settings › Users' ratings (only once Firebase is set up).
struct CommunitySettings: View {
    @Environment(Store.self) private var store
    @AppStorage("communityShow") private var show = true
    @AppStorage("communityShare") private var share = true

    var body: some View {
        if FirebaseConfig.isSet {
            let c = Community.shared
            Section {
                Toggle("Show Sloth Cinema users' ratings", isOn: $show)
                Toggle("Share my ratings, anonymously", isOn: $share)
                    .onChange(of: share) { _, _ in store.syncCommunity(now: true) }
                if let d = c.lastSync {
                    LabeledContent("Users who rated", value: "\(c.users)")
                    LabeledContent("Last update", value: d.formatted(date: .omitted, time: .shortened))
                }
                if let p = c.problem { Text(p).font(.footnote).foregroundStyle(.secondary) }
            } footer: {
                Text("Your stars are shared without your name, and the average of everyone's shows on each film, as a sort order and in your year recap. Hide them, or stop sharing, at any time.")
            }
        }
    }
}

/// A few strings in the Keychain, synced by iCloud Keychain when it's on.
enum Keychain {
    private static func query(_ key: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "SlothCinema",
         kSecAttrAccount as String: key,
         kSecAttrSynchronizable as String: kCFBooleanTrue as Any]
    }

    static func get(_ key: String) -> String? {
        var q = query(key)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }

    static func set(_ value: String?, for key: String) {
        let q = query(key)
        guard let value, let d = value.data(using: .utf8) else { SecItemDelete(q as CFDictionary); return }
        if get(key) == value { return }
        let attrs: [String: Any] = [kSecValueData as String: d,
                                    kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock]
        if SecItemUpdate(q as CFDictionary, attrs as CFDictionary) == errSecItemNotFound {
            SecItemAdd(q.merging(attrs) { a, _ in a } as CFDictionary, nil)
        }
    }
}

// MARK: - Awards ballots: ballots/<your id>/<ceremony> = {n: name, a: animal, b: your picks as JSON, ts}

extension Community {
    func putBallot(_ key: String, _ doc: [String: Any]) async -> Bool {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let uid,
              let u = url("ballots/\(uid)/\(key)", token: token) else { return false }
        var req = URLRequest(url: u)
        req.httpMethod = "PUT"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: doc)
        return (try? await json(req)) != nil
    }

    /// A friend's ballot for a ceremony: empty when they have none, nil when the server can't be reached.
    func ballot(of id: String, _ key: String) async -> [String: Any]? {
        guard FirebaseConfig.isSet, Self.validId(id), let token = try? await signIn(),
              let u = url("ballots/\(id)/\(key)", token: token) else { return nil }
        return try? await json(URLRequest(url: u))
    }
}

// MARK: - Private tournaments: tournaments/<id> = {o: owner, n: name, g: game, f, t: first and last day, k: invite code,
// i: {invited id: true or the code}, m: {member id: {n, a, ts}}, s: {member id: {day: points}}, b: {member id: ballot}, ts}.
// Only the invited and the members can read one. tournamentNames/<folded name> = id keeps names unique.

extension Community {
    enum Write { case put, patch, delete }

    enum ReadResult { case data([String: Any]), refused, failed }

    /// Reads a path: refused when the rules say no (not invited, taken out, or deleted), [:] when it's empty.
    func read(_ path: String) async -> ReadResult {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let u = url(path, token: token),
              let (data, resp) = try? await URLSession.shared.data(for: URLRequest(url: u)),
              let http = resp as? HTTPURLResponse else { return .failed }
        if http.statusCode == 401 || http.statusCode == 403 { return .refused }
        guard (200..<300).contains(http.statusCode) else { return .failed }
        return .data((try? JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)) as? [String: Any] ?? [:])
    }

    /// Writes a path ("" for a multi-path update from the top). True when the server took it.
    func write(_ path: String, _ how: Write, _ value: Any? = nil) async -> Bool {
        guard FirebaseConfig.isSet, let token = try? await signIn(), let u = url(path, token: token) else { return false }
        var req = URLRequest(url: u)
        req.httpMethod = how == .put ? "PUT" : how == .patch ? "PATCH" : "DELETE"
        if let value {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try? JSONSerialization.data(withJSONObject: value, options: .fragmentsAllowed)
        }
        return (try? await json(req)) != nil
    }
}
