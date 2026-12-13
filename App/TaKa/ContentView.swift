import SwiftUI
import TaKaCore

/// Card list with DTG clock, favorites, search and import.
struct ContentView: View {
    @EnvironmentObject private var library: CardLibrary

    @AppStorage(Prefs.showDTG) private var showDTG = true
    @AppStorage(Prefs.dtgStyle) private var dtgStyleRaw = DTGStyle.local.rawValue
    @AppStorage(Prefs.favorites) private var favoritesRaw = ""
    @AppStorage(Prefs.rememberLast) private var rememberLast = true
    @AppStorage(Prefs.lastCardID) private var lastCardID = ""
    @AppStorage(Prefs.lastPage) private var lastPage = 0

    @State private var query = ""
    @State private var path = NavigationPath()
    @State private var showSettings = false
    @State private var showImporter = false

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    mainSections
                } else {
                    searchResults
                }
            }
            .navigationTitle("TaKa")
            .searchable(text: $query, prompt: Text("Search all cards"))
            .navigationDestination(for: ReaderTarget.self) { target in
                ReaderScreen(target: target)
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
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.pdf, .image],
                          allowsMultipleSelection: true) { result in
                if case .success(let urls) = result {
                    urls.forEach { library.importFile(at: $0) }
                }
            }
            .alert(Text("Import failed"),
                   isPresented: Binding(get: { library.lastError != nil },
                                        set: { if !$0 { library.lastError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(library.lastError ?? "")
            }
        }
    }

    // MARK: Sections

    @ViewBuilder
    private var mainSections: some View {
        if showDTG {
            Section {
                DTGClockView(styleRaw: $dtgStyleRaw)
            }
        }

        let favorites = FavoriteSlots.decode(favoritesRaw)
        if favorites.contains(where: { $0 != nil }) {
            Section {
                FavoritesGrid(favorites: favorites) { fav in
                    path.append(ReaderTarget(cardID: fav.cardID, page: fav.page))
                }
            }
        }

        Section("Cards") {
            ForEach(library.builtInCards) { card in
                cardRow(card)
            }
        }

        Section("My cards") {
            if library.userCards.isEmpty {
                Text("Add your own cards as PDF or image with +.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(library.userCards) { card in
                cardRow(card)
            }
            .onDelete { offsets in
                let doomed = offsets.map { library.userCards[$0] }
                doomed.forEach { library.delete($0) }
            }
        }
    }

    @ViewBuilder
    private var searchResults: some View {
        let hits = CardSearch.search(query, in: library.allCards)
        if hits.isEmpty {
            Text("No results")
                .foregroundStyle(.secondary)
        }
        ForEach(hits) { hit in
            NavigationLink(value: ReaderTarget(cardID: hit.cardID, page: hit.pageIndex)) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: "\(hit.cardTitle) – \(hit.pageTitle)")
                        .font(.headline)
                    Text(hit.snippet)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
        }
    }

    private func cardRow(_ card: Card) -> some View {
        let isLast = rememberLast && card.id == lastCardID
        return NavigationLink(value: ReaderTarget(cardID: card.id, page: isLast ? lastPage : 0)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(card.title)
                    .font(.headline)
                if let subtitle = card.subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .listRowBackground(isLast ? Color.accentColor.opacity(0.15) : nil)
    }
}

/// Live DTG clock. Tap to switch the format, hold to copy the current DTG.
struct DTGClockView: View {
    @Binding var styleRaw: String
    @State private var showCopied = false
    @State private var feedbackTrigger = 0

    private var style: DTGStyle {
        DTGStyle(rawValue: styleRaw) ?? .local
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack {
                Image(systemName: "clock")
                    .foregroundStyle(.secondary)
                Text(verbatim: DTG.format(context.date, style: style))
                    .font(.system(.title2, design: .monospaced).weight(.semibold))
                    .contentTransition(.numericText())
                Spacer()
                Group {
                    if showCopied {
                        Label("Copied", systemImage: "checkmark")
                    } else {
                        Label(style.label, systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .onTapGesture { nextStyle() }
            .onLongPressGesture(minimumDuration: 0.5) { copy() }
            .accessibilityElement(children: .combine)
            .accessibilityHint(Text("Tap to change format, hold to copy."))
            .accessibilityAddTraits(.isButton)
        }
        .sensoryFeedback(.selection, trigger: styleRaw)
        .sensoryFeedback(.success, trigger: feedbackTrigger)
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
