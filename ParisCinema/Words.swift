import SwiftUI

// MARK: - Words that describe a film: picked after you rate it, counted in your month and year recaps

/// The built-in words, saved by key so they read right in English and French. Any other saved word is one you made up.
enum FilmWord {
    static let builtIn: [(key: String, emoji: String)] = [
        ("funny", "😂"), ("moving", "🥹"), ("gripping", "😰"), ("beautiful", "🌅"), ("clever", "🧠"), ("feelgood", "☀️"),
        ("surprising", "😮"), ("romantic", "💘"), ("scary", "👻"), ("dark", "🖤"), ("epic", "⚔️"), ("weird", "🌀"),
        ("tearjerker", "😭"), ("inspiring", "✨"), ("masterpiece", "🏆"), ("slow", "🐢"), ("boring", "😴"), ("overrated", "🙄"),
    ]
    static let keys = Set(builtIn.map(\.key))

    static func isBuiltIn(_ w: String) -> Bool { keys.contains(w) }

    /// "Funny", or your own word as you wrote it.
    static func text(_ w: String) -> String {
        switch w {
        case "funny": return String(localized: "Funny")
        case "moving": return String(localized: "Moving")
        case "gripping": return String(localized: "Gripping")
        case "beautiful": return String(localized: "Beautiful")
        case "clever": return String(localized: "Clever")
        case "feelgood": return String(localized: "Feel-good")
        case "surprising": return String(localized: "Surprising")
        case "romantic": return String(localized: "Romantic")
        case "scary": return String(localized: "Scary")
        case "dark": return String(localized: "Dark")
        case "epic": return String(localized: "Epic")
        case "weird": return String(localized: "Weird")
        case "tearjerker": return String(localized: "Tearjerker")
        case "inspiring": return String(localized: "Inspiring")
        case "masterpiece": return String(localized: "Masterpiece")
        case "slow": return String(localized: "Slow")
        case "boring": return String(localized: "Boring")
        case "overrated": return String(localized: "Overrated")
        default: return w
        }
    }

    /// Your own words get a pen.
    static func emoji(_ w: String) -> String { builtIn.first { $0.key == w }?.emoji ?? "✍️" }

    /// "😂 Funny".
    static func label(_ w: String) -> String { emoji(w) + "\u{00A0}" + text(w) }

    /// The built-in word a typed one stands for ("funny", "Drôle"), so it isn't saved twice.
    static func match(_ typed: String) -> String? {
        let t = typed.trimmingCharacters(in: .whitespaces)
        return builtIn.first { $0.key.caseInsensitiveCompare(t) == .orderedSame || text($0.key).caseInsensitiveCompare(t) == .orderedSame }?.key
    }

    /// Words that say you didn't enjoy it, and ones that say you loved it, for the "it's complicated" fact.
    static let negative: Set<String> = ["boring", "slow", "overrated"]
    static let positive: Set<String> = ["masterpiece", "inspiring", "beautiful"]
}

extension Store {
    /// The words of a film you've seen.
    func setWords(_ id: String, _ words: [String]) {
        guard seen[id] != nil else { return }
        seen[id]?.k = words.isEmpty ? nil : words
        saveUser()
    }

    /// Adds a word of your own (kept for every film) and gives back what to save: the built-in word if it is one.
    @discardableResult
    func addCustomWord(_ typed: String) -> String? {
        let t = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        if let k = FilmWord.match(t) { return k }
        if let same = customWords.first(where: { $0.caseInsensitiveCompare(t) == .orderedSame }) { return same }
        let word = String(t.prefix(24))
        customWords.append(word)
        return word
    }

    /// How many films have each word, leaving out one film (the one being described, so its chips don't jump around).
    func wordCounts(besides id: String? = nil) -> [String: Int] {
        var out: [String: Int] = [:]
        for (k, e) in seen where k != id { for w in e.k ?? [] { out[w, default: 0] += 1 } }
        return out
    }

    /// Every word to offer: the ones you use most first, then the rest in their usual order.
    func wordsToOffer(besides id: String? = nil) -> [String] {
        let counts = wordCounts(besides: id)
        let all = FilmWord.builtIn.map(\.key) + customWords.filter { !FilmWord.isBuiltIn($0) }
        return all.enumerated().sorted { a, b in
            let ca = counts[a.element] ?? 0, cb = counts[b.element] ?? 0
            return ca != cb ? ca > cb : a.offset < b.offset
        }.map(\.element)
    }

