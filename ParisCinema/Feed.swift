import Foundation

/// Where the app downloads its films. Claude updates this file every Tuesday evening.
enum Feed {
    static let repo = "benjaminrenard19/paris-cinema"
    static let url = URL(string: "https://raw.githubusercontent.com/\(repo)/main/data/paris-cinema.json")!
    static let page = URL(string: "https://github.com/\(repo)")!
    /// Sloth Cinema in the browser (docs/ on GitHub Pages), to share until the app is on TestFlight or the App Store.
    static let web = URL(string: "https://benjaminrenard19.github.io/paris-cinema/")!

    /// One of the big lists (3 to 12 MB). Without `asked`, it leaves mobile data alone: a copy already on this iPhone
    /// waits for Wi-Fi to be freshened (a month at most), and nothing big is fetched in Low Data Mode. The first copy, or one the user
    /// asks for, comes over any connection.
    static func big(_ url: URL, have: Bool, checked: Double = 0, asked: Bool = false) async -> Data? {
        var r = URLRequest(url: url)
        r.allowsConstrainedNetworkAccess = asked
        r.allowsExpensiveNetworkAccess = asked || !have || Date().timeIntervalSince1970 - checked > 30 * 86_400
        guard let (data, response) = try? await URLSession.shared.data(for: r),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return data
    }
}
