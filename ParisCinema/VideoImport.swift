import SwiftUI
import PhotosUI
import AVFoundation
import Vision
import UniformTypeIdentifiers

// MARK: - Reading a screen recording of another film app

/// A screen recording picked in Photos, copied to a temporary file.
struct MovieFile: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { SentTransferredFile($0.url) } importing: { received in
            let ext = received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "." + ext)
            try FileManager.default.copyItem(at: received.file, to: copy)
            return MovieFile(url: copy)
        }
    }
}

/// One film read from the recording: its title, year and the stars you gave it.
struct ReadFilm: Identifiable, Hashable {
    let id: String          // folded title and year
    var title: String
    var year: String
    var stars: [Int: Int]   // stars counted → how many frames said so
    var frames = 0          // frames it was read in
    var confidence: Float = 0   // the best OCR confidence of its title
    var lists: [Int: Int] = [:] // the year in the list's name ("Cinéma 2022") → how many frames said so

    /// The year you saw it: the year in the name of the list it was in, when there is one.
    var listYear: Int? { lists.max { $0.value < $1.value || ($0.value == $1.value && $0.key < $1.key) }?.key }

    var rating: Int { stars.max { $0.value < $1.value || ($0.value == $1.value && $0.key < $1.key) }?.key ?? 0 }
    /// Read once, or only from a blurred frame while scrolling: most likely not a film at all.
    var isDoubtful: Bool { frames < 2 || confidence < 0.5 }
}

enum RecordingReader {
    /// Reads a frame every half second, then each "title (one to three lines) / year and genres / stars" row of the list.
    static func read(_ url: URL, progress: @escaping @Sendable (Double) -> Void) async -> [ReadFilm] {
        let asset = AVURLAsset(url: url)
        let loaded = try? await asset.load(.duration)
        guard let duration = loaded else { return [] }
        let seconds = max(0.5, CMTimeGetSeconds(duration))
        let gen = AVAssetImageGenerator(asset: asset)
        gen.appliesPreferredTrackTransform = true
        gen.requestedTimeToleranceBefore = CMTime(value: 1, timescale: 10)
        gen.requestedTimeToleranceAfter = CMTime(value: 1, timescale: 10)
        var frames: [Frame] = []
        let step = 0.5
        var t = 0.0
        while t < seconds {
            let result = try? await gen.image(at: CMTime(seconds: t, preferredTimescale: 600))
            if let frame = result?.image { frames.append(read(frame)) }
            t += step
            progress(min(1, t / seconds))
        }
        return rows(in: frames)
    }

