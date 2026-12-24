import SwiftUI
import UniformTypeIdentifiers

// MARK: - Settings: a short first screen, and one page per subject
//
// Add a setting to the page it belongs to, not to the first screen, which should stay about one screen tall.

struct DataView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("calSync") private var calOn = false
    @AppStorage("userName") private var userName = ""
    @AppStorage("animal") private var animal = Animal.sloth
    @State private var query = ""

    var body: some View {
        NavigationStack {
            Form {
                if query.trimmingCharacters(in: .whitespaces).isEmpty { subjects } else { results }
            }
            .listSectionSpacing(.compact)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Find a setting"))
            .autocorrectionDisabled()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    @ViewBuilder private var subjects: some View {
        Section {
            NavigationLink {
                ProfileView()
            } label: {
                HStack(spacing: 12) {
                    HonouredAnimal(emoji: animal, size: 34, crown: Leaderboard.shared.iLeadMonth, trophy: Leaderboard.shared.iLeadYear)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(userName.isEmpty ? String(localized: "My profile") : userName).font(.headline)
                        Text("Name, cinemas, habits and all-time stats").font(.caption).foregroundStyle(Color.secondary)
                    }
                }
            }
            if let c = Awards.shared.featured {
                Button {
                    dismiss()
                    Task { try? await Task.sleep(for: .milliseconds(450)); store.openAwards = EditTarget(id: c.key) }
                } label: {
                    Label(String(localized: "\(c.name): calendar and ballot"), systemImage: "trophy")
                }
            }
        }

        Section {
            NavigationLink { FilmSettingsPage(close: close) } label: {
                SettingsRow("Films and ratings", "VO or VF, seen films, home films, stars", icon: "film")
            }
            NavigationLink { LookSettingsPage(close: close) } label: {
                SettingsRow("Colours and stage", "Light or dark, app icon, film count", icon: "paintpalette")
            }
            NavigationLink { NotificationSettingsPage(close: close) } label: {
                SettingsRow("Notifications", "Weekly releases, your cinemas", icon: "bell")
            }
            NavigationLink { CalendarSettingsPage(close: close) } label: {
                SettingsRow("Calendar", "Your plans in your calendar", icon: "calendar",
                            value: calOn && CalendarSync.shared.authorized ? String(localized: "On") : String(localized: "Off"))
            }
        }

        Section {
            if FirebaseConfig.isSet {
                NavigationLink { CommunitySettingsPage(close: close) } label: {
                    SettingsRow("Users' ratings", "Show everyone's, share yours", icon: "person.2")
                }
            }
            NavigationLink { BackupSettingsPage(close: close) } label: {
                if store.cloudOffer != nil {
                    SettingsRow("Backup and import", "A cloud backup is ready to restore", icon: "icloud", alert: true)
                } else {
                    SettingsRow("Backup and import", "Save, restore or share your lists", icon: "icloud")
                }
            }
            NavigationLink { CatalogueSettingsPage(close: close) } label: {
                SettingsRow("Film catalogue", "Check for new times, all-time films", icon: "arrow.clockwise")
            }
        }

        Section {
            if FirebaseConfig.isSet {
                NavigationLink { IssueForm() } label: { Label("Report an issue", systemImage: "flag") }
            }
            NavigationLink { WhatsNewListView() } label: { Label("What's new", systemImage: "gift") }
            NavigationLink { FeatureListView { dismiss() }.environment(store) } label: {
                Label("Every feature", systemImage: "list.star")
            }
            NavigationLink { AboutSettingsPage(close: close) } label: {
                SettingsRow("About", "Tour, language, share the app", icon: "info.circle")
            }
        }
    }

    @ViewBuilder private var results: some View {
        let found = SettingsEntry.search(query)
        if found.isEmpty {
            Text("No setting found for “\(query)”").foregroundStyle(.secondary)
        } else {
            Section {
                ForEach(found) { e in
                    NavigationLink { page(e.page) } label: {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(e.name)
                            Text(e.page.name).font(.caption).foregroundStyle(Color.secondary)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private func page(_ p: SettingsEntry.Page) -> some View {
        switch p {
        case .profile: ProfileView()
        case .films: FilmSettingsPage(close: close)
        case .look: LookSettingsPage(close: close)
        case .icon: AppIconSettingsView()
        case .notifications: NotificationSettingsPage(close: close)
        case .calendar: CalendarSettingsPage(close: close)
        case .community: CommunitySettingsPage(close: close)
        case .backup: BackupSettingsPage(close: close)
        case .importing: ImportSettingsPage(close: close)
        case .catalogue: CatalogueSettingsPage(close: close)
        case .issue: IssueForm()
        case .news: WhatsNewListView()
        case .features: FeatureListView { dismiss() }.environment(store)
        case .about: AboutSettingsPage(close: close)
        }
    }

    private func close() { dismiss() }
}

/// A line of the first screen: what the page is about, and what's in it.
private struct SettingsRow: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let icon: String
    var value: String?
    var alert = false

    init(_ title: LocalizedStringKey, _ detail: LocalizedStringKey, icon: String, value: String? = nil, alert: Bool = false) {
        self.title = title
        self.detail = detail
        self.icon = icon
        self.value = value
        self.alert = alert
    }

    var body: some View {
        HStack {
            Label {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                    Text(detail).font(.caption).foregroundStyle(alert ? AnyShapeStyle(Color.themeInk) : AnyShapeStyle(.secondary))
                }
            } icon: {
                Image(systemName: icon)
            }
            if let value {
                Spacer()
                Text(value).foregroundStyle(.secondary)
            }
        }
    }
}

private extension View {
    /// A page of Settings: its title, and Done to leave Settings without going back first.
    func settingsPage(_ title: LocalizedStringKey, close: @escaping () -> Void) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", action: close) } }
    }
}

/// Settings › Films and ratings.
private struct FilmSettingsPage: View {
    @AppStorage("versionPref") private var versionPref = "any"
    @AppStorage("versionMust") private var versionMust = false
    @AppStorage("hideSeen") private var hideSeen = true
    @AppStorage(PlaceLists.key) private var placesApart = true
    let close: () -> Void

    private var versionSummary: String {
        switch (versionPref, versionMust) {
        case ("vo", true): return String(localized: "Original version only")
        case ("vo", false): return String(localized: "Original version first")
        case ("vf", true): return String(localized: "VF only")
        case ("vf", false): return String(localized: "VF first")
        default: return String(localized: "No preference")
        }
    }

    var body: some View {
        Form {
            Section {
                NavigationLink {
                    List { VersionQuestions(showAnimation: true) }
                        .navigationTitle("VO or VF")
                        .navigationBarTitleDisplayMode(.inline)
                } label: {
                    LabeledContent("Version", value: versionSummary)
                }
                Toggle("Hide films I've seen", isOn: $hideSeen)
            } header: {
                Text("Watching")
            } footer: {
                Text("Seen films leave the Films list, the search and the cinema pages. Search still offers to show them.")
            }

            Section {
                Picker("Cinema and home films", selection: $placesApart) {
                    Text("Kept apart").tag(true)
                    Text("Merged").tag(false)
                }
            } footer: {
                Text(placesApart
                     ? String(localized: "The 📺 button at the top left of My films, OTW and the Hall of Fame goes from all films to cinema only, then home only. OTW at home lists films to watch out of cinemas.")
                     : String(localized: "Films watched at home and at the cinema are shown together, and OTW at home comes after your cinema OTW."))
            }

            Section {
                RatingModeChoice()
            } header: {
                Text("How you rate films")
            } footer: {
                Text("Films you've already rated keep their stars. With categories, the overall rating is their average, to the nearest half star.")
            }
        }
        .settingsPage("Films and ratings", close: close)
    }
}

/// Settings › Colours and stage.
private struct LookSettingsPage: View {
    let close: () -> Void

    var body: some View {
        Form {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Theme.presets.indices, id: \.self) { i in
                            let preset = Theme.presets[i]
                            Button { Theme.shared.hex = preset.hex } label: {
                                Circle().fill(Color(hex: preset.hex))
                                    .frame(width: 36, height: 36)
                                    .overlay(Circle().stroke(Color.primary, lineWidth: Theme.shared.hex == preset.hex ? 3 : 0).padding(-4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(LocalizedStringKey(preset.name))
                        }
                    }
                    .padding(.vertical, 8).padding(.horizontal, 4)
                }
                ColorPicker("Any colour", selection: Theme.shared.binding, supportsOpacity: false)
                Picker("Appearance", selection: Binding(get: { Theme.shared.appearance }, set: { Theme.shared.appearance = $0 })) {
                    Text("Automatic").tag(0)
                    Text("Light").tag(1)
                    Text("Dark").tag(2)
                }
                .pickerStyle(.segmented)
                if Theme.shared.hex != Theme.slothRed {
                    Button("Back to Sloth red") { Theme.shared.hex = Theme.slothRed }
                }
                NavigationLink { AppIconSettingsView() } label: {
                    LabeledContent {
                        Text(EventIcons.shared.groups.isEmpty ? String(localized: "Your colour") : String(localized: "Follows the calendar"))
                    } label: {
                        Label("App icon", systemImage: "app.badge")
                    }
                }
            } header: {
                Text("Colours")
            } footer: {
                Text("The colour of buttons, the stage curtains, your stats and the app icon. The icon can also change with the seasons, Paris moments and awards season.")
            }

            StageCountSettings()
        }
        .settingsPage("Colours and stage", close: close)
    }
}

/// Settings › Notifications.
private struct NotificationSettingsPage: View {
    let close: () -> Void

    var body: some View {
        Form {
            NotificationSettings()
        }
        .settingsPage("Notifications", close: close)
    }
}

/// Settings › Calendar.
private struct CalendarSettingsPage: View {
    @Environment(Store.self) private var store
    @AppStorage("calSync") private var calOn = false
    @AppStorage("calId") private var calId = ""
    @State private var calendarNote: String?
    let close: () -> Void

    var body: some View {
        Form {
            Section {
                Toggle("Save plans to my calendar", isOn: Binding(get: { calOn }, set: { on in
                    if on {
                        Task {
                            let ok = await CalendarSync.shared.requestAccess()
                            if ok {
                                if calId.isEmpty { calId = CalendarSync.shared.defaultCalendarId ?? "" }
                                calOn = true
                                store.syncCalendar()
                                calendarNote = nil
                            } else {
                                calOn = false
                                calendarNote = String(localized: "Calendar access is off. Allow it in iPhone Settings › Apps › Sloth Cinema › Calendars.")
                            }
                        }
                    } else {
                        calOn = false
                    }
                }))
                if calOn && CalendarSync.shared.authorized {
                    Picker("Calendar", selection: Binding(get: { calId }, set: { calId = $0; store.syncCalendar() })) {
                        ForEach(CalendarSync.shared.calendars(), id: \.calendarIdentifier) { c in
                            Text("\(c.title) · \(c.source.title)").tag(c.calendarIdentifier)
                        }
                    }
                }
                if let n = calendarNote { Text(n).font(.footnote).foregroundStyle(.red) }
            } footer: {
                Text("Confirmed plans are added, moved and removed automatically, with a reminder 2 hours before. For Google Calendar: on your iPhone go to Settings › Apps › Calendar › Calendar Accounts › Add Account › Google, then choose your Google calendar here.")
            }
        }
        .settingsPage("Calendar", close: close)
    }
}

/// Settings › Users' ratings.
private struct CommunitySettingsPage: View {
    let close: () -> Void

    var body: some View {
        Form {
            CommunitySettings()
        }
        .settingsPage("Users' ratings", close: close)
    }
}

/// Settings › Backup and import.
private struct BackupSettingsPage: View {
    @Environment(Store.self) private var store
    let close: () -> Void

    var body: some View {
        Form {
            Section {
                NavigationLink { ImportSettingsPage(close: close) } label: {
                    Label("Import films", systemImage: "square.and.arrow.down")
                }
                if FileManager.default.fileExists(atPath: store.userURL.path) {
                    ShareLink(item: store.userURL) { Label("Share my lists (OTW, watched, plans)", systemImage: "square.and.arrow.up") }
                }
            } footer: {
                Text("Your lists are a file you can keep as a backup or open on another iPhone.")
            }

            BackupSettings()
        }
        .settingsPage("Backup and import", close: close)
    }
}

/// Settings › Backup and import › Import films.
private struct ImportSettingsPage: View {
    @Environment(Store.self) private var store
    @AppStorage("importCinema") private var importCinema = ""
    @State private var importing = false
    @State private var importingVideo = false
    let close: () -> Void

    var body: some View {
        Form {
            Section {
                Button { importingVideo = true } label: { Label("Import from a screen recording", systemImage: "video.badge.plus") }
                Button { importing = true } label: { Label("Import paris-cinema.json", systemImage: "square.and.arrow.down") }
                if let m = store.message { Text(m).font(.footnote).foregroundStyle(.secondary) }
            } footer: {
                Text("On claude.ai, open Paris Cinema Weeks, tap Export for iPhone app, save the file to iCloud Drive and import it here. Your OTW films, watched films and plans from the page are added to the app. Nothing is deleted.")
            }

            Section {
                Picker("Cinema for imported films", selection: $importCinema) {
                    Text("None").tag("")
                    ForEach(store.allCinemas.map(\.name).sorted { a, b in
                        let ma = store.isPreferred(a), mb = store.isPreferred(b)
                        return ma != mb ? ma : a.localizedCaseInsensitiveCompare(b) == .orderedAscending
                    }, id: \.self) { n in Text(n).tag(n) }
                }
            } footer: {
                Text("Imported films get no cinema unless you pick one here; you can set it on each film's page.")
            }
        }
        .sheet(isPresented: $importingVideo) { VideoImportView().environment(store) }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result { store.importFile(at: url, link: false) }
        }
        .settingsPage("Import films", close: close)
    }
}

