import SwiftUI
import UIKit

/// "Would you join me…?" for one planned film: the same steps, picture and short link as the
/// week invitation, starting at "Who's coming?".
struct InviteSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let filmId: String
    /// Debug only: a session to show instead of your plan.
    var demoPlan: Plan? = nil

    var body: some View {
        if let f = store.index[filmId], let p = demoPlan ?? store.plans[filmId] {
            WeekInviteSheet(week: p.d, demo: demoPlan == nil ? nil : [(f, p)], single: (f, p))
        } else {
            NavigationStack {
                Text("Plan the film first: choose a cinema, a day and a time.")
                    .foregroundStyle(.secondary)
                    .padding()
                    .navigationTitle("Invite someone")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            }
        }
    }
}

/// The picture of an invitation to one film: a big poster, then the day, time and version,
/// then the cinema and its address.
struct InviteCard: View {
    static let size = CGSize(width: 360, height: 520)

    let film: Film
    let plan: Plan
    let address: String
    let poster: UIImage?
    let version: String?
    let accent: Color
    let deep: Color
    /// Who's inviting: their signature on the picture.
    var from: String = ""
    var style: InviteArtStyle = .classic
    var milestone: String? = nil

    @ViewBuilder
    var body: some View {
        if style == .classic {
            ClassicInviteCard(film: film, plan: plan, address: address, poster: poster, version: version, accent: accent, deep: deep, milestone: milestone)
        } else {
        InviteArt(info: InviteArtInfo(title: film.title, poster: poster.map { Image(uiImage: $0) },
                                      day: D.fmtCap(plan.d, "EEEE d MMMM"), time: plan.t, cinema: plan.cn, address: address,
                                      version: VersionPrefs.label(version), duration: film.durationText,
                                      month: Int(plan.d.dropFirst(5).prefix(2)) ?? D.cal.component(.month, from: Date()), from: from,
                                      milestone: milestone),
                  style: style, accent: accent, deep: deep)
        }
    }
}

// MARK: - Invitations between two phones with the app

/// An invitation opened from a slothcinema://invite link a friend sent.
struct ReceivedInvite: Identifiable {
    let id = UUID()
    var filmId: String?     // nil when the film isn't in this phone's list
    var title: String
    var day: String         // yyyy-MM-dd
    var time: String        // HH:mm
    var cinema: String
    var address: String?
    var version: String?
    var from: String        // the sender's first name, from their profile
}

extension Store {
    static let inviteScheme = "slothcinema"
    /// The page of invitations sent before the short links (docs/i.html): it hands the invitation
    /// to the app as slothcinema://invite?… with the same query.
    static let inviteWeb = "https://benjaminrenard19.github.io/paris-cinema/i.html"

    static let weekInviteWeb = "https://benjaminrenard19.github.io/paris-cinema/w"

    /// One short link for a whole week's invitation. Each session is 11 characters: the film
    /// (4), the day and time (4) and the cinema (3), as short codes that w.html matches against
    /// the site's weekly data to show titles, addresses and an "I'm in" button per film.
    func weekInviteLink(_ items: [(Film, Plan)], from: String) -> URL? {
        guard !items.isEmpty else { return nil }
        let code = items.map { f, p in
            ShortCode.hash(f.id, 4) + ShortCode.when(p.d, p.t) + ShortCode.hash(ShortCode.cinemaKey(p.cn), 3)
        }.joined()
        var s = Store.weekInviteWeb + "?s=" + code
        let n = from.trimmingCharacters(in: .whitespaces)
        if !n.isEmpty, let e = n.addingPercentEncoding(withAllowedCharacters: .alphanumerics) { s += "&n=" + e }
        return URL(string: s)
    }

