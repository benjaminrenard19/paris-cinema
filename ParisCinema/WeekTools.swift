import SwiftUI
import UIKit

// MARK: - Plan my week: your constraints, then the app fills the week with OTW films

/// What you told the app about the week.
struct WeekConstraints: Equatable {
    /// Films per day ("yyyy-MM-dd" → 0 not going, 1 a film, 2 a double, 3 a triple).
    var films: [String: Int] = [:]
    var weekdayFrom = "18:30"
    var weekendFrom = "14:00"
    /// The last session you'd start.
    var latest = "22:30"
    var myCinemasOnly = false
    /// Films you swapped out of the suggestion.
    var skipped: Set<String> = []
}

/// One film the app suggests for the week.
struct WeekProposal: Identifiable, Hashable {
    let film: Film
    let day: String
    let time: String
    let cinema: String
    let version: String?
    var id: String { film.id }
}

/// A session that fits the week's constraints.
struct WeekSlot {
    let cinema: String
    let session: Session
    let start: Date
    let end: Date
}

extension Store {
    /// The last day a film has a session in the data (from today).
    func lastShowingDay(_ id: String) -> String? {
        let today = D.today
        return (showtimes[id]?.cinemas ?? []).flatMap { ($0.times ?? [:]).keys }.filter { $0 >= today }.max()
    }

    /// OTW films that could go in the week (not seen, not already confirmed), the most pressing first:
    /// those leaving this week, then the best rated, then the oldest release.
    func weekCandidates(_ week: String, _ c: WeekConstraints) -> [Film] {
        let end = D.addDays(week, 6)
        return favouriteFilms
            .filter { seen[$0.id] == nil && plans[$0.id]?.ok != true && !c.skipped.contains($0.id) }
            .sorted { a, b in
                let la = lastShowingDay(a.id) ?? "9999", lb = lastShowingDay(b.id) ?? "9999"
                let ua = la <= end, ub = lb <= end
                if ua != ub { return ua }
                if ua, la != lb { return la < lb }
                let ra = a.average ?? 2.5, rb = b.average ?? 2.5
                if ra != rb { return ra > rb }
                return a.date < b.date
            }
    }

    /// A film's sessions that day that fit the constraints, in your version when there are some, earliest first.
    func weekSlots(_ id: String, day: String, _ c: WeekConstraints) -> [WeekSlot] {
        guard let list = showtimes[id]?.cinemas else { return [] }
        let wd = D.weekday(day)
        let from = (wd == 1 || wd == 7) ? c.weekendFrom : c.weekdayFrom
        var names: [String] = []
        for ci in list {
            guard let n = ci.name, !names.contains(n) else { continue }
            if c.myCinemasOnly, !myCinemas.isEmpty, !myCinemas.contains(where: { sameCinema($0, n) }) { continue }
            names.append(n)
        }
        var out: [WeekSlot] = []
        for n in names {
            for s in sessions(id, at: n, on: day) where s.time >= from && s.time <= c.latest {
                guard let start = D.stamp(day: day, time: s.time), let end = endOf(id, day: day, time: s.time, cinema: n) else { continue }
                out.append(WeekSlot(cinema: n, session: s, start: start, end: end))
            }
        }
        let pref = VersionPrefs.pref(for: index[id])
        if pref != "any", index[id]?.isFrench != true {
            let mine = out.filter { pref == "vo" ? $0.session.isOriginal : $0.session.version == "VF" }
            if !mine.isEmpty { out = mine }
        }
        return out.sorted { $0.start < $1.start }
    }

    /// Fills the chosen days: one film, a double or a triple (at the same cinema when possible),
    /// never on top of a confirmed plan. Also says how many other OTW films show that week.
    func planWeek(_ week: String, _ c: WeekConstraints) -> (picks: [WeekProposal], left: Int) {
        var pool = weekCandidates(week, c)
        var picks: [WeekProposal] = []
        let target = habits.usualTime ?? "20:00"
        let today = D.today
        for i in 0..<7 {
            let day = D.addDays(week, i)
            let want = c.films[day] ?? 0
            guard want > 0, day >= today, !pool.isEmpty else { continue }
            let chain = bestChain(day: day, want: want, pool: pool, c, target: target)
            picks += chain
            pool.removeAll { f in chain.contains { $0.film.id == f.id } }
        }
        let days = (0..<7).map { D.addDays(week, $0) }.filter { $0 >= today }
        let left = pool.filter { f in days.contains { !weekSlots(f.id, day: $0, c).isEmpty } }.count
        return (picks, left)
    }

