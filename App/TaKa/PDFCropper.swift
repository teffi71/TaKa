import Foundation
import PDFKit
import UIKit

/// How a print sheet is split: columns × rows, or frames drawn by hand.
enum GridChoice: String, Codable, CaseIterable, Identifiable {
    case whole
    case twoByOne
    case twoByTwo
    case fourByTwo
    case free

    var id: String { rawValue }

    var columns: Int {
        switch self {
        case .whole, .free: return 1
        case .twoByOne, .twoByTwo: return 2
        case .fourByTwo: return 4
        }
    }

    var rows: Int {
        switch self {
        case .whole, .free, .twoByOne: return 1
        case .twoByTwo, .fourByTwo: return 2
        }
    }

    var label: String {
        switch self {
        case .whole: return String(localized: "Whole")
        case .twoByOne: return "2 × 1"
        case .twoByTwo: return "2 × 2"
        case .fourByTwo: return "4 × 2"
        case .free: return String(localized: "Free")
        }
    }

    /// Cells of one page, in reading order, as normalized rects (origin top left).
    var cells: [CGRect] {
        guard self != .free else { return [] }
        var result: [CGRect] = []
        for row in 0..<rows {
            for column in 0..<columns {
                result.append(CGRect(x: Double(column) / Double(columns),
                                     y: Double(row) / Double(rows),
                                     width: 1 / Double(columns),
                                     height: 1 / Double(rows)))
            }
        }
        return result
    }
}

/// One selected area of the original PDF. It becomes one page of the card.
struct CropItem: Codable, Hashable {
    /// Page index in the original PDF.
    var page: Int
    /// Normalized rect as the page is displayed (origin top left, 0…1).
    var x: Double
    var y: Double
    var w: Double
    var h: Double
    /// Extra clockwise rotation in degrees: 0, 90, 180 or 270.
    var rotation: Int = 0

    var rect: CGRect { CGRect(x: x, y: y, width: w, height: h) }

    init(page: Int, rect: CGRect, rotation: Int = 0) {
        self.page = page
        self.x = rect.origin.x
        self.y = rect.origin.y
        self.w = rect.size.width
        self.h = rect.size.height
        self.rotation = rotation
    }

    func matches(page other: Int, rect r: CGRect) -> Bool {
        page == other && abs(x - r.origin.x) < 0.001 && abs(y - r.origin.y) < 0.001
            && abs(w - r.size.width) < 0.001 && abs(h - r.size.height) < 0.001
    }
}

struct CropLayout: Codable, Hashable {
    var grid: GridChoice
    var items: [CropItem]
}

enum PDFCropper {

    static func normalizedRotation(_ degrees: Int) -> Int {
        ((degrees % 360) + 360) % 360
    }

    /// Converts a normalized rect, measured on the page as displayed (rotation applied,
    /// origin top left), into PDF page space (unrotated, origin bottom left).
    static func pageRect(for normalized: CGRect, in page: PDFPage) -> CGRect {
        let box = page.bounds(for: .cropBox)
        let W = box.width, H = box.height
        let nx = normalized.origin.x, ny = normalized.origin.y
        let nw = normalized.size.width, nh = normalized.size.height
        switch normalizedRotation(page.rotation) {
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

    /// Builds the card's PDF: one page per item, cropped (stays vector, stays searchable).
    /// Returns the document and the text of each new page.
    static func render(_ original: PDFDocument, layout: CropLayout) -> (PDFDocument, [String]) {
        var items = layout.items
        if items.isEmpty {
            items = (0..<original.pageCount).map { CropItem(page: $0, rect: CGRect(x: 0, y: 0, width: 1, height: 1)) }
        }
        let output = PDFDocument()
        var texts: [String] = []
        for item in items {
            guard let page = original.page(at: item.page),
                  let copy = page.copy() as? PDFPage else { continue }
            let rect = pageRect(for: item.rect, in: page)
            copy.setBounds(rect, for: .cropBox)
            copy.rotation = normalizedRotation(page.rotation + item.rotation)
            output.insert(copy, at: output.pageCount)
            texts.append(page.selection(for: rect)?.string ?? "")
        }
        return (output, texts)
    }

    /// The text inside an area, line by line in reading order (top to bottom, then left
    /// to right, as the page is displayed).
    ///
    /// PDFKit returns text in the order it is stored in the file. In print sheets that
    /// order is often different: a heading can come after its body text, or hidden
    /// template text can come first. Sorting the lines by position fixes that.
    static func readingText(of page: PDFPage, in normalized: CGRect) -> String {
        guard let selection = page.selection(for: pageRect(for: normalized, in: page)) else { return "" }
        let rotation = normalizedRotation(page.rotation)
        let lines: [(row: CGFloat, column: CGFloat, text: String)] = selection.selectionsByLine().compactMap { line in
            guard let text = line.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
                return nil
            }
            let b = line.bounds(for: page)
            // Position as displayed: row grows downwards, column grows to the right.
            switch rotation {
            case 90: return (b.midX, b.midY, text)
            case 180: return (b.midY, -b.midX, text)
            case 270: return (-b.midX, -b.midY, text)
            default: return (-b.midY, b.midX, text)
            }
        }
        // Rows are rounded to 3-point steps, so words of one line that sit a little
        // higher or lower still count as the same row.
        let sorted = lines.sorted { a, b in
            let rowA = (a.row / 3).rounded(), rowB = (b.row / 3).rounded()
            if rowA != rowB { return rowA < rowB }
            return a.column < b.column
        }
        return sorted.map(\.text).joined(separator: "\n")
    }

    /// Preview image of a page as displayed (rotation applied).
    static func thumbnail(of page: PDFPage, maxSide: CGFloat = 1400) -> UIImage {
        page.thumbnail(of: CGSize(width: maxSide, height: maxSide), for: .cropBox)
    }

    /// Suggests a readable title from a file name: separators become spaces,
    /// pure number groups (dates, counters) are dropped.
    static func suggestedTitle(fromFileName name: String) -> String {
        let spaced = name.replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "-", with: " ")
        let words = spaced.split(separator: " ").filter { word in
            !word.allSatisfy { $0.isNumber || $0 == "." }
        }
        let title = words.joined(separator: " ")
        return title.isEmpty ? String(localized: "My card") : title
    }
}
