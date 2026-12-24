import SwiftUI

// MARK: - The awards calendar: a door a day from the nominations to the night

/// What's behind a door.
enum AwardsDoor: Hashable {
    /// A nominated film: its nominations, where to see it.
    case spotlight(String)
    /// A fun fact: about the ceremony's history, or (past the history ones) about this season's nominees.
    case fact(Int)
    /// Every 7th door: your ballot.
    case ballot
    /// The last door: the ceremony.
    case night
}

extension Ceremony {
    /// Every fact a door can hold: the ceremony's history first, then this season's nominees.
    var allFacts: [AwardFact] { AwardFact.all(cesar: isCesar) + facts }
    func fact(_ i: Int) -> AwardFact { allFacts[safe: i] ?? AwardFact.all(cesar: isCesar)[0] }

    /// The same door holds the same thing all season for you; your friends get other facts in another order.
    /// Two doors in three: a story from the ceremony's history. The third: the nominees, a film in the
    /// spotlight (most nominated first) or a fun fact about a film or an actor, in turn.
    func door(_ n: Int) -> AwardsDoor {
        let days = calendarDays.count
        if n >= days { return .night }
        if n % 7 == 0 && announced { return .ballot }
        let history = AwardFact.all(cesar: isCesar).count
        let films = filmOrder
        // Doors other than the ballot ones, counted from 1
        let k = n - n / 7
        if announced, !films.isEmpty, k % 3 == 0 {
            let j = k / 3 - 1
            if !facts.isEmpty, j % 2 == 1 {
                return .fact(history + Self.shuffled(facts.count, key + "-nominees")[(j / 2) % facts.count])
            }
            return .spotlight(films[(facts.isEmpty ? j : (j + 1) / 2) % films.count])
        }
        let m = announced && !films.isEmpty ? k - k / 3 - 1 : k - 1
        return .fact(Self.shuffled(history, key)[m % history])
    }

    /// 0..<count in an order of your own: drawn from a number made once on this phone, so it stays all season.
    private static func shuffled(_ count: Int, _ salt: String) -> [Int] {
        var order = Array(0..<max(1, count))
        // FNV-1a over the salt (Swift's own hashes change at every launch), mixed with this phone's number
        var seed = salt.utf8.reduce(UInt64(14695981039346656037)) { ($0 ^ UInt64($1)) &* 1099511628211 } ^ factSeed
        for i in stride(from: order.count - 1, to: 0, by: -1) {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            order.swapAt(i, Int((seed >> 33) % UInt64(i + 1)))
        }
        return order
    }

    private static let factSeed: UInt64 = {
        let d = UserDefaults.standard
        #if DEBUG
        // SLOTH_FACT_SEED=42: someone else's doors
        if let s = ProcessInfo.processInfo.environment["SLOTH_FACT_SEED"].flatMap(UInt64.init) { return s }
        #endif
        if let s = d.string(forKey: "awardsFactSeed").flatMap(UInt64.init) { return s }
        let s = UInt64.random(in: 1...UInt64.max)
        d.set(String(s), forKey: "awardsFactSeed")
        return s
    }()

    /// "Thursday 25 February".
    var nightLabel: String { date.map { D.fmtCap($0, "EEEE d MMMM") } ?? "" }
}

