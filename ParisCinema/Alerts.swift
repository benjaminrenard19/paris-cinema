import SwiftUI
import UserNotifications
import BackgroundTasks

// MARK: - Weekly releases and "new film at a cinema you've finished"

enum AlertPrefs {
    static var releasesOn: Bool { UserDefaults.standard.object(forKey: "releasesOn") as? Bool ?? true }
    /// 1 = Sunday … 7 = Saturday. Tuesday by default.
    static var releasesDay: Int { UserDefaults.standard.object(forKey: "releasesDay") as? Int ?? 3 }
    /// Minutes after midnight. 20:00 by default.
    static var releasesTime: Int { UserDefaults.standard.object(forKey: "releasesTime") as? Int ?? 20 * 60 }
    static var cinemasOn: Bool { UserDefaults.standard.object(forKey: "doneCinemasOn") as? Bool ?? true }

    static let refreshTask = "com.benjaminrenard.pariscinema.refresh"

    /// What you hear about each of your cinemas: 0 nothing, 1 new films you haven't seen,
    /// 2 every change of programme (for cinemas that show one film at a time). Starred cinemas start at 1.
    static func cinemaMode(_ name: String) -> Int {
        (UserDefaults.standard.dictionary(forKey: "cinemaAlerts") as? [String: Int])?[name] ?? 1
    }

    static func setCinemaMode(_ name: String, _ mode: Int) {
        var all = UserDefaults.standard.dictionary(forKey: "cinemaAlerts") as? [String: Int] ?? [:]
        all[name] = mode
        UserDefaults.standard.set(all, forKey: "cinemaAlerts")
    }
}

extension Store {
    /// The week a releases notification is about: from Wednesday to Saturday the week that just
    /// started; from Sunday to Tuesday the one that starts next Wednesday.
    func releaseWeek(for date: Date) -> String {
        let day = D.str(date)
        let wd = D.weekday(day)
        let wednesday = D.weekOf(day)
        return wd >= 4 ? wednesday : D.addDays(wednesday, 7)
    }

    /// New films of a week, biggest releases first: first releases only (no event screenings,
    /// re-releases or classics back on screen).
    func releases(in week: String) -> [Film] {
        films(in: week).filter { $0.category != .E && $0.isFirstRelease }
    }

    /// Schedules the next four weekly notifications, each naming that week's films when known.
    func scheduleReleaseAlerts(ask: Bool = false) {
        guard AlertPrefs.releasesOn else {
            Notifier.shared.scheduleReleases([])
            return
        }
        var comps = DateComponents()
        comps.weekday = AlertPrefs.releasesDay
        comps.hour = AlertPrefs.releasesTime / 60
        comps.minute = AlertPrefs.releasesTime % 60
        var after = Date()
        var items: [ReleaseAlert] = []
        for _ in 0..<4 {
            guard let next = D.cal.nextDate(after: after, matching: comps, matchingPolicy: .nextTime) else { break }
            let week = releaseWeek(for: next)
            items.append(ReleaseAlert(week: week, date: next, titles: releases(in: week).map(\.title)))
            after = next
        }
        if ask { Notifier.shared.requestPermission() }
        Notifier.shared.scheduleReleases(items)
    }