    struct Line {
        let text: String
        let x: CGFloat, y: CGFloat, h: CGFloat    // top-left origin, 0…1
        let confidence: Float
        var stars = 0                              // for a "year · genres" line, the orange stars under it
        var isYear: Bool { text.range(of: #"^(19|20)\d\d\b"#, options: .regularExpression) != nil }
    }

    struct Frame {
        var listYear: Int?      // the year in the screen's title, as in "Cinéma 2022"
        var lines: [Line]
    }

    /// The year in a list's name at the top of the screen ("Cinéma 2022", "Films vus en 2019").
    static func listYear(_ lines: [Line]) -> Int? {
        let thisYear = Calendar.current.component(.year, from: Date())
        for l in lines where l.y > 0.04 && l.y < 0.12 && l.x < 0.6 {
            guard let r = l.text.range(of: #"\b(19|20)\d\d\b"#, options: .regularExpression),
                  let y = Int(l.text[r]), y <= thisYear else { continue }
            return y
        }
        return nil
    }

    /// The text lines of one frame, top to bottom, without the status bar and the tab bar, and the list's year.
    static func read(_ image: CGImage) -> Frame {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["fr-FR", "en-US"]
        try? VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        let pixels = Pixels(image)
        let all = (request.results ?? []).compactMap { o -> Line? in
            guard let c = o.topCandidates(1).first else { return nil }
            let b = o.boundingBox
            var line = Line(text: c.string.trimmingCharacters(in: .whitespaces), x: b.minX, y: 1 - b.maxY, h: b.height,
                            confidence: c.confidence)
            if line.isYear, let pixels { line.stars = pixels.stars(below: line) }
            return line
        }
        return Frame(listYear: listYear(all), lines: all.filter { $0.y > 0.07 && $0.y < 0.92 }.sorted { $0.y < $1.y })
    }

    /// Every film of the recording, in the order first seen.
    static func rows(in frames: [Frame]) -> [ReadFilm] {
        // The list's column: the left edge most "year · genres" lines share. Lines elsewhere (another
        // screen sliding in, the lists page, a poster's text) are left out.
        var edges: [Int: Int] = [:]
        for f in frames { for l in f.lines where l.isYear && l.confidence >= 0.5 { edges[Int((l.x * 100).rounded()), default: 0] += 1 } }
        guard let edge = edges.max(by: { $0.value < $1.value || ($0.value == $1.value && $0.key > $1.key) })?.key else { return [] }
        let column = CGFloat(edge) / 100
        var found: [String: ReadFilm] = [:]
        var order: [String] = []
        for frame in frames {
            let lines = frame.lines.filter { abs($0.x - column) < 0.025 }
            for (i, line) in lines.enumerated() where line.isYear {
                // The title sits just above, on one to three lines.
                var parts: [Line] = []
                var below = line
                for t in lines[..<i].reversed() {
                    let gap = below.y - (t.y + t.h)
                    if t.isYear || gap > (parts.isEmpty ? 1.0 : 0.6) * line.h { break }
                    if gap < -0.5 * t.h { continue }
                    parts.insert(t, at: 0)
                    below = t
                    if parts.count == 3 { break }
                }
                let title = parts.map(\.text).joined(separator: " ")
                guard !parts.isEmpty, isTitle(title) else { continue }
                // Title and year: two films of the same name (a remake, a new version) stay apart.
                let year = String(line.text.prefix(4))
                let key = slug(title) + "-" + year
                var film = found[key] ?? ReadFilm(id: key, title: title, year: year, stars: [:])
                if found[key] == nil { order.append(key) }
                film.frames += 1
                film.confidence = max(film.confidence, parts.map(\.confidence).min() ?? 0)
                if line.stars > 0 { film.stars[line.stars, default: 0] += 1 }
                if let y = frame.listYear { film.lists[y, default: 0] += 1 }
                found[key] = film
            }
        }
        return order.compactMap { found[$0] }
    }

    /// Leaves out lines that are stars or years read as text ("★★★", "KKK", "2026").
    private static func isTitle(_ s: String) -> Bool {
        let letters = s.filter { $0.isLetter }
        guard letters.count >= 2, s.range(of: #"^(19|20)\d\d\b"#, options: .regularExpression) == nil else { return false }
        return Set(letters.lowercased()).count > 1
    }

    /// The frame's pixels, to count the orange stars under a row.
    private struct Pixels {
        let data: [UInt8]
        let w: Int, h: Int

        init?(_ image: CGImage) {
            let width = image.width, height = image.height
            var buf = [UInt8](repeating: 0, count: width * height * 4)
            let ok = buf.withUnsafeMutableBytes { raw -> Bool in
                guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                      let ctx = CGContext(data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                          bytesPerRow: width * 4, space: space,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
                return true
            }
            guard ok else { return nil }
            w = width
            h = height
            data = buf
        }

        func orange(_ x: Int, _ y: Int) -> Bool {
            guard x >= 0, y >= 0, x < w, y < h else { return false }
            let i = (y * w + x) * 4
            let r = data[i], g = data[i + 1], b = data[i + 2]
            return r > 200 && g > 110 && g < 210 && b < 100
        }

        /// Filled stars in the strip under a "year · genres" line.
        func stars(below line: Line) -> Int {
            let lh = line.h * CGFloat(h)
            let top = Int((line.y + line.h) * CGFloat(h) + lh * 0.15)
            let bottom = top + Int(lh * 1.4)
            let x0 = Int(line.x * CGFloat(w)), x1 = x0 + Int(lh * 9)
            var count = 0, run = 0
            for x in x0..<x1 {
                var hit = false
                var y = top
                while y < bottom { if orange(x, y) { hit = true; break }; y += 2 }
                if hit { run += 1 } else {
                    if run >= 3 { count += 1 }
                    run = 0
                }
            }
            if run >= 3 { count += 1 }
            return min(5, count)
        }
    }
}

// MARK: - Matching with Sloth Cinema's films

/// Finds the film a title read in another app stands for, among this year's films and those since 2015.
/// Other apps show the French, original or English title, sometimes cut short or with a different subtitle.
struct FilmMatcher {
    private struct Entry {
        let film: Film
        let year: Int
        let keys: [String]          // each title, folded
        let words: [[String]]       // each title's words, without "the", "le", "de"…
    }
    private let entries: [Entry]
    private var byKey: [String: [Int]] = [:]
    private var byWords: [String: [Int]] = [:]

    private static let small: Set<String> = ["and", "et", "the", "le", "la", "les", "l", "a", "un", "une", "of", "de", "du", "des", "d"]
    static func key(_ s: String) -> String { slug(s.replacingOccurrences(of: "&", with: " and ")) }
    static func words(_ s: String) -> [String] { key(s).split(separator: "-").map(String.init).filter { !small.contains($0) } }

    init(_ films: [Film]) {
        entries = films.map { f in
            var titles = [f.title]
            if let o = f.orig, !o.allSatisfy(\.isNumber) { titles.append(o) }
            titles += f.aka ?? []
            return Entry(film: f, year: Int(f.date.prefix(4)) ?? 0, keys: titles.map(Self.key), words: titles.map(Self.words))
        }
        for (i, e) in entries.enumerated() {
            for k in Set(e.keys) { byKey[k, default: []].append(i) }
            for w in Set(e.words.map { $0.joined(separator: "-") }) { byWords[w, default: []].append(i) }
        }
    }

    func match(title: String, year: String) -> Film? {
        let y = Int(year) ?? 0
        func gap(_ e: Entry) -> Int { y == 0 ? 0 : abs(e.year - y) }
        func nearest(_ list: [Int]) -> Film? {
            list.map { entries[$0] }.filter { gap($0) <= 1 }.min { gap($0) < gap($1) }?.film
        }
        let key = Self.key(title), words = Self.words(title)
        // 1. The same title, or the same words ("Love & Friendship", "Love and Friendship"), within a year.
        if let f = nearest(byKey[key] ?? []) ?? nearest(byWords[words.joined(separator: "-")] ?? []) { return f }
        // 2. The same title, the only film called that: its release date here may be wrong.
        if let list = byKey[key], Set(list.map { entries[$0].film.id }).count == 1 { return entries[list[0]].film }
        // 3. A title cut short: "Fast & Furious Presents: Hobbs…".
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        if trimmed.hasSuffix("...") || trimmed.hasSuffix("…") {
            let start = Self.key(trimmed.trimmingCharacters(in: CharacterSet(charactersIn: ".… ")))
            if start.count >= 6, let f = entries.filter({ e in gap(e) <= 1 && e.keys.contains { $0.hasPrefix(start) } })
                .min(by: { gap($0) < gap($1) })?.film { return f }
        }
        // 4. One title inside the other: "The Mandalorian and Grogu" in "Star Wars : The Mandalorian and Grogu",
        //    "La Bataille de Gaulle : L'âge de fer" in "La Bataille de Gaulle – Partie 1 : L'Âge de fer".
        var hits: [(gap: Int, extra: Int, film: Film)] = []
        for e in entries where gap(e) <= 1 {
            for w in e.words {
                let (a, b) = words.count <= w.count ? (words, w) : (w, words)
                guard a != b, b.count - a.count <= 4, a.joined().count >= 8 else { continue }
                if (a.count >= 2 && Self.contiguous(a, in: b)) || (a.count >= 3 && Self.inOrder(a, in: b)) {
                    hits.append((gap(e), b.count - a.count, e.film))
                    break
                }
            }
        }
        hits.sort { ($0.gap, $0.extra) < ($1.gap, $1.extra) }
        if let first = hits.first, hits.count == 1 || (hits[1].gap, hits[1].extra) != (first.gap, first.extra) { return first.film }
        // 5. Very close, for a letter or two misread.
        var best: (Film, Double)?
        for e in entries where gap(e) <= 1 {
            for k in e.keys where abs(k.count - key.count) <= max(2, key.count * 3 / 10) {
                let r = Self.similarity(key, k) - 0.02 * Double(gap(e))
                if r > (best?.1 ?? 0) { best = (e.film, r) }
            }
        }
        return (best?.1 ?? 0) >= 0.85 ? best?.0 : nil
    }

    private static func contiguous(_ a: [String], in b: [String]) -> Bool {
        guard a.count <= b.count else { return false }
        return (0...(b.count - a.count)).contains { Array(b[$0..<($0 + a.count)]) == a }
    }

    private static func inOrder(_ a: [String], in b: [String]) -> Bool {
        var it = b.makeIterator()
        return a.allSatisfy { w in while let x = it.next() { if x == w { return true } }; return false }
    }

    private static func similarity(_ a: String, _ b: String) -> Double {
        let x = Array(a), y = Array(b)
        guard !x.isEmpty, !y.isEmpty else { return 0 }
        var prev = Array(0...y.count)
        for i in 1...x.count {
            var cur = [i] + Array(repeating: 0, count: y.count)
            for j in 1...y.count {
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (x[i - 1] == y[j - 1] ? 0 : 1))
            }
            prev = cur
        }
        return 1 - Double(prev[y.count]) / Double(max(x.count, y.count))
    }
}

extension Store {
    /// This year's films, then the older ones, for imports.
    var matcher: FilmMatcher { FilmMatcher(films + history.filter { !currentIds.contains($0.id) }) }

    /// The film a title read from another app stands for: same French, original or English title, or very close, same year.
    func matchFilm(title: String, year: String) -> Film? { matcher.match(title: title, year: year) }
}

// MARK: - The import screen

struct VideoImportView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    struct Row: Identifiable {
        let id: String
        var read: ReadFilm
        var filmId: String?
        var rating: Int
        var include: Bool
        var asIs = false    // add with the title as read, without a film from the list
        var day: String?    // a day you picked for this film, instead of the rule for all
    }

    @State private var item: PhotosPickerItem?
    @State private var progress: Double?
    @State private var rows: [Row] = []
    @State private var dateRule = 0     // 0 release day, 1 1 January of its year, 2 today, 3 the year of its list
    @State private var choosing: String?
    @State private var note: String?

    private var found: [Row] { rows.filter { $0.filmId != nil } }
    private var unmatched: [Row] { rows.filter { $0.filmId == nil } }
    private var toImport: Int { rows.filter { $0.include && ($0.filmId != nil || $0.asIs) }.count }

    var body: some View {
        NavigationStack {
            Form {
                if rows.isEmpty {
                    Section {
                        PhotosPicker(selection: $item, matching: .videos) {
                            Label("Choose the screen recording", systemImage: "video.badge.plus")
                        }
                        if let p = progress {
                            ProgressView(value: p) { Text("Reading the films…") }
                        }
                        if let n = note { Text(n).foregroundStyle(.secondary) }
                    } footer: {
                        Text("Record your screen while scrolling through a list of films in another app (title, year and your stars). Sloth Cinema reads every film in the video, on this iPhone.")
                    }
                } else {
                    Section {
                        Text(String(localized: "\(rows.count) films read · \(found.count) found in Sloth Cinema"))
                            .font(.subheadline.weight(.semibold))
                    }
                    Section {
                        Picker("Date", selection: $dateRule) {
                            Text("Release day in Paris").tag(0)
                            Text("1 January of its year").tag(1)
                            Text("Today").tag(2)
                            if hasListYears { Text("Year of the list").tag(3) }
                        }
                        LabeledContent("Rating", value: String(localized: "Stars from the video"))
                        LabeledContent("Cinema", value: String(localized: "Left empty"))
                    } header: {
                        Text("For all these films")
                    } footer: {
                        VStack(alignment: .leading, spacing: 6) {
                            if dateRule == 3 {
                                Text("Seen in the year in its list's name (\"Cinéma 2022\"): on its release day if it came out that year, otherwise on 1 January, or 31 December for a preview.")
                            }
                            Text("Tap a film's date to change it for that film only. The cinema stays empty. You can add it later on each film's page.")
                        }
                    }
                    if !unmatched.isEmpty {
                        Section(String(localized: "To check · \(unmatched.count)")) {
                            ForEach(unmatched) { r in unmatchedRow(r) }
                        }
                    }
                    Section(String(localized: "Found · \(found.count)")) {
                        ForEach(found) { r in foundRow(r) }
                    }
                }
            }
            .navigationTitle("Import from a video")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Import \(toImport)")) { importAll() }
                        .disabled(toImport == 0)
                }
            }
            .onChange(of: item) { _, new in
                guard let new else { return }
                Task { await load(new) }
            }
            .sheet(item: Binding(get: { choosing.map { EditTarget(id: $0) } }, set: { choosing = $0?.id })) { t in
                FilmChooser(query: rows.first { $0.id == t.id }?.read.title ?? "") { film in
                    if let i = rows.firstIndex(where: { $0.id == t.id }) {
                        rows[i].filmId = film.id
                        rows[i].include = true
                    }
                    choosing = nil
                }
                .environment(store)
            }
        }
    }