/// Settings › Film catalogue.
private struct CatalogueSettingsPage: View {
    @Environment(Store.self) private var store
    let close: () -> Void

    var body: some View {
        Form {
            Section {
                Button {
                    Task {
                        await store.refreshFromFeed(force: true)
                        await store.loadHistory(force: true)
                    }
                } label: {
                    Label("Check for new films and times now", systemImage: "arrow.clockwise")
                }
                if let d = store.lastFeedCheck {
                    LabeledContent("Last checked", value: d.formatted(date: .abbreviated, time: .shortened))
                }
                if let m = store.feedStatus { Text(m).font(.footnote).foregroundStyle(.secondary) }
                Text(store.dataSummary)
                Text(store.historySummary).font(.footnote).foregroundStyle(.secondary)
                if let e = D.when(store.exportedAt) { LabeledContent("Last change", value: e) }
            } header: {
                Text("Refresh")
            } footer: {
                Text("Every morning before 7, Claude collects the session times from the cinemas' websites and AlloCiné, with posters, ratings and running times. Every Tuesday evening it adds the new weeks. The app downloads them when you open it, or when you pull down on the Films list.")
            }

            HistorySettings()
        }
        .settingsPage("Film catalogue", close: close)
    }
}

/// Settings › About.
private struct AboutSettingsPage: View {
    @AppStorage("tutorialSeen") private var tutorialSeen = true
    @AppStorage("welcomeDone") private var welcomeDone = true
    let close: () -> Void

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        Form {
            Section {
                Button { tutorialSeen = false; close() } label: {
                    Label("Show the tour again", systemImage: "questionmark.circle")
                }
                Button { welcomeDone = false; close() } label: {
                    Label("Set up again (name, cinemas, sorting)", systemImage: "sparkles")
                }
            } header: {
                Text("Tutorial")
            }

            Section {
                ShareLink(item: Feed.web, subject: Text("Sloth Cinema"),
                          message: Text("Sloth Cinema: every film in Paris cinemas with today's session times, VO or VF. Open it in your browser:")) {
                    Label("Share this app with…", systemImage: "person.2")
                }
            } footer: {
                Text("The link opens Sloth Cinema in the browser. The iPhone app is on TestFlight, by invitation.")
            }

            Section {
                LabeledContent("Version", value: version)
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                } label: {
                    Label("Language and notifications", systemImage: "globe")
                }
                Link(destination: Feed.page) { Label("The data on GitHub", systemImage: "link") }
            } footer: {
                Text("Films, posters and ratings come from AlloCiné; session times from the cinemas' own websites (UGC, Le Grand Rex, Max Linder, Luminor, Le Louxor, Les 7 Parnassiens, Les 5 Caumartin, Elysées Lincoln, Le Grand Action, Le Balzac, Studio 28, Le Cinéma des Cinéastes) and AlloCiné, with the classics the independent cinemas show; extra posters from Apple's film catalogue. The app follows your iPhone's language, English or French; change it in Settings › Apps › Sloth Cinema › Language.")
            }
        }
        .settingsPage("About", close: close)
    }
}