    /// Cinemas where you've seen everything showing, with the films that were showing then.
    var doneCinemas: [String: [String]] {
        get { UserDefaults.standard.dictionary(forKey: "doneCinemas") as? [String: [String]] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "doneCinemas") }
    }

    /// True when a cinema has films showing and you've seen them all.
    func seenAll(at name: String) -> Bool {
        let showing = filmsShowing(at: name)
        return !showing.isEmpty && showing.allSatisfy { seen[$0.id] != nil }
    }

    /// Remembers the cinemas you've finished, and after new session times arrive, tells you
    /// when one of them shows a film you haven't seen. Only your cinemas, and others with
    /// at least three films, count, so a one-film cinema doesn't ping you.
    func updateDoneCinemas(notify: Bool) {
        var done = doneCinemas
        for c in allCinemas {
            let showing = filmsShowing(at: c.name)
            guard !showing.isEmpty else { continue }
            let unseen = showing.filter { seen[$0.id] == nil }
            if unseen.isEmpty {
                if isPreferred(c.name) || showing.count >= 3 { done[c.name] = showing.map(\.id) }
            } else if let was = done[c.name] {
                let fresh = unseen.filter { !was.contains($0.id) }
                let coveredByMine = isPreferred(c.name) && AlertPrefs.cinemaMode(c.name) > 0
                if notify, AlertPrefs.cinemasOn, !coveredByMine, let first = fresh.first {
                    let n = fresh.count - 1
                    let body = n == 0
                        ? String(localized: "\(first.title) is showing there, and you haven't seen it yet.")
                        : String(localized: "\(first.title) and \(n) more you haven't seen are showing there.")
                    Notifier.shared.notifyNow(id: "cinema-" + c.name,
                                              title: String(localized: "New at \(c.name)"),
                                              body: body,
                                              info: ["type": "cinema", "cinema": c.name])
                }
                done[c.name] = nil
            }
        }
        doneCinemas = done
    }

    /// Films seen showing at each of your cinemas, with the last day they were (kept 30 days).
    var cinemaKnown: [String: [String: String]] {
        get { UserDefaults.standard.dictionary(forKey: "cinemaKnown") as? [String: [String: String]] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "cinemaKnown") }
    }

    /// After new session times arrive: tells you about new films at your cinemas, as set in Settings
    /// (new films you haven't seen, or every change). A cinema just starred is only remembered.
    func updateCinemaAlerts(notify: Bool) {
        var known = cinemaKnown
        let today = D.today
        let cutoff = D.addDays(today, -30)
        for name in myCinemas {
            let showing = filmsShowing(at: name)
            guard !showing.isEmpty else { continue }
            let isNew = known[name] == nil
            var k = (known[name] ?? [:]).filter { $0.value >= cutoff }
            let fresh = showing.filter { k[$0.id] == nil }
            let mode = AlertPrefs.cinemaMode(name)
            if notify, !isNew, mode > 0 {
                let list = mode == 1 ? fresh.filter { seen[$0.id] == nil } : fresh
                if let f = list.first {
                    let day = D.fmt(nextSessions(f.id, at: name)?.day ?? today, "EEEE d MMMM")
                    let n = list.count - 1
                    let title = mode == 1 ? String(localized: "New at \(name)") : String(localized: "Programme change at \(name)")
                    let body: String
                    if n > 0 {
                        body = mode == 1 ? String(localized: "\(f.title) and \(n) more you haven't seen, from \(day).")
                                         : String(localized: "\(f.title) and \(n) other films, from \(day).")
                    } else if mode == 1 || seen[f.id] == nil {
                        body = String(localized: "\(f.title) from \(day). You haven't seen it yet.")
                    } else {
                        body = String(localized: "\(f.title) from \(day). You've seen it.")
                    }
                    Notifier.shared.notifyNow(id: "mine-" + name, title: title, body: body,
                                              info: ["type": "cinema", "cinema": name])
                }
            }
            for f in showing { k[f.id] = today }
            known[name] = k
        }
        cinemaKnown = known.filter { myCinemas.contains($0.key) }
    }

    /// Runs when iOS wakes the app in the background: new times, then the alerts that depend on them.
    func backgroundRefresh() async {
        await refreshFromFeed(force: true)
        // A friend may have finished your quiz or added you
        FriendsHub.shared.store = self
        await FriendsHub.shared.checkMail()
        scheduleBackgroundRefresh()
    }

    /// Asks iOS to wake the app in a few hours to check for new times.
    nonisolated func scheduleBackgroundRefresh() {
        let req = BGAppRefreshTaskRequest(identifier: AlertPrefs.refreshTask)
        req.earliestBeginDate = Date(timeIntervalSinceNow: 4 * 3600)
        try? BGTaskScheduler.shared.submit(req)
    }

    /// What a tap on a notification opens. Whatever screen is up (a sheet, a story, a film) is closed
    /// first: SwiftUI can't show a new one on top of it, so the tap would otherwise do nothing.
    func handle(_ tap: NotificationTap) {
        if tap.action == "MARK_SEEN" { open(tap); return }   // a button, nothing to show
        closeScreens { self.open(tap) }
    }

    /// Closes whatever is shown over the main screen (sheets, covers, alerts), then runs `then`.
    /// Used before showing something from outside the app: a notification tap or a link.
    func closeScreens(then: @escaping @MainActor () -> Void) {
        let root = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }.first
        guard let root, root.presentedViewController != nil else { then(); return }
        root.dismiss(animated: true) {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(150))   // let SwiftUI clear the closed sheet's state
                then()
            }
        }
    }

    private func open(_ tap: NotificationTap) {
        switch tap.type {
        case "releases":
            releasesWeek = EditTarget(id: tap.value.isEmpty ? releaseWeek(for: Date()) : tap.value)
        case "cinema":
            if !tap.value.isEmpty { openCinema = EditTarget(id: tap.value) }
        case "guess":
            openGuess = EditTarget(id: tap.value.isEmpty ? D.today : tap.value)
        case "friends":
            showFriends = true
        case "duo":
            // A race you're in that's on: that day's film, where it shows live. Otherwise the game's own screen
            // (who's in while it's being decided, the shared board of a game together).
            // A pushed invitation can arrive before the app has read its mailbox: read it, then open.
            let id = tap.value
            Task { @MainActor [self] in
                for attempt in 0..<12 {
                    if let ref = FilmDuos.shared.duos.first(where: { $0.id == id }) {
                        if !ref.isTeam && FilmDuos.shared.playing(ref) { openGuess = EditTarget(id: ref.day); return }
                        if openGuess != nil {
                            // The film of the day is on screen (it covers everything): close it first
                            openGuess = nil
                            try? await Task.sleep(for: .milliseconds(700))
                        }
                        openDuo = EditTarget(id: ref.id)
                        return
                    }
                    if attempt % 2 == 0 { await FriendsHub.shared.checkMail() }
                    try? await Task.sleep(for: .milliseconds(500))
                }
                openGuess = EditTarget(id: D.today)
            }
        case "awards":
            openAwards = EditTarget(id: tap.value)
        case "tournaments":
            openTournaments = EditTarget(id: tap.value)
        default:
            if tap.action == "MARK_SEEN" { markSeenFromInbox(tap.film); return }
            if !tap.film.isEmpty { openCheckIn(tap.film, action: tap.action) }
        }
    }
}

