import SwiftUI
import TaKaCore

/// Tools reachable from the card list.
enum ToolRoute: Hashable {
    case speller
    case dtgCalculator
}

/// Card list with DTG clock, favorites, categories, tools, search and import.
struct ContentView: View {
    @EnvironmentObject private var library: CardLibrary
    @Environment(\.theme) private var theme

    @AppStorage(Prefs.showDTG) private var showDTG = true
    @AppStorage(Prefs.dtgStyle) private var dtgStyleRaw = DTGStyle.local.rawValue
    @AppStorage(Prefs.favorites) private var favoritesRaw = ""
    @AppStorage(Prefs.rememberLast) private var rememberLast = true
    @AppStorage(Prefs.lastCardID) private var lastCardID = ""
    @AppStorage(Prefs.lastPage) private var lastPage = 0
    @AppStorage(Prefs.onboardingDone) private var onboardingDone = false

    @State private var query = ""
    @State private var path = NavigationPath()
    @State private var showSettings = false
    @State private var showImporter = false
    @State private var renaming: Card?
    @State private var renameText = ""
    @State private var deleting: Card?

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if query.trimmingCharacters(in: .whitespaces).isEmpty {
                        mainSections
                    } else {
                        searchResults
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("TaKa")
            .searchable(text: $query, prompt: Text("Search all cards"))
            .navigationDestination(for: ReaderTarget.self) { target in
                ReaderScreen(target: target)
            }
            .navigationDestination(for: ToolRoute.self) { route in
                switch route {
                case .speller: SpellerView()
                case .dtgCalculator: DTGCalculatorView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showImporter = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(Text("Import card"))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel(Text("Settings"))
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(library)
                    .appAppearance()
            }
            .sheet(isPresented: Binding(get: { !onboardingDone }, set: { if !$0 { onboardingDone = true } })) {
                OnboardingView { onboardingDone = true }
                    .appAppearance()
            }
            .fullScreenCover(item: $library.importSession) { session in
                ImportEditorView(session: session)
                    .environmentObject(library)
                    .appAppearance()
            }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.pdf, .image],
                          allowsMultipleSelection: false) { result in
                if case .success(let urls) = result, let url = urls.first {
                    library.beginImport(from: url)
                }
            }
            .alert(Text("Import failed"),
                   isPresented: Binding(get: { library.lastError != nil },
                                        set: { if !$0 { library.lastError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(library.lastError ?? "")
            }
            .alert(Text("Rename card"),
                   isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("Card name", text: $renameText)
                Button("Save") {
                    if let card = renaming { library.rename(card, to: renameText) }
                    renaming = nil
                }
                Button("Cancel", role: .cancel) { renaming = nil }
            }
            .confirmationDialog(Text("Delete card?"),
                                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                                titleVisibility: .visible,
                                presenting: deleting) { card in
                Button("Delete", role: .destructive) {
                    library.delete(card)
                    deleting = nil
                }
            } message: { card in
                Text("“\(card.title)” will be removed from this device. This cannot be undone.")
            }
        }
    }

    // MARK: Sections

    @ViewBuilder
    private var mainSections: some View {
        if showDTG {
            DTGHeroView(styleRaw: $dtgStyleRaw)
        }

        let favorites = FavoriteSlots.decode(favoritesRaw)
        if favorites.contains(where: { $0 != nil }) {
            section("Favorites") {
                FavoritesGrid(favorites: favorites) { fav in
                    path.append(ReaderTarget(cardID: fav.cardID, page: fav.page))
                }
            }
        }

        let basics = library.builtInCards.filter { $0.category == .grundlagen }
        if !basics.isEmpty {
            section("Basics") { cardGroup(basics) }
        }

        let radioTech = library.builtInCards.filter { $0.category == .funk || $0.category == .technik }
        if !radioTech.isEmpty {
            section("Radio & technical") { cardGroup(radioTech) }
        }

        section("Tools") {
            VStack(spacing: 0) {
                toolRow(title: "Spelling helper", subtitle: "Spell a word, BOS or ICAO", systemImage: "character.textbox", route: .speller)
                Divider()
                    .overlay(theme.separator)
                    .padding(.leading, 72)
                toolRow(title: "DTG calculator", subtitle: "Date ↔ DTG", systemImage: "clock.arrow.2.circlepath", route: .dtgCalculator)
            }
            .background(theme.card, in: RoundedRectangle(cornerRadius: 18))
        }

        section("My cards") {
            if library.userCards.isEmpty {
                Button { showImporter = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "plus.rectangle.on.folder")
                            .font(.title3)
                        Text("Add your own cards as PDF or image.")
                            .font(.subheadline)
                            .multilineTextAlignment(.leading)
                        Spacer()
                    }
                    .padding(16)
                    .foregroundStyle(theme.secondaryText)
                    .background(RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(theme.separator, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
                }
                .buttonStyle(.plain)
            } else {
                cardGroup(library.userCards, editable: true)
            }
        }

        let info = library.builtInCards.filter { $0.category == .info }
        if !info.isEmpty {
            section("Info") { cardGroup(info) }
        }
    }

    private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.footnote.weight(.bold))
                .textCase(.uppercase)
                .tracking(0.8)
                .foregroundStyle(theme.secondaryText)
                .padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func cardGroup(_ cards: [Card], editable: Bool = false) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                cardRow(card, editable: editable)
                if index < cards.count - 1 {
                    Divider()
                        .overlay(theme.separator)
                        .padding(.leading, 72)
                }
            }
        }
        .background(theme.card, in: RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder
    private func cardRow(_ card: Card, editable: Bool) -> some View {
        let isLast = rememberLast && card.id == lastCardID
        let accent = theme.accent(card.category)
        let row = NavigationLink(value: ReaderTarget(cardID: card.id, page: isLast ? lastPage : 0)) {
            HStack(spacing: 14) {
                Image(systemName: card.icon ?? "doc.text")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(accent)
                    .frame(width: 42, height: 42)
                    .background(theme.iconBackground(accent), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text(card.title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(theme.text)
                        .multilineTextAlignment(.leading)
                    Group {
                        if let subtitle = card.subtitle {
                            Text(subtitle)
                        } else if card.category == .user {
                            Text("My card · \(card.pages.count) pages")
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryText)
                    .multilineTextAlignment(.leading)
                    if isLast {
                        Label("Last read", systemImage: "bookmark.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(accent)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(theme.secondaryText.opacity(0.6))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)

        if editable {
            row.contextMenu {
                Button {
                    renameText = card.title
                    renaming = card
                } label: {
                    Label("Rename", systemImage: "pencil")
                }
                if library.canEditLayout(card) {
                    Button {
                        library.beginEditing(card)
                    } label: {
                        Label("Select areas again", systemImage: "crop")
                    }
                }
                Button(role: .destructive) {
                    deleting = card
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        } else {
            row
        }
    }

    /// A tool, shown like a card row so all sections look the same.
    private func toolRow(title: LocalizedStringKey, subtitle: LocalizedStringKey, systemImage: String, route: ToolRoute) -> some View {
        NavigationLink(value: route) {
            HStack(spacing: 14) {
                Image(systemName: systemImage)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(theme.toolAccent)
                    .frame(width: 42, height: 42)
                    .background(theme.iconBackground(theme.toolAccent), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(theme.text)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(theme.secondaryText)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(theme.secondaryText.opacity(0.6))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var searchResults: some View {
        let hits = CardSearch.search(query, in: library.allCards)
        if hits.isEmpty {
            Text("No results")
                .foregroundStyle(theme.secondaryText)
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
        } else {
            VStack(spacing: 0) {
                ForEach(Array(hits.enumerated()), id: \.element.id) { index, hit in
                    NavigationLink(value: ReaderTarget(cardID: hit.cardID, page: hit.pageIndex)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: "\(hit.cardTitle) – \(hit.pageTitle)")
                                .font(.headline)
                                .foregroundStyle(theme.text)
                            Text(hit.snippet)
                                .font(.footnote)
                                .foregroundStyle(theme.secondaryText)
                                .lineLimit(3)
                        }
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if index < hits.count - 1 {
                        Divider().overlay(theme.separator).padding(.leading, 16)
                    }
                }
            }
            .background(theme.card, in: RoundedRectangle(cornerRadius: 18))
        }
    }
}

/// Large DTG clock. Tap to switch the format, hold to copy the current DTG.
struct DTGHeroView: View {
    @Environment(\.theme) private var theme
    @Binding var styleRaw: String
    @State private var showCopied = false
    @State private var feedbackTrigger = 0

    private var style: DTGStyle {
        DTGStyle(rawValue: styleRaw) ?? .local
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Tactical time · \(Text(style.label))")
                    Spacer()
                    if showCopied {
                        Label("Copied", systemImage: "checkmark")
                    } else {
                        Label("Format", systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(theme.heroSecondary)

                Text(verbatim: DTG.format(context.date, style: style))
                    .font(.system(size: 40, weight: .bold, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
                    .foregroundStyle(theme.heroText)

                Text(verbatim: Self.dateLine(context.date, style: style))
                    .font(.subheadline)
                    .foregroundStyle(theme.heroSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.heroBackground, in: RoundedRectangle(cornerRadius: 22))
            .overlay {
                if theme.isNight {
                    RoundedRectangle(cornerRadius: 22).stroke(theme.tableBorder, lineWidth: 1)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 22))
            .onTapGesture { nextStyle() }
            .onLongPressGesture(minimumDuration: 0.5) { copy() }
            .accessibilityElement(children: .combine)
            .accessibilityHint(Text("Tap to change format, hold to copy."))
            .accessibilityAddTraits(.isButton)
        }
        .sensoryFeedback(.selection, trigger: styleRaw)
        .sensoryFeedback(.success, trigger: feedbackTrigger)
    }

    private static let localFormatter: DateFormatter = {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEEdMMMyyyyHHmm")
        return f
    }()

    private static let utcFormatter: DateFormatter = {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEEdMMMyyyyHHmm")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        return f
    }()

    static func dateLine(_ date: Date, style: DTGStyle) -> String {
        style == .utc ? utcFormatter.string(from: date) + " UTC" : localFormatter.string(from: date)
    }

    private func nextStyle() {
        let all = DTGStyle.allCases
        let index = all.firstIndex(of: style) ?? 0
        withAnimation { styleRaw = all[(index + 1) % all.count].rawValue }
    }

    private func copy() {
        UIPasteboard.general.string = DTG.format(Date(), style: style)
        feedbackTrigger += 1
        withAnimation { showCopied = true }
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation { showCopied = false }
        }
    }
}

extension DTGStyle {
    var label: LocalizedStringKey {
        switch self {
        case .local: return "Local"
        case .localWithZone: return "Local + zone"
        case .utc: return "UTC (Zulu)"
        }
    }
}

/// Looks up the card for a navigation target.
struct ReaderScreen: View {
    @EnvironmentObject private var library: CardLibrary
    let target: ReaderTarget

    var body: some View {
        if let card = library.card(withID: target.cardID) {
            CardReaderView(card: card, startPage: target.page)
        } else {
            ContentUnavailableView("Card not found", systemImage: "questionmark.folder")
        }
    }
}
