import SwiftUI

// MARK: - Your ballot: every prize, who will win (tap the row) and who should (tap the heart)

struct AwardsBallotView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Store.self) private var store
    let key: String
    @State private var shareImage: Image?
    @State private var showFriends = false
    /// The prize being filled in (its category id); empty on the overview.
    @State private var path: [String]

    private var awards: Awards { Awards.shared }

    /// A ballot with nothing in it yet opens straight on its first prize.
    init(key: String) {
        self.key = key
        var first: [String] = []
        if let c = Awards.shared.ceremony(key), !c.locked, c.winnersKnown == 0, Awards.shared.ballot(c).isEmpty,
           let cat = c.categories.first { first = [cat.id] }
        _path = State(initialValue: first)
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if let c = awards.ceremony(key) {
                    let b = awards.ballot(c), score = c.score(b)
                    let friends = AwardsFriends.shared
                    List {
                        Section { summary(c, score) }
                        Section {
                            ForEach(c.categories) { cat in
                                NavigationLink(value: cat.id) { prize(c, cat, b[cat.id]) }
                            }
                        }
                    }
                    .navigationDestination(for: String.self) { id in
                        AwardsPrizeView(key: key, start: id) { dismiss() }
                    }
                    .refreshable {
                        await awards.refresh(force: true)
                        await friends.refresh(c, force: true)
                    }
                    .task(id: score) {
                        shareImage = nil
                        try? await Task.sleep(for: .milliseconds(600))
                        guard !Task.isCancelled, score.picked > 0 else { return }
                        shareImage = AwardsShare.render(AwardsShareFrame(ceremony: c) { AwardsPicksCard(ceremony: c, ballot: b) }, store: store)
                    }
                    .task { await friends.refresh(c) }
                    .sheet(isPresented: $showFriends) { AwardsFriendsView(key: c.key).environment(store) }
                    .navigationTitle(c.name)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .topBarLeading) {
                    if let img = shareImage {
                        ShareLink(item: img, preview: SharePreview(Text(awards.ceremony(key)?.name ?? ""), image: img)) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .accessibilityLabel("Share my picks")
                    }
                }
            }
        }
    }

    private func summary(_ c: Ceremony, _ s: BallotScore) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if s.known > 0 {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(s.right)").font(.system(size: 40, weight: .black, design: .rounded))
                    Text("/ \(s.known) right").font(.title3.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    if s.heart > 0 {
                        Text(verbatim: "♥ \(s.heart)").foregroundStyle(.pink).font(.headline.monospacedDigit())
                            .accessibilityLabel(String(localized: "\(s.heart) hearts won"))
                    }
                }
                Text(s.known < s.total ? String(localized: "\(s.total - s.known) prizes still to come.") : String(localized: "Every winner is in."))
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                Text("\(s.picked) of \(s.total) prizes picked").font(.headline)
                ProgressView(value: Double(s.picked), total: Double(max(1, s.total))).tint(AwardsLook.gold)
            }
            Text(c.locked ? String(localized: "Locked: the show has started.")
                 : String(localized: "In each prize, tap a nominee for who will win ●, the heart for who should ♥. Locks when the show starts: \(c.startDate.map { $0.formatted(date: .abbreviated, time: .shortened) } ?? "")."))
                .font(.footnote).foregroundStyle(.secondary)
            // The next prize without a pick
            if !c.locked, let next = c.categories.first(where: { awards.ballot(c)[$0.id]?.will == nil && $0.winner == nil }) {
                Button { path = [next.id] } label: {
                    Text(s.picked == 0 ? String(localized: "Start") : String(localized: "Continue: \(next.name)"))
                        .font(.headline).foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity).padding(.vertical, 10).padding(.horizontal, 12)
                        .background(AwardsLook.gold, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            Button { showFriends = true } label: {
                Label("Friends' picks and tournament", systemImage: "person.2.fill").font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
    }

    /// A prize on the overview: your picks, and how they did once the winner is known.
    private func prize(_ c: Ceremony, _ cat: AwardCategory, _ pick: AwardPick?) -> some View {
        let will = cat.nominees.first { $0.id == pick?.will }, should = cat.nominees.first { $0.id == pick?.should }
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(cat.name).font(.subheadline.weight(.semibold))
                if let will { Text(verbatim: "● " + will.title(c)).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                if let should { Text(verbatim: "♥ " + should.title(c)).font(.caption).foregroundStyle(.pink).lineLimit(1) }
                if will == nil && should == nil { Text(c.locked || cat.winner != nil ? String(localized: "No pick") : String(localized: "No pick yet")).font(.caption).foregroundStyle(.secondary) }
                if let w = cat.winner, w.id != will?.id {
                    Text(verbatim: "🏆 " + w.title(c)).font(.caption.weight(.semibold)).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            if let w = cat.winner, let will {
                Image(systemName: will.id == w.id ? "checkmark.circle.fill" : "xmark.circle")
                    .foregroundStyle(will.id == w.id ? .green : .secondary)
            } else if will != nil {
                Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(AwardsLook.gold)
            }
        }
    }
}

/// One prize at a time: its nominees, your two picks, then on to the next prize.
struct AwardsPrizeView: View {
    @Environment(\.dismiss) private var back
    @Environment(Store.self) private var store
    let key: String
    let close: () -> Void
    @State private var current: String

    private var awards: Awards { Awards.shared }

    init(key: String, start: String, close: @escaping () -> Void) {
        self.key = key
        self.close = close
        _current = State(initialValue: start)
    }

    var body: some View {
        Group {
            if let c = awards.ceremony(key), let i = c.categories.firstIndex(where: { $0.id == current }) {
                let cat = c.categories[i], pick = awards.ballot(c)[cat.id]
                let votes = AwardsFriends.shared.votes(c, cat)
                List {
                    Section {
                        ForEach(cat.nominees) { n in row(c, cat, n, pick, votes[n.id]) }
                    } header: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Prize \(i + 1) of \(c.categories.count)").font(.caption.weight(.semibold)).foregroundStyle(Color.secondary)
                            Text(cat.name).font(.title2.weight(.bold)).foregroundStyle(Color.primary)
                                .accessibilityAddTraits(.isHeader)
                            ProgressView(value: Double(i + 1), total: Double(c.categories.count)).tint(AwardsLook.gold)
                                .accessibilityHidden(true)
                        }
                        .textCase(nil)
                        .padding(.bottom, 8)
                    } footer: {
                        Text(c.locked ? String(localized: "Locked: the show has started.")
                                      : String(localized: "● who will win, ♥ who should."))
                    }
                }
                // A new list for each prize, so it starts at the top
                .id(cat.id)
                .safeAreaInset(edge: .bottom) { pager(c, i, picked: pick?.will != nil) }
                .navigationTitle(c.name)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { close() } } }
    }

    private func pager(_ c: Ceremony, _ i: Int, picked: Bool) -> some View {
        let last = i == c.categories.count - 1
        return HStack(spacing: 12) {
            Button { current = c.categories[i - 1].id } label: {
                Image(systemName: "chevron.left").font(.headline).frame(width: 48, height: 48)
                    .background(.regularMaterial, in: Circle())
            }
            .disabled(i == 0)
            .opacity(i == 0 ? 0.35 : 1)
            .accessibilityLabel("Previous prize")
            Button { if last { back() } else { current = c.categories[i + 1].id } } label: {
                Text(last ? String(localized: "See all my picks")
                     : picked || c.locked ? String(localized: "Next prize") : String(localized: "Skip"))
                    .font(.headline).foregroundStyle(picked || last ? AnyShapeStyle(.black) : AnyShapeStyle(.primary))
                    .frame(maxWidth: .infinity).frame(height: 48)
                    .background(picked || last ? AnyShapeStyle(AwardsLook.gold) : AnyShapeStyle(.regularMaterial), in: Capsule())
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20).padding(.vertical, 10)
    }

    private func row(_ c: Ceremony, _ cat: AwardCategory, _ n: Nominee, _ pick: AwardPick?,
                     _ votes: (will: [FriendBallot], should: [FriendBallot])?) -> some View {
        let will = pick?.will == n.id, should = pick?.should == n.id
        let f = c.film(n.film)
        return HStack(spacing: 12) {
            Button { awards.pickWill(c, cat, n) } label: {
                HStack(spacing: 12) {
                    Image(systemName: will ? "largecircle.fill.circle" : "circle")
                        .font(.title3).foregroundStyle(will ? AwardsLook.gold : .secondary)
                    let poster = PosterTile(title: f?.title ?? n.title(c), cat: .D, width: cat.namesPeople && n.faces != nil ? 22 : 36,
                                            url: f?.poster ?? f?.app.flatMap { store.index[$0]?.poster }, year: f?.year.map(String.init))
                    if cat.namesPeople, let face = n.faces?.first {
                        // A person: their face, the film's poster tucked at the corner
                        AwardFaceView(face: face, size: 44)
                            .overlay(alignment: .bottomTrailing) { poster.offset(x: 8, y: 6).shadow(radius: 2) }
                            .padding(.trailing, 6)
                    } else {
                        poster
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Text(n.title(c)).font(.subheadline.weight(will ? .bold : .regular)).lineLimit(2)
                            if n.won { Text(verbatim: "🏆").accessibilityLabel("Winner") }
                        }
                        if let sub = n.subtitle(c) { Text(sub).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                        // A film's producers, or the other people of a shared nomination
                        let more = Array((n.faces ?? []).dropFirst(cat.namesPeople ? 1 : 0))
                        if !more.isEmpty {
                            HStack(spacing: -6) {
                                ForEach(more, id: \.self) { AwardFaceView(face: $0, size: 22) }
                                Text(more.map(\.n).joined(separator: ", ")).font(.caption2).foregroundStyle(.secondary)
                                    .lineLimit(1).padding(.leading, 10)
                            }
                        }
                        // Friends who picked it
                        let others = (votes?.will ?? []).filter { !$0.isMe }
                        let hearts = (votes?.should ?? []).filter { !$0.isMe }
                        if !others.isEmpty || !hearts.isEmpty {
                            HStack(spacing: 3) {
                                if !others.isEmpty { Text(verbatim: "● " + others.map(\.animal).joined()).font(.caption2) }
                                if !hearts.isEmpty { Text(verbatim: "♥ " + hearts.map(\.animal).joined()).font(.caption2).foregroundStyle(.pink) }
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(c.locked)
            Button { awards.pickShould(c, cat, n) } label: {
                Image(systemName: should ? "heart.fill" : "heart").font(.title3)
                    .foregroundStyle(should ? .pink : .secondary.opacity(0.6))
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(.borderless)
            .disabled(c.locked)
            .accessibilityLabel(should ? String(localized: "Should win, picked") : String(localized: "Should win"))
        }
        .listRowBackground(n.won ? AwardsLook.gold.opacity(0.15) : nil)
        .accessibilityElement(children: .contain)
    }
}

/// Your picks on a share picture: the main prizes and the heart where it differs.
struct AwardsPicksCard: View {
    @Environment(Store.self) private var store
    let ceremony: Ceremony
    let ballot: Ballot

    var body: some View {
        let c = ceremony, s = c.score(ballot)
        let picked = c.categories.filter { ballot[$0.id]?.will != nil }.prefix(7)
        VStack(alignment: .leading, spacing: 10) {
            Text(s.known > 0 ? String(localized: "My score: \(s.right)/\(s.known)") : String(localized: "My picks"))
                .font(.system(size: 22, weight: .heavy, design: .serif))
                .frame(maxWidth: .infinity, alignment: .center)
            ForEach(Array(picked)) { cat in
                if let w = cat.nominees.first(where: { $0.id == ballot[cat.id]?.will }) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(cat.name).font(.system(size: 10, weight: .bold)).textCase(.uppercase).tracking(1).foregroundStyle(AwardsLook.gold)
                        HStack(spacing: 4) {
                            Text(w.title(c)).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                            if cat.winner != nil { Text(verbatim: cat.winner?.id == w.id ? "✅" : "❌").font(.system(size: 11)) }
                        }
                        if let h = cat.nominees.first(where: { $0.id == ballot[cat.id]?.should }), h.id != w.id {
                            Text(verbatim: "♥ " + h.title(c)).font(.system(size: 11)).foregroundStyle(.pink).lineLimit(1)
                        }
                    }
                }
            }
            if s.picked > picked.count {
                Text("and \(s.picked - picked.count) more").font(.caption).opacity(0.7).frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }
}

// MARK: - Friends: the tournament, and prize by prize

struct AwardsFriendsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Store.self) private var store
    let key: String
    @State private var mode = 0
    @State private var shareImage: Image?

    private var friends: AwardsFriends { AwardsFriends.shared }

    var body: some View {
        NavigationStack {
            Group {
                if let c = Awards.shared.ceremony(key) {
                    let rows = friends.tournament(c)
                    List {
                        Picker("", selection: $mode) {
                            Text("Tournament").tag(0)
                            Text("Prize by prize").tag(1)
                        }
                        .pickerStyle(.segmented)
                        .listRowBackground(Color.clear)
                        if rows.count < 2 {
                            Section {
                                Text("Add friends in Friends (👥 on the Films page) to compare your picks.")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        if let p = friends.problem { Section { Text(p).font(.footnote).foregroundStyle(.secondary) } }
                        if mode == 0 { tournament(c, rows) } else { compare(c) }
                        Section {
                            NavigationLink { TournamentsView(embedded: true) } label: {
                                Label("Private tournaments", systemImage: "trophy")
                            }
                        } footer: {
                            Text("Play this ballot against just the people you invite, friends or not.")
                        }
                    }
                    .refreshable { await friends.refresh(c, force: true) }
                    .task { await friends.refresh(c) }
                    .task(id: rows) {
                        shareImage = nil
                        try? await Task.sleep(for: .milliseconds(500))
                        guard !Task.isCancelled, rows.count > 1 else { return }
                        shareImage = AwardsShare.render(AwardsShareFrame(ceremony: c) { AwardsTournamentCard(ceremony: c, rows: rows) }, store: store)
                    }
                    .navigationTitle(String(localized: "Friends · \(c.name)"))
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .topBarLeading) {
                    if let img = shareImage {
                        ShareLink(item: img, preview: SharePreview(Text("Tournament"), image: img)) { Image(systemName: "square.and.arrow.up") }
                            .accessibilityLabel("Share the tournament")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func tournament(_ c: Ceremony, _ rows: [TournamentRow]) -> some View {
        Section {
            ForEach(rows) { r in
                HStack(spacing: 10) {
                    Text(r.rank == 1 && c.winnersKnown > 0 ? "🏆" : "\(r.rank)").font(.headline.monospacedDigit()).frame(width: 30)
                    Text(r.entry.animal).font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.entry.isMe && r.entry.name != String(localized: "You") ? String(localized: "\(r.entry.name) (you)") : r.entry.name).font(.headline)
                        let split = friends.splits(c, r.entry)
                        // No heart given at all: there's nothing for the head to agree with
                        let hearts = r.entry.ballot.values.contains { $0.should != nil }
                        Text(!hearts ? String(localized: "No hearts given")
                             : split > 1 ? String(localized: "Head and heart disagree on \(split) prizes")
                             : split == 1 ? String(localized: "Head and heart disagree on 1 prize") : String(localized: "Head and heart agree"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(c.winnersKnown > 0 ? "\(r.score.right)/\(r.score.known)" : "\(r.score.picked)/\(r.score.total)")
                            .font(.headline.monospacedDigit())
                        if r.score.heart > 0 {
                            Text(verbatim: "♥ \(r.score.heart)").font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(.pink)
                                .accessibilityLabel(String(localized: "\(r.score.heart) hearts won"))
                        }
                    }
                }
            }
        } header: {
            Text(c.winnersKnown > 0 ? String(localized: "Right picks") : String(localized: "Picks made"))
        } footer: {
            // Two friends on the same score: the one whose hearts were right goes first
            if c.winnersKnown > 0 { Text("Same score: the most hearts won goes first. Still level: same place.") }
        }
        // You and each friend: how often you picked the same winner
        let all = friends.everyone(c)
        if let me = all.first, all.count > 1 {
            Section("You and your friends") {
                ForEach(all.dropFirst()) { f in
                    let a = friends.agreement(c, me, f)
                    HStack {
                        Text(f.animal)
                        Text(f.name)
                        Spacer()
                        Text(a.both > 0 ? String(localized: "same winner \(a.same)/\(a.both)") : String(localized: "nothing to compare yet"))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func compare(_ c: Ceremony) -> some View {
        ForEach(c.categories) { cat in
            let votes = friends.votes(c, cat)
            let any = cat.nominees.contains { votes[$0.id] != nil }
            if any {
                Section(cat.name) {
                    // Who got votes, and the winner even if nobody saw it coming
                    ForEach(cat.nominees.filter { votes[$0.id] != nil || $0.won }) { n in
                        let v = votes[n.id] ?? (will: [], should: [])
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(n.title(c)).font(.subheadline.weight(.semibold))
                                if n.won { Text(verbatim: "🏆") }
                            }
                            if n.won && v.will.isEmpty && v.should.isEmpty {
                                Text("Nobody saw it coming").font(.caption).foregroundStyle(.secondary)
                            }
                            if !v.will.isEmpty {
                                Text(verbatim: "● " + v.will.map { $0.animal + " " + ($0.isMe ? String(localized: "you") : $0.name) }.joined(separator: ", "))
                                    .font(.caption)
                            }
                            if !v.should.isEmpty {
                                Text(verbatim: "♥ " + v.should.map { $0.animal + " " + ($0.isMe ? String(localized: "you") : $0.name) }.joined(separator: ", "))
                                    .font(.caption).foregroundStyle(.pink)
                            }
                        }
                    }
                }
            }
        }
    }
}

/// The tournament on a share picture.
struct AwardsTournamentCard: View {
    let ceremony: Ceremony
    let rows: [TournamentRow]
    var body: some View {
        let c = ceremony
        VStack(spacing: 10) {
            Text("Friends' tournament").font(.system(size: 22, weight: .heavy, design: .serif))
            ForEach(rows.prefix(8)) { r in
                HStack(spacing: 8) {
                    Text(r.rank == 1 && c.winnersKnown > 0 ? "🏆" : "\(r.rank)").font(.system(size: 15, weight: .bold)).frame(width: 26)
                    Text(r.entry.animal).font(.system(size: 22))
                    Text(r.entry.name).font(.system(size: 15, weight: r.entry.isMe ? .heavy : .semibold)).lineLimit(1)
                    Spacer()
                    Text(c.winnersKnown > 0 ? "\(r.score.right)/\(r.score.known)" : "\(r.score.picked)/\(r.score.total)")
                        .font(.system(size: 15, weight: .bold, design: .rounded)).monospacedDigit()
                }
            }
        }
    }
}

// MARK: - In the month and year stories

/// Your César (February) or Oscars (March), or both in the year: score, heart, rank among friends.
struct AwardsStoryPage: View {
    let period: StatsPeriod

    var body: some View {
        let played = Awards.shared.played(in: period.prefix)
        VStack(spacing: 14) {
            Spacer(minLength: 0)
            Text("Awards season").font(.system(size: 18, weight: .semibold)).textCase(.uppercase).tracking(3)
                .foregroundStyle(Color(hex: 0xFFD27A))
            ForEach(played) { c in block(c) }
            Spacer(minLength: 0)
        }
    }

    private func block(_ c: Ceremony) -> some View {
        let s = c.score(Awards.shared.ballot(c))
        let rows = AwardsFriends.shared.tournament(c)
        let me = rows.first { $0.entry.isMe }
        return VStack(spacing: 6) {
            HStack(spacing: 10) {
                AwardsStatuette(cesar: c.isCesar).frame(width: c.isCesar ? 26 : 14, height: 40)
                Text(c.name).font(.system(size: 22, weight: .heavy, design: .serif))
            }
            if s.known > 0 {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(s.right)").font(.system(size: 54, weight: .black, design: .rounded))
                    Text("/ \(s.known)").font(.system(size: 26, weight: .bold, design: .rounded)).opacity(0.7)
                }
                Text("winners guessed right").font(.system(size: 16, weight: .medium)).opacity(0.9).padding(.top, -8)
            } else {
                Text("\(s.picked) prizes picked").font(.system(size: 22, weight: .bold, design: .rounded))
            }
            HStack(spacing: 18) {
                if s.heart > 0 { Text("♥ \(s.heart)").font(.system(size: 18, weight: .bold)).foregroundStyle(.pink) }
                if let me, rows.count > 1 {
                    Text(me.rank == 1 ? String(localized: "🏆 1st of \(rows.count) friends") : String(localized: "\(me.rank)/\(rows.count) among friends"))
                        .font(.system(size: 16, weight: .semibold))
                }
            }
            if let best = c.categories.first(where: { $0.winner != nil && Awards.shared.ballot(c)[$0.id]?.will == $0.winner?.id }),
               let w = best.winner {
                Text(String(localized: "Called it: \(w.title(c)), \(best.name)")).font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 8)
    }
}

/// A nominee's face in a circle; their initials while it loads, or if there's no portrait.
struct AwardFaceView: View {
    let face: AwardFace
    var size: CGFloat = 40

    var body: some View {
        AsyncImage(url: face.p.flatMap(URL.init(string:))) { phase in
            if let img = phase.image {
                img.resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [AwardsLook.bronze, Color(hex: 0x3A2A12)], startPoint: .top, endPoint: .bottom)
                    Text(face.n.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined())
                        .font(.system(size: size * 0.36, weight: .bold)).foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(AwardsLook.gold.opacity(0.6), lineWidth: 1))
        .accessibilityHidden(true)
    }
}