struct ReleaseAlert {
    let week: String
    let date: Date
    let titles: [String]
}

// MARK: - The week's releases, one poster at a time

struct ReleasesSlideshowView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let week: String
    @State private var open: EditTarget?

    /// Same order as the Films page; older films only when it shows everything.
    private var films: [Film] {
        WeekSort.current.apply(store.releases(in: week).filter { FilmsShow.current == .all || !$0.isRepertory })
    }

    var body: some View {
        let list = films
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if list.isEmpty {
                    ContentUnavailableView("No releases yet", systemImage: "film",
                                           description: Text("The films out on \(D.fmt(week, "EEEE d MMMM")) arrive on Tuesday evening."))
                        .foregroundStyle(.white)
                } else {
                    FilmSlides(films: list, paused: open != nil) { open = EditTarget(id: $0) }
                }
            }
            .navigationTitle(String(localized: "Out \(D.fmt(week, "EEEE d MMMM"))"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Later") { dismiss() }
                }
            }
            .sheet(item: $open) { t in
                NavigationStack {
                    FilmDetailView(id: t.id)
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Back to the slideshow") { open = nil } } }
                }
                .environment(store)
            }
        }
        .onAppear { UserDefaults.standard.set(week, forKey: "releasesSeenWeek") }
    }
}

/// Films one after another, like stories: each for a few seconds, tap the poster to pause,
/// scroll down for the story and the cinemas. Used for the week's releases and for One To Watch.
struct FilmSlides: View {
    @Environment(Store.self) private var store
    let films: [Film]
    /// Stops the show while something else is on top (a film's page).
    var paused = false
    let onOpen: (String) -> Void

    @State private var page = 0
    @State private var playing = true
    @State private var runStart = Date()     // when the current run on this page started
    @State private var doneBefore: TimeInterval = 0   // time already spent on `donePage` before a pause
    @State private var donePage = -1
    @State private var held = false          // finger held on the poster: paused until released
    @State private var pressing = false
    @State private var moved = false         // the finger moved: a swipe or a scroll, not a tap
    @State private var touchID: UUID?
    @State private var heldWasPlaying = false
    static let seconds: TimeInterval = 2
    static let holdDelay: TimeInterval = 0.3