    private func foundRow(_ r: Row) -> some View {
        let f = r.filmId.flatMap { store.index[$0] }
        let already = r.filmId.flatMap { store.seen[$0] } != nil
        return HStack(spacing: 12) {
            if let f { PosterTile(title: f.title, cat: f.category, width: 36, url: f.poster, year: f.year, orig: f.orig) }
            VStack(alignment: .leading, spacing: 2) {
                Text(f?.title ?? r.read.title).font(.subheadline.weight(.semibold))
                if let f, slug(f.title) != slug(r.read.title) {
                    Text(String(localized: "In the video: \(r.read.title)")).font(.caption).foregroundStyle(.secondary)
                }
                if already { Text("Already in Watched: the rating is updated").font(.caption).foregroundStyle(.secondary) }
                starsMenu(r)
                if r.include, !already { dateLine(r) }
            }
            Spacer()
            Button { toggle(r.id) } label: {
                Image(systemName: r.include ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(r.include ? Color.green : Color.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(r.include ? String(localized: "Leave out") : String(localized: "Include"))
        }
    }

    private func unmatchedRow(_ r: Row) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(r.read.title).font(.subheadline.weight(.semibold))
                Text(r.asIs ? String(localized: "Added with this title") : String(localized: "Not found in Sloth Cinema"))
                    .font(.caption).foregroundStyle(.secondary)
                starsMenu(r)
                if r.include, r.asIs { dateLine(r) }
            }
            Spacer()
            Menu {
                Button { choosing = r.id } label: { Label("Choose the film", systemImage: "magnifyingglass") }
                Button { setAsIs(r.id, true) } label: { Label("Add with this title", systemImage: "plus") }
                Button(role: .destructive) { setAsIs(r.id, false) } label: { Label("Leave out", systemImage: "xmark") }
            } label: {
                Text(r.asIs ? String(localized: "Change") : String(localized: "Choose"))
                    .font(.subheadline.weight(.semibold))
            }
        }
    }

