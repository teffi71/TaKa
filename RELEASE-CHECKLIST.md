# Veröffentlichung im App Store – Checkliste

Schritt für Schritt vom Repository bis in den App Store. Stand: Dezember 2026, Version 1.0.0.
Apple ändert Formulare gelegentlich; wenn eine Bezeichnung abweicht, gilt der Text in App Store Connect.

*English summary at the end.*

## 0. Schon erledigt

- [x] Öffentliches Repository `teffi71/TaKa`, CI grün
- [x] GitHub Pages aus `main` / `docs` – Datenschutz: `https://teffi71.github.io/TaKa/privacy`
- [x] App läuft auf dem iPhone (Personal Team)
- [x] Apple Developer Program als Einzelperson bezahlt (Bestellung W1418782552)

## 1. Mitgliedschaft aktiv?

- [ ] E-Mail „Willkommen im Apple Developer Program“ abwarten. Laut Apple kann die Bearbeitung bis zu 48 Stunden dauern.
      Solange developer.apple.com/account „Pending“ zeigt: **nicht** erneut auf „complete your purchase“ klicken.
      Nach 48 Stunden noch „Pending“ → developer.apple.com/contact, Bestellnummer angeben.
- [ ] developer.apple.com/account → **Membership details** → **Team ID** notieren.
      Weicht sie von `2NPD9JRLU6` ab: in `project.yml` bei `DEVELOPMENT_TEAM` eintragen, dann `xcodegen generate`.
- [ ] Xcode → **Settings → Accounts** → Apple-ID auswählen → das Team sollte jetzt ohne „(Personal Team)“ erscheinen.
- [ ] Xcode → Target **TaKa** → **Signing & Capabilities** → Team: das bezahlte Team. „Automatically manage signing“ bleibt an.

## 2. App in App Store Connect anlegen

appstoreconnect.apple.com → **Apps** → **+** → **Neue App**

| Feld | Eintrag |
|---|---|
| Plattformen | iOS |
| Name | TaKa – Taschenkarten für BOS |
| Primäre Sprache | Deutsch |
| Bundle-ID | `org.gliessmann.taka` (wird von Xcode registriert, sobald das bezahlte Team signiert hat; falls sie fehlt: einmal mit dem neuen Team auf dem iPhone starten) |
| SKU | `taka-ios` |
| Benutzerzugriff | Vollständiger Zugriff |

Ist der Name schon vergeben, Ausweichname: „TaKa – BOS-Taschenkarten“.

## 3. App-Informationen (linke Leiste)

- [ ] **Untertitel** (Deutsch): siehe Store-Texte unten.
- [ ] **Kategorie**: primär **Nachschlagewerke**, sekundär **Dienstprogramme**.
- [ ] **Rechte an Inhalten**: „Enthält Inhalte Dritter“ → **Ja**, und bestätigen, dass du die Rechte hast.
      Begründung für dich: Die Karten sind eigene Zusammenfassungen mit Quellenangabe, die taktischen Zeichen sind gemeinfrei (CC0), Links führen auf fremde Websites.
- [ ] **Altersfreigabe** → Fragebogen bearbeiten. Überall **Nein / Keine**:
      Gewalt, Sexualität, Horror, Drogen, Glücksspiel, Wettbewerbe – keine.
      Medizinische oder Wellness-Themen – nein.
      Uneingeschränkter Webzugriff – nein (Links öffnen Safari, die App hat keinen eigenen Browser).
      Nutzergenerierte Inhalte, Chat, Werbung – nein (eigene Karten bleiben auf dem Gerät und werden mit niemandem geteilt).
      Erwartetes Ergebnis: **4+**.
- [ ] **EU-Gesetz über digitale Dienste (DSA)** → Händlerstatus.
      Für eine kostenlose App ohne geschäftlichen Zweck üblich: **„Kein Händler“**. Dann werden keine Kontaktdaten veröffentlicht; EU-Nutzer sehen einen Hinweis, dass Verbraucherrechte gegenüber dir nicht gelten.
      Die Einschätzung musst du selbst treffen – das hier ist keine Rechtsberatung.

## 4. Preise und Verfügbarkeit

- [ ] Preis: **0,00 € (kostenlos)**.
- [ ] Verfügbarkeit: alle Länder, oder nur Deutschland, Österreich, Schweiz.

## 5. App-Datenschutz

- [ ] **Datenschutzrichtlinie-URL**: `https://teffi71.github.io/TaKa/privacy`
- [ ] **Datenerfassung** → „Nein, wir erfassen keine Daten von dieser App“ → **Veröffentlichen**.
      Passt zum Datenschutz-Manifest der App (`PrivacyInfo.xcprivacy`: kein Tracking, keine erfassten Daten).

## 6. Bildschirmfotos

Pflicht sind (Stand Apple-Hilfe, Dezember 2026):