struct AwardsCalendarView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Store.self) private var store
    let key: String?
    @AppStorage("animal") private var animal = Animal.sloth
    @State private var shown: Int?
    @State private var locked: Int?
    @State private var showBallot = false
    @State private var showFriends = false
    @State private var showWatch = false
    @State private var shareImage: Image?

    private var awards: Awards { Awards.shared }
    private var ceremony: Ceremony? { key.flatMap { awards.ceremony($0) } ?? awards.today?.ceremony ?? awards.featured }
    /// Today's door (the last one once the night has passed). Read once per redraw: every door needs it.
    private var todayDoor: Int {
        guard let c = ceremony else { return 0 }
        if let t = awards.today, t.ceremony.key == c.key { return t.door }
        return D.today > (c.calendarTo ?? "") ? c.calendarDays.count : 0
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if let c = ceremony {
                    let look = AwardsLook(cesar: c.isCesar), today = todayDoor
                    LinearGradient(colors: look.wall, startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                    AwardsLights(cesar: c.isCesar).ignoresSafeArea()
                    ScrollView {
                        VStack(spacing: 14) {
                            header(c, today)
                            actions(c)
                            Group {
                                if let l = locked, let day = c.calendarDays[safe: l - 1] {
                                    Text("Door \(l) opens on \(D.fmt(day, "d MMMM")) 🤫")
                                        .font(.subheadline.weight(.semibold)).foregroundStyle(AwardsLook.lightGold)
                                } else {
                                    Text(c.isCesar ? String(localized: "A door a day until the César night: a nominated film or a story from the ceremony.")
                                                   : String(localized: "A door a day until the Oscars night: a nominated film or a story from the ceremony."))
                                        .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                                }
                            }
                            .multilineTextAlignment(.center).frame(minHeight: 40)
                            let n = c.calendarDays.count
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                                ForEach(1..<max(n, 2), id: \.self) { d in door(c, d, look, today) }
                            }
                            nightDoor(c, look, today)
                        }
                        .padding(16)
                        .padding(.bottom, 40)
                    }
                    if let d = shown { card(c, d, look) }
                } else {
                    ContentUnavailableView("Awards season", systemImage: "trophy",
                                           description: Text("The César and Oscars calendar opens on nomination day."))
                }
            }
            .task(id: shown) {
                shareImage = nil
                guard let c = ceremony, let d = shown else { return }
                try? await Task.sleep(for: .milliseconds(450))
                guard !Task.isCancelled else { return }
                shareImage = await AwardsShare.door(c, d, store: store)
            }
            .task {
                await awards.refresh()
                if let c = ceremony { await AwardsFriends.shared.refresh(c) }
                #if DEBUG
                await AwardsShare.debugRender(store: store)
                #endif
            }
            .sheet(isPresented: $showBallot) { if let c = ceremony { AwardsBallotView(key: c.key).environment(store) } }
            .sheet(isPresented: $showFriends) { if let c = ceremony { AwardsFriendsView(key: c.key).environment(store) } }
            .sheet(isPresented: $showWatch) { if let c = ceremony { AwardsWatchView(key: c.key).environment(store) } }
            .navigationTitle(ceremony?.name ?? String(localized: "Awards season"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.tint(AwardsLook.lightGold) }
            }
        }
        .environment(\.colorScheme, .dark)
    }

    // MARK: Top

    private func header(_ c: Ceremony, _ today: Int) -> some View {
        let left = max(0, c.calendarDays.count - today)
        return HStack(spacing: 14) {
            AwardsStatuette(cesar: c.isCesar).frame(width: c.isCesar ? 40 : 22, height: 58)
                .shadow(color: AwardsLook.gold.opacity(0.6), radius: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(c.numbered).font(.caption.weight(.bold)).textCase(.uppercase).tracking(1.5).foregroundStyle(AwardsLook.gold)
                Text(left == 0 ? (c.finished ? String(localized: "The winners are in") : String(localized: "Tonight!"))
                     : left == 1 ? String(localized: "Tomorrow night") : String(localized: "In \(left) days"))
                    .font(.system(.title2, design: .serif).weight(.bold))
                Text(c.nightLabel).font(.subheadline).foregroundStyle(.white.opacity(0.75))
            }
            Spacer()
        }
        .foregroundStyle(.white)
    }

    private func actions(_ c: Ceremony) -> some View {
        let b = awards.ballot(c), score = c.score(b)
        return VStack(spacing: 8) {
            Button { showBallot = true } label: {
                HStack {
                    Image(systemName: c.locked ? "checkmark.seal.fill" : "checklist").font(.title3)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(c.locked && score.known > 0 ? String(localized: "Your score: \(score.right)/\(score.known)") : String(localized: "Your ballot"))
                            .font(.headline)
                        Text(!c.announced ? String(localized: "Nominations on \(c.nominations.map { D.fmt($0, "d MMMM") } ?? "")")
                             : c.locked ? String(localized: "Locked: the show has started")
                             : String(localized: "\(score.picked) of \(score.total) prizes picked"))
                            .font(.caption).opacity(0.8)
                    }
                    Spacer()
                    if c.announced && !c.locked {
                        ProgressView(value: Double(score.picked), total: Double(max(1, score.total))).tint(AwardsLook.gold).frame(width: 60)
                    }
                    Image(systemName: "chevron.right").font(.caption.weight(.bold)).opacity(0.5)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(AwardsLook.gold.opacity(0.5), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .disabled(!c.announced)
            HStack(spacing: 8) {
                pill(String(localized: "Friends"), "person.2.fill") { showFriends = true }
                pill(String(localized: "Films to see"), "popcorn.fill") { showWatch = true }
            }
            .disabled(!c.announced)
            .opacity(c.announced ? 1 : 0.5)
        }
        .foregroundStyle(.white)
    }

    private func pill(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.08)))
        }
        .buttonStyle(.plain)
    }

    // MARK: Doors

    private func door(_ c: Ceremony, _ d: Int, _ look: AwardsLook, _ today: Int) -> some View {
        let open = awards.isOpen(c, d), canOpen = d <= today
        let content = c.door(d)
        return Button {
            guard canOpen else { withAnimation { locked = d }; return }
            locked = nil
            awards.open(c, d)
            withAnimation(.spring(duration: 0.45)) { shown = d }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 9).fill(Color.black.opacity(0.6))
                doorInside(c, content).font(.system(size: 22))
                ZStack {
                    RoundedRectangle(cornerRadius: 9).fill(LinearGradient(colors: [look.doors[d % look.doors.count], .black.opacity(0.85)],
                                                                          startPoint: .top, endPoint: .bottom))
                    RoundedRectangle(cornerRadius: 9).strokeBorder(AwardsLook.gold.opacity(d == today ? 1 : 0.45), lineWidth: d == today ? 2 : 1)
                    Text(verbatim: String(d)).font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundStyle(AwardsLook.lightGold.opacity(canOpen ? 1 : 0.45))
                    if !canOpen {
                        Image(systemName: "lock.fill").font(.system(size: 8)).foregroundStyle(.white.opacity(0.4))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).padding(5)
                    }
                }
                .rotation3DEffect(.degrees(open ? -82 : 0), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.3)
                .opacity(open ? 0.85 : 1)
            }
            .frame(height: 54)
            .shadow(color: d == today && !open ? Color(hex: 0xFFD27A).opacity(0.8) : .clear, radius: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(open ? String(localized: "Door \(d), open") : String(localized: "Door \(d)"))
    }

    @ViewBuilder
    private func doorInside(_ c: Ceremony, _ content: AwardsDoor) -> some View {
        switch content {
        case .spotlight: Text(verbatim: "🎞️")
        case .fact(let i): Text(verbatim: c.fact(i).emoji)
        case .ballot: Text(verbatim: "🗳️")
        case .night: AwardsStatuette(cesar: c.isCesar).frame(width: 20, height: 34)
        }
    }

    /// The last door, the width of the calendar: the ceremony.
    private func nightDoor(_ c: Ceremony, _ look: AwardsLook, _ today: Int) -> some View {
        let n = c.calendarDays.count, ready = today >= n
        return Button {
            guard ready else { withAnimation { locked = n }; return }
            locked = nil
            awards.open(c, n)
            withAnimation(.spring(duration: 0.45)) { shown = n }
        } label: {
            HStack(spacing: 14) {
                AwardsStatuette(cesar: c.isCesar).frame(width: c.isCesar ? 30 : 18, height: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.isCesar ? String(localized: "César night") : String(localized: "Oscars night"))
                        .font(.system(.headline, design: .serif))
                    Text(c.nightLabel).font(.caption).opacity(0.8)
                }
                Spacer()
                Text(verbatim: String(n)).font(.system(size: 24, weight: .black, design: .serif))
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Color.black.opacity(0.6)))
                    .overlay(Circle().strokeBorder(AwardsLook.gold, lineWidth: 2))
            }
            .foregroundStyle(AwardsLook.lightGold)
            .padding(.horizontal, 16).frame(height: 70)
            .background(LinearGradient(colors: look.card, startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(AwardsLook.gold, lineWidth: ready ? 2.5 : 1))
            .overlay(RoundedRectangle(cornerRadius: 14).fill(.black.opacity(ready ? 0 : 0.3)))
        }
        .buttonStyle(.plain)
    }

    // MARK: Behind a door

    private func card(_ c: Ceremony, _ d: Int, _ look: AwardsLook) -> some View {
        let content = c.door(d)
        return ZStack {
            Color.black.opacity(0.6).ignoresSafeArea().onTapGesture { withAnimation { shown = nil } }
            VStack(spacing: 14) {
                Text(d == c.calendarDays.count ? (c.isCesar ? String(localized: "César night") : String(localized: "Oscars night")) : String(localized: "Door \(d)"))
                    .font(.caption.weight(.bold)).textCase(.uppercase).tracking(2.5).foregroundStyle(AwardsLook.gold)
                AwardsDoorContent(ceremony: c, content: content, animal: animal) {
                    shown = nil
                    showBallot = true
                } watch: {
                    shown = nil
                    showWatch = true
                }
                HStack(spacing: 10) {
                    if let img = shareImage {
                        ShareLink(item: img, subject: Text(c.name), message: Text(AwardsShare.text(c, d)),
                                  preview: SharePreview(Text(c.name), image: img)) {
                            Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered).tint(.white)
                    } else {
                        Button {} label: { Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }
                            .buttonStyle(.bordered).tint(.white).disabled(true)
                    }
                    Button { withAnimation { shown = nil } } label: { Text("Close").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedProminent).tint(c.isCesar ? AwardsLook.bronze : AwardsLook.carpet)
                }
            }
            .foregroundStyle(.white)
            .padding(22)
            .background(LinearGradient(colors: look.card, startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(AwardsLook.gold.opacity(0.7), lineWidth: 1.5))
            .padding(24)
            .transition(.scale(scale: 0.85).combined(with: .opacity))
        }
    }
}

