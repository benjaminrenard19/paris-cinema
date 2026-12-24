import Foundation

// MARK: - The file with your lists (Documents/user.json), its copy, and what happens when it can't be read

/// Every save writes the lists twice: user.json, then user-copy.json. If the first is damaged, the copy takes over.
enum ListsFile {
    enum Reading {
        /// `whole` is false when some entries couldn't be understood and were left out.
        case lists(UserData, Data, whole: Bool)
        case missing
        /// The file is there but can't be opened for now (the iPhone hasn't been unlocked since it restarted…).
        case locked
        case damaged
    }

    static func read(_ url: URL) -> Reading {
        guard FileManager.default.fileExists(atPath: url.path) else { return .missing }
        guard let data = try? Data(contentsOf: url) else { return .locked }
        guard let raw = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              raw["favs"] != nil || raw["seen"] != nil || raw["plans"] != nil,
              let u = try? JSONDecoder().decode(UserData.self, from: data) else { return .damaged }
        func count(_ key: String) -> Int { (raw[key] as? [String: Any])?.count ?? (raw[key] as? [Any])?.count ?? (raw[key] == nil ? 0 : 1) }
        let whole = (u.seen?.count ?? 0) == count("seen") && (u.favs?.count ?? 0) == count("favs")
            && (u.plans?.count ?? 0) == count("plans") && (u.home?.count ?? 0) == count("home")
        return .lists(u, data, whole: whole)
    }

    /// Keeps a file that couldn't be read (fully) as user-damaged-<day>.json, next to the lists.
    static func setAside(_ url: URL, move: Bool) {
        let fm = FileManager.default
        let folder = url.deletingLastPathComponent()
        for n in 1...50 {
            let to = folder.appendingPathComponent("user-damaged-\(D.today)\(n == 1 ? "" : "-\(n)").json")
            if fm.fileExists(atPath: to.path) {
                if !move, fm.contentsEqual(atPath: url.path, andPath: to.path) { return }
                continue
            }
            if move { try? fm.moveItem(at: url, to: to) } else { try? fm.copyItem(at: url, to: to) }
            return
        }
    }
}

extension Store {
    private var copyURL: URL { userURL.deletingLastPathComponent().appendingPathComponent("user-copy.json") }

    /// The lists on screen may not be all of yours: nothing may replace a backup or your shared ratings for now.
    var listsUnsure: Bool { listsLocked || listsLost }

    func loadUser() {
        listsLocked = false
        switch ListsFile.read(userURL) {
        case .lists(let u, let data, let whole):
            if !whole { ListsFile.setAside(userURL, move: false) }
            take(u)
            if (try? Data(contentsOf: copyURL)) != data { try? data.write(to: copyURL, options: .atomic) }
        case .locked:
            listsLocked = true
        case .damaged:
            ListsFile.setAside(userURL, move: true)
            if !loadCopy(), !listsLocked { loseLists() }
        case .missing:
            // No file and no copy: a new install
            if !loadCopy(), !listsLocked, FileManager.default.fileExists(atPath: copyURL.path) { loseLists() }
        }
    }

    private func loadCopy() -> Bool {
        switch ListsFile.read(copyURL) {
        case .lists(let u, let data, _):
            take(u)
            try? data.write(to: userURL, options: .atomic)
            return true
        case .locked:
            listsLocked = true
            return false
        case .missing, .damaged:
            return false
        }
    }

    /// Neither file can be read. The next cloud backup looks at the one in the cloud first, and offers it
    /// instead of replacing it when it holds more than this iPhone.
    private func loseLists() {
        setListsLost(true)
        Backup.cloudBackupAt = nil
        UserDefaults.standard.removeObject(forKey: "cloudReplaceOK")
    }

    func setListsLost(_ lost: Bool) {
        listsLost = lost
        UserDefaults.standard.set(lost, forKey: "listsLost")
    }

    /// Puts the saved lists in memory; anything added while they couldn't be read stays.
    private func take(_ u: UserData) {
        favs.formUnion(u.favs ?? [])
        seen = (u.seen ?? [:]).merging(seen) { _, new in new }
        plans = (u.plans ?? [:]).merging(plans) { _, new in new }
        let cinemas = Set(myCinemas), extra = Set(extraCinemas.map(\.name)), wished = Set(homeWishes.map(\.id))
        myCinemas += (u.myCinemas ?? []).filter { !cinemas.contains($0) }
        extraCinemas += (u.extraCinemas ?? []).filter { !extra.contains($0.name) }
        homeWishes += (u.home ?? []).filter { !wished.contains($0.id) }
        // A film you've seen leaves One To Watch (also for lists saved before that rule)
        favs.subtract(seen.keys)
    }

    /// Tries again to read lists that couldn't be opened at launch.
    func unlockLists() {
        guard listsLocked else { return }
        loadUser()
        if !listsLocked { saveUser() }
    }

    /// Writes both files, one after the other: a failure in the middle leaves one of them whole.
    func writeLists(_ data: Data) {
        try? data.write(to: userURL, options: .atomic)
        try? data.write(to: copyURL, options: .atomic)
    }
}
