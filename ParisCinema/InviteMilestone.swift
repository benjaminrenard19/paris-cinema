import SwiftUI

// MARK: - "Our 10th film together!" on an invitation

/// A round number this invitation would reach: films seen with someone, or films seen at one cinema.
struct InviteMilestone {
    /// "Our 10th film together!" or "My 50th film at UGC Ciné Cité Les Halles!"
    let text: String

    /// The counts worth a word. Films with someone add up slowly, so they start sooner.
    static func isRound(_ n: Int, together: Bool) -> Bool {
        #if DEBUG
        // SLOTH_INVITE_MILESTONES=1: every count is a milestone, to check the wording
        if ProcessInfo.processInfo.environment["SLOTH_INVITE_MILESTONES"] == "1" { return n > 1 }
        #endif
        if together && [5, 20, 30, 40].contains(n) { return true }
        return [10, 25, 50, 75, 100].contains(n) || (n > 100 && n % 50 == 0)
    }

    static func ordinal(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .ordinal
        f.locale = .current
        return f.string(from: n as NSNumber) ?? String(n)
    }

    /// The first milestone these sessions reach with the people invited, else at one of their cinemas.
    @MainActor static func find(_ sessions: [(Film, Plan)], with people: [String], in store: Store) -> InviteMilestone? {
        let sorted = sessions.sorted { ($0.1.d + $0.1.t) < ($1.1.d + $1.1.t) }
        let ids = Set(sorted.map { $0.0.id })
        let seen = store.seen.filter { !ids.contains($0.key) }.map(\.value)
        // What you've already confirmed before each session counts too: you'll have been by then
        let planned = store.plans.filter { !ids.contains($0.key) && store.seen[$0.key] == nil && $0.value.ok == true && $0.value.d >= D.today }.map(\.value)
        func isWith(_ who: String, _ list: [String]?) -> Bool { (list ?? []).contains { $0.folded == who.folded } }

        for who in people {
            let before = seen.filter { isWith(who, $0.w) }.count
            for (i, s) in sorted.enumerated() {
                let n = before + planned.filter { isWith(who, $0.w) && $0.d + $0.t < s.1.d + s.1.t }.count + i + 1
                guard isRound(n, together: true) else { continue }
                return InviteMilestone(text: people.count == 1 ? String(localized: "Our \(ordinal(n)) film together!")
                                                               : String(localized: "My \(ordinal(n)) film with \(who)!"))
            }
        }
        for (i, s) in sorted.enumerated() {
            let here = s.1.cn
            let n = seen.filter { $0.cn.map { store.sameCinema($0, here) } ?? false }.count
                + planned.filter { store.sameCinema($0.cn, here) && $0.d + $0.t < s.1.d + s.1.t }.count
                + sorted.prefix(i).filter { store.sameCinema($0.1.cn, here) }.count + 1
            if isRound(n, together: false) {
                return InviteMilestone(text: String(localized: "My \(ordinal(n)) film at \(here)!"))
            }
        }
        return nil
    }
}

/// The milestone on an invite picture, in gold handwriting; it wraps within `width`.
struct MilestoneNote: View {
    let text: String
    var width: CGFloat = 180
    var size: CGFloat = 17
    var lines = 2

    var body: some View {
        Text("🎉 " + text)
            .font(Hand.pen.font(size))
            .foregroundStyle(Color(hex: 0xFFD27A))
            .multilineTextAlignment(.center)
            .lineLimit(lines).minimumScaleFactor(0.6)
            .frame(width: width)
            .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
            .rotationEffect(.degrees(-3))
    }
}