/// The inside of a door, in the calendar and on its share picture.
struct AwardsDoorContent: View {
    @Environment(Store.self) private var store
    let ceremony: Ceremony
    let content: AwardsDoor
    let animal: String
    var still = false
    var ballot: () -> Void = {}
    var watch: () -> Void = {}

    var body: some View {
        let c = ceremony
        switch content {
        case .spotlight(let id):
            if let f = c.film(id) {
                VStack(spacing: 10) {
                    Text("Nominee spotlight").font(.caption2.weight(.bold)).textCase(.uppercase).tracking(2).opacity(0.7)
                    PosterTile(title: f.title, cat: .D, width: 110, url: f.poster ?? f.app.flatMap { store.index[$0]?.poster },
                               year: f.year.map(String.init))
                    Text(f.title).font(.system(.title3, design: .serif).weight(.bold)).multilineTextAlignment(.center)
                    Text(f.nominations == 1 ? String(localized: "1 nomination") : String(localized: "\(f.nominations) nominations"))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(AwardsLook.lightGold)
                    let cats = c.categories(of: id).map(\.name)
                    // Four at most, so the card and its share picture keep their size; say how many are left out
                    Text(cats.prefix(4).joined(separator: " · ")
                         + (cats.count > 4 ? " · " + String(localized: "+\(cats.count - 4) more") : ""))
                        .font(.caption).multilineTextAlignment(.center).opacity(0.85)
                    if !still { where_(f) }
                }
            }
        case .fact(let i):
            let fact = c.fact(i)
            VStack(spacing: 12) {
                // A tail takes the right side: the badge goes to the left
                ZStack(alignment: BodyKind.at(still ? .stories : .calendars, animal) != nil ? .bottomLeading : .bottomTrailing) {
                    AnimalPicture(emoji: animal, place: still ? .stories : .calendars, size: 60, outfit: .bowTie, still: still)
                    Text(fact.emoji).font(.system(size: 28)).padding(6)
                        .background(Circle().fill(Color.black.opacity(0.7)))
                        .overlay(Circle().strokeBorder(AwardsLook.gold, lineWidth: 1.5))
                        .offset(x: BodyKind.at(still ? .stories : .calendars, animal) != nil ? -14 : 14, y: 6)
                }
                Text(fact.text).font(.system(.title3, design: .serif)).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case .ballot:
            let s = c.score(Awards.shared.ballot(c))
            VStack(spacing: 10) {
                Text(verbatim: "🗳️").font(.system(size: 54))
                Text("Who will win, who should?").font(.system(.title3, design: .serif).weight(.bold))
                Text("\(s.picked) of \(s.total) prizes picked").font(.subheadline).opacity(0.85)
                if !still {
                    Button(action: ballot) { Text("Open my ballot").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedProminent).tint(AwardsLook.gold).foregroundStyle(.black)
                }
            }
        case .night:
            let s = c.score(Awards.shared.ballot(c))
            VStack(spacing: 10) {
                AwardsStatuette(cesar: c.isCesar).frame(width: c.isCesar ? 60 : 34, height: 90)
                    .shadow(color: AwardsLook.gold.opacity(0.8), radius: 12)
                if s.known > 0 {
                    Text("\(s.right)/\(s.known)").font(.system(size: 44, weight: .black, design: .rounded))
                    Text(c.finished ? String(localized: "right picks") : String(localized: "right picks so far"))
                        .font(.subheadline).opacity(0.85)
                } else {
                    Text(c.isCesar ? String(localized: "Tonight at the Olympia") : String(localized: "Tonight in Hollywood"))
                        .font(.system(.title3, design: .serif).weight(.bold))
                    Text("Your picks lock when the show starts. The winners appear here as they're announced.")
                        .font(.subheadline).multilineTextAlignment(.center).opacity(0.85)
                }
                if !still {
                    Button(action: ballot) { Text(s.known > 0 ? String(localized: "See the results") : String(localized: "Check my ballot")).frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedProminent).tint(AwardsLook.gold).foregroundStyle(.black)
                }
            }
        }
    }

    /// Showing in Paris, or on a platform.
    @ViewBuilder
    private func where_(_ f: AwardFilm) -> some View {
        let sessions = f.app.map { store.upcomingSessionCount($0) } ?? 0
        if sessions > 0 {
            Button(action: watch) {
                Label(String(localized: "Showing in Paris · \(sessions) sessions"), systemImage: "ticket.fill")
                    .font(.footnote.weight(.semibold)).padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Capsule().fill(Color(hex: 0x1D9E75).opacity(0.35)))
            }
            .buttonStyle(.plain)
        } else if let o = f.watch?.first {
            Button(action: watch) {
                Label("\(o.name) · \(o.kind)", systemImage: "play.tv.fill")
                    .font(.footnote.weight(.semibold)).padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Capsule().fill(Color(hex: 0x378ADD).opacity(0.35)))
            }
            .buttonStyle(.plain)
        }
    }
}

