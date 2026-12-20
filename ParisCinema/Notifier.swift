import Foundation
import UserNotifications

/// One notification per confirmed plan, about when the film ends (start + 2 h 30).
struct PlanAlert {
    let id: String
    let title: String
    let cinema: String
    let end: Date
}

/// What the app should ask after a plan: rate the film, or pick a new day.
struct CheckIn: Identifiable, Equatable {
    let id: String       // film id
    let action: String   // "WATCHED", "NOT_YET" or "" (opened from the notification itself)
}

/// A tapped notification: a plan check-in (film + action), the week's releases or a cinema.
struct NotificationTap {
    var film = ""
    var action = ""
    var type = ""
    var value = ""
}

final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notifier()
    static let category = "PLAN_CHECKIN"

    private var onOpen: ((NotificationTap) -> Void)?
    private var pending: NotificationTap?
    /// Mailbox notes a push already showed (invitations to play the film of the day with friends, Push.swift):
    /// the app doesn't show them a second time when it reads its mailbox.
    private var pushedMail = Set<String>()
    private let pushedLock = NSLock()

    /// Called once at launch, so taps on a notification reach the app even when it was closed.
    func setUp() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let watched = UNNotificationAction(identifier: "WATCHED", title: String(localized: "I watched it: rate it"), options: [.foreground])
        let notYet = UNNotificationAction(identifier: "NOT_YET", title: String(localized: "Not yet: pick a new day"), options: [.foreground])
        let markSeen = UNNotificationAction(identifier: "MARK_SEEN", title: String(localized: "Mark as seen"), options: [])
        let cat = UNNotificationCategory(identifier: Self.category, actions: [watched, notYet, markSeen], intentIdentifiers: [], options: [])
        center.setNotificationCategories([cat])
    }

    func attach(_ handler: @escaping (NotificationTap) -> Void) {
        onOpen = handler
        if let p = pending {
            pending = nil
            handler(p)
        }
    }

    /// Asks once; iOS doesn't show the prompt again after you've answered.
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    /// Replaces all scheduled reminders: for each confirmed plan, one when the film ends, then again
    /// the next day at noon, two days later at 19:00 and a week later at noon, until you rate it or mark
    /// it as seen (the plan then goes, and so do its reminders). The app icon shows how many are waiting.
    func schedule(_ alerts: [PlanAlert]) {
        let now = Date()
        let cal = D.cal
        func at(_ base: Date, days: Int, hour: Int) -> Date? {
            guard let d = cal.date(byAdding: .day, value: days, to: base) else { return nil }
            return cal.date(bySettingHour: hour, minute: 0, second: 0, of: d)
        }
        var requests: [UNNotificationRequest] = []
        for a in alerts {
            let times: [(String, Date?)] = [("", a.end), ("-r1", at(a.end, days: 1, hour: 12)),
                                             ("-r2", at(a.end, days: 2, hour: 19)), ("-r3", at(a.end, days: 7, hour: 12))]
            for (suffix, date) in times {
                guard let date, date > now else { continue }
                let content = UNMutableNotificationContent()
                if suffix.isEmpty {
                    content.title = String(localized: "How was \(a.title)?")
                    content.body = String(localized: "Did you watch it at \(a.cinema)? Rate it, or pick another day.")
                } else {
                    content.title = String(localized: "Still to rate: \(a.title)")
                    content.body = String(localized: "You planned it on \(D.fmt(D.str(a.end), "EEEE d MMMM")) at \(a.cinema). Did you go? Rate it, or pick another day.")
                }
                content.sound = .default
                content.categoryIdentifier = Self.category
                content.threadIdentifier = "plan-" + a.id
                content.userInfo = ["film": a.id]
                // The badge: plans whose film is over by then and still not rated
                content.badge = NSNumber(value: alerts.filter { $0.end <= date }.count)
                let parts = cal.dateComponents([.timeZone, .year, .month, .day, .hour, .minute], from: date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                requests.append(UNNotificationRequest(identifier: "plan-" + a.id + suffix, content: content, trigger: trigger))
            }
        }
        let keep = Set(alerts.map { $0.id })
        let due = alerts.filter { $0.end <= now }.count
        replace(prefix: "plan-") { center in
            for r in requests { center.add(r) }
            // Delivered reminders stay in Notification Center until the film is rated or seen
            center.getDeliveredNotifications { list in
                let done = list.filter { n in
                    let id = n.request.identifier
                    guard id.hasPrefix("plan-"), let film = n.request.content.userInfo["film"] as? String else { return false }
                    return !keep.contains(film)
                }.map { $0.request.identifier }
                center.removeDeliveredNotifications(withIdentifiers: done)
            }
            center.setBadgeCount(due) { _ in }
        }
    }

    /// Removes the pending notifications whose id starts with a prefix, then adds the new ones.
    private func replace(prefix: String, then add: @escaping (UNUserNotificationCenter) -> Void) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { reqs in
            let old = reqs.map(\.identifier).filter { $0.hasPrefix(prefix) }
            center.removePendingNotificationRequests(withIdentifiers: old)
            add(center)
        }
    }

    /// The weekly "new films" notifications, replacing the previous ones.
    func scheduleReleases(_ items: [ReleaseAlert]) {
        // Built here (on the main thread), added once the old ones are gone.
        let requests: [UNNotificationRequest] = items.map { item in
            let content = UNMutableNotificationContent()
            let day = D.fmt(item.week, "EEEE d MMMM")
            content.title = String(localized: "New in cinemas 🍿")
            if item.titles.isEmpty {
                content.body = String(localized: "See the films out on \(day).")
            } else {
                let names = item.titles.prefix(3).joined(separator: ", ")
                content.body = item.titles.count > 3
                    ? String(localized: "\(item.titles.count) films out \(day): \(names)… Swipe through the posters.")
                    : String(localized: "Out \(day): \(names). Swipe through the posters.")
            }
            content.sound = .default
            content.userInfo = ["type": "releases", "week": item.week]
            let parts = D.cal.dateComponents([.timeZone, .year, .month, .day, .hour, .minute], from: item.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            return UNNotificationRequest(identifier: "releases-" + D.str(item.date), content: content, trigger: trigger)
        }
        replace(prefix: "releases-") { center in
            for r in requests { center.add(r) }
        }
    }

    /// The film of the day, one notification per day not played yet, replacing the previous ones.
    func scheduleGuess(_ days: [(day: String, number: Int)], minutes: Int) {
        let requests: [UNNotificationRequest] = days.compactMap { item in
            guard let date = D.date(item.day),
                  let at = D.cal.date(byAdding: .minute, value: minutes, to: date), at > Date() else { return nil }
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Film of the day 🎬")
            content.body = String(localized: "A well-known film is hiding. Guess a title and follow the clues: how many tries will you need?")
            content.sound = .default
            content.userInfo = ["type": "guess", "day": item.day]
            let parts = D.cal.dateComponents([.timeZone, .year, .month, .day, .hour, .minute], from: at)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            return UNNotificationRequest(identifier: "guess-" + item.day, content: content, trigger: trigger)
        }
        replace(prefix: "guess-") { center in
            for r in requests { center.add(r) }
        }
    }

    /// The awards season (Awards.swift): nomination days, the eve of each night, the results, replacing the previous ones.
    func scheduleAwards(_ items: [(id: String, at: Date, title: String, body: String, key: String)]) {
        let requests: [UNNotificationRequest] = items.map { item in
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .default
            content.userInfo = ["type": "awards", "day": item.key]
            let parts = D.cal.dateComponents([.timeZone, .year, .month, .day, .hour, .minute], from: item.at)
            return UNNotificationRequest(identifier: item.id, content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
        }
        replace(prefix: "awards-") { center in
            for r in requests { center.add(r) }
        }
    }

    /// A notification shown straight away (or as soon as iOS allows).
    func notifyNow(id: String, title: String, body: String, info: [String: String]) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.userInfo = info
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    private func markPushed(_ key: String) {
        _ = pushedLock.withLock { pushedMail.insert(key) }
    }

    /// A push already showed this mailbox note (it's still in Notification Centre, or was tapped or shown in the app).
    func wasPushed(_ key: String) async -> Bool {
        if pushedLock.withLock({ pushedMail.contains(key) }) { return true }
        let delivered = await UNUserNotificationCenter.current().deliveredNotifications()
        return delivered.contains { ($0.request.content.userInfo["mail"] as? String) == key }
    }

    // Show the banner even when the app is open.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // A pushed invitation the app has already announced itself (it read its mailbox first): keep quiet
        if let mail = notification.request.content.userInfo["mail"] as? String {
            markPushed(mail)
            let id = "duo-" + mail
            center.getDeliveredNotifications { delivered in
                center.getPendingNotificationRequests { pending in
                    let shown = delivered.contains { $0.request.identifier == id } || pending.contains { $0.identifier == id }
                    completionHandler(shown ? [] : [.banner, .list, .sound])
                }
            }
            return
        }
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        if let mail = info["mail"] as? String { markPushed(mail) }
        var tap = NotificationTap()
        tap.film = info["film"] as? String ?? ""
        tap.action = response.actionIdentifier
        tap.type = info["type"] as? String ?? ""
        tap.value = (info["week"] as? String) ?? (info["cinema"] as? String) ?? (info["day"] as? String) ?? (info["value"] as? String) ?? ""
        DispatchQueue.main.async {
            if let h = self.onOpen { h(tap) } else { self.pending = tap }
            completionHandler()
        }
    }
}
