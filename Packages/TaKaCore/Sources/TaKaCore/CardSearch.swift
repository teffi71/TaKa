import Foundation

public struct SearchHit: Identifiable, Hashable, Sendable {
    public var id: String { "\(cardID)#\(pageIndex)" }
    public let cardID: String
    public let cardTitle: String
    public let pageIndex: Int
    public let pageTitle: String
    public let snippet: String
}

/// Full-text search across all pages. Every word of the query must occur on
/// the page (or in the card title). Matching ignores case and common accents,
/// so "ubermut" finds "Übermut".
public enum CardSearch {

    public static func search(_ query: String, in cards: [Card], limit: Int = 100) -> [SearchHit] {
        let terms = query
            .split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "\t" })
            .map { TextFolding.fold(String($0)) }
            .filter { !$0.isEmpty }
        guard !terms.isEmpty, terms.reduce(0, { $0 + $1.count }) >= 2 else { return [] }

        var hits: [SearchHit] = []
        for card in cards {
            let foldedTitle = TextFolding.fold(card.title)
            for page in card.pages {
                let original = Array(page.plainText)
                let folded = TextFolding.fold(page.plainText)
                let matchesAll = terms.allSatisfy { term in
                    TextFolding.firstIndex(of: term, in: folded) != nil
                        || TextFolding.firstIndex(of: term, in: foldedTitle) != nil
                }
                guard matchesAll else { continue }

                let snippet: String
                if let position = TextFolding.firstIndex(of: terms[0], in: folded) {
                    snippet = makeSnippet(original, around: position, length: terms[0].count)
                } else {
                    snippet = String(original.prefix(120)).replacingOccurrences(of: "\n", with: " ")
                }

                hits.append(SearchHit(cardID: card.id,
                                      cardTitle: card.title,
                                      pageIndex: page.index,
                                      pageTitle: page.title,
                                      snippet: snippet))
                if hits.count >= limit { return hits }
            }
        }
        return hits
    }

    static func makeSnippet(_ text: [Character], around position: Int, length: Int) -> String {
        let start = max(0, position - 40)
        let end = min(text.count, position + length + 80)
        var s = String(text[start..<end]).replacingOccurrences(of: "\n", with: " · ")
        if start > 0 { s = "…" + s }
        if end < text.count { s += "…" }
        return s
    }
}

/// Case and accent folding that keeps one output character per input
/// character, so match positions map back to the original text.
public enum TextFolding {
    private static let map: [Character: Character] = {
        var m: [Character: Character] = [:]
        let groups: [(String, Character)] = [
            ("äàáâãåā", "a"), ("ëèéêē", "e"), ("ïìíîī", "i"), ("öòóôõøō", "o"),
            ("üùúûū", "u"), ("ß", "s"), ("ç", "c"), ("ñ", "n"), ("ÿý", "y")
        ]
        for (chars, base) in groups {
            for c in chars { m[c] = base }
        }
        return m
    }()

    public static func fold(_ text: String) -> [Character] {
        text.map { c in
            let lower = String(c).lowercased().first ?? c
            return map[lower] ?? lower
        }
    }

    public static func firstIndex(of needle: [Character], in haystack: [Character]) -> Int? {
        guard !needle.isEmpty, needle.count <= haystack.count else { return nil }
        let last = haystack.count - needle.count
        var i = 0
        while i <= last {
            if haystack[i] == needle[0] {
                var j = 1
                while j < needle.count && haystack[i + j] == needle[j] { j += 1 }
                if j == needle.count { return i }
            }
            i += 1
        }
        return nil
    }
}
