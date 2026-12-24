import SwiftUI

// MARK: - Fun facts on a film's page, below its cast and producers
// data/facts.json (scripts/facts.py): stories from the making of the best-known films, and for the others their
// prizes and nominations, the book or film they come from, where they were filmed… from Wikidata.

struct FilmFactLine: Decodable, Hashable {
    let emoji: String
    let en: String
    let fr: String

    /// ["🏆", English, French]
    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        emoji = try c.decode(String.self)
        en = try c.decode(String.self)
        fr = try c.decode(String.self)
    }

    var text: String { D.isFrench ? fr : en }
}

struct FactBook: Decodable {
    var built = ""
    /// Film id → its facts, the best first.
    var films: [String: [FilmFactLine]] = [:]
}

extension Store {
    private static let factsRemote = URL(string: "https://raw.githubusercontent.com/\(Feed.repo)/main/data/facts.json")!
    private static var factsURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("facts.json")
    }

    /// The newer of the downloaded facts and the ones shipped with the app, then a fresh copy once a day.
    func loadFacts() async {
        func read(_ data: Data) async -> FactBook? {
            await Task.detached(priority: .utility) { try? JSONDecoder().decode(FactBook.self, from: data) }.value
        }
        if facts.films.isEmpty {
            for url in [Bundle.main.url(forResource: "facts", withExtension: "json"), Self.factsURL].compactMap({ $0 }) {
                if let data = try? Data(contentsOf: url), let book = await read(data), book.built > facts.built { facts = book }
            }
        }
        let last = UserDefaults.standard.double(forKey: "factsCheckedAt")
        guard Date().timeIntervalSince1970 - last > 86_400,
              let data = await Feed.big(Self.factsRemote, have: !facts.films.isEmpty, checked: last), let book = await read(data), !book.films.isEmpty else { return }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "factsCheckedAt")
        guard book.built > facts.built else { return }
        try? data.write(to: Self.factsURL, options: .atomic)
        facts = book
    }
}

/// "Did you know?", on a film's page, with one share button. Nothing at all for a film without a fact.
struct FilmFactsSection: View {
    @Environment(Store.self) private var store
    let filmId: String
    @State private var sharing = false

