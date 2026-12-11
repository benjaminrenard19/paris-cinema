import SwiftUI

// MARK: - Report an issue (Settings): a category, a sub-category and optional details, sent to Firebase

enum IssueCategory: String, CaseIterable, Identifiable {
    case showtimes, film, ratings, app, other
    var id: String { rawValue }

    var title: String {
        switch self {
        case .showtimes: String(localized: "Showtimes")
        case .film: String(localized: "Film info")
        case .ratings: String(localized: "Ratings")
        case .app: String(localized: "App")
        case .other: String(localized: "Other")
        }
    }

    var icon: String {
        switch self {
        case .showtimes: "clock"
        case .film: "film"
        case .ratings: "star"
        case .app: "iphone"
        case .other: "ellipsis.circle"
        }
    }

    /// (code sent to the database, label shown)
    var subcategories: [(code: String, title: String)] {
        switch self {
        case .showtimes: [("time", String(localized: "Wrong time")),
                          ("cinema", String(localized: "Cinema closed or wrong address")),
                          ("missing", String(localized: "Session missing")),
                          ("version", String(localized: "Wrong version (VO/VF)"))]
        case .film: [("poster", String(localized: "Wrong poster")),
                     ("story", String(localized: "Wrong synopsis")),
                     ("credits", String(localized: "Wrong cast or credits")),
                     ("details", String(localized: "Wrong running time or date"))]
        case .ratings: [("wrong", String(localized: "Wrong AlloCiné rating")),
                        ("missing", String(localized: "Missing rating"))]
        case .app: [("bug", String(localized: "Bug or crash")),
                    ("display", String(localized: "Display problem")),
                    ("idea", String(localized: "Idea"))]
        case .other: [("other", String(localized: "Other"))]
        }
    }
}

extension Community {
    /// issues/<random key> = {c: category, s: sub-category, t: details, v: app version, u: your anonymous id, ts}.
    /// Nobody can read them from the app: they're only seen in the Firebase console.
    func sendIssue(category: String, sub: String, text: String, version: String) async -> Bool {
        var doc: [String: Any] = ["c": category, "s": sub, "v": version, "ts": Int(Date().timeIntervalSince1970 * 1000)]
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { doc["t"] = String(t.prefix(2000)) }
        return await post("issues", doc)
    }
}

/// Settings › Report an issue.
struct IssueSettings: View {
    var body: some View {
        if FirebaseConfig.isSet {
            Section {
                NavigationLink {
                    IssueForm()
                } label: {
                    Label("Report an issue", systemImage: "flag")
                }
            } header: {
                Text("Help")
            } footer: {
                Text("A wrong time, a missing session, a bug or an idea: tell us and we'll fix it.")
            }
        }
    }
}

struct IssueForm: View {
    @Environment(\.dismiss) private var dismiss
    @State private var category: IssueCategory = .showtimes
    @State private var sub = IssueCategory.showtimes.subcategories[0].code
    @State private var text = ""
    @State private var sending = false
    @State private var sent = false
    @State private var failed = false
    @FocusState private var typing: Bool

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        Form {
            Section {
                Picker("Category", selection: $category) {
                    ForEach(IssueCategory.allCases) { c in
                        Label(c.title, systemImage: c.icon).tag(c)
                    }
                }
                .onChange(of: category) { _, c in sub = c.subcategories[0].code }
                if category.subcategories.count > 1 {
                    Picker("Sub-category", selection: $sub) {
                        ForEach(category.subcategories, id: \.code) { s in
                            Text(s.title).tag(s.code)
                        }
                    }
                }
            }

            Section {
                TextField("Which film, cinema or screen? What did you expect?", text: $text, axis: .vertical)
                    .lineLimit(4...10)
                    .focused($typing)
            } header: {
                Text("Details (optional)")
            }

            Section {
                Button {
                    typing = false
                    sending = true
                    failed = false
                    Task {
                        let ok = await Community.shared.sendIssue(category: category.rawValue, sub: sub, text: text, version: version)
                        sending = false
                        if ok {
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            sent = true
                        } else {
                            failed = true
                        }
                    }
                } label: {
                    HStack {
                        Spacer()
                        if sending { ProgressView() } else { Text("Send").bold() }
                        Spacer()
                    }
                }
                .disabled(sending)
            } footer: {
                if failed {
                    Text("Couldn't send it. Check your connection and try again.").foregroundStyle(.red)
                } else {
                    Text("Sent without your name, with the app version.")
                }
            }
        }
        .navigationTitle("Report an issue")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Thank you!", isPresented: $sent) {
            Button("OK") { dismiss() }
        } message: {
            Text("Your report has been sent.")
        }
    }
}
