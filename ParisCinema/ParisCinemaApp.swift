import SwiftUI

@main
struct ParisCinemaApp: App {
    @State private var store = Store()
    @Environment(\.scenePhase) private var scenePhase
    /// Receives the phone's push address (Push.swift).
    @UIApplicationDelegateAdaptor(PushDelegate.self) private var pushDelegate

    init() {
        // Posters stay on disk; only a little is kept in memory, so iOS doesn't close the app in the background.
        URLCache.shared = URLCache(memoryCapacity: 16_000_000, diskCapacity: 300_000_000)
        Notifier.shared.setUp()
        NotificationCenter.default.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { ParisCinemaApp.trimMemory() }
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(\.openURL, InAppWeb.action)     // web pages open over the app (InApp.swift)
                #if DEBUG
                .task { try? await Task.sleep(for: .seconds(3)); await StoryDump.run(store); await LandmarkDump.run() }
                .task {
                    try? await Task.sleep(for: .seconds(2))
                    if let day = Guess.shared.shareDemo() { store.openGuess = EditTarget(id: day) }
                }
                .inviteDemo(store)
                #endif
                // Invitations, starts and messages of the film of the day with friends, wherever you are in the app
                .task { await FilmDuos.shared.listen() }
                .onAppear {
                    Notifier.shared.attach { tap in
                        Task { @MainActor in store.handle(tap) }
                    }
                }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .background {
                store.autoBackup()
                store.scheduleBackgroundRefresh()
                ParisCinemaApp.trimMemory()
            }
            guard phase == .active else { return }
            store.unlockLists()
            Theme.shared.apply()
            Theme.shared.scheduleIcon()     // a new season or event since last time
            store.refreshFromLinkedFile()
            Guess.shared.scheduleReminders()
            Community.shared.rememberIdentity()
            Task { @MainActor in await store.loadCasts() }
            Task { @MainActor in await store.loadFacts() }
            Task { @MainActor in await store.loadStudios() }
            // The big lists, one after the other: the game, the friends and the leaderboard don't wait for them
            Task { @MainActor in
                guard !Self.fillingLists else { return }
                Self.fillingLists = true
                defer { Self.fillingLists = false }
                await store.loadHistory()
                await store.receiveImport()
                await store.loadHome()
                await store.loadCredits()
                await store.loadPeople()
            }
            Task { @MainActor in
                await store.cloudBackupIfDue()
                await store.refreshFromFeed()
                await Guess.shared.refresh()
                await Guess.shared.sendUnsent()
                // Joined: send your points, name and animal (they may have changed), then read everyone
                if Leaderboard.shared.joined { await Leaderboard.shared.upload() } else { await Leaderboard.shared.refresh() }
                Guess.shared.scheduleReminders()
                FriendsHub.shared.store = store
                await FriendsHub.shared.sync()
                await Push.shared.registerIfUseful()
                await Awards.shared.refresh()
                await AwardsFriends.shared.publishAll()
                await Tournaments.shared.sync()
                store.keepPostersOffline()
            }
        }
        .backgroundTask(.appRefresh(AlertPrefs.refreshTask)) {
            await store.backgroundRefresh()
        }
    }

    /// The big lists are being read: coming back to the app doesn't start them twice.
    private static var fillingLists = false

    /// Empties the in-memory poster cache (the copies on disk stay).
    static func trimMemory() {
        let cache = URLCache.shared
        let capacity = cache.memoryCapacity
        cache.memoryCapacity = 0
        cache.memoryCapacity = capacity
    }
}

struct ContentView: View {
    @Environment(Store.self) private var store
    @AppStorage("tutorialSeen") private var tutorialSeen = false
    @AppStorage("welcomeDone") private var welcomeDone = false
    @AppStorage("versionAsked") private var versionAsked = false
    /// The film of the day opens by itself once, after the first-launch screens (and once for people updating).
    @AppStorage("guessIntroShown") private var guessIntroShown = false
    /// What's new since the last update (WhatsNew.swift), shown once the first-launch screens are done.
    @State private var whatsNew: [WhatsNewItem] = []
    /// Camille's present (CorgiSurprise.swift), before what's new.
    @State private var corgiGift = false
    /// Settings › Colours and stage › App icon, opened from its What's new note.
    @State private var showIcons = false
    /// Your lists were damaged (ListsFile.swift): the question, then what the restore did.
    @State private var askListsLost = false
    @State private var restoreNote: String?

