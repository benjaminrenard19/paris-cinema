import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Your profile in one file: for a new iPhone, a reinstall, or the TestFlight / App Store version

/// Everything that is yours: OTW, watched films and ratings, plans, cinemas, the people you go with,
/// your profile (name, animal, birthday) and settings. Film data isn't in it: it comes from GitHub.
enum Backup {
    static let fileName = "Sloth Cinema backup.json"
    /// iOS's own keys, and ones that only make sense on this phone.
    static let skipPrefixes = ["Apple", "NS", "AK", "com.apple", "PK", "INNext", "WebKit", "MSV", "Carp", "_"]
    static let skipKeys: Set<String> = ["linkedBookmark", "linkedName", "backupFolder", "lastFeedCheck", "historyCheckedAt",
                                        "calId", "calSync", "lastBackupAt"]

    static func keep(_ key: String) -> Bool {
        !skipKeys.contains(key) && !skipPrefixes.contains { key.hasPrefix($0) }
    }

    static var lastBackupAt: Date? {
        get { UserDefaults.standard.object(forKey: "lastBackupAt") as? Date }
        set { UserDefaults.standard.set(newValue, forKey: "lastBackupAt") }
    }
}

extension Store {
    /// The backup as JSON: {"app", "version", "savedAt", "user" (the lists), "settings"}.
    func backupData() -> Data? {
        let user = (try? Data(contentsOf: userURL)).flatMap { try? JSONSerialization.jsonObject(with: $0) } ?? [String: Any]()
        var settings: [String: Any] = [:]
        for (k, v) in UserDefaults.standard.dictionaryRepresentation() where Backup.keep(k) {
            if v is Data || v is Date { continue }
            if JSONSerialization.isValidJSONObject([k: v]) { settings[k] = v }
        }
        let obj: [String: Any] = ["app": "Sloth Cinema", "version": 1,
                                  "savedAt": ISO8601DateFormatter().string(from: Date()),
                                  "user": user, "settings": settings]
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
        guard let data = try? Data(contentsOf: url),
              let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              obj["app"] as? String == "Sloth Cinema" else {
            message = String(localized: "This isn't a Sloth Cinema backup.")
            return false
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
        }
        if let s = obj["settings"] as? [String: Any] {
            let people = companions
            for (k, v) in s where Backup.keep(k) { UserDefaults.standard.set(v, forKey: k) }
            // People from both, and the colour straight away
            let restored = UserDefaults.standard.stringArray(forKey: "companions") ?? []
            companions = people + restored.filter { r in !people.contains { $0.caseInsensitiveCompare(r) == .orderedSame } }
            if let h = s["accentHex"] as? Int { Theme.shared.hex = UInt32(h) }
        }
        saveUser()
        message = String(localized: "Backup restored: \(seen.count) watched films, \(favs.count) in OTW, \(plans.values.filter { $0.ok == true }.count) plans.")
        return true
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

    /// Writes the backup into the chosen folder: when something changed, at most every 10 minutes.
    func autoBackup(force: Bool = false) {
        guard let bm = UserDefaults.standard.data(forKey: backupFolderKey) else { return }
        if !force, let last = Backup.lastBackupAt, Date().timeIntervalSince(last) < 600 { return }
        var stale = false
        guard let folder = try? URL(resolvingBookmarkData: bm, options: [], relativeTo: nil, bookmarkDataIsStale: &stale),
              let data = backupData() else { return }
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

/// My profile › Backup.
struct BackupSettings: View {
    @Environment(Store.self) private var store
    @State private var file: URL?
    @State private var picking: BackupPick?
    @State private var folder: String?
    @State private var last: Date?

    var body: some View {
        Section {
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
            Text("Your OTW, watched films and ratings, plans, cinemas, the people you go with, your profile and settings, in one file. Keep it in iCloud Drive: on a new iPhone, after reinstalling, or with the TestFlight or App Store version, restore it here. Nothing on the phone is deleted when you restore.")
        }
        .onAppear(perform: refresh)
        .sheet(item: $picking) { p in
            DocumentPicker(types: p == .folder ? [.folder] : [.json]) { url in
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
    let onPick: (URL) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let vc = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: false)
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
