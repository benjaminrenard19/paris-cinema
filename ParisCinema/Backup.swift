import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Your profile in one file: for a new iPhone, a reinstall, or the TestFlight / App Store version

/// Everything that is yours: OTW, watched films and ratings, plans, cinemas, the people you go with,
/// your profile (name, animal, birthday), your film-of-the-day games and every setting.
/// Film data isn't in it: it comes from GitHub.
enum Backup {
    static let fileName = "Sloth Cinema backup.json"
    /// iOS's own keys, and ones that only make sense on this phone.
    static let skipPrefixes = ["Apple", "NS", "AK", "com.apple", "PK", "INNext", "WebKit", "MSV", "Carp", "_"]
    static let skipKeys: Set<String> = ["linkedBookmark", "linkedName", "backupFolder", "lastFeedCheck", "historyCheckedAt",
                                        "calId", "calSync", "calEvents", "lastBackupAt", "cloudBackupAt", "listsLost", "guessUnsent", "mailUnsent",
                                        "communityUid", "communityRefresh"]

    static func keep(_ key: String) -> Bool {
        !skipKeys.contains(key) && !skipPrefixes.contains { key.hasPrefix($0) }
    }

    /// Settings as JSON: dates and raw data (the Hall of Fame order…) are wrapped so they come back as they were.
    static func encode(_ v: Any) -> Any? {
        switch v {
        case let d as Data: return ["$data": d.base64EncodedString()]
        case let d as Date: return ["$date": d.timeIntervalSince1970]
        case let a as [Any]: return a.compactMap(encode)
        case let m as [String: Any]: return m.compactMapValues(encode)
        default: return JSONSerialization.isValidJSONObject([v]) ? v : nil
        }
    }

    static func decode(_ v: Any) -> Any {
        switch v {
        case let m as [String: Any]:
            if m.count == 1, let s = m["$data"] as? String, let d = Data(base64Encoded: s) { return d }
            if m.count == 1, let t = m["$date"] as? Double { return Date(timeIntervalSince1970: t) }
            return m.mapValues(decode)
        case let a as [Any]: return a.map(decode)
        default: return v
        }
    }

    /// Reads a picked file, asking iCloud Drive to download it first if it's only in the cloud.
    static func read(_ url: URL) -> Data? {
        if let d = try? Data(contentsOf: url) { return d }
        try? FileManager.default.startDownloadingUbiquitousItem(at: url)
        var out: Data?
        var err: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &err) { u in out = try? Data(contentsOf: u) }
        return out
    }

    static var lastBackupAt: Date? {
        get { UserDefaults.standard.object(forKey: "lastBackupAt") as? Date }
        set { UserDefaults.standard.set(newValue, forKey: "lastBackupAt") }
    }
}

extension Store {
    /// What the backup holds, without its date: {"user" (the lists), "settings"}.
    private func backupContent() -> [String: Any] {
        let user = (try? Data(contentsOf: userURL)).flatMap { try? JSONSerialization.jsonObject(with: $0) } ?? [String: Any]()
        var settings: [String: Any] = [:]
        for (k, v) in UserDefaults.standard.dictionaryRepresentation() where Backup.keep(k) {
            if let e = Backup.encode(v) { settings[k] = e }
        }
        return ["user": user, "settings": settings]
    }

