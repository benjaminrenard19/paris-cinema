import SwiftUI

// MARK: - Films read for you from a screen recording, waiting in Firebase

// imports/<your id> = {j: JSON of PendingImportFile, ts}. Written with admin rights (scripts/send_import.py) after
// reading a recording you sent; only you can read it, and the app deletes it once taken.
// Everything happens once: the sure films go straight into Watched, and the rest are asked about the next time
// the app opens, a single time, whatever you answer (or if you skip).
// The import's id is remembered, so even if the server copy couldn't be deleted it is never applied again.

struct PendingFilm: Codable, Identifiable, Hashable {
    let key: String     // unique in the import
    var f: String?      // Sloth Cinema film id, when found
    let t: String       // title as read in the video
    var y: String?      // year as read
    var d: String       // day seen
    var r: Int          // stars (for a question: the best guess)
    var q: String?      // nil: sure. "film": did you see it? "stars": how many stars? "find": which film is it?
    var id: String { key }
}

struct PendingImportFile: Codable {
    let id: String      // remembered once taken: the same import is never applied twice
    var sure: [PendingFilm]
    var ask: [PendingFilm]
}

extension Store {
    private static let questionsKey = "importQuestions"
    private static let doneKey = "importsDone"

    /// Questions left from an import, kept until you answer them.
    var importQuestions: [PendingFilm] {
        get {
            guard let s = UserDefaults.standard.string(forKey: Self.questionsKey), let d = s.data(using: .utf8) else { return [] }
            return (try? JSONDecoder().decode([PendingFilm].self, from: d)) ?? []
        }
        set {
            if newValue.isEmpty { UserDefaults.standard.removeObject(forKey: Self.questionsKey); return }
            if let d = try? JSONEncoder().encode(newValue) {
                UserDefaults.standard.set(String(decoding: d, as: UTF8.self), forKey: Self.questionsKey)
            }
        }
    }

    /// When the app opens: takes an import waiting for you, then asks about what wasn't sure.
    func receiveImport() async {
        if let id = await Community.shared.ensureId(), case .data(let doc) = await Community.shared.read("imports/" + id),
           let j = doc["j"] as? String, let file = try? JSONDecoder().decode(PendingImportFile.self, from: Data(j.utf8)) {
            var done = UserDefaults.standard.stringArray(forKey: Self.doneKey) ?? []
            if done.contains(file.id) {
                _ = await Community.shared.write("imports/" + id, .delete)
                return
            }
            // Older films come with the history: wait for it rather than lose them
            let needed = (file.sure + file.ask).compactMap(\.f)
            guard needed.allSatisfy({ index[$0] != nil }) else { return }
            addSeen(file.sure)
            // "stars" questions are films you surely saw: in now, with the best guess, the question only checks the stars
            addSeen(file.ask.filter { $0.q == "stars" })
            importQuestions = file.ask
            done.append(file.id)
            UserDefaults.standard.set(done, forKey: Self.doneKey)
            _ = await Community.shared.write("imports/" + id, .delete)
        }
        if !importQuestions.isEmpty, !askedImportThisLaunch {
            showImportQuestions = true
        }
    }

    /// Adds films to Watched in one go (one save, not one per film). A film already there keeps your entry.
    func addSeen(_ list: [PendingFilm]) {
        var added = false
        for p in list {
            guard let id = p.f, seen[id] == nil, let f = index[id] else { continue }
            plans[id] = nil
            favs.remove(id)
            seen[id] = SeenEntry(d: min(p.d, D.today), r: max(0, min(5, p.r)), t: f.title, fd: f.date, c: f.cat, dir: f.dir,
                                 o: f.origin, orig: f.orig)
            added = true
        }
        guard added else { return }
        saveUser()
        checkMilestones()
        updateDoneCinemas(notify: false)
    }
}

// MARK: - The questions