extension Store {
    /// Sessions still to come for a film, today and later.
    func upcomingSessionCount(_ id: String) -> Int {
        let today = D.today, now = D.cal.dateComponents([.hour, .minute], from: Date())
        let clock = String(format: "%02d:%02d", now.hour ?? 0, now.minute ?? 0)
        var n = 0
        for c in showtimes[id]?.cinemas ?? [] {
            for (day, times) in c.times ?? [:] where day >= today {
                n += day == today ? times.filter { $0 > clock }.count : times.count
            }
        }
        return n
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

// MARK: - Sharing

enum AwardsShare {
    static func text(_ c: Ceremony, _ d: Int) -> String {
        switch c.door(d) {
        case .fact(let i): return "\(c.name) · " + c.fact(i).text + "\n\nSloth Cinema: \(Feed.web.absoluteString)"
        case .spotlight(let id): return "\(c.name) · \(c.film(id)?.title ?? "")\n\nSloth Cinema: \(Feed.web.absoluteString)"
        default: return "\(c.name) 🏆 Sloth Cinema: \(Feed.web.absoluteString)"
        }
    }

    /// A story picture (1080 × 1920); the store goes along, as pictures are drawn outside the screens.
    @MainActor
    static func render<V: View>(_ v: V, store: Store) -> Image? {
        let r = ImageRenderer(content: v.frame(width: 360, height: 640).environment(store).environment(\.colorScheme, .dark))
        r.scale = 3
        return r.uiImage.map { Image(uiImage: $0) }
    }

    #if DEBUG
    /// SLOTH_AWARDS_RENDER=1: writes the share pictures to Documents/awards-*.png, to check them without the share sheet.
    @MainActor
    static func debugRender(store: Store) async {
        guard ProcessInfo.processInfo.environment["SLOTH_AWARDS_RENDER"] != nil,
              let c = Awards.shared.featured,
              let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        func write<V: View>(_ name: String, _ v: V) {
            let r = ImageRenderer(content: v.frame(width: 360, height: 640).environment(store).environment(\.colorScheme, .dark))
            r.scale = 3
            try? r.uiImage?.pngData()?.write(to: dir.appendingPathComponent("awards-\(name).png"))
        }
        for d in [1, 2, 3, 7] {
            if case .spotlight(let id) = c.door(d), let f = c.film(id) { _ = await PosterCache.shared.image(f.poster) }
            write("door\(d)", AwardsShareFrame(ceremony: c) { AwardsDoorContent(ceremony: c, content: c.door(d), animal: StoryAnimal.emoji, still: true) }) }
        write("picks", AwardsShareFrame(ceremony: c) { AwardsPicksCard(ceremony: c, ballot: Awards.shared.ballot(c)) })
        write("tournament", AwardsShareFrame(ceremony: c) { AwardsTournamentCard(ceremony: c, rows: AwardsFriends.shared.tournament(c)) })
        print("awards share pictures in \(dir.path)")
    }
    #endif

    /// A door's picture, once its film's poster is in memory.
    @MainActor
    static func door(_ c: Ceremony, _ d: Int, store: Store) async -> Image? {
        if case .spotlight(let id) = c.door(d), let f = c.film(id) {
            _ = await PosterCache.shared.image(f.poster ?? f.app.flatMap { store.index[$0]?.poster })
        }
        return render(AwardsShareFrame(ceremony: c) {
            AwardsDoorContent(ceremony: c, content: c.door(d), animal: StoryAnimal.emoji, still: true)
        }, store: store)
    }
}

/// A story picture in the season's colours: the stage behind, a title, your content in the middle.
struct AwardsShareFrame<Content: View>: View {
    let ceremony: Ceremony
    @ViewBuilder var content: Content

    var body: some View {
        let look = AwardsLook(cesar: ceremony.isCesar)
        ZStack {
            if ceremony.isCesar {
                LinearGradient(colors: look.wall, startPoint: .top, endPoint: .bottom)
            } else {
                StoryScene(month: 3, kind: .oscars, still: true)
                LinearGradient(colors: [.black.opacity(0.35), .clear, .black.opacity(0.5)], startPoint: .top, endPoint: .bottom)
            }
            AwardsLights(cesar: ceremony.isCesar, still: true)
            VStack(spacing: 16) {
                Text(ceremony.numbered).font(.caption.weight(.bold)).textCase(.uppercase).tracking(2.5).foregroundStyle(AwardsLook.gold)
                content
                    .foregroundStyle(.white)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    // Darker over the Oscars' Hollywood scene: its sign and statuette showed through the text
                    .background(.black.opacity(ceremony.isCesar ? 0.45 : 0.8), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(AwardsLook.gold.opacity(0.5), lineWidth: 1))
                Text(verbatim: "🦥 Sloth Cinema").font(.footnote.weight(.semibold)).textCase(.uppercase).tracking(2)
                    .foregroundStyle(AwardsLook.gold)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 60)
        }
    }
}

// MARK: - Films to see before the night

struct AwardsWatchView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Store.self) private var store
    @Environment(\.openURL) private var openURL
    let key: String