    /// Any link that opens the app: an invitation, or a friend's Film of the day challenge
    /// (slothcinema://guess?d=… or the guess.html page), which opens the game on that day.
    /// Whatever screen is up is closed first, so the link's prompt or screen isn't stuck behind it.
    func openLink(_ url: URL) {
        let ours = url.scheme?.lowercased() == Store.inviteScheme || url.absoluteString.hasPrefix(FriendsHub.web)
        guard ours else { route(url); return }
        closeScreens { self.route(url) }
    }

    private func route(_ url: URL) {
        if openFriendLink(url) { return }
        if let show = Tournaments.shared.open(url) {
            if !show.isEmpty { openTournaments = EditTarget(id: show) } else if Tournaments.shared.linkInvite == nil { badLink = true }
            return
        }
        let fromApp = url.scheme?.lowercased() == Store.inviteScheme && url.host?.lowercased() == "guess"
        if fromApp || url.absoluteString.hasPrefix(Guess.shareWeb) {
            let d = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "d" }?.value ?? ""
            let valid = d.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil
            let day = valid && d <= D.today && d >= Guess.shared.start ? d : D.today
            openGuess = nil
            Task { @MainActor in
                // Let a cover already on screen close before the game opens
                try? await Task.sleep(for: .milliseconds(300))
                openGuess = EditTarget(id: day)
            }
            return
        }
        openInvitation(url)
    }

    func openInvitation(_ url: URL) {
        let fromApp = url.scheme?.lowercased() == Store.inviteScheme && url.host?.lowercased() == "invite"
        let fromWeb = url.absoluteString.hasPrefix(Store.inviteWeb)
        guard fromApp || fromWeb,
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else {
            if url.scheme?.lowercased() == Store.inviteScheme || fromWeb { badLink = true }
            return
        }
        func value(_ k: String) -> String? {
            guard let v = items.first(where: { $0.name == k })?.value?.trimmingCharacters(in: .whitespaces), !v.isEmpty else { return nil }
            return v
        }
        guard let day = value("d"), let time = value("h"), let cinema = value("c") else { badLink = true; return }
        let title = value("t") ?? ""
        var id: String? = nil
        if let f = value("f"), index[f] != nil { id = f }
        if id == nil, !title.isEmpty { id = matchFilm(title: title, year: "")?.id }
        receivedInvite = ReceivedInvite(filmId: id, title: title, day: day, time: time, cinema: cinema,
                                        address: value("a"), version: value("v"), from: value("n") ?? "")
    }

    /// Plans the film at the invitation's session with the sender as a companion
    /// (or, for a session that has passed, marks it as seen with them).
    func acceptInvitation(_ i: ReceivedInvite, from name: String) {
        guard let id = i.filmId, let f = index[id] else { return }
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !n.isEmpty { addCompanion(n) }
        if i.day < D.today {
            if seen[id] == nil { setSeen(f, rating: 0, on: i.day) }
            if !n.isEmpty {
                var w = seen[id]?.w ?? []
                if !w.contains(n) { w.append(n) }
                setCompanions(id, w)
            }
            return
        }
        planFilm(f, day: i.day, time: i.time, cinemaName: i.cinema)
        if plans[id]?.ca == nil, let a = i.address { plans[id]?.ca = a }
        if !n.isEmpty {
            var w = plans[id]?.w ?? []
            if !w.contains(n) { w.append(n) }
            plans[id]?.w = w
        }
        saveUser()
    }
}

