import Foundation

public enum CardParserError: Error, Equatable {
    case missingFrontMatter
    case missingField(String)
    case noPages
}

/// Parses a card file.
///
/// Format:
/// ```
/// ---
/// id: sprechfunk
/// title: Sprechfunk
/// subtitle: Betriebsworte, Anruf, Vorrangstufen
/// order: 30
/// updated: 2026-12-12
/// ---
///
/// # First page title
/// Text, ## and ### headings, - bullets, 1. lists, | tables |, > notes
///
/// # Second page title
/// ...
/// ```
/// Every line starting with `# ` begins a new page.
public enum CardParser {

    public static func parse(_ text: String, fallbackID: String? = nil) throws -> Card {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")

        guard let first = lines.first, first.trimmingCharacters(in: .whitespaces) == "---" else {
            throw CardParserError.missingFrontMatter
        }

        var meta: [String: String] = [:]
        var index = 1
        var closed = false
        while index < lines.count {
            let line = lines[index]
            index += 1
            if line.trimmingCharacters(in: .whitespaces) == "---" {
                closed = true
                break
            }
            if let colon = line.firstIndex(of: ":") {
                let key = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
                let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                meta[key] = unquote(value)
            }
        }
        guard closed else { throw CardParserError.missingFrontMatter }

        let idValue = meta["id"].flatMap { $0.isEmpty ? nil : $0 } ?? fallbackID
        guard let id = idValue, !id.isEmpty else { throw CardParserError.missingField("id") }
        guard let title = meta["title"], !title.isEmpty else { throw CardParserError.missingField("title") }

        let body = index < lines.count ? Array(lines[index...]) : []
        let pages = parsePages(body)
        guard !pages.isEmpty else { throw CardParserError.noPages }

        let subtitle = meta["subtitle"].flatMap { $0.isEmpty ? nil : $0 }
        let order = Int(meta["order"] ?? "") ?? 500
        let category = CardCategory(rawValue: (meta["category"] ?? "").lowercased()) ?? .grundlagen
        let icon = meta["icon"].flatMap { $0.isEmpty ? nil : $0 }

        return Card(id: id,
                    title: title,
                    subtitle: subtitle,
                    order: order,
                    updated: meta["updated"],
                    category: category,
                    icon: icon,
                    source: .builtIn,
                    pages: pages)
    }

    static func unquote(_ value: String) -> String {
        if value.count >= 2,
           let f = value.first, let l = value.last,
           (f == "\"" && l == "\"") || (f == "'" && l == "'") {
            return String(value.dropFirst().dropLast())
        }
        return value
    }

    static func parsePages(_ lines: [String]) -> [CardPage] {
        var raw: [(title: String, lines: [String])] = []
        for line in lines {
            if line.hasPrefix("# ") {
                let title = String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                raw.append((title, []))
            } else if !raw.isEmpty {
                raw[raw.count - 1].lines.append(line)
            }
        }
        return raw.enumerated().map { offset, page in
            let blocks = parseBlocks(page.lines)
            return CardPage(index: offset,
                            title: page.title,
                            blocks: blocks,
                            plainText: PlainText.make(title: page.title, blocks: blocks))
        }
    }