    private var spent: TimeInterval { donePage == page ? doneBefore : 0 }

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $page) {
                ForEach(Array(films.enumerated()), id: \.element.id) { i, f in
                    slide(f).tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            VStack(alignment: .trailing, spacing: 6) {
                SlideProgress(count: films.count, page: page, playing: playing && !paused, runStart: runStart, spent: spent,
                              seconds: Self.seconds)
                HStack(spacing: 10) {
                    Text("\(min(page + 1, films.count)) / \(films.count)")
                        .font(.caption.monospacedDigit()).foregroundStyle(.white.opacity(0.7))
                    Button { togglePlay() } label: {
                        Image(systemName: playing ? "pause.fill" : "play.fill")
                            .font(.caption.weight(.bold))
                            .frame(width: 30, height: 30)
                            .background(.white.opacity(0.15), in: Circle())
                            .foregroundStyle(.white)
                    }
                    .accessibilityLabel(playing ? String(localized: "Pause") : String(localized: "Play"))
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 4)
        }
        .background(Color.black)
        .onChange(of: films.count) { _, n in if page >= n { page = max(0, n - 1) } }
        .task(id: "\(page)-\(playing)-\(paused)") {
            // Wait for the rest of this film's time, then move on.
            guard playing, !paused, !films.isEmpty else { return }
            runStart = Date()
            let rest = max(0.3, Self.seconds - spent)
            try? await Task.sleep(nanoseconds: UInt64(rest * 1_000_000_000))
            guard !Task.isCancelled else { return }
            if page + 1 < films.count {
                withAnimation(.easeInOut(duration: 0.4)) { page += 1 }
            } else {
                donePage = page
                doneBefore = Self.seconds
                playing = false
            }
        }
    }

    private func togglePlay() {
        if playing { pause() } else {
            if page + 1 >= films.count && spent >= Self.seconds { page = 0; donePage = -1 }
            playing = true
        }
    }

    private func pause() {
        guard playing else { return }
        doneBefore = min(Self.seconds, spent + Date().timeIntervalSince(runStart))
        donePage = page
        playing = false
    }

    private func next() {
        guard page + 1 < films.count else { return }
        withAnimation(.easeInOut(duration: 0.3)) { page += 1 }
    }

    private func previous() {
        guard page > 0 else { return }
        withAnimation(.easeInOut(duration: 0.3)) { page -= 1 }
    }

    /// A finger on the screen: after a short wait without moving, the show stops on this film.
    private func touchChanged(_ v: DragGesture.Value) {
        if !pressing {
            pressing = true
            moved = false
            let touch = UUID()
            touchID = touch
            Task {
                try? await Task.sleep(nanoseconds: UInt64(Self.holdDelay * 1_000_000_000))
                guard pressing, touchID == touch, !moved else { return }
                if playing { pause(); heldWasPlaying = true } else { heldWasPlaying = false }
                held = true
            }
        }
        if hypot(v.translation.width, v.translation.height) > 10 { moved = true }
    }

    /// Letting go: after a hold the show starts again; a quick tap goes to the next film on the
    /// right half of the screen, the one before on the left; a sideways swipe does the same, a scroll nothing.
    private func touchEnded(_ v: DragGesture.Value, width: CGFloat) {
        pressing = false
        touchID = nil
        if held {
            held = false
            if heldWasPlaying { playing = true }
            return
        }
        let t = v.translation
        if moved || hypot(t.width, t.height) > 10 {
            // A clear sideways swipe still changes film, as on the rest of the slide.
            if abs(t.width) > 50 && abs(t.width) > abs(t.height) { if t.width < 0 { next() } else { previous() } }
            return
        }
        if v.startLocation.x >= width / 2 { next() } else { previous() }
    }

    private func slide(_ f: Film) -> some View {
        let gold = Color(hex: 0xE0A800)
        let cinemas = store.cinemaListing(f.id)
        return ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 14) {
                PosterTile(title: f.title, cat: f.category, width: 230, url: f.poster, year: f.year, orig: f.orig)
                    .shadow(color: f.category.color.opacity(0.5), radius: 24, y: 8)
                    .overlay {
                        if !playing {
                            Image(systemName: "pause.circle.fill")
                                .font(.system(size: 54))
                                .foregroundStyle(.white.opacity(0.9))
                                .shadow(radius: 8)
                        }
                    }
                    .padding(.top, 22)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel(f.title)
                    .accessibilityHint(String(localized: "Hold to stay on this film"))
                    .accessibilityAction(named: Text("Next film")) { next() }
                    .accessibilityAction(named: Text("Previous film")) { previous() }
                VStack(spacing: 6) {
                    Text(f.title).font(.title2.weight(.bold)).multilineTextAlignment(.center)
                    if !f.genres.isEmpty {
                        Text(f.genres.prefix(3).map { Film.genreLabel($0) }.joined(separator: " · "))
                            .font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                    }
                    if let p = store.plans[f.id], store.seen[f.id] == nil {
                        Label("\(D.fmtCap(p.d, "EEE d MMM")) · \(p.t) · \(p.cn)", systemImage: "calendar")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Color(hex: 0xFFD23F))
                    }
                    Text([D.fmtCap(f.date, "EEEE d MMMM"), f.durationText, f.dir].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.subheadline).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
                    CatBadge(cat: f.category)
                    SlideRatings(film: f).padding(.top, 4)
                    Text(playing ? String(localized: "Tap the right of the screen for the next film, the left for the one before · hold to stay")
                                 : String(localized: "Paused · ▶ at the top to play again"))
                        .font(.caption2).foregroundStyle(.white.opacity(0.5)).padding(.top, 2)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                }
                .frame(maxWidth: .infinity)
                // Across the whole screen: right half for the next film, left half for the one before,
                // and holding stays on this one.
                // One touch handler for all three, so a hold is never mistaken for a tap.
                .overlay {
                    GeometryReader { g in
                        Color.clear.contentShape(Rectangle())
                            .simultaneousGesture(
                                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                                    .onChanged { v in touchChanged(v) }
                                    .onEnded { v in touchEnded(v, width: g.size.width) }
                            )
                    }
                    .accessibilityHidden(true)
                }
                HStack(spacing: 12) {
                    Button { store.toggleFav(f) } label: {
                        Label(store.isFav(f.id) ? "In OTW" : "Add to OTW", systemImage: store.isFav(f.id) ? "popcorn.fill" : "popcorn")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(gold.opacity(store.isFav(f.id) ? 1 : 0.25), in: Capsule())
                            .foregroundStyle(store.isFav(f.id) ? .black : gold)
                    }
                    Button { pause(); onOpen(f.id) } label: {
                        Label("More", systemImage: "info.circle")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(.white.opacity(0.15), in: Capsule())
                            .foregroundStyle(.white)
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 24)
                // Below: the story and where it's on, your cinemas in bold gold.
                VStack(alignment: .leading, spacing: 14) {
                    if let syn = f.story, !syn.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Story").font(.caption.weight(.semibold)).textCase(.uppercase).foregroundStyle(.white.opacity(0.5))
                            Text(syn).font(.callout).foregroundStyle(.white.opacity(0.9))
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Cinemas").font(.caption.weight(.semibold)).textCase(.uppercase).foregroundStyle(.white.opacity(0.5))
                        if cinemas.isEmpty {
                            Text("No sessions known yet. They usually arrive the day before release.")
                                .font(.callout).foregroundStyle(.white.opacity(0.7))
                        } else {
                            ForEach(cinemas.prefix(12)) { r in
                                HStack(alignment: .firstTextBaseline, spacing: 6) {
                                    if r.mine { Image(systemName: "star.fill").font(.caption2).foregroundStyle(gold) }
                                    Text(r.cinema)
                                        .font(.callout.weight(r.mine ? .bold : .regular))
                                        .foregroundStyle(r.mine ? gold : .white.opacity(0.9))
                                    Spacer(minLength: 8)
                                    Text(r.sessions.prefix(3).map { $0.time }.joined(separator: " · "))
                                        .font(.caption.monospacedDigit()).foregroundStyle(.white.opacity(0.6))
                                }
                            }
                            if cinemas.count > 12 {
                                Text("and \(cinemas.count - 12) more").font(.caption).foregroundStyle(.white.opacity(0.6))
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal, 16)
                .padding(.bottom, 44)
            }
        }
        .scrollIndicators(.hidden)
        // Scrolling down to read pauses the show.
        .simultaneousGesture(DragGesture(minimumDistance: 12).onChanged { v in
            if abs(v.translation.height) > abs(v.translation.width) { pause() }
        })
    }
}