    /// The backup as JSON: {"app", "version", "savedAt", "user", "settings"}.
    func backupData() -> Data? {
        var obj = backupContent()
        obj["app"] = "Sloth Cinema"
        obj["version"] = 2
        obj["savedAt"] = ISO8601DateFormatter().string(from: Date())
        return try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys])
    }

    /// A fresh copy in the app's temporary folder, to share or save.
    func backupFile() -> URL? {
        guard let data = backupData() else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(Backup.fileName)
        do { try data.write(to: url, options: .atomic) } catch { return nil }
        return url
    }

    /// Adds a backup's lists to the phone's (nothing on the phone is deleted) and applies its settings.
    @discardableResult
    func restoreBackup(from url: URL) -> Bool {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard let data = Backup.read(url) else {
            message = String(localized: "This file couldn't be opened. In Files, download it first, then try again.")
            return false
        }
        return restoreBackup(data)
    }

    @discardableResult
    func restoreBackup(_ data: Data) -> Bool {
        guard let parsed = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            message = String(localized: "This isn't a Sloth Cinema backup.")
            return false
        }
        // Three shapes: this backup {"app", "user", "settings"}, the older "Share my lists" user.json
        // {"favs", "seen", "plans", …}, or a page export with a "user" key.
        let listKeys: Set<String> = ["favs", "seen", "plans", "myCinemas", "extraCinemas", "home"]
        var obj = parsed
        if obj["app"] as? String != "Sloth Cinema" {
            if let u = obj["user"] as? [String: Any] { obj = ["user": u] }
            else if !listKeys.isDisjoint(with: obj.keys) { obj = ["user": parsed] }
            else {
                message = String(localized: "This isn't a Sloth Cinema backup.")
                return false
            }
        }
        if let user = obj["user"] as? [String: Any], let raw = try? JSONSerialization.data(withJSONObject: user),
           let u = try? JSONDecoder().decode(UserData.self, from: raw) {
            for (k, v) in u.seen ?? [:] where seen[k] == nil && D.isDay(v.d) { seen[k] = v }
            for (k, v) in u.plans ?? [:] where plans[k] == nil && seen[k] == nil && D.isDay(v.d) { plans[k] = v }
            for id in u.favs ?? [] where seen[id] == nil { favs.insert(id) }
            favs.subtract(seen.keys)
            for c in u.myCinemas ?? [] where !myCinemas.contains(c) { myCinemas.append(c) }
            let known = Set(extraCinemas.map { $0.name })
            extraCinemas += (u.extraCinemas ?? []).filter { !known.contains($0.name) }
            let wished = Set(homeWishes.map(\.id))
            homeWishes += (u.home ?? []).filter { !wished.contains($0.id) }
            setListsLost(false)
        }
        if let s = obj["settings"] as? [String: Any] {
            let people = companions
            let words = customWords
            let defaults = UserDefaults.standard
            // Games played on this phone are kept: the backup's are added to them
            let phoneGames = defaults.string(forKey: "guessGames")
            for (k, v) in s where Backup.keep(k) { defaults.set(Backup.decode(v), forKey: k) }
            if let mine = phoneGames.flatMap({ $0.data(using: .utf8) }).flatMap({ try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any],
               let theirs = (defaults.string(forKey: "guessGames")?.data(using: .utf8)).flatMap({ try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any],
               let merged = try? JSONSerialization.data(withJSONObject: theirs.merging(mine) { phone, _ in phone }) {
                defaults.set(String(data: merged, encoding: .utf8), forKey: "guessGames")
            }
            Guess.shared.reloadGames()
            // People from both, the Hall of Fame order and the colour straight away
            let restored = defaults.stringArray(forKey: "companions") ?? []
            companions = people + restored.filter { r in !people.contains { $0.caseInsensitiveCompare(r) == .orderedSame } }
            let restoredWords = defaults.stringArray(forKey: "customWords") ?? []
            customWords = words + restoredWords.filter { r in !words.contains { $0.caseInsensitiveCompare(r) == .orderedSame } }
            if let d = defaults.data(forKey: "hallOrder"), let h = try? JSONDecoder().decode([String: [String]].self, from: d) { hallOrder = h }
            if let h = s["accentHex"] as? Int { Theme.shared.hex = UInt32(h) }
            Community.shared.rememberIdentity()
        }
        saveUser()
        message = String(localized: "Backup restored: \(seen.count) watched films, \(favs.count) in OTW, \(plans.values.filter { $0.ok == true }.count) plans.")
        return true
    }

    // MARK: Kept up to date: a couple of seconds after anything changes (your lists or a setting)

    /// Called after every change; one write for a burst of changes.
    func backupSoon() {
        backupTask?.cancel()
        backupTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            self?.autoBackup()
        }
    }

    func watchSettingsForBackup() {
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.backupSoon() }
        }
    }

    // MARK: Automatic backup to a folder you choose (iCloud Drive keeps it off the phone)

    private var backupFolderKey: String { "backupFolder" }

    var backupFolderName: String? {
        guard let bm = UserDefaults.standard.data(forKey: backupFolderKey) else { return nil }
        var stale = false
        return (try? URL(resolvingBookmarkData: bm, options: [], relativeTo: nil, bookmarkDataIsStale: &stale))?.lastPathComponent
    }

    func setBackupFolder(_ url: URL?) {
        guard let url else {
            UserDefaults.standard.removeObject(forKey: backupFolderKey)
            return
        }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        if let bm = try? url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(bm, forKey: backupFolderKey)
            autoBackup(force: true)
        }
    }

    /// Writes the backup into the chosen folder, whenever something in it changed.
    func autoBackup(force: Bool = false) {
        #if DEBUG
        if demoStory { return }  // sample films are never saved
        #endif
        if listsUnsure { return }
        guard let bm = UserDefaults.standard.data(forKey: backupFolderKey) else { return }
        let content = try? JSONSerialization.data(withJSONObject: backupContent(), options: .sortedKeys)
        if !force, content != nil, content == lastBackupContent { return }
        var stale = false
        guard let folder = try? URL(resolvingBookmarkData: bm, options: [], relativeTo: nil, bookmarkDataIsStale: &stale),
              let data = backupData() else { return }
        lastBackupContent = content
        let access = folder.startAccessingSecurityScopedResource()
        defer { if access { folder.stopAccessingSecurityScopedResource() } }
        let target = folder.appendingPathComponent(Backup.fileName)
        var failed: NSError?
        NSFileCoordinator().coordinate(writingItemAt: target, options: .forReplacing, error: &failed) { u in
            if (try? data.write(to: u, options: .atomic)) != nil { Backup.lastBackupAt = Date() }
        }
        if stale, let fresh = try? folder.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(fresh, forKey: backupFolderKey)
        }
    }
}

