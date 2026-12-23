import SwiftUI
import UIKit

// MARK: - Sharing a Film of the day result: a picture with the poster, the emoji rows and a link.

/// How much the shared picture gives away to friends who haven't played yet.
enum GuessShareSpoiler: String, CaseIterable, Identifiable {
    case poster, clue, hidden
    var id: String { rawValue }
    var label: String {
        switch self {
        case .poster: return String(localized: "Poster")
        case .clue: return String(localized: "A clue")
        case .hidden: return String(localized: "Nothing")
        }
    }
}

extension Guess {
    /// The public TestFlight invitation: friends install the app from it.
    static let testflight = URL(string: "https://testflight.apple.com/join/W7fcYN5N")!
    /// The web page a shared result opens (docs/guess.html).
    static let shareWeb = "https://benjaminrenard19.github.io/paris-cinema/guess.html"

    /// The result's rows as digits (2 green, 1 yellow, 0 grey), one row per guess.
    private func rowCodes(_ day: String) -> [String] {
        let g = game(day)
        guard let a = answer(day) else { return [] }
        return g.guesses.compactMap { byId[$0] }.map { f in
            GuessClue(f, answer: a).emoji
                .replacingOccurrences(of: "🟩", with: "2")
                .replacingOccurrences(of: "🟨", with: "1")
                .replacingOccurrences(of: "⬜️", with: "0")
        }
    }

    /// The page that shows this result on the web, with a link to the app.
    func shareURL(_ day: String) -> URL {
        let g = game(day)
        var c = URLComponents(string: Self.shareWeb)!
        c.queryItems = [
            URLQueryItem(name: "d", value: day),
            URLQueryItem(name: "n", value: String(g.won == true ? g.tries : 0)),
            URLQueryItem(name: "h", value: String(g.help ?? 0)),
            URLQueryItem(name: "p", value: String(GuessPoints.of(g, day: day))),
            URLQueryItem(name: "r", value: rowCodes(day).joined(separator: "-")),
            URLQueryItem(name: "l", value: D.lang),
        ]
        return c.url ?? URL(string: Self.shareWeb)!
    }

    /// The same page without a result: it opens that day's film in the app.
    static func inviteURL(_ day: String) -> URL {
        var c = URLComponents(string: shareWeb)!
        c.queryItems = [URLQueryItem(name: "d", value: day), URLQueryItem(name: "l", value: D.lang)]
        return c.url ?? URL(string: shareWeb)!
    }

    /// Your streak, when this day is part of it and it's 2 days or more.
    func shareStreak(_ day: String) -> Int? {
        let s = streak
        guard s >= 2, game(day).won == true, day <= D.today, day > D.addDays(D.today, -s - 1) else { return nil }
        return s
    }

    /// A clue that doesn't give the film away: its year and first genre.
    func shareClue(_ answer: GuessFilm) -> String {
        ([String(answer.y)] + answer.g.prefix(1).map(GuessGenre.label)).joined(separator: " · ")
    }

    /// A different challenge line each day.
    func challenge(_ day: String) -> String {
        let g = game(day)
        let seed = Int(day.replacingOccurrences(of: "-", with: "")) ?? 0
        if g.won == true {
            let n = g.tries
            let lines = [
                String(localized: "Can you beat \(n) tries?"),
                String(localized: "Your turn. I needed \(n) tries."),
                String(localized: "\(n) tries. Think you can do better?"),
                String(localized: "Bet you can't find it in fewer than \(n)."),
                String(localized: "Found it in \(n). Your move."),
                String(localized: "\(n) tries. Faster than you, I bet."),
                String(localized: "I found it in \(n). Show me what you've got."),
            ]
            return lines[seed % lines.count]
        }
        let lines = [
            String(localized: "It beat me. Will it beat you?"),
            String(localized: "I gave up. Can you find it?"),
            String(localized: "This one got away. Your turn."),
            String(localized: "Stumped. Prove you're better."),
        ]
        return lines[seed % lines.count]
    }

    /// One line of coloured squares per guess.
    func shareRows(_ day: String) -> [String] {
        guard let a = answer(day) else { return [] }
        return game(day).guesses.compactMap { byId[$0] }.map { GuessClue($0, answer: a).emoji }
    }

    /// How close a row was, from how many of its 5 squares match (green or yellow).
    static func mood(_ row: String) -> String {
        let all = row.allSatisfy { $0 == "🟩" }
        switch row.filter({ $0 == "🟩" || $0 == "🟨" }).count {
        case _ where all: return String(localized: "🎯 Nailed it!")
        case 0: return String(localized: "🧊 Nothing close!")
        case 1: return String(localized: "☝️ Only one right…")
        case 2: return String(localized: "🤔 A few things, promising")
        case 3: return String(localized: "💪 More than half, don't give up!")
        default: return String(localized: "😱 Almost there")
        }
    }

