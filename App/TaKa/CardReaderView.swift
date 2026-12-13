import SwiftUI
import TaKaCore

extension CardCategory {
    var label: LocalizedStringKey {
        switch self {
        case .grundlagen: return "Basics"
        case .funk: return "Radio"
        case .technik: return "Technical"
        case .info: return "Info"
        case .user: return "My card"
        }
    }
}

/// Shows one card, page by page. Handles full screen, keep-awake,
/// remembering the last page and saving favorites.
struct CardReaderView: View {
    @EnvironmentObject private var library: CardLibrary
    @Environment(\.theme) private var theme
    let card: Card

    @State private var page: Int
    @State private var chromeHidden = false

    @AppStorage(Prefs.keepAwake) private var keepAwake = false
    @AppStorage(Prefs.rememberLast) private var rememberLast = true
    @AppStorage(Prefs.lastCardID) private var lastCardID = ""
    @AppStorage(Prefs.lastPage) private var lastPage = 0
    @AppStorage(Prefs.favorites) private var favoritesRaw = ""
    @AppStorage(Prefs.nightPDFStyle) private var nightStyleRaw = NightPDFStyle.inverted.rawValue

    private var nightStyle: NightPDFStyle {
        NightPDFStyle(rawValue: nightStyleRaw) ?? .inverted
    }

    init(card: Card, startPage: Int) {
        self.card = card
        let maxPage = max(card.pages.count - 1, 0)
        _page = State(initialValue: min(max(startPage, 0), maxPage))
    }

    private var accent: Color { theme.accent(card.category) }

