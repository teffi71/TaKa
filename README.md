# TaKa – Taschenkarten für BOS

**Pocket reference cards ("Taschenkarten", short "TaKa") for German emergency services on iPhone and iPad.**

TaKa is a free, open-source iOS app for members of the THW, fire brigades and relief organisations. It shows short, offline reference cards – spelling alphabets, the tactical date-time group, radio procedure, knots – and lets you add your own cards as PDF or image.

> Not an official app of the THW or any other organisation, and independent of other apps with similar names. The cards summarise public sources and do not replace training or regulations.

## Features

- Cards drawn natively: dark mode, adjustable text size, full-text search
- Turn pages by tapping the left/right edge or swiping; tap the middle for full screen
- Pinch to zoom (text size for built-in cards, page zoom for PDFs)
- Search across all pages of all cards, accent-insensitive ("ubermut" finds "Übermut")
- Four coloured favorite tiles, each pointing to a card page
- Live DTG clock (`121530dec26`, `121530Adec26` or `121430Zdec26`): tap to switch format, hold to copy
- Light, dark and red night mode
- Keep the screen on while reading
- Remembers the last card and page
- Import your own cards as PDF or image (Files app, share sheet, "Open in…")
- Import editor for print sheets: pick a grid (e.g. 4 × 2) or draw frames, tap the areas in reading order; each area becomes one sharp, searchable page
- Rename, re-crop or delete your own cards with a long press
- Tools: spelling helper (BOS or ICAO) and DTG calculator (date ↔ DTG)
- Cards grouped by category with colours and icons; callout boxes for notes, cautions and examples
- Fully offline, no account, no tracking, no network access

## Built-in cards

| Card | Content | Main sources |
|---|---|---|
| Buchstabiertafeln | BOS table, ICAO/NATO letters and numbers, DIN 5009:2022 | THW Handbuch Sprechfunk, Wikipedia |
| Taktische Zeit (DTG) | Format, months, zone letters | DRK training material, Wikipedia |
| Sprechfunk | Rules, Betriebsworte, call structure, priority levels, BOS call words | THW Handbuch Sprechfunk, THW Taschenkarte, NLBK |
| Stiche, Knoten, Bunde | Knots and lashings from THW basic training, safety rules | THW Ausbildungshandbuch GA LA 3 |

Every card ends with a **Quellen** page listing its sources.

## Building

Requirements: a Mac with Xcode 16 or later, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
git clone https://github.com/teffi71/TaKa.git
cd TaKa
xcodegen generate
open TaKa.xcodeproj
```

In Xcode, select the **TaKa** target → *Signing & Capabilities* → choose your team. Then run on a simulator or your iPhone.

The Xcode project is generated from `project.yml` and is not checked in.

### Tests

The parsing, search and DTG logic lives in a Swift package that also runs on Linux:

```bash
swift test --package-path Packages/TaKaCore
```

The tests also parse every card in `Cards/` and check table columns and the sources page. CI runs them on Linux and macOS and builds the app for the iOS Simulator.

## Project layout

```
Cards/                      Built-in cards (Markdown)
App/TaKa/           SwiftUI app
App/Resources/              Assets, string catalog (en/de), privacy manifest
Packages/TaKaCore/  Card model, parser, search, DTG (+ tests)
docs/                       GitHub Pages: privacy policy
project.yml                 XcodeGen project definition
```

## Writing a card

Cards are Markdown files in `Cards/`. The file name must match the `id`.

```markdown
---
id: beispiel
title: Beispielkarte
subtitle: One line shown in the list
order: 50
category: grundlagen
icon: book
updated: 2026-12-12
---

# First page

Every line starting with "# " starts a new page.

## Sub-heading

- Bullet
1. Numbered item

| Column A | Column B |
|---|---|
| 1 | 2 |

> A highlighted note.

# Quellen

- Source with link, edition and date
```

Supported: `##`/`###` headings, paragraphs, bullet and numbered lists, tables, `>` notes, and inline **bold**, *italic* and [links](https://example.org).

Front matter also takes `category` (`grundlagen`, `funk`, `technik`, `info`) and `icon` (an SF Symbol name). Notes start with a marker to pick their box: `> [!MERKE]` (default), `> [!ACHTUNG]` or `> [!BEISPIEL]`.

Rules for content:

1. Only facts from public, citable sources. Every card ends with a **Quellen** page.
2. Write in your own words. Do not copy text or graphics from other apps, pocket cards or manuals.
3. Mark regional or organisation-specific rules as such.

## Contributing

Found a mistake? Please open an issue with the source that shows the correct content. Pull requests for new cards are welcome.

## Licence

- App code: [MIT](LICENSE)
- Built-in cards in `Cards/`: [CC BY-SA 4.0](LICENSE-CARDS.md)

The THW name and logo belong to the Bundesanstalt Technisches Hilfswerk. This project is not affiliated with it.
