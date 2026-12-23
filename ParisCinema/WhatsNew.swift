import SwiftUI

// MARK: - What's new: a note and a picture after each update
//
// ParisCinema/whats-new.json lists the notes, newest first: an id, a title and a few lines in English and
// French, and a picture from the asset catalog (a screenshot). After an update, the notes you haven't seen
// open once in a sheet. A fresh install marks them all as seen (the tutorial does that job).
// scripts/release.sh refuses to send a build whose newest note was already shipped.

struct WhatsNewItem: Codable, Identifiable, Hashable {
    struct Words: Codable, Hashable { let title: String; let text: String }
    let id: String
    let date: String
    let emoji: String?
    let en: Words
    let fr: Words
    let image: String?
    /// What "Try it" opens: "awards".
    let action: String?

    var words: Words { D.isFrench ? fr : en }
}

enum WhatsNew {
    static let seenKey = "whatsNewSeen"

    static let all: [WhatsNewItem] = {
        guard let u = Bundle.main.url(forResource: "whats-new", withExtension: "json"), let data = try? Data(contentsOf: u),
              let f = try? JSONDecoder().decode(File.self, from: data) else { return [] }
        return f.items
    }()

    private struct File: Codable { let items: [WhatsNewItem] }

    static var seen: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: seenKey) ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: seenKey) }
    }

    /// The notes to show now: none on a fresh install (they're all marked as seen then).
    static func unseen(firstLaunch: Bool) -> [WhatsNewItem] {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SLOTH_WHATS_NEW"] == "1" { return Array(all.prefix(3)) }
        #endif
        if UserDefaults.standard.object(forKey: seenKey) == nil && firstLaunch {
            seen = Set(all.map(\.id))
            return []
        }
        return all.filter { !seen.contains($0.id) }
    }

    static func markSeen(_ items: [WhatsNewItem]) { seen = seen.union(items.map(\.id)) }
}

struct WhatsNewView: View {
    @Environment(\.dismiss) private var dismiss
    let items: [WhatsNewItem]
    var onAction: (String) -> Void = { _ in }
    @State private var page = 0

    var body: some View {
        VStack(spacing: 14) {
            Text(items.count > 1 ? String(localized: "What's new · \(page + 1)/\(items.count)") : String(localized: "What's new"))
                .font(.caption.weight(.bold)).textCase(.uppercase).tracking(2).foregroundStyle(Color.themeInk)
                .padding(.top, 22)
            TabView(selection: $page) {
                ForEach(items.indices, id: \.self) { i in
                    item(items[i]).tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: items.count > 1 ? .always : .never))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            let current = items[safe: page]
            if let a = current?.action {
                Button {
                    WhatsNew.markSeen(items)
                    dismiss()
                    onAction(a)
                } label: {
                    Text("Try it").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Color.theme, in: Capsule()).foregroundStyle(.white)
                }
                .padding(.horizontal, 24)
            }
            Button(current?.action == nil ? String(localized: "Got it") : String(localized: "Later")) {
                WhatsNew.markSeen(items)
                dismiss()
            }
            .padding(.bottom, 16)
        }
        .onDisappear { WhatsNew.markSeen(items) }
    }

    private func item(_ it: WhatsNewItem) -> some View {
        ScrollView {
            VStack(spacing: 14) {
                Text(verbatim: (it.emoji.map { $0 + " " } ?? "") + it.words.title)
                    .font(.system(.title2, design: .serif).weight(.bold)).multilineTextAlignment(.center)
                if it.id == StageCount.noteID {
                    // This one asks: the answer applies at once
                    HomeSignQuestion()
                } else if let name = it.image, UIImage(named: name) != nil {
                    Image(name).resizable().scaledToFit()
                        .frame(maxHeight: 360)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.secondary.opacity(0.3), lineWidth: 1))
                        .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
                        .accessibilityHidden(true)
                }
                Text(it.words.text).font(.body).multilineTextAlignment(.center).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24)
        }
    }
}

/// Settings › What's new: every note, newest first.
struct WhatsNewListView: View {
    var body: some View {
        List(WhatsNew.all) { it in
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: (it.emoji.map { $0 + " " } ?? "") + it.words.title).font(.headline)
                Text(D.fmt(it.date, "d MMMM yyyy")).font(.caption).foregroundStyle(.secondary)
                if let name = it.image, UIImage(named: name) != nil {
                    Image(name).resizable().scaledToFit().frame(maxHeight: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                Text(it.words.text).font(.subheadline)
            }
            .padding(.vertical, 6)
        }
        .navigationTitle("What's new")
    }
}
