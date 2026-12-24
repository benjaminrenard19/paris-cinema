import SwiftUI

// MARK: - December on the Films page: an advent calendar on the back of the stage

/// 24 doors, one film fact behind each, opened day by day; Merry Christmas on the 25th.
/// Each December shuffles the 100+ facts and the places of the doors again (the year is the seed),
/// so a new year brings 24 other facts.
enum Advent {
    /// Today's day of December (1–31), nil the rest of the year. Debug: SLOTH_ADVENT_DAY=12.
    static var day: Int? {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SLOTH_HALLOWEEN"] != nil { return nil }
        if ProcessInfo.processInfo.environment["SLOTH_AWARDS"] != nil { return nil }
        if let d = ProcessInfo.processInfo.environment["SLOTH_ADVENT_DAY"].flatMap(Int.init) { return d }
        #endif
        let today = D.today   // "yyyy-MM-dd"
        return today.dropFirst(5).hasPrefix("12") ? Int(today.suffix(2)) : nil
    }

    static var year: Int { D.cal.component(.year, from: Date()) }

    /// Opened doors, saved as "2026:1,2,5" (a new year starts empty).
    static func opened(_ raw: String) -> Set<Int> {
        let parts = raw.split(separator: ":")
        guard parts.count == 2, parts[0] == Substring(String(year)) else { return [] }
        return Set(parts[1].split(separator: ",").compactMap { Int($0) })
    }

    static func raw(_ doors: Set<Int>) -> String {
        "\(year):" + doors.sorted().map(String.init).joined(separator: ",")
    }

    /// A random number drawn once on this phone, so each person gets the facts in their own order.
    private static var personal: UInt64 {
        let key = "adventSeed"
        if let s = UserDefaults.standard.string(forKey: key), let v = UInt64(s) { return v }
        let v = UInt64.random(in: 1...UInt64.max)
        UserDefaults.standard.set(String(v), forKey: key)
        return v
    }

    /// The same shuffle all year long, different each year and for each person.
    private static func shuffled(_ n: Int, salt: UInt64) -> [Int] {
        var seed = UInt64(year) &* 2654435761 &+ salt &+ personal
        var order = Array(0..<n)
        for i in stride(from: n - 1, to: 0, by: -1) {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            order.swapAt(i, Int((seed >> 33) % UInt64(i + 1)))
        }
        return order
    }

    /// Door n's fact this year.
    static func fact(_ door: Int) -> FilmFact {
        let order = shuffled(FilmFact.all.count, salt: 7)
        return FilmFact.all[order[(door - 1) % order.count]]
    }

    /// Behind each door, something for Christmas: one per door, 🎄 on the 25th.
    static let ornaments = ["🎅", "🦌", "⛄", "❄️", "🎁", "🔔", "🕯️", "⭐", "🍪", "🧦", "🛷", "🎀",
                            "🤶", "🌟", "🍬", "☃️", "🧣", "🧤", "🥂", "🍫", "🎶", "🌰", "✨", "🎄"]
    /// Shuffled like the facts: a different order each year and for each person.
    static func ornament(_ door: Int) -> String {
        let order = shuffled(ornaments.count, salt: 31)
        return ornaments[order[(door - 1) % order.count]]
    }

    /// The doors 1–24 in the order they hang on the calendar, mixed up like a real one.
    static var layout: [Int] { shuffled(24, salt: 99).map { $0 + 1 } }

    // Christmas red, green and gold, mixed with the app colour you chose
    static let red = Color(hex: 0xB0242C), green = Color(hex: 0x1D5B3A), gold = Color(hex: 0xE8B931), lightGold = Color(hex: 0xF6D46B)
    /// The doors' colours, in turn: your colour, Christmas green, your darker colour, Christmas red.
    static var doorColors: [Color] { [Theme.shared.color, green, Theme.shared.deep, red] }
}

/// The back of the stage in December: 24 little doors, today's glowing, the open ones showing
/// what they hold. They hang in two halves, the present of the 25th between them, under the animal on the rod.
struct AdventWall: View {
    let today: Int
    let opened: Set<Int>
    /// The present of the 25th is tall when nobody hangs above it.
    var tall = false
    /// The space between the two halves.
    private let middle: CGFloat = 52

    var body: some View {
        let doors = Advent.layout
        let colors = Advent.doorColors
        GeometryReader { g in
            let cols = 6, rows = 4, gap: CGFloat = 3
            let w = (g.size.width - middle - gap * CGFloat(cols - 2)) / CGFloat(cols)
            let h = (g.size.height - gap * CGFloat(rows - 1)) / CGFloat(rows)
            ForEach(0..<24, id: \.self) { i in
                let n = doors[i], open = opened.contains(n) || today >= 25, isToday = n == today
                ZStack {
                    if open {
                        AdventDoorInside(corner: 3)
                    } else {
                        AdventDoorFace(color: colors[(i + i / cols) % colors.count], motif: "", corner: 3, small: true)
                    }
                    RoundedRectangle(cornerRadius: 3)
                        .strokeBorder(Color(hex: 0xE8B931).opacity(isToday ? 1 : 0.45), lineWidth: isToday ? 1.5 : 0.6)
                    if open {
                        Text(Advent.ornament(n)).font(.system(size: 10))
                    } else {
                        Text(verbatim: String(n)).font(.system(size: 10, weight: .bold, design: .serif))
                            .foregroundStyle(Color(hex: 0xF6D46B).opacity(n <= today ? 0.95 : 0.55))
                    }
                }
                .shadow(color: isToday ? Color(hex: 0xFFD27A).opacity(0.9) : .clear, radius: 5)
                .frame(width: w, height: h)
                .position(x: CGFloat(i % cols) * (w + gap) + w / 2 + (i % cols >= cols / 2 ? middle - gap : 0),
                          y: CGFloat(i / cols) * (h + gap) + h / 2)
            }
            let tallness = tall ? g.size.height : h + 6
            present
                .frame(width: middle - 12, height: tallness)
                .position(x: g.size.width / 2, y: g.size.height - tallness / 2)
        }
        .accessibilityHidden(true)
    }
}