    var body: some View {
        VStack(spacing: 0) {
            if !chromeHidden {
                progressBar
            }
            content
        }
        .background(theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(chromeHidden ? .hidden : .visible, for: .navigationBar)
        .statusBarHidden(chromeHidden)
        .persistentSystemOverlays(chromeHidden ? .hidden : .automatic)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text(card.category.label)
                        .font(.caption2.weight(.bold))
                        .textCase(.uppercase)
                        .tracking(0.8)
                        .foregroundStyle(accent)
                    Text(card.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(theme.text)
                        .lineLimit(1)
                }
                .accessibilityElement(children: .combine)
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                favoriteMenu
                pageMenu
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !chromeHidden && card.pages.count > 1 {
                bottomBar
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = keepAwake
            remember()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: page) {
            remember()
        }
        .sensoryFeedback(.selection, trigger: page)
    }

    @ViewBuilder
    private var content: some View {
        switch card.source {
        case .builtIn:
            MarkdownPagerView(card: card, page: $page, onCenterTap: toggleChrome)
        case .userPDF:
            if let url = library.url(for: card) {
                PDFPagerView(url: url, page: $page,
                             nightStyle: theme.isNight ? nightStyle : nil,
                             onCenterTap: toggleChrome)
                    .modifier(NightPDFModifier(active: theme.isNight))
                    .ignoresSafeArea(edges: .bottom)
            }
        }
    }

    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(theme.iconBackground(accent))
                Capsule().fill(accent)
                    .frame(width: geo.size.width * CGFloat(page + 1) / CGFloat(max(card.pages.count, 1)))
                    .animation(.easeInOut(duration: 0.2), value: page)
            }
        }
        .frame(height: 4)
        .padding(.horizontal, 16)
        .padding(.top, 2)
        .accessibilityHidden(true)
    }

    private var bottomBar: some View {
        HStack {
            Button {
                withAnimation { page = max(page - 1, 0) }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .background(theme.card, in: Circle())
            }
            .disabled(page == 0)
            .accessibilityLabel(Text("Previous page"))

            Spacer()
            VStack(spacing: 6) {
                if card.pages.count <= 12 {
                    HStack(spacing: 6) {
                        ForEach(0..<card.pages.count, id: \.self) { index in
                            Capsule()
                                .fill(index == page ? accent : theme.secondaryText.opacity(0.3))
                                .frame(width: index == page ? 20 : 7, height: 7)
                        }
                    }
                    .animation(.easeInOut(duration: 0.2), value: page)
                    .accessibilityHidden(true)
                }
                Text("Page \(page + 1) of \(card.pages.count)")
                    .font(.footnote)
                    .foregroundStyle(theme.secondaryText)
            }
            Spacer()

            Button {
                withAnimation { page = min(page + 1, card.pages.count - 1) }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.headline)
                    .foregroundStyle(theme.isNight ? theme.text : .white)
                    .frame(width: 44, height: 44)
                    .background(theme.isNight ? theme.card : accent, in: Circle())
            }
            .disabled(page >= card.pages.count - 1)
            .accessibilityLabel(Text("Next page"))
        }
        .foregroundStyle(theme.text)
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(theme.background)
        .overlay(alignment: .top) {
            Rectangle().fill(theme.separator).frame(height: 0.5)
        }
    }

    private var pageMenu: some View {
        Menu {
            if theme.isNight, case .userPDF = card.source {
                Picker(selection: $nightStyleRaw) {
                    ForEach(NightPDFStyle.allCases) { style in
                        Text(style.label).tag(style.rawValue)
                    }
                } label: {
                    Label("Night view of PDFs", systemImage: "moon")
                }
                .pickerStyle(.menu)
                Divider()
            }
            ForEach(card.pages, id: \.index) { p in
                Button {
                    page = p.index
                } label: {
                    if p.index == page {
                        Label(p.title, systemImage: "checkmark")
                    } else {
                        Text(p.title)
                    }
                }
            }
        } label: {
            Image(systemName: "list.bullet")
        }
        .accessibilityLabel(Text("Pages"))
    }

    private var favoriteMenu: some View {
        Menu {
            ForEach(0..<FavoriteSlots.count, id: \.self) { slot in
                Button {
                    setFavorite(slot)
                } label: {
                    Text("Save as favorite \(slot + 1)")
                }
            }
        } label: {
            Image(systemName: isFavorite ? "star.fill" : "star")
        }
        .accessibilityLabel(Text("Favorites"))
    }

    private var isFavorite: Bool {
        FavoriteSlots.decode(favoritesRaw).contains { $0?.cardID == card.id && $0?.page == page }
    }

    private func toggleChrome() {
        withAnimation(.easeInOut(duration: 0.2)) { chromeHidden.toggle() }
    }

    private func remember() {
        guard rememberLast else { return }
        lastCardID = card.id
        lastPage = page
    }

    private func setFavorite(_ slot: Int) {
        var slots = FavoriteSlots.decode(favoritesRaw)
        slots[slot] = Favorite(cardID: card.id, page: page)
        favoritesRaw = FavoriteSlots.encode(slots)
    }
}

/// Native pages for Markdown cards: swipe or tap the left/right edge to turn
/// pages, tap the middle for full screen, pinch to change text size.
struct MarkdownPagerView: View {
    let card: Card
    @Binding var page: Int
    let onCenterTap: () -> Void

    @AppStorage(Prefs.textScale) private var textScale = 1.0
    @State private var pinchStartScale: Double?

    var body: some View {
        GeometryReader { geo in
            TabView(selection: $page) {
                ForEach(card.pages, id: \.index) { p in
                    ScrollView {
                        PageContentView(page: p, category: card.category, scale: textScale)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 16)
                            .frame(maxWidth: .infinity, minHeight: geo.size.height, alignment: .topLeading)
                            .contentShape(Rectangle())
                            .onTapGesture { location in
                                handleTap(x: location.x, width: geo.size.width)
                            }
                    }
                    .tag(p.index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { value in
                        if pinchStartScale == nil { pinchStartScale = textScale }
                        let next = (pinchStartScale ?? 1.0) * Double(value.magnification)
                        textScale = min(max(next, 0.7), 2.5)
                    }
                    .onEnded { _ in pinchStartScale = nil }
            )
        }
    }

    private func handleTap(x: CGFloat, width: CGFloat) {
        let edge = min(width * 0.22, 90)
        if x < edge {
            withAnimation { page = max(page - 1, 0) }
        } else if x > width - edge {
            withAnimation { page = min(page + 1, card.pages.count - 1) }
        } else {
            onCenterTap()
        }
    }
}
