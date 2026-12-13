import SwiftUI
import TaKaCore

/// Renders one Markdown page. `scale` multiplies all font sizes.
struct PageContentView: View {
    @Environment(\.theme) private var theme
    let page: CardPage
    let category: CardCategory
    let scale: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 14 * scale) {
            Text(page.title)
                .font(.system(size: 26 * scale, weight: .heavy))
                .foregroundStyle(theme.text)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(page.blocks.enumerated()), id: \.offset) { _, block in
                BlockView(block: block, category: category, scale: scale)
            }
        }
    }
}

struct BlockView: View {
    @Environment(\.theme) private var theme
    let block: Block
    let category: CardCategory
    let scale: Double

    var body: some View {
        switch block {
        case .heading(let level, let text):
            inlineText(text)
                .font(.system(size: (level == 2 ? 20 : 17) * scale, weight: .bold))
                .foregroundStyle(level == 2 ? theme.accent(category) : theme.text)
                .padding(.top, 4 * scale)
                .accessibilityAddTraits(.isHeader)

        case .paragraph(let text):
            inlineText(text)
                .font(.system(size: 17 * scale))
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)

        case .bullets(let items):
            listView(items) { _ in "•" }

        case .numbered(let items):
            listView(items) { index in "\(index + 1)." }

        case .table(let header, let rows):
            TableBlockView(header: header, rows: rows, scale: scale)

        case .note(let kind, let text):
            CalloutView(kind: kind, text: text, scale: scale)

        case .images(let images):
            ImageGridView(images: images, scale: scale)
        }
    }

    private func listView(_ items: [String], marker: @escaping (Int) -> String) -> some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: marker(index))
                        .monospacedDigit()
                        .foregroundStyle(theme.accent(category))
                        .fontWeight(.bold)
                    ListItemView(item: item, category: category, scale: scale)
                }
            }
        }
        .font(.system(size: 17 * scale))
    }
}

/// A Markdown link found in card text.
struct MarkdownLink: Hashable {
    let title: String
    let url: URL
    /// The full `[title](url)` text as written in the card.
    let markdown: String

    private static let pattern = try? NSRegularExpression(pattern: #"\[([^\]]+)\]\((https?://[^)\s]+)\)"#)

    static func find(in text: String) -> [MarkdownLink] {
        guard let pattern else { return [] }
        let ns = text as NSString
        return pattern.matches(in: text, range: NSRange(location: 0, length: ns.length)).compactMap { match in
            guard let url = URL(string: ns.substring(with: match.range(at: 2))) else { return nil }
            return MarkdownLink(title: ns.substring(with: match.range(at: 1)),
                                url: url,
                                markdown: ns.substring(with: match.range))
        }
    }
}

/// One list item. Links become real buttons, because the page's own tap
/// handling (turning pages, full screen) can swallow taps on links in text.
struct ListItemView: View {
    @Environment(\.theme) private var theme
    let item: String
    let category: CardCategory
    let scale: Double

    var body: some View {
        let links = MarkdownLink.find(in: item)
        if let first = links.first, item.hasPrefix(first.markdown) {
            // "[Title](url) – description": title as link, description below.
            VStack(alignment: .leading, spacing: 2) {
                linkButton(first, prominent: true)
                let rest = Self.remainder(of: item, after: first)
                if !rest.isEmpty {
                    inlineText(rest)
                        .font(.system(size: 15 * scale))
                        .foregroundStyle(theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 4) {
                inlineText(Self.withoutLinks(item, links))
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(links, id: \.self) { link in
                    linkButton(link, prominent: false)
                }
            }
        }
    }

    private func linkButton(_ link: MarkdownLink, prominent: Bool) -> some View {
        Link(destination: link.url) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(link.title)
                    .fontWeight(prominent ? .semibold : .regular)
                Image(systemName: "arrow.up.right.square")
                    .imageScale(.small)
            }
            .font(.system(size: (prominent ? 17 : 14) * scale))
            .foregroundStyle(theme.accent(category))
        }
        .accessibilityHint(Text("Opens the website in your browser."))
    }

    /// Replaces `[title](url)` with the plain title; the link itself is shown as a button.
    static func withoutLinks(_ item: String, _ links: [MarkdownLink]) -> String {
        var text = item
        for link in links {
            text = text.replacingOccurrences(of: link.markdown, with: link.title)
        }
        return text
    }