    var body: some View {
        NavigationStack {
            Group {
                if let c = Awards.shared.ceremony(key) {
                    let all = c.filmsByNominations
                    let showing = all.filter { $0.film.app.map { store.upcomingSessionCount($0) > 0 } ?? false }
                    let streaming = all.filter { !showing.map(\.id).contains($0.id) && !($0.film.watch ?? []).isEmpty }
                    let rest = all.filter { f in !showing.contains { $0.id == f.id } && !streaming.contains { $0.id == f.id } }
                    let seen = all.filter { $0.film.app.map { store.seen[$0] != nil } ?? false }.count
                    List {
                        Section {
                            Text("You've seen \(seen) of the \(all.count) nominated films.")
                                .font(.subheadline.weight(.semibold))
                        }
                        if !showing.isEmpty {
                            Section("Showing in Paris") { ForEach(showing, id: \.id) { row(c, $0.id, $0.film) } }
                        }
                        if !streaming.isEmpty {
                            Section("On French platforms") { ForEach(streaming, id: \.id) { row(c, $0.id, $0.film) } }
                        }
                        if !rest.isEmpty {
                            Section("Not available yet") { ForEach(rest, id: \.id) { row(c, $0.id, $0.film) } }
                        }
                    }
                    .navigationDestination(for: String.self) { id in FilmDetailView(id: id) }
                }
            }
            .navigationTitle("Films to see")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    @ViewBuilder
    private func row(_ c: Ceremony, _ id: String, _ f: AwardFilm) -> some View {
        let seen = f.app.map { store.seen[$0] != nil } ?? false
        let line = HStack(alignment: .top, spacing: 12) {
            PosterTile(title: f.title, cat: .D, width: 48, url: f.poster ?? f.app.flatMap { store.index[$0]?.poster }, year: f.year.map(String.init))
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(f.title).font(.headline)
                    if seen { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).accessibilityLabel("Seen") }
                }
                Text(f.nominations == 1 ? String(localized: "1 nomination") : String(localized: "\(f.nominations) nominations"))
                    .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                if let id = f.app, store.upcomingSessionCount(id) > 0 {
                    Label(String(localized: "\(store.upcomingSessionCount(id)) sessions in Paris"), systemImage: "ticket")
                        .font(.caption).foregroundStyle(.green)
                }
                if let offers = f.watch, !offers.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(offers) { o in
                                Button {
                                    if let u = o.url.flatMap(URL.init(string:)) { openURL(u) }
                                } label: {
                                    Text("\(o.name) · \(o.kind)").font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 8).padding(.vertical, 4)
                                        .background(Capsule().fill(o.type == "sub" || o.type == "free" ? Color.blue.opacity(0.15) : Color.secondary.opacity(0.15)))
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                }
            }
        }
        if let app = f.app, store.index[app] != nil {
            NavigationLink(value: app) { line }
        } else {
            line
        }
    }
}