// MARK: - Finding a setting

/// What the search bar of Settings looks through. Add a line here with every new setting: its title as shown on
/// its page, the page, and other words people may type, in English and French.
private struct SettingsEntry: Identifiable {
    enum Page {
        case profile, films, look, icon, notifications, calendar, community, backup, importing, catalogue, issue, news, features, about

        var name: String {
            switch self {
            case .profile: return String(localized: "My profile")
            case .films: return String(localized: "Films and ratings")
            case .look, .icon: return String(localized: "Colours and stage")
            case .notifications: return String(localized: "Notifications")
            case .calendar: return String(localized: "Calendar")
            case .community: return String(localized: "Users' ratings")
            case .backup: return String(localized: "Backup and import")
            case .importing: return String(localized: "Backup and import") + " › " + String(localized: "Import films")
            case .catalogue: return String(localized: "Film catalogue")
            case .issue, .news, .features: return String(localized: "Settings")
            case .about: return String(localized: "About")
            }
        }

        /// These pages need the server.
        var available: Bool { (self != .community && self != .issue) || FirebaseConfig.isSet }
    }

    let name: String
    let page: Page
    let words: String
    var id: String { name }

    private init(_ name: String, _ page: Page, _ words: String) {
        self.name = name
        self.page = page
        self.words = words
    }