    public static func parseBlocks(_ lines: [String]) -> [Block] {
        var blocks: [Block] = []
        var paragraph: [String] = []
        var i = 0

        func flushParagraph() {
            if !paragraph.isEmpty {
                blocks.append(.paragraph(paragraph.joined(separator: " ")))
                paragraph = []
            }
        }

        func trimmed(_ index: Int) -> String {
            lines[index].trimmingCharacters(in: .whitespaces)
        }

        while i < lines.count {
            let line = trimmed(i)

            if line.isEmpty {
                flushParagraph()
                i += 1
                continue
            }

            if line.hasPrefix("### ") {
                flushParagraph()
                blocks.append(.heading(level: 3, text: String(line.dropFirst(4)).trimmingCharacters(in: .whitespaces)))
                i += 1
                continue
            }

            if line.hasPrefix("## ") {
                flushParagraph()
                blocks.append(.heading(level: 2, text: String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)))
                i += 1
                continue
            }

            if line.hasPrefix(">") {
                flushParagraph()
                var parts: [String] = []
                while i < lines.count, trimmed(i).hasPrefix(">") {
                    let part = String(trimmed(i).dropFirst()).trimmingCharacters(in: .whitespaces)
                    if !part.isEmpty { parts.append(part) }
                    i += 1
                }
                blocks.append(noteBlock(parts.joined(separator: " ")))
                continue
            }

            if line.hasPrefix("|") {
                flushParagraph()
                var rows: [[String]] = []
                while i < lines.count, trimmed(i).hasPrefix("|") {
                    rows.append(cells(trimmed(i)))
                    i += 1
                }
                if rows.count >= 2, isSeparator(rows[1]) {
                    blocks.append(.table(header: rows[0], rows: Array(rows.dropFirst(2))))
                } else {
                    blocks.append(.table(header: [], rows: rows))
                }
                continue
            }

            if image(from: line) != nil {
                flushParagraph()
                var images: [CardImage] = []
                while i < lines.count, let picture = image(from: trimmed(i)) {
                    images.append(picture)
                    i += 1
                }
                blocks.append(.images(images))
                continue
            }

            if isBullet(line) {
                flushParagraph()
                var items: [String] = []
                while i < lines.count, isBullet(trimmed(i)) {
                    items.append(String(trimmed(i).dropFirst(2)).trimmingCharacters(in: .whitespaces))
                    i += 1
                }
                blocks.append(.bullets(items))
                continue
            }

            if numberedItem(line) != nil {
                flushParagraph()
                var items: [String] = []
                while i < lines.count, let item = numberedItem(trimmed(i)) {
                    items.append(item)
                    i += 1
                }
                blocks.append(.numbered(items))
                continue
            }

            paragraph.append(line)
            i += 1
        }
        flushParagraph()
        return blocks
    }

    /// `[!ACHTUNG]` or `[!WARNUNG]` at the start makes a warning, `[!MERKE]` or nothing an info note.
    static func noteBlock(_ text: String) -> Block {
        let markers: [(String, NoteKind)] = [("[!ACHTUNG]", .warning), ("[!WARNUNG]", .warning), ("[!MERKE]", .info), ("[!BEISPIEL]", .example)]
        for (marker, kind) in markers where text.uppercased().hasPrefix(marker) {
            let rest = String(text.dropFirst(marker.count)).trimmingCharacters(in: .whitespaces)
            return .note(kind: kind, text: rest)
        }
        return .note(kind: .info, text: text)
    }

    /// Parses `![Caption](path)` (the whole line). Returns nil for anything else.
    static func image(from line: String) -> CardImage? {
        guard line.hasPrefix("!["), line.hasSuffix(")"),
              let close = line.range(of: "](")
        else { return nil }
        let caption = String(line[line.index(line.startIndex, offsetBy: 2)..<close.lowerBound])
        let path = String(line[close.upperBound..<line.index(before: line.endIndex)])
            .trimmingCharacters(in: .whitespaces)
        guard !path.isEmpty, !path.contains(".."), !path.hasPrefix("/") else { return nil }
        return CardImage(path: path, caption: caption.trimmingCharacters(in: .whitespaces))
    }

    static func isBullet(_ line: String) -> Bool {
        line.hasPrefix("- ") || line.hasPrefix("* ")
    }

    /// Returns the item text for lines like `12. Text`, otherwise nil.
    static func numberedItem(_ line: String) -> String? {
        let digits = line.prefix { $0.isASCII && $0.isNumber }
        guard !digits.isEmpty else { return nil }
        let rest = line.dropFirst(digits.count)
        guard rest.hasPrefix(". ") else { return nil }
        return String(rest.dropFirst(2)).trimmingCharacters(in: .whitespaces)
    }

    static func cells(_ line: String) -> [String] {
        var s = Substring(line)
        if s.hasPrefix("|") { s = s.dropFirst() }
        if s.hasSuffix("|") { s = s.dropLast() }
        return s.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }

    static func isSeparator(_ row: [String]) -> Bool {
        guard !row.isEmpty else { return false }
        return row.allSatisfy { cell in
            !cell.isEmpty && cell.allSatisfy { $0 == "-" || $0 == ":" }
        }
    }
}

/// Builds the searchable plain text of a page.
public enum PlainText {
    public static func make(title: String, blocks: [Block]) -> String {
        var parts: [String] = [title]
        for block in blocks {
            switch block {
            case .heading(_, let text), .paragraph(let text), .note(_, let text):
                parts.append(text)
            case .bullets(let items), .numbered(let items):
                parts.append(contentsOf: items)
            case .table(let header, let rows):
                parts.append(header.joined(separator: " "))
                parts.append(contentsOf: rows.map { $0.joined(separator: " ") })
            case .images(let images):
                parts.append(contentsOf: images.map(\.caption))
            }
        }
        return parts.map(stripInline).joined(separator: "\n")
    }

    /// Removes inline Markdown markers: links become their text, `*` and backticks disappear.
    public static func stripInline(_ text: String) -> String {
        var out = ""
        var chars = Array(text)
        var i = 0
        // Links: [text](url) -> text
        var linkless: [Character] = []
        while i < chars.count {
            if chars[i] == "[", let close = chars[i...].firstIndex(of: "]"),
               close + 1 < chars.count, chars[close + 1] == "(",
               let paren = chars[(close + 1)...].firstIndex(of: ")") {
                linkless.append(contentsOf: chars[(i + 1)..<close])
                i = paren + 1
            } else {
                linkless.append(chars[i])
                i += 1
            }
        }
        chars = linkless
        for c in chars where c != "*" && c != "`" {
            out.append(c)
        }
        return out
    }
}
