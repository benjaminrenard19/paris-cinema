import SwiftUI

// MARK: - How you rate a film: one overall score, or a few categories that average into it

/// Chosen on first launch, changed in Settings. Kept in UserDefaults under "ratingMode".
enum RatingMode: String, CaseIterable, Identifiable {
    case overall, categories
    var id: String { rawValue }

    static let key = "ratingMode"

    var label: String {
        switch self {
        case .overall: return String(localized: "One overall rating")
        case .categories: return String(localized: "A rating per category")
        }
    }

    var detail: String {
        switch self {
        case .overall: return String(localized: "Up to 5 stars for the whole film. Quick and simple.")
        case .categories: return String(localized: "Up to 5 stars each for the plot, acting, visuals, music and emotion. Their average gives the film's overall rating.")
        }
    }

    var icon: String {
        switch self {
        case .overall: return "star.fill"
        case .categories: return "list.star"
        }
    }
}

/// The categories of a detailed rating. The raw values are what's saved in each film's entry.
enum RatingPart: String, CaseIterable, Identifiable {
    case story, acting, visuals, sound, emotion
    var id: String { rawValue }

    var label: LocalizedStringKey {
        switch self {
        case .story: return "Plot"
        case .acting: return "Acting"
        case .visuals: return "Visuals"
        case .sound: return "Music & sound"
        case .emotion: return "Emotion"
        }
    }

    var icon: String {
        switch self {
        case .story: return "text.book.closed"
        case .acting: return "theatermasks"
        case .visuals: return "camera"
        case .sound: return "music.note"
        case .emotion: return "heart"
        }
    }

    /// The exact average of the categories you rated, or nil if none.
    static func average(_ parts: [String: Double]) -> Double? {
        let rated = parts.values.filter { $0 > 0 }
        guard !rated.isEmpty else { return nil }
        return rated.reduce(0, +) / Double(rated.count)
    }

    /// The overall rating a set of categories gives, to the nearest half star.
    static func overall(_ parts: [String: Double]) -> Double {
        guard let a = average(parts) else { return 0 }
        return min(5, max(0.5, (a * 2).rounded() / 2))
    }
}

/// One row of stars per category, then the overall rating they average to.
/// Tapping the same value again clears a category; unrated ones don't count in the average.
/// A film rated without categories keeps that rating (`previous`) until you agree to replace it.
struct CategoryRatingPicker: View {
    @Binding var parts: [String: Double]
    /// The overall rating given without categories, 0 if none.
    var previous: Double = 0
    var size: CGFloat = 20
    /// The first category you tapped, waiting for your answer.
    @State private var asking: [String: Double]?

    private var showsPrevious: Bool { parts.isEmpty && previous > 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(RatingPart.allCases) { p in
                HStack {
                    Label(p.label, systemImage: p.icon)
                        .font(.subheadline)
                    Spacer()
                    HalfStarPicker(value: Binding(get: { parts[p.rawValue] ?? 0 },
                                                  set: { v in
                                                      var n = parts
                                                      n[p.rawValue] = v > 0 ? v : nil
                                                      if showsPrevious, !n.isEmpty { asking = n } else { parts = n }
                                                  }),
                                   size: size, label: p.label)
                }
            }
            Divider()
            HStack {
                Text("Overall").font(.subheadline.weight(.semibold))
                Spacer()
                if let a = RatingPart.average(parts) {
                    Text(a.formatted(.number.precision(.fractionLength(1))))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                    RatingStars(value: RatingPart.overall(parts), size: size * 0.8)
                } else if showsPrevious {
                    Text(previous.formatted(.number.precision(.fractionLength(1))))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                    RatingStars(value: previous, size: size * 0.8)
                } else {
                    Text("Rate a category").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Overall"))
            .accessibilityValue((RatingPart.average(parts) ?? (showsPrevious ? previous : nil)).map { String(localized: "\(String(format: "%.1f", locale: StoryText.locale, $0)) out of 5") }
                                ?? String(localized: "Not rated"))
            if showsPrevious {
                Text("You rated this film without categories. That rating stays until you replace it.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .alert("Replace your rating?", isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }),
               presenting: asking) { new in
            Button("Replace") { parts = new }
            Button("Keep my rating", role: .cancel) {}
        } message: { _ in
            Text("Your rating of \(previous.formatted(.number.precision(.fractionLength(1)))) out of 5 will become the average of the categories you rate.")
        }
    }
}

/// The two ways to rate, as a list to tick: on first launch and in Settings.
struct RatingModeChoice: View {
    @AppStorage(RatingMode.key) private var mode = RatingMode.overall.rawValue

    var body: some View {
        ForEach(RatingMode.allCases) { m in
            Button { mode = m.rawValue } label: {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: m.icon)
                        .font(.title3)
                        .foregroundStyle(Color(hex: 0xE0A800))
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(m.label).foregroundStyle(.primary)
                        Text(m.detail).font(.footnote).foregroundStyle(Color.secondary)
                    }
                    Spacer()
                    if mode == m.rawValue { Image(systemName: "checkmark").foregroundStyle(Color.themeInk) }
                }
                .padding(.vertical, 2)
            }
            .accessibilityAddTraits(mode == m.rawValue ? .isSelected : [])
        }
    }
}

extension SeenEntry {
    /// The rating given without categories, 0 when there's none.
    var plainRating: Double { (cr ?? [:]).isEmpty ? value : 0 }
}

extension Store {
    /// The categories of a detailed rating; the overall rating is saved apart, with setSeen.
    func setRatingParts(_ id: String, _ parts: [String: Double]) {
        guard seen[id] != nil else { return }
        let kept = parts.filter { $0.value > 0 }
        let new = kept.isEmpty ? nil : kept
        guard seen[id]?.cr != new else { return }
        seen[id]?.cr = new
        saveUser()
    }
}