    static func search(_ query: String) -> [SettingsEntry] {
        let asked = tokens(query)
        guard !asked.isEmpty else { return [] }
        // Every word typed must start a word of the title, the page or the extra words; titles come first
        let hits = all.filter { $0.page.available }.compactMap { e -> (entry: SettingsEntry, inTitle: Bool)? in
            let title = tokens(e.name), rest = tokens(e.page.name + " " + e.words)
            guard asked.allSatisfy({ q in (title + rest).contains { $0.hasPrefix(q) } }) else { return nil }
            return (e, asked.allSatisfy { q in title.contains { $0.hasPrefix(q) } })
        }
        return hits.filter(\.inTitle).map(\.entry) + hits.filter { !$0.inTitle }.map(\.entry)
    }

    /// Words without accents or capitals: "Étoiles" and "etoiles" are the same.
    private static func tokens(_ s: String) -> [String] {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    private static let all: [SettingsEntry] = [
        .init(String(localized: "Your first name"), .profile, "name nom prénom"),
        .init(String(localized: "My cinemas"), .profile, "favourite favorite star favoris préférés étoile"),
        .init(String(localized: "Your animal and birthday"), .profile, "sloth avatar date paresseux anniversaire"),
        .init(String(localized: "Whole body"), .profile, "animal full fox sloth stage renard paresseux corps entier scène"),
        .init(String(localized: "People you go with"), .profile, "friends companions amis accompagnants"),
        .init(String(localized: "Films page shows"), .profile, "list week liste semaine"),
        .init(String(localized: "Films page order"), .profile, "sort sorting tri trier classement"),
        .init(String(localized: "My stats"), .profile, "statistics habits story year month statistiques habitudes bilan"),
        .init(String(localized: "Version"), .films, "VO VF VOST original french dubbed subtitles language animated originale française doublé sous-titres langue animation"),
        .init(String(localized: "Hide films I've seen"), .films, "watched hidden masquer cacher vus"),
        .init(String(localized: "Cinema and home films"), .films, "tv apart merged OTW séparés réunis maison télé"),
        .init(String(localized: "How you rate films"), .films, "stars rating category half étoiles noter notes catégories"),
        .init(String(localized: "Colours"), .look, "color theme accent red couleur thème rouge"),
        .init(String(localized: "Appearance"), .look, "dark light mode automatic theme sombre clair nuit automatique thème"),
        .init(String(localized: "App icon"), .icon, "sloth seasons calendar logo paresseux saisons"),
        .init(String(localized: "Film count"), .look, "stage sign number total home scène panneau nombre maison"),
        .init(String(localized: "Colour of the home sign"), .look, "color second stage couleur scène panneau maison"),
        .init(String(localized: "This week's releases"), .notifications, "alert reminder slideshow day time tuesday alerte rappel sorties jour heure notification"),
        .init(String(localized: "Your cinemas"), .notifications, "new films changes alert nouveaux alerte notification"),
        .init(String(localized: "New film at a cinema you've finished"), .notifications, "alert alerte notification"),
        .init(String(localized: "Save plans to my calendar"), .calendar, "calendar google agenda calendrier reminder rappel"),
        .init(String(localized: "Show Sloth Cinema users' ratings"), .community, "community average everyone communauté moyenne notes"),
        .init(String(localized: "Share my ratings, anonymously"), .community, "privacy private leaderboard tournaments confidentialité vie privée classement tournois anonyme"),
        .init(String(localized: "Weekly cloud backup"), .backup, "save icloud sauvegarde cloud"),
        .init(String(localized: "Restore from a backup…"), .backup, "recover new phone cloud restaurer récupérer nouveau téléphone sauvegarde"),
        .init(String(localized: "Back up automatically to a folder…"), .backup, "save files icloud drive dossier fichiers sauvegarde"),
        .init(String(localized: "Share my lists (OTW, watched, plans)"), .backup, "export send exporter envoyer"),
        .init(String(localized: "Import from a screen recording"), .importing, "video vidéo enregistrement écran"),
        .init(String(localized: "Import paris-cinema.json"), .importing, "file claude fichier"),
        .init(String(localized: "Cinema for imported films"), .importing, "default défaut"),
        .init(String(localized: "Check for new films and times now"), .catalogue, "refresh update sessions actualiser mise à jour séances horaires"),
        .init(String(localized: "All-time films"), .catalogue, "history older old historique anciens"),
        .init(String(localized: "Report an issue"), .issue, "bug problem help idea contact feedback problème aide idée erreur"),
        .init(String(localized: "What's new"), .news, "update changes nouveautés mise à jour"),
        .init(String(localized: "Every feature"), .features, "help tour guide aide visite"),
        .init(String(localized: "Show the tour again"), .about, "tutorial help tutoriel aide visite"),
        .init(String(localized: "Set up again (name, cinemas, sorting)"), .about, "reset welcome start réinitialiser bienvenue recommencer"),
        .init(String(localized: "Share this app with…"), .about, "friend invite link ami inviter lien"),
        .init(String(localized: "Language and notifications"), .about, "french english permission français anglais langue"),
        .init(String(localized: "The data on GitHub"), .about, "source allociné information version build"),
    ]
}
