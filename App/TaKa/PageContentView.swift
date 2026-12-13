import SwiftUI
import TaKaCore

/// Renders one Markdown page. `scale` multiplies all font sizes.
struct PageContentView: View {
    let page: CardPage
    let scale: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            Text(page.title)
                .font(.system(size: 26 * scale, weight: .bold))
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(page.blocks.enumerated()), id: \.offset) { _, block in
                BlockView(block: block, scale: scale)
            }
        }
    }
}

struct BlockView: View {
    let block: Block
    let scale: Double

    var body: some View {
        switch block {
        case .heading(let level, let text):
            inlineText(text)
                .font(.system(size: (level == 2 ? 20 : 17) * scale, weight: .semibold))
                .padding(.top, 4 * scale)
                .accessibilityAddTraits(.isHeader)

        case .paragraph(let text):
            inlineText(text)
                .font(.system(size: 17 * scale))
                .fixedSize(horizontal: false, vertical: true)

        case .bullets(let items):
            listView(items) { _ in "•" }

        case .numbered(let items):
            listView(items) { index in "\(index + 1)." }

        case .table(let header, let rows):
            TableBlockView(header: header, rows: rows, scale: scale)

        case .note(let text):
            inlineText(text)
                .font(.system(size: 16 * scale))
                .fixedSize(horizontal: false, vertical: true)
                .padding(10 * scale)
                .padding(.leading, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.12))
                .overlay(alignment: .leading) {
                    Rectangle().fill(Color.orange).frame(width: 4)
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private func listView(_ items: [String], marker: @escaping (Int) -> String) -> some View {
        VStack(alignment: .leading, spacing: 6 * scale) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: marker(index))
                        .monospacedDigit()
                    inlineText(item)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .font(.system(size: 17 * scale))
    }
}

struct TableBlockView: View {
    let header: [String]
    let rows: [[String]]
    let scale: Double

    private var columnCount: Int {
        max(header.count, rows.map(\.count).max() ?? 0)
    }

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12 * scale, verticalSpacing: 6 * scale) {
            if !header.isEmpty {
                GridRow {
                    ForEach(0..<columnCount, id: \.self) { column in
                        inlineText(cell(header, column))
                            .bold()
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Divider()
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    ForEach(0..<columnCount, id: \.self) { column in
                        inlineText(cell(row, column))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .font(.system(size: 16 * scale))
        .padding(.vertical, 4)
    }

    private func cell(_ row: [String], _ column: Int) -> String {
        column < row.count ? row[column] : ""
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