    /// Fun facts from the words of a period's films.
    func wordFacts(_ s: StatsSummary) -> [String] {
        var out: [String] = []
        if let top = s.words.first, top.count >= 2 {
            out.append(String(localized: "Your word for \(s.period.name): \(FilmWord.label(top.name)), \(top.count) films 🏷️"))
        }
        // The word whose films you rated best, and the one you rated worst (2 rated films at least)
        var byWord: [String: [Double]] = [:]
        for f in s.films where f.entry.value > 0 { for w in f.entry.k ?? [] { byWord[w, default: []].append(f.entry.value) } }
        struct Avg { let word: String; let avg: Double }
        var averages: [Avg] = []
        for (w, values) in byWord where values.count >= 2 {
            averages.append(Avg(word: w, avg: values.reduce(0, +) / Double(values.count)))
        }
        averages.sort { a, b in a.avg != b.avg ? a.avg > b.avg : a.word < b.word }
        if let best = averages.first, best.avg >= 3.5, averages.count >= 2 || best.avg >= 4 {
            out.append(String(localized: "Films you called \(FilmWord.label(best.word)) got \(StoryText.one(best.avg))★ on average. Clearly your thing ⭐"))
        }
        if let worst = averages.last, averages.count >= 2, worst.avg <= 2.5 {
            out.append(String(localized: "Films you called \(FilmWord.label(worst.word)) only got \(StoryText.one(worst.avg))★ from you 🙃"))
        }
        // A word that doesn't go with the stars
        if let odd = s.films.first(where: { f in
            let k = Set(f.entry.k ?? [])
            return (f.entry.value >= 4 && !k.isDisjoint(with: FilmWord.negative)) || (f.entry.value > 0 && f.entry.value <= 2 && !k.isDisjoint(with: FilmWord.positive))
        }), let w = odd.entry.k?.first(where: { FilmWord.negative.contains($0) || FilmWord.positive.contains($0) }) {
            let stars = String(format: "%g", odd.entry.value)
            out.append(String(localized: "\(StoryText.quoted(odd.title)): \(FilmWord.label(w)), and still \(stars)★. It's complicated 🤷"))
        }
        if let chatty = s.films.max(by: { ($0.entry.k?.count ?? 0) < ($1.entry.k?.count ?? 0) }), let n = chatty.entry.k?.count, n >= 4 {
            out.append(String(localized: "\(n) words for \(StoryText.quoted(chatty.title)). You had a lot to say 💬"))
        }
        let mine = s.words.filter { !FilmWord.isBuiltIn($0.name) }
        if mine.count >= 2 {
            out.append(String(localized: "\(mine.count) words of your own invention to describe your films ✍️"))
        } else if let one = mine.first {
            out.append(String(localized: "You even made up your own word for a film: \(StoryText.quoted(one.name)) ✍️"))
        }
        return out
    }
}

// MARK: - Picking the words

/// The words to tap under your rating, and one of your own to add.
struct WordPicker: View {
    @Environment(Store.self) private var store
    @Binding var selected: [String]
    /// The film being described, left out of the counts that order the words.
    var filmId: String? = nil
    @State private var adding = false
    @State private var newWord = ""
    @State private var showAll = false

    /// The 12 you use most, plus anything ticked, until you ask for more.
    private var shown: [String] {
        let all = store.wordsToOffer(besides: filmId)
        let extra = selected.filter { !all.contains($0) }
        if showAll { return all + extra }
        let top = Array(all.prefix(12))
        return top + all.dropFirst(12).filter { selected.contains($0) } + extra
    }

    var body: some View {
        let all = store.wordsToOffer(besides: filmId)
        VStack(alignment: .leading, spacing: 8) {
            Text("In a few words").font(.subheadline).foregroundStyle(.secondary)
            WrapLayout(spacing: 7) {
                ForEach(shown, id: \.self) { w in
                    let on = selected.contains(w)
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            if on { selected.removeAll { $0 == w } } else { selected.append(w) }
                        }
                    } label: {
                        Text(FilmWord.label(w))
                            .fixedSize()
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 11).padding(.vertical, 6)
                            .background(on ? Color.theme : Color.secondary.opacity(0.15), in: Capsule())
                            .foregroundStyle(on ? Color.white : Color.primary)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(FilmWord.text(w))
                    .accessibilityAddTraits(on ? .isSelected : [])
                    .contextMenu {
                        if !FilmWord.isBuiltIn(w) && store.customWords.contains(w) {
                            Button("Stop offering this word", systemImage: "minus.circle", role: .destructive) {
                                store.customWords.removeAll { $0 == w }
                            }
                        }
                    }
                }
                if !showAll && all.count > 12 {
                    Button { withAnimation { showAll = true } } label: {
                        HStack(spacing: 4) { Image(systemName: "ellipsis"); Text("More") }
                            .fixedSize()
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 11).padding(.vertical, 6)
                            .background(Color.secondary.opacity(0.08), in: Capsule())
                    }
                    .buttonStyle(.borderless)
                }
                Button { newWord = ""; adding = true } label: {
                    HStack(spacing: 4) { Image(systemName: "plus"); Text("Add a word") }
                        .fixedSize()
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 11).padding(.vertical, 6)
                        .overlay(Capsule().strokeBorder(Color.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [4])))
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 2)
        .alert("Add a word", isPresented: $adding) {
            TextField("Word", text: $newWord)
            Button("Add") {
                guard let w = store.addCustomWord(newWord) else { return }
                if !selected.contains(w) { selected.append(w) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It will be offered for your other films too.")
        }
    }
}

