import SwiftUI

// MARK: - Film of the day: the screens

/// Films page toolbar: opens today's film, with a dot until you've played it.
struct GuessButton: View {
    @Environment(Store.self) private var store

    var body: some View {
        let played = Guess.shared.game(D.today).finished
        Button { store.openGuess = EditTarget(id: D.today) } label: {
            Image(systemName: "film.stack")
                .overlay(alignment: .topTrailing) {
                    if !played {
                        Circle().fill(Color.red).frame(width: 8, height: 8).offset(x: 4, y: -3)
                    }
                }
        }
        .accessibilityLabel("Film of the day")
        .accessibilityValue(played ? String(localized: "Played") : String(localized: "Not played yet"))
    }
}

struct GuessView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var day: String
    @State private var text = ""
    @State private var showArchive = false
    @State private var showStats = false
    @State private var confirmGiveUp = false
    @State private var wrongShake = 0
    @State private var showDuoStart = false
    @State private var openTeam: DuoRef?
    @FocusState private var typing: Bool

    init(day: String) { _day = State(initialValue: day) }

    private var guess: Guess { Guess.shared }

    var body: some View {
        let g = guess.game(day)
        let answer = guess.answer(day)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let answer {
                        FilmDuoStrip(day: day) { openTeam = $0 }
                        header(g)
                        if g.finished {
                            GuessResultCard(day: day, game: g, answer: answer) { showArchive = true }
                        } else if FilmDuos.shared.waitingRace(day) {
                            Label("Your race starts once everyone has answered. Hold on!", systemImage: "hourglass")
                                .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                        } else {
                            searchBox(g)
                        }
                        let tried = g.guesses.compactMap { guess.byId[$0] }
                        if !g.finished, (g.help ?? 0) > 0 {
                            GuessHelpCard(clue: g.clue, synopsis: (g.help ?? 0) >= 2 ? answer.synopsis : nil)
                        }
                        if !g.finished, !tried.isEmpty {
                            GuessKnowledgeCard(knowledge: guess.knowledge(day, answer: answer))
                        }
                        if !tried.isEmpty {
                            Text(g.finished ? "Your guesses" : "Your guesses, latest first")
                                .font(.headline).padding(.top, 4)
                            ForEach(Array(tried.enumerated().reversed()), id: \.element.id) { i, f in
                                GuessRow(film: f, clue: GuessClue(f, answer: answer), number: i + 1)
                            }
                        }
                        if !g.finished && !g.guesses.isEmpty {
                            // Help first (a random clue, then the synopsis), giving up last
                            switch guess.nextHelp(day) {
                            case 1?:
                                Button { withAnimation { guess.takeHelp(day) } } label: {
                                    Label("Stuck? Get a clue", systemImage: "lightbulb").frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered).tint(.yellow).padding(.top, 8)
                            case 2?:
                                Button { withAnimation { guess.takeHelp(day) } } label: {
                                    Label("Still stuck? Read the synopsis", systemImage: "text.quote").frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered).tint(.yellow).padding(.top, 8)
                            default:
                                Button(role: .destructive) { confirmGiveUp = true } label: {
                                    Label("Give up and see the film", systemImage: "flag")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                                .padding(.top, 8)
                            }
                        }
                    } else {
                        ContentUnavailableView("No film today", systemImage: "film",
                                               description: Text("The list of films couldn't be loaded."))
                    }
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(day == D.today ? String(localized: "Film of the day") : D.fmtCap(day, "d MMMM"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Close")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    DuoButton { showDuoStart = true }
                    LeaderboardButton()
                    Button { showArchive = true } label: { Image(systemName: "calendar") }
                        .accessibilityLabel("Past days")
                    Button { showStats = true } label: { Image(systemName: "chart.bar") }
                        .accessibilityLabel("Stats and badges")
                }
            }
            .confirmationDialog("Give up?", isPresented: $confirmGiveUp, titleVisibility: .visible) {
                Button("Give up and see the film", role: .destructive) {
                    withAnimation { guess.giveUp(day) }
                }
            } message: {
                Text("The game counts as not found.")
            }
            .sheet(isPresented: $showArchive) {
                GuessArchiveView(current: day) { d in
                    day = d
                    text = ""
                    showArchive = false
                }
            }
            .sheet(isPresented: $showStats) { GuessStatsView() }
            .sheet(isPresented: $showDuoStart) {
                FilmDuoStartView(day: day) { ref in
                    Task { try? await Task.sleep(for: .milliseconds(500)); openTeam = ref }
                }
            }
            .fullScreenCover(item: $openTeam) { ref in FilmDuoScreen(ref: ref).tint(Color.themeInk) }
            .task(id: day) {
                if g.finished { await guess.refreshRank(day) }
            }
            .task(id: "duo " + day + "\(FilmDuos.shared.duos(day).count)") { await FilmDuos.shared.watch(day) }
        }
        .overlay { GuessBadgePopup() }
    }

    private func header(_ g: GuessGame) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(day == D.today ? String(localized: "Today's film") : D.fmtCap(day, "EEEE d MMMM yyyy"))
                .font(.caption.weight(.semibold)).foregroundStyle(.secondary).textCase(.uppercase)
            Text("Which film is hiding?").font(.title2.weight(.bold))
            if !g.finished {
                Text("A well-known film from 1975 on. Type any film: each guess shows what it shares with the mystery film. Narrow it down in as few tries as you can.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    private func searchBox(_ g: GuessGame) -> some View {
        GuessSearchBox(text: $text, excluding: g.guesses, nextTry: g.tries + 1, shake: wrongShake, typing: $typing) { submit($0) }
    }

    private func submit(_ f: GuessFilm) {
        let found = guess.play(f, day: day)
        text = ""
        if found {
            typing = false
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.default) { wrongShake += 1 }
        }
    }
}

