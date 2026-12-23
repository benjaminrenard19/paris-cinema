import SwiftUI
import Vision

// MARK: - Who plays in each film: the full casts behind the actor stats
// data/casts.json (scripts/casts.py): the billed names and every well-known actor of each film, from TMDB.
// The listings only name two or three actors per film, too few to say who you watch most.

struct CastBook: Decodable {
    var built = ""
    /// [name, portrait: a TMDB path without the "/" and ".jpg" around it, or ""]
    var people: [[String]] = []
    /// Film id → its people, as places in `people`, in billing order.
    var films: [String: [Int]] = [:]
    /// Folded name → places in `people`, worked out once when the file is read (off the main thread).
    private var places: [String: [Int]] = [:]

    private enum CodingKeys: String, CodingKey { case built, people, films }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        built = try c.decode(String.self, forKey: .built)
        people = try c.decode([[String]].self, forKey: .people)
        films = try c.decode([String: [Int]].self, forKey: .films)
        for (i, p) in people.enumerated() {
            if let n = p.first { places[n.folded, default: []].append(i) }
        }
    }

    func actors(_ film: String) -> [String]? {
        films[film].map { $0.compactMap { people.indices.contains($0) ? people[$0].first : nil } }?.nilIfNone
    }

    /// An actor's portrait, when there is one.
    func face(_ actor: String) -> String? {
        guard let p = (places[actor.folded] ?? []).map({ people[$0] }).first(where: { $0.count == 2 && !$0[1].isEmpty }) else { return nil }
        return "https://image.tmdb.org/t/p/w185/\(p[1]).jpg"
    }

    /// The ids of the films with this actor.
    func films(with actor: String) -> Set<String> {
        let who = Set(places[actor.folded] ?? [])
        guard !who.isEmpty else { return [] }
        return Set(films.filter { $0.value.contains(where: who.contains) }.keys)
    }
}

private extension Array {
    var nilIfNone: Self? { isEmpty ? nil : self }
}