struct ImportQuestionsView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    struct Answer {
        var include: Bool
        var rating: Int
        var filmId: String?
        var asIs = false
    }

    @State private var questions: [PendingFilm] = []
    @State private var answers: [String: Answer] = [:]
    @State private var choosing: String?

    private func list(_ q: String) -> [PendingFilm] { questions.filter { $0.q == q } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Your films from the screen recording are in Watched. A few couldn't be read for sure: check them now, this is only asked once.")
                        .font(.subheadline)
                }
                if !list("stars").isEmpty {
                    Section {
                        ForEach(list("stars")) { p in starsRow(p) }
                    } header: {
                        Text("How many stars?")
                    } footer: {
                        Text("These films are in Watched with the stars that could be read. Correct them if needed.")
                    }
                }
                if !list("film").isEmpty {
                    Section {
                        ForEach(list("film")) { p in filmRow(p) }
                    } header: {
                        Text("Did you see these?")
                    } footer: {
                        Text("They were only glimpsed while scrolling. Ticked ones are added to Watched.")
                    }
                }
                if !list("find").isEmpty {
                    Section {
                        ForEach(list("find")) { p in findRow(p) }
                    } header: {
                        Text("Not found in Sloth Cinema")
                    } footer: {
                        Text("Choose the film, add it with the title as read, or leave it out.")
                    }
                }
            }
            .navigationTitle("Your imported films")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Skip") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { finish() }.fontWeight(.semibold) }
            }
            .sheet(item: Binding(get: { choosing.map { EditTarget(id: $0) } }, set: { choosing = $0?.id })) { t in
                FilmChooser(query: questions.first { $0.key == t.id }?.t ?? "") { film in
                    answers[t.id]?.filmId = film.id
                    answers[t.id]?.asIs = false
                    answers[t.id]?.include = true
                    choosing = nil
                }
                .environment(store)
            }
        }
        // Asked once: closed, skipped or done, the questions don't come back
        .onDisappear { store.importQuestions = [] }
        .onAppear {
            guard questions.isEmpty else { return }
            questions = store.importQuestions
            for p in questions {
                answers[p.key] = Answer(include: p.q != "find", rating: store.seen[p.f ?? ""]?.r ?? p.r, filmId: p.f)
            }
        }
    }

    private func film(_ p: PendingFilm) -> Film? { (answers[p.key]?.filmId ?? p.f).flatMap { store.index[$0] } }

    private func title(_ p: PendingFilm) -> some View {
        let f = film(p)
        return HStack(spacing: 12) {
            if let f { PosterTile(title: f.title, cat: f.category, width: 36, url: f.poster, year: f.year, orig: f.orig) }
            VStack(alignment: .leading, spacing: 2) {
                Text(f?.title ?? p.t).font(.subheadline.weight(.semibold))
                if let f, slug(f.title) != slug(p.t) {
                    Text(String(localized: "In the video: \(p.t)")).font(.caption).foregroundStyle(.secondary)
                } else if f == nil, let y = p.y {
                    Text(y).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func stars(_ p: PendingFilm) -> some View {
        let r = answers[p.key]?.rating ?? 0
        return HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { n in
                Button { answers[p.key]?.rating = (r == n ? 0 : n) } label: {
                    Image(systemName: n <= r ? "star.fill" : "star")
                        .foregroundStyle(Color(hex: 0xE0A800))
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(String(localized: "\(n) stars"))
            }
        }
        .font(.subheadline)
    }

    private func starsRow(_ p: PendingFilm) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            title(p)
            stars(p)
        }
    }

    private func filmRow(_ p: PendingFilm) -> some View {
        let on = answers[p.key]?.include ?? false
        return HStack {
            VStack(alignment: .leading, spacing: 6) {
                title(p)
                if on { stars(p) }
            }
            Spacer()
            Button { answers[p.key]?.include.toggle() } label: {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(on ? Color.green : Color.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(on ? String(localized: "Leave out") : String(localized: "Include"))
        }
    }

    private func findRow(_ p: PendingFilm) -> some View {
        let a = answers[p.key]
        let state = a?.filmId != nil ? String(localized: "Film chosen")
            : a?.asIs == true ? String(localized: "Added with this title") : String(localized: "Left out")
        return HStack {
            VStack(alignment: .leading, spacing: 6) {
                title(p)
                Text(state).font(.caption).foregroundStyle(.secondary)
                if a?.include == true { stars(p) }
            }
            Spacer()
            Menu {
                Button { choosing = p.key } label: { Label("Choose the film", systemImage: "magnifyingglass") }
                Button {
                    answers[p.key]?.asIs = true; answers[p.key]?.filmId = nil; answers[p.key]?.include = true
                } label: { Label("Add with this title", systemImage: "plus") }
                Button(role: .destructive) {
                    answers[p.key]?.asIs = false; answers[p.key]?.filmId = nil; answers[p.key]?.include = false
                } label: { Label("Leave out", systemImage: "xmark") }
            } label: {
                Text("Choose").font(.subheadline.weight(.semibold))
            }
        }
    }

    /// For a film you chose: seen in the list's year (the year of the day sent), on its release day if it came out
    /// then, or on 31 December for a preview of a film out the year after (same rule as the import).
    private func day(_ p: PendingFilm, film f: Film) -> String {
        guard p.f == nil, let y = Int(p.d.prefix(4)) else { return p.d }
        if f.date.hasPrefix("\(y + 1)-") { return "\(y)-12-31" }
        return f.date.hasPrefix("\(y)-") ? f.date : p.d
    }

    private func finish() {
        for p in questions {
            guard let a = answers[p.key] else { continue }
            switch p.q {
            case "stars":
                if let id = p.f, let f = store.index[id], let s = store.seen[id], s.r != a.rating {
                    store.setSeen(f, rating: a.rating, on: s.d)
                }
            default:
                guard a.include else { continue }
                if let id = a.filmId, let f = store.index[id] {
                    if store.seen[id] == nil { store.setSeen(f, rating: a.rating, on: min(day(p, film: f), D.today)) }
                } else if a.asIs {
                    store.addCustomSeen(title: p.t, day: min(p.d, D.today), rating: a.rating, category: .O)
                }
            }
        }
        store.importQuestions = []
        dismiss()
    }
}