/// A film's ratings at a glance on its slide: critics, audience and their average, with stars,
/// like the film's page. Before AlloCiné has any, a dimmed preview says so.
private struct SlideRatings: View {
    let film: Film

    var body: some View {
        let none = film.press == nil && film.spect == nil
        VStack(spacing: 6) {
            HStack(alignment: .top, spacing: 0) {
                tile("Critics", film.press)
                divider
                tile("Audience", film.spect)
                divider
                tile("Average", film.average)
            }
            if none {
                Text("No ratings on AlloCiné yet. They usually appear in the first days of release.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.55)).multilineTextAlignment(.center)
            }
        }
        .padding(.vertical, 10).padding(.horizontal, 8)
        .frame(maxWidth: 320)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    private var divider: some View {
        Rectangle().fill(.white.opacity(0.15)).frame(width: 1, height: 44).padding(.top, 4)
    }

    private func tile(_ title: String, _ value: Double?) -> some View {
        VStack(spacing: 3) {
            Text(LocalizedStringKey(title)).font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
            Text(value.map { String(format: "%.1f", $0) } ?? "–")
                .font(.system(size: 22, weight: .bold, design: .rounded)).monospacedDigit()
                .foregroundStyle(value == nil ? .white.opacity(0.4) : .white)
            RatingStars(value: value ?? 0, size: 9).opacity(value == nil ? 0.35 : 1)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(value.map { String(localized: "\(NSLocalizedString(title, comment: "")): \(String(format: "%.1f", $0)) out of 5") }
                            ?? String(localized: "\(NSLocalizedString(title, comment: "")): no rating yet"))
    }
}

/// One bar per film (a single bar when there are many), the current one filling up.
private struct SlideProgress: View {
    let count: Int
    let page: Int
    let playing: Bool
    let runStart: Date
    let spent: TimeInterval
    let seconds: TimeInterval

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !playing)) { ctx in
            let now = playing ? spent + ctx.date.timeIntervalSince(runStart) : spent
            let current = max(0, min(1, now / seconds))
            HStack(spacing: 3) {
                if count <= 24 {
                    ForEach(0..<count, id: \.self) { i in
                        bar(i < page ? 1 : (i == page ? current : 0))
                    }
                } else {
                    bar((Double(page) + current) / Double(count))
                }
            }
            .frame(height: 3)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func bar(_ value: Double) -> some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.25))
                Capsule().fill(.white).frame(width: g.size.width * value)
            }
        }
    }
}

