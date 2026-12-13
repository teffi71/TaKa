# Release checklist (App Store)

Step by step from this repo to the App Store. Steps marked 💶 need the paid Apple Developer Program.

## 1. GitHub

- [ ] Create the public repo `teffi71/TaKa` (empty, no README) and push this folder:
  ```bash
  cd TaKa
  git init -b main
  git add .
  git commit -m "TaKa 0.1.0"
  git remote add origin git@github.com:teffi71/TaKa.git
  git push -u origin main
  ```
- [ ] Check that both CI jobs are green (*Actions* tab). Fix anything red before going on.
- [ ] *Settings → Pages*: source **Deploy from a branch**, branch `main`, folder `/docs`.
- [ ] Open `https://teffi71.github.io/TaKa/privacy.html` and check the privacy page loads. This is the privacy-policy URL for App Store Connect.

## 2. Run it on your iPhone

- [ ] `brew install xcodegen && xcodegen generate && open TaKa.xcodeproj`
- [ ] Target **TaKa** → *Signing & Capabilities* → pick your team.
- [ ] Run on your iPhone. Test: page turning, full screen, pinch, search, favorites, DTG clock (all three formats), keep-awake, importing a PDF and a photo, deleting a user card, German and English device language, dark mode, iPad.

## 3. Apple Developer Program 💶

- [ ] Enrol as an **individual** at developer.apple.com (identity check, 99 €/year).
- [ ] In App Store Connect → *Business*: declare **non-trader** under the EU Digital Services Act (free app, no income). If you are unsure whether that applies to you, get advice; this checklist is not legal advice.

## 4. App Store Connect record 💶

- [ ] *Apps → + → New App*
  - Platform: iOS
  - Name: **TaKa – Taschenkarten für BOS** (App Store Connect tells you if the name is taken; fallback: "TaKa – BOS-Taschenkarten")
  - Primary language: German
  - Bundle ID: `org.gliessmann.taka` (register it under *Certificates, Identifiers & Profiles* first if it is not offered)
  - SKU: `taka`
- [ ] Category: **Reference** (Nachschlagewerke), secondary: **Utilities**
- [ ] Price: free. Availability: all countries or just Germany/Austria/Switzerland.
- [ ] *App Privacy*: privacy policy URL (step 1), data collection: **"Data Not Collected"**.
- [ ] Age rating questionnaire: answer "None" everywhere.

## 5. Build and upload 💶

- [ ] Raise `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` in `project.yml` for every upload, then `xcodegen generate`.
- [ ] Xcode: destination **Any iOS Device** → *Product → Archive* → *Distribute App* → *App Store Connect* → *Upload*.
- [ ] Export compliance is answered by `ITSAppUsesNonExemptEncryption = false` in the Info.plist.
- [ ] Optional: test the build via TestFlight first.

## 6. Listing and submission 💶

- [ ] Screenshots in the sizes App Store Connect asks for (iPhone and, because the app supports it, iPad). Use the simulator: card list with DTG clock and favorites, a Buchstabiertafel page, the Sprechfunk page, search results, dark mode.
- [ ] Texts below (German and English).
- [ ] Support URL: `https://github.com/teffi71/TaKa/issues`
- [ ] Notes for the reviewer: "No login required. The app works fully offline. Users can add their own PDF/image cards via the + button."
- [ ] *Submit for Review*.

---

## Store texts

### Deutsch

**Name (max. 30):** TaKa – Taschenkarten für BOS
**Untertitel (max. 30):** Funk, DTG, Knoten – offline
**Werbetext:** Buchstabiertafeln, Sprechfunk, taktische Zeit und Knoten – offline in der Hosentasche. Eigene Karten als PDF oder Bild hinzufügen.

**Beschreibung:**

TaKa bringt kurze Nachschlagekarten für Einsatzkräfte auf iPhone und iPad – für Ausbildung, Übung und Einsatz.

ENTHALTENE KARTEN
• Buchstabiertafeln: BOS-Funk, ICAO/NATO mit Zahlen, DIN 5009:2022
• Taktische Zeit (DTG): Aufbau, Monatskürzel, Zeitzonen
• Sprechfunk: Grundregeln, Betriebsworte, Anruf, Vorrangstufen, BOS-Kennwörter
• Taktische Zeichen: Grundzeichen, Farben, Größenordnung, THW-Beispiele
• Stiche, Knoten, Bunde: Arbeiten mit Leinen und Sicherheitsregeln
• Online-Werkzeuge: Links zu freien Übungs- und Formularwerkzeugen

Jede Karte nennt ihre Quellen.

FUNKTIONEN
• Blättern durch Antippen des Bildschirmrands oder Wischen
• Vollbild, Schriftgröße per Zoom, Dunkelmodus
• Volltextsuche über alle Karten
• Vier farbige Favoriten
• Laufende DTG-Uhr (lokal, mit Zeitzone oder UTC)
• Bildschirm bleibt beim Lesen an (optional)
• Eigene Karten als PDF oder Bild hinzufügen

DATENSCHUTZ
Kein Konto, keine Werbung, kein Tracking, kein Internet nötig. Alles bleibt auf deinem Gerät.

QUELLOFFEN
Kostenlos und quelloffen auf GitHub. Fehler gefunden oder eine Idee für eine neue Karte? Mach mit.

HINWEIS
TaKa ist keine offizielle App einer Behörde oder Hilfsorganisation und unabhängig von anderen Apps mit ähnlichem Namen. Die Karten ersetzen keine Ausbildung und keine Dienstvorschrift.

**Keywords (max. 100 Zeichen):** Taschenkarte,Sprechfunk,Funk,DTG,Buchstabiertafel,Knoten,Einsatz,Feuerwehr,Katastrophenschutz

### English

**Name (max. 30):** TaKa – Taschenkarten für BOS
**Subtitle (max. 30):** Pocket cards for responders
**Promotional text:** Spelling alphabets, radio procedure, date-time groups and knots for German emergency services – offline, in your pocket.

**Description:**

TaKa puts short reference cards for German emergency services on your iPhone and iPad – for training, exercises and deployments. The built-in cards are in German.

INCLUDED CARDS
• Spelling alphabets: German BOS radio, ICAO/NATO with numbers, DIN 5009:2022
• Tactical time (DTG): format, month abbreviations, time zones
• Radio procedure: rules, procedure words, calls, priority levels, call words
• Tactical symbols: basic symbols, colours, unit sizes, THW examples
• Knots and lashings: working with lines, safety rules
• Online tools: links to free practice and form tools

Every card lists its sources.

FEATURES
• Turn pages by tapping the screen edge or swiping
• Full screen, pinch to change text size, dark mode
• Full-text search across all cards
• Four coloured favorites
• Live DTG clock (local, with zone letter, or UTC)
• Keep the screen on while reading (optional)
• Add your own cards as PDF or image

PRIVACY
No account, no ads, no tracking, no internet needed. Everything stays on your device.

SOURCE CODE
Free, with the source code on GitHub.

NOTE
TaKa is not an official app of any authority or relief organisation and is independent of other apps with similar names. The cards do not replace training or regulations.

**Keywords (max. 100):** pocket card,radio,BOS,DTG,date time group,spelling alphabet,NATO,knots,fire brigade,civil protection