    private func bestChain(day: String, want: Int, pool: [Film], _ c: WeekConstraints, target: String) -> [WeekProposal] {
        // Confirmed plans that day are taken
        let busy: [(Date, Date)] = plans.compactMap { k, p -> (Date, Date)? in
            guard p.d == day, p.ok == true, seen[k] == nil, let s = D.stamp(day: p.d, time: p.t),
                  let e = endOf(k, day: p.d, time: p.t, cinema: p.cn) else { return nil }
            return (s, e)
        }
        // Up to 10 minutes of overlap is fine: the next session starts with trailers.
        func free(_ x: WeekSlot, _ taken: [(Date, Date)]) -> Bool {
            !taken.contains { x.start.addingTimeInterval(600) < $0.1 && $0.0.addingTimeInterval(600) < x.end }
        }
        var slots: [String: [WeekSlot]] = [:]
        for f in pool { slots[f.id] = weekSlots(f.id, day: day, c) }

        var best: [WeekProposal] = []
        var bestScore = Int.max
        for (rank, starter) in pool.prefix(6).enumerated() {
            for first in slots[starter.id] ?? [] where free(first, busy) {
                var chain = [WeekProposal(film: starter, day: day, time: first.session.time, cinema: first.cinema, version: first.session.version)]
                var taken = busy + [(first.start, first.end)]
                var last = first
                while chain.count < want {
                    var next: (Film, WeekSlot)?
                    // Same cinema first (no travel), then another one with time to get there
                    search: for sameOnly in [true, false] {
                        for f in pool where !chain.contains(where: { $0.film.id == f.id }) {
                            for s in slots[f.id] ?? [] {
                                let same = s.cinema == last.cinema
                                guard same == sameOnly else { continue }
                                let gap = s.start.timeIntervalSince(last.end) / 60
                                let fits = same ? (gap >= -10 && gap <= 100) : (gap >= 30 && gap <= 120)
                                if fits, free(s, taken) { next = (f, s); break search }
                            }
                        }
                    }
                    guard let pair = next else { break }
                    let (f, s) = pair
                    chain.append(WeekProposal(film: f, day: day, time: s.session.time, cinema: s.cinema, version: s.session.version))
                    taken.append((s.start, s.end))
                    last = s
                }
                // More films first, then a start near your usual time (earlier for a double or a triple),
                // then the most pressing film.
                let ideal = Habits.minutes(target) - (chain.count - 1) * 150
                let score = (want - chain.count) * 10_000 + abs(Habits.minutes(first.session.time) - ideal) + rank * 60
                if score < bestScore { best = chain; bestScore = score }
            }
        }
        return best
    }
}