    /// First the welcome (name, cinemas, versions, sorting), then the tutorial.
    enum Cover: String, Identifiable {
        case welcome, tutorial, versions
        var id: String { rawValue }
    }

    private var tournamentTitle: String {
        guard let i = Tournaments.shared.linkInvite else { return "" }
        return String(localized: "Join the tournament “\(i.name.isEmpty ? String(localized: "A private tournament") : i.name)”?")
    }

    private var friendTitle: String {
        guard let r = store.friendRequest else { return "" }
        let n = r.name.isEmpty ? String(localized: "A friend") : r.name
        return String(localized: "\(r.animal) \(n) wants to be your cinema friend")
    }

    private var cover: Cover? {
        if !welcomeDone { return .welcome }
        if !tutorialSeen { return .tutorial }
        if !versionAsked { return .versions }
        return nil
    }

    var body: some View {
        @Bindable var model = store
        let theme = Theme.shared
        TabView {
            WeeksView()
                .tabItem { Label("Films", systemImage: "film") }
            WeekPlanView()
                .tabItem { Label("My films", systemImage: "calendar") }
            MyListView()
                .tabItem { Label("OTW", systemImage: "popcorn") }
            HallOfFameView()
                .tabItem { Label("Hall of Fame", systemImage: "trophy") }
            CinemasView()
                .tabItem { Label("Cinemas", systemImage: "map") }
        }
        .tint(Color.themeInk)
        .overlay {
            if let m = store.milestone {
                MilestoneCelebration(milestone: m) {
                    withAnimation(.easeOut(duration: 0.3)) { if store.milestone?.id == m.id { store.milestone = nil } }
                }
                .transition(.opacity)
            }
        }
        .overlay {
            if corgiGift {
                CorgiSurpriseView {
                    withAnimation(.easeOut(duration: 0.35)) { corgiGift = false }
                    Task { try? await Task.sleep(for: .milliseconds(1800)); whatsNew = WhatsNew.unseen(firstLaunch: false) }
                }
                .transition(.opacity)
            }
        }
        .onAppear { theme.apply(); theme.scheduleIcon() }
        #if DEBUG
        // SLOTH_MILESTONE=25: that celebration at launch, nothing saved
        .onAppear {
            if let n = ProcessInfo.processInfo.environment["SLOTH_MILESTONE"].flatMap(Int.init) {
                store.milestone = Milestone(id: "debug-\(n)", count: n, year: 2027, level: Milestones.level(n, yearly: true))
            }
        }
        #endif
        .sheet(item: $model.checkIn) { c in
            CheckInView(checkIn: c).environment(store).tint(Color.themeInk)
        }
        .fullScreenCover(item: Binding(get: { cover }, set: { _ in })) { c in
            switch c {
            case .welcome:
                WelcomeView { welcomeDone = true; versionAsked = true; store.scheduleReleaseAlerts(ask: true) }
                    .environment(store)
                    .tint(Color.themeInk)
            case .tutorial:
                TutorialView { tutorialSeen = true }
            case .versions:
                VersionSetupView { versionAsked = true; store.scheduleReleaseAlerts(ask: true) }
                    .tint(Color.themeInk)
            }
        }
        .fullScreenCover(item: $model.releasesWeek) { t in
            ReleasesSlideshowView(week: t.id).environment(store).tint(Color.themeInk)
        }
        .fullScreenCover(item: $model.openGuess) { t in
            GuessView(day: t.id).environment(store).tint(Color.themeInk)
        }
        .fullScreenCover(item: $model.openDuo) { t in
            if let ref = FilmDuos.shared.duos.first(where: { $0.id == t.id }) {
                FilmDuoScreen(ref: ref) { day in
                    Task { try? await Task.sleep(for: .milliseconds(700)); store.openGuess = EditTarget(id: day) }
                }
                .environment(store).tint(Color.themeInk)
            }
        }
        .sheet(item: $model.openCinema) { t in
            CinemaSheet(name: t.id).environment(store).tint(Color.themeInk)
        }
        .sheet(item: $model.receivedInvite) { i in
            InvitationReceivedView(invite: i).environment(store).tint(Color.themeInk)
        }
        .sheet(isPresented: $model.showImportQuestions) {
            ImportQuestionsView().environment(store).tint(Color.themeInk)
                .onAppear { store.askedImportThisLaunch = true }
        }
        .sheet(isPresented: $model.showFriends) {
            FriendsView().environment(store).tint(Color.themeInk)
        }
        .sheet(item: $model.openTournaments) { t in
            TournamentsView(open: t.id).environment(store).tint(Color.themeInk)
        }
        .fullScreenCover(item: $model.openPremiere) { t in
            AwardsPremiereView(key: t.id) {
                // Once the cover has gone, straight to the ballot
                Task { try? await Task.sleep(for: .milliseconds(450)); store.openBallot = EditTarget(id: t.id) }
            }
            .environment(store)
        }
        .sheet(item: $model.openBallot) { t in
            AwardsBallotView(key: t.id).environment(store).tint(Color.themeInk)
        }
        .sheet(item: $model.openAwards) { t in
            AwardsCalendarView(key: t.id.isEmpty ? nil : t.id).environment(store).tint(Color.themeInk)
        }
        .sheet(isPresented: $showIcons) {
            AppIconSheet().tint(Color.themeInk)
        }
        .sheet(isPresented: Binding(get: { !whatsNew.isEmpty }, set: { if !$0 { whatsNew = [] } })) {
            WhatsNewView(items: whatsNew) { action in
                if action == "icons" {
                    Task { try? await Task.sleep(for: .milliseconds(500)); showIcons = true }
                } else {
                    store.openFeature(action)
                }
            }
            .presentationDetents([.large])
            .tint(Color.themeInk)
        }
        .alert(friendTitle, isPresented: Binding(get: { store.friendRequest != nil }, set: { if !$0 { store.friendRequest = nil } }),
               presenting: store.friendRequest) { r in
            Button(String(localized: "Add \(r.name.isEmpty ? String(localized: "A friend") : r.name)")) {
                FriendsHub.shared.store = store
                FriendsHub.shared.add(r.id, name: r.name, animal: r.animal, tell: true)
                store.showFriends = true
            }
            Button("Not now", role: .cancel) {}
        } message: { _ in
            Text("You'll each be able to try the other's quiz about the year at the cinema.")
        }
        .alert(tournamentTitle, isPresented: Binding(get: { Tournaments.shared.linkInvite != nil },
                                                     set: { if !$0 { Tournaments.shared.linkInvite = nil } }),
               presenting: Tournaments.shared.linkInvite) { inv in
            Button("Join") {
                Task {
                    if await Tournaments.shared.accept(inv) { store.openTournaments = EditTarget(id: inv.id) }
                    else { store.openTournaments = EditTarget(id: "") }
                }
            }
            Button("Not now", role: .cancel) {}
        } message: { _ in
            Text("Only the people in it see the standings. Your points or your picks count from now on.")
        }
        .alert("Your lists couldn't be read", isPresented: $askListsLost) {
            Button("Restore from the cloud") {
                Task { await store.restoreFromCloud(); restoreNote = store.message }
            }
            Button("Continue without them", role: .destructive) { store.setListsLost(false) }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("The file with your watched films, OTW and plans is damaged. It's been kept, and your backups won't be replaced until you choose. A backup file can also be restored in Settings.")
        }
        .alert("This link can't be opened", isPresented: $model.badLink) {
            Button("OK") {}
        } message: {
            Text("It may be incomplete. Ask for it again, or copy the whole link.")
        }
        .alert(restoreNote ?? "", isPresented: Binding(get: { restoreNote != nil }, set: { if !$0 { restoreNote = nil } })) {
            Button("OK") {}
        }
        .onOpenURL { store.openLink($0) }
        .onChange(of: cover == nil, initial: true) { _, ready in
            // Damaged lists come before everything else
            if ready, store.listsLost {
                Task { try? await Task.sleep(for: .milliseconds(600)); askListsLost = true }
                return
            }
            // Camille's present comes before everything else that opens by itself: what's new follows once it's open
            if ready, CorgiSurprise.due { corgiGift = true; return }
            // A fresh install has just been through the welcome: its notes are marked as seen, not shown
            // Nomination day: the red carpet first; what's new waits for the next launch
            if ready, guessIntroShown, let c = Awards.shared.premiereDue {
                Task { try? await Task.sleep(for: .milliseconds(400)); store.openPremiere = EditTarget(id: c.key) }
                return
            }
            if ready { whatsNew = WhatsNew.unseen(firstLaunch: !guessIntroShown) }
            guard ready, !guessIntroShown, Guess.shared.catalog != nil else { return }
            guessIntroShown = true
            // Let the first-launch cover finish closing before the game opens
            Task { try? await Task.sleep(for: .milliseconds(700)); store.openGuess = EditTarget(id: D.today) }
        }
        .onChange(of: Awards.shared.premiereDue?.key) { _, key in
            guard let key, !corgiGift, cover == nil, guessIntroShown, store.openPremiere == nil else { return }
            store.openPremiere = EditTarget(id: key)
        }
        .onChange(of: store.inboxBadge, initial: true) { _, n in store.updateIconBadge(n) }
    }
}

