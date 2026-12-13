import SwiftUI
import TaKaCore

struct Favorite: Codable, Hashable {
    var cardID: String
    var page: Int
}

/// Four favorite slots, stored as a JSON string in UserDefaults.
enum FavoriteSlots {
    static let count = 4
    static let colors: [Color] = [.red, .blue, .green, .orange]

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

/// Coloured tiles above the card list.
struct FavoritesGrid: View {
    @EnvironmentObject private var library: CardLibrary
    let favorites: [Favorite?]
    let open: (Favorite) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
            ForEach(0..<favorites.count, id: \.self) { slot in
                if let fav = favorites[slot], let card = library.card(withID: fav.cardID) {
                    Button { open(fav) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(card.title)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                            Text(pageTitle(card, fav.page))
                                .font(.caption)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        .padding(10)
                        .background(FavoriteSlots.colors[slot].opacity(0.9),
                                    in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func pageTitle(_ card: Card, _ page: Int) -> String {
        card.pages.indices.contains(page) ? card.pages[page].title : ""
    }
}
