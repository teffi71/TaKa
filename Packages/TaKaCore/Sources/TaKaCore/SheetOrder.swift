import Foundation

/// One grid cell of a print sheet, with the text found in it.
public struct SheetCell: Hashable, Sendable {
    public var page: Int
    public var row: Int
    public var column: Int
    public var text: String

    public init(page: Int, row: Int, column: Int, text: String) {
        self.page = page
        self.row = row
        self.column = column
        self.text = text
    }
}

/// How to suggest the reading order of cut-out pocket cards.
public enum SheetOrderMode: String, CaseIterable, Sendable {
    /// Section numbers ("1.", "2." …) if the cells have them, else double-sided (long edge).
    case automatic
    /// Page by page, left to right, top to bottom.
    case printed
    /// Front, then its back. The sheet was turned over the long edge, so columns are mirrored.
    case longEdge
    /// Front, then its back. The sheet was turned over the short edge, so rows are mirrored.
    case shortEdge
}

/// Suggests which cells to keep and in which order.
///
/// Print sheets often hold several copies of the same card. Copies are found by
/// comparing the words in each cell and left out; the first copy is kept.
public enum SheetOrder {

    /// Returns indices into `cells`, in suggested reading order, without duplicates.
    public static func suggest(_ cells: [SheetCell], columns: Int, rows: Int, mode: SheetOrderMode) -> [Int] {
        let printedOrder = cells.indices.sorted { a, b in
            let x = cells[a], y = cells[b]
            return (x.page, x.row, x.column) < (y.page, y.row, y.column)
        }
        let unique = withoutDuplicates(printedOrder, in: cells)

        switch mode {
        case .printed:
            return unique
        case .longEdge, .shortEdge:
            return doubleSided(unique, cells: cells, columns: columns, rows: rows, longEdge: mode == .longEdge)
        case .automatic:
            let numbered = unique.filter { sectionNumber(in: cells[$0].text) != nil }
            if numbered.count >= 2 {
                return bySectionNumber(unique, cells: cells)
            }
            return doubleSided(unique, cells: cells, columns: columns, rows: rows, longEdge: true)
        }
    }

    // MARK: Duplicates

    /// Lowercased words of three or more letters or digits, accents removed.
    static func words(_ text: String) -> Set<String> {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "de_DE"))
        var result = Set<String>()
        var current = ""
        for character in folded {
            if character.isLetter || character.isNumber {
                current.append(character)
            } else {
                if current.count >= 3 { result.insert(current) }
                current = ""
            }
        }
        if current.count >= 3 { result.insert(current) }
        return result
    }

    /// True if two texts share almost all their words. Copies of the same card
    /// can differ slightly in how their text was extracted, so this is not exact.
    static func isSameContent(_ a: Set<String>, _ b: Set<String>) -> Bool {
        guard a.count >= 3, b.count >= 3 else { return false }
        let common = a.intersection(b).count
        let all = a.union(b).count
        return Double(common) / Double(all) >= 0.8
    }

    static func withoutDuplicates(_ order: [Int], in cells: [SheetCell]) -> [Int] {
        var kept: [Int] = []
        var keptWords: [Set<String>] = []
        for index in order {
            let w = words(cells[index].text)
            if keptWords.contains(where: { isSameContent($0, w) }) { continue }
            kept.append(index)
            keptWords.append(w)
        }
        return kept
    }

    // MARK: Double-sided

    static func doubleSided(_ unique: [Int], cells: [SheetCell], columns: Int, rows: Int, longEdge: Bool) -> [Int] {
        var result: [Int] = []
        var used = Set<Int>()
        func add(_ index: Int) {
            if used.insert(index).inserted { result.append(index) }
        }
        let keep = Set(unique)
        for index in unique where !used.contains(index) {
            let front = cells[index]
            // Only odd pages (1, 3, …) are fronts; index 0 is page 1.
            guard front.page % 2 == 0 else { continue }
            add(index)
            let backRow = longEdge ? front.row : rows - 1 - front.row
            let backColumn = longEdge ? columns - 1 - front.column : front.column
            if let back = cells.indices.first(where: {
                keep.contains($0)
                    && cells[$0].page == front.page + 1
                    && cells[$0].row == backRow
                    && cells[$0].column == backColumn
            }) {
                add(back)
            }
        }
        // Anything left (a back without a kept front, or an odd page count) keeps its printed place.
        for index in unique { add(index) }
        return result
    }

    // MARK: Section numbers

    /// The section number a cell starts with, such as 3 for "3. Leitlinie …".
    ///
    /// Only the first three lines are checked, so numbered lists inside a card don't
    /// count. The lines are joined first, and the number may follow a letter directly,
    /// because PDF text often comes glued or split: "Schutzmaßnahmen3. Leitlinie",
    /// or "3." on a line of its own.
    public static func sectionNumber(in text: String) -> Int? {
        let head = Array(leadingLines(text).joined(separator: " "))
        var i = 0
        while i < head.count {
            let c = head[i]
            let previous: Character? = i > 0 ? head[i - 1] : nil
            guard c.isASCII, c.isNumber else {
                i += 1
                continue
            }
            var j = i
            var digits = ""
            while j < head.count, head[j].isASCII, head[j].isNumber {
                digits.append(head[j])
                j += 1
            }
            // Not part of a date or decimal number ("10.03.2026", "2,5").
            let standsAlone = previous.map { !($0.isNumber || $0 == "." || $0 == ",") } ?? true
            if standsAlone, digits.count <= 2, j < head.count, head[j] == "." {
                var k = j + 1
                while k < head.count, head[k] == " " { k += 1 }
                if k > j + 1, k < head.count, head[k].isLetter {
                    return Int(digits)
                }
            }
            i = j
        }
        return nil
    }

    /// "Teil 2" or "Part 2" in the first lines, for cards split over several panels.
    static func partNumber(in text: String) -> Int? {
        let head = leadingLines(text).joined(separator: " ").lowercased()
        for marker in ["teil", "part"] {
            var search = head[...]
            while let range = search.range(of: marker) {
                let after = search[range.upperBound...].drop(while: { $0 == " " })
                let digits = after.prefix(while: { $0.isASCII && $0.isNumber })
                if !digits.isEmpty, let number = Int(digits) { return number }
                search = search[range.upperBound...]
            }
        }
        return nil
    }

    static func leadingLines(_ text: String) -> [String] {
        Array(text.split(whereSeparator: \.isNewline)
            .map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .prefix(3))
    }

    /// Cover first (a cell without number that says "Taschenkarte"), then by section
    /// number and part, then other cells without number at the end.
    static func bySectionNumber(_ unique: [Int], cells: [SheetCell]) -> [Int] {
        var covers: [Int] = []
        var numbered: [(index: Int, number: Int, part: Int, position: Int)] = []
        var rest: [Int] = []
        for (position, index) in unique.enumerated() {
            let text = cells[index].text
            if let number = sectionNumber(in: text) {
                numbered.append((index, number, partNumber(in: text) ?? 0, position))
            } else if words(text).contains("taschenkarte") {
                covers.append(index)
            } else {
                rest.append(index)
            }
        }
        numbered.sort { ($0.number, $0.part, $0.position) < ($1.number, $1.part, $1.position) }
        return covers + numbered.map(\.index) + rest
    }
}
