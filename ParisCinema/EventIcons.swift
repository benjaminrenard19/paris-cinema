import SwiftUI

// MARK: - Calendar icons: the app icon can follow the seasons, Paris moments and awards season
//
// Settings › Colours and stage › App icon has one tick per group. None is ticked at first, which keeps the icon of your colour
// (Theme.iconName). With a group ticked, Theme.scheduleIcon puts on that group's icon while its dates last:
// awards first, then Paris moments, then the season. iOS changes an icon only while the app is open, and
// shows a short notice each time, so the change happens the first time you open the app in a new period.
//
// The icons are made by scripts/event_icons.swift from the designs in scripts/event_icons/<Name>.svg:
// AppIcon-<Name> (the icon) and IconPreview-<Name> (a small copy shown here).

enum IconGroup: String, CaseIterable, Identifiable {
    case seasons, moments, awards

    var id: String { rawValue }

    var title: String {
        switch self {
        case .seasons: return String(localized: "Seasons")
        case .moments: return String(localized: "Paris moments")
        case .awards: return String(localized: "Awards season")
        }
    }

    var detail: String {
        switch self {
        case .seasons: return String(localized: "Winter, spring, open-air summer, autumn and Christmas.")
        case .moments: return String(localized: "Valentine's week, the Fête du Cinéma and Halloween.")
        case .awards: return String(localized: "César and Oscars: nomination day, the ballot, and the week of each ceremony.")
        }
    }

    var icons: [EventIcon] { EventIcon.all.filter { $0.group == self } }
}

struct EventIcon: Identifiable, Hashable {
    /// AppIcon-<name> and IconPreview-<name> in the asset catalog.
    let name: String
    let group: IconGroup
    let title: String
    let when: String

    var id: String { name }
    var iconName: String { "AppIcon-" + name }
    var preview: String { "IconPreview-" + name }

    static let all: [EventIcon] = [
        EventIcon(name: "Winter", group: .seasons, title: String(localized: "Winter"), when: String(localized: "6 January to 20 March")),
        EventIcon(name: "Spring", group: .seasons, title: String(localized: "Spring"), when: String(localized: "21 March to 30 June")),
        EventIcon(name: "Summer", group: .seasons, title: String(localized: "Open-air summer"), when: String(localized: "July and August")),
        EventIcon(name: "Autumn", group: .seasons, title: String(localized: "Autumn"), when: String(localized: "September to November")),
        EventIcon(name: "Christmas", group: .seasons, title: String(localized: "Christmas"), when: String(localized: "1 December to 5 January")),
        EventIcon(name: "Valentine", group: .moments, title: String(localized: "Valentine's week"), when: String(localized: "10 to 15 February")),
        EventIcon(name: "FeteCinema", group: .moments, title: String(localized: "Fête du Cinéma"), when: String(localized: "Its four days, from the last Sunday of June")),
        EventIcon(name: "Halloween", group: .moments, title: String(localized: "Halloween"), when: String(localized: "24 October to 1 November")),
        EventIcon(name: "Nominations", group: .awards, title: String(localized: "Nomination day"), when: String(localized: "The day the César or Oscar nominations come out, and the next two")),
        EventIcon(name: "Ballot", group: .awards, title: String(localized: "Ballot open"), when: String(localized: "Between the nominations and the week of the ceremony")),
        EventIcon(name: "Cesar", group: .awards, title: String(localized: "César night"), when: String(localized: "The week of the César ceremony")),
        EventIcon(name: "Oscars", group: .awards, title: String(localized: "Oscars night"), when: String(localized: "The week of the Oscars ceremony")),
    ]

    static func named(_ n: String) -> EventIcon { all.first { $0.name == n }! }
}

@MainActor
@Observable
final class EventIcons {
    static let shared = EventIcons()
    private static let key = "iconGroups"

    /// The ticked groups. Empty (the default): the icon of your colour, all year.
    var groups: Set<IconGroup> {
        didSet {
            UserDefaults.standard.set(groups.map(\.rawValue).sorted(), forKey: EventIcons.key)
            Theme.shared.scheduleIcon()
        }
    }

    private init() {
        let raw = UserDefaults.standard.stringArray(forKey: EventIcons.key) ?? []
        groups = Set(raw.compactMap(IconGroup.init(rawValue:)))
    }

    func toggle(_ g: IconGroup) {
        if groups.contains(g) { groups.remove(g) } else { groups.insert(g) }
    }

    /// The calendar icon to show today, if a ticked group has one now.
    func current(on day: String = D.today) -> EventIcon? {
        let order: [IconGroup] = [.awards, .moments, .seasons]
        for g in order where groups.contains(g) {
            if let icon = EventIcons.icon(of: g, on: day) { return icon }
        }
        return nil
    }

