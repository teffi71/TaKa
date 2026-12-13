import Foundation
import PDFKit
import UIKit
import UniformTypeIdentifiers
import TaKaCore

/// Stored data of one imported card.
struct UserCardMeta: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    /// The card's PDF (cropped), relative to the user-cards folder.
    var file: String
    /// The untouched original, relative to the originals folder. Nil for cards from version 0.1.
    var original: String?
    var layout: CropLayout?
    /// Text of each page of `file`, for search.
    var pageTexts: [String]?
    var created: Date
}

/// An import or re-edit in progress, shown in the import editor.
struct ImportSession: Identifiable {
    let id = UUID()
    /// The original PDF in the originals folder.
    let originalURL: URL
    var title: String
    /// Set when an existing card is edited.
    var existingID: String?
    var layout: CropLayout?
}

/// Loads the bundled Markdown cards and manages the user's own PDF cards.
@MainActor
final class CardLibrary: ObservableObject {
    @Published private(set) var builtInCards: [Card] = []
    @Published private(set) var userCards: [Card] = []
    @Published var lastError: String?
    @Published var importSession: ImportSession?

    private var metas: [UserCardMeta] = []

    var allCards: [Card] { builtInCards + userCards }

    init() {
        builtInCards = Self.loadBuiltIn()
        loadUserCards()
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

    // MARK: Folders

    var userCardsDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("UserCards", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    var originalsDirectory: URL {
        let dir = userCardsDirectory.appendingPathComponent("Originals", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var indexURL: URL {
        userCardsDirectory.appendingPathComponent("index.json")
    }

    // MARK: Loading user cards

    private func loadUserCards() {
        if let data = try? Data(contentsOf: indexURL),
           let stored = try? JSONDecoder().decode([UserCardMeta].self, from: data) {
            metas = stored
        }
        migrateUntrackedPDFs()
        rebuildUserCards()
    }

    /// PDFs from version 0.1 had no index entry: adopt them.
    private func migrateUntrackedPDFs() {
        let files = (try? FileManager.default.contentsOfDirectory(at: userCardsDirectory,
                                                                   includingPropertiesForKeys: nil)) ?? []
        let known = Set(metas.map(\.file))
        var changed = false
        for url in files where url.pathExtension.lowercased() == "pdf"
            && !url.lastPathComponent.hasSuffix(".tmp.pdf")
            && !known.contains(url.lastPathComponent) {
            metas.append(UserCardMeta(id: UUID().uuidString,
                                      title: url.deletingPathExtension().lastPathComponent,
                                      file: url.lastPathComponent,
                                      original: nil,
                                      layout: nil,
                                      pageTexts: nil,
                                      created: Date()))
            changed = true
        }
        if changed { saveIndex() }
    }

    private func saveIndex() {
        do {
            let data = try JSONEncoder().encode(metas)
            try data.write(to: indexURL, options: .atomic)
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func rebuildUserCards() {
        userCards = metas
            .compactMap(makeCard)
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    private func makeCard(_ meta: UserCardMeta) -> Card? {
        let url = userCardsDirectory.appendingPathComponent(meta.file)
        guard let document = PDFDocument(url: url), document.pageCount > 0 else { return nil }
        let pages = (0..<document.pageCount).map { i -> CardPage in
            let stored = meta.pageTexts.flatMap { i < $0.count ? $0[i] : nil }
            return CardPage(index: i,
                            title: String(localized: "Page \(i + 1)"),
                            blocks: [],
                            plainText: stored ?? document.page(at: i)?.string ?? "")
        }
        return Card(id: "user:" + meta.id,
                    title: meta.title,
                    order: 1000,
                    category: .user,
                    icon: "doc.richtext",
                    source: .userPDF(fileName: meta.file),
                    pages: pages)
    }

    private func metaIndex(for card: Card) -> Int? {
        guard card.id.hasPrefix("user:") else { return nil }
        let id = String(card.id.dropFirst(5))
        return metas.firstIndex { $0.id == id }
    }

    func url(for card: Card) -> URL? {
        if case .userPDF(let fileName) = card.source {
            return userCardsDirectory.appendingPathComponent(fileName)
        }
        return nil
    }

    func canEditLayout(_ card: Card) -> Bool {
        metaIndex(for: card) != nil
    }

    // MARK: Import

    /// Step 1 of an import: copy the file (images become a one-page PDF) and open the editor.
    func beginImport(from source: URL) {
        let accessing = source.startAccessingSecurityScopedResource()
        defer { if accessing { source.stopAccessingSecurityScopedResource() } }

        do {
            let type = UTType(filenameExtension: source.pathExtension.lowercased())
            let target = originalsDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("pdf")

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

            guard let document = PDFDocument(url: target), document.pageCount > 0 else {
                try? FileManager.default.removeItem(at: target)
                throw ImportError.unreadable
            }
            let title = PDFCropper.suggestedTitle(fromFileName: source.deletingPathExtension().lastPathComponent)
            importSession = ImportSession(originalURL: target, title: title)
        } catch {
            lastError = error.localizedDescription
        }
    }

    /// Opens the editor for an existing card.
    func beginEditing(_ card: Card) {
        guard let index = metaIndex(for: card) else { return }
        var meta = metas[index]
        if meta.original == nil {
            // Card from version 0.1: its PDF becomes the original.
            let name = UUID().uuidString + ".pdf"
            let target = originalsDirectory.appendingPathComponent(name)
            do {
                try FileManager.default.copyItem(at: userCardsDirectory.appendingPathComponent(meta.file), to: target)
            } catch {
                lastError = error.localizedDescription
                return
            }
            meta.original = name
            metas[index] = meta
            saveIndex()
        }
        guard let original = meta.original else { return }
        importSession = ImportSession(originalURL: originalsDirectory.appendingPathComponent(original),
                                      title: meta.title,
                                      existingID: meta.id,
                                      layout: meta.layout)
    }

    /// Last step: crop, save and list the card. Returns false on failure.
    @discardableResult
    func finishImport(_ session: ImportSession, title: String, layout: CropLayout) -> Bool {
        guard let original = PDFDocument(url: session.originalURL) else {
            lastError = ImportError.unreadable.localizedDescription
            return false
        }
        let (document, texts) = PDFCropper.render(original, layout: layout)
        guard document.pageCount > 0 else {
            lastError = ImportError.nothingSelected.localizedDescription
            return false
        }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = session.existingID ?? UUID().uuidString
        let file = id + ".pdf"
        let fileURL = userCardsDirectory.appendingPathComponent(file)
        let tempURL = userCardsDirectory.appendingPathComponent(id + ".tmp.pdf")
        guard document.write(to: tempURL) else {
            lastError = ImportError.unreadable.localizedDescription
            return false
        }
        do {
            if let index = metas.firstIndex(where: { $0.id == id }) {
                let oldURL = userCardsDirectory.appendingPathComponent(metas[index].file)
                try? FileManager.default.removeItem(at: oldURL)
                try FileManager.default.moveItem(at: tempURL, to: fileURL)
                metas[index].title = cleanTitle.isEmpty ? metas[index].title : cleanTitle
                metas[index].file = file
                metas[index].layout = layout
                metas[index].pageTexts = texts
            } else {
                try FileManager.default.moveItem(at: tempURL, to: fileURL)
                metas.append(UserCardMeta(id: id,
                                          title: cleanTitle.isEmpty ? String(localized: "My card") : cleanTitle,
                                          file: file,
                                          original: session.originalURL.lastPathComponent,
                                          layout: layout,
                                          pageTexts: texts,
                                          created: Date()))
            }
        } catch {
            lastError = error.localizedDescription
            return false
        }
        saveIndex()
        rebuildUserCards()
        importSession = nil
        return true
    }

    /// Cancels the editor. A new import's copied original is removed again.
    func cancelImport(_ session: ImportSession) {
        if session.existingID == nil {
            try? FileManager.default.removeItem(at: session.originalURL)
        }
        importSession = nil
    }

    // MARK: Rename and delete

    func rename(_ card: Card, to title: String) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, let index = metaIndex(for: card) else { return }
        metas[index].title = clean
        saveIndex()
        rebuildUserCards()
    }

    func delete(_ card: Card) {
        guard let index = metaIndex(for: card) else { return }
        let meta = metas[index]
        try? FileManager.default.removeItem(at: userCardsDirectory.appendingPathComponent(meta.file))
        if let original = meta.original {
            try? FileManager.default.removeItem(at: originalsDirectory.appendingPathComponent(original))
        }
        metas.remove(at: index)
        saveIndex()
        rebuildUserCards()
    }
}

enum ImportError: LocalizedError {
    case unsupported
    case unreadable
    case nothingSelected

    var errorDescription: String? {
        switch self {
        case .unsupported:
            return String(localized: "Only PDF files and images can be imported.")
        case .unreadable:
            return String(localized: "The file could not be read.")
        case .nothingSelected:
            return String(localized: "Select at least one area.")
        }
    }
}
