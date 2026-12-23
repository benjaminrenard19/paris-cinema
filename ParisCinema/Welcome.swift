import SwiftUI

// MARK: - First launch: your name, your cinemas, how to sort the Films page

struct WelcomeView: View {
    @Environment(Store.self) private var store
    let onDone: () -> Void

    @AppStorage("userName") private var userName = ""
    @AppStorage("weekSort") private var sortRaw = WeekSort.standard.rawValue
    @AppStorage("filmsShow") private var showRaw = FilmsShow.recent.rawValue
    @State private var step = 0
    private let lastStep = 8
    @State private var name = ""
    @FocusState private var typing: Bool
    @State private var restoring = false
    @State private var restoreFailed: String?
    @State private var shownIcon: EventIcon?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                switch step {
                case 0: nameStep
                case 1: Form {
                    AnimalAndBirthdayFields()
                    Section {
                        CompanionPicker(selected: .constant([]), title: "Who do you usually go with?")
                    } footer: {
                        Text("Tick them when you mark a film as seen. Your stats and year review then name your best cinema buddy.")
                    }
                }
                case 2: FavouriteCinemasList(intro: String(localized: "Star the cinemas you go to. They come first everywhere, with their session times."))
                case 3: List { VersionQuestions() }
                case 4: ratingStep
                case 5: SeenSoFarPicker()
                case 6: List {
                    Section {
                        Text("The icon can change with the calendar. Tap an icon to see it larger, tick the groups you'd like. Leave them all unticked to keep the usual icon; you can change your mind in Settings › Colours and stage › App icon.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    IconGroupPicker(shown: $shownIcon)
                }
                .iconPreview($shownIcon)
                case 7: ScrollView { HomeSignQuestion().padding(24) }
                default: sortStep
                }
                Button {
                    next()
                } label: {
                    Text(step < lastStep ? String(localized: "Next") : String(localized: "Start"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.theme, in: Capsule())
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if step > 0 {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Back") { withAnimation { step -= 1 } }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Skip") { finish() }
                }
            }
            .onAppear { name = userName }
        }
    }

    private var title: String {
        switch step {
        case 0: return String(localized: "Welcome")
        case 1: return String(localized: "About you")
        case 2: return String(localized: "Your cinemas")
        case 3: return String(localized: "VO or VF?")
        case 4: return String(localized: "Your ratings")
        case 5: return String(localized: "Films you've seen")
        case 6: return String(localized: "Your app icon")
        case 7: return String(localized: "Your film signs")
        default: return String(localized: "Your Films page")
        }
    }