// MARK: - Settings: notifications

struct NotificationSettings: View {
    @Environment(Store.self) private var store
    @State private var modes: [String: Int] = [:]
    @AppStorage("releasesOn") private var releasesOn = true
    @AppStorage("releasesDay") private var releasesDay = 3
    @AppStorage("releasesTime") private var releasesTime = 20 * 60
    @AppStorage("doneCinemasOn") private var cinemasOn = true
    @State private var preview: EditTarget?

    private var time: Binding<Date> {
        Binding(get: {
            D.cal.date(bySettingHour: releasesTime / 60, minute: releasesTime % 60, second: 0, of: Date()) ?? Date()
        }, set: { d in
            let c = D.cal.dateComponents([.hour, .minute], from: d)
            releasesTime = (c.hour ?? 20) * 60 + (c.minute ?? 0)
        })
    }

    private func mode(_ name: String) -> Binding<Int> {
        Binding(get: { modes[name] ?? AlertPrefs.cinemaMode(name) },
                set: { modes[name] = $0; AlertPrefs.setCinemaMode(name, $0) })
    }

    var body: some View {
        Section {
            Toggle("This week's releases", isOn: $releasesOn)
                .onChange(of: releasesOn) { _, on in store.scheduleReleaseAlerts(ask: on) }
                .onChange(of: releasesDay) { _, _ in store.scheduleReleaseAlerts() }
                .onChange(of: releasesTime) { _, _ in store.scheduleReleaseAlerts() }
            if releasesOn {
                Picker("Day", selection: $releasesDay) {
                    ForEach([4, 5, 6, 7, 1, 2, 3], id: \.self) { d in Text(D.weekdayName(d).capitalized).tag(d) }
                }
                DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
            }
            Button {
                preview = EditTarget(id: store.releaseWeek(for: Date()))
            } label: {
                Label("See this week's releases", systemImage: "play.rectangle.on.rectangle")
            }
            .fullScreenCover(item: $preview) { t in ReleasesSlideshowView(week: t.id).environment(store) }
        } header: {
            Text("Notifications")
        } footer: {
            Text("A slideshow of the posters out on Wednesday. Turn it off to hear only about your cinemas.")
        }
        Section {
            if store.myCinemas.isEmpty {
                NavigationLink {
                    FavouriteCinemasList(intro: String(localized: "Star the cinemas you go to. They come first everywhere, with their session times."))
                        .navigationTitle("My cinemas")
                } label: {
                    Text("Star the cinemas you go to: they appear here.")
                }
            }
            ForEach(store.myCinemas, id: \.self) { name in
                VStack(alignment: .leading, spacing: 8) {
                    Text(name).font(.headline)
                    Picker(name, selection: mode(name)) {
                        Text("Off").tag(0)
                        Text("New films").tag(1)
                        Text("Film changes").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                .padding(.vertical, 2)
            }
            Toggle("New film at a cinema you've finished", isOn: $cinemasOn)
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            } label: {
                Label("Allow notifications in iPhone Settings", systemImage: "bell.badge")
            }
        } header: {
            Text("Your cinemas")
        } footer: {
            Text("Every cinema you star joins this list, set to New films. New films: a film you haven't seen starts there. Film changes: for cinemas like the Max Linder that show one film at a time, you hear when it changes. After each confirmed plan, a notification asks how the film was.")
        }
    }
}

// MARK: - VO or VF

/// Which version you prefer, and whether it's a must. Used at first launch and in Settings.
struct VersionQuestions: View {
    @AppStorage("versionPref") private var pref = "any"
    @AppStorage("versionMust") private var must = false
    @AppStorage("versionPrefAnim") private var animPref = "same"
    @AppStorage("versionMustAnim") private var animMust = false
    /// Settings shows the animated films question too; the first launch keeps it short.
    var showAnimation = false