extension AdventWall {
    /// The 25th door: a present tied with a gold ribbon, glowing on Christmas Day.
    private var present: some View {
        let christmas = today >= 25
        return ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [Advent.red, Color(hex: 0x6E0F16)], startPoint: .top, endPoint: .bottom))
            Rectangle().fill(Advent.gold).frame(width: 4)
            Rectangle().fill(Advent.gold).frame(height: 3)
            Circle().fill(Color(hex: 0x6E0F16)).frame(width: 19, height: 19)
                .overlay(Circle().strokeBorder(Advent.gold, lineWidth: 1))
            Text(verbatim: "25").font(.system(size: 11, weight: .bold, design: .serif)).foregroundStyle(Advent.lightGold)
        }
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Advent.gold.opacity(christmas ? 1 : 0.6), lineWidth: christmas ? 1.5 : 0.6))
        .shadow(color: christmas ? Color(hex: 0xFFD27A).opacity(0.9) : .clear, radius: 6)
    }
}

/// The whole calendar, opened from the stage: tap today's door (or one you missed) to read its fact.
struct AdventView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Store.self) private var store
    /// The year whose story was watched from the 25th door: from then on the tower is lit.
    @AppStorage("christmasReviewSeen") private var reviewSeen = 0
    @State private var showYear = false
    @AppStorage("adventOpened") private var openedRaw = ""
    @AppStorage("userName") private var userName = ""
    @AppStorage("animal") private var animal = Animal.sloth
    @State private var shown: Int?
    @State private var locked: Int?
    /// The open door's share picture, drawn once its card is on screen (drawing it takes a moment).
    @State private var shareImage: Image?

    private var today: Int { Advent.day ?? 0 }
    private var opened: Set<Int> { Advent.opened(openedRaw) }

    var body: some View {
        NavigationStack {
            ZStack {
                AdventNight(beacon: today >= 25 && reviewSeen == Advent.year)
                StageEffects(mood: .winter).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        // A door tapped too early says so here, in place of the line, clear of the skyline below
                        Group {
                            if let l = locked {
                                Text("Door \(l) opens on \(l) December 🤫")
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color(hex: 0xF6D46B))
                            } else {
                                Text(today >= 25 ? String(localized: "Every door is open: merry Christmas!")
                                     : String(localized: "A door a day until Christmas, with a film story behind each one."))
                                    .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                            }
                        }
                        .multilineTextAlignment(.center).frame(minHeight: 40).transition(.opacity)
                        let doors = Advent.layout
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 8) {
                            ForEach(doors.indices, id: \.self) { i in door(doors[i], color: Advent.doorColors[(i + i / 4) % 4]) }
                        }
                        christmasDoor
                    }
                    .padding(16)
                    // Room under the 25th door so it can sit above the Eiffel Tower and the snow
                    .padding(.bottom, 150)
                }
                // Santa's sleigh crossing above the doors now and then
                FlyingSleigh().frame(height: 110).frame(maxHeight: .infinity, alignment: .top).padding(.top, 20)
                    .allowsHitTesting(false)
                if let n = shown { factCard(n) }
            }
            // The 25th: over the whole screen, the present opens on your year
            .fullScreenCover(isPresented: $showYear) {
                ChristmasYearCover().environment(store).presentationBackground(.clear)
            }
            .task(id: shown) {
                shareImage = nil
                guard let n = shown, n != 25 else { return }
                // Let the card spring open first: drawing the picture holds up the screen for a moment.
                try? await Task.sleep(for: .milliseconds(500))
                guard !Task.isCancelled else { return }
                shareImage = AdventShare.image(n)
            }
            .navigationTitle("Advent calendar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.tint(Advent.lightGold) }
            }
        }
        .environment(\.colorScheme, .dark)
    }

    private func door(_ n: Int, color wood: Color) -> some View {
        // From the 25th every door stands open, as the calendar says
        let open = opened.contains(n) || today >= 25, canOpen = n <= today
        return Button {
            guard canOpen else {
                withAnimation { locked = n }
                return
            }
            locked = nil
            if !open { openedRaw = Advent.raw(opened.union([n])) }
            withAnimation(.spring(duration: 0.45)) { shown = n }
        } label: {
            ZStack {
                // Behind the door: the fact's emoji
                AdventDoorInside()
                Text(Advent.ornament(n)).font(.system(size: 27))
                // The door itself, swung open to the left once opened
                ZStack {
                    AdventDoorFace(color: wood, motif: AdventDoorFace.motifs[n % AdventDoorFace.motifs.count])
                    RoundedRectangle(cornerRadius: 10).strokeBorder(Color(hex: 0xE8B931).opacity(n == today ? 1 : 0.5), lineWidth: n == today ? 2 : 1)
                    Text(verbatim: String(n)).font(.system(size: 26, weight: .bold, design: .serif))
                        .foregroundStyle(Color(hex: 0xF6D46B).opacity(canOpen ? 1 : 0.5))
                        .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
                    if !canOpen {
                        Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.white.opacity(0.4))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).padding(6)
                    }
                }
                .rotation3DEffect(.degrees(open ? -84 : 0), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.3)
                .opacity(open ? 0.85 : 1)
            }
            .frame(height: 58)
            .shadow(color: n == today && !open ? Color(hex: 0xFFD27A).opacity(0.8) : .clear, radius: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(open ? String(localized: "Door \(n), open") : canOpen ? String(localized: "Door \(n)") : String(localized: "Door \(n), opens on \(n) December"))
    }

    /// The big 25th door at the bottom: Merry Christmas.
    private var christmasDoor: some View {
        Button {
            guard today >= 25 else { withAnimation { locked = 25 }; return }
            locked = nil
            // No slide-up: the show fades in over the calendar by itself
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) { showYear = true }
        } label: {
            HStack(spacing: 14) {
                ChristmasTree(snowy: true).frame(width: 34, height: 46)
                Text(verbatim: "25").font(.system(size: 26, weight: .black, design: .serif))
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(Color(hex: 0x6E1015)))
                    .overlay(Circle().strokeBorder(Advent.gold, lineWidth: 2))
                Present(paper: Advent.green, ribbon: Advent.gold, pattern: 2).frame(width: 34, height: 34)
            }
            .foregroundStyle(Color(hex: 0xF6D46B))
            .frame(maxWidth: .infinity).frame(height: 70)
            .background {
                ZStack {
                    LinearGradient(colors: [Advent.red, Color(hex: 0x6E1015)], startPoint: .top, endPoint: .bottom)
                    // A gold ribbon both ways, like a present
                    Rectangle().fill(Advent.gold.opacity(0.85)).frame(width: 12)
                    Rectangle().fill(Advent.gold.opacity(0.85)).frame(height: 8)
                    LinearGradient(colors: [.white.opacity(0.18), .clear, .black.opacity(0.25)], startPoint: .top, endPoint: .bottom)
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: 0xE8B931), lineWidth: today == 25 ? 2.5 : 1))
            .overlay(RoundedRectangle(cornerRadius: 12).fill(.black.opacity(today >= 25 ? 0 : 0.25)))
        }
        .buttonStyle(.plain)
    }

    private func factCard(_ n: Int) -> some View {
        let christmas = n == 25
        let fact = Advent.fact(n)
        return ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { withAnimation { shown = nil } }
            VStack(spacing: 14) {
                // Your animal brings the fact (or the Christmas wishes)
                // A tail takes the right side: the badge goes to the left
                ZStack(alignment: BodyKind.at(.calendars, animal) != nil ? .bottomLeading : .bottomTrailing) {
                    AnimalPicture(emoji: animal, place: .calendars, size: 64, outfit: .santa)
                    Text(christmas ? "🎄" : Advent.ornament(n)).font(.system(size: 30))
                        .padding(6).background(Circle().fill(Advent.red)).overlay(Circle().strokeBorder(Advent.gold, lineWidth: 1.5))
                        .offset(x: BodyKind.at(.calendars, animal) != nil ? -14 : 14, y: 6)
                }
                Text(christmas ? String(localized: "25 December") : String(localized: "Door \(n)"))
                    .font(.caption.weight(.bold)).textCase(.uppercase).tracking(2.5)
                    .foregroundStyle(Color(hex: 0xE8B931))
                Text(christmas ? (userName.isEmpty ? String(localized: "Merry Christmas!") : String(localized: "Merry Christmas, \(userName)!")) : fact.text)
                    .font(christmas ? .system(size: 28, weight: .bold, design: .serif) : .system(.title3, design: .serif))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if christmas {
                    Text("Thank you for going to the cinema with us this year. See you in the dark in the new year 🍿🦥")
                        .font(.subheadline).multilineTextAlignment(.center).opacity(0.9)
                }
                HStack(spacing: 10) {
                    if !christmas {
                        if let img = shareImage {
                            ShareLink(item: img, subject: Text("Film fact of the day"), message: Text(AdventShare.text(n)),
                                      preview: SharePreview(Text("Film fact of the day"), image: img)) {
                                Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered).tint(.white)
                        } else {
                            // Same button, greyed out while the picture is drawn
                            Button {} label: { Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }
                                .buttonStyle(.bordered).tint(.white).disabled(true)
                        }
                    }
                    Button { withAnimation { shown = nil } } label: {
                        Text(christmas ? String(localized: "Thank you!") : String(localized: "Close")).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).tint(Advent.red)
                }
            }
            .foregroundStyle(.white)
            .padding(24)
            .background(LinearGradient(colors: [Theme.shared.color, Theme.shared.deep, Advent.green], startPoint: .top, endPoint: .bottom),
                        in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color(hex: 0xE8B931).opacity(0.7), lineWidth: 1.5))
            .padding(28)
            .transition(.scale(scale: 0.8).combined(with: .opacity))
        }
    }
}

