---
id: dtg
title: Taktische Zeit (DTG)
subtitle: Datum-Zeit-Gruppe lesen und schreiben
order: 20
category: grundlagen
icon: clock
updated: 2026-12-12
---

# Aufbau

Die taktische Zeit (Datum-Zeit-Gruppe, DTG) schreibt Datum und Uhrzeit als eine Zeichenfolge ohne Punkte, Doppelpunkte oder Leerzeichen.

**TThhmmMMMJJ**

| Teil | Bedeutung | Beispiel |
|---|---|---|
| TT | Tag, 2-stellig | 12 |
| hh | Stunde, 24 h | 15 |
| mm | Minute | 30 |
| MMM | Monat, engl., klein | dec |
| JJ | Jahr, 2-stellig | 26 |

Beispiel: **121530dec26** = 12. Dezember 2026, 15:30 Uhr.

> Kurzform: Für den laufenden Einsatz reicht oft die 6-stellige Angabe TThhmm, also **121530**.

# Monate

| Monat | Kürzel |
|---|---|
| Januar | jan |
| Februar | feb |
| März | mar |
| April | apr |
| Mai | may |
| Juni | jun |
| Juli | jul |
| August | aug |
| September | sep |
| Oktober | oct |
| November | nov |
| Dezember | dec |

> [!ACHTUNG] Die Kürzel sind englisch: **may**, **oct** und **dec**, nicht „mai“, „okt“, „dez“.

# Mit Zeitzone

Mit Zeitzonen-Buchstaben nach dem Uhrzeitteil: **TThhmmZMMMJJ**

| Buchstabe | Zeit | Abweichung |
|---|---|---|
| A (Alfa) | MEZ, Winterzeit | UTC+1 |
| B (Bravo) | MESZ, Sommerzeit | UTC+2 |
| Z (Zulu) | Weltzeit | UTC |

Beispiel: **121530Adec26** ist derselbe Zeitpunkt wie **121430Zdec26**.

> Welche Schreibweise gilt, legt die Führung bzw. Einsatzleitung fest. In multinationaler (NATO-)Zusammenarbeit wird Zulu (UTC) verwendet.

# Uhr in der App

Die Kartenliste kann oben eine laufende DTG-Uhr anzeigen. Das Format stellst du in den Einstellungen ein:

- **Lokal**: 121530dec26
- **Lokal mit Zone**: 121530Adec26 (A im Winter, B im Sommer, automatisch)
- **UTC (Zulu)**: 121430Zdec26

Die Uhr nutzt die Uhrzeit und Zeitzone des Geräts.

# Quellen

- DRK OV Oberhausen-Rheinhausen: *Taktische Zeit/Zeitangaben* – Format TThhmmMMMJJ, Beispiel 251302jul06, englische Monatskürzel, Kurzform TThhmm. [drk-oberhausen-rheinhausen.de](https://www.drk-oberhausen-rheinhausen.de/ausbildungsunterlagen/taktische-zeit-zeitangaben.html)
- Wikipedia: *Datum-Zeit-Gruppe* – Aufbau, Zeitzonenbuchstaben A (MEZ), B (MESZ), Z (UTC). [de.wikipedia.org](https://de.wikipedia.org/wiki/Datum-Zeit-Gruppe)
- Einsatzleiterwiki: *Taktische Zeit (DTG)* – Varianten 11-stellig (lokal) und 12-stellig (mit Zeitzone). [einsatzleiterwiki.de](https://wiki.einsatzleiterwiki.de/doku.php?id=allgemein:taktische_zeit)
- Wikipedia: *Date-time group*. [en.wikipedia.org](https://en.wikipedia.org/wiki/Date-time_group)
