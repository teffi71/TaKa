import SwiftUI
import TaKaCore

struct Favorite: Codable, Hashable {
    var cardID: String
    var page: Int
}

/// Four favorite slots, stored as a JSON string in UserDefaults.
enum FavoriteSlots {
    static let count = 4

    static func decode(_ raw: String) -> [Favorite?] {
        var slots: [Favorite?] = Array(repeating: nil, count: count)
        guard let data = raw.data(using: .utf8),
              let stored = try? JSONDecoder().decode([Favorite?].self, from: data) else { return slots }
        for (i, fav) in stored.prefix(count).enumerated() { slots[i] = fav }
        return slots
    }

    static func encode(_ slots: [Favorite?]) -> String {
        guard let data = try? JSONEncoder().encode(slots),
              let string = String(data: data, encoding: .utf8) else { return "" }
        return string
    }
}

/// Tiles above the card list, coloured by the card's category.
struct FavoritesGrid: View {
    @EnvironmentObject private var library: CardLibrary
    @Environment(\.theme) private var theme
    let favorites: [Favorite?]
    let open: (Favorite) -> Void

    private var entries: [(Favorite, Card)] {
        favorites.compactMap { fav in
            guard let fav, let card = library.card(withID: fav.cardID) else { return nil }
            return (fav, card)
        }
    }

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(Array(entries.enumerated()), id: \.offset) { _, entry in
                let fav = entry.0
                let card = entry.1
                Button { open(fav) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(card.title)
                            .font(.subheadline.bold())
                            .lineLimit(1)
                        Text(pageTitle(card, fav.page))
                            .font(.caption)
                            .lineLimit(1)
                            .opacity(0.85)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(12)
                    .foregroundStyle(theme.tileText)
                    .background(theme.tileBackground(card.category), in: RoundedRectangle(cornerRadius: 16))
                    .overlay {
                        if theme.isNight {
                            RoundedRectangle(cornerRadius: 16).stroke(theme.tableBorder, lineWidth: 1)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            if entries.count < FavoriteSlots.count {
                HStack(spacing: 8) {
                    Image(systemName: "star")
                    Text("Tap the star on a page")
                        .font(.caption.weight(.semibold))
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(12)
                .foregroundStyle(theme.secondaryText)
                .background(RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(theme.separator, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func pageTitle(_ card: Card, _ page: Int) -> String {
        card.pages.indices.contains(page) ? card.pages[page].title : ""
    }
}
