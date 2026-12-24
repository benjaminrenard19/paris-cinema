import SwiftUI
import SafariServices

/// Web pages that open over the app, with Done to come back, instead of sending you to Safari.
/// The rest still leaves: the platforms open their own app to play the film, Maps guides you there,
/// and Google Calendar needs your Google account.
@MainActor
enum InAppWeb {
    /// The sites that only have something to read or watch, without signing in.
    private static let hosts: Set<String> = ["youtube.com", "allocine.fr", "imdb.com", "justwatch.com", "themoviedb.org",
                                             "github.com", "benjaminrenard19.github.io"]

    static func handles(_ url: URL) -> Bool {
        guard url.scheme == "https", var host = url.host()?.lowercased() else { return false }
        if host.hasPrefix("www.") { host.removeFirst(4) }
        return hosts.contains(host)
    }

    /// Every Link and openURL of the app goes through here (set on ContentView).
    static let action = OpenURLAction { url in
        handles(url) && show(url) ? .handled : .systemAction
    }

    /// Over whatever is on screen, sheets included. False when there is nowhere to show it.
    private static func show(_ url: URL) -> Bool {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let window = (scenes.first { $0.activationState == .foregroundActive } ?? scenes.first)?.keyWindow,
              var top = window.rootViewController else { return false }
        while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
        guard !(top is SFSafariViewController) else { return true }   // a double tap
        let page = SFSafariViewController(url: url)
        page.preferredControlTintColor = UIColor(Color.themeInk)
        top.present(page, animated: true)
        return true
    }
}