    private var nameStep: some View {
        ScrollView {
            VStack(spacing: 22) {
                StageHeader(name: name.trimmingCharacters(in: .whitespaces))
                    .padding(.top, 12)
                Text("What should we call you?")
                    .font(.title2.weight(.bold))
                TextField("Your first name", text: $name)
                    .textContentType(.givenName)
                    .submitLabel(.next)
                    .focused($typing)
                    .onSubmit { next() }
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 12)
                    .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                Text("Your name stays on this iPhone. It appears on the stage of the Films page and on your stats.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                if let o = store.cloudOffer {
                    VStack(spacing: 10) {
                        Label("Cloud backup found", systemImage: "icloud.and.arrow.down").font(.headline)
                        Text("\(o.date.formatted(date: .abbreviated, time: .omitted)) · \(o.films) films")
                            .font(.subheadline).foregroundStyle(.secondary)
                        HStack {
                            Button("Not now") { store.cloudOffer = nil }
                                .buttonStyle(.bordered)
                            Button("Restore") {
                                guard store.restoreCloudOffer() else { restoreFailed = store.message; return }
                                name = UserDefaults.standard.string(forKey: "userName") ?? ""
                                store.milestone = nil
                                onDone()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                }
                Button { typing = false; restoring = true } label: {
                    VStack(spacing: 2) {
                        Text("Already used Sloth Cinema?").foregroundStyle(.secondary)
                        Label("Restore from a backup", systemImage: "arrow.counterclockwise").fontWeight(.semibold)
                    }
                    .font(.subheadline)
                }
                .padding(.top, 8)
                if let m = restoreFailed {
                    Text(m).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 24)
        }
        .onAppear { typing = true }
        .task { await store.checkCloudOffer() }
        .sheet(isPresented: $restoring) {
            DocumentPicker(types: [.json, .plainText, .data], asCopy: true) { url in
                restoring = false
                guard store.restoreBackup(from: url) else { restoreFailed = store.message; return }
                // Your profile is back: straight into the app, no questions
                name = UserDefaults.standard.string(forKey: "userName") ?? ""
                store.milestone = nil
                onDone()
            }
            .ignoresSafeArea()
        }
    }

    private var ratingStep: some View {
        List {
            Section {
                RatingModeChoice()
            } header: {
                Text("How do you like to rate films?")
            } footer: {
                Text("You can change it any time in Settings.")
            }
        }
    }

    private var sortStep: some View {
        List {
            Section {
                ForEach(FilmsShow.allCases) { m in
                    Button { showRaw = m.rawValue } label: {
                        HStack {
                            Text(m.label).foregroundStyle(.primary)
                            Spacer()
                            if showRaw == m.rawValue { Image(systemName: "checkmark").foregroundStyle(Color.themeInk) }
                        }
                    }
                }
            } header: {
                Text("Films page shows")
            } footer: {
                Text("Also used for the weekly releases slideshow. One tap on Films changes it.")
            }
            Section {
                ForEach(WeekSort.visibleCases) { s in
                    Button { sortRaw = s.rawValue } label: {
                        HStack {
                            Text(s.label).foregroundStyle(.primary)
                            Spacer()
                            if sortRaw == s.rawValue { Image(systemName: "checkmark").foregroundStyle(Color.themeInk) }
                        }
                    }
                }
            } header: {
                Text("How should films be sorted?")
            } footer: {
                Text("You can change it any time with the ⇅ button at the top left of Films.")
            }
        }
    }

    private func next() {
        if step == 0 { userName = name.trimmingCharacters(in: .whitespaces) }
        if step < lastStep { withAnimation { step += 1 } } else { finish() }
    }

    private func finish() {
        if step == 0 { userName = name.trimmingCharacters(in: .whitespaces) }
        // Films ticked here are catching up, not new: no celebration on the way in.
        store.milestone = nil
        onDone()
    }
}

// MARK: - First launch: tick the films you've already seen

/// The films out this week, this month or this year: tap one to mark it as watched (🍿),
/// tap again to undo. Ticked films count as seen on their release day, without a rating;
/// a ticked film shows its date, one tap to change it.
struct SeenSoFarPicker: View {
    @Environment(Store.self) private var store
    @State private var period: Period = .month
    @State private var query = ""
    /// Ticks live here while you pick, so each tap shows at once; they're saved when you leave the step.
    @State private var picked: Set<String> = []
    @State private var before: Set<String> = []
    /// The day you saw each ticked film, when it isn't its release day.
    @State private var days: [String: String] = [:]

    enum Period: Int, CaseIterable, Identifiable {
        case week, month, year
        var id: Int { rawValue }
        var label: String {
            switch self {
            case .week: return String(localized: "This week")
            case .month: return String(localized: "This month")
            case .year: return String(localized: "This year")
            }
        }
    }

    private var films: [Film] {
        let today = D.today
        let from: String
        switch period {
        case .week: from = D.weekOf(today)
        case .month: from = String(today.prefix(7)) + "-01"
        case .year: from = String(today.prefix(4)) + "-01-01"
        }
        let q = query.folded
        return store.films
            .filter { $0.category != .E && $0.isFirstRelease && $0.date >= from && $0.date <= today }
            .filter { q.isEmpty || $0.title.folded.contains(q) || ($0.orig?.folded.contains(q) ?? false) }
            .sorted { $0.date != $1.date ? $0.date > $1.date : $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    var body: some View {
        let list = films
        let ticked = list.filter { picked.contains($0.id) }.count
        List {
            Section {
                Picker("Period", selection: $period) {
                    ForEach(Period.allCases) { p in Text(p.label).tag(p) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } footer: {
                Text("Tap the films you've already seen in the cinema to add them to your watched films. They count on their release day: tap the date to change it. You can rate them later.")
            }
            Section {
                if list.isEmpty {
                    Text(query.isEmpty ? String(localized: "No films out yet for this period.") : String(localized: "No film matches."))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(list) { f in row(f) }
                }
            } header: {
                Text(ticked == 0 ? String(localized: "\(list.count) films") : String(localized: "\(ticked) of \(list.count) seen"))
            }
        }
        .searchable(text: $query, prompt: "Search a film")
        .animation(.default, value: period)
        .onAppear {
            before = Set(store.seen.keys)
            picked = before
            for (id, e) in store.seen { days[id] = e.d }
        }
        .onDisappear(perform: save)
    }

    /// Writes the ticks: new ones count as seen on their release day, unticked ones are removed.
    private func save() {
        for id in picked.subtracting(before) {
            if let f = store.index[id] { store.setSeen(f, rating: 0, on: day(f)) }
        }
        for id in picked.intersection(before) {
            if let d = days[id], d != store.seen[id]?.d { store.setSeenDate(id, d) }
        }
        for id in before.subtracting(picked) { store.removeSeen(id) }
        before = picked
        // Catching up, not new films: no celebration for these.
        store.milestone = nil
    }

    /// The day a ticked film counts as seen: the one you chose, else its release day.
    private func day(_ f: Film) -> String { days[f.id] ?? min(f.date, D.today) }

    private func dayBinding(_ f: Film) -> Binding<Date> {
        Binding(get: { D.date(day(f)) ?? Date() }, set: { days[f.id] = D.str($0) })
    }

    private func row(_ f: Film) -> some View {
        let isSeen = picked.contains(f.id)
        return VStack(alignment: .leading, spacing: 6) {
            tickButton(f, isSeen: isSeen)
            if isSeen { seenOn(f) }
        }
    }

    /// Under a ticked film: when you saw it. Release day at first; tap the date to change it.
    private func seenOn(_ f: Film) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "calendar").foregroundStyle(.secondary)
            Text("Seen on").foregroundStyle(.secondary)
            DatePicker("Seen on", selection: dayBinding(f), in: ...Date(), displayedComponents: .date)
                .labelsHidden()
                .datePickerStyle(.compact)
            if days[f.id] != nil, days[f.id] != min(f.date, D.today) {
                Button("Release day") { days[f.id] = nil }
                    .font(.caption)
                    .buttonStyle(.borderless)
            }
        }
        .font(.caption)
        .padding(.leading, 56)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private func tickButton(_ f: Film, isSeen: Bool) -> some View {
        Button { toggle(f) } label: {
            HStack(spacing: 12) {
                PosterTile(title: f.title, cat: f.category, width: 44, url: f.poster, year: f.year, orig: f.orig)
                VStack(alignment: .leading, spacing: 3) {
                    Text(f.title).font(.body.weight(.semibold)).foregroundStyle(.primary).lineLimit(2)
                    Text([D.fmtCap(f.date, "EEE d MMM"), f.dir].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 8)
                Group {
                    if isSeen {
                        Text("🍿").font(.system(size: 28))
                    } else {
                        Image(systemName: "popcorn").font(.system(size: 22)).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 36, height: 36)
                .contentTransition(.opacity)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSeen ? .isSelected : [])
        .accessibilityHint(isSeen ? String(localized: "Seen. Tap to undo.") : String(localized: "Tap to mark as seen."))
    }

    private func toggle(_ f: Film) {
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(.snappy(duration: 0.2)) {
            if picked.contains(f.id) { picked.remove(f.id); days[f.id] = nil } else { picked.insert(f.id) }
        }
    }
}

// MARK: - Star your cinemas (first launch and My profile)

struct FavouriteCinemasList: View {
    @Environment(Store.self) private var store
    var intro: String? = nil
    @State private var query = ""

    private var filtered: [Cinema] {
        let q = query.folded
        let list = store.allCinemas.filter { q.isEmpty || $0.name.folded.contains(q) || $0.address.folded.contains(q) }
        return list.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        List {
            if let intro { Section { Text(intro).font(.subheadline).foregroundStyle(.secondary) } }
            let mine = store.myCinemas.compactMap { store.cinema(named: $0) }
            if !mine.isEmpty && query.isEmpty {
                Section("My cinemas") { ForEach(mine) { c in row(c) } }
            }
            ForEach(Cinema.types + ["Other"], id: \.self) { t in
                let list = filtered.filter { t == "Other" ? !Cinema.types.contains($0.type) : $0.type == t }
                if !list.isEmpty {
                    Section(LocalizedStringKey(t)) { ForEach(list) { c in row(c) } }
                }
            }
        }
        .searchable(text: $query, prompt: "Cinema or address")
    }

    private func row(_ c: Cinema) -> some View {
        Button { store.togglePreferred(c) } label: {
            HStack(spacing: 12) {
                Image(systemName: store.isPreferred(c.name) ? "star.fill" : "star")
                    .foregroundStyle(store.isPreferred(c.name) ? Color(hex: 0xE0A800) : Color.secondary)
                    .font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.name).foregroundStyle(.primary)
                    Text(c.address).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityAddTraits(store.isPreferred(c.name) ? .isSelected : [])
    }
}

// MARK: - My profile: name, cinemas, habits and all-time stats

struct ProfileView: View {
    @Environment(Store.self) private var store
    @AppStorage("userName") private var userName = ""
    @AppStorage("weekSort") private var sortRaw = WeekSort.standard.rawValue
    @AppStorage("filmsShow") private var showRaw = FilmsShow.recent.rawValue
    @AppStorage("hideSeen") private var hideSeen = true
    @AppStorage("animal") private var animal = Animal.sloth
    @AppStorage("birthday") private var birthday = ""
    @State private var scope = 0

    private var birthdayLabel: String { D.fmt("2024-" + birthday, "d MMMM") }
    @State private var year = D.cal.component(.year, from: Date())
    @State private var month = D.cal.component(.month, from: Date())
    @State private var story: StatsPeriod?

    private var period: StatsPeriod {
        switch scope {
        case 1: return .year(year)
        case 2: return .month(year, month)
        default: return .all
        }
    }

    private var years: [Int] {
        var ys = Set(store.seen.values.compactMap { Int($0.d.prefix(4)) })
        ys.insert(D.cal.component(.year, from: Date()))
        return ys.sorted(by: >)
    }

    var body: some View {
        Form {
            Section("You") {
                TextField("Your first name", text: $userName)
                    .textContentType(.givenName)
                NavigationLink {
                    FavouriteCinemasList()
                        .navigationTitle("My cinemas")
                } label: {
                    LabeledContent("My cinemas", value: store.myCinemas.isEmpty ? String(localized: "None yet") : "\(store.myCinemas.count)")
                }
                NavigationLink {
                    Form { AnimalAndBirthdayFields() }.navigationTitle("Your animal and birthday")
                } label: {
                    LabeledContent("Your animal and birthday", value: animal + (birthday.isEmpty ? "" : "  🎂 " + birthdayLabel))
                }
                NavigationLink {
                    CompanionsEditor().navigationTitle("People you go with")
                } label: {
                    LabeledContent("People you go with", value: store.companions.isEmpty ? String(localized: "None yet") : "\(store.companions.count)")
                }
                Picker("Films page shows", selection: $showRaw) {
                    ForEach(FilmsShow.allCases) { m in Text(m.label).tag(m.rawValue) }
                }
                Picker("Films page order", selection: $sortRaw) {
                    ForEach(WeekSort.visibleCases) { s in Text(s.label).tag(s.rawValue) }
                }
            }
            Section {
                Toggle("Hide films I've seen", isOn: $hideSeen)
            } footer: {
                Text("When on, films you've marked as watched leave the Films list, the search and the cinema pages, so you only see what's left to watch.")
            }
            Section {
                Text(store.habits.summary ?? String(localized: "Plan your films and mark them as watched: Sloth Cinema learns when and where you like to go, and suggests sessions to match."))
            } header: {
                Text("Your habits")
            }
            Section {
                Picker("Period", selection: $scope) {
                    Text("All time").tag(0)
                    Text("Yearly").tag(1)
                    Text("Monthly").tag(2)
                }
                .pickerStyle(.segmented)
                if scope >= 1 {
                    Picker("Year", selection: $year) {
                        ForEach(years, id: \.self) { y in Text(String(y)).tag(y) }
                    }
                }
                if scope == 2 {
                    Picker("Month", selection: $month) {
                        ForEach(1...12, id: \.self) { m in
                            Text(D.fmtCap(String(format: "2026-%02d-01", m), "LLLL")).tag(m)
                        }
                    }
                }
                Button { story = period } label: {
                    Label("Open as a story to share", systemImage: "rectangle.portrait.on.rectangle.portrait.angled")
                }
            } header: {
                Text("My stats")
            }
            StatsList(stats: store.stats(period))
        }
        .navigationTitle("My profile")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $story) { p in StoryView(period: p).environment(store) }
    }
}
