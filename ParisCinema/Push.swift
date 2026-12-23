import SwiftUI
import UserNotifications

// MARK: - Push notifications (only for invitations to play the film of the day with friends)
//
// An invitation gives 60 seconds to join, and the app reads its mailbox only while it's open. So the phone
// registers with Apple, and keeps its push address in push/<your id> = {t: token, e: "prod" / "sandbox",
// l: "fr" / "en"}, which only the server reads. The server's function (functions/index.js) sends one push
// per invitation. A phone registers once you have friends and have allowed notifications.

final class PushDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        Task { @MainActor in await Push.shared.save(token) }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("Push registration failed: \(error.localizedDescription)")
    }
}

@MainActor
final class Push {
    static let shared = Push()
    private let savedKey = "pushSaved"

    private var environment: String {
        #if DEBUG
        return "sandbox"
        #else
        return "prod"
        #endif
    }

    private var language: String { (Bundle.main.preferredLocalizations.first ?? "en").hasPrefix("fr") ? "fr" : "en" }

    /// When the app opens: register if you have friends and notifications are allowed.
    func registerIfUseful() async {
        guard FirebaseConfig.isSet, !FriendsHub.shared.friends.isEmpty else { return }
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
        UIApplication.shared.registerForRemoteNotifications()
    }

    /// Writes the push address, unless it's the one already there.
    func save(_ token: String) async {
        guard let me = await Community.shared.ensureId() else { return }
        let stamp = "\(me)|\(token)|\(environment)|\(language)"
        guard UserDefaults.standard.string(forKey: savedKey) != stamp else { return }
        if await Community.shared.write("push/" + me, .put, ["t": token, "e": environment, "l": language]) {
            UserDefaults.standard.set(stamp, forKey: savedKey)
        }
    }
}