/// The film search of the game: suggestions as you type, the try number, a shake on a wrong guess.
struct GuessSearchBox: View {
    @Binding var text: String
    let excluding: [String]
    let nextTry: Int
    let shake: Int
    var typing: FocusState<Bool>.Binding
    let pick: (GuessFilm) -> Void

    var body: some View {
        let hits = Guess.shared.suggestions(text, excluding: excluding)
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Type a film title", text: $text)
                    .focused(typing)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.go)
                    .onSubmit { if let f = hits.first { pick(f) } }
                if !text.isEmpty {
                    Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary) }
                        .accessibilityLabel("Clear")
                }
                Text("\(nextTry)").font(.caption.weight(.bold)).monospacedDigit()
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Color.theme.opacity(0.15), in: Capsule())
                    .foregroundStyle(Color.themeInk)
                    .accessibilityLabel(String(localized: "Try \(nextTry)"))
            }
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
            .modifier(Shake(amount: CGFloat(shake)))
            if !hits.isEmpty {
                VStack(spacing: 0) {
                    ForEach(hits) { f in
                        Button { pick(f) } label: {
                            HStack(spacing: 10) {
                                PosterTile(title: f.title, cat: .O, width: 30, url: f.i, year: String(f.y), orig: f.e)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(f.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                                    Text([String(f.y), f.otherTitle].compactMap { $0 }.joined(separator: " · "))
                                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    if !f.c.isEmpty {
                                        Text("⭐️ " + f.c.prefix(2).joined(separator: ", "))
                                            .font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if f.id != hits.last?.id { Divider().padding(.leading, 52) }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                .padding(.top, 6)
            } else if text.trimmingCharacters(in: .whitespaces).count >= 2 {
                Text("No well-known film by that name. Try its French or English title.")
                    .font(.caption).foregroundStyle(.secondary).padding(.top, 6).padding(.horizontal, 4)
            }
        }
    }

}

private struct Shake: GeometryEffect {
    var amount: CGFloat
    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 6 * sin(amount * .pi * 4), y: 0))
    }
}

// MARK: Pieces

/// Chips that wrap onto as many lines as they need.
struct WrapLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, line: CGFloat = 0, widest: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width { x = 0; y += line + spacing; line = 0 }
            x += size.width + spacing
            widest = max(widest, x - spacing)
            line = max(line, size.height)
        }
        return CGSize(width: min(widest, width), height: y + line)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, line: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX { x = bounds.minX; y += line + spacing; line = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            line = max(line, size.height)
        }
    }
}

/// A clue: green when it matches, yellow when close, grey otherwise.
struct GuessChip: View {
    enum Tone { case match, close, none }
    let text: String
    var icon: String? = nil
    var tone: Tone = .none