// MARK: - Sharing a door's fact

enum AdventShare {
    static func text(_ n: Int) -> String {
        let f = Advent.fact(n)
        return String(localized: "Door \(n) of my film advent calendar \(Advent.ornament(n))\n\n\(f.text)\n\nSloth Cinema: \(Feed.web.absoluteString)")
    }

    /// The door's fact as a story-sized picture, over the Paris night in the snow.
    @MainActor
    static func image(_ n: Int) -> Image? {
        let r = ImageRenderer(content: AdventShareCard(n: n).frame(width: 360, height: 640).environment(\.colorScheme, .dark))
        r.scale = 3
        return r.uiImage.map { Image(uiImage: $0) }
    }
}

struct AdventShareCard: View {
    let n: Int
    var animal = UserDefaults.standard.string(forKey: "animal") ?? Animal.sloth

    var body: some View {
        let fact = Advent.fact(n)
        ZStack {
            AdventNight()
            FlyingSleigh(still: 0.62).frame(height: 130).frame(maxHeight: .infinity, alignment: .top).padding(.top, 8)
            VStack(spacing: 18) {
                Text("Film fact of the day").font(.caption.weight(.bold)).textCase(.uppercase).tracking(2.5)
                    .foregroundStyle(Advent.gold)
                // Your animal peeking out of the opened door, in a Santa hat, holding what was behind it
                ZStack {
                    AdventDoorInside(corner: 16)
                    if BodyKind.at(.stories, animal) != nil {
                        AnimalPicture(emoji: animal, place: .stories, size: 76, outfit: .santa, still: true).offset(y: 2)
                    } else {
                        Text(animal).font(.system(size: 76))
                            .overlay(alignment: .top) {
                                SantaHat().frame(width: 46, height: 34).rotationEffect(.degrees(-14)).offset(x: 6, y: -20)
                            }
                            .offset(y: 8)
                    }
                    Text(Advent.ornament(n)).font(.system(size: 40))
                        .rotationEffect(.degrees(12))
                        .shadow(color: Color(hex: 0xFFD27A).opacity(0.8), radius: 8)
                        .offset(x: 42, y: 36)
                }
                .frame(width: 150, height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                // The door, swung open on its hinge
                .overlay(alignment: .leading) {
                    AdventDoorFace(color: Advent.red, motif: "", corner: 6, small: true)
                        .frame(width: 22, height: 150)
                        .rotation3DEffect(.degrees(-25), axis: (x: 0, y: 1, z: 0), anchor: .trailing, perspective: 0.5)
                        .offset(x: -24)
                }
                .overlay(alignment: .topLeading) {
                    Text(verbatim: String(n)).font(.system(size: 20, weight: .black, design: .serif))
                        .foregroundStyle(Advent.lightGold)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Advent.red)).overlay(Circle().strokeBorder(Advent.gold, lineWidth: 1.5))
                        .offset(x: -14, y: -14)
                }
                Text(fact.text)
                    .font(.system(size: 19, weight: .semibold, design: .serif))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.7)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(20)
                    .background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Advent.gold.opacity(0.5), lineWidth: 1))
                Text(verbatim: "🦥 Sloth Cinema").font(.footnote.weight(.semibold)).textCase(.uppercase).tracking(2)
                    .foregroundStyle(Advent.gold)
            }
            .padding(.horizontal, 26)
            .padding(.bottom, 140)
            .padding(.top, 100)
        }
    }
}

