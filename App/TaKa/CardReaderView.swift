import SwiftUI
import TaKaCore

/// Shows one card, page by page. Handles full screen, keep-awake,
/// remembering the last page and saving favorites.
struct CardReaderView: View {
    @EnvironmentObject private var library: CardLibrary
    let card: Card

    @State private var page: Int
    @State private var chromeHidden = false

    @AppStorage(Prefs.keepAwake) private var keepAwake = false
    @AppStorage(Prefs.rememberLast) private var rememberLast = true
    @AppStorage(Prefs.lastCardID) private var lastCardID = ""
    @AppStorage(Prefs.lastPage) private var lastPage = 0
    @AppStorage(Prefs.favorites) private var favoritesRaw = ""

    init(card: Card, startPage: Int) {
        self.card = card
        let maxPage = max(card.pages.count - 1, 0)
        _page = State(initialValue: min(max(startPage, 0), maxPage))
    }

    var body: some View {
        content
            .navigationTitle(card.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(chromeHidden ? .hidden : .visible, for: .navigationBar)
            .statusBarHidden(chromeHidden)
            .persistentSystemOverlays(chromeHidden ? .hidden : .automatic)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    favoriteMenu
                    pageMenu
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
    }

    @ViewBuilder
    private var content: some View {
        switch card.source {
        case .builtIn:
            MarkdownPagerView(card: card, page: $page, onCenterTap: toggleChrome)
        case .userPDF:
            if let url = library.url(for: card) {
                PDFPagerView(url: url, page: $page, onCenterTap: toggleChrome)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
    }

    private var pageMenu: some View {
        Menu {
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
            Text(verbatim: "\(page + 1)/\(card.pages.count)")
                .monospacedDigit()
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
            Image(systemName: "star")
        }
        .accessibilityLabel(Text("Favorites"))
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
                        PageContentView(page: p, scale: textScale)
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