// MARK: - Weekly cloud backup (Firebase, under your anonymous id: Community.swift)

/// A cloud backup with more in it than this iPhone: offered instead of being overwritten.
struct CloudBackupInfo: Identifiable {
    let data: Data
    let date: Date
    let films: Int
    var id: Date { date }
}

extension Backup {
    static var cloudOn: Bool { UserDefaults.standard.object(forKey: "cloudBackup") as? Bool ?? true }
    static var cloudBackupAt: Date? {
        get { UserDefaults.standard.object(forKey: "cloudBackupAt") as? Date }
        set { UserDefaults.standard.set(newValue, forKey: "cloudBackupAt") }
    }
    /// Watched films plus OTW in a backup, to compare it with the phone.
    static func size(_ data: Data) -> Int {
        guard let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return 0 }
        let u = o["user"] as? [String: Any] ?? o
        return ((u["seen"] as? [String: Any])?.count ?? 0) + ((u["favs"] as? [Any])?.count ?? 0)
    }
}

extension Store {
    private var localSize: Int { seen.count + favs.count }

    /// Once a week. The first time on this install, a fuller backup from before is offered, never overwritten.
    func cloudBackupIfDue(force: Bool = false) async {
        #if DEBUG
        if demoStory { return }
        #endif
        guard Backup.cloudOn, !listsUnsure else { return }
        if !force, let last = Backup.cloudBackupAt, Date().timeIntervalSince(last) < 7 * 86_400 { return }
        if Backup.cloudBackupAt == nil, !UserDefaults.standard.bool(forKey: "cloudReplaceOK") {
            let (offered, failed) = await lookForCloudOffer()
            // Couldn't look: a fuller backup may be there, so nothing is sent until next time
            if offered || failed { return }
        }
        guard localSize > 0 || !(UserDefaults.standard.string(forKey: "userName") ?? "").isEmpty,
              let data = backupData() else { return }
        if await Community.shared.uploadBackup(data) { Backup.cloudBackupAt = Date() }
    }

    /// Looks for a cloud backup from an earlier install with more in it than this iPhone. True when one is offered.
    @discardableResult
    func checkCloudOffer() async -> Bool {
        await lookForCloudOffer().offered
    }

    private func lookForCloudOffer() async -> (offered: Bool, failed: Bool) {
        switch await Community.shared.downloadBackup() {
        case .failed: return (false, true)
        case .none: return (false, false)
        case .found(let data, let date):
            let n = Backup.size(data)
            guard n > localSize else { cloudOffer = nil; return (false, false) }
            cloudOffer = CloudBackupInfo(data: data, date: date, films: n)
            return (true, false)
        }
    }

    @discardableResult
    func restoreCloudOffer() -> Bool {
        guard let o = cloudOffer, restoreBackup(o.data) else { return false }
        cloudOffer = nil
        syncCommunity()     // your shared ratings waited for this
        Task { await cloudBackupIfDue(force: true) }
        return true
    }

    /// Restores the latest cloud backup (added to what's on the phone, like a file).
    func restoreFromCloud() async {
        switch await Community.shared.downloadBackup() {
        case .failed:
            message = String(localized: "Couldn't reach your cloud backup. Check your connection and try again.")
        case .none:
            message = String(localized: "No cloud backup found for this iPhone.")
        case .found(let data, _):
            restoreBackup(data)
            cloudOffer = nil
        }
    }

    /// Starting fresh: this iPhone's data replaces the older cloud backup from now on.
    func declineCloudOffer() {
        cloudOffer = nil
        UserDefaults.standard.set(true, forKey: "cloudReplaceOK")
        syncCommunity()
        Task { await cloudBackupIfDue(force: true) }
    }