    /// The icon a group has on a day, ticked or not (Settings shows what each group would put on today).
    static func icon(of group: IconGroup, on day: String) -> EventIcon? {
        let md = String(day.suffix(5))          // "MM-dd"
        switch group {
        case .seasons:
            if md >= "12-01" || md <= "01-05" { return .named("Christmas") }
            if md <= "03-20" { return .named("Winter") }
            if md <= "06-30" { return .named("Spring") }
            if md <= "08-31" { return .named("Summer") }
            return .named("Autumn")
        case .moments:
            if md >= "02-10" && md <= "02-15" { return .named("Valentine") }
            if md >= "10-24" && md <= "11-01" { return .named("Halloween") }
            let start = fete(year: String(day.prefix(4)))
            if day >= start && day <= D.addDays(start, 3) { return .named("FeteCinema") }
            return nil
        case .awards:
            let dated = Awards.shared.ceremonies.compactMap { c -> (kind: String, nominations: String, date: String)? in
                guard let n = c.nominations, let d = c.date, D.isDay(n), D.isDay(d) else { return nil }
                return (c.kind, n, d)
            }
            // The ceremony's week first (to the day after: the Oscars end in the morning in Paris)
            for c in dated where day >= D.addDays(c.date, -6) && day <= D.addDays(c.date, 1) {
                return .named(c.kind == "oscars" ? "Oscars" : "Cesar")
            }
            for c in dated where day >= c.nominations && day <= D.addDays(c.nominations, 2) { return .named("Nominations") }
            for c in dated where day > D.addDays(c.nominations, 2) && day < D.addDays(c.date, -6) { return .named("Ballot") }
            return nil
        }
    }

    /// The Fête du Cinéma's first day: the last Sunday of June.
    nonisolated static func fete(year: String) -> String {
        var day = year + "-06-30"
        while let d = D.date(day), Calendar(identifier: .gregorian).component(.weekday, from: d) != 1 {
            day = D.addDays(day, -1)
        }
        return day
    }
}

// MARK: - Choosing: the ticks, with every icon of each group to look at

/// One tick per group, with the group's icons underneath. Used in Settings, on first launch and after the update.
/// Tapping an icon sets `shown`: the list around it shows it larger (`.iconPreview`), once for all the groups,
/// since a sheet on each group's section would make them fight over the same tap.
struct IconGroupPicker: View {
    @Binding var shown: EventIcon?
    private var model: EventIcons { EventIcons.shared }

    var body: some View {
        ForEach(IconGroup.allCases) { g in
            Section {
                Button {
                    withAnimation { model.toggle(g) }
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: model.groups.contains(g) ? "checkmark.square.fill" : "square")
                            .font(.title2)
                            .foregroundStyle(model.groups.contains(g) ? Color.themeInk : .secondary)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(g.title).font(.headline).foregroundStyle(.primary)
                            Text(g.detail).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(model.groups.contains(g) ? [.isSelected] : [])
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(g.icons) { icon in
                            Button { shown = icon } label: {
                                VStack(spacing: 6) {
                                    IconImage(name: icon.preview, size: 64)
                                    Text(icon.title).font(.caption2).foregroundStyle(.secondary)
                                        .lineLimit(1).frame(width: 76)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(icon.title)
                            .accessibilityHint(String(localized: "Shows the icon larger"))
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
        }
    }
}

extension View {
    /// The larger preview of the icon tapped in an IconGroupPicker.
    func iconPreview(_ shown: Binding<EventIcon?>) -> some View {
        sheet(item: shown) { icon in
            IconPreviewSheet(icon: icon).presentationDetents([.medium])
        }
    }
}

/// An icon's preview, rounded like on the home screen.
struct IconImage: View {
    let name: String
    let size: CGFloat

    var body: some View {
        Image(name).resizable().frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous).strokeBorder(.secondary.opacity(0.25), lineWidth: 0.5))
            .accessibilityHidden(true)
    }
}

struct IconPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    let icon: EventIcon

    var body: some View {
        VStack(spacing: 16) {
            IconImage(name: icon.preview, size: 180)
                .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
                .padding(.top, 28)
            Text(icon.title).font(.system(.title2, design: .serif).weight(.bold))
            Text(icon.when).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Text(icon.group.title).font(.caption.weight(.semibold)).textCase(.uppercase).tracking(1.5)
                .foregroundStyle(Color.themeInk)
            Spacer()
            Button("Close") { dismiss() }.padding(.bottom, 16)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
    }
}

/// Settings › Colours and stage › App icon.
struct AppIconSettingsView: View {
    @State private var shown: EventIcon?

    var body: some View {
        List {
            Section {
                HStack(spacing: 14) {
                    IconImage(name: todayPreview, size: 56)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Your icon today").font(.subheadline).foregroundStyle(.secondary)
                        Text(todayTitle).font(.headline)
                    }
                }
            } footer: {
                Text("Tick a group and the icon changes on its dates, then goes back to the icon of your colour. iOS shows a short notice each time it changes, the first time you open the app in a new period.")
            }
            IconGroupPicker(shown: $shown)
            Section {
                Button("Tick all") { EventIcons.shared.groups = Set(IconGroup.allCases) }
                    .disabled(EventIcons.shared.groups.count == IconGroup.allCases.count)
                Button("Keep the icon of my colour") { EventIcons.shared.groups = [] }
                    .disabled(EventIcons.shared.groups.isEmpty)
            }
        }
        .iconPreview($shown)
        .navigationTitle("App icon")
    }

    private var todayPreview: String {
        if let e = EventIcons.shared.current() { return e.preview }
        return (Theme.iconName(for: Theme.shared.hex) ?? "AppIcon").replacingOccurrences(of: "AppIcon", with: "Logo")
    }

    private var todayTitle: String {
        EventIcons.shared.current()?.title ?? String(localized: "The icon of your colour")
    }
}

/// After the update: the same choice, in a sheet of its own.
struct AppIconSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            AppIconSettingsView()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                }
        }
    }
}