extension Store {
    private static let castsRemote = URL(string: "https://raw.githubusercontent.com/\(Feed.repo)/main/data/casts.json")!
    private static var castsURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("casts.json")
    }

    /// The newer of the downloaded casts and the ones shipped with the app, then a fresh copy once a day.
    func loadCasts() async {
        func read(_ data: Data) async -> CastBook? {
            await Task.detached(priority: .userInitiated) { try? JSONDecoder().decode(CastBook.self, from: data) }.value
        }
        if casts.films.isEmpty {
            for url in [Bundle.main.url(forResource: "casts", withExtension: "json"), Self.castsURL].compactMap({ $0 }) {
                if let data = try? Data(contentsOf: url), let book = await read(data), book.built > casts.built { casts = book }
            }
        }
        let last = UserDefaults.standard.double(forKey: "castsCheckedAt")
        guard Date().timeIntervalSince1970 - last > 86_400,
              let (data, response) = try? await URLSession.shared.data(from: Self.castsRemote),
              (response as? HTTPURLResponse)?.statusCode == 200, let book = await read(data), !book.films.isEmpty else { return }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "castsCheckedAt")
        guard book.built > casts.built else { return }
        try? data.write(to: Self.castsURL, options: .atomic)
        casts = book
    }

    /// Who plays in a film you watched: its full cast, else the names in the listings.
    func actors(in w: WatchedFilm) -> [String] {
        casts.actors(w.id) ?? Array(Store.names(w.film?.cast).prefix(4))
    }

    /// The companies behind a film. "Two People (Their Company, Another)" gives the companies; other
    /// brackets ("Beno Films (US)") are dropped.
    static func producers(_ s: String?) -> [String] {
        guard let s else { return [] }
        if let r = s.range(of: #"\([^()]*\)\s*$"#, options: .regularExpression), r.lowerBound > s.startIndex {
            let inside = s[r].trimmingCharacters(in: CharacterSet(charactersIn: "() \n"))
            if inside.contains(",") || inside.contains(where: \.isLowercase) { return names(inside) }
        }
        return names(s.replacingOccurrences(of: #"\s*\([^()]*\)"#, with: "", options: .regularExpression))
    }

    /// Names ranked by how many of the films have them, one spelling each ("ARTE" is "Arte"). Ties go to the
    /// biggest parts when `billing` (the names come in billing order), else to the one met first.
    static func rankedNames(_ films: [[String]], billing: Bool = false) -> [(name: String, count: Int)] {
        var found: [String: (name: String, count: Int, place: Int, order: Int)] = [:]
        for list in films {
            var done = Set<String>()
            for (i, n) in list.enumerated() {
                let key = n.folded
                guard done.insert(key).inserted else { continue }
                let e = found[key] ?? (name: n, count: 0, place: 0, order: found.count)
                found[key] = (name: e.name, count: e.count + 1, place: e.place + i, order: e.order)
            }
        }
        return found.values.sorted { a, b in
            if a.count != b.count { return a.count > b.count }
            if billing && a.place != b.place { return a.place < b.place }
            return a.order < b.order
        }.map { (name: $0.name, count: $0.count) }
    }
}

// MARK: - Your all-stars: the actors you meet again in the films you rated best

extension Store {
    /// The podium of actors who are in at least two of your best-rated films, from a ranking of films (best first).
    /// Your top 5 is looked at first; while the podium isn't full, five more films join: top 10, top 15…
    /// Actors found earlier stay ahead. Only films you gave 3 stars or more count.
    func allStars(_ ranking: [(String, SeenEntry)], limit: Int = 3) -> [YearStar] {
        let films = ranking.filter { $0.1.value >= 3 }.map { WatchedFilm(id: $0.0, entry: $0.1, film: index[$0.0]) }
        var found: [YearStar] = [], taken = Set<String>(), depth = 0
        // Folded name → the name, and the places in `films` they're in
        var seenIn: [String: (name: String, films: [Int])] = [:]
        while found.count < limit && depth < films.count {
            let next = min(depth + 5, films.count)
            for i in depth..<next {
                var done = Set<String>()
                for n in actors(in: films[i]) where done.insert(n.folded).inserted {
                    seenIn[n.folded, default: (name: n, films: [])].films.append(i)
                }
            }
            depth = next
            // The most films first, then the ones you rated best, then the biggest parts
            var new: [Meeting] = []
            for (key, e) in seenIn where e.films.count >= 2 && !taken.contains(key) {
                var m = Meeting(key: key, name: e.name, films: e.films)
                for i in e.films {
                    m.stars += films[i].entry.value
                    m.parts += actors(in: films[i]).firstIndex { $0.folded == key } ?? 0
                }
                new.append(m)
            }
            new.sort { a, b in
                if a.films.count != b.films.count { return a.films.count > b.films.count }
                if a.stars != b.stars { return a.stars > b.stars }
                if a.parts != b.parts { return a.parts < b.parts }
                return a.key < b.key
            }
            for m in new.prefix(limit - found.count) {
                taken.insert(m.key)
                let best = films[m.films[0]]
                found.append(YearStar(name: m.name, count: m.films.count, minutes: nil, face: casts.face(m.name),
                                      bestTitle: best.title, bestPoster: best.poster, bestRating: best.entry.value, tier: depth))
            }
        }
        return found
    }
}

/// An actor found in several of your best-rated films, before they are ranked.
private struct Meeting {
    let key: String
    let name: String
    let films: [Int]
    var stars = 0.0
    var parts = 0
}

// MARK: - The podium of actors

/// A gold, a silver and a bronze star, each with an actor's photo in it, standing on a step that shows one of
/// their films. In the year's story (pictures already loaded) and in the Hall of Fame (it loads its own).
struct ActorPodium: View {
    let stars: [YearStar]
    /// Portraits and film posters already loaded, by address.
    var faces: [String: UIImage] = [:]
    /// 1 on a story card (360 points wide).
    var scale: CGFloat = 1
    /// Tapping an actor, where the podium isn't a picture.
    var open: ((YearStar) -> Void)? = nil

    private static let metals = [Color(hex: 0xFFC83D), Color(hex: 0xD3DAE3), Color(hex: 0xD98B4F)]
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(alignment: .bottom, spacing: 4 * scale) {
            // Silver, gold, bronze: as on a real podium
            ForEach([1, 0, 2].filter { stars.indices.contains($0) }, id: \.self) { rank in
                if let open {
                    Button { open(stars[rank]) } label: { column(rank) }.buttonStyle(.borderless)
                        .accessibilityHint(String(localized: "Shows their best-known films"))
                } else {
                    column(rank)
                }
            }
        }
        .foregroundStyle(open == nil ? Color.white : Color.primary)
    }

    private func column(_ rank: Int) -> some View {
        let s = stars[rank], metal = Self.metals[rank]
        // Silver and gold are too pale for text on a light list
        let ink = scheme == .light && open != nil ? Color.secondary : metal
        return VStack(spacing: 2 * scale) {
            ActorStar(star: s, faces: faces, size: (rank == 0 ? 92 : 80) * scale, color: metal, line: 3 * scale)
                .overlay(alignment: .bottom) { badge(rank + 1, metal) }
                .padding(.bottom, 5 * scale)
                .accessibilityHidden(true)
            Text(s.name).font(.system(size: 12 * scale, weight: .bold)).multilineTextAlignment(.center)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Text(s.summary)
                .font(.system(size: 10.5 * scale, weight: .bold, design: .rounded)).foregroundStyle(ink)
                .lineLimit(1).minimumScaleFactor(0.7)
            step(s, rank: rank, metal: metal)
        }
        .frame(maxWidth: 86 * scale)
        .accessibilityElement(children: .combine)
    }

    /// The place, under the chin.
    private func badge(_ place: Int, _ metal: Color) -> some View {
        let side: CGFloat = 17 * scale
        return Text("\(place)").font(.system(size: 11 * scale, weight: .black, design: .rounded))
            .foregroundStyle(Color.black.opacity(0.8))
            .frame(width: side, height: side)
            .background(metal, in: Circle())
            .offset(y: 7 * scale)
    }

    /// The step the actor stands on, higher for gold, with the film on its front.
    private func step(_ s: YearStar, rank: Int, metal: Color) -> some View {
        VStack(spacing: 2 * scale) {
            if let title = s.bestTitle, let rating = s.bestRating {
                PodiumPicture(url: s.bestPoster, faces: faces) { Color.clear }
                    .frame(width: 32 * scale, height: 46 * scale)
                    .clipShape(RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)).shadow(radius: 2)
                Text(title).font(.system(size: 9 * scale, weight: .semibold)).multilineTextAlignment(.center)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(StoryText.one(rating) + "★").font(.system(size: 11 * scale, weight: .black, design: .rounded))
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 5 * scale).padding(.horizontal, 3 * scale)
        .frame(maxWidth: .infinity).frame(height: [104, 97, 91][rank] * scale)
        .background(LinearGradient(colors: [metal.opacity(0.65), metal.opacity(0.2)], startPoint: .top, endPoint: .bottom))
        .overlay(alignment: .top) { metal.frame(height: 3 * scale) }
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 5 * scale, topTrailingRadius: 5 * scale))
    }
}

