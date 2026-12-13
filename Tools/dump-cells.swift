// Shows how TaKa reads a print sheet: the first lines of every grid cell, the
// section number found, and the suggested order. Runs on a Mac with PDFKit.
//
// Build and run from the repository folder:
//   swiftc -parse-as-library -o /tmp/dump-cells Tools/dump-cells.swift Packages/TaKaCore/Sources/TaKaCore/SheetOrder.swift
//   /tmp/dump-cells path/to/sheet.pdf 4 2
//
// Arguments: PDF file, columns, rows (default 4 × 2).
// Keep this in step with PDFCropper.pageRect and PDFCropper.readingText in the app.

import Foundation
import PDFKit

func pageRect(for normalized: CGRect, in page: PDFPage) -> CGRect {
    let box = page.bounds(for: .cropBox)
    let W = box.width, H = box.height
    let nx = normalized.origin.x, ny = normalized.origin.y
    let nw = normalized.size.width, nh = normalized.size.height
    switch ((page.rotation % 360) + 360) % 360 {
    case 90:
        return CGRect(x: box.minX + ny * W, y: box.minY + nx * H, width: nh * W, height: nw * H)
    case 180:
        return CGRect(x: box.minX + (1 - nx - nw) * W, y: box.minY + ny * H, width: nw * W, height: nh * H)
    case 270:
        return CGRect(x: box.minX + (1 - ny - nh) * W, y: box.minY + (1 - nx - nw) * H, width: nh * W, height: nw * H)
    default:
        return CGRect(x: box.minX + nx * W, y: box.minY + (1 - ny - nh) * H, width: nw * W, height: nh * H)
    }
}

func readingText(of page: PDFPage, in normalized: CGRect) -> String {
    guard let selection = page.selection(for: pageRect(for: normalized, in: page)) else { return "" }
    let rotation = ((page.rotation % 360) + 360) % 360
    let lines: [(row: CGFloat, column: CGFloat, text: String)] = selection.selectionsByLine().compactMap { line in
        guard let text = line.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
            return nil
        }
        let b = line.bounds(for: page)
        switch rotation {
        case 90: return (b.midX, b.midY, text)
        case 180: return (b.midY, -b.midX, text)
        case 270: return (-b.midX, -b.midY, text)
        default: return (-b.midY, b.midX, text)
        }
    }
    let sorted = lines.sorted { a, b in
        let rowA = (a.row / 3).rounded(), rowB = (b.row / 3).rounded()
        if rowA != rowB { return rowA < rowB }
        return a.column < b.column
    }
    return sorted.map(\.text).joined(separator: "\n")
}

@main
struct DumpCells {
    static func main() {
        let args = CommandLine.arguments
        guard args.count >= 2, let document = PDFDocument(url: URL(fileURLWithPath: args[1])) else {
            print("Usage: dump-cells file.pdf [columns] [rows]")
            return
        }
        let columns = args.count > 2 ? Int(args[2]) ?? 4 : 4
        let rows = args.count > 3 ? Int(args[3]) ?? 2 : 2

        var cells: [SheetCell] = []
        for pageNumber in 0..<document.pageCount {
            guard let page = document.page(at: pageNumber) else { continue }
            for row in 0..<rows {
                for column in 0..<columns {
                    let rect = CGRect(x: Double(column) / Double(columns), y: Double(row) / Double(rows),
                                      width: 1 / Double(columns), height: 1 / Double(rows))
                    let text = readingText(of: page, in: rect)
                    cells.append(SheetCell(page: pageNumber, row: row, column: column, text: text))
                    let head = text.split(whereSeparator: \.isNewline).prefix(3).joined(separator: " ⏎ ")
                    let number = SheetOrder.sectionNumber(in: text).map(String.init) ?? "–"
                    print("Sheet \(pageNumber + 1), row \(row + 1), column \(column + 1) · number \(number)")
                    print("   \(head.prefix(110))")
                }
            }
        }
        print("\nSuggested order (sheet/row/column):")
        for (position, index) in SheetOrder.suggest(cells, columns: columns, rows: rows, mode: .automatic).enumerated() {
            let cell = cells[index]
            print("  \(position + 1). sheet \(cell.page + 1), row \(cell.row + 1), column \(cell.column + 1)")
        }
    }
}
