import SwiftUI

// MARK: - The tour of every feature
//
// ParisCinema/features.json lists every feature by chapter, in English and French. The tour shows one chapter a
// page at first launch (and again from Settings); Settings › Every feature lists them all, with a New badge on
// those added in the last 30 days and "Try it" where one can jump in. Every What's new note must belong to a
// feature here (scripts/release.sh checks it), so the tour keeps up with each update.

struct TourWords: Codable, Hashable { let title: String; let text: String }

struct TourFeature: Codable, Identifiable, Hashable {
    let id: String
    let emoji: String
    let en: TourWords
    let fr: TourWords
    /// What "Try it" opens: guess, friends, tournaments, awards, icons.
    let action: String?
    /// The What's new notes this feature covers.
    let notes: [String]?
    /// yyyy-MM-dd: a New badge for 30 days.
    let added: String?

    var words: TourWords { D.isFrench ? fr : en }

    var isNew: Bool {
        guard let added else { return false }
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        guard let d = f.date(from: added) else { return false }
        return Date().timeIntervalSince(d) < 30 * 86_400
    }
}

struct TourChapter: Codable, Identifiable, Hashable {
    let id: String
    let emoji: String
    let en: TourWords
    let fr: TourWords
    let features: [TourFeature]

    var words: TourWords { D.isFrench ? fr : en }
}

enum FeatureTour {
    static let chapters: [TourChapter] = {
        guard let u = Bundle.main.url(forResource: "features", withExtension: "json"), let data = try? Data(contentsOf: u),
              let f = try? JSONDecoder().decode(File.self, from: data) else { return [] }
        return f.chapters
    }()

    private struct File: Codable { let chapters: [TourChapter] }

    /// The actions "Try it" knows (icons is handled by whoever shows the icon settings).
    static let storeActions: Set<String> = ["guess", "friends", "tournaments", "awards"]
}

extension Store {
    /// Opens the screen behind a feature's or a note's "Try it", once the sheet it came from has closed.
    func openFeature(_ action: String) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            switch action {
            case "guess": openGuess = EditTarget(id: D.today)
            case "friends": showFriends = true
            case "tournaments": openTournaments = EditTarget(id: "")
            case "awards": openAwards = EditTarget(id: Awards.shared.featured?.key ?? "")
            default: break
            }
        }
    }
}

/// Shown on first launch, one chapter a page. Skip it at any time; it can be shown again from Settings.
struct TutorialView: View {
    let onDone: () -> Void
    @State private var page = 0

    private var chapters: [TourChapter] { FeatureTour.chapters }
    private var lastPage: Int { chapters.count }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.shared.color, Theme.shared.deep], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Skip") { onDone() }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20).padding(.vertical, 10)
                }
                TabView(selection: $page) {
                    welcome.tag(0)
                    ForEach(chapters.indices, id: \.self) { i in
                        chapter(chapters[i]).tag(i + 1)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // The page dots, below the pages so a long chapter never runs under them
                HStack(spacing: 8) {
                    ForEach(0...lastPage, id: \.self) { i in
                        Circle().fill(.white.opacity(i == page ? 1 : 0.4)).frame(width: 7, height: 7)
                    }
                }
                .padding(.top, 8)
                .accessibilityElement()
                .accessibilityLabel(String(localized: "Page \(page + 1) of \(lastPage + 1)"))

                Button {
                    if page >= lastPage { onDone() } else { withAnimation { page += 1 } }
                } label: {
                    Text(page >= lastPage ? "Start" : "Next")
                        .font(.headline)
                        .foregroundStyle(Theme.shared.color)
                        .frame(minWidth: 180)
                        .padding(.vertical, 14)
                        .background(.white, in: Capsule())
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
            }

        }
    }

    private var welcome: some View {
        VStack(spacing: 22) {
            Spacer()
            Text(verbatim: "🦥").font(.system(size: 110))
            Text("Welcome to Sloth Cinema").font(.title.bold()).multilineTextAlignment(.center)
            Text("Every film in Paris cinemas, your plans, your ratings, games with friends and films at home. Here is everything it does, in \(chapters.count) pages.")
                .font(.body).multilineTextAlignment(.center).opacity(0.92)
                .padding(.horizontal, 32)
            HStack(spacing: 10) {
                ForEach(chapters) { c in Text(verbatim: c.emoji).font(.title) }
            }
            Spacer()
            Spacer()
        }
        .foregroundStyle(.white)
    }

    private func chapter(_ c: TourChapter) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(spacing: 6) {
                    Text(verbatim: c.emoji).font(.system(size: 54))
                    Text(verbatim: c.words.title).font(.title.bold())
                    Text(verbatim: c.words.text).font(.subheadline).opacity(0.85)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 4)
                ForEach(c.features) { f in
                    HStack(alignment: .top, spacing: 14) {
                        Text(verbatim: f.emoji).font(.title2).frame(width: 34)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(verbatim: f.words.title).font(.headline)
                                if f.isNew { NewBadge(onColour: true) }
                            }
                            Text(verbatim: f.words.text).font(.subheadline).opacity(0.9)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 26)
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        // Fade the end of a long chapter, a hint that it scrolls
        .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.03),
                                     .init(color: .black, location: 0.93), .init(color: .clear, location: 1)],
                             startPoint: .top, endPoint: .bottom))
    }
}

private struct NewBadge: View {
    var onColour = false
    var body: some View {
        Text("New").font(.caption2.weight(.heavy)).textCase(.uppercase)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(onColour ? Color(hex: 0xFFD23F) : Color.theme, in: Capsule())
            .foregroundStyle(onColour ? Color.black : Color.white)
    }
}

/// Settings › Every feature: the whole tour as a list, with "Try it" where one can jump in.
struct FeatureListView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    /// Closes the Settings sheet before opening another screen.
    var close: () -> Void = {}

    var body: some View {
        List {
            ForEach(FeatureTour.chapters) { c in
                Section {
                    ForEach(c.features) { f in row(f) }
                } header: {
                    Text(verbatim: c.emoji + " " + c.words.title)
                }
            }
        }
        .navigationTitle("Every feature")
    }

    private func row(_ f: TourFeature) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(verbatim: f.emoji).font(.title3).frame(width: 30)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(verbatim: f.words.title).font(.headline)
                    if f.isNew { NewBadge() }
                }
                Text(verbatim: f.words.text).font(.subheadline).foregroundStyle(.secondary)
                if let a = f.action {
                    if a == "icons" {
                        NavigationLink { AppIconSettingsView() } label: { tryIt }
                    } else if FeatureTour.storeActions.contains(a) {
                        Button { close(); store.openFeature(a) } label: { tryIt }
                            .buttonStyle(.borderless)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var tryIt: some View {
        Text("Try it").font(.subheadline.weight(.semibold)).foregroundStyle(Color.themeReadable)
    }
}