    var body: some View {
        HStack(spacing: 3) {
            Text(text)
            if let icon { Image(systemName: icon).font(.caption2.weight(.bold)) }
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(background, in: Capsule())
        .foregroundStyle(tone == .none ? Color.secondary : Color.primary)
    }

    private var background: Color {
        switch tone {
        case .match: return Color.green.opacity(0.35)
        case .close: return Color.yellow.opacity(0.45)
        case .none: return Color(.tertiarySystemFill)
        }
    }
}

enum GuessText {
    static func minutes(_ m: Int) -> String { m >= 60 ? String(format: "%dh%02d", m / 60, m % 60) : "\(m) min" }

    static func arrow(_ n: GuessClue.Number?) -> String? {
        switch n {
        case .up: return "arrow.up"
        case .down: return "arrow.down"
        default: return nil
        }
    }

    /// "$1.8 bn", "$450 M" (box office in US dollars).
    static func money(_ usd: Int) -> String {
        let d = Double(usd)
        if d >= 1e9 { return "$" + (d / 1e9).formatted(.number.precision(.fractionLength(1))) + (D.isFrench ? " Md" : " bn") }
        return "$" + Int((d / 1e6).rounded()).formatted() + " M"
    }

    /// "4.2 ★" with the phone's decimal separator.
    static func stars(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(1))) + " ★" }

    static func award(_ key: String) -> String? {
        switch key {
        case "palme": return String(localized: "🌴 Palme d'Or")
        case "oscar": return String(localized: "🏆 Oscar for Best Picture")
        case "cesar": return String(localized: "🏆 César for Best Film")
        case "bear": return String(localized: "🐻 Golden Bear")
        default: return nil
        }
    }
}

struct GuessRow: View {
    let film: GuessFilm
    let clue: GuessClue
    let number: Int

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            PosterTile(title: film.title, cat: .O, width: 48, url: film.i, year: String(film.y), orig: film.e)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(film.title).font(.subheadline.weight(.bold)).lineLimit(2)
                    Spacer(minLength: 4)
                    Text("#\(number)").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                }
                if clue.isAnswer {
                    GuessChip(text: String(localized: "That's the film!"), icon: "checkmark", tone: .match)
                } else {
                    WrapLayout {
                        GuessChip(text: String(film.y), icon: GuessText.arrow(clue.year),
                                  tone: clue.year == .same ? .match : (clue.yearClose ? .close : .none))
                        if let m = film.m {
                            GuessChip(text: GuessText.minutes(m), icon: GuessText.arrow(clue.minutes),
                                      tone: clue.minutes == .same ? .match : (clue.minutesClose ? .close : .none))
                        }
                        ForEach(film.g, id: \.self) { g in
                            GuessChip(text: GuessGenre.label(g), tone: clue.genres.contains(g) ? .match : .none)
                        }
                        ForEach(film.d.prefix(2), id: \.self) { d in
                            GuessChip(text: "🎬 " + d, tone: clue.directors.contains(d) ? .match : .none)
                        }
                        // Its best-known actors, plus any further down the cast that are also in the mystery film
                        ForEach(film.c.prefix(3) + clue.cast.filter { !film.c.prefix(3).contains($0) }, id: \.self) { a in
                            GuessChip(text: "⭐️ " + a, tone: clue.cast.contains(a) ? .match : .none)
                        }
                        ForEach(film.k.prefix(2), id: \.self) { k in
                            GuessChip(text: Guess.shared.country(k), tone: clue.countries.contains(k) ? .match : .none)
                        }
                        ForEach((film.l ?? []).prefix(2), id: \.self) { l in
                            GuessChip(text: film.language(l), tone: clue.languages.contains(l) ? .match : .none)
                        }
                        if let box = film.b, clue.boxOffice != nil {
                            GuessChip(text: "💰 " + GuessText.money(box), icon: GuessText.arrow(clue.boxOffice),
                                      tone: clue.boxOffice == .same ? .match : (clue.boxOfficeClose ? .close : .none))
                        }
                        if let aud = film.a, clue.audience != nil {
                            GuessChip(text: "👥 " + GuessText.stars(aud), icon: GuessText.arrow(clue.audience),
                                      tone: clue.audience == .same ? .match : (clue.audienceClose ? .close : .none))
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
        .accessibilityHint(hint)
    }

    private var hint: String {
        guard !clue.isAnswer else { return "" }
        var parts: [String] = []
        switch clue.year {
        case .up: parts.append(String(localized: "The film is more recent"))
        case .down: parts.append(String(localized: "The film is older"))
        case .same: parts.append(String(localized: "Same year"))
        }
        switch clue.minutes {
        case .up: parts.append(String(localized: "The film is longer"))
        case .down: parts.append(String(localized: "The film is shorter"))
        case .same: parts.append(String(localized: "Same length"))
        case nil: break
        }
        switch clue.boxOffice {
        case .up: parts.append(String(localized: "The film made more at the box office"))
        case .down: parts.append(String(localized: "The film made less at the box office"))
        case .same: parts.append(String(localized: "Same box office"))
        case nil: break
        }
        switch clue.audience {
        case .up: parts.append(String(localized: "Audiences rated the film higher"))
        case .down: parts.append(String(localized: "Audiences rated the film lower"))
        case .same: parts.append(String(localized: "Same audience rating"))
        case nil: break
        }
        return parts.joined(separator: ". ")
    }
}

/// The help you asked for: a clue, then the synopsis.
struct GuessHelpCard: View {
    let clue: String?
    let synopsis: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Help", systemImage: "lightbulb.fill").font(.headline).foregroundStyle(.yellow)
            if let clue { Text(clue).font(.subheadline.weight(.semibold)) }
            if let synopsis {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Synopsis").font(.caption).foregroundStyle(.secondary)
                    Text(synopsis).font(.subheadline).italic()
                    Text("Source: Wikipedia").font(.caption2).foregroundStyle(.tertiary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.yellow.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.yellow.opacity(0.3)))
    }
}