struct PlanMyWeekView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let week: String

    @AppStorage("planWeekdayFrom") private var weekdayFrom = "18:30"
    @AppStorage("planWeekendFrom") private var weekendFrom = "14:00"
    @AppStorage("planLatest") private var latest = "22:30"
    @AppStorage("planMyCinemas") private var myCinemasOnly = false
    @State private var films: [String: Int] = [:]
    @State private var skipped: Set<String> = []
    @State private var picks: [WeekProposal] = []
    @State private var left = 0
    @State private var ready = false

    private var days: [String] { (0..<7).map { D.addDays(week, $0) }.filter { $0 >= D.today } }

    private var constraints: WeekConstraints {
        WeekConstraints(films: films, weekdayFrom: weekdayFrom, weekendFrom: weekendFrom, latest: latest,
                        myCinemasOnly: myCinemasOnly, skipped: skipped)
    }

    var body: some View {
        NavigationStack {
            Form {
                if days.isEmpty {
                    Text("This week is over.").foregroundStyle(.secondary)
                } else if store.favouriteFilms.allSatisfy({ store.seen[$0.id] != nil }) {
                    Text("Add films to OTW first: the app plans your week with them.").foregroundStyle(.secondary)
                } else {
                    daysSection
                    timesSection
                    cinemasSection
                    resultSection
                }
            }
            .navigationTitle("Plan my week")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear(perform: setUp)
            .onChange(of: constraints) { _, _ in recompute() }
            .safeAreaInset(edge: .bottom) {
                if !picks.isEmpty {
                    Button {
                        for p in picks { store.planFilm(p.film, day: p.day, time: p.time, cinemaName: p.cinema) }
                        dismiss()
                    } label: {
                        Text(picks.count == 1 ? String(localized: "Add this film to my week")
                                              : String(localized: "Add these \(picks.count) films to my week"))
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.theme, in: Capsule())
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
                    .background(.bar)
                }
            }
        }
    }

    private var daysSection: some View {
        Section {
            ForEach(days, id: \.self) { d in
                HStack {
                    Text(D.fmtCap(d, "EEEE d")).frame(maxWidth: .infinity, alignment: .leading)
                    Picker(D.fmtCap(d, "EEEE d"), selection: Binding(get: { films[d] ?? 0 }, set: { films[d] = $0 })) {
                        Text("–").tag(0)
                        Text("1").tag(1)
                        Text("2").tag(2)
                        Text("3").tag(3)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 168)
                    .labelsHidden()
                }
            }
        } header: {
            Text("Which days, and how many films?")
        } footer: {
            Text("1 film, a double (2) or a triple (3), at the same cinema when the sessions follow each other.")
        }
    }

    private var timesSection: some View {
        Section("When") {
            DatePicker("Weekdays, not before", selection: timeBinding($weekdayFrom), displayedComponents: .hourAndMinute)
            DatePicker("Weekends, not before", selection: timeBinding($weekendFrom), displayedComponents: .hourAndMinute)
            DatePicker("Last session starts by", selection: timeBinding($latest), displayedComponents: .hourAndMinute)
        }
    }

    private var cinemasSection: some View {
        Section {
            Toggle("Only my cinemas", isOn: $myCinemasOnly).disabled(store.myCinemas.isEmpty)
        } footer: {
            if store.myCinemas.isEmpty {
                Text("Star cinemas in the Cinemas tab to keep to them.")
            } else {
                Text("Your version choices (VO, VF, animated films) apply too.")
            }
        }
    }

    @ViewBuilder
    private var resultSection: some View {
        Section {
            if !ready {
                ProgressView()
            } else if picks.isEmpty {
                Text(films.values.allSatisfy({ $0 == 0 })
                     ? String(localized: "Choose at least one day.")
                     : String(localized: "No OTW film fits these days and times. Try other days, later sessions or any cinema."))
                    .foregroundStyle(.secondary)
            }
            ForEach(picks) { p in
                HStack(spacing: 12) {
                    PosterTile(title: p.film.title, cat: p.film.category, width: 38, url: p.film.poster, year: p.film.year, orig: p.film.orig)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.film.title).font(.headline).lineLimit(2)
                        HStack(spacing: 6) {
                            Text("\(D.fmtCap(p.day, "EEE d")) · \(p.time)").font(.subheadline.weight(.semibold))
                            if let v = VersionPrefs.label(p.version) {
                                Text(v).font(.caption2.weight(.bold)).padding(.horizontal, 5).padding(.vertical, 1)
                                    .background(Color.theme.opacity(0.15), in: Capsule())
                            }
                        }
                        Text(p.cinema).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Button { skipped.insert(p.film.id) } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Another film")
                }
            }
        } header: {
            Text("Suggested")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                if !picks.isEmpty {
                    Text("↻ swaps a film for the next one in OTW. Films leaving soon come first, then the best rated.")
                }
                if left == 1 {
                    Text("1 other OTW film shows this week too.")
                } else if left > 1 {
                    Text("\(left) other OTW films show this week too.")
                }
                if !skipped.isEmpty {
                    Button("Bring back the films you swapped") { skipped.removeAll() }.font(.caption)
                }
            }
        }
    }

    private func setUp() {
        guard films.isEmpty else { return }
        // The days you usually go, else Friday and Saturday
        let usual = store.habits.weekdays.isEmpty ? [6, 7] : Array(store.habits.weekdays.prefix(2))
        for d in days { films[d] = usual.contains(D.weekday(d)) ? 1 : 0 }
        if films.values.allSatisfy({ $0 == 0 }), let last = days.last { films[last] = 1 }
        recompute()
    }

    private func recompute() {
        let r = store.planWeek(week, constraints)
        picks = r.picks
        left = r.left
        ready = true
    }

    private func timeBinding(_ s: Binding<String>) -> Binding<Date> {
        Binding(
            get: { D.stamp(day: D.today, time: s.wrappedValue) ?? Date() },
            set: { s.wrappedValue = D.stampString($0).time }
        )
    }
}