/// An actor's photo in a star, the whole face in the middle, or their initials when there is no photo.
struct ActorStar: View {
    let star: YearStar
    var faces: [String: UIImage] = [:]
    let size: CGFloat
    let color: Color
    let line: CGFloat

    var body: some View {
        PodiumPicture(url: star.face, faces: faces, face: true) {
            ZStack {
                color.opacity(0.35)
                Text(String(star.name.split(separator: " ").prefix(2).compactMap(\.first)))
                    .font(.system(size: size * 0.26, weight: .bold, design: .rounded))
            }
        }
        .frame(width: size, height: size)
        .clipShape(PodiumStar())
        .overlay(PodiumStar().stroke(color, style: StrokeStyle(lineWidth: line, lineJoin: .round)))
        .shadow(color: .black.opacity(0.4), radius: size * 0.04)
        .accessibilityHidden(true)
    }
}

/// Where the face is in each portrait (0–1, from the top left), found once per photo.
@MainActor
enum FaceFinder {
    private static var known: [String: CGRect] = [:]

    /// Most portraits have the face here, for the few where none is found.
    static let usual = CGRect(x: 0.22, y: 0.2, width: 0.56, height: 0.38)
    static func rect(_ url: String) -> CGRect { known[url] ?? usual }

    static func find(_ url: String, in image: UIImage) async {
        guard known[url] == nil, let cg = image.cgImage else { return }
        let found = await Task.detached(priority: .userInitiated) { () -> CGRect? in
            let request = VNDetectFaceRectanglesRequest()
            #if targetEnvironment(simulator)
            // The simulator has no neural engine
            if let cpu = MLComputeDevice.allComputeDevices.first(where: { if case .cpu = $0 { true } else { false } }) {
                request.setComputeDevice(cpu, for: .main)
            }
            #endif
            try? VNImageRequestHandler(cgImage: cg).perform([request])
            let box = request.results?.map(\.boundingBox).max { $0.width * $0.height < $1.width * $1.height }
            return box.map { CGRect(x: $0.minX, y: 1 - $0.maxY, width: $0.width, height: $0.height) }
        }.value
        known[url] = found ?? usual
    }
}