/// What you see when you open a friend's invitation link.
struct InvitationReceivedView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let invite: ReceivedInvite

    @State private var from = ""
    @State private var poster: UIImage?

    private var film: Film? { invite.filmId.flatMap { store.index[$0] } }
    private var past: Bool { invite.day < D.today }
    private var address: String { invite.address ?? store.cinema(named: invite.cinema)?.address ?? "" }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let f = film {
                        InviteCard(film: f, plan: Plan(d: invite.day, t: invite.time, cn: invite.cinema, ca: invite.address),
                                   address: address, poster: poster, version: invite.version,
                                   accent: Theme.shared.color, deep: Theme.shared.deep, from: invite.from)
                            .frame(width: InviteCard.size.width, height: InviteCard.size.height)
                            .scaleEffect(0.78).frame(width: InviteCard.size.width * 0.78, height: InviteCard.size.height * 0.78)
                            .environment(\.colorScheme, .dark)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .shadow(radius: 10)
                            .padding(.horizontal, 40)
                    } else {
                        ContentUnavailableView {
                            Label(invite.title.isEmpty ? String(localized: "A film") : invite.title, systemImage: "film")
                        } description: {
                            Text("\(D.fmtCap(invite.day, "EEEE d MMMM")) at \(invite.time), \(invite.cinema).")
                            Text("This film isn't in the app's list on your phone yet. Refresh the Films tab and open the invitation again.")
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Invited by").font(.subheadline).foregroundStyle(.secondary)
                        TextField("First name", text: $from)
                            .textFieldStyle(.roundedBorder)
                            .textInputAutocapitalization(.words)
                        Text("Added to the people you go with, and ticked for this film.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 24)
                    if film != nil {
                        Button {
                            store.acceptInvitation(invite, from: from)
                            dismiss()
                        } label: {
                            Label(past ? String(localized: "Add to watched") : String(localized: "Add to my week"),
                                  systemImage: past ? "checkmark.circle" : "calendar.badge.plus")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.theme, in: Capsule())
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 24)
                        if past {
                            Text("This session has passed: it goes into your watched films, seen with them.")
                                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(.horizontal, 24)
                        } else if let p = invite.filmId.flatMap({ store.plans[$0] }), p.d != invite.day || p.t != invite.time || p.cn != invite.cinema {
                            Text("You had planned it for \(D.fmt(p.d, "EEEE d MMMM")) at \(p.t), \(p.cn). This replaces it.")
                                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(.horizontal, 24)
                        }
                    }
                }
                .padding(.vertical, 20)
            }
            .navigationTitle(invite.from.isEmpty ? String(localized: "You're invited") : String(localized: "\(invite.from) invites you"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Not now") { dismiss() } } }
            .onAppear { if from.isEmpty { from = invite.from } }
            .task {
                guard poster == nil, let s = film?.poster, let url = URL(string: s) else { return }
                let result = try? await URLSession.shared.data(from: url)
                if let data = result?.0 { poster = UIImage(data: data) }
            }
        }
    }
}

/// Short codes for links (the same in docs/w.html).
enum ShortCode {
    private static let digits = Array("0123456789abcdefghijklmnopqrstuvwxyz")

    static func base36(_ v: Int, _ width: Int) -> String {
        var v = v, out = ""
        for _ in 0..<width { out = String(digits[v % 36]) + out; v /= 36 }
        return out
    }

    /// FNV-1a of the text, kept to `width` base-36 characters.
    static func hash(_ text: String, _ width: Int) -> String {
        var h: UInt32 = 2166136261
        for b in text.utf8 { h ^= UInt32(b); h = h &* 16777619 }
        var m = 1
        for _ in 0..<width { m *= 36 }
        return base36(Int(h % UInt32(m)), width)
    }

    /// A cinema's name without accents, spaces or case, so small spelling changes still match.
    static func cinemaKey(_ name: String) -> String {
        name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .lowercased().filter { $0.isLetter || $0.isNumber }
    }

    /// Day of the year and minute of the day in 4 characters.
    static func when(_ day: String, _ time: String) -> String {
        let p = day.split(separator: "-").compactMap { Int($0) }
        let t = time.split(separator: ":").compactMap { Int($0) }
        guard p.count == 3, t.count == 2 else { return "0000" }
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        let date = c.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) ?? Date()
        let doy = c.ordinality(of: .day, in: .year, for: date) ?? 1
        return base36(doy * 1440 + t[0] * 60 + t[1], 4)
    }
}