    /// The text to share once a game is over: the header, every row, the challenge and the link.
    func shareText(_ day: String, clue: String? = nil) -> String? {
        let g = game(day)
        guard g.finished, answer(day) != nil else { return nil }
        let rows = shareRows(day)
        var head = g.won == true
            ? String(localized: "🦥 Sloth Cinema · Film of \(D.fmt(day, "d MMMM")): found in \(g.tries) tries")
            : String(localized: "🦥 Sloth Cinema · Film of \(D.fmt(day, "d MMMM")): not found this time")
        if let h = g.help, h > 0 { head += " " + String(repeating: "💡", count: h) }
        head += " · " + String(localized: "\(GuessPoints.of(g, day: day)) pts")
        var lines = [head]
        if let s = shareStreak(day) { lines.append(String(localized: "🔥 \(s) days in a row")) }
        lines.append(String(localized: "Year · Length · Genre · Director · Cast"))
        lines += rows.map { $0 + "  " + Self.mood($0) }
        if let clue { lines.append(String(localized: "Clue: \(clue)")) }
        lines.append("")
        lines.append(challenge(day))
        lines.append(shareURL(day).absoluteString)
        return lines.joined(separator: "\n")
    }
}

/// Choose the poster and how much to give away, then share the picture and the text.
struct GuessShareView: View {
    let day: String
    let answer: GuessFilm
    @Environment(\.dismiss) private var dismiss
    @AppStorage("guessShareSpoiler") private var spoilerRaw = GuessShareSpoiler.poster.rawValue
    @State private var posters: [(url: String, image: UIImage)] = []
    @State private var chosen = 0
    @State private var image: Image?

    private var spoiler: GuessShareSpoiler { GuessShareSpoiler(rawValue: spoilerRaw) ?? .poster }
    private var guess: Guess { Guess.shared }
    private var clue: String? { spoiler == .clue ? guess.shareClue(answer) : nil }
    private var text: String { guess.shareText(day, clue: clue) ?? "" }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Group {
                        if let image {
                            image.resizable().scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        } else {
                            ProgressView().frame(height: 300)
                        }
                    }
                    .frame(maxWidth: 280)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }

                shareSection

                if posters.count > 1 {
                    Section {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(posters.enumerated()), id: \.offset) { i, p in
                                    Button { chosen = i } label: {
                                        Image(uiImage: p.image).resizable().scaledToFill()
                                            .frame(width: 64, height: 93)
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .stroke(Color.theme, lineWidth: chosen == i ? 3 : 0))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(String(localized: "Poster \(i + 1)"))
                                    .accessibilityAddTraits(chosen == i ? .isSelected : [])
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } header: {
                        Text("Poster")
                    }
                }

                Section {
                    Picker("Show", selection: $spoilerRaw) {
                        ForEach(GuessShareSpoiler.allCases) { s in Text(s.label).tag(s.rawValue) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("For friends who haven't played")
                } footer: {
                    switch spoiler {
                    case .poster: Text("The poster shows which film it was.")
                    case .clue: Text("The poster is blurred, with a clue: \(guess.shareClue(answer)).")
                    case .hidden: Text("The poster is blurred and nothing gives the film away.")
                    }
                }

            }
            .navigationTitle("Share your result")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .task { await load() }
            .onChange(of: chosen) { render() }
            .onChange(of: spoilerRaw) { render() }
        }
    }

    private var shareSection: some View {
        Section {
            if let image {
                ShareLink(item: image, subject: Text("Film of the day"), message: Text(text),
                  preview: SharePreview(Text("Film of the day"), image: image)) {
                    Label("Share the picture", systemImage: "square.and.arrow.up").font(.headline)
                }
            }
            ShareLink(item: text) { Label("Send the text only", systemImage: "text.bubble") }
        } footer: {
            Text("The link shows your result. Friends with Sloth Cinema play the same film in the app; the others can install it.")
        }
    }

    /// The film's AlloCiné poster, plus other posters for the same film from iTunes.
    @MainActor
    private func load() async {
        var urls: [String] = []
        if let i = answer.i { urls.append(i) }
        let names = Set([answer.t, answer.e].map(\.folded))
        for term in Set([answer.e, answer.t]) {
            for h in await Artwork.shared.search(term) where !urls.contains(h.poster) {
                let y = Int(h.year) ?? 0
                if names.contains(h.title.folded) && (y == 0 || abs(y - answer.y) <= 1) { urls.append(h.poster) }
            }
        }
        var out: [(String, UIImage)] = []
        for u in urls.prefix(5) {
            if let img = await PosterCache.shared.image(u) { out.append((u, img)) }
        }
        posters = out.map { (url: $0.0, image: $0.1) }
        render()
    }

    @MainActor
    private func render() {
        let g = guess.game(day)
        let card = GuessShareCard(
            day: day, game: g, rows: guess.shareRows(day),
            poster: posters.indices.contains(chosen) ? posters[chosen].image : nil,
            title: answer.title, spoiler: spoiler, clue: guess.shareClue(answer),
            streak: guess.shareStreak(day), challenge: guess.challenge(day),
            accent: Theme.shared.color, deep: Theme.shared.deep)
            .frame(width: 360, height: 640)
            .environment(\.colorScheme, .dark)
        let r = ImageRenderer(content: card)
        r.scale = 3
        if let ui = r.uiImage { image = Image(uiImage: ui) }
    }
}

