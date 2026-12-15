import Foundation
import UIKit

/// A poster found in Apple's iTunes catalogue (no account or key needed).
struct ArtworkHit: Identifiable, Hashable, Codable {
    var id: String { poster }
    let title: String
    let year: String
    let poster: String
    let minutes: Int?
}

/// Looks up posters (and running times) on iTunes when AlloCiné has none,
/// or to offer a second poster. Results are remembered on the phone.
@MainActor
final class Artwork {
    static let shared = Artwork()
    private var cache: [String: ArtworkHit] = [:]
    private var misses: Set<String> = []
    private var cacheURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("artwork.json")
    }

    init() {
        if let d = try? Data(contentsOf: cacheURL), let c = try? JSONDecoder().decode([String: ArtworkHit].self, from: d) { cache = c }
    }

    /// Search by any title, for films added by hand.
    func search(_ term: String) async -> [ArtworkHit] {
        guard let url = URL.with("https://itunes.apple.com/search",
                                 ["term": term, "country": "fr", "media": "movie", "entity": "movie", "limit": "15"]) else { return [] }
        guard let reply = try? await URLSession.shared.data(from: url),
              let res = try? JSONDecoder().decode(ITunesResults.self, from: reply.0) else { return [] }
        return res.results.compactMap { r in
            guard let art = r.artworkUrl100, let name = r.trackName else { return nil }
            return ArtworkHit(title: name, year: String((r.releaseDate ?? "").prefix(4)),
                              poster: art.replacingOccurrences(of: "100x100bb", with: "600x900bb"),
                              minutes: r.trackTimeMillis.map { Int($0 / 60000) })
        }
    }

    /// The best match for a film from the database (same title, released within a year).
    func lookup(_ f: Film) async -> ArtworkHit? {
        await match(key: f.id, title: f.title, orig: f.orig, year: f.year)
    }

    /// Searches iTunes for the title (original title first) and keeps a hit with the same name,
    /// released within a year when the year is known. Remembered under `key`, misses included.
    func match(key: String, title: String, orig: String?, year yearText: String?) async -> ArtworkHit? {
        if let hit = cache[key] { return hit }
        if misses.contains(key) { return nil }
        let names = [title, orig].compactMap { $0 }.map { $0.folded }
        let year = Int(yearText ?? "") ?? 0
        var found: ArtworkHit?
        for term in [orig, title].compactMap({ $0 }) where found == nil {
            let hits = await search(term)
            found = hits.first { h in
                let t = h.title.folded
                let y = Int(h.year) ?? 0
                let sameName = names.contains { $0 == t || (t.count > 4 && ($0.hasPrefix(t) || t.hasPrefix($0))) }
                return sameName && (y == 0 || abs(y - year) <= 1)
            }
        }
        if let found {
            cache[key] = found
            if let d = try? JSONEncoder().encode(cache) { try? d.write(to: cacheURL, options: .atomic) }
        } else {
            misses.insert(key)
        }
        return found
    }
}

extension Artwork {
    /// A poster link for a film known only by its title (and year, when we have it),
    /// for films whose own poster is missing. Same matching rules as `lookup`.
    func poster(title: String, orig: String?, year: String?) async -> String? {
        let key = "title:" + [title, orig ?? "", year ?? ""].joined(separator: "|").folded
        return await match(key: key, title: title, orig: orig, year: year)?.poster
    }
}