/// "What you know": every clue so far, put together.
struct GuessKnowledgeCard: View {
    let knowledge: GuessKnowledge

    var body: some View {
        let k = knowledge
        VStack(alignment: .leading, spacing: 10) {
            Label("What you know", systemImage: "lightbulb").font(.headline)
            line("Year", value: k.yearExact.map { String($0) } ?? (k.yearMin == k.yearMax ? String(k.yearMin) : "\(k.yearMin) – \(k.yearMax)"),
                 sure: k.yearExact != nil)
            if let lengthText {
                line("Length", value: lengthText, sure: k.minExact != nil)
            }
            if let box = boxText { line("Box office", value: box, sure: k.boxExact != nil) }
            if let aud = audienceText { line("Audience", value: aud, sure: k.audExact != nil) }
            let a = k.answer
            chips("Genres", k.genres.map(GuessGenre.label), of: a.g.count)
            chips("Director", k.directors.map { "🎬 " + $0 }, of: a.d.count)
            chips("Cast", k.cast.map { "⭐️ " + $0 }, of: a.c.count)
            chips("Country", k.countries.map(Guess.shared.country), of: a.k.count)
            chips("Languages", k.languages.map(answerLanguage), of: min((a.l ?? []).count, 4))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.theme.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.theme.opacity(0.25)))
    }

    /// What you found, in green, then how many are still to find: "🇺🇸 English  +2 to find".
    @ViewBuilder private func chips(_ label: LocalizedStringKey, _ found: [String], of total: Int) -> some View {
        if total > 0 {
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.caption).foregroundStyle(.secondary)
                WrapLayout {
                    ForEach(found, id: \.self) { GuessChip(text: $0, tone: .match) }
                    if total > found.count {
                        GuessChip(text: found.isEmpty ? String(localized: "\(total) to find") : String(localized: "+\(total - found.count) to find"),
                                  icon: "questionmark")
                    }
                }
            }
        }
    }

    /// A found language gets the mystery film's flag (English in an American film is 🇺🇸).
    private func answerLanguage(_ code: String) -> String { knowledge.answer.language(code) }

    private var boxText: String? {
        let k = knowledge
        if let b = k.boxExact { return "≈ " + GuessText.money(b) }
        switch (k.boxMin, k.boxMax) {
        case let (lo?, hi?): return "\(GuessText.money(lo)) – \(GuessText.money(hi))"
        case let (lo?, nil): return String(localized: "more than \(GuessText.money(lo))")
        case let (nil, hi?): return String(localized: "less than \(GuessText.money(hi))")
        default: return nil
        }
    }

    private var audienceText: String? {
        let k = knowledge
        if let a = k.audExact { return GuessText.stars(a) }
        switch (k.audMin, k.audMax) {
        case let (lo?, hi?): return "\(GuessText.stars(lo)) – \(GuessText.stars(hi))"
        case let (lo?, nil): return String(localized: "more than \(GuessText.stars(lo))")
        case let (nil, hi?): return String(localized: "less than \(GuessText.stars(hi))")
        default: return nil
        }
    }

    private var lengthText: String? {
        let k = knowledge
        if let m = k.minExact { return GuessText.minutes(m) }
        switch (k.minMin, k.minMax) {
        case let (lo?, hi?): return "\(GuessText.minutes(lo)) – \(GuessText.minutes(hi))"
        case let (lo?, nil): return String(localized: "more than \(GuessText.minutes(lo - 1))")
        case let (nil, hi?): return String(localized: "less than \(GuessText.minutes(hi + 1))")
        default: return nil
        }
    }

    private func line(_ label: LocalizedStringKey, value: String, sure: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.caption).foregroundStyle(.secondary).frame(width: 70, alignment: .leading)
            Text(value).font(.subheadline.weight(.semibold))
            if sure { Image(systemName: "checkmark.circle.fill").font(.caption).foregroundStyle(.green) }
        }
    }
}