// MARK: - Shared pieces

/// A designed poster tile (real posters can't be bundled, so each film gets its own tile).
/// The film's official poster when there is one, otherwise a designed tile.
/// A film's poster. The real poster is always tried: the link we have, or else one found on
/// iTunes by title. Posters are kept in memory and on disk, so they show at once when scrolling
/// back. The coloured title card appears only when no poster exists anywhere.
struct PosterTile: View {
    let title: String
    let cat: Cat
    var width: CGFloat = 54
    var url: String? = nil
    var year: String? = nil
    var orig: String? = nil

    @State private var image: UIImage?
    @State private var noPoster = false

    var body: some View {
        ZStack {
            // From memory at once too: share pictures are drawn in one go, before any task runs
            if let image = image ?? PosterCache.shared.memory(url) {
                Image(uiImage: image).resizable().scaledToFill()
                    .transition(.opacity)
            } else if noPoster {
                tile
            } else {
                // Loading: a quiet card, not the title card.
                LinearGradient(colors: [cat.color.opacity(0.35), cat.color.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
        .frame(width: width, height: width * 1.45)
        .clipShape(RoundedRectangle(cornerRadius: width * 0.12, style: .continuous))
        .accessibilityHidden(true)
        .task(id: "\(url ?? "")|\(title)") { await load() }
    }

    private func load() async {
        if let hit = PosterCache.shared.memory(url) {
            image = hit; noPoster = false; return
        }
        image = nil; noPoster = false
        var got = await PosterCache.shared.image(url)
        if got == nil, let found = await Artwork.shared.poster(title: title, orig: orig, year: year) {
            got = await PosterCache.shared.image(found)
        }
        guard !Task.isCancelled else { return }
        withAnimation(.easeOut(duration: 0.2)) {
            image = got
            noPoster = got == nil
        }
    }

    private var tile: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: [cat.color, cat.color.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: cat.symbol)
                .font(.system(size: width * 0.42, weight: .semibold))
                .foregroundStyle(.white.opacity(0.22))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(width * 0.08)
            Text(title)
                .font(.system(size: max(8, width * 0.15), weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(4)
                .minimumScaleFactor(0.6)
                .padding(width * 0.09)
        }
    }
}

struct Stars: View {
    let rating: Int
    var size: CGFloat = 12
    var body: some View {
        HStack(spacing: 1) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= rating ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(i <= rating ? Color(hex: 0xE0A800) : Color.secondary.opacity(0.5))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(rating == 0 ? String(localized: "Not rated") : String(localized: "\(rating) out of 5 stars"))
    }
}

/// Five stars filled to a rating out of 5, in half steps (3.6 shows three and a half).
struct RatingStars: View {
    let value: Double
    var size: CGFloat = 12
    var body: some View {
        let halves = Int((min(max(value, 0), 5) * 2).rounded())
        HStack(spacing: 1) {
            ForEach(1...5, id: \.self) { i in
                let name = halves >= i * 2 ? "star.fill" : halves == i * 2 - 1 ? "star.leadinghalf.filled" : "star"
                Image(systemName: name)
                    .font(.system(size: size))
                    .foregroundStyle(name == "star" ? Color.secondary.opacity(0.5) : Color(hex: 0xE0A800))
            }
        }
        .accessibilityHidden(true)
    }
}

struct CatBadge: View {
    let cat: Cat
    var body: some View {
        Text(cat.short)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(cat.color.opacity(0.15), in: Capsule())
            .foregroundStyle(Color.ink(cat.color))
    }
}

/// A film's AlloCiné ratings in a list row, like the preview on its slide: critics and audience,
/// each with its score and stars. New films without any yet say so, dimmed.
struct RowRatings: View {
    let film: Film

    var body: some View {
        if film.press != nil || film.spect != nil {
            // Side by side when there's room, otherwise one under the other
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { parts }
                VStack(alignment: .leading, spacing: 2) { parts }
            }
            .accessibilityElement(children: .combine)
        } else if !film.isRepertory {
            Text("No ratings yet").font(.caption2).foregroundStyle(.tertiary)
        }
    }

    @ViewBuilder private var parts: some View {
        if let p = film.press { part("Critics", p) }
        if let a = film.spect { part("Audience", a) }
    }

    private func part(_ title: String, _ value: Double) -> some View {
        HStack(spacing: 3) {
            Text(LocalizedStringKey(title)).font(.caption2).foregroundStyle(.secondary)
            Text(String(format: "%.1f", locale: StoryText.locale, value)).font(.caption2.weight(.bold)).monospacedDigit()
            RatingStars(value: value, size: 8)
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "\(NSLocalizedString(title, comment: "")): \(String(format: "%.1f", locale: StoryText.locale, value)) out of 5"))
    }
}

struct FilmRow: View {
    @Environment(Store.self) private var store
    let film: Film
    var showDate = false

    @Environment(\.dynamicTypeSize) private var textSize

    private func genreChips(_ n: Int) -> some View {
        HStack(spacing: 4) {
            ForEach(film.genres.prefix(n), id: \.self) { g in
                Text(Film.genreLabel(g))
                    .font(.caption2.weight(.medium)).fixedSize()
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.14), in: Capsule())
            }
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            PosterTile(title: film.title, cat: film.category, url: film.poster, year: film.year, orig: film.orig)
            VStack(alignment: .leading, spacing: 4) {
                Text(film.title).font(.headline).lineLimit(textSize.isAccessibilitySize ? 5 : 2)
                if let line = subtitle { Text(line).font(.subheadline).foregroundStyle(.secondary).lineLimit(textSize.isAccessibilitySize ? 5 : 2) }
                HStack(spacing: 6) {
                    CatBadge(cat: film.category)
                    if !film.isRepertory, !store.isCatalogueOnly(film.id) { Text(film.releaseSize.label).font(.caption2).foregroundStyle(.secondary) }
                    if let s = store.seen[film.id] { RatingStars(value: s.value, size: 9) }
                }
                if !film.genres.isEmpty {
                    // As many whole genres as fit, whatever the text size: none is cut
                    ViewThatFits(in: .horizontal) {
                        ForEach((1...min(3, film.genres.count)).reversed(), id: \.self) { genreChips($0) }
                    }
                }
                if let facts {
                    Text(facts).font(.caption2.weight(.medium)).foregroundStyle(.secondary)
                }
                RowRatings(film: film)
            }
            Spacer(minLength: 0)
            Button { store.toggleFav(film) } label: {
                Image(systemName: store.isFav(film.id) ? "popcorn.fill" : "popcorn")
                    .font(.title3)
                    .foregroundStyle(store.isFav(film.id) ? Color(hex: 0xE0A800) : Color.secondary.opacity(0.6))
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(store.isFav(film.id) ? String(localized: "Remove from OTW") : String(localized: "Add to OTW (One To Watch)"))
        }
        .padding(.vertical, 2)
    }

    private var facts: String? {
        var parts: [String] = []
        if let d = film.durationText { parts.append(d) }
        if let c = store.communityRating(film.id) { parts.append("🦥 " + String(format: "%.1f", locale: StoryText.locale, c.average)) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var subtitle: String? {
        var parts: [String] = []
        if store.isCatalogueOnly(film.id) {
            parts.append(film.year)  // its day isn't known
        } else if !film.isRepertory && (showDate || film.date != film.week) {
            // Older films (since 2015) show their year too.
            parts.append(D.fmt(film.date, film.date.hasPrefix(String(D.today.prefix(4))) ? "EEE d MMM" : "d MMM yyyy"))
        }
        if let d = film.dir, !d.isEmpty { parts.append(d) }
        if let o = film.origin, !o.isEmpty { parts.append(o) }
        if film.category == .R, let y = film.orig, !y.isEmpty { parts.append(y) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