/// Poster images: in memory for scrolling, and as files on the phone so they still show offline.
/// `prefetch` downloads ahead the posters you're likely to need (sessions, your films, quizzes).
@MainActor
final class PosterCache {
    static let shared = PosterCache()
    private let mem = NSCache<NSString, UIImage>()
    private var running: [String: Task<UIImage?, Never>] = [:]
    private var prefetching = false
    private let session: URLSession = {
        let c = URLSessionConfiguration.default
        c.urlCache = nil  // the files below are the cache
        c.timeoutIntervalForRequest = 20
        return URLSession(configuration: c)
    }()
    nonisolated static let folder: URL = {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("Posters", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    init() { mem.countLimit = 400 }

    /// The file a poster is kept in: a stable name made from its address.
    nonisolated static func file(_ url: String) -> URL {
        var h: UInt64 = 1469598103934665603  // FNV-1a, 64 bits
        for b in url.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        let ext = (URL(string: url)?.pathExtension).flatMap { $0.isEmpty || $0.count > 4 ? nil : $0 } ?? "img"
        return folder.appendingPathComponent(String(h, radix: 16) + "." + ext)
    }

    func memory(_ url: String?) -> UIImage? {
        guard let url else { return nil }
        return mem.object(forKey: url as NSString)
    }

    func image(_ url: String?) async -> UIImage? {
        guard let url, URL(string: url) != nil else { return nil }
        if let hit = mem.object(forKey: url as NSString) { return hit }
        if let t = running[url] { return await t.value }
        let session = self.session
        let t = Task<UIImage?, Never> {
            await Task.detached(priority: .userInitiated) { () -> UIImage? in
                // On the phone already (works offline)
                let f = Self.file(url)
                if let data = try? Data(contentsOf: f), let img = UIImage(data: data) {
                    return img.preparingForDisplay() ?? img
                }
                guard let data = await Self.download(url, session: session), let img = UIImage(data: data) else { return nil }
                try? data.write(to: f, options: .atomic)
                return img.preparingForDisplay() ?? img
            }.value
        }
        running[url] = t
        let img = await t.value
        running[url] = nil
        if let img { mem.setObject(img, forKey: url as NSString) }
        return img
    }

    nonisolated private static func download(_ url: String, session: URLSession) async -> Data? {
        guard let u = URL(string: url) else { return nil }
        #if DEBUG
        // Testing offline: launch with SLOTH_NO_NETWORK=1 and posters can only come from the phone
        if ProcessInfo.processInfo.environment["SLOTH_NO_NETWORK"] == "1" { return nil }
        #endif
        for attempt in 0..<2 {
            if let (data, resp) = try? await session.data(from: u),
               (resp as? HTTPURLResponse).map({ (200..<300).contains($0.statusCode) }) ?? true,
               !data.isEmpty {
                return data
            }
            if attempt == 0 { try? await Task.sleep(nanoseconds: 600_000_000) }
        }
        return nil
    }

    /// Downloads the posters not on the phone yet, a few at a time, without decoding them.
    /// Files not used for 90 days are removed.
    func prefetch(_ urls: [String]) {
        guard !prefetching else { return }
        prefetching = true
        let session = self.session
        Task.detached(priority: .utility) {
            // Keep the order given (most wanted first), without repeats
            var seen = Set<String>()
            let missing = urls.filter { seen.insert($0).inserted && !FileManager.default.fileExists(atPath: Self.file($0).path) }
            await withTaskGroup(of: Void.self) { group in
                var it = missing.makeIterator()
                func next() -> Bool {
                    guard let url = it.next() else { return false }
                    group.addTask {
                        if let data = await Self.download(url, session: session), UIImage(data: data) != nil {
                            try? data.write(to: Self.file(url), options: .atomic)
                        }
                    }
                    return true
                }
                for _ in 0..<4 { if !next() { break } }
                while await group.next() != nil { _ = next() }
            }
            Self.trim(keep: Set(urls.map { Self.file($0).lastPathComponent }))
            await MainActor.run { PosterCache.shared.prefetching = false }
        }
    }

    nonisolated private static func trim(keep: Set<String>) {
        let fm = FileManager.default
        let limit = Date().addingTimeInterval(-90 * 86400)
        guard let files = try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey]) else { return }
        for f in files where !keep.contains(f.lastPathComponent) {
            let d = (try? f.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
            if d < limit { try? fm.removeItem(at: f) }
        }
    }
}

private struct ITunesResults: Decodable {
    let results: [ITunesItem]
}

private struct ITunesItem: Decodable {
    let trackName: String?
    let artworkUrl100: String?
    let releaseDate: String?
    let trackTimeMillis: Double?
}

extension Store {
    /// The posters to keep on the phone for offline use: films with sessions to come, this month's
    /// releases, every film you've seen (your quizzes and stats use them) and the film-of-the-day posters.
    var offlinePosterURLs: [String] {
        var urls: [String] = []
        let today = D.today
        let from = D.addDays(today, -35), to = D.addDays(today, 28)
        for (id, s) in showtimes {
            let upcoming = (s.cinemas ?? []).contains { ($0.times ?? [:]).keys.contains { $0 >= today } }
            if upcoming, let p = index[id]?.poster { urls.append(p) }
        }
        for f in films where f.date >= from && f.date <= to { if let p = f.poster { urls.append(p) } }
        for (id, e) in seen { if let p = index[id]?.poster ?? e.p { urls.append(p) } }
        // The film-of-the-day posters go last: there are thousands of them
        urls += Guess.shared.offlinePosterURLs
        return urls
    }

    /// After a refresh: fetch ahead the posters not on the phone yet.
    func keepPostersOffline() {
        PosterCache.shared.prefetch(offlinePosterURLs)
    }
}