    static func remainder(of item: String, after link: MarkdownLink) -> String {
        var rest = String(item.dropFirst(link.markdown.count)).trimmingCharacters(in: .whitespaces)
        for dash in ["–", "-", "—"] where rest.hasPrefix(dash) {
            rest = String(rest.dropFirst(dash.count)).trimmingCharacters(in: .whitespaces)
        }
        return rest
    }
}

/// "Merke", "Achtung" and "Beispiel" boxes.
struct CalloutView: View {
    @Environment(\.theme) private var theme
    let kind: NoteKind
    let text: String
    let scale: Double

    private var icon: String {
        switch kind {
        case .info: return "info.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .example: return "quote.bubble.fill"
        }
    }

    private var title: LocalizedStringKey {
        switch kind {
        case .info: return "Note"
        case .warning: return "Caution"
        case .example: return "Example"
        }
    }

    private var background: Color {
        switch kind {
        case .info: return theme.infoBackground
        case .warning: return theme.warningBackground
        case .example: return theme.exampleBackground
        }
    }

    private var foreground: Color {
        switch kind {
        case .info: return theme.infoText
        case .warning: return theme.warningText
        case .example: return theme.exampleText
        }
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(foreground)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15 * scale, weight: .bold))
                    .foregroundStyle(foreground)
                inlineText(text)
                    .font(.system(size: 16 * scale, design: kind == .example ? .monospaced : .default))
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .font(.system(size: 16 * scale))
        .padding(12 * scale)
        .background(background, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}

/// Table with header row and alternating row shading.
struct TableBlockView: View {
    @Environment(\.theme) private var theme
    let header: [String]
    let rows: [[String]]
    let scale: Double

    private var columnCount: Int {
        max(header.count, rows.map(\.count).max() ?? 0)
    }

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 0) {
            if !header.isEmpty {
                GridRow {
                    ForEach(0..<columnCount, id: \.self) { column in
                        inlineText(cell(header, column))
                            .font(.system(size: 13 * scale, weight: .bold))
                            .textCase(.uppercase)
                            .foregroundStyle(theme.secondaryText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 10 * scale)
                            .padding(.vertical, 8 * scale)
                            .background(theme.tableHeader)
                    }
                }
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { rowIndex, row in
                GridRow {
                    ForEach(0..<columnCount, id: \.self) { column in
                        inlineText(cell(row, column))
                            .font(.system(size: 16 * scale, weight: column == 0 ? .semibold : .regular))
                            .foregroundStyle(theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .padding(.horizontal, 10 * scale)
                            .padding(.vertical, 8 * scale)
                            .background(rowIndex % 2 == 1 ? theme.tableStripe : Color.clear)
                    }
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.tableBorder, lineWidth: 1))
    }

    private func cell(_ row: [String], _ column: Int) -> String {
        column < row.count ? row[column] : ""
    }
}

/// Pictures with captions (e.g. tactical symbols), three per row at normal size.
struct ImageGridView: View {
    @Environment(\.theme) private var theme
    let images: [CardImage]
    let scale: Double

    private var columns: [GridItem] {
        let count = scale > 1.6 ? 2 : 3
        return Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: count)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 14 * scale) {
            ForEach(images, id: \.self) { image in
                VStack(spacing: 6) {
                    CardImageView(path: image.path)
                        .padding(8)
                        .frame(maxWidth: .infinity)
                        .aspectRatio(1, contentMode: .fit)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                        .modifier(NightPDFModifier(active: theme.isNight))
                        .accessibilityHidden(true)
                    Text(image.caption)
                        .font(.system(size: 13 * scale, weight: .medium))
                        .foregroundStyle(theme.text)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Loads a picture from the bundled Cards folder.
struct CardImageView: View {
    let path: String

    private static let cache = NSCache<NSString, UIImage>()

    private var image: UIImage? {
        if let cached = Self.cache.object(forKey: path as NSString) { return cached }
        guard let base = Bundle.main.url(forResource: "Cards", withExtension: nil),
              let loaded = UIImage(contentsOfFile: base.appendingPathComponent(path).path) else { return nil }
        Self.cache.setObject(loaded, forKey: path as NSString)
        return loaded
    }

    var body: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
        } else {
            Image(systemName: "photo")
                .foregroundStyle(.secondary)
        }
    }
}

/// Inline Markdown (bold, italic, links) as a Text.
func inlineText(_ markdown: String) -> Text {
    let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    if let attributed = try? AttributedString(markdown: markdown, options: options) {
        return Text(attributed)
    }
    return Text(verbatim: markdown)
}