/// A picture already loaded, else fetched from the poster cache. With `face`, it is framed on the face.
private struct PodiumPicture<Empty: View>: View {
    let url: String?
    let faces: [String: UIImage]
    var face = false
    @ViewBuilder let empty: Empty
    @State private var loaded: UIImage?

    var body: some View {
        GeometryReader { g in
            if let url, let img = faces[url] ?? loaded {
                if face {
                    framed(img, on: FaceFinder.rect(url), in: g.size)
                } else {
                    Image(uiImage: img).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height, alignment: .top)
                }
            } else {
                empty.frame(width: g.size.width, height: g.size.height)
            }
        }
        .task(id: url) {
            loaded = nil
            guard let url, faces[url] == nil, let img = await PosterCache.shared.image(url) else { return }
            if face { await FaceFinder.find(url, in: img) }
            loaded = img
        }
    }

    /// The face fills the round middle of the star; where the photo stops short of the star's points,
    /// a blurred copy carries its background on.
    private func framed(_ img: UIImage, on box: CGRect, in size: CGSize) -> some View {
        let photo = CGSize(width: img.size.width, height: img.size.height)
        // The box goes from the eyebrows to the chin: room is kept above for the forehead and hair
        let scale = min(size.height * 0.5 / (box.height * photo.height), size.width * 0.56 / (box.width * photo.width))
        let w = photo.width * scale, h = photo.height * scale
        let x = size.width / 2 - box.midX * w
        let y = size.height * 0.57 - box.midY * h
        return ZStack(alignment: .topLeading) {
            Image(uiImage: img).resizable().scaledToFill().frame(width: size.width, height: size.height, alignment: .top)
                .blur(radius: size.width * 0.12, opaque: true)
            Image(uiImage: img).resizable().frame(width: w, height: h)
                .mask(Rectangle().padding(size.width * 0.03).blur(radius: size.width * 0.025))
                .offset(x: x, y: y)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
    }
}

