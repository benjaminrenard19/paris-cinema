import SwiftUI

// MARK: - Ratings shared between Sloth Cinema users (Firebase: anonymous sign-in + Firestore, over REST)

/// The Firebase project (console › Project settings › General). The web API key isn't a secret:
/// what protects the data is the Firestore rules (each phone can only write its own ratings).
/// While these are empty, everything about shared ratings stays hidden.
enum FirebaseConfig {
    static let projectId = "sloth-cinema"
    static let apiKey = ""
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
    private var lastSent: [String: Double]?

    private let defaults = UserDefaults.standard
    private var uid: String? {
        get { defaults.string(forKey: "communityUid") }
        set { defaults.set(newValue, forKey: "communityUid") }
    }
    private var refreshToken: String? {
        get { defaults.string(forKey: "communityRefresh") }
        set { defaults.set(newValue, forKey: "communityRefresh") }
    }

    /// Syncs a few seconds after the last change, so a burst of ratings makes one upload.
    func scheduleSync(_ mine: [String: Double], delay: Double = 3) {
        guard FirebaseConfig.isSet else { return }
        // Nothing new to send and fresh enough: no need to call
        if mine == lastSent, let d = lastSync, Date().timeIntervalSince(d) < 600 { return }
        pending?.cancel()
        pending = Task {
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            await sync(mine)
        }
    }

    /// Sends your ratings (or removes them when you stopped sharing), then reads everyone's.
    func sync(_ mine: [String: Double]) async {
        guard FirebaseConfig.isSet else { return }
        do {
            let token = try await signIn()
            guard let uid else { return }
            if CommunityCache.sharing, !mine.isEmpty {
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

    private func signIn() async throws -> String {
        if let t = idToken, tokenExpiry > Date().addingTimeInterval(60) { return t }
        let key = FirebaseConfig.apiKey
        if let r = refreshToken {
            var req = URLRequest(url: URL(string: "https://securetoken.googleapis.com/v1/token?key=\(key)")!)
            req.httpMethod = "POST"
            req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            req.httpBody = "grant_type=refresh_token&refresh_token=\(r)".data(using: .utf8)
            if let j = try? await json(req), let t = j["id_token"] as? String {
                idToken = t
                refreshToken = j["refresh_token"] as? String ?? r
                if let u = j["user_id"] as? String { uid = u }
                tokenExpiry = Date().addingTimeInterval(Double(j["expires_in"] as? String ?? "3600") ?? 3600)
                return t
            }
        }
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
        return t
    }

    // MARK: Firestore

    private var base: String {
        "https://firestore.googleapis.com/v1/projects/\(FirebaseConfig.projectId)/databases/(default)/documents/ratings"
    }

    /// ratings/<your anonymous id> = {r: {film id: stars}, ts}
    private func upload(_ mine: [String: Double], uid: String, token: String) async throws {
        var req = URLRequest(url: URL(string: base + "/" + uid)!)
        req.httpMethod = "PATCH"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let map = mine.mapValues { ["doubleValue": $0] }
        let body: [String: Any] = ["fields": [
            "r": ["mapValue": ["fields": map]],
            "ts": ["timestampValue": ISO8601DateFormatter().string(from: Date())]
        ]]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        _ = try await json(req)
    }

    private func remove(uid: String, token: String) async throws {
        var req = URLRequest(url: URL(string: base + "/" + uid)!)
        req.httpMethod = "DELETE"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        _ = try? await json(req)
    }

    /// Reads every user's ratings (a few hundred documents at most) and averages them per film.
    private func download(token: String) async throws {
        var sums: [String: (Double, Int)] = [:]
        var people = 0
        var page: String?
        repeat {
            var c = URLComponents(string: base)!
            c.queryItems = [URLQueryItem(name: "pageSize", value: "300")] + (page.map { [URLQueryItem(name: "pageToken", value: $0)] } ?? [])
            var req = URLRequest(url: c.url!)
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            let j = try await json(req)
            for doc in j["documents"] as? [[String: Any]] ?? [] {
                let fields = doc["fields"] as? [String: Any]
                let r = ((fields?["r"] as? [String: Any])?["mapValue"] as? [String: Any])?["fields"] as? [String: Any] ?? [:]
                guard !r.isEmpty else { continue }
                people += 1
                for (id, v) in r {
                    let d = v as? [String: Any]
                    let x = (d?["doubleValue"] as? Double) ?? (d?["integerValue"] as? String).flatMap(Double.init)
                    guard let x, x > 0, x <= 5 else { continue }
                    let s = sums[id] ?? (0, 0)
                    sums[id] = (s.0 + x, s.1 + 1)
                }
            }
            page = j["nextPageToken"] as? String
        } while page != nil
        users = people
        ratings = sums.mapValues { CommunityRating(average: $0.0 / Double($0.1), count: $0.1) }
        CommunityCache.ratings = ratings
    }

    private func json(_ req: URLRequest) async throws -> [String: Any] {
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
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
        if now {
            let mine = ratingsToShare
            Task { await Community.shared.sync(mine) }
        } else {
            Community.shared.scheduleSync(ratingsToShare)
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
                    Text(String(format: "%.1f", r.average))
                        .font(.system(size: 26, weight: .bold, design: .rounded)).monospacedDigit()
                    RatingStars(value: r.average, size: 11)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// My profile › Sloth Cinema users' ratings (only once Firebase is set up).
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
            } header: {
                Text("Sloth Cinema users' ratings")
            } footer: {
                Text("Your stars are shared without your name, and the average of everyone's shows on each film, as a sort order and in your year recap. Hide them, or stop sharing, at any time.")
            }
        }
    }
}