/// The shared picture, story-sized: the poster (or a blurred one), the rows and the day's challenge.
struct GuessShareCard: View {
    let day: String
    let game: GuessGame
    let rows: [String]
    let poster: UIImage?
    let title: String
    let spoiler: GuessShareSpoiler
    let clue: String
    let streak: Int?
    let challenge: String
    let accent: Color
    let deep: Color

    var body: some View {
        ZStack {
            LinearGradient(colors: [accent, deep, .black], startPoint: .top, endPoint: .bottom)
            if let poster {
                Image(uiImage: poster).resizable().scaledToFill()
                    .frame(width: 360, height: 640).clipped()
                    .blur(radius: spoiler == .poster ? 0 : 26)
                LinearGradient(colors: [.black.opacity(0.55), .black.opacity(0.25), .black.opacity(0.85)], startPoint: .top, endPoint: .bottom)
            }
            VStack(spacing: 14) {
                VStack(spacing: 2) {
                    Text("🦥 Film of the day")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                    Text(D.fmtCap(day, "EEEE d MMMM")).font(.system(size: 13, weight: .semibold)).opacity(0.85)
                }
                if poster != nil {
                    Spacer(minLength: 0)
                    if spoiler != .poster {
                        VStack(spacing: 6) {
                            Text("?").font(.system(size: 72, weight: .black, design: .rounded))
                            if spoiler == .clue {
                                Text(clue).font(.system(size: 14, weight: .bold))
                                    .padding(.horizontal, 10).padding(.vertical, 4)
                                    .background(.black.opacity(0.45), in: Capsule())
                            }
                        }
                        .shadow(radius: 6)
                    }
                    Spacer(minLength: 0)
                } else {
                    posterView
                }
                VStack(spacing: 4) {
                    Text(game.won == true
                         ? (game.tries == 1 ? String(localized: "Found on the first try!") : String(localized: "Found in \(game.tries) tries!"))
                         : String(localized: "Not found this time"))
                        .font(.system(size: 20, weight: .black, design: .rounded))
                    if let streak {
                        Text("🔥 \(streak) days in a row").font(.system(size: 13, weight: .bold))
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(rows.suffix(rows.count > 8 ? 10 : 8).enumerated()), id: \.offset) { _, r in
                        HStack(spacing: 8) {
                            Text(r)
                            Text(Guess.mood(r)).font(.system(size: rows.count > 6 ? 11 : 13, weight: .semibold)).opacity(0.9)
                        }
                    }
                }
                .font(.system(size: rows.count > 6 ? 12 : 15))
                Spacer(minLength: 0)
                Text(challenge)
                    .font(.system(size: 17, weight: .bold, design: .serif))
                    .italic()
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                Text("Sloth Cinema · iPhone").font(.system(size: 11, weight: .semibold)).opacity(0.7)
            }
            .foregroundStyle(.white)
            .padding(.vertical, 26).padding(.horizontal, 20)
        }
    }

    @ViewBuilder private var posterView: some View {
        let blurred = spoiler != .poster
        ZStack {
            if let poster {
                Image(uiImage: poster).resizable().scaledToFill()
                    .blur(radius: blurred ? 22 : 0)
            } else {
                LinearGradient(colors: [.white.opacity(0.25), .white.opacity(0.08)], startPoint: .top, endPoint: .bottom)
                if !blurred {
                    Text(title).font(.system(size: 18, weight: .heavy, design: .rounded)).multilineTextAlignment(.center).padding(10)
                }
            }
            if blurred {
                VStack(spacing: 6) {
                    Text("?").font(.system(size: 64, weight: .black, design: .rounded))
                    if spoiler == .clue {
                        Text(clue).font(.system(size: 14, weight: .bold))
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(.black.opacity(0.45), in: Capsule())
                    }
                }
                .shadow(radius: 6)
            }
        }
        .frame(width: 150, height: 218)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.4), radius: 10, y: 4)
    }
}