// MARK: - Invite someone for the week

/// "Would you join me at the cinema this week?", in three steps: which films, who's coming,
/// then the picture and message to send. One link opens a page with every film, its address,
/// an "I'm in" button per film for friends with the app and TestFlight for the others.
struct WeekInviteSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("userName") private var userName = ""
    let week: String
    /// Debug only: sessions to show instead of your plans.
    var demo: [(Film, Plan)]? = nil
    var startStep = 0
    /// One film instead of the week: no "Which films?" step, and the one-film picture.
    var single: (Film, Plan)? = nil

    @State private var step = 0
    @State private var chosen: Set<String> = []
    @State private var who: [String] = []
    @State private var posters: [String: UIImage] = [:]
    @State private var image: UIImage?
    @State private var sharing: ShareItems?
    @State private var sent = false

    private var weekPlans: [(Film, Plan)] {
        if let single { return [single] }
        if let demo { return demo }
        let end = D.addDays(week, 6)
        return store.plannedFilms
            .filter { $0.1.d >= week && $0.1.d <= end && $0.1.d >= D.today && store.seen[$0.0.id] == nil }
            .sorted { ($0.1.d + $0.1.t) < ($1.1.d + $1.1.t) }
    }

    private var selected: [(Film, Plan)] { weekPlans.filter { chosen.contains($0.0.id) } }

    private func address(_ p: Plan) -> String? {
        let a = p.ca ?? store.cinema(named: p.cn)?.address ?? ""
        return a.isEmpty ? nil : a
    }

    private func version(_ f: Film, _ p: Plan) -> String? { store.version(f.id, at: p.cn, day: p.d, time: p.t) }

    private var link: URL? {
        store.weekInviteLink(selected, from: userName)
    }

    private var firstStep: Int { single == nil ? 0 : 1 }

    private var message: String {
        var lines = [single == nil ? String(localized: "Would you join me at the cinema this week?")
                                   : String(localized: "Would you join me at the cinema?")]
        for (f, p) in selected {
            let v = VersionPrefs.label(version(f, p)).map { " (\($0))" } ?? ""
            lines.append("")
            let dot = single == nil ? "• " : "", pad = single == nil ? "  " : ""
            lines.append(dot + "\(D.fmtCap(p.d, "EEEE d MMMM")), \(p.t): \(f.title)\(v)")
            lines.append(pad + ([p.cn] + [address(p)].compactMap { $0 }).joined(separator: ", "))
        }
        if let link {
            lines.append("")
            lines.append(String(localized: "All the details, and say yes in one tap: \(link.absoluteString)"))
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        NavigationStack {
            Group {
                if weekPlans.isEmpty {
                    List { Text("Plan films this week first, then invite someone to come along.").foregroundStyle(.secondary) }
                } else if sent {
                    sentView
                } else {
                    List {
                        switch step {
                        case 0: filmsStep
                        case 1: whoStep
                        default: sendStep
                        }
                    }
                    .listSectionSpacing(.compact)
                    .contentMargins(.top, 4, for: .scrollContent)
                    .safeAreaInset(edge: .top, spacing: 0) {
                        StepDots(step: step - firstStep, count: 3 - firstStep).frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .safeAreaInset(edge: .bottom) { bottomBar }
                }
            }
            .navigationTitle(stepTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if step > firstStep && !sent {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { withAnimation(.snappy) { step -= 1 } } label: { Label("Back", systemImage: "chevron.left") }
                    }
                }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .task { await prepare() }
            .onChange(of: chosen) { _, _ in render() }
            .sheet(item: $sharing) { s in
                ActivitySheet(items: s.items) { completed in
                    sharing = nil
                    if completed { apply(); withAnimation(.snappy) { sent = true } }
                }
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
            }
        }
    }

    private var stepTitle: LocalizedStringKey {
        if sent { return "Invitation sent" }
        switch step {
        case 0: return "Which films?"
        case 1: return "Who's coming?"
        default: return "Send the invitation"
        }
    }

    // Step 1
    @ViewBuilder private var filmsStep: some View {
        Section {
            ForEach(weekPlans, id: \.0.id) { item in
                Button { toggle(item.0.id) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: chosen.contains(item.0.id) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(chosen.contains(item.0.id) ? Color.theme : .secondary)
                            .font(.title3)
                        PosterTile(title: item.0.title, cat: item.0.category, width: 34, url: item.0.poster, year: item.0.year, orig: item.0.orig)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.0.title).font(.headline).foregroundStyle(.primary).lineLimit(2)
                            Text("\(D.fmtCap(item.1.d, "EEE d")) · \(item.1.t) · \(item.1.cn)")
                                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            if item.1.ok != true {
                                Text("Provisional").font(.caption2.weight(.semibold)).foregroundStyle(.orange)
                            }
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen.contains(item.0.id) ? .isSelected : [])
            }
        } footer: {
            Text("Provisional films are confirmed once the invitation is sent.")
        }
    }

    // Step 2
    @ViewBuilder private var whoStep: some View {
        Section {
            CompanionPicker(selected: $who, title: "Who are you inviting?")
        } footer: {
            Text("Once the invitation is sent, they're ticked as coming on each film. You can skip this.")
        }
    }

    // Step 3
    @ViewBuilder private var sendStep: some View {
        Section {
            Group {
                if let image {
                    Image(uiImage: image).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else {
                    ProgressView().frame(height: 200)
                }
            }
            .frame(maxWidth: 260)
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
        }
        Section {
            Text(message).font(.footnote).foregroundStyle(.secondary).textSelection(.enabled)
        } header: {
            Text("Message")
        }
    }

    @ViewBuilder private var bottomBar: some View {
        VStack(spacing: 8) {
            if step < 2 {
                Button {
                    withAnimation(.snappy) { step += 1 }
                } label: {
                    Text(step == 1 && who.isEmpty ? "Skip" : "Next").font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(selected.isEmpty)
                if selected.isEmpty { Text("Choose at least one film.").font(.footnote).foregroundStyle(.secondary) }
            } else {
                Button {
                    if let image { sharing = ShareItems(items: [image, message]) }
                } label: {
                    Label("Send the invitation", systemImage: "paperplane.fill").font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(image == nil)
                Button { sharing = ShareItems(items: [message]) } label: {
                    Label("Send the text only", systemImage: "text.bubble").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 10)
        .background(.bar)
    }

    private var sentView: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 56)).foregroundStyle(.green)
            Text("Invitation sent").font(.title2.weight(.bold))
            Text(who.isEmpty ? String(localized: "Your films are confirmed.")
                 : String(localized: "Your films are confirmed, with \(ListFormatter.localizedString(byJoining: who)) coming."))
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            Button("Done") { dismiss() }.buttonStyle(.borderedProminent).padding(.top, 6)
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func toggle(_ id: String) {
        if chosen.contains(id) { chosen.remove(id) } else { chosen.insert(id) }
    }

    /// Once sent: confirms the chosen films and ticks the people invited on each.
    private func apply() {
        guard demo == nil else { return }
        for (f, p) in selected {
            if p.ok != true { store.confirmPlan(f.id) }
            if single != nil { store.setPlanCompanions(f.id, who); continue }
            guard !who.isEmpty else { continue }
            var w = store.plans[f.id]?.w ?? []
            for n in who where !w.contains(n) { w.append(n) }
            store.setPlanCompanions(f.id, w)
        }
    }

    @MainActor
    private func prepare() async {
        if step < firstStep { step = firstStep }
        if step == 0 && startStep > 0 { step = startStep }
        if let single, who.isEmpty { who = store.plans[single.0.id]?.w ?? single.1.w ?? [] }
        if chosen.isEmpty {
            // Confirmed films are chosen to begin with (all of them when none is confirmed yet)
            let ok = weekPlans.filter { $0.1.ok == true }.map { $0.0.id }
            chosen = Set(ok.isEmpty ? weekPlans.map { $0.0.id } : ok)
        }
        for (f, _) in weekPlans.prefix(6) where posters[f.id] == nil {
            if let img = await PosterCache.shared.image(f.poster) { posters[f.id] = img }
        }
        render()
    }

    @MainActor
    private func render() {
        if let (f, p) = single {
            let content = InviteCard(film: f, plan: p, address: address(p) ?? "", poster: posters[f.id], version: version(f, p),
                                     accent: Theme.shared.color, deep: Theme.shared.deep)
                .frame(width: InviteCard.size.width, height: InviteCard.size.height)
                .environment(\.colorScheme, .dark)
            let renderer = ImageRenderer(content: content)
            renderer.scale = 3
            image = renderer.uiImage
            return
        }
        let items = Array(selected.prefix(6)).map { (f, p) in WeekInviteCard.Item(film: f, plan: p, address: address(p)) }
        let content = WeekInviteCard(items: items, extra: max(0, selected.count - 6), posters: posters, range: D.weekRange(week),
                                     accent: Theme.shared.color, deep: Theme.shared.deep)
            .frame(width: 360, height: WeekInviteCard.height(items.count))
            .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        image = renderer.uiImage
    }
}

/// Three dots for the invitation's steps.
struct StepDots: View {
    let step: Int
    let count: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule().fill(i <= step ? Color.theme : Color.secondary.opacity(0.3))
                    .frame(width: i == step ? 22 : 8, height: 8)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(String(localized: "Step \(step + 1) of \(count)"))
    }
}

/// What to hand to the share sheet.
struct ShareItems: Identifiable {
    let id = UUID()
    let items: [Any]
}

/// The system share sheet, telling whether something was actually sent.
struct ActivitySheet: UIViewControllerRepresentable {
    let items: [Any]
    let done: (Bool) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        vc.completionWithItemsHandler = { _, completed, _, _ in done(completed) }
        return vc
    }

    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

/// The picture sent with a week invitation: its size follows the number of films
/// (one big poster, a list of 2 or 3, or two columns for 4 to 6).
struct WeekInviteCard: View {
    struct Item {
        let film: Film
        let plan: Plan
        let address: String?
    }

    let items: [Item]
    var extra = 0
    let posters: [String: UIImage]
    let range: String
    let accent: Color
    let deep: Color

    static func height(_ n: Int) -> CGFloat {
        switch n {
        case ...1: return 500
        case 2...3: return 116 + CGFloat(n) * 114 + 30
        default: return 110 + CGFloat((n + 1) / 2) * 226 + 30
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [accent, deep, .black], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cinema this week?")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                    Text(range).font(.system(size: 13, weight: .semibold)).opacity(0.85)
                }
                if items.count == 1, let item = items.first {
                    single(item)
                } else if items.count <= 3 {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in row(item) }
                } else {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)],
                              alignment: .leading, spacing: 14) {
                        ForEach(Array(items.enumerated()), id: \.offset) { _, item in cell(item) }
                    }
                }
                if extra > 0 {
                    Text("+ \(extra) more").font(.caption.weight(.semibold)).opacity(0.85)
                }
                Spacer(minLength: 0)
                Text("Sloth Cinema").font(.caption2.weight(.semibold)).opacity(0.7)
                    .frame(maxWidth: .infinity)
            }
            .padding(22)
        }
        .foregroundStyle(.white)
    }

    private func poster(_ item: Item, width: CGFloat) -> some View {
        Group {
            if let ui = posters[item.film.id] {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                PosterTile(title: item.film.title, cat: item.film.category, width: width, url: item.film.poster, year: item.film.year, orig: item.film.orig)
            }
        }
        .frame(width: width, height: width * 1.45)
        .clipShape(RoundedRectangle(cornerRadius: width * 0.1, style: .continuous))
    }

    private func when(_ item: Item) -> String { "\(D.fmtCap(item.plan.d, "EEE d")) · \(item.plan.t)" }

    private func single(_ item: Item) -> some View {
        VStack(spacing: 10) {
            poster(item, width: 170).shadow(color: .black.opacity(0.4), radius: 10, y: 4)
            Text(item.film.title).font(.system(size: 22, weight: .bold, design: .serif)).multilineTextAlignment(.center).lineLimit(2)
            Text(when(item)).font(.system(size: 20, weight: .black, design: .rounded))
            VStack(spacing: 2) {
                Text(item.plan.cn).font(.system(size: 14, weight: .semibold))
                if let a = item.address { Text("📍 " + a).font(.system(size: 12)).opacity(0.85) }
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    private func row(_ item: Item) -> some View {
        HStack(spacing: 12) {
            poster(item, width: 62)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.film.title).font(.system(size: 17, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(0.7)
                Text(when(item)).font(.system(size: 15, weight: .black, design: .rounded))
                Text(item.plan.cn).font(.system(size: 12, weight: .semibold)).opacity(0.9).lineLimit(1)
                if let a = item.address { Text("📍 " + a).font(.system(size: 11)).opacity(0.8).lineLimit(1).minimumScaleFactor(0.8) }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private func cell(_ item: Item) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            poster(item, width: 92)
            Text(item.film.title).font(.system(size: 14, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(0.7)
            Text(when(item)).font(.system(size: 13, weight: .black, design: .rounded))
            Text(item.plan.cn).font(.system(size: 11, weight: .semibold)).opacity(0.9).lineLimit(1)
            if let a = item.address { Text("📍 " + a).font(.system(size: 10)).opacity(0.8).lineLimit(2) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#if DEBUG
/// SLOTH_INVITE_DEMO=1: opens "Invite for the week" with a few real sessions of the coming days,
/// in memory only (nothing is planned), to check the invitation.
struct InviteDemo: ViewModifier {
    let store: Store
    @State private var items: [(Film, Plan)]?
    @State private var single = false

    func body(content: Content) -> some View {
        content
            .task {
                let mode = ProcessInfo.processInfo.environment["SLOTH_INVITE_DEMO"]
                guard mode == "1" || mode == "2" else { return }
                single = mode == "2"
                try? await Task.sleep(for: .seconds(2))
                var out: [(Film, Plan)] = []
                let n = Int(ProcessInfo.processInfo.environment["SLOTH_INVITE_COUNT"] ?? "") ?? 3
                for f in store.films where out.count < n {
                    guard f.poster != nil, let list = store.showtimes[f.id]?.cinemas else { continue }
                    let day = D.addDays(D.today, out.count + 1)
                    guard let c = list.first(where: { ($0.times?[day] ?? []).contains { $0 >= "19:00" } }),
                          let t = c.times?[day]?.first(where: { $0 >= "19:00" }), let name = c.name else { continue }
                    out.append((f, Plan(d: day, t: t, cn: name, ca: c.address, title: f.title, ok: out.count != 1)))
                }
                items = out
            }
            .sheet(isPresented: Binding(get: { items != nil }, set: { if !$0 { items = nil } })) {
                if single, let first = items?.first {
                    InviteSheet(filmId: first.0.id, demoPlan: first.1).environment(store).tint(Theme.shared.color)
                } else {
                WeekInviteSheet(week: D.today, demo: items,
                                startStep: Int(ProcessInfo.processInfo.environment["SLOTH_INVITE_STEP"] ?? "") ?? 0).environment(store).tint(Theme.shared.color)
                }
            }
    }
}

extension View {
    func inviteDemo(_ store: Store) -> some View { modifier(InviteDemo(store: store)) }
}
#endif