// MARK: - The facts

/// A fact about film history and the film industry around the world, in English and French.
struct FilmFact {
    let emoji: String
    let en: String
    let fr: String

    var text: String { StoryText.french ? fr : en }

    static let all: [FilmFact] = [
        FilmFact(emoji: "🎬", en: "On 28 December 1895, the Lumière brothers held the first paid public film screening, in the basement of the Grand Café in Paris.",
                 fr: "Le 28 décembre 1895, les frères Lumière organisent la première projection publique payante, au sous-sol du Grand Café à Paris."),
        FilmFact(emoji: "🚂", en: "Legend says the audience fled when the Lumières' train arrived at La Ciotat station on screen. Historians think it's probably a myth.",
                 fr: "La légende dit que le public s’est enfui devant L’Arrivée d’un train en gare de La Ciotat. Les historiens pensent que c’est sans doute un mythe."),
        FilmFact(emoji: "🌙", en: "Georges Méliès' A Trip to the Moon (1902) gave cinema one of its first iconic images: a rocket stuck in the Moon's eye.",
                 fr: "Le Voyage dans la Lune de Georges Méliès (1902) a donné au cinéma l’une de ses premières images cultes : une fusée plantée dans l’œil de la Lune."),
        FilmFact(emoji: "🪄", en: "Méliès said he discovered the stop trick by accident, when his camera jammed while filming a Paris street.",
                 fr: "Méliès racontait avoir découvert le trucage par arrêt de caméra par hasard, quand sa caméra s’est bloquée en filmant une rue de Paris."),
        FilmFact(emoji: "🥬", en: "Alice Guy, a secretary at Gaumont, directed La Fée aux choux in 1896, becoming one of the first people ever to tell a story on film.",
                 fr: "Alice Guy, secrétaire chez Gaumont, réalise La Fée aux choux en 1896 et devient l’une des toutes premières personnes à raconter une histoire en film."),
        FilmFact(emoji: "🌼", en: "Gaumont, founded in Paris in 1895, is the oldest film company in the world still in business.",
                 fr: "Gaumont, fondée à Paris en 1895, est la plus ancienne société de cinéma au monde encore en activité."),
        FilmFact(emoji: "🐓", en: "Before World War I, the French company Pathé, with its rooster logo, was the largest film company in the world.",
                 fr: "Avant la Première Guerre mondiale, Pathé et son coq était la plus grande société de cinéma du monde."),
        FilmFact(emoji: "🏚️", en: "Thomas Edison's Black Maria, built in 1893 in New Jersey, is considered the first film studio. It could turn to follow the sun.",
                 fr: "La Black Maria de Thomas Edison, construite en 1893 dans le New Jersey, est considérée comme le premier studio de cinéma. Elle pivotait pour suivre le soleil."),
        FilmFact(emoji: "🎞️", en: "35 mm film became the industry standard in 1909, and stayed so for about a century.",
                 fr: "La pellicule 35 mm devient le standard de l’industrie en 1909, et le reste pendant environ un siècle."),
        FilmFact(emoji: "🔥", en: "Early films were printed on highly flammable nitrate. About 75% of American silent films are now lost.",
                 fr: "Les premiers films étaient tirés sur du nitrate, très inflammable. Environ 75 % des films muets américains sont aujourd’hui perdus."),
        FilmFact(emoji: "⏱️", en: "Cinema runs at 24 frames per second, a speed fixed when sound arrived, so voices would sound right.",
                 fr: "Le cinéma défile à 24 images par seconde, une vitesse fixée à l’arrivée du parlant pour que les voix sonnent juste."),
        FilmFact(emoji: "🎤", en: "The Jazz Singer (1927) was the first feature film with synchronised dialogue. Its first words: \"You ain't heard nothin' yet!\"",
                 fr: "Le Chanteur de jazz (1927) est le premier long métrage avec des dialogues synchronisés. Premiers mots : « Vous n’avez encore rien entendu ! »"),
        FilmFact(emoji: "🏆", en: "The very first Academy Awards ceremony, in 1929, lasted about 15 minutes.",
                 fr: "La toute première cérémonie des Oscars, en 1929, a duré environ 15 minutes."),
        FilmFact(emoji: "🗿", en: "An Oscar statuette is 34 cm tall and weighs 3.85 kg.",
                 fr: "Une statuette des Oscars mesure 34 cm et pèse 3,85 kg."),
        FilmFact(emoji: "🏅", en: "Ben-Hur, Titanic and The Return of the King share the record of 11 Oscars each.",
                 fr: "Ben-Hur, Titanic et Le Retour du roi détiennent ensemble le record de 11 Oscars chacun."),
        FilmFact(emoji: "💍", en: "The Return of the King won all 11 Oscars it was nominated for, a clean sweep no other film has matched.",
                 fr: "Le Retour du roi a remporté les 11 Oscars pour lesquels il était nommé, un sans-faute jamais égalé."),
        FilmFact(emoji: "🐭", en: "Walt Disney won 22 competitive Oscars, more than anyone else in history.",
                 fr: "Walt Disney a remporté 22 Oscars en compétition, plus que quiconque dans l’histoire."),
        FilmFact(emoji: "🌀", en: "Parasite (2019) was the first film not in English to win the Oscar for Best Picture.",
                 fr: "Parasite (2019) est le premier film qui n’est pas en anglais à remporter l’Oscar du meilleur film."),
        FilmFact(emoji: "🌿", en: "Only two films have won both the Palme d'or and the Oscar for Best Picture: Marty (1955) and Parasite (2019).",
                 fr: "Seuls deux films ont remporté la Palme d’or et l’Oscar du meilleur film : Marty (1955) et Parasite (2019)."),
        FilmFact(emoji: "🌴", en: "The Cannes Film Festival was meant to open in September 1939. War broke out, and the first edition finally took place in 1946.",
                 fr: "Le Festival de Cannes devait ouvrir en septembre 1939. La guerre éclate, et la première édition n’a lieu qu’en 1946."),
        FilmFact(emoji: "🍃", en: "The Palme d'or was first awarded in 1955. Before that, Cannes gave a Grand Prix.",
                 fr: "La Palme d’or est décernée pour la première fois en 1955. Avant, Cannes remettait un Grand Prix."),
        FilmFact(emoji: "🪜", en: "The famous red-carpet stairs of the Palais des Festivals in Cannes have 24 steps. Just like this calendar has 24 doors.",
                 fr: "Les célèbres marches du Palais des Festivals à Cannes sont au nombre de 24. Tout comme les portes de ce calendrier."),
        FilmFact(emoji: "🤳", en: "Cannes has asked guests not to take selfies on the red carpet since 2018.",
                 fr: "Depuis 2018, Cannes demande aux invités de ne pas faire de selfies sur le tapis rouge."),
        FilmFact(emoji: "🦁", en: "The Venice Film Festival, first held in 1932, is the oldest film festival in the world. Its top prize is the Golden Lion.",
                 fr: "La Mostra de Venise, créée en 1932, est le plus ancien festival de cinéma au monde. Sa récompense suprême : le Lion d’or."),
        FilmFact(emoji: "🐻", en: "The Berlin Film Festival started in 1951, in a divided city. Its top prize is the Golden Bear, the bear of Berlin's coat of arms.",
                 fr: "La Berlinale est née en 1951, dans une ville divisée. Sa plus haute récompense est l’Ours d’or, l’ours des armoiries de Berlin."),
        FilmFact(emoji: "🇧🇫", en: "FESPACO, held in Ouagadougou since 1969, is Africa's biggest film festival. Its top prize is the Golden Stallion of Yennenga.",
                 fr: "Le FESPACO, à Ouagadougou depuis 1969, est le plus grand festival de cinéma d’Afrique. Sa récompense suprême : l’Étalon d’or de Yennenga."),
        FilmFact(emoji: "🌿", en: "Jane Campion was the first woman to win the Palme d'or, for The Piano in 1993. Julia Ducournau and Justine Triet followed.",
                 fr: "Jane Campion est la première femme à remporter la Palme d’or, pour La Leçon de piano en 1993. Julia Ducournau et Justine Triet ont suivi."),
        FilmFact(emoji: "🎬", en: "Kathryn Bigelow was the first woman to win the Oscar for Best Director, for The Hurt Locker in 2010.",
                 fr: "Kathryn Bigelow est la première femme à remporter l’Oscar de la meilleure réalisation, pour Démineurs en 2010."),
        FilmFact(emoji: "🗽", en: "The Hollywood sign first read \"HOLLYWOODLAND\". It was a 1923 advert for a housing estate; \"LAND\" came down in 1949.",
                 fr: "Le panneau Hollywood disait d’abord « HOLLYWOODLAND ». C’était une publicité de 1923 pour un lotissement ; « LAND » a été retiré en 1949."),
        FilmFact(emoji: "🔠", en: "Each letter of the Hollywood sign is about 14 metres tall.",
                 fr: "Chaque lettre du panneau Hollywood mesure environ 14 mètres de haut."),
        FilmFact(emoji: "⭐", en: "The Hollywood Walk of Fame has more than 2,700 stars set in its pavements.",
                 fr: "Le Walk of Fame d’Hollywood compte plus de 2 700 étoiles incrustées dans ses trottoirs."),
        FilmFact(emoji: "🇮🇳", en: "India makes more films than any other country, often more than 1,500 a year, in over 20 languages.",
                 fr: "L’Inde produit plus de films que tout autre pays, souvent plus de 1 500 par an, dans plus de 20 langues."),
        FilmFact(emoji: "🇳🇬", en: "Nigeria's Nollywood is one of the biggest film industries in the world by number of films made.",
                 fr: "Nollywood, au Nigeria, est l’une des plus grandes industries du cinéma au monde par le nombre de films produits."),
        FilmFact(emoji: "💃", en: "Dilwale Dulhania Le Jayenge (1995) played at the Maratha Mandir cinema in Mumbai for more than 20 years without a break.",
                 fr: "Dilwale Dulhania Le Jayenge (1995) a été projeté au cinéma Maratha Mandir de Mumbai pendant plus de 20 ans sans interruption."),
        FilmFact(emoji: "🇨🇳", en: "China has more cinema screens than any other country: more than 80,000.",
                 fr: "La Chine compte plus d’écrans de cinéma que tout autre pays : plus de 80 000."),
        FilmFact(emoji: "🇫🇷", en: "France has more cinema screens than any other country in Europe, about 6,000.",
                 fr: "La France compte plus d’écrans de cinéma que tout autre pays d’Europe, environ 6 000."),
        FilmFact(emoji: "🗼", en: "Paris has around 400 cinema screens, one of the densest networks of cinemas in the world.",
                 fr: "Paris compte environ 400 écrans de cinéma, l’un des réseaux de salles les plus denses au monde."),
        FilmFact(emoji: "🏛️", en: "Le Grand Rex in Paris, opened in 1932, has the largest cinema auditorium in Europe, with about 2,700 seats.",
                 fr: "Le Grand Rex à Paris, ouvert en 1932, possède la plus grande salle de cinéma d’Europe, avec environ 2 700 places."),
        FilmFact(emoji: "🎟️", en: "In 2019, French cinemas sold 213 million tickets, their best year since 1966.",
                 fr: "En 2019, les cinémas français ont vendu 213 millions de billets, leur meilleure année depuis 1966."),
        FilmFact(emoji: "🚢", en: "Titanic holds France's all-time admissions record, about 21.8 million tickets. The top French film is Bienvenue chez les Ch'tis, with 20.5 million.",
                 fr: "Titanic détient le record d’entrées en France, environ 21,8 millions. Le premier film français est Bienvenue chez les Ch’tis, avec 20,5 millions."),
        FilmFact(emoji: "🎉", en: "The Fête du cinéma has brought cheap tickets to French cinemas every summer since 1985.",
                 fr: "Depuis 1985, la Fête du cinéma propose chaque été des places à petit prix dans les salles françaises."),
        FilmFact(emoji: "🏆", en: "The Césars were created in 1976. The trophy is a compressed sculpture by the artist César, who gave the awards their name.",
                 fr: "Les César sont créés en 1976. Le trophée est une compression du sculpteur César, qui a donné son nom à la cérémonie."),
        FilmFact(emoji: "📚", en: "Henri Langlois co-founded the Cinémathèque française in 1936 and saved thousands of films from destruction.",
                 fr: "Henri Langlois cofonde la Cinémathèque française en 1936 et sauve des milliers de films de la destruction."),
        FilmFact(emoji: "🌊", en: "Godard's Breathless (1960) made the jump cut famous and became a symbol of the French New Wave.",
                 fr: "À bout de souffle de Godard (1960) a rendu célèbre le faux raccord et est devenu un symbole de la Nouvelle Vague."),
        FilmFact(emoji: "🏃", en: "François Truffaut won Best Director at Cannes in 1959 for The 400 Blows, his first feature film.",
                 fr: "François Truffaut remporte le prix de la mise en scène à Cannes en 1959 pour Les Quatre Cents Coups, son premier long métrage."),
        FilmFact(emoji: "🎈", en: "The Red Balloon (1956), a French short shot in Paris, won the Oscar for Best Original Screenplay: no other short film has.",
                 fr: "Le Ballon rouge (1956), court métrage tourné à Paris, a remporté l’Oscar du meilleur scénario original : aucun autre court métrage ne l’a fait."),
        FilmFact(emoji: "🐶", en: "The Artist (2011), a French film made almost entirely silent, won the Oscar for Best Picture. Jean Dujardin became the first French Best Actor.",
                 fr: "The Artist (2011), film français presque entièrement muet, remporte l’Oscar du meilleur film. Jean Dujardin devient le premier Français sacré meilleur acteur."),
        FilmFact(emoji: "🎙️", en: "Marion Cotillard won the Oscar for La Vie en rose (2007): the first Oscar for a performance in French.",
                 fr: "Marion Cotillard a reçu l’Oscar pour La Môme (2007) : le premier Oscar pour un rôle joué en français."),
        FilmFact(emoji: "☕", en: "The café in Amélie (2001) is the Café des Deux Moulins in Montmartre. It's still open.",
                 fr: "Le café d’Amélie Poulain (2001) est le Café des Deux Moulins, à Montmartre. Il est toujours ouvert."),
        FilmFact(emoji: "🐀", en: "To make Ratatouille (2007), set in Paris, a Pixar producer trained in the kitchen of a famous restaurant.",
                 fr: "Pour Ratatouille (2007), qui se passe à Paris, un producteur de Pixar a fait un stage dans la cuisine d’un grand restaurant."),
        FilmFact(emoji: "🎸", en: "The Rocky Horror Picture Show has been shown every week at Studio Galande, in Paris's Latin Quarter, since 1978.",
                 fr: "The Rocky Horror Picture Show est projeté chaque semaine au Studio Galande, dans le Quartier latin, depuis 1978."),
        FilmFact(emoji: "👠", en: "The Rocky Horror Picture Show (1975) has the longest theatrical run in history: it has never stopped playing somewhere.",
                 fr: "The Rocky Horror Picture Show (1975) détient la plus longue exploitation en salle de l’histoire : il n’a jamais cessé d’être projeté quelque part."),
        FilmFact(emoji: "🎩", en: "Charlie Chaplin's Tramp first appeared on screen in 1914.",
                 fr: "Charlot, le vagabond de Charlie Chaplin, apparaît pour la première fois à l’écran en 1914."),
        FilmFact(emoji: "🧛", en: "Nosferatu (1922) was an unauthorised adaptation of Dracula. A court ordered every copy destroyed, but a few survived.",
                 fr: "Nosferatu (1922) était une adaptation non autorisée de Dracula. Un tribunal a ordonné la destruction de toutes les copies, mais quelques-unes ont survécu."),
        FilmFact(emoji: "🤖", en: "In 2008, a nearly complete copy of Metropolis (1927), thought lost for decades, was found in Buenos Aires.",
                 fr: "En 2008, une copie presque complète de Metropolis (1927), qu’on croyait perdue depuis des décennies, a été retrouvée à Buenos Aires."),
        FilmFact(emoji: "✂️", en: "The oldest surviving animated feature is The Adventures of Prince Achmed (1926), made by Lotte Reiniger with paper cut-out silhouettes.",
                 fr: "Le plus ancien long métrage d’animation conservé est Les Aventures du prince Ahmed (1926), réalisé par Lotte Reiniger en silhouettes de papier découpé."),
        FilmFact(emoji: "🍎", en: "Snow White and the Seven Dwarfs (1937) was Disney's first feature. Many in Hollywood called it \"Disney's folly\" before it came out.",
                 fr: "Blanche-Neige et les Sept Nains (1937) est le premier long métrage de Disney. À Hollywood, beaucoup l’appelaient « la folie de Disney » avant sa sortie."),
        FilmFact(emoji: "🧸", en: "Toy Story (1995) was the first feature film made entirely with computer animation.",
                 fr: "Toy Story (1995) est le premier long métrage entièrement réalisé en images de synthèse."),
        FilmFact(emoji: "🐉", en: "Spirited Away (2001) was the first anime to win the Oscar for Best Animated Feature.",
                 fr: "Le Voyage de Chihiro (2001) est le premier film d’animation japonais à remporter l’Oscar du meilleur film d’animation."),
        FilmFact(emoji: "🦁", en: "The Lion King (1994) is the highest-grossing hand-drawn animated film ever.",
                 fr: "Le Roi lion (1994) est le film d’animation dessiné à la main le plus rentable de l’histoire."),
        FilmFact(emoji: "🦍", en: "King Kong (1933) was brought to life with stop-motion models only about 46 cm tall.",
                 fr: "King Kong (1933) a été animé image par image avec des maquettes d’environ 46 cm de haut seulement."),
        FilmFact(emoji: "🦖", en: "Godzilla (1954) was played by a stuntman in a heavy rubber suit, walking through miniature models of Tokyo.",
                 fr: "Godzilla (1954) était joué par un cascadeur dans un lourd costume en caoutchouc, au milieu de maquettes de Tokyo."),
        FilmFact(emoji: "⚔️", en: "Kurosawa's Seven Samurai (1954) was remade as the western The Magnificent Seven (1960).",
                 fr: "Les Sept Samouraïs de Kurosawa (1954) a été adapté en western : Les Sept Mercenaires (1960)."),
        FilmFact(emoji: "🇮🇳", en: "Satyajit Ray received an honorary Oscar in 1992, from his hospital bed in Kolkata, weeks before he died.",
                 fr: "Satyajit Ray a reçu un Oscar d’honneur en 1992, depuis son lit d’hôpital à Calcutta, quelques semaines avant sa mort."),
        FilmFact(emoji: "🇸🇳", en: "Ousmane Sembène, often called the father of African cinema, made Black Girl in 1966, one of the first feature films by a sub-Saharan African director.",
                 fr: "Ousmane Sembène, souvent appelé le père du cinéma africain, réalise La Noire de… en 1966, l’un des premiers longs métrages d’un cinéaste d’Afrique subsaharienne."),
        FilmFact(emoji: "🚲", en: "The lead of Bicycle Thieves (1948) was played by a factory worker, not a professional actor.",
                 fr: "Le rôle principal du Voleur de bicyclette (1948) était tenu par un ouvrier d’usine, pas par un acteur professionnel."),
        FilmFact(emoji: "🛷", en: "Citizen Kane topped the Sight and Sound critics' poll of the greatest films every ten years from 1962 to 2002.",
                 fr: "Citizen Kane a été élu meilleur film de tous les temps par le sondage de la revue Sight and Sound tous les dix ans de 1962 à 2002."),
        FilmFact(emoji: "🌀", en: "In 2012, Vertigo took over from Citizen Kane at the top of the Sight and Sound poll.",
                 fr: "En 2012, Sueurs froides a détrôné Citizen Kane en tête du sondage de Sight and Sound."),
        FilmFact(emoji: "🥔", en: "In 2022, Jeanne Dielman by Chantal Akerman became the first film by a woman to top the Sight and Sound poll.",
                 fr: "En 2022, Jeanne Dielman de Chantal Akerman devient le premier film réalisé par une femme à arriver en tête du sondage de Sight and Sound."),
        FilmFact(emoji: "🔪", en: "Alfred Hitchcock never won a competitive Oscar.",
                 fr: "Alfred Hitchcock n’a jamais remporté d’Oscar en compétition."),
        FilmFact(emoji: "🍫", en: "The blood in Psycho's shower scene (1960) was chocolate syrup.",
                 fr: "Le sang de la scène de la douche de Psychose (1960) était du sirop de chocolat."),
        FilmFact(emoji: "👠", en: "In the book, Dorothy's slippers are silver. The Wizard of Oz (1939) made them ruby to show off Technicolor.",
                 fr: "Dans le livre, les souliers de Dorothy sont argentés. Le Magicien d’Oz (1939) les a rendus rubis pour mettre en valeur le Technicolor."),
        FilmFact(emoji: "🌈", en: "Becky Sharp (1935) was the first feature film shot entirely in three-strip Technicolor.",
                 fr: "Becky Sharp (1935) est le premier long métrage entièrement tourné en Technicolor trichrome."),
        FilmFact(emoji: "💨", en: "Adjusted for inflation, Gone with the Wind (1939) is the highest-grossing film of all time.",
                 fr: "En tenant compte de l’inflation, Autant en emporte le vent (1939) est le plus gros succès de l’histoire du cinéma."),
        FilmFact(emoji: "🌊", en: "Avatar (2009) is the highest-grossing film ever without adjusting for inflation, with about $2.9 billion.",
                 fr: "Sans tenir compte de l’inflation, Avatar (2009) est le plus gros succès de l’histoire, avec environ 2,9 milliards de dollars."),
        FilmFact(emoji: "🦈", en: "Jaws (1975) is often called the first summer blockbuster. Its mechanical shark broke down so often that Spielberg mostly kept it off screen.",
                 fr: "Les Dents de la mer (1975) est souvent présenté comme le premier blockbuster de l’été. Son requin mécanique tombait si souvent en panne que Spielberg l’a surtout caché."),
        FilmFact(emoji: "🌌", en: "George Lucas took a smaller fee for Star Wars (1977) in exchange for the merchandising rights. It made him a fortune.",
                 fr: "George Lucas a accepté un salaire plus bas pour La Guerre des étoiles (1977) en échange des droits sur les produits dérivés. Ils ont fait sa fortune."),
        FilmFact(emoji: "🔊", en: "Star Wars (1977) helped make Dolby Stereo sound standard in cinemas.",
                 fr: "La Guerre des étoiles (1977) a contribué à imposer le son Dolby Stéréo dans les salles."),
        FilmFact(emoji: "👽", en: "E.T. (1982) was filmed mostly in story order, to help the child actors feel the emotions of the ending.",
                 fr: "E.T. (1982) a été tourné presque dans l’ordre du récit, pour aider les jeunes acteurs à ressentir les émotions de la fin."),
        FilmFact(emoji: "🪓", en: "For The Shining (1980), Stanley Kubrick shot one scene 127 times, a world record for a dialogue scene.",
                 fr: "Pour Shining (1980), Stanley Kubrick a tourné une scène 127 fois, un record du monde pour une scène dialoguée."),
        FilmFact(emoji: "🎥", en: "The Steadicam was first used in a feature in 1976, and soon after for Rocky running up the Philadelphia steps.",
                 fr: "Le Steadicam est utilisé pour la première fois dans un long métrage en 1976, puis pour la course de Rocky dans les marches de Philadelphie."),
        FilmFact(emoji: "🕶️", en: "The Matrix's (1999) \"bullet time\" used about 120 still cameras fired one after the other around the actor.",
                 fr: "Le « bullet time » de Matrix (1999) utilisait environ 120 appareils photo déclenchés les uns après les autres autour de l’acteur."),
        FilmFact(emoji: "🏜️", en: "Lawrence of Arabia (1962) runs nearly four hours without a single speaking role for a woman.",
                 fr: "Lawrence d’Arabie (1962) dure près de quatre heures sans un seul rôle parlant féminin."),
        FilmFact(emoji: "🦁", en: "MGM's roaring lion has been played by at least seven different lions since the 1910s.",
                 fr: "Le lion rugissant de la MGM a été incarné par au moins sept lions différents depuis les années 1910."),
        FilmFact(emoji: "🍸", en: "James Bond is the longest-running film series with the same character: 25 official films since Dr. No in 1962.",
                 fr: "James Bond est la plus longue saga autour d’un même personnage : 25 films officiels depuis James Bond 007 contre Dr No en 1962."),
        FilmFact(emoji: "💍", en: "The Lord of the Rings trilogy was shot all at once, over 274 days in New Zealand.",
                 fr: "La trilogie du Seigneur des anneaux a été tournée d’un seul tenant, en 274 jours en Nouvelle-Zélande."),
        FilmFact(emoji: "⛰️", en: "For Fitzcarraldo (1982), Werner Herzog had a real 320-tonne steamship hauled over a hill in the Amazon.",
                 fr: "Pour Fitzcarraldo (1982), Werner Herzog a fait hisser un vrai bateau à vapeur de 320 tonnes par-dessus une colline en Amazonie."),
        FilmFact(emoji: "🚁", en: "Apocalypse Now's shoot was planned for 16 weeks. It lasted more than a year.",
                 fr: "Le tournage d’Apocalypse Now était prévu pour 16 semaines. Il a duré plus d’un an."),
        FilmFact(emoji: "🏖️", en: "The D-Day landing in Saving Private Ryan (1998) was filmed on a beach in Ireland, not in Normandy.",
                 fr: "Le débarquement d’Il faut sauver le soldat Ryan (1998) a été tourné sur une plage d’Irlande, pas en Normandie."),
        FilmFact(emoji: "🔨", en: "Oldboy's (2003) corridor fight is a single continuous shot. It took 17 takes over three days.",
                 fr: "Le combat dans le couloir d’Old Boy (2003) est un seul plan continu. Il a fallu 17 prises sur trois jours."),
        FilmFact(emoji: "🏆", en: "Meryl Streep holds the record for acting Oscar nominations: 21.",
                 fr: "Meryl Streep détient le record de nominations aux Oscars pour une interprétation : 21."),
        FilmFact(emoji: "🌟", en: "Katharine Hepburn won four Oscars for Best Actress, more than any other performer.",
                 fr: "Katharine Hepburn a remporté quatre Oscars de la meilleure actrice, plus que n’importe quel autre interprète."),
        FilmFact(emoji: "🎭", en: "Daniel Day-Lewis is the only man to have won three Oscars for Best Actor.",
                 fr: "Daniel Day-Lewis est le seul homme à avoir remporté trois Oscars du meilleur acteur."),
        FilmFact(emoji: "🎼", en: "John Williams, composer of Star Wars, Jaws and Harry Potter, has more than 50 Oscar nominations.",
                 fr: "John Williams, compositeur de Star Wars, des Dents de la mer et d’Harry Potter, compte plus de 50 nominations aux Oscars."),
        FilmFact(emoji: "👵", en: "Agnès Varda was 89 when she was nominated for Faces Places, the oldest person ever nominated for a competitive Oscar at the time.",
                 fr: "Agnès Varda avait 89 ans lors de sa nomination pour Visages Villages, la personne la plus âgée jamais nommée en compétition aux Oscars à l’époque."),
        FilmFact(emoji: "🏛️", en: "Cinecittà, Rome's great film studios, opened in 1937. Ben-Hur's chariot race was filmed there.",
                 fr: "Cinecittà, les grands studios de Rome, ouvrent en 1937. La course de chars de Ben-Hur y a été tournée."),
        FilmFact(emoji: "🚗", en: "The first drive-in cinema opened in New Jersey in 1933.",
                 fr: "Le premier cinéma drive-in ouvre dans le New Jersey en 1933."),
        FilmFact(emoji: "🇨🇦", en: "IMAX was invented in Canada and first shown at the 1970 World Expo in Osaka.",
                 fr: "L’IMAX a été inventé au Canada et présenté pour la première fois à l’Exposition universelle d’Osaka en 1970."),
        FilmFact(emoji: "🕶️", en: "Bwana Devil (1952) launched the first 3D craze, with cardboard glasses handed out in cinemas.",
                 fr: "Bwana Devil (1952) a lancé la première vague du cinéma en 3D, avec des lunettes en carton distribuées dans les salles."),
        FilmFact(emoji: "🍿", en: "Popcorn became the cinema snack during the Great Depression of the 1930s: it was cheap and smelled wonderful.",
                 fr: "Le pop-corn s’impose dans les cinémas pendant la Grande Dépression des années 1930 : il ne coûtait presque rien et sentait bon."),
        FilmFact(emoji: "🎬", en: "The clapperboard's clap lets editors line up picture and sound exactly.",
                 fr: "Le clap du clap de tournage permet aux monteurs de synchroniser exactement l’image et le son."),
        FilmFact(emoji: "🔮", en: "Antoine Lumière, the brothers' father, is said to have called cinema \"an invention without a future\".",
                 fr: "On prête à Antoine Lumière, le père des deux frères, cette phrase : le cinéma est « une invention sans avenir »."),
        FilmFact(emoji: "🎄", en: "It's a Wonderful Life (1946) disappointed at the box office. It became a Christmas classic when TV channels showed it again and again in the 1970s and 80s.",
                 fr: "La vie est belle (1946) a déçu au box-office. Il est devenu un classique de Noël grâce aux télévisions qui l’ont diffusé encore et encore dans les années 70 et 80."),
        FilmFact(emoji: "🎅", en: "Edmund Gwenn won an Oscar for playing Santa Claus in Miracle on 34th Street (1947).",
                 fr: "Edmund Gwenn a reçu un Oscar pour son rôle de Père Noël dans Le Miracle de la 34e rue (1947)."),
        FilmFact(emoji: "🧥", en: "Le Père Noël est une ordure (1982) began as a stage play by the Splendid troupe before becoming a French Christmas cult film.",
                 fr: "Le Père Noël est une ordure (1982) était d’abord une pièce de la troupe du Splendid avant de devenir un film culte de Noël."),
        FilmFact(emoji: "🏠", en: "Home Alone (1990) was the highest-grossing live-action comedy for two decades.",
                 fr: "Maman, j’ai raté l’avion (1990) a été la comédie en prises de vues réelles la plus rentable pendant vingt ans."),
        FilmFact(emoji: "🎞️", en: "Mad Max: Fury Road (2015) was cut from about 480 hours of footage.",
                 fr: "Mad Max: Fury Road (2015) a été monté à partir d’environ 480 heures de rushes."),
        FilmFact(emoji: "🎬", en: "The word \"cinema\" comes from the Lumières' Cinématographe, from the Greek for \"writing movement\".",
                 fr: "Le mot « cinéma » vient du Cinématographe des Lumière, du grec « écrire le mouvement »."),
    ]
}