| Gerät | Größe (Hochformat) | Simulator |
|---|---|---|
| iPhone mit Dynamic Island, mittleres Display | 1206 × 2622 oder 1179 × 2556 px | „iPhone 17 Pro“ |
| iPad 13 Zoll (weil TaKa auch auf dem iPad läuft) | 2064 × 2752 oder 2048 × 2732 px | „iPad Pro 13-inch“ |

- [ ] Xcode → Ziel „iPhone 17 Pro“ → ⌘R. Im Simulator **⌘S** speichert ein Bildschirmfoto auf dem Schreibtisch.
- [ ] Je Gerät 3–5 Fotos, z. B.:
      1. Kartenliste mit DTG-Uhr und Favoriten
      2. Buchstabiertafel (BOS)
      3. Taktische Zeichen (Größenordnung)
      4. Buchstabier-Helfer mit einem Beispielwort
      5. Nachtmodus (rot)
- [ ] **Keine** THW-Extranet-PDFs oder fremden Logos auf den Fotos. Für ein Foto des Import-Editors einen selbst erstellten Beispiel-Druckbogen nehmen.
- [ ] Hochladen unter **App Store → iOS-App 1.0 → Vorschauen und Bildschirmfotos**.

## 7. Build hochladen

- [ ] Prüfen, dass `project.yml` die Version **1.0.0** hat und die Build-Nummer höher ist als bei jedem früheren Upload. Für jeden weiteren Upload: Build-Nummer erhöhen, `xcodegen generate`.
- [ ] Xcode → Ausführungsziel oben: **Any iOS Device (arm64)**.
- [ ] **Product → Archive**. Danach öffnet sich der Organizer.
- [ ] **Distribute App** → **App Store Connect** → **Upload** → Vorgaben übernehmen → **Upload**.
- [ ] Nach einigen Minuten bis etwa einer Stunde erscheint der Build in App Store Connect unter **TestFlight**. Apple schickt eine E-Mail, wenn er verarbeitet ist.
- [ ] Die Frage zur Exportkontrolle (Verschlüsselung) erscheint nicht, weil `ITSAppUsesNonExemptEncryption = false` in der Info.plist steht.
- [ ] Optional: über **TestFlight** auf dem eigenen iPhone installieren und kurz testen.

## 8. Version 1.0 ausfüllen und einreichen

Unter **App Store → iOS-App 1.0**:

- [ ] **Werbetext, Beschreibung, Keywords**: siehe Store-Texte unten (Deutsch). Für Englisch oben rechts die Sprache **Englisch (USA)** oder **Englisch (UK)** hinzufügen und die englischen Texte eintragen – optional.
- [ ] **Support-URL**: `https://github.com/teffi71/TaKa/issues`
- [ ] **Marketing-URL** (optional): `https://teffi71.github.io/TaKa/`
- [ ] **Copyright**: `2026 Stefan Gliessmann` (so, wie dein Name im Entwicklerkonto steht)
- [ ] **Build**: auf **+** tippen und den hochgeladenen Build wählen.
- [ ] **App-Review-Informationen**:
      Anmeldung erforderlich: **nein**.
      Kontakt: Name, Telefon, E-Mail (nur für Apple sichtbar).
      Notizen (Englisch):
      > Free reference app for volunteers in German emergency services (THW, fire brigades, relief organisations). No login, no network access, works fully offline. The built-in cards are short summaries in German; each card lists its public sources on its last page. Users can add their own PDF or image cards with the + button; the import editor splits print sheets into single pages.
- [ ] **Veröffentlichung der Version**: „Diese Version automatisch veröffentlichen“ oder „manuell“ – nach Wunsch.
- [ ] **Zur Prüfung hinzufügen** → **Zur Prüfung einreichen**.

Lehnt Apple ab, steht der Grund im **App Review**-Bereich. Dann den Text hierher kopieren – meist reicht eine Antwort oder eine kleine Änderung.

## 9. Nach der Freigabe

- [ ] App-Store-Link in README und `docs/index.md` eintragen.
- [ ] Optional: im Gruppenraum des THW-Extranets auf die App hinweisen (nur Link und eigene Worte).

---

## Store-Texte

### Deutsch

**Name (max. 30):** TaKa – Taschenkarten für BOS
**Untertitel (max. 30):** Funk, DTG, Knoten – offline
**Werbetext (max. 170):** Buchstabiertafeln, Sprechfunk, taktische Zeit, taktische Zeichen und Knoten – offline in der Hosentasche. Eigene Karten als PDF oder Bild hinzufügen.

**Beschreibung:**

TaKa bringt kurze Nachschlagekarten für Einsatzkräfte auf iPhone und iPad – für Ausbildung, Übung und Einsatz.