    func setCloudBackup(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: "cloudBackup")
        Task {
            if on { await cloudBackupIfDue(force: true) } else {
                await Community.shared.removeBackup()
                Backup.cloudBackupAt = nil
            }
        }
    }
}

/// Settings › Backup and import.
struct BackupSettings: View {
    @Environment(Store.self) private var store
    @State private var file: URL?
    @State private var picking: BackupPick?
    @State private var folder: String?
    @State private var last: Date?
    @State private var cloudOn = Backup.cloudOn
    @State private var askCloudOff = false

    var body: some View {
        Section {
            Toggle(isOn: Binding(get: { cloudOn }, set: { on in
                // Turning it off deletes the copy: asked first
                if on || Backup.cloudBackupAt == nil { cloudOn = on; store.setCloudBackup(on) } else { askCloudOff = true }
            })) {
                Label("Weekly cloud backup", systemImage: "icloud.and.arrow.up")
            }
            .confirmationDialog("Turn off the cloud backup?", isPresented: $askCloudOff, titleVisibility: .visible) {
                Button("Turn off and delete the copy", role: .destructive) { cloudOn = false; store.setCloudBackup(false) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The copy in the cloud is deleted. Your lists stay on this iPhone, but couldn't be brought back if you lost it.")
            }
            if cloudOn {
                LabeledContent("Last cloud backup",
                               value: Backup.cloudBackupAt?.formatted(date: .abbreviated, time: .shortened) ?? String(localized: "Not yet"))
            }
            if let o = store.cloudOffer {
                Button { store.restoreCloudOffer() } label: {
                    Label("Restore the cloud backup of \(o.date.formatted(date: .abbreviated, time: .omitted)) (\(o.films) films)",
                          systemImage: "icloud.and.arrow.down")
                }
                Button("Keep this iPhone's data instead", role: .destructive) { store.declineCloudOffer() }
            } else if Community.shared.hasIdentity {
                Button { Task { await store.restoreFromCloud() } } label: {
                    Label("Restore from the cloud", systemImage: "icloud.and.arrow.down")
                }
            }
            if let file {
                ShareLink(item: file) {
                    Label("Save a backup of my profile", systemImage: "square.and.arrow.up")
                }
            }
            Button { picking = .folder } label: {
                Label(folder == nil ? String(localized: "Back up automatically to a folder…") : String(localized: "Change the backup folder…"),
                      systemImage: "folder.badge.gearshape")
            }
            if let folder {
                LabeledContent("Backup folder", value: folder)
                if let last { LabeledContent("Last backup", value: last.formatted(date: .abbreviated, time: .shortened)) }
                Button("Stop the automatic backup", role: .destructive) {
                    store.setBackupFolder(nil)
                    refresh()
                }
            }
            Button { picking = .file } label: {
                Label("Restore from a backup…", systemImage: "arrow.counterclockwise")
            }
            if let m = store.message { Text(m).font(.footnote).foregroundStyle(.secondary) }
        } header: {
            Text("Backup")
        } footer: {
            Text("Your OTW, watched films and ratings, plans, cinemas, the people you go with, your games, your profile and every setting, in one file. The weekly cloud backup keeps a copy on Sloth Cinema's server, under your anonymous id. A folder backup is updated a few seconds after every change. Nothing on the phone is deleted when you restore.")
        }
        .onAppear(perform: refresh)
        .task { if store.cloudOffer == nil { await store.checkCloudOffer() } }
        .sheet(item: $picking) { p in
            DocumentPicker(types: p == .folder ? [.folder] : [.json, .plainText, .data], asCopy: p == .file) { url in
                if p == .folder { store.setBackupFolder(url) } else { store.restoreBackup(from: url) }
                refresh()
            }
            .ignoresSafeArea()
        }
    }

    private func refresh() {
        file = store.backupFile()
        folder = store.backupFolderName
        last = Backup.lastBackupAt
    }
}

enum BackupPick: String, Identifiable {
    case file, folder
    var id: String { rawValue }
}

/// The Files picker (a file or a folder), without SwiftUI's fileImporter, which allows only one per screen.
struct DocumentPicker: UIViewControllerRepresentable {
    let types: [UTType]
    /// A copy is downloaded from iCloud Drive before it's handed over: right for a file you only read.
    var asCopy = false
    let onPick: (URL) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let vc = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: asCopy)
        vc.allowsMultipleSelection = false
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void
        init(onPick: @escaping (URL) -> Void) { self.onPick = onPick }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let u = urls.first { onPick(u) }
        }
    }
}
