import Foundation

/// Where a card comes from.
public enum CardSource: Hashable, Sendable {
    /// A Markdown card shipped inside the app bundle.
    case builtIn
    /// A PDF the user imported. `fileName` is relative to the user-cards folder.
    case userPDF(fileName: String)
}

/// Groups cards in the list and picks their colour.
public enum CardCategory: String, CaseIterable, Sendable {
    case grundlagen
    case funk
    case technik
    case info
    case user
}

/// One pocket card ("Taschenkarte") with one or more pages.
public struct Card: Identifiable, Hashable, Sendable {
    public let id: String
    public var title: String
    public var subtitle: String?
    /// Sort order in the card list (lower comes first).
    public var order: Int
    /// Free-text "last updated" value from the card's front matter.
    public var updated: String?
    public var category: CardCategory
    /// SF Symbol name for the card's icon.
    public var icon: String?
    public var source: CardSource
    public var pages: [CardPage]

    public init(id: String,
                title: String,
                subtitle: String? = nil,
                order: Int = 500,
                updated: String? = nil,
                category: CardCategory = .grundlagen,
                icon: String? = nil,
                source: CardSource = .builtIn,
                pages: [CardPage]) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.order = order
        self.updated = updated
        self.category = category
        self.icon = icon
        self.source = source
        self.pages = pages
    }
}

public struct CardPage: Hashable, Sendable {
    public let index: Int
    public var title: String
    public var blocks: [Block]
    /// Plain text of the page, used for search.
    public var plainText: String

    public init(index: Int, title: String, blocks: [Block], plainText: String) {
        self.index = index
        self.title = title
        self.blocks = blocks
        self.plainText = plainText
    }
}

/// Kind of a highlighted note (`>` in Markdown).
public enum NoteKind: String, Sendable {
    /// `> text` or `> [!MERKE] text`: shown as a blue "Merke" box.
    case info
    /// `> [!ACHTUNG] text`: shown as a red "Achtung" box.
    case warning
    /// `> [!BEISPIEL] text`: shown as a neutral "Beispiel" box, e.g. a radio call.
    case example
}

/// A picture on a card: `![Caption](images/folder/file.png)`, path relative to the Cards folder.
public struct CardImage: Hashable, Sendable {
    public let path: String
    public let caption: String

    public init(path: String, caption: String) {
        self.path = path
        self.caption = caption
    }
}

/// The small subset of Markdown that cards may use.
/// Inline formatting (bold, italic, links) stays inside the strings and is
/// rendered by the app.
public enum Block: Hashable, Sendable {
    case heading(level: Int, text: String)
    case paragraph(String)
    case bullets([String])
    case numbered([String])
    case table(header: [String], rows: [[String]])
    case note(kind: NoteKind, text: String)
    /// Consecutive image lines, shown as a grid with captions.
    case images([CardImage])
}