    var body: some View {
        if let facts = store.facts.films[filmId], !facts.isEmpty {
            Section {
                ForEach(facts, id: \.self) { fact in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(fact.emoji).accessibilityHidden(true)
                        Text(fact.text).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                HStack {
                    Text("Did you know?")
                    Spacer()
                    if let film = store.index[filmId] {
                        Button { sharing = true } label: {
                            Image(systemName: "square.and.arrow.up")
                                .frame(minWidth: 44, minHeight: 32).contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(Text("Share"))
                        .sheet(isPresented: $sharing) { FactShareSheet(film: film, facts: facts) }
                    }
                }
            }
        }
    }
}

// MARK: - Sharing the facts

/// One fact or all of them, as a picture with the film's poster or as text only.
struct FactShareSheet: View {
    @Environment(\.dismiss) private var dismiss
    let film: Film
    let facts: [FilmFactLine]
    @State private var all = false
    @State private var chosen = 0
    @State private var poster: UIImage?
    @State private var loaded = false
    @State private var picture: UIImage?

    private var shared: [FilmFactLine] {
        all || !facts.indices.contains(chosen) ? facts : [facts[chosen]]
    }

    private var text: String {
        let lines = shared.map { "\($0.emoji) \($0.text)" }.joined(separator: "\n\n")
        return "\(String(localized: "Did you know?")) 🎬 \(film.title)\n\n\(lines)\n\nSloth Cinema: \(Feed.web.absoluteString)"
    }

    var body: some View {
        NavigationStack {
            List {
                if facts.count > 1 { choice }
                Section {
                    ZStack {
                        if let picture {
                            Image(uiImage: picture).resizable().scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .accessibilityLabel(Text(verbatim: "\(film.title). \(shared.map(\.text).joined(separator: " "))"))
                        } else {
                            ProgressView()
                        }
                    }
                    .frame(maxWidth: .infinity).frame(height: 320)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                Section {
                    if let picture {
                        let image = Image(uiImage: picture)
                        ShareLink(item: image, subject: Text(film.title), message: Text(text),
                                  preview: SharePreview(Text(film.title), image: image)) {
                            Label("Share the picture", systemImage: "square.and.arrow.up").font(.headline)
                        }
                    }
                    ShareLink(item: text, subject: Text(film.title)) { Label("Send the text only", systemImage: "text.bubble") }
                }
            }
            .listSectionSpacing(.compact)
            .navigationTitle("Share")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .task { await load() }
            .onChange(of: all) { render() }
            .onChange(of: chosen) { render() }
        }
    }

    /// Only this fact (which one, when there are several), or all of them.
    private var choice: some View {
        Section {
            Picker("Share", selection: $all) {
                Text("Only this fact").tag(false)
                Text("All the facts").tag(true)
            }
            .pickerStyle(.segmented)
            if !all {
                ForEach(facts.indices, id: \.self) { i in
                    Button { chosen = i } label: {
                        HStack(spacing: 10) {
                            Text(facts[i].emoji)
                            Text(facts[i].text.replacingOccurrences(of: "\n", with: " ")).lineLimit(1).foregroundStyle(Color.primary)
                            Spacer(minLength: 0)
                            if i == chosen { Image(systemName: "checkmark").fontWeight(.semibold) }
                        }
                    }
                    .accessibilityAddTraits(i == chosen ? .isSelected : [])
                }
            }
        }
    }

    @MainActor
    private func load() async {
        var url = film.poster
        if url == nil { url = await Artwork.shared.lookup(film)?.poster }
        if let url { poster = await PosterCache.shared.image(url) }
        loaded = true
        render()
    }

    @MainActor
    private func render() {
        guard loaded else { return }
        let card = FactShareCard(title: film.title, facts: shared, poster: poster,
                                 accent: Theme.shared.color, deep: Theme.shared.deep)
            .environment(\.colorScheme, .dark)
        let r = ImageRenderer(content: card)
        r.proposedSize = ProposedViewSize(width: 360, height: nil)
        r.scale = 3
        picture = r.uiImage
    }
}

/// Story-sized, and taller when the facts need it (long lists of prizes).
struct FactShareCard: View {
    let title: String
    let facts: [FilmFactLine]
    let poster: UIImage?
    let accent: Color
    let deep: Color

    /// About how many lines the facts take.
    private var lines: Int {
        facts.reduce(0) { n, f in
            n + f.text.split(separator: "\n", omittingEmptySubsequences: false).reduce(1) { $0 + max(1, ($1.count + 33) / 34) }
        }
    }
    private var fontSize: CGFloat { lines < 8 ? 20 : lines < 12 ? 17 : 14 }
    private var posterHeight: CGFloat { lines < 8 ? 250 : lines < 12 ? 210 : 170 }

    var body: some View {
        VStack(spacing: 14) {
            Text("Did you know?")
                .font(.system(size: 24, weight: .heavy, design: .rounded))
            Spacer(minLength: 0)
            if let poster {
                Image(uiImage: poster).resizable().scaledToFit()
                    .frame(height: posterHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(color: .black.opacity(0.5), radius: 10, y: 4)
            }
            Text(title)
                .font(.system(size: 19, weight: .bold, design: .serif))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(facts, id: \.self) { box($0) }
            Spacer(minLength: 0)
            Text(verbatim: "🦥 Sloth Cinema").font(.system(size: 12, weight: .semibold)).opacity(0.8)
        }
        .foregroundStyle(.white)
        .padding(.vertical, 28).padding(.horizontal, 24)
        .frame(width: 360)
        .frame(minHeight: 640)
        .background {
            ZStack {
                LinearGradient(colors: [accent, deep, .black], startPoint: .top, endPoint: .bottom)
                if let poster {
                    Color.clear.overlay { Image(uiImage: poster).resizable().scaledToFill().blur(radius: 26) }
                    Color.black.opacity(0.5)
                }
            }
        }
        .clipped()
    }

    /// One fact on its own: centred under its emoji. A list of prizes, or several facts: emoji on the left.
    @ViewBuilder
    private func box(_ fact: FilmFactLine) -> some View {
        let centred = facts.count == 1 && !fact.text.contains("\n")
        let layout = centred ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        layout {
            Text(fact.emoji).font(.system(size: centred ? 30 : fontSize + 4))
            Text(fact.text)
                .font(.system(size: fontSize, weight: .semibold, design: .serif))
                .multilineTextAlignment(centred ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: centred ? .center : .leading)
        }
        .padding(14)
        .background(.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 18))
    }
}