    private func starsMenu(_ r: Row) -> some View {
        Menu {
            ForEach(0...5, id: \.self) { n in
                Button(n == 0 ? String(localized: "No rating") : String(repeating: "★", count: n)) { setRating(r.id, n) }
            }
        } label: {
            Text(r.rating == 0 ? String(localized: "No rating") : String(repeating: "★", count: r.rating) + String(repeating: "☆", count: 5 - r.rating))
                .font(.caption).foregroundStyle(Color(hex: 0xE0A800))
        }
    }

    /// The film's date: the rule for all, or the day picked for it. One tap opens the calendar.
    private func dateLine(_ r: Row) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "calendar").foregroundStyle(.secondary)
            DatePicker("Seen on", selection: Binding(get: { D.date(day(for: r)) ?? Date() },
                                                     set: { d in if let i = rows.firstIndex(where: { $0.id == r.id }) { rows[i].day = D.str(d) } }),
                       in: ...Date(), displayedComponents: .date)
                .labelsHidden()
                .datePickerStyle(.compact)
            if r.day != nil {
                Button("Reset") { if let i = rows.firstIndex(where: { $0.id == r.id }) { rows[i].day = nil } }
                    .font(.caption)
                    .buttonStyle(.borderless)
            }
        }
        .font(.caption)
    }

    private var hasListYears: Bool { rows.contains { $0.read.listYear != nil } }

    /// The day a film is added on: the one picked for it, else the rule for all.
    private func day(for r: Row) -> String {
        if let d = r.day { return d }
        let today = D.today
        let release = r.filmId.flatMap { store.index[$0]?.date } ?? (r.read.year.isEmpty ? today : "\(r.read.year)-01-01")
        if dateRule == 3, let y = r.read.listYear {
            // Seen that year: on its release day if it came out then, else on 1 January, or on 31 December
            // for a preview of a film out the year after.
            let day = release.hasPrefix("\(y + 1)-") ? "\(y)-12-31" : release.hasPrefix("\(y)-") ? release : "\(y)-01-01"
            return min(day, today)
        }
        if let id = r.filmId, let f = store.index[id] {
            switch dateRule {
            case 1: return "\(f.date.prefix(4))-01-01"
            case 2: return today
            default: return min(f.date, today)
            }
        }
        return dateRule == 2 || r.read.year.isEmpty ? today : min("\(r.read.year)-01-01", today)
    }

    private func toggle(_ id: String) { if let i = rows.firstIndex(where: { $0.id == id }) { rows[i].include.toggle() } }
    private func setRating(_ id: String, _ n: Int) { if let i = rows.firstIndex(where: { $0.id == id }) { rows[i].rating = n } }
    private func setAsIs(_ id: String, _ on: Bool) {
        if let i = rows.firstIndex(where: { $0.id == id }) { rows[i].asIs = on; rows[i].include = on }
    }

    @MainActor
    private func load(_ item: PhotosPickerItem) async {
        note = nil
        progress = 0
        let picked = try? await item.loadTransferable(type: MovieFile.self)
        guard let movie = picked ?? nil else {
            progress = nil
            note = String(localized: "That video couldn't be opened.")
            return
        }
        let read = await RecordingReader.read(movie.url) { p in
            Task { @MainActor in progress = p }
        }
        try? FileManager.default.removeItem(at: movie.url)
        progress = nil
        guard !read.isEmpty else {
            note = String(localized: "No films found in that video. Record a list showing each film's title, year and stars.")
            return
        }
        let matcher = store.matcher
        var used = Set<String>()
        rows = read.compactMap { r -> Row? in
            let f = matcher.match(title: r.title, year: r.year)
            if let f, !used.insert(f.id).inserted { return nil }    // the same film read twice
            if f == nil, r.isDoubtful { return nil }                 // a blurred frame, not a film
            return Row(id: r.id, read: r, filmId: f?.id, rating: r.rating, include: f != nil)
        }
        // A recording of lists named after years ("Cinéma 2022"): each film was seen in its list's year.
        if hasListYears { dateRule = 3 }
    }

    private func importAll() {
        for r in rows where r.include {
            if let id = r.filmId, let f = store.index[id] {
                if let old = store.seen[id] {
                    store.setSeen(f, rating: r.rating, on: old.d)
                } else {
                    store.setSeen(f, rating: r.rating, on: day(for: r))
                    // Imported films get no cinema, unless you chose one in Settings › Backup and import › Import films.
                    if store.seen[id]?.cn == nil, let c = UserDefaults.standard.string(forKey: "importCinema"), !c.isEmpty {
                        store.setSeenCinema(id, c)
                    }
                }
            } else if r.asIs {
                store.addCustomSeen(title: r.read.title, day: day(for: r), rating: r.rating, category: .O)
            }
        }
        dismiss()
    }
}

/// Pick the right film for a title that wasn't recognised.
struct FilmChooser: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var query: String
    let onPick: (Film) -> Void

    var body: some View {
        NavigationStack {
            List {
                // This year's films, then older ones (the films of a recording are often from past years).
                let found = store.searchOnce(store.search(query), store.searchHistory(query))
                ForEach(Array(found[0].prefix(30) + found[1].prefix(60))) { f in
                    Button { onPick(f) } label: { FilmRow(film: f, showDate: true) }
                        .buttonStyle(.plain)
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Title, director, actor")
            .navigationTitle("Choose the film")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
