import SwiftUI
import EventKit
import EventKitUI

struct FilmDetailView: View {
    @Environment(Store.self) private var store
    @Environment(\.openURL) private var openURL
    let id: String

    @State private var watchedOn = Date()
    @AppStorage(RatingMode.key) private var ratingMode = RatingMode.overall.rawValue
    @State private var calendarEvent: CalendarDraft?
    @State private var alt: ArtworkHit?
    @State private var viewer: Film?
    @State private var showCalendar = false
    @State private var inviting = false

    @State private var clashAsk: ClashQuestion?

    var body: some View {
        if let f = store.index[id] {
            content(f)
        } else {
            ContentUnavailableView("Film not found", systemImage: "film", description: Text("It may have moved to another week. Update your films and try again."))
        }
    }

    @ViewBuilder
    private func content(_ f: Film) -> some View {
        List {
            Section { header(f) }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

            let online = store.homeById[f.id]?.rating   // IMDb's, or TMDB's when IMDb has none
            let noAllocine = f.press == nil && f.spect == nil
            Section {
                if noAllocine, let online {
                    onlineCard(online.source, online.score, votes: online.votes)
                } else {
                    ratingsCard(f)
                    if let online { onlineLine(online.source, online.score, votes: online.votes) }
                }
                CommunityLine(filmId: f.id)
            } header: {
                Text("Ratings")
            } footer: {
                if noAllocine, let online {
                    Text(online.source == "IMDb"
                         ? String(localized: "IMDb rating out of 10, from its viewers' votes (stars out of 5).")
                         : String(localized: "TMDB rating out of 10, from its users' votes (stars out of 5). IMDb has none for this film."))
                } else {
                    Text(noAllocine
                         ? String(localized: "No ratings on AlloCiné yet. They usually appear in the first days of release.")
                         : String(localized: "AlloCiné ratings out of 5: critics from press reviews, audience from spectators."))
                }
            }

            // Not in cinemas any more: the French platforms that have it, between the ratings and your film
            if !store.inCinemasNow(f) { WhereToWatchSection(film: f) }

            // Not scheduled yet: where and when it's showing comes first, just below the ratings
            if store.plans[f.id]?.ok != true && store.seen[f.id] == nil { cinemasSection(f) }

            Section("Your film") {
                // Out of cinemas, it can only go to OTW at home (a film already in OTW can still be taken out)
                if store.inCinemasNow(f) || store.isFav(f.id) {
                    Button { store.toggleFav(f) } label: {
                        Label(store.isFav(f.id) ? String(localized: "In your OTW (One To Watch)") : String(localized: "Add to OTW (One To Watch)"),
                              systemImage: store.isFav(f.id) ? "popcorn.fill" : "popcorn")
                    }
                }
                if !store.inCinemasNow(f) || store.isHomeWish(f.id) {
                    Button { store.toggleHomeWish(f) } label: {
                        Label(store.isHomeWish(f.id) ? String(localized: "In your OTW at home")
                              : store.seen[f.id] != nil ? String(localized: "Add to OTW at home, to watch again") : String(localized: "Add to OTW at home"),
                              systemImage: store.isHomeWish(f.id) ? "sofa.fill" : "sofa")
                    }
                }
                ratingRow(f)
                // Once rated: a few words for it, which come back in your recaps
                if (store.seen[f.id]?.value ?? 0) > 0 {
                    WordPicker(selected: Binding(get: { store.seen[f.id]?.k ?? [] }, set: { store.setWords(f.id, $0) }), filmId: f.id)
                }
                if store.seen[f.id] != nil {
                    CompanionPicker(selected: Binding(get: { store.seen[f.id]?.w ?? [] }, set: { store.setCompanions(f.id, $0) }))
                    Picker("Watched", selection: Binding(get: { store.atHome(f.id) }, set: { store.setAtHome(f.id, $0) })) {
                        Label("At the cinema", systemImage: "film").tag(false)
                        Label("At home", systemImage: "sofa").tag(true)
                    }
                    if !store.atHome(f.id) { SeenCinemaPicker(id: f.id) }
                    DatePicker((store.seen[f.id]?.ag ?? []).isEmpty ? "Watched on" : "First watched on", selection: seenDate(f), in: ...Date(), displayedComponents: .date)
                        .environment(\.timeZone, D.paris)
                    RewatchRows(film: f)
                    Button("Remove from watched", role: .destructive) { store.removeSeen(f.id) }
                } else {
                    DatePicker("Watched on", selection: $watchedOn, in: ...Date(), displayedComponents: .date)
                        .environment(\.timeZone, D.paris)
                    Button { store.setSeen(f, rating: 0, on: D.str(watchedOn)) } label: {
                        Label("Mark as watched", systemImage: "checkmark.circle")
                    }
                }
            }

            if store.isFav(f.id), store.seen[f.id] == nil, let p = store.plans[f.id] {
                planSection(f, p)
            }

            // Once a session is confirmed, the cinemas come after your plan
            if store.plans[f.id]?.ok == true || store.seen[f.id] != nil { cinemasSection(f) }

            if let syn = f.story, !syn.isEmpty {
                Section("Story") { Text(syn) }
            }

            VoicesSection(filmId: f.id)

            let cast = store.cast(of: f), directors = store.directors(of: f), producers = store.producers(of: f)
            Section {
                CreditRows(label: "Director", people: directors, role: .director, limit: 2)
                CreditRows(label: "Cast", people: cast, role: .actor)
                // Only the full credits know a producer's films: until they're downloaded, the row opens nothing
                CreditRows(label: "Produced by", people: producers, role: store.credits.isEmpty ? nil : .producer, limit: 3)
                companiesRow(f, producers)
                row("Genres", f.genreLine())
                row("Origin", store.originLine(f))
                row("Languages", f.languagesText)
                if let n = f.noteText, !n.isEmpty { row("Note", n) }
            } header: {
                Text("Credits")
            } footer: {
                if store.companies(of: f, besides: producers).contains(where: { $0.logo != nil }) { Text("Photos and logos: TMDB") }
                else if (cast + directors + producers).contains(where: { $0.face != nil }) { Text("Photos: TMDB") }
            }

            FilmFactsSection(filmId: f.id)

            Section {
                if let u = f.trailerURL {
                    Link(destination: u) {
                        Label(f.isFrench || f.category == .E ? String(localized: "Trailer") : String(localized: "Trailer in original version, French subtitles"), systemImage: "play.rectangle.fill")
                    }
                }
                if let u = f.allocineURL { Link(destination: u) { Label("Poster and reviews on AlloCiné", systemImage: "photo.on.rectangle") } }
                if let u = store.homeById[f.id]?.imdbURL { Link(destination: u) { Label("Ratings and reviews on IMDb", systemImage: "star.bubble") } }
                if store.inCinemasNow(f), let u = f.showtimesSearchURL { Link(destination: u) { Label("All showtimes in Paris", systemImage: "clock") } }
            } header: {
                Text("Watch")
            } footer: {
                if store.inCinemasNow(f) {
                    Text(String(localized: "Usually shown in \(NSLocalizedString(f.venueType, comment: "Cinema type").lowercased()) cinemas."))
                }
            }
        }
        .navigationTitle(f.title)
        .navigationBarTitleDisplayMode(.inline)
        .clashQuestion($clashAsk)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if store.inCinemasNow(f) || store.isFav(f.id) {
                    Button { store.toggleFav(f) } label: {
                        Image(systemName: store.isFav(f.id) ? "popcorn.fill" : "popcorn")
                    }
                    .accessibilityLabel(store.isFav(f.id) ? String(localized: "Remove from OTW") : String(localized: "Add to OTW (One To Watch)"))
                } else {
                    Button { store.toggleHomeWish(f) } label: {
                        Image(systemName: store.isHomeWish(f.id) ? "sofa.fill" : "sofa")
                    }
                    .accessibilityLabel(store.isHomeWish(f.id) ? String(localized: "Remove from OTW at home") : String(localized: "Add to OTW at home"))
                }
            }
        }
        .fullScreenCover(item: $viewer) { film in
            PosterViewer(film: film, posters: posters(film), minutes: alt?.minutes,
                         online: store.homeById[film.id]?.rating, yearOnly: store.isCatalogueOnly(film.id), origin: store.originLine(film))
        }
        .task(id: id) {
            if let film = store.index[id], film.poster == nil || film.duration == nil {
                alt = await Artwork.shared.lookup(film)
            }
        }
        .sheet(isPresented: $inviting) { InviteSheet(filmId: id).environment(store) }
        .sheet(item: $calendarEvent) { draft in
            EventEditor(draft: draft) { calendarEvent = nil }
                .ignoresSafeArea()
        }
    }

    /// The cinemas showing the film, with their sessions (or a note when it has left cinemas).
    @ViewBuilder
    private func cinemasSection(_ f: Film) -> some View {
        if store.isOld(f.id) || !store.inCinemasNow(f) {
            Section {
                Label((store.isCatalogueOnly(f.id)
                      ? String(localized: "Not in cinemas now. Released in \(f.year).")
                      : String(localized: "Not in cinemas now. Released \(D.fmt(f.date, "EEEE d MMMM yyyy")).")), systemImage: "film.stack")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        } else if store.seen[f.id] == nil {
            let showing = !store.cinemaListing(f.id).isEmpty
            if showing || !store.isFav(f.id) {
                Section {
                    if !store.isFav(f.id) {
                        Button { store.toggleFav(f) } label: {
                            Label("Add it to One To Watch (OTW) to see when the sessions are.", systemImage: "popcorn")
                        }
                    }
                    if showing { FilmCinemasList(film: f, ask: $clashAsk) }
                } header: {
                    if showing { Text("These cinemas have your wanted movie!") }
                } footer: {
                    if showing { Text("Your cinemas in gold. Tap a time to plan it.") }
                }
            }
        }
    }

    private func header(_ f: Film) -> some View {
        HStack(alignment: .top, spacing: 16) {
            PosterTile(title: f.title, cat: f.category, width: 110, url: f.poster ?? alt?.poster, year: f.year, orig: f.orig)
                .onTapGesture { viewer = f }
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("Show the poster full screen")
                .overlay(alignment: .topTrailing) {
                    let cinema = store.inCinemasNow(f) || store.isFav(f.id)
                    let on = cinema ? store.isFav(f.id) : store.isHomeWish(f.id)
                    Button { if cinema { store.toggleFav(f) } else { store.toggleHomeWish(f) } } label: {
                        Image(systemName: cinema ? (on ? "popcorn.fill" : "popcorn") : (on ? "sofa.fill" : "sofa"))
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(on ? Color(hex: 0xFFD23F) : Color.white)
                            .padding(7)
                            .background(.black.opacity(0.45), in: Circle())
                    }
                    .buttonStyle(.borderless)
                    .padding(5)
                    .accessibilityLabel(cinema
                        ? (on ? String(localized: "Remove from OTW") : String(localized: "Add to OTW (One To Watch)"))
                        : (on ? String(localized: "Remove from OTW at home") : String(localized: "Add to OTW at home")))
                }
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    CatBadge(cat: f.category)
                    if !f.isRepertory && !store.isCatalogueOnly(f.id) { Text(f.releaseSize.label).font(.caption).foregroundStyle(.secondary) }
                }
                Text(f.title).font(.title2.weight(.bold)).fixedSize(horizontal: false, vertical: true)
                if let o = f.orig, !o.isEmpty {
                    Text(f.category == .R ? o : String(localized: "Original: \(o)")).font(.subheadline).foregroundStyle(.secondary)
                }
                Text(f.isRepertory ? String(localized: "Showing again in Paris")
                     : store.isCatalogueOnly(f.id) ? String(localized: "Released in \(f.year)")
                     : String(localized: "In cinemas from \(D.fmt(f.date, "EEEE d MMMM yyyy"))"))
                    .font(.subheadline)
                if let line = facts(f) {
                    Text(line).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                }
                Text("Tap the poster for more").font(.caption2).foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 8)
    }

    private func ratingsCard(_ f: Film) -> some View {
        HStack(alignment: .top, spacing: 8) {
            ratingTile("Critics", "Press", f.press)
            Divider()
            ratingTile("Audience", "Spectators", f.spect)
            Divider()
            ratingTile("Average", "Both", f.average)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    /// A film AlloCiné hasn't rated: its IMDb (or TMDB) rating, out of 10, with stars out of 5.
    private func onlineCard(_ source: String, _ score: Double, votes: Int) -> some View {
        VStack(spacing: 4) {
            Text(verbatim: source).font(.subheadline.weight(.semibold))
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(String(format: "%.1f", locale: StoryText.locale, score)).font(.system(size: 30, weight: .bold, design: .rounded)).monospacedDigit()
                Text("/10").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            }
            RatingStars(value: score / 2, size: 11)
            Text(votes == 1 ? String(localized: "1 vote") : String(localized: "\(Self.votes(votes)) votes")).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "\(source): \(String(format: "%.1f", locale: StoryText.locale, score)) out of 10, \(votes == 1 ? String(localized: "1 vote") : String(localized: "\(Self.votes(votes)) votes"))"))
    }

    private func onlineLine(_ source: String, _ score: Double, votes: Int) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: source).font(.subheadline.weight(.semibold))
            RatingStars(value: score / 2, size: 10)
            Text(String(format: "%.1f/10", locale: StoryText.locale, score)).font(.subheadline.weight(.semibold)).monospacedDigit()
            Spacer()
            Text(votes == 1 ? String(localized: "1 vote") : String(localized: "\(Self.votes(votes)) votes")).font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    /// 565 799 → "566k", 1 257 809 → "1.3M"
    static func votes(_ n: Int) -> String {
        if n >= 1_000_000 { return String(format: "%.1fM", locale: StoryText.locale, Double(n) / 1_000_000) }
        if n >= 1_000 { return "\(Int((Double(n) / 1_000).rounded()))k" }
        return "\(n)"
    }

    private func ratingTile(_ title: String, _ subtitle: String, _ value: Double?) -> some View {
        VStack(spacing: 4) {
            Text(LocalizedStringKey(title)).font(.subheadline.weight(.semibold))
            Text(value.map { String(format: "%.1f", locale: StoryText.locale, $0) } ?? "–")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(value == nil ? Color.secondary : Color.primary)
                .monospacedDigit()
            RatingStars(value: value ?? 0, size: 11)
                .opacity(value == nil ? 0.35 : 1)
            Text(LocalizedStringKey(subtitle)).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(value.map { String(localized: "\(NSLocalizedString(title, comment: "")): \(String(format: "%.1f", locale: StoryText.locale, $0)) out of 5") }
                            ?? String(localized: "\(NSLocalizedString(title, comment: "")): no rating yet"))
    }

    @ViewBuilder
    private func ratingRow(_ f: Film) -> some View {
        let day = store.seen[f.id]?.d ?? D.str(watchedOn)
        if ratingMode == RatingMode.categories.rawValue {
            VStack(alignment: .leading, spacing: 6) {
                Text("Your rating")
                CategoryRatingPicker(parts: Binding(get: { store.seen[f.id]?.cr ?? [:] },
                                                    set: { parts in
                                                        store.setSeen(f, value: RatingPart.overall(parts), on: day)
                                                        store.setRatingParts(f.id, parts)
                                                    }),
                                     previous: store.seen[f.id]?.plainRating ?? 0)
            }
        } else {
            HStack {
                Text("Your rating")
                Spacer()
                // A new overall rating replaces the categories it was the average of.
                HalfStarPicker(value: Binding(get: { store.seen[f.id]?.value ?? 0 },
                                              set: { store.setSeen(f, value: $0, on: day); store.setRatingParts(f.id, [:]) }),
                               size: 22)
            }
        }
    }

    // MARK: Plan to watch: cinema, then day, then time

    @ViewBuilder
    private func planSection(_ f: Film, _ p: Plan) -> some View {
        let byDay = store.showtimes(for: f.id, at: p.cn)
        Section {
            NavigationLink {
                CinemaPickerView(film: f, selected: planCinema(f, p))
            } label: {
                LabeledContent {
                    HStack(spacing: 4) {
                        if store.isPreferred(p.cn) { Image(systemName: "star.fill").font(.caption).foregroundStyle(Color(hex: 0xE0A800)) }
                        Text(p.cn)
                    }
                } label: {
                    step(1, "Cinema")
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                step(2, "Day")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(nextDays, id: \.self) { day in
                            Button { setDay(f, p, day) } label: {
                                dayChip(day, selected: day == p.d, available: byDay[day] != nil)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Text(byDay.isEmpty
                     ? String(localized: "No showtimes known yet for this cinema. Pick any day, or check the calendar.")
                     : byDay[p.d] == nil && !store.timesKnown(at: p.cn, on: p.d)
                     ? String(localized: "This cinema's times for that day aren't known yet. A green dot means it shows the film that day.")
                     : String(localized: "A green dot means this cinema shows the film that day."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)

            DisclosureGroup("Calendar", isExpanded: $showCalendar) {
                DatePicker("Day", selection: planDay(f, p), in: Date()..., displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .environment(\.timeZone, D.paris)
            }

            VStack(alignment: .leading, spacing: 10) {
                step(3, "Time")
                let list = store.sessions(f.id, at: p.cn, on: p.d)
                if !list.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 66), spacing: 8)], alignment: .leading, spacing: 8) {
                        ForEach(list) { s in
                            Button { setTime(f, p, s.time) } label: {
                                TimeChip(time: s.time, selected: s.time == p.t, version: s.version,
                                         clash: !store.clashes(f.id, day: p.d, time: s.time, cinema: p.cn).isEmpty)
                            }
                                .buttonStyle(.plain)
                        }
                    }
                } else {
                    DatePicker("Time", selection: planTime(f, p), displayedComponents: .hourAndMinute)
                        .environment(\.timeZone, D.paris)
                }
            }
            .padding(.vertical, 4)

            if p.ok != true {
                Button { store.confirmPlan(f.id) } label: {
                    Label("Confirm this plan", systemImage: "checkmark.circle")
                }
            }
            Button { calendarEvent = draft(f, p) } label: {
                Label("Add to Apple Calendar", systemImage: "calendar.badge.plus")
            }
            if let u = googleURL(f, p) {
                Link(destination: u) { Label("Add to Google Calendar", systemImage: "calendar") }
            }
            if let c = store.cinema(named: p.cn), let u = c.directionsURL {
                Link(destination: u) { Label("Directions to \(c.name)", systemImage: "arrow.triangle.turn.up.right.diamond") }
            }
            CompanionPicker(selected: Binding(get: { store.plans[f.id]?.w ?? [] }, set: { store.setPlanCompanions(f.id, $0) }),
                            title: "Going with")
            Button { inviting = true } label: {
                Label("Invite someone", systemImage: "person.2.wave.2")
            }
        } header: {
            Text("Plan to watch")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                ClashWarning(clashes: store.clashes(f.id, day: p.d, time: p.t, cinema: p.cn))
                Text("\(D.fmt(p.d, "EEEE d MMMM")) at \(p.t), \(p.cn).")
                ExitTimeLine(id: f.id, day: p.d, time: p.t, cinema: p.cn)
                if p.ok == true {
                    Text(CalendarSync.shared.enabled
                         ? String(localized: "Saved to your calendar automatically. After the film you'll get a notification to say how it was.")
                         : String(localized: "After the film you'll get a notification to say how it was, or to pick another day."))
                } else {
                    Text("Provisional plan. Confirm it, or change the cinema, day or time, to get a notification after the film.")
                }
                if let when = D.when(store.showtimes[f.id]?.updatedAt) { Text("Showtimes checked \(when).") }
            }
        }

        let today = store.todayScreenings(f.id)
        if !today.rows.isEmpty {
            Section {
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 12) {
                    ForEach(today.rows, id: \.cinema) { row in
                        GridRow {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.cinema).font(.subheadline.weight(.semibold)).lineLimit(2)
                                if let c = store.cinema(named: row.cinema) {
                                    Text(c.address).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                                }
                            }
                            .frame(width: 120, alignment: .leading)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(row.sessions) { s in
                                        Button {
                                            store.updatePlan(f.id, Plan(d: D.today, t: s.time, cn: row.cinema,
                                                                        ca: store.cinema(named: row.cinema)?.address,
                                                                        title: f.title, fd: f.date))
                                        } label: {
                                            TimeChip(time: s.time, selected: p.d == D.today && p.t == s.time && p.cn == row.cinema, version: s.version)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text(today.mine ? String(localized: "Today at your cinemas") : String(localized: "Today in Paris"))
            } footer: {
                Text(today.mine ? String(localized: "Tap a time to plan it.") : String(localized: "Star your cinemas in the Cinemas tab to see only those here. Tap a time to plan it."))
            }
        }
    }

    private var nextDays: [String] { (0..<14).map { D.addDays(D.today, $0) } }

    private func step(_ n: Int, _ title: String) -> some View {
        HStack(spacing: 8) {
            Text("\(n)")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Color.theme, in: Circle())
            Text(LocalizedStringKey(title)).font(.subheadline.weight(.semibold))
        }
    }

    private func dayChip(_ day: String, selected: Bool, available: Bool) -> some View {
        VStack(spacing: 3) {
            Text(day == D.today ? String(localized: "Today") : D.fmt(day, "EEE")).font(.caption2)
            Text(D.fmt(day, "d")).font(.headline)
            Circle().fill(available ? Color.green : Color.clear).frame(width: 6, height: 6)
        }
        .frame(width: 50, height: 62)
        .background(selected ? Color.theme : Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .foregroundStyle(selected ? Color.white : Color.primary)
    }

    private func timeChip(_ t: String, selected: Bool) -> some View {
        Text(t)
            .font(.subheadline.weight(.semibold).monospacedDigit())
            .frame(minWidth: 58)
            .padding(.horizontal, 8).padding(.vertical, 8)
            .background(selected ? Color.theme : Color.theme.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            .foregroundStyle(selected ? Color.white : Color.themeInk)
    }

    private func setDay(_ f: Film, _ p: Plan, _ day: String) {
        var np = store.plans[f.id] ?? p
        np.d = day
        let all = store.sessions(f.id, at: np.cn, on: day)
        if !all.isEmpty && !all.contains(where: { $0.time == np.t }) {
            let pool = store.preferredPool(all, for: f.id).map { $0.time }
            np.t = Habits.closest(pool, to: store.habits.usualTime ?? "20:00") ?? pool[0]
        }
        store.updatePlan(f.id, np)
    }

    private func setTime(_ f: Film, _ p: Plan, _ t: String) {
        var np = store.plans[f.id] ?? p
        np.t = t
        store.updatePlan(f.id, np)
    }

    private func planDay(_ f: Film, _ p: Plan) -> Binding<Date> {
        Binding(get: { D.date(p.d) ?? Date() }, set: { setDay(f, p, D.str($0)) })
    }

    private func planTime(_ f: Film, _ p: Plan) -> Binding<Date> {
        Binding(get: { D.stamp(day: p.d, time: p.t) ?? Date() }, set: { setTime(f, p, D.stampString($0).time) })
    }

    private func facts(_ f: Film) -> String? {
        var parts: [String] = []
        if let d = f.durationText ?? alt?.minutes.map({ $0 >= 60 ? "\($0 / 60)h \(String(format: "%02d", $0 % 60))" : "\($0) min" }) { parts.append(d) }
        if let g = f.genreLine(limit: 2) { parts.append(g) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func posters(_ f: Film) -> [String] {
        var out: [String] = []
        for u in [f.poster, alt?.poster].compactMap({ $0 }) where !out.contains(u) { out.append(u) }
        return out
    }

    private func seenDate(_ f: Film) -> Binding<Date> {
        Binding(
            get: { store.seen[f.id].flatMap { D.date($0.d) } ?? Date() },
            set: { store.setSeenDate(f.id, D.str($0)) })
    }

    private func planDate(_ f: Film, _ p: Plan) -> Binding<Date> {
        Binding(
            get: { D.stamp(day: p.d, time: p.t) ?? Date() },
            set: { d in
                let s = D.stampString(d)
                var np = store.plans[f.id] ?? p
                np.d = s.day; np.t = s.time
                store.updatePlan(f.id, np)
            })
    }

    private func planCinema(_ f: Film, _ p: Plan) -> Binding<String> {
        Binding(
            get: { p.cn },
            set: { n in
                var np = store.plans[f.id] ?? p
                np.cn = n
                np.ca = store.cinema(named: n)?.address ?? np.ca
                store.updatePlan(f.id, np)
            })
    }

    private func address(_ p: Plan) -> String {
        let a = p.ca ?? store.cinema(named: p.cn)?.address ?? ""
        return a.isEmpty ? p.cn + ", Paris" : p.cn + ", " + a
    }

    private func notes(_ f: Film) -> String {
        var lines: [String] = []
        if let d = f.dir, !d.isEmpty { lines.append(String(localized: "Directed by \(d)")) }
        if let s = f.story, !s.isEmpty { lines.append(s) }
        if let u = f.showtimesSearchURL { lines.append(String(localized: "Showtimes: \(u.absoluteString)")) }
        return lines.joined(separator: "\n\n")
    }

    private func draft(_ f: Film, _ p: Plan) -> CalendarDraft {
        CalendarDraft(title: String(localized: "Cinema: \(f.title)"),
                      start: D.stamp(day: p.d, time: p.t) ?? Date(),
                      minutes: 150,
                      location: address(p),
                      notes: notes(f))
    }

    private func googleURL(_ f: Film, _ p: Plan) -> URL? {
        guard let start = D.stamp(day: p.d, time: p.t) else { return nil }
        let end = start.addingTimeInterval(150 * 60)
        return URL.with("https://calendar.google.com/calendar/render", [
            "action": "TEMPLATE",
            "text": String(localized: "Cinema: \(f.title)"),
            "dates": D.gcal(start) + "/" + D.gcal(end),
            "ctz": "Europe/Paris",
            "location": address(p),
            "details": notes(f),
        ])
    }

    /// The companies, below the people: nothing when the listing only repeats those people's names.
    @ViewBuilder
    private func companiesRow(_ f: Film, _ producers: [Credit]) -> some View {
        let studios = store.companies(of: f, besides: producers)
        if !studios.isEmpty {
            StudioRows(label: producers.isEmpty && store.studios.studios(of: f.id).isEmpty ? "Producers" : "Production companies", studios: studios)
        } else if f.prod == nil, producers.isEmpty, !f.isRepertory && !store.isOld(f.id) && !store.isCatalogueOnly(f.id) {
            row("Producers", String(localized: "Not listed on AlloCiné yet. They appear here as soon as it lists them."))
        }
    }

    private func row(_ label: String, _ value: String?) -> some View {
        Group {
            if let v = value, !v.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text(LocalizedStringKey(label)).font(.caption).foregroundStyle(.secondary)
                    Text(v)
                }
            }
        }
    }
}

// MARK: - Apple Calendar (system editor, no calendar permission needed on iOS 17+)

struct CalendarDraft: Identifiable {
    let id = UUID()
    let title: String
    let start: Date
    let minutes: Int
    let location: String
    let notes: String
}

struct EventEditor: UIViewControllerRepresentable {
    let draft: CalendarDraft
    let onDone: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onDone: onDone) }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        event.title = draft.title
        event.startDate = draft.start
        event.endDate = draft.start.addingTimeInterval(TimeInterval(draft.minutes * 60))
        event.timeZone = D.paris
        event.location = draft.location
        event.notes = draft.notes
        event.addAlarm(EKAlarm(relativeOffset: -2 * 3600))
        let vc = EKEventEditViewController()
        vc.eventStore = store
        vc.event = event
        vc.editViewDelegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: EKEventEditViewController, context: Context) {}

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let onDone: () -> Void
        init(onDone: @escaping () -> Void) { self.onDone = onDone }
        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            onDone()
        }
    }
}