ENTHALTENE KARTEN
• Buchstabiertafeln: BOS-Funk, ICAO/NATO mit Zahlen, DIN 5009:2022
• Taktische Zeit (DTG): Aufbau, Monatskürzel, Zeitzonen
• Taktische Zeichen: Grundzeichen, Farben, Größenordnung, THW-Beispiele
• Sprechfunk: Grundregeln, Betriebsworte, Anruf, Vorrangstufen, BOS-Kennwörter
• Stiche, Knoten, Bunde: Arbeiten mit Leinen und Sicherheitsregeln
• Online-Werkzeuge: Links zu freien Übungs-, Formular- und Kartenwerkzeugen

Jede Karte nennt ihre Quellen.

WERKZEUGE
• Buchstabier-Helfer: ein Wort nach BOS- oder ICAO-Tafel buchstabieren
• DTG-Rechner: Datum in DTG umwandeln und umgekehrt
• Laufende DTG-Uhr (lokal, mit Zeitzone oder UTC) – antippen wechselt das Format

EIGENE KARTEN
• PDFs und Bilder hinzufügen, z. B. Taschenkarten deiner Organisation
• Druckbögen zerlegen: Raster wählen, jedes Feld wird eine eigene Seite
• TaKa schlägt die Lesereihenfolge vor und lässt doppelte Exemplare weg

LESEN
• Blättern durch Antippen des Bildschirmrands oder Wischen
• Vollbild, Schriftgröße per Zoom, Volltextsuche über alle Karten
• Vier farbige Favoriten
• Hell, Dunkel oder roter Nachtmodus, der die Dunkelanpassung der Augen schont
• Bildschirm bleibt beim Lesen an (optional)

DATENSCHUTZ
Kein Konto, keine Werbung, kein Tracking, kein Internet nötig. Alles bleibt auf deinem Gerät.

QUELLOFFEN
Kostenlos, der Quelltext liegt auf GitHub. Fehler gefunden oder eine Idee für eine neue Karte? Mach mit.

HINWEIS
TaKa ist keine offizielle App einer Behörde oder Hilfsorganisation und unabhängig von anderen Apps mit ähnlichem Namen. Die Karten ersetzen keine Ausbildung und keine Dienstvorschrift.

**Keywords (max. 100 Zeichen):** Taschenkarte,Sprechfunk,Funk,DTG,Buchstabiertafel,Knoten,THW,Feuerwehr,Katastrophenschutz,Zeichen

### English

**Name (max. 30):** TaKa – Taschenkarten für BOS
**Subtitle (max. 30):** Pocket cards for responders
**Promotional text (max. 170):** Spelling alphabets, radio procedure, date-time groups, tactical symbols and knots for German emergency services – offline, in your pocket.

**Description:**

TaKa puts short reference cards for German emergency services on your iPhone and iPad – for training, exercises and deployments. The built-in cards are in German.

INCLUDED CARDS
• Spelling alphabets: German BOS radio, ICAO/NATO with numbers, DIN 5009:2022
• Tactical time (DTG): format, month abbreviations, time zones
• Tactical symbols: basic symbols, colours, unit sizes, THW examples
• Radio procedure: rules, procedure words, calls, priority levels, call words
• Knots and lashings: working with lines, safety rules
• Online tools: links to free practice, form and map tools

Every card lists its sources.

TOOLS
• Spelling helper: spell a word with the BOS or ICAO alphabet
• DTG calculator: date to date-time group and back
• Live DTG clock (local, with zone letter, or UTC) – tap to change the format

YOUR OWN CARDS
• Add PDFs and images, such as your organisation's pocket cards
• Split print sheets: pick a grid, each panel becomes its own page
• TaKa suggests the reading order and leaves out duplicate copies

READING
• Turn pages by tapping the screen edge or swiping
• Full screen, pinch to change text size, full-text search across all cards
• Four coloured favorites
• Light, dark or red night mode that protects your night vision
• Keep the screen on while reading (optional)

PRIVACY
No account, no ads, no tracking, no internet needed. Everything stays on your device.

SOURCE CODE
Free, with the source code on GitHub.

NOTE
TaKa is not an official app of any authority or relief organisation and is independent of other apps with similar names. The cards do not replace training or regulations.

**Keywords (max. 100):** pocket card,radio,BOS,DTG,date time group,spelling alphabet,NATO,knots,THW,fire brigade

---

## English summary

1. Wait for the membership to become active; check the Team ID.
2. Create the app in App Store Connect (bundle ID `org.gliessmann.taka`, SKU `taka-ios`).
3. App information: category Reference / Utilities, content rights, age rating (all "no" → 4+), DSA trader status.
4. Price free. 5. Privacy: URL above, "Data Not Collected".
6. Screenshots: iPhone (Dynamic Island, medium display) and 13-inch iPad, from the simulator.
7. Archive and upload from Xcode. 8. Fill in version 1.0, pick the build, submit for review.
