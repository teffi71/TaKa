# TaKa – Taschenkarten für BOS

**Taschenkarten für Einsatzkräfte auf iPhone und iPad – offline, kostenlos, quelloffen.**

*[English version below](#english)*

TaKa ist eine iOS-App für Helferinnen und Helfer im THW, in Feuerwehren und Hilfsorganisationen. Sie zeigt kurze Nachschlagekarten – Buchstabiertafeln, taktische Zeit, Sprechfunk, taktische Zeichen, Knoten – und nimmt eigene Karten als PDF oder Bild auf.

> Keine offizielle App des THW oder einer anderen Organisation und unabhängig von anderen Apps mit ähnlichem Namen. Die Karten fassen öffentliche Quellen zusammen und ersetzen keine Ausbildung und keine Vorschrift.

## Funktionen

- Karten nativ dargestellt: Dunkelmodus, roter Nachtmodus, einstellbare Schriftgröße, Volltextsuche
- Blättern durch Antippen des linken/rechten Rands oder Wischen, Mitte antippen für Vollbild
- Suche über alle Seiten aller Karten, unabhängig von Groß-/Kleinschreibung und Umlauten
- Vier Favoriten, nach Kartenfarbe eingefärbt
- Laufende DTG-Uhr (`121530dec26`, `121530Adec26` oder `121430Zdec26`): antippen wechselt das Format, gedrückt halten kopiert
- Bildschirm bleibt beim Lesen an (optional), letzte Karte und Seite werden gemerkt
- Eigene Karten als PDF oder Bild (Dateien-App, Teilen, „Öffnen in…“)
- Import-Editor für Druckbögen: Raster wählen (z. B. 4 × 2) oder Rahmen ziehen – jedes Feld wird eine eigene, scharfe und durchsuchbare Seite
- Vorschlag der Lesereihenfolge: doppelte Exemplare weglassen, nach Abschnittsnummern sortieren, sonst Vorder-/Rückseite (lange oder kurze Kante)
- Nachtansicht für eigene PDFs: invertiert oder gedimmt
- Eigene Karten per langem Drücken umbenennen, neu zuschneiden oder löschen
- Werkzeuge: Buchstabier-Helfer (BOS oder ICAO) und DTG-Rechner (Datum ↔ DTG)
- Komplett offline, kein Konto, kein Tracking

## Mitgelieferte Karten

| Karte | Inhalt | Hauptquellen |
|---|---|---|
| Buchstabiertafeln | BOS-Tafel, ICAO/NATO mit Zahlen, DIN 5009:2022 | THW-Handbuch Sprechfunk, Wikipedia |
| Taktische Zeit (DTG) | Aufbau, Monate, Zeitzonen | DRK-Ausbildungsunterlagen, Wikipedia |
| Taktische Zeichen | Grundzeichen, Farben, Größenordnung, Beispiele | BBK-Empfehlung 2024, DRK-DV 102, Grafiken von Jonas Köritz (CC0) |
| Sprechfunk | Regeln, Betriebsworte, Anruf, Vorrangstufen, Kennwörter | THW-Handbuch Sprechfunk, THW-Taschenkarte, NLBK |
| Stiche, Knoten, Bunde | Leinenarbeit aus der THW-Grundausbildung | THW-Ausbildungshandbuch GA LA 3 |
| Online-Werkzeuge | Links zu freien Übungs-, Formular- und Kartenwerkzeugen | Angaben der jeweiligen Websites |

Jede Karte endet mit einer Seite **Quellen**.

## Bauen

Voraussetzungen: Mac mit Xcode 16 oder neuer, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
git clone https://github.com/teffi71/TaKa.git
cd TaKa
xcodegen generate
open TaKa.xcodeproj
```

In Xcode beim Target **TaKa** unter *Signing & Capabilities* das eigene Team wählen (oder `DEVELOPMENT_TEAM` in `project.yml` anpassen). Das Xcode-Projekt wird aus `project.yml` erzeugt und nicht eingecheckt.

### Tests

Parser, Suche, Buchstabier-Logik und DTG liegen in einem Swift-Paket, das auch unter Linux läuft:

```bash
swift test --package-path Packages/TaKaCore
```

Die Tests prüfen auch jede Karte in `Cards/`: Tabellenspalten, Bilder, Quellenseite. Die CI läuft unter Linux und macOS und baut die App für den iOS-Simulator.

## Aufbau des Projekts

```
Cards/                  Mitgelieferte Karten (Markdown) und Bilder
App/TaKa/               SwiftUI-App
App/Resources/          Assets, Übersetzungen (de/en), Datenschutz-Manifest
Packages/TaKaCore/      Kartenmodell, Parser, Suche, DTG, Buchstabieren (+ Tests)
docs/                   GitHub Pages: Datenschutzerklärung
project.yml             XcodeGen-Projektdefinition
```

## Eine Karte schreiben

Karten sind Markdown-Dateien in `Cards/`. Der Dateiname muss der `id` entsprechen.

```markdown
---
id: beispiel
title: Beispielkarte
subtitle: Eine Zeile für die Liste
order: 50
category: grundlagen
icon: book
updated: 2026-12-13
---

# Erste Seite

Jede Zeile mit "# " beginnt eine neue Seite.

## Zwischenüberschrift

- Aufzählung
1. Nummerierte Liste

| Spalte A | Spalte B |
|---|---|
| 1 | 2 |

> [!MERKE] Ein blauer Hinweis.
> [!ACHTUNG] Ein roter Warnhinweis.
> [!BEISPIEL] Ein Beispiel, z. B. ein Funkspruch.

![Bildunterschrift](images/ordner/bild.png)

# Quellen

- Quelle mit Link, Ausgabe und Datum
```

`category`: `grundlagen`, `funk`, `technik` oder `info`. `icon`: ein SF-Symbol-Name. Untereinanderstehende Bildzeilen werden als Raster mit Bildunterschriften angezeigt.

Regeln für Inhalte:

1. Nur Fakten aus öffentlichen, zitierbaren Quellen. Jede Karte endet mit einer Seite **Quellen**.
2. In eigenen Worten schreiben. Keine Texte oder Grafiken aus anderen Apps, Taschenkarten, Handbüchern oder dem THW-Extranet übernehmen.
3. Regionale oder organisationsspezifische Regeln als solche kennzeichnen.

## Mitmachen

Fehler gefunden? Bitte ein Issue mit der Quelle anlegen, die den richtigen Inhalt belegt. Pull Requests für neue Karten sind willkommen. Mit einem Beitrag stimmst du zu, dass er unter den Lizenzen dieses Projekts veröffentlicht wird.

## Lizenz

- App-Code: [PolyForm Noncommercial 1.0.0](LICENSE) – frei für jede nichtkommerzielle Nutzung, ausdrücklich auch für gemeinnützige Organisationen und Organisationen der Gefahrenabwehr. Kommerzielle Nutzung nur mit Erlaubnis.
- Mitgelieferte Karten in `Cards/`: [CC BY-NC-SA 4.0](LICENSE-CARDS.md)
- Grafiken der taktischen Zeichen in `Cards/images/tz/`: Jonas Köritz, gemeinfrei (CC0 1.0)

Name und Logo des THW gehören der Bundesanstalt Technisches Hilfswerk. Dieses Projekt steht in keiner Verbindung zu ihr.

---

<a id="english"></a>

# English

**Pocket reference cards ("Taschenkarten", short "TaKa") for German emergency services on iPhone and iPad – offline, free, source-available.**

TaKa is an iOS app for members of the THW, fire brigades and relief organisations in Germany. It shows short reference cards – spelling alphabets, the tactical date-time group, radio procedure, tactical symbols, knots – and lets you add your own cards as PDF or image. The built-in cards are in German.

> Not an official app of the THW or any other organisation, and independent of other apps with similar names. The cards summarise public sources and do not replace training or regulations.

**Features:** native cards with dark and red night mode, adjustable text size and full-text search; tap or swipe to turn pages; four favorites; live DTG clock; import editor that splits print sheets (e.g. 4 × 2 pocket cards) into single pages and suggests the reading order (duplicates left out, section numbers, double-sided); inverted or dimmed night view for your own PDFs; spelling helper (BOS/ICAO) and DTG calculator; fully offline, no account, no tracking.

**Building:** Xcode 16+ and XcodeGen – `brew install xcodegen && xcodegen generate && open TaKa.xcodeproj`, then pick your team under *Signing & Capabilities*. Core tests: `swift test --package-path Packages/TaKaCore`.

**Writing cards:** Markdown files in `Cards/`, format as in the German section above. Every card ends with a "Quellen" (sources) page; write in your own words.

**Licence:** app code under [PolyForm Noncommercial 1.0.0](LICENSE) (any noncommercial use, explicitly including public safety and charitable organisations; commercial use only with permission); cards under [CC BY-NC-SA 4.0](LICENSE-CARDS.md); tactical symbol graphics by Jonas Köritz, public domain (CC0 1.0).

The THW name and logo belong to the Bundesanstalt Technisches Hilfswerk. This project is not affiliated with it.