/// A plump five-pointed star, with room for a face in the middle.
struct PodiumStar: Shape {
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY + r.height * 0.045), outer = min(r.width, r.height) * 0.525, inner = outer * 0.7
        let points = (0..<10).map { i -> CGPoint in
            let a = -CGFloat.pi / 2 + CGFloat(i) * .pi / 5, d = i % 2 == 0 ? outer : inner
            return CGPoint(x: c.x + cos(a) * d, y: c.y + sin(a) * d)
        }
        // Rounded tips: each corner is an arc between the middles of its two sides
        var p = Path()
        p.move(to: CGPoint(x: (points[9].x + points[0].x) / 2, y: (points[9].y + points[0].y) / 2))
        for i in 0..<10 {
            let n = points[(i + 1) % 10]
            p.addArc(tangent1End: points[i], tangent2End: CGPoint(x: (points[i].x + n.x) / 2, y: (points[i].y + n.y) / 2),
                     radius: i % 2 == 0 ? outer * 0.09 : outer * 0.05)
            p.addLine(to: CGPoint(x: (points[i].x + n.x) / 2, y: (points[i].y + n.y) / 2))
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - In the year's story

/// A podium of actors with its title: the cast of your year (the most films seen), then your all-stars (the
/// films you rated best).
struct CastStoryPage: View {
    let title: String
    let caption: String
    let stars: [YearStar]
    let faces: [String: UIImage]
    let onStage: Bool

    var body: some View {
        VStack(spacing: onStage ? 5 : 20) {
            Spacer(minLength: 0)
            Text(title).font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            ActorPodium(stars: stars, faces: faces)
                // (below the podium without taking room: above a landmark there is none to spare)
                .overlay(alignment: .bottom) {
                    VStack(spacing: 1) {
                        if stars.contains(where: { $0.bestTitle != nil }) {
                            Text(caption).font(.system(size: 10, weight: .semibold))
                        }
                        if stars.contains(where: { $0.face.flatMap { faces[$0] } != nil }) {
                            Text("Photos: TMDB").font(.system(size: 9)).opacity(0.7)
                        }
                    }
                    .fixedSize().offset(y: 30)
                }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Your on-screen duo

/// Two actors you saw together in at least two films of the year.
struct ScreenDuo: Hashable {
    /// The bigger part first.
    let stars: [YearStar]
    /// Their films together, the one you rated best first.
    let films: [DuoFilm]

    struct DuoFilm: Hashable, Identifiable {
        let id: String
        let title: String
        let poster: String?
    }
}

/// Two actors found together, before the duos are compared.
private struct Pairing {
    let names: [String]
    var films: [Int] = []
    var stars = 0.0
    var parts = 0
}

extension Store {
    /// The two actors you saw together in the most films. Between two duos with as many: the films you rated
    /// best, then the biggest parts.
    func duo(_ films: [WatchedFilm]) -> ScreenDuo? {
        var pairs: [String: Pairing] = [:]
        for (f, film) in films.enumerated() {
            var known = Set<String>()
            let cast = actors(in: film).filter { known.insert($0.folded).inserted }
            for i in cast.indices {
                for j in cast.indices where j > i {
                    let key = [cast[i].folded, cast[j].folded].sorted().joined(separator: "|")
                    var p = pairs[key] ?? Pairing(names: [cast[i], cast[j]])
                    p.films.append(f)
                    p.stars += film.entry.value
                    p.parts += i + j
                    pairs[key] = p
                }
            }
        }
        let best = pairs.filter { $0.value.films.count >= 2 }.min { a, b in
            let x = a.value, y = b.value
            if x.films.count != y.films.count { return x.films.count > y.films.count }
            if x.stars != y.stars { return x.stars > y.stars }
            if x.parts != y.parts { return x.parts < y.parts }
            return a.key < b.key
        }?.value
        guard let best else { return nil }
        let together = best.films.map { films[$0] }
            .sorted { $0.entry.value != $1.entry.value ? $0.entry.value > $1.entry.value : $0.entry.d < $1.entry.d }
        let lengths = together.map(\.duration)
        let minutes = lengths.contains(nil) ? nil : lengths.compactMap { $0 }.reduce(0, +)
        return ScreenDuo(stars: best.names.map { YearStar(name: $0, count: together.count, minutes: minutes, face: casts.face($0)) },
                         films: together.map { .init(id: $0.id, title: $0.title, poster: $0.poster) })
    }
}

/// Two gold stars side by side, then the films they share.
struct DuoStoryPage: View {
    let duo: ScreenDuo
    let faces: [String: UIImage]
    let onStage: Bool

    private static let gold = Color(hex: 0xFFC83D)

    var body: some View {
        VStack(spacing: onStage ? 6 : 18) {
            Spacer(minLength: 0)
            Text("Your on-screen duo").font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            HStack(alignment: .top, spacing: 4) {
                ForEach(duo.stars) { s in
                    VStack(spacing: 3) {
                        ActorStar(star: s, faces: faces, size: 112, color: Self.gold, line: 3.5)
                        Text(s.name).font(.system(size: 14, weight: .bold)).multilineTextAlignment(.center)
                            .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: 122)
                }
            }
            if let s = duo.stars.first {
                Text("\(s.summary) together").font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Self.gold).lineLimit(1).minimumScaleFactor(0.7)
            }
            HStack(alignment: .top, spacing: 8) {
                ForEach(duo.films.prefix(3)) { f in
                    VStack(spacing: 3) {
                        if let img = f.poster.flatMap({ faces[$0] }) {
                            Image(uiImage: img).resizable().scaledToFill().frame(width: 42, height: 60)
                                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous)).shadow(radius: 2)
                        }
                        Text(f.title).font(.system(size: 9, weight: .semibold)).multilineTextAlignment(.center)
                            .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: duo.films.count > 2 ? 80 : 122)
                }
            }
            .overlay(alignment: .bottom) {
                if duo.stars.contains(where: { $0.face.flatMap { faces[$0] } != nil }) {
                    Text("Photos: TMDB").font(.system(size: 9)).opacity(0.7).fixedSize().offset(y: 16)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - The faces of your year

/// Every well-known actor you saw in the year.
struct YearFaces: Hashable {
    let count: Int
    /// How many weren't in any film you watched in earlier years; nil without earlier films to compare with.
    let fresh: Int?
    /// The ones on the wall, the most seen first: rows of five.
    let wall: [YearStar]
}

extension StatsSummary {
    /// Every actor whose photo a page of the story shows.
    var portraits: [YearStar] { stars + allStars + (duo?.stars ?? []) + (faces?.wall ?? []) + loyal.map(\.star) + (ever.map { $0.stars + $0.allStars } ?? []) }
}

extension Store {
    /// `ranked`: the year's actors, the most seen first. Nil with fewer than two rows of photos.
    func yearFaces(_ ranked: [(name: String, count: Int)], year: Int) -> YearFaces? {
        var wall: [YearStar] = []
        for a in ranked where wall.count < 15 {
            if let face = casts.face(a.name) { wall.append(YearStar(name: a.name, count: a.count, minutes: nil, face: face)) }
        }
        wall = Array(wall.prefix(wall.count / 5 * 5))
        guard wall.count >= 10 else { return nil }
        let before = seen.filter { $0.value.d < String(year) }
        var known = Set<String>()
        for (id, entry) in before {
            for n in actors(in: WatchedFilm(id: id, entry: entry, film: index[id])) { known.insert(n.folded) }
        }
        let fresh = known.isEmpty ? nil : ranked.filter { !known.contains($0.name.folded) }.count
        return YearFaces(count: ranked.count, fresh: fresh, wall: wall)
    }
}

/// How many actors you saw, over a wall of their faces in stars.
struct FacesStoryPage: View {
    let wall: YearFaces
    let faces: [String: UIImage]
    let onStage: Bool

    private static let gold = Color(hex: 0xFFC83D)

    var body: some View {
        VStack(spacing: onStage ? 5 : 18) {
            Spacer(minLength: 0)
            Text("The faces of your year").font(.system(size: onStage ? 24 : 26, weight: .heavy, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            HStack(spacing: 8) {
                Text("\(wall.count)").font(.system(size: 44, weight: .black, design: .rounded)).foregroundStyle(Self.gold)
                VStack(alignment: .leading, spacing: 1) {
                    Text("well-known actors seen").font(.system(size: 13, weight: .bold))
                    if let n = wall.fresh, n > 0 {
                        Text(n == 1 ? "1 new to you" : "\(n) new to you").font(.system(size: 13, weight: .bold)).foregroundStyle(Self.gold)
                    }
                }
            }
            .lineLimit(1).minimumScaleFactor(0.7)
            .accessibilityElement(children: .combine)
            VStack(spacing: 3) {
                ForEach(0..<(wall.wall.count / 5), id: \.self) { row in
                    HStack(spacing: 2) {
                        ForEach(wall.wall[(row * 5)..<(row * 5 + 5)]) { s in
                            ActorStar(star: s, faces: faces, size: 51, color: Self.gold, line: 1.8)
                        }
                    }
                }
            }
            .overlay(alignment: .bottom) {
                Text("Photos: TMDB").font(.system(size: 9)).opacity(0.7).fixedSize().offset(y: 16)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

/// One of the actors on a podium.
struct YearStar: Identifiable, Hashable {
    let name: String
    let count: Int
    /// The length of their films you saw, added up (nil when one isn't known, or for the all-stars).
    let minutes: Int?
    let face: String?
    /// The film on their step. Cast of the year: the best reviewed (critics and audience averaged, out of 5).
    /// All-stars: the one you rated best, with your rating.
    var bestTitle: String?
    var bestPoster: String?
    var bestRating: Double?
    /// All-stars: how many of your best-rated films it took to meet them twice (5, 10, 15…).
    var tier: Int?
    var id: String { name }

    /// "3 films · 5h42", or for the all-stars "2 films · Top 10".
    var summary: String {
        let films = count == 1 ? String(localized: "1 film") : String(localized: "\(count) films")
        return [films, tier.map { "Top \($0)" } ?? time].compactMap { $0 }.joined(separator: " · ")
    }

    /// "5h42", as film lengths are written in the stats.
    var time: String? { minutes.map { "\($0 / 60)h\(String(format: "%02d", $0 % 60))" } }
}