/// Once the game is over: the film, your score, your rank and sharing.
struct GuessResultCard: View {
    let day: String
    let game: GuessGame
    let answer: GuessFilm
    let more: () -> Void
    @State private var sharing = false

    var body: some View {
        VStack(spacing: 10) {
            Text(game.won == true ? "🎉" : "🦥").font(.system(size: 44))
            Text(game.won == true
                 ? (game.tries == 1 ? String(localized: "Found on the first try!") : String(localized: "Found in \(game.tries) tries!"))
                 : String(localized: "The film was…"))
                .font(.title3.weight(.bold))
            PosterTile(title: answer.title, cat: .O, width: 140, url: answer.i, year: String(answer.y), orig: answer.e)
            Text(answer.title).font(.headline).multilineTextAlignment(.center)
            Text(([String(answer.y)] + answer.d.prefix(1) + [answer.m.map(GuessText.minutes)].compactMap { $0 }).joined(separator: " · "))
                .font(.subheadline).foregroundStyle(.secondary)
            if !answer.c.isEmpty {
                Text("⭐️ " + answer.c.prefix(6).joined(separator: ", ")).font(.caption).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            GuessFacts(film: answer)
            if let with = game.with {
                Label(game.won == true ? String(localized: "Found together with \(with)") : String(localized: "Played together with \(with)"),
                      systemImage: "person.2.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.themeInk)
            } else {
                pointsLine
                rank
            }
            HStack {
                Button { sharing = true } label: {
                    Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button(action: more) {
                    Label("Other days", systemImage: "calendar").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
        .sheet(isPresented: $sharing) { GuessShareView(day: day, answer: answer) }
    }

    /// "+90 points · #2 this month ▲1"
    @ViewBuilder private var pointsLine: some View {
        let pts = GuessPoints.of(game, day: day)
        let lb = Leaderboard.shared
        let month = String(D.today.prefix(7))
        HStack(spacing: 8) {
            Text("+\(pts) points").font(.headline.monospacedDigit())
                .foregroundStyle(pts > 0 ? Color.green : Color.secondary)
            if lb.joined, let me = lb.myId, let mine = lb.standings(month).first(where: { $0.id == me }) {
                Text("·").foregroundStyle(.secondary)
                Text("#\(mine.rank) this month").font(.subheadline.weight(.semibold))
                RankMove(move: lb.movement(me, prefix: month))
            }
        }
    }

    @ViewBuilder private var rank: some View {
        if let top = game.top, let n = game.players, n >= 2 {
            Label(String(localized: "Top \(top) % of \(n) Sloth Cinema players"), systemImage: "person.3")
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.themeInk)
        } else if game.won == true, game.players == 1 {
            Label("First Sloth Cinema player to find it", systemImage: "person")
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.themeInk)
        }
        if let o = game.order, (game.finders ?? 0) >= 2 || o > 1 {
            Label(o == 1 ? String(localized: "First of \(game.finders ?? 1) players to find it today")
                         : String(localized: "Found it #\(o) of \(game.finders ?? o) players today"),
                  systemImage: o == 1 ? "medal" : "stopwatch")
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.themeInk)
        }
    }
}

/// How the film did: awards, ratings, box office, and what Sloth Cinema users think of it.
struct GuessFacts: View {
    let film: GuessFilm

    var body: some View {
        let awards = (film.w ?? []).compactMap(GuessText.award)
        let sloth = film.fromListings && CommunityCache.visible ? Community.shared.ratings[film.id] : nil
        if !awards.isEmpty || film.r != nil || film.a != nil || film.b != nil || film.n != nil || sloth != nil || !(film.l ?? []).isEmpty {
            VStack(spacing: 6) {
                ForEach(awards, id: \.self) { Text($0).font(.subheadline.weight(.semibold)) }
                if let l = film.l, !l.isEmpty {
                    Text(l.prefix(4).map(film.language).joined(separator: " · ")).font(.subheadline)
                }
                HStack(spacing: 8) {
                    if let r = film.r { fact(GuessText.stars(r), "Press") }
                    if let a = film.a { fact(GuessText.stars(a), "Audience") }
                    if let s = sloth { fact(GuessText.stars(s.average), "🦥 Sloth Cinema") }
                }
                HStack(spacing: 8) {
                    if let b = film.b { fact(GuessText.money(b), "Worldwide box office") }
                    if let n = film.n { fact(n.formatted(.number.notation(.compactName)), "Admissions in France") }
                }
                if film.fromListings {
                    Text("In Paris cinemas in \(String(film.y)), seen in Sloth Cinema")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func fact(_ value: String, _ label: LocalizedStringKey) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.headline.monospacedDigit())
            Text(label).font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: Past days

struct GuessArchiveView: View {
    @Environment(\.dismiss) private var dismiss
    let current: String
    let open: (String) -> Void

    var body: some View {
        let guess = Guess.shared
        NavigationStack {
            List(guess.days, id: \.self) { d in
                let g = guess.game(d)
                Button { open(d) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(D.fmtCap(d, "EEEE d MMMM")).font(.subheadline.weight(.semibold))
                            if d == D.today { Text("Today").font(.caption).foregroundStyle(.secondary) }
                        }
                        Spacer()
                        status(g)
                        if d == current { Image(systemName: "checkmark").foregroundStyle(Color.themeInk) }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .navigationTitle("Past days")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder private func status(_ g: GuessGame) -> some View {
        if g.won == true {
            Text(g.tries == 1 ? String(localized: "🎯 1 try") : String(localized: "✅ \(g.tries) tries")).font(.caption.weight(.semibold))
        } else if g.won == false {
            Text("🏳️ Not found").font(.caption).foregroundStyle(.secondary)
        } else if g.tries > 0 {
            Text(String(localized: "In progress · \(g.tries)")).font(.caption).foregroundStyle(.orange)
        } else {
            Text("To play").font(.caption).foregroundStyle(Color.themeInk)
        }
    }
}

// MARK: Stats and badges

struct GuessStatsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var thisMonth = true
    @AppStorage(Guess.reminderKey) private var reminder = true
    @AppStorage(Guess.reminderTimeKey) private var reminderMinutes = 10 * 60

    var body: some View {
        let guess = Guess.shared
        let s = guess.summary(month: thisMonth ? String(D.today.prefix(7)) : nil)
        NavigationStack {
            List {
                Section {
                    Picker("Period", selection: $thisMonth) {
                        Text(D.fmtCap(D.today, "MMMM")).tag(true)
                        Text("All time").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                Section {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 14) {
                        tile("\(s.played)", thisMonth ? "played this month" : "played")
                        tile("\(s.won)", "found")
                        tile(s.averageTries.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "–", "tries on average")
                        tile(s.best.map { "\($0)" } ?? "–", "best score")
                        tile("\(guess.streak)", "days in a row")
                        tile(s.averageTop.map { String(localized: "\($0) %") } ?? "–", "average rank (top)")
                        tile("\(s.earlyFinds)", "among the first 10")
                        tile("\(s.firstFinds)", "first to find it")
                        tile(s.bestOrder.map { "#\($0)" } ?? "–", "best finding order")
                    }
                    .padding(.vertical, 6)
                } footer: {
                    Text("Your rank compares your tries with every Sloth Cinema player who found the same film; the finding order counts who found it first on the day. It needs \"Share my ratings, anonymously\" on in Settings.")
                }
                Section {
                    NavigationLink { LeaderboardView() } label: {
                        let lb = Leaderboard.shared
                        let total = guess.games.filter { $0.value.finished && (!thisMonth || $0.key.hasPrefix(String(D.today.prefix(7)))) }
                            .reduce(0) { $0 + GuessPoints.of($1.value, day: $1.key) }
                        HStack {
                            Label("Leaderboard", systemImage: "trophy")
                            Spacer()
                            Text("\(total) pts").monospacedDigit().foregroundStyle(.secondary)
                            if lb.iLeadMonth { Text("👑") }
                            if lb.iLeadYear { Text("🏆") }
                        }
                    }
                }
                if !s.distribution.isEmpty {
                    Section("Tries needed") { distribution(s) }
                }
                Section {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 16) {
                        ForEach(guess.badges) { b in
                            VStack(spacing: 4) {
                                Text(b.emoji).font(.system(size: 34)).grayscale(b.earned ? 0 : 1).opacity(b.earned ? 1 : 0.35)
                                Text(b.title).font(.caption.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2)
                                Text(b.detail).font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center).lineLimit(3)
                            }
                            .frame(maxWidth: .infinity, alignment: .top)
                            .accessibilityElement(children: .combine)
                            .accessibilityValue(b.earned ? String(localized: "Earned") : String(localized: "Not earned yet"))
                        }
                    }
                    .padding(.vertical, 6)
                } header: {
                    Text(String(localized: "Badges · \(guess.badges.filter(\.earned).count) of \(guess.badges.count)"))
                }
                Section {
                    Toggle("Daily reminder", isOn: $reminder)
                    if reminder {
                        DatePicker("Time", selection: timeBinding, displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    Text("A notification each day with the new film, unless you've already played it.")
                }
                .onChange(of: reminder) { _, on in
                    if on { Notifier.shared.requestPermission() }
                    guess.scheduleReminders()
                }
                .onChange(of: reminderMinutes) { _, _ in guess.scheduleReminders() }
            }
            .navigationTitle("Film of the day")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    private var timeBinding: Binding<Date> {
        Binding {
            D.cal.date(byAdding: .minute, value: reminderMinutes, to: D.cal.startOfDay(for: Date())) ?? Date()
        } set: { d in
            let c = D.cal.dateComponents([.hour, .minute], from: d)
            reminderMinutes = (c.hour ?? 10) * 60 + (c.minute ?? 0)
        }
    }

    private func tile(_ value: String, _ label: LocalizedStringKey) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 26, weight: .bold, design: .rounded)).monospacedDigit()
                .foregroundStyle(Color.themeInk)
            Text(label).font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func distribution(_ s: Guess.Summary) -> some View {
        let top = max(1, s.distribution.values.max() ?? 1)
        return VStack(spacing: 6) {
            ForEach(1...7, id: \.self) { n in
                let c = s.distribution[n] ?? 0
                HStack(spacing: 8) {
                    Text(n == 7 ? "7+" : "\(n)").font(.caption.weight(.semibold)).monospacedDigit().frame(width: 22, alignment: .trailing)
                    GeometryReader { geo in
                        Capsule().fill(c > 0 ? Color.theme : Color(.tertiarySystemFill))
                            .frame(width: max(8, geo.size.width * CGFloat(c) / CGFloat(top)))
                    }
                    .frame(height: 14)
                    Text("\(c)").font(.caption).monospacedDigit().foregroundStyle(.secondary).frame(width: 24, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Newly earned badges, all at once, shown over the game.
struct GuessBadgePopup: View {
    var body: some View {
        let fresh = Guess.shared.newBadges
        if !fresh.isEmpty {
            ZStack {
                Color.black.opacity(0.5).ignoresSafeArea()
                    .onTapGesture { close() }
                VStack(spacing: 12) {
                    Text(fresh.count == 1 ? String(localized: "New badge!") : String(localized: "\(fresh.count) new badges!"))
                        .font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(.secondary)
                    ForEach(fresh) { b in
                        HStack(spacing: 12) {
                            Text(b.emoji).font(.system(size: fresh.count == 1 ? 64 : 40))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(b.title).font(fresh.count == 1 ? .title2.weight(.bold) : .headline)
                                Text(b.detail).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    Button("Nice!") { close() }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 6)
                }
                .padding(24)
                .frame(maxWidth: 330)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
                .transition(.scale.combined(with: .opacity))
            }
        }
    }

    private func close() {
        withAnimation(.snappy) { Guess.shared.newBadges.removeAll() }
    }
}
