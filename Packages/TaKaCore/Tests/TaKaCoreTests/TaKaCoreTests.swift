import XCTest
@testable import TaKaCore

final class CardParserTests: XCTestCase {

    func testParsesFrontMatterPagesAndBlocks() throws {
        let text = """
        ---
        id: demo
        title: "Demo-Karte"
        subtitle: Untertitel
        order: 7
        ---

        # Seite eins
        Erster Absatz
        geht weiter.

        ## Abschnitt
        - Punkt a
        - Punkt b

        1. Erstens
        2. Zweitens

        | A | B |
        |---|:-:|
        | 1 | 2 |

        > Hinweis
        > zweite Zeile

        # Seite zwei
        Text mit **fett** und [Link](https://example.org).
        """
        let card = try CardParser.parse(text)
        XCTAssertEqual(card.id, "demo")
        XCTAssertEqual(card.title, "Demo-Karte")
        XCTAssertEqual(card.subtitle, "Untertitel")
        XCTAssertEqual(card.order, 7)
        XCTAssertEqual(card.pages.count, 2)
        XCTAssertEqual(card.pages[0].title, "Seite eins")
        XCTAssertEqual(card.pages[0].blocks, [
            .paragraph("Erster Absatz geht weiter."),
            .heading(level: 2, text: "Abschnitt"),
            .bullets(["Punkt a", "Punkt b"]),
            .numbered(["Erstens", "Zweitens"]),
            .table(header: ["A", "B"], rows: [["1", "2"]]),
            .note("Hinweis zweite Zeile")
        ])
        XCTAssertEqual(card.pages[1].index, 1)
        XCTAssertTrue(card.pages[1].plainText.contains("Text mit fett und Link."))
    }

    func testFallbackIDAndErrors() throws {
        let card = try CardParser.parse("---\ntitle: X\n---\n# P\nText", fallbackID: "file-name")
        XCTAssertEqual(card.id, "file-name")
        XCTAssertThrowsError(try CardParser.parse("# no front matter"))
        XCTAssertThrowsError(try CardParser.parse("---\nid: a\n---\n# P")) { error in
            XCTAssertEqual(error as? CardParserError, .missingField("title"))
        }
        XCTAssertThrowsError(try CardParser.parse("---\nid: a\ntitle: T\n---\nkein Seitentitel")) { error in
            XCTAssertEqual(error as? CardParserError, .noPages)
        }
    }

    func testWindowsLineEndings() throws {
        let card = try CardParser.parse("---\r\nid: w\r\ntitle: W\r\n---\r\n# P\r\n- a\r\n- b\r\n")
        XCTAssertEqual(card.pages[0].blocks, [.bullets(["a", "b"])])
    }
}

final class DTGTests: XCTestCase {

    private func date(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int, offsetHours: Int) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: offsetHours * 3600)!
        return cal.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi))!
    }

    func testExampleFromDRKSource() {
        // 25 July 2006, 13:02 local summer time -> 251302jul06
        let summer = TimeZone(secondsFromGMT: 7200)!
        let d = date(2006, 7, 25, 13, 2, offsetHours: 2)
        XCTAssertEqual(DTG.format(d, style: .local, timeZone: summer), "251302jul06")
        XCTAssertEqual(DTG.format(d, style: .localWithZone, timeZone: summer), "251302Bjul06")
        XCTAssertEqual(DTG.format(d, style: .utc, timeZone: summer), "251102Zjul06")
    }

    func testWinterAndDateRollover() {
        let winter = TimeZone(secondsFromGMT: 3600)!
        let d = date(2026, 12, 12, 15, 30, offsetHours: 1)
        XCTAssertEqual(DTG.format(d, style: .local, timeZone: winter), "121530dec26")
        XCTAssertEqual(DTG.format(d, style: .localWithZone, timeZone: winter), "121530Adec26")
        XCTAssertEqual(DTG.format(d, style: .utc, timeZone: winter), "121430Zdec26")

        // 1 January 00:30 local winter time is still 31 December in UTC.
        let newYear = date(2027, 1, 1, 0, 30, offsetHours: 1)
        XCTAssertEqual(DTG.format(newYear, style: .local, timeZone: winter), "010030jan27")
        XCTAssertEqual(DTG.format(newYear, style: .utc, timeZone: winter), "312330Zdec26")
    }

    func testZoneLetters() {
        XCTAssertEqual(DTG.zoneLetter(forOffsetSeconds: 0), "Z")
        XCTAssertEqual(DTG.zoneLetter(forOffsetSeconds: 3600), "A")
        XCTAssertEqual(DTG.zoneLetter(forOffsetSeconds: 7200), "B")
        XCTAssertEqual(DTG.zoneLetter(forOffsetSeconds: 9 * 3600), "I")
        XCTAssertEqual(DTG.zoneLetter(forOffsetSeconds: 10 * 3600), "K")
        XCTAssertEqual(DTG.zoneLetter(forOffsetSeconds: 12 * 3600), "M")
        XCTAssertEqual(DTG.zoneLetter(forOffsetSeconds: -3600), "N")
        XCTAssertEqual(DTG.zoneLetter(forOffsetSeconds: -5 * 3600), "R")
        XCTAssertEqual(DTG.zoneLetter(forOffsetSeconds: -12 * 3600), "Y")
        XCTAssertNil(DTG.zoneLetter(forOffsetSeconds: 19800))   // UTC+5:30
        XCTAssertNil(DTG.zoneLetter(forOffsetSeconds: 14 * 3600))
    }
}