    var body: some View {
        Section {
            option(String(localized: "Original version"), String(localized: "VO or VOST: the actors' own voices, with French subtitles"), on: pref == "vo") { pref = "vo" }
            option(String(localized: "French version"), String(localized: "VF: dubbed in French"), on: pref == "vf") { pref = "vf" }
            option(String(localized: "No preference"), String(localized: "Every session, in time order"), on: pref == "any") { pref = "any"; must = false }
        } header: {
            Text("Which version do you prefer?")
        }
        if pref != "any" {
            Section {
                option(pref == "vo" ? String(localized: "Yes, only the original version") : String(localized: "Yes, only VF"),
                       String(localized: "Other sessions are hidden"), on: must) { must = true }
                option(pref == "vo" ? String(localized: "No, VF is fine too") : String(localized: "No, the original version is fine too"),
                       String(localized: "Your version comes first, the others after"), on: !must) { must = false }
            } header: {
                Text(pref == "vo" ? "For an English-language film, is VO a must?" : "For a foreign film, is VF a must?")
            } footer: {
                Text("French films always show every session. VF, VO and VOST appear under each time. You can change this in Settings.")
            }
        }
        if showAnimation {
            Section {
                option(String(localized: "Same as other films"), String(localized: "Your choice above applies"), on: animPref == "same") { animPref = "same"; animMust = false }
                option(String(localized: "Original version"), String(localized: "VO or VOST for animated films"), on: animPref == "vo") { animPref = "vo" }
                option(String(localized: "French version"), String(localized: "VF for animated films, handy with children"), on: animPref == "vf") { animPref = "vf" }
                option(String(localized: "No preference"), String(localized: "Every session, in time order"), on: animPref == "any") { animPref = "any"; animMust = false }
                if animPref == "vo" || animPref == "vf" {
                    Toggle(animPref == "vo" ? String(localized: "Only the original version") : String(localized: "Only VF"), isOn: $animMust)
                }
            } header: {
                Text("Animated films")
            } footer: {
                Text("A separate choice for animation, whatever you prefer for other films.")
            }
        }
    }

    private func option(_ title: String, _ detail: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(.primary)
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if on { Image(systemName: "checkmark").foregroundStyle(Color.themeInk).fontWeight(.semibold) }
            }
        }
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Asked once to people who set the app up before versions existed.
struct VersionSetupView: View {
    let onDone: () -> Void
    var body: some View {
        NavigationStack {
            List { VersionQuestions() }
                .navigationTitle("VO or VF?")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", action: onDone) } }
                .safeAreaInset(edge: .top) {
                    Text("Session times now show VF, VO or VOST. Tell Sloth Cinema what you like to watch.")
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        .padding(.horizontal, 24).padding(.top, 8)
                }
        }
    }
}
