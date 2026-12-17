import SwiftUI

// MARK: - Private tournaments: the list, making one, inviting, the standings, the share picture, the recap page

struct TournamentsView: View {
    @Environment(\.dismiss) private var dismiss
    /// A tournament to open straight away ("" for the list).
    var open: String = ""
    /// Inside another screen's navigation (Leaderboard, awards friends): no Done button of its own.
    var embedded = false
    @State private var shown: String?
    @State private var creating = false

    private var hub: Tournaments { Tournaments.shared }

    var body: some View {
        if embedded {
            content
        } else {
            NavigationStack {
                content
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            }
        }
    }

    private var content: some View {
        List {
            if !FirebaseConfig.isSet || !CommunityCache.sharing {
                Section {
                    Text("Tournaments need \"Share my ratings, anonymously\" on in Settings.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
            if !hub.invites.isEmpty {
                Section("Invitations") {
                    ForEach(hub.invites) { inv in InviteRow(invite: inv) }
                }
            }
            Section {
                Button { creating = true } label: {
                    Label("New private tournament", systemImage: "plus.circle.fill").font(.headline)
                }
            } footer: {
                Text("For the film of the day between two dates, or for a César or Oscars ballot. Only the people you invite see the standings.")
            }
            if !hub.ongoing.isEmpty {
                Section("In progress") {
                    ForEach(hub.ongoing) { t in NavigationLink { TournamentDetailView(id: t.id) } label: { TournamentListRow(t: t) } }
                }
            }
            if !hub.finished.isEmpty || !hub.results.isEmpty {
                Section("Finished") {
                    ForEach(hub.finished) { t in NavigationLink { TournamentDetailView(id: t.id) } label: { TournamentListRow(t: t) } }
                    ForEach(hub.results.reversed().filter { r in !hub.list.contains { $0.id == r.id } }) { r in
                        NavigationLink { TournamentResultView(r: r) } label: { ResultRow(r: r) }
                    }
                }
            }
            if let p = hub.problem {
                Section { Text(p).font(.footnote).foregroundStyle(.secondary) }
            }
            #if DEBUG
            if ProcessInfo.processInfo.environment["SLOTH_DEMO_LEADERBOARD"] == "1" {
                Section { Button("Demo: add a finished tournament") { hub.addFinishedDemo() } }
            }
            #endif
        }
        .navigationTitle("Private tournaments")
        .navigationBarTitleDisplayMode(.inline)
        // Straight to a tournament: one just made, or one opened from a link or a notification
        .navigationDestination(item: $shown) { id in TournamentDetailView(id: id) }
        .onAppear { if !open.isEmpty, shown == nil { shown = open } }
        .sheet(isPresented: $creating) {
            NewTournamentView { t in
                creating = false
                Task { try? await Task.sleep(for: .milliseconds(400)); shown = t.id }
            }
        }
        .refreshable { await hub.refresh(force: true) }
        .task { await hub.refresh() }
    }
}

private struct TournamentListRow: View {
    let t: Tournament

    var body: some View {
        let rows = Tournaments.shared.standings(t)
        let me = rows.first { $0.id == Tournaments.shared.myId }
        HStack(spacing: 12) {
            Text(t.isGuess ? "🎬" : "🏆").font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text(t.name).font(.headline).lineLimit(1)
                Text(t.gameName).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if let me, t.started, rows.contains(where: { $0.played > 0 }) {
                VStack(alignment: .trailing, spacing: 0) {
                    Text(me.rank <= 3 ? ["🥇", "🥈", "🥉"][me.rank - 1] : "\(me.rank)").font(.headline)
                    Text(rows.count == 1 ? String(localized: "1 player") : String(localized: "\(rows.count) players"))
                        .font(.caption2).foregroundStyle(.secondary)
                }
            } else {
                Text(String(localized: "From \(D.fmt(t.from, "d MMM"))")).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

private struct ResultRow: View {
    let r: TournamentResult

    var body: some View {
        HStack(spacing: 12) {
            Text(r.isGuess ? "🎬" : "🏆").font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text(r.name).font(.headline).lineLimit(1)
                Text(r.gameName).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if let rank = r.myRank {
                Text(rank <= 3 ? ["🥇", "🥈", "🥉"][rank - 1] : "\(rank)/\(r.players)").font(.headline)
            }
        }
    }
}

private struct InviteRow: View {
    let invite: TournamentInvite
    @State private var busy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Text(invite.animal).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(invite.name.isEmpty ? String(localized: "A private tournament") : invite.name).font(.headline)
                    if !invite.from.isEmpty {
                        Text(String(localized: "From \(invite.from)")).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            HStack {
                Button {
                    busy = true
                    Task { _ = await Tournaments.shared.accept(invite); busy = false }
                } label: { Text("Join").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent)
                Button(role: .destructive) {
                    Task { await Tournaments.shared.decline(invite) }
                } label: { Text("No thanks").frame(maxWidth: .infinity) }
                .buttonStyle(.bordered)
            }
            .disabled(busy)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Making one

struct NewTournamentView: View {
    @Environment(\.dismiss) private var dismiss
    let made: (Tournament) -> Void

    @State private var game = "guess"
    @State private var span = 0          // 0 this month, 1 next month, 2 this year, 3 your dates
    @State private var from = Date()
    @State private var to = Date().addingTimeInterval(14 * 86400)
    @State private var name = ""
    @State private var nameEdited = false
    @State private var problem: String?
    @State private var busy = false

    /// Ceremonies still to come, even before their nominations are out (the ballot opens on nomination day).
    private var ceremonies: [Ceremony] {
        Awards.shared.ceremonies.filter { !$0.locked && ($0.date ?? "") >= D.today }
    }

    private var dates: (String, String) {
        let month = String(D.today.prefix(7)) + "-01"
        func lastDay(_ first: String) -> String { D.addDays(String(D.addDays(first, 32).prefix(7)) + "-01", -1) }
        switch span {
        case 1:
            let next = String(D.addDays(month, 32).prefix(7)) + "-01"
            return (next, lastDay(next))
        case 2: return (String(D.today.prefix(4)) + "-01-01", String(D.today.prefix(4)) + "-12-31")
        case 3:
            let a = D.str(from), b = D.str(to)
            return (min(a, b), max(a, b))
        default: return (month, lastDay(month))
        }
    }

    private var range: (String, String) {
        if game != "guess", let c = Awards.shared.ceremony(game) {
            // From nomination day, when the ballot opens (or today, if it's already open)
            return (c.nominations ?? D.today, c.date ?? D.today)
        }
        return dates
    }

    private var suggested: String { Tournaments.shared.defaultName(game: game, from: range.0) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Game") {
                    Picker("Game", selection: $game) {
                        Text("🎬 Film of the day").tag("guess")
                        ForEach(ceremonies) { c in Text("🏆 \(c.name) ballot").tag(c.key) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                if game == "guess" {
                    Section {
                        Picker("Dates", selection: $span) {
                            Text(D.fmtCap(D.today, "MMMM")).tag(0)
                            Text(D.fmtCap(D.addDays(String(D.today.prefix(7)) + "-01", 32), "MMMM")).tag(1)
                            Text(String(D.today.prefix(4))).tag(2)
                            Text("Your dates").tag(3)
                        }
                        .pickerStyle(.segmented)
                        if span == 3 {
                            DatePicker("From", selection: $from, displayedComponents: .date)
                            DatePicker("To", selection: $to, in: from..., displayedComponents: .date)
                        }
                    } header: {
                        Text("Dates")
                    } footer: {
                        Text(String(localized: "Points from every film of the day played \(Tournament.span(dates.0, dates.1)), as on the leaderboard."))
                    }
                } else if let c = Awards.shared.ceremony(game) {
                    let lock = c.startDate?.formatted(date: .abbreviated, time: .shortened) ?? ""
                    Section {
                        if c.categories.isEmpty, let n = c.nominations {
                            Text(String(localized: "The nominations come out \(D.fmt(n, "EEEE d MMMM")): make your picks from then on."))
                        }
                        Text(String(localized: "Most winners guessed right wins; then the most hearts. Picks lock when the show starts: \(lock)."))
                    }
                    .font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    TextField(suggested, text: $name)
                        .textInputAutocapitalization(.words)
                        .onChange(of: name) { _, v in nameEdited = !v.trimmingCharacters(in: .whitespaces).isEmpty; problem = nil }
                } header: {
                    Text("Name")
                } footer: {
                    Text(problem ?? String(localized: "Leave it empty to keep the name offered. Every tournament has its own name."))
                        .foregroundStyle(problem == nil ? Color.secondary : Color.red)
                }
            }
            .navigationTitle("New tournament")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if busy { ProgressView() } else { Button("Create") { create() }.bold() }
                }
            }
        }
    }

    private func create() {
        busy = true
        let (f, t) = range
        let n = nameEdited ? name : suggested
        Task {
            let r = await Tournaments.shared.create(name: n, game: game, from: f, to: t, autoNumber: !nameEdited)
            busy = false
            switch r {
            case .success(let t): made(t)
            case .failure(.taken): problem = String(localized: "“\(n.trimmingCharacters(in: .whitespaces))” is already taken. Try another name.")
            case .failure(.offline): problem = String(localized: "Couldn't reach the server. Check your connection and try again.")
            case .failure(.empty): problem = String(localized: "Give it a name with at least a letter or a number.")
            }
        }
    }
}

// MARK: - One tournament

struct TournamentDetailView: View {
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var inviting = false
    @State private var confirmLeave = false
    @State private var shareImage: Image?

    private var hub: Tournaments { Tournaments.shared }

    var body: some View {
        if let t = hub.list.first(where: { $0.id == id }) {
            let rows = hub.standings(t)
            List {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(t.gameName).font(.subheadline.weight(.semibold))
                        Text(status(t)).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section {
                    ForEach(rows) { r in row(t, r) }
                    ForEach(t.invited, id: \.self) { uid in
                        HStack {
                            Image(systemName: "envelope").foregroundStyle(.secondary).frame(width: 40)
                            Text(invitedName(uid)).foregroundStyle(.secondary)
                            Spacer()
                            Text("Invited").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text(t.over ? String(localized: "Final standings") : String(localized: "Standings"))
                } footer: {
                    Text(t.isGuess ? String(localized: "Points as on the leaderboard: fewer tries, more points. Only members see this.")
                                   : String(localized: "Winners guessed right, then hearts that won. Only members see this."))
                }
                Section {
                    if t.isMine && !t.over {
                        Button { inviting = true } label: { Label("Invite people", systemImage: "person.badge.plus") }
                        if let url = hub.link(t) {
                            ShareLink(item: url, subject: Text(t.name),
                                      message: Text(String(localized: "Join my Sloth Cinema tournament “\(t.name)”: \(t.gameName)"))) {
                                Label("Send an invite link", systemImage: "link")
                            }
                        }
                    }
                    if let shareImage {
                        ShareLink(item: shareImage, preview: SharePreview(Text(t.name), image: shareImage)) {
                            Label(t.over ? "Share the final standings" : "Share the standings", systemImage: "square.and.arrow.up")
                        }
                    }
                }
                Section {
                    if t.isMine {
                        Button("Delete the tournament", role: .destructive) { confirmLeave = true }
                    } else {
                        Button("Leave the tournament", role: .destructive) { confirmLeave = true }
                    }
                }
            }
            .navigationTitle(t.name)
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await hub.refresh(force: true, only: t.id) }
            .task(id: rows.map(\.score)) {
                shareImage = TournamentShare.render(TournamentCard(result: TournamentShare.snapshot(t, rows), live: !t.over))
                #if DEBUG
                TournamentShare.debugWrite(TournamentCard(result: TournamentShare.snapshot(t, rows), live: !t.over), "tournament-card")
                #endif
            }
            .sheet(isPresented: $inviting) { InvitePeopleView(t: t) }
            .confirmationDialog(t.isMine ? String(localized: "Delete “\(t.name)” for everyone?") : String(localized: "Leave “\(t.name)”?"),
                                isPresented: $confirmLeave, titleVisibility: .visible) {
                Button(t.isMine ? String(localized: "Delete") : String(localized: "Leave"), role: .destructive) {
                    Task {
                        if t.isMine { if await hub.delete(t) { dismiss() } } else { await hub.leave(t); dismiss() }
                    }
                }
            } message: {
                Text(t.isMine ? String(localized: "Its standings disappear for every member.") : String(localized: "You'll need a new invitation to come back."))
            }
        } else {
            ContentUnavailableView("This tournament is gone", systemImage: "trophy",
                                   description: Text("It may have been deleted, or you were taken out of it."))
        }
    }

    private func status(_ t: Tournament) -> String {
        if t.over { return String(localized: "Over. Its final standings go into your monthly and yearly recaps.") }
        if !t.started { return String(localized: "Starts \(D.fmt(t.from, "EEEE d MMMM")).") }
        if let c = t.ceremony {
            return c.locked ? String(localized: "Picks are locked: the winners come in during the night.")
                            : String(localized: "Make your picks in the \(c.name) ballot: they count here too.")
        }
        let left = (D.date(t.to).map { D.cal.dateComponents([.day], from: D.date(D.today) ?? Date(), to: $0).day ?? 0 } ?? 0) + 1
        return left == 1 ? String(localized: "Last day!") : String(localized: "\(left) days left. Play the film of the day to score.")
    }

    private func invitedName(_ uid: String) -> String {
        if let f = FriendsHub.shared.friends.first(where: { $0.id == uid }) { return FriendsHub.shared.displayName(f) }
        if let p = Leaderboard.shared.players.first(where: { $0.id == uid }), !p.name.isEmpty { return p.name }
        return String(localized: "Someone")
    }

    private func row(_ t: Tournament, _ r: TournamentStanding) -> some View {
        let isMe = r.id == hub.myId
        return HStack(spacing: 10) {
            Text(r.rank <= 3 && t.started ? ["🥇", "🥈", "🥉"][r.rank - 1] : "\(r.rank)")
                .font(r.rank <= 3 ? .title3 : .headline.monospacedDigit()).frame(width: 36)
            Text(r.member.animal).font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text(hub.display(r.member) + (isMe && !r.member.name.isEmpty ? String(localized: " (you)") : "") + (r.id == t.owner ? " 👑" : ""))
                    .font(.subheadline.weight(isMe ? .bold : .semibold)).lineLimit(1)
                Text(t.isGuess ? (r.played == 1 ? String(localized: "1 film") : String(localized: "\(r.played) films"))
                               : String(localized: "\(r.played) prizes picked"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if !t.isGuess && r.hearts > 0 { Text(verbatim: "♥ \(r.hearts)").font(.caption.weight(.bold)).foregroundStyle(.pink) }
            Text("\(r.score)").font(.headline.monospacedDigit())
            Text(t.isGuess ? String(localized: "pts") : String(localized: "right")).font(.caption).foregroundStyle(.secondary)
        }
        .listRowBackground(isMe ? Color.theme.opacity(0.15) : nil)
        .accessibilityElement(children: .combine)
        .swipeActions {
            if t.isMine && !isMe {
                Button("Remove", role: .destructive) { Task { await hub.remove(t, r.id) } }
            }
        }
    }
}

/// A finished tournament that's no longer on the server: its kept result.
struct TournamentResultView: View {
    let r: TournamentResult
    @State private var image: Image?

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(r.gameName).font(.subheadline.weight(.semibold))
                    Text(Tournament.span(r.from, r.to)).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Section("Final standings") {
                ForEach(Array(r.places.enumerated()), id: \.offset) { _, p in
                    HStack(spacing: 10) {
                        Text(p.rank <= 3 ? ["🥇", "🥈", "🥉"][p.rank - 1] : "\(p.rank)").frame(width: 36)
                        Text(p.animal).font(.title2)
                        Text(p.name + (p.isMe && p.name != String(localized: "You") ? String(localized: " (you)") : "")).font(.subheadline.weight(p.isMe ? .bold : .semibold))
                        Spacer()
                        Text("\(p.score)").font(.headline.monospacedDigit())
                        Text(r.unit).font(.caption).foregroundStyle(.secondary)
                    }
                    .listRowBackground(p.isMe ? Color.theme.opacity(0.15) : nil)
                }
            }
            if let image {
                Section {
                    ShareLink(item: image, preview: SharePreview(Text(r.name), image: image)) {
                        Label("Share the final standings", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
        .navigationTitle(r.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { image = TournamentShare.render(TournamentCard(result: r, live: false)) }
    }
}

// MARK: - Inviting

struct InvitePeopleView: View {
    @Environment(\.dismiss) private var dismiss
    let t: Tournament
    @State private var picked: Set<String> = []
    @State private var search = ""
    @State private var busy = false

    private struct Person: Identifiable, Hashable {
        let id: String
        let name: String
        let animal: String
        let friend: Bool
    }

    /// Your friends first, then every Sloth Cinema player on the leaderboard.
    private var people: [Person] {
        let hub = FriendsHub.shared
        let taken = Set(t.members.map(\.id) + t.invited + [Tournaments.shared.myId ?? ""])
        var out = hub.friends.filter { !taken.contains($0.id) }
            .map { Person(id: $0.id, name: hub.displayName($0), animal: hub.animal($0), friend: true) }
        let friends = Set(out.map(\.id))
        out += Leaderboard.shared.players.filter { !taken.contains($0.id) && !friends.contains($0.id) && !$0.name.isEmpty }
            .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
            .map { Person(id: $0.id, name: $0.name, animal: $0.animal, friend: false) }
        let q = search.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? out : out.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        let all = people
        NavigationStack {
            List {
                if let url = Tournaments.shared.link(t) {
                    Section {
                        ShareLink(item: url, subject: Text(t.name),
                                  message: Text(String(localized: "Join my Sloth Cinema tournament “\(t.name)”: \(t.gameName)"))) {
                            Label("Send an invite link", systemImage: "link")
                        }
                    } footer: {
                        Text("Anyone who opens the link in Sloth Cinema can join. Keep it to the people you want.")
                    }
                }
                let friends = all.filter(\.friend), others = all.filter { !$0.friend }
                if !friends.isEmpty {
                    Section("Friends") { ForEach(friends) { personRow($0) } }
                }
                if !others.isEmpty {
                    Section("Sloth Cinema players") { ForEach(others) { personRow($0) } }
                }
                if all.isEmpty {
                    Section {
                        Text(search.isEmpty ? String(localized: "Add friends or send the invite link: the people you invite show up here.")
                                            : String(localized: "No one by that name."))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .searchable(text: $search, prompt: Text("Name"))
            .navigationTitle("Invite")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if busy { ProgressView() } else {
                        Button(picked.isEmpty ? String(localized: "Invite") : String(localized: "Invite \(picked.count)")) {
                            busy = true
                            let chosen = all.filter { picked.contains($0.id) }.map { TournamentMember(id: $0.id, name: $0.name, animal: $0.animal) }
                            Task {
                                if await Tournaments.shared.invite(t, chosen) { dismiss() }
                                busy = false
                            }
                        }
                        .bold()
                        .disabled(picked.isEmpty)
                    }
                }
            }
            .task { await Leaderboard.shared.refresh() }
        }
    }

    private func personRow(_ p: Person) -> some View {
        Button {
            if picked.contains(p.id) { picked.remove(p.id) } else { picked.insert(p.id) }
        } label: {
            HStack {
                Text(p.animal).font(.title2)
                Text(p.name).foregroundStyle(.primary)
                Spacer()
                Image(systemName: picked.contains(p.id) ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(picked.contains(p.id) ? Color.themeInk : .secondary)
                    .imageScale(.large)
            }
        }
        .accessibilityAddTraits(picked.contains(p.id) ? .isSelected : [])
    }
}

// MARK: - The share picture and the recap page

enum TournamentShare {
    /// The standings as they are now, in the shape of a kept result.
    @MainActor
    static func snapshot(_ t: Tournament, _ rows: [TournamentStanding]) -> TournamentResult {
        let hub = Tournaments.shared
        let mine = rows.first { $0.id == hub.myId }
        return TournamentResult(id: t.id, name: t.name, game: t.game, gameName: t.gameName, from: t.from, to: t.to, players: rows.count,
                                myRank: mine?.rank, myScore: mine?.score,
                                places: rows.map { .init(name: hub.display($0.member), animal: $0.member.animal, score: $0.score,
                                                         rank: $0.rank, isMe: $0.id == hub.myId) },
                                ended: t.ceremony?.date ?? t.to)
    }

    #if DEBUG
    /// SLOTH_TOURNAMENT_RENDER=1: writes the picture to Documents/<name>.png, to check it without the share sheet.
    @MainActor
    static func debugWrite<V: View>(_ v: V, _ name: String) {
        guard ProcessInfo.processInfo.environment["SLOTH_TOURNAMENT_RENDER"] != nil,
              let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let r = ImageRenderer(content: v.frame(width: 360, height: 640).environment(\.colorScheme, .dark))
        r.scale = 2
        try? r.uiImage?.pngData()?.write(to: dir.appendingPathComponent(name + ".png"))
    }
    #endif

    /// A story picture (1080 × 1920).
    @MainActor
    static func render<V: View>(_ v: V) -> Image? {
        let r = ImageRenderer(content: v.frame(width: 360, height: 640).environment(\.colorScheme, .dark))
        r.scale = 3
        return r.uiImage.map { Image(uiImage: $0) }
    }
}

/// The standings on a share picture: the podium, then everyone else.
struct TournamentCard: View {
    let result: TournamentResult
    var live = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x3B2A6E), Color(hex: 0x16102E), .black], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 14) {
                Spacer(minLength: 0)
                Text(live ? String(localized: "Standings") : String(localized: "Final standings"))
                    .font(.caption.weight(.bold)).textCase(.uppercase).tracking(2.5).foregroundStyle(Color(hex: 0xFFD27A))
                Text(result.name).font(.system(size: 24, weight: .heavy, design: .serif)).multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6).lineLimit(2)
                Text(result.gameName).font(.footnote.weight(.semibold)).opacity(0.75)
                TournamentPodium(places: result.places, unit: result.unit)
                VStack(spacing: 6) {
                    ForEach(Array(result.places.dropFirst(3).prefix(6).enumerated()), id: \.offset) { _, p in
                        HStack {
                            Text("\(p.rank)").font(.subheadline.weight(.bold).monospacedDigit()).frame(width: 24)
                            Text(p.animal)
                            Text(p.name).font(.subheadline.weight(p.isMe ? .bold : .regular)).lineLimit(1)
                            Spacer()
                            Text("\(p.score) \(result.unit)").font(.subheadline.monospacedDigit())
                        }
                    }
                    if result.places.count > 9 {
                        Text(String(localized: "+ \(result.places.count - 9) more")).font(.caption).opacity(0.7)
                    }
                }
                .padding(.horizontal, 8)
                Spacer(minLength: 0)
                Text(verbatim: "🦥 Sloth Cinema").font(.footnote.weight(.semibold)).textCase(.uppercase).tracking(2)
                    .foregroundStyle(Color(hex: 0xFFD27A))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 50)
        }
    }
}

/// Second, first and third on their steps.
struct TournamentPodium: View {
    let places: [TournamentResult.Place]
    let unit: String
    var compact = false

    var body: some View {
        let order = [1, 0, 2].filter { places.indices.contains($0) }
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(order, id: \.self) { i in
                let p = places[i]
                VStack(spacing: 4) {
                    Text(p.animal).font(.system(size: compact ? 26 : (i == 0 ? 40 : 32)))
                        .overlay(alignment: .top) { if p.rank == 1 { Text("👑").font(.system(size: 16)).offset(y: -14) } }
                    Text(p.name).font(.caption.weight(p.isMe ? .heavy : .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    Text("\(p.score) \(unit)").font(.caption2.monospacedDigit()).opacity(0.8)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(p.rank == 1 ? Color(hex: 0xFFD27A) : p.rank == 2 ? Color(hex: 0xC9D1DB) : Color(hex: 0xD49A6A))
                        .frame(height: (compact ? 0.5 : 1) * (p.rank == 1 ? 70 : p.rank == 2 ? 50 : 36))
                        .overlay(Text("\(p.rank)").font(.headline.weight(.black)).foregroundStyle(.black.opacity(0.6)))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 8)
    }
}

/// In the monthly and yearly recaps: the tournaments that ended in the period.
struct TournamentsStoryPage: View {
    let period: StatsPeriod

    var body: some View {
        let done = Tournaments.shared.results(in: period.prefix)
        let won = done.filter { $0.myRank == 1 && $0.players > 1 }.count
        VStack(spacing: 14) {
            Spacer(minLength: 0)
            Text("Private tournaments").font(.system(size: 18, weight: .semibold)).textCase(.uppercase).tracking(2)
                .lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(Color(hex: 0xFFD27A))
            if done.count > 1 {
                Text(won > 0 ? String(localized: "🏆 \(won) won out of \(done.count)") : String(localized: "\(done.count) tournaments played"))
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
            }
            ForEach(done.suffix(done.count > 2 ? 3 : 2)) { r in
                VStack(spacing: 6) {
                    Text(r.name).font(.system(size: 20, weight: .heavy, design: .serif)).multilineTextAlignment(.center)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                    if let rank = r.myRank {
                        Text(rank == 1 ? String(localized: "🏆 1st of \(r.players)") : String(localized: "\(rank) of \(r.players)") + " · \(r.myScore ?? 0) \(r.unit)")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    if done.count <= 2 {
                        TournamentPodium(places: r.places, unit: r.unit, compact: done.count == 2).padding(.top, 18)
                    }
                }
                .padding(14)
                // The stage behind shows through less: names and points stay readable
                .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color(hex: 0xFFD27A).opacity(0.5), lineWidth: 1))
            }
            Spacer(minLength: 0)
        }
    }
}