final class SearchTests: XCTestCase {

    private let cards: [Card] = [
        try! CardParser.parse("""
        ---
        id: bt
        title: Buchstabiertafeln
        ---
        # Inland
        | Ü | Übermut |
        # Zahlen
        Zwei wird zwo gesprochen.
        """)
    ]

    func testAccentAndCaseInsensitive() {
        let hits = CardSearch.search("ubermut", in: cards)
        XCTAssertEqual(hits.map(\.pageIndex), [0])
        XCTAssertTrue(hits[0].snippet.contains("Übermut"))
    }

    func testAllTermsMustMatchAndTitleCounts() {
        XCTAssertEqual(CardSearch.search("zwo gesprochen", in: cards).map(\.pageIndex), [1])
        XCTAssertEqual(CardSearch.search("buchstabier zwo", in: cards).map(\.pageIndex), [1])
        XCTAssertTrue(CardSearch.search("zwo übermut", in: cards).isEmpty)
        XCTAssertTrue(CardSearch.search("z", in: cards).isEmpty)
    }

    func testFoldingKeepsLength() {
        let s = "Straße Ärger ÖKONOM"
        XCTAssertEqual(TextFolding.fold(s).count, s.count)
        XCTAssertEqual(String(TextFolding.fold(s)), "strase arger okonom")
    }
}

/// Checks the cards that ship with the app.
final class BundledCardsTests: XCTestCase {

    private var cardsDirectory: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()   // TaKaCoreTests
            .deletingLastPathComponent()   // Tests
            .deletingLastPathComponent()   // TaKaCore
            .deletingLastPathComponent()   // Packages
            .deletingLastPathComponent()   // repo root
            .appendingPathComponent("Cards")
    }

    func testAllBundledCardsParse() throws {
        let files = try FileManager.default.contentsOfDirectory(at: cardsDirectory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "md" }
        XCTAssertFalse(files.isEmpty, "No cards found in \(cardsDirectory.path)")

        var ids = Set<String>()
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            let card = try CardParser.parse(text, fallbackID: file.deletingPathExtension().lastPathComponent)
            XCTAssertTrue(ids.insert(card.id).inserted, "Duplicate card id \(card.id)")
            XCTAssertEqual(card.id, file.deletingPathExtension().lastPathComponent,
                           "Card id should match the file name: \(file.lastPathComponent)")

            for page in card.pages {
                XCTAssertFalse(page.blocks.isEmpty, "\(card.id): page '\(page.title)' is empty")
                for case let .table(header, rows) in page.blocks {
                    for row in rows {
                        XCTAssertEqual(row.count, header.count,
                                       "\(card.id): table row \(row) on '\(page.title)' has wrong column count")
                    }
                }
            }

            // Every content card must end with a sources page.
            if card.id != "ueber" {
                XCTAssertEqual(card.pages.last?.title, "Quellen", "\(card.id) needs a 'Quellen' page at the end")
            }
        }
    }
}