// MARK: - In the recap

/// Chips that wrap onto lines, each line centred: the story's word cloud.
struct CenteredWrapLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    private func lines(_ width: CGFloat, _ subviews: Subviews) -> [[(Int, CGSize)]] {
        var out: [[(Int, CGSize)]] = [[]]
        var x: CGFloat = 0
        for (i, s) in subviews.enumerated() {
            let size = s.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width { out.append([]); x = 0 }
            out[out.count - 1].append((i, size))
            x += size.width + spacing
        }
        return out
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let ls = lines(width, subviews)
        let h = ls.map { $0.map(\.1.height).max() ?? 0 }.reduce(0, +) + lineSpacing * CGFloat(max(0, ls.count - 1))
        let w = ls.map { l in l.map(\.1.width).reduce(0, +) + spacing * CGFloat(max(0, l.count - 1)) }.max() ?? 0
        return CGSize(width: min(w, width), height: h)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for l in lines(bounds.width, subviews) {
            let lw = l.map(\.1.width).reduce(0, +) + spacing * CGFloat(max(0, l.count - 1))
            let lh = l.map(\.1.height).max() ?? 0
            var x = bounds.minX + (bounds.width - lw) / 2
            for (i, size) in l {
                subviews[i].place(at: CGPoint(x: x, y: y + (lh - size.height) / 2), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += lh + lineSpacing
        }
    }
}

/// The story page: your period in words, bigger for the ones you used most, and a fun fact about them.
struct StoryWordsPage: View {
    let stats: StatsSummary
    var onStage = false

    var body: some View {
        let top = Array(stats.words.prefix(onStage ? 8 : 10))
        let most = max(1, top.first?.count ?? 1)
        let fact = Store.wordHeadline(stats)
        VStack(spacing: onStage ? 14 : 20) {
            Spacer(minLength: 0)
            Text("In a few words").font(.system(size: 18, weight: .semibold)).textCase(.uppercase).tracking(3).opacity(0.85)
            CenteredWrapLayout(spacing: 8, lineSpacing: 9) {
                ForEach(Array(top.enumerated()), id: \.offset) { i, w in
                    let share = CGFloat(w.count) / CGFloat(most)
                    let size = (onStage ? 13 : 15) + (onStage ? 13 : 17) * share
                    HStack(spacing: 5) {
                        Text(FilmWord.label(w.name)).lineLimit(1)
                        Text("\(w.count)").font(.system(size: size * 0.6, weight: .black, design: .rounded)).opacity(0.75)
                    }
                    .font(.system(size: size, weight: i == 0 ? .heavy : .bold, design: .rounded))
                    .padding(.horizontal, size * 0.55).padding(.vertical, size * 0.3)
                    .background(i == 0 ? Color(hex: 0xFFD27A) : .white.opacity(0.16 + 0.14 * share), in: Capsule())
                    .foregroundStyle(i == 0 ? Color(hex: 0x2A1600) : .white)
                    .minimumScaleFactor(0.6)
                }
            }
            if let fact {
                Text(StoryText.keepLastWord(fact))
                    .font(.system(size: onStage ? 17 : 19, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center).opacity(0.92)
                    .minimumScaleFactor(0.7)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

extension Store {
    /// The line under the word cloud: the most telling of the word facts, never the one the cloud already shows.
    static func wordHeadline(_ s: StatsSummary) -> String? {
        let cloudSaysIt = (s.words.first?.count ?? 0) >= 2
        return s.wordFacts.dropFirst(cloudSaysIt ? 1 : 0).first
    }
}
