import Foundation
import PDFKit
import UIKit
import UniformTypeIdentifiers
import TaKaCore

/// Loads the bundled Markdown cards and manages the user's own PDF cards.
@MainActor
final class CardLibrary: ObservableObject {
    @Published private(set) var builtInCards: [Card] = []
    @Published private(set) var userCards: [Card] = []
    @Published var lastError: String?

    var allCards: [Card] { builtInCards + userCards }

    init() {
        builtInCards = Self.loadBuiltIn()
        userCards = loadUserCards()
    }

    func card(withID id: String) -> Card? {
        allCards.first { $0.id == id }
    }

    // MARK: Built-in cards

    static func loadBuiltIn() -> [Card] {
        guard let dir = Bundle.main.url(forResource: "Cards", withExtension: nil),
              let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
        else { return [] }

        return files
            .filter { $0.pathExtension.lowercased() == "md" }
            .compactMap { url -> Card? in
                guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
                return try? CardParser.parse(text, fallbackID: url.deletingPathExtension().lastPathComponent)
            }
            .sorted { lhs, rhs in
                lhs.order != rhs.order ? lhs.order < rhs.order : lhs.title < rhs.title
            }
    }

    // MARK: User cards

    var userCardsDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("UserCards", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func loadUserCards() -> [Card] {
        let files = (try? FileManager.default.contentsOfDirectory(at: userCardsDirectory,
                                                                   includingPropertiesForKeys: nil)) ?? []
        return files
            .filter { $0.pathExtension.lowercased() == "pdf" }
            .compactMap(Self.makePDFCard)
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    static func makePDFCard(_ url: URL) -> Card? {
        guard let document = PDFDocument(url: url), document.pageCount > 0 else { return nil }
        let pages = (0..<document.pageCount).map { i -> CardPage in
            CardPage(index: i,
                     title: String(localized: "Page \(i + 1)"),
                     blocks: [],
                     plainText: document.page(at: i)?.string ?? "")
        }
        return Card(id: "user:" + url.lastPathComponent,
                    title: url.deletingPathExtension().lastPathComponent,
                    order: 1000,
                    source: .userPDF(fileName: url.lastPathComponent),
                    pages: pages)
    }

    func url(for card: Card) -> URL? {
        if case .userPDF(let fileName) = card.source {
            return userCardsDirectory.appendingPathComponent(fileName)
        }
        return nil
    }

    /// Copies a PDF, or converts an image to a one-page PDF, into the user-cards folder.
    func importFile(at source: URL) {
        let accessing = source.startAccessingSecurityScopedResource()
        defer { if accessing { source.stopAccessingSecurityScopedResource() } }

        do {
            let type = UTType(filenameExtension: source.pathExtension.lowercased())
            let target = uniqueTarget(for: source.deletingPathExtension().lastPathComponent)

            if type?.conforms(to: .pdf) == true {
                try FileManager.default.copyItem(at: source, to: target)
            } else if type?.conforms(to: .image) == true {
                let data = try Data(contentsOf: source)
                guard let image = UIImage(data: data), let page = PDFPage(image: image) else {
                    throw ImportError.unreadable
                }
                let document = PDFDocument()
                document.insert(page, at: 0)
                guard document.write(to: target) else { throw ImportError.unreadable }
            } else {
                throw ImportError.unsupported
            }

            guard PDFDocument(url: target) != nil else {
                try? FileManager.default.removeItem(at: target)
                throw ImportError.unreadable
            }
            userCards = loadUserCards()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func delete(_ card: Card) {
        guard let url = url(for: card) else { return }
        try? FileManager.default.removeItem(at: url)
        userCards = loadUserCards()
    }

    private func uniqueTarget(for baseName: String) -> URL {
        let cleaned = baseName
            .components(separatedBy: CharacterSet(charactersIn: "/\\:"))
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let name = cleaned.isEmpty ? "Karte" : cleaned
        var candidate = userCardsDirectory.appendingPathComponent(name).appendingPathExtension("pdf")
        var counter = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = userCardsDirectory.appendingPathComponent("\(name) \(counter)").appendingPathExtension("pdf")
            counter += 1
        }
        return candidate
    }
}

enum ImportError: LocalizedError {
    case unsupported
    case unreadable

    var errorDescription: String? {
        switch self {
        case .unsupported:
            return String(localized: "Only PDF files and images can be imported.")
        case .unreadable:
            return String(localized: "The file could not be read.")
        }
    }
}
