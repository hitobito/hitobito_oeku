# Oeku Import

Importiert den Mitgliederexport von oeku (CSV) als Personen in hitobito. Die Logik ist analog
zum Florist-Import (`hitobito_florist/app/domain/florist_import`) aufgebaut.

## Aufruf

```sh
rake "oeku:import_people[CSV_FILE,LOG_FILE]"          # Import
rake "oeku:import_people:dryrun[CSV_FILE,LOG_FILE]"   # Probelauf, speichert nichts
rake "oeku:import_people:force[CSV_FILE,LOG_FILE]"    # ersetzt bestehende Personen mit gleicher ID
```

`LOG_FILE` ist optional (Default: `log/oeku_import_<Zeitstempel>.log`). Der Report wird daneben
mit gleichem Namen und Endung `.csv` geschrieben. Der Fortschritt wird auf STDERR ausgegeben,
die Zusammenfassung auf STDOUT.

## Ablauf

1. **Datei lesen** (`CsvTable`): Trennzeichen und Encoding werden erkannt (`Import::CsvParser`),
   leere Zeilen übersprungen. Spaltennamen werden ohne Rücksicht auf Gross-/Kleinschreibung
   erkannt. Fehlt eine der erwarteten Spalten (`Mappings::REQUIRED_HEADERS`) oder kommt eine
   doppelt vor, bricht der Import ab. Zusätzliche Spalten werden ignoriert.
2. **Voraussetzungen prüfen** (`Preconditions`): Kontaktkategorien (Telefon `work`, `landline`,
   `mobile`; zusätzliche E-Mail `other`; Social Account `website`), der Root-User (Autor der
   Notizen) und dass unter der obersten Gruppe eine Gruppe `Einzelmitglieder` angelegt werden
   kann. Sonst bricht der Import ab.
3. **Import-Gruppe** (`ImportGroup`): Die Gruppe «Import Datenmigration» vom Typ
   `Group::DachverbandEinzelmitglieder` unter der obersten Gruppe wird gesucht oder angelegt.
4. **Zeilen importieren**: Jede Zeile wird gelesen (`Row`), geprüft (`CheckedRow`), zu einer
   Person aufgebaut (`PersonBuilder`) und in einer eigenen Transaktion gespeichert. Eine
   fehlerhafte Zeile bricht den Import nicht ab.
5. **ID-Sequenz**: Nach einem echten Import wird die ID-Sequenz der Personen auf die höchste
   ID + 1 gesetzt.
6. **E-Mail-Validierung**: Nach einem echten Import wird
   `Contactable::EmailValidator.new.validate_people` als Hintergrundjob eingeplant
   (`.delay`, Delayed Job). Er prüft die Haupt- und zusätzlichen E-Mails **aller** Personen mit
   der konfigurierten Truemail-Validierung (`:mx`, mit DNS-Abfrage) und setzt bei ungültigen
   Adressen die Tags «E-Mail primär ungültig» bzw. «zusätzlich ungültig» (Adresse im Tooltip).
   Adressen werden nicht gesperrt; das ginge mit `rake "validate:people_email[block]"`.

Beim Probelauf wird alles in einer Transaktion ausgeführt und am Ende zurückgerollt; Log und
Report werden trotzdem geschrieben, die E-Mail-Validierung wird nicht eingeplant. Bricht der
Import ab, wird sie ebenfalls nicht eingeplant. E-Mails werden während des Imports nur mit Regex
geprüft (Truemail `:regex`), es gibt keine DNS-Abfragen.

## Zellwerte

Alle Werte werden getrimmt, geschützte Leerzeichen (U+00A0) durch normale ersetzt. Leere Zellen
gelten als nicht gesetzt. Zeilenumbrüche innerhalb einer Zelle bleiben erhalten, ausser wo
unten anders beschrieben.

## Spalten und Abbildung auf der Person

Jede Person erhält die Rolle `Group::DachverbandEinzelmitglieder::Einzelmitglied` in der Gruppe
«Import Datenmigration» mit `start_on` = Importdatum.

### Mitgliedernummer

| Spalte | Ziel | Logik |
|---|---|---|
| `Mitgliedernr.` | `id` | Muss eine ganze Zahl sein, sonst wird die Zeile abgelehnt. Nummern über 999 999 (`Mappings::ID_MAXIMUM`) gelten als Ausreisser, die Zeile wird übersprungen. |

### Name und Organisation

| Spalte | Ziel | Logik |
|---|---|---|
| `Vorname` | `first_name` | unverändert, auch Paare wie «Anna und Peter» |
| `Name` | `last_name` | unverändert |
| `Organisation` | `company_name` | mehrzeilige Werte werden mit Leerzeichen zu einer Zeile zusammengefügt |
| `Herr Frau` | `gender`, Notiz | siehe unten |

- Nur Organisation, weder Vor- noch Nachname: `company = true`.
- Organisation und Vor- und/oder Nachname: `company_name` wird gesetzt, `company = false`.
- Weder Name noch Organisation: die Zeile wird abgelehnt (hitobito verlangt einen Namen), auch
  wenn eine E-Mail vorhanden ist.

**Anrede → Geschlecht** (`Mappings::GENDERS`, ohne Rücksicht auf Gross-/Kleinschreibung):

- `m`: Herr, Herrn, Herrn Bischof, Herrn Pfarrer, Herrn Pfr., Monsieur, Abbé, Bruder, Curé, Frère
- `w`: Frau, Madame, Madam, Priorin, Schwester
- alle anderen Werte (z.B. «Herr und Frau», «Monsieur et Madame», «An»): kein Geschlecht

Jede gesetzte Anrede wird zusätzlich als Notiz «Anrede: <Wert>» abgelegt.

### Adresse

| Spalte | Ziel | Logik |
|---|---|---|
| `Strasse` | `street`, `housenumber` | Aufteilung siehe unten |
| `Postfach` | `postbox` | unverändert |
| `PLZ` | `zip_code` | Länderpräfix wird entfernt, siehe unten |
| `Ort` | `town` | unverändert |
| `Kanton` | `canton` | kleingeschrieben |
| `Land` | `country` | auf ISO-Code gemappt, siehe unten |

**Strasse und Hausnummer** (`Row#street_and_housenumber`):

1. Endet der Wert auf eine Hausnummer, wird sie abgetrennt
   (`Musterstrasse 82/61` → `Musterstrasse` / `82/61`).
2. Sonst: Beginnt der Wert mit einer Hausnummer, wird sie abgetrennt
   (`11, ch. des Lilas` → `ch. des Lilas` / `11`).
3. Sonst bleibt der ganze Wert in `street`, und `housenumber`bleibt leer. Das betrifft Werte ohne
   Nummer, mit Text vor *und* nach der Nummer (`Oberdorf 2, Pfarrhaus`,
   `Musterstrasse 51/Unitobler`) und Nummern ohne Trennung zum Text (`Avenue du Lac24`).

Eine Hausnummer besteht aus Ziffern, optional einem Buchstaben oder `bis`/`ter` (mit oder ohne
Leerzeichen: `6a`, `17 F`, `6bis`, `1 bis`) und optional einem Bereich mit `/` oder `-`
(`7-13`, `82/61`). Sie muss durch ein Nicht-Wort-Zeichen (Leerzeichen, Satzzeichen) vom Text
getrennt sein; `/` und `-` zählen nicht als Trennzeichen, da sie Nummern verbinden. Trennzeichen
zwischen Strasse und Nummer werden entfernt (`Höheweg, 57` → `Höheweg`), ein Abkürzungspunkt
bleibt (`Musterstr.11` → `Musterstr.` / `11`). Die Strasse muss mindestens einen Buchstaben
enthalten. Die Hausnummer wird so übernommen, wie sie im CSV steht (keine Normalisierung).

**Land** (`Mappings::COUNTRIES`, ohne Rücksicht auf Gross-/Kleinschreibung): CH, DE/Deutschland,
AT/Österreich, France/Franc → FR, Fürstentum Lichtenstein → LI, LU → LU, Belgien → BE,
Rumänien → RO, Ungarn → HU, canada → CA. Ein leeres Land bleibt leer. Ein unbekannter Wert wird
nicht übernommen (Notiz «Ungültiges Land: <Wert>», Tag `Datenmigration:Land ungültig`, Hinweis).

**PLZ mit Länderpräfix** (z.B. `D-76133`, `fl - 9494`): Das Präfix wird entfernt und das Land
daraus gesetzt (`Mappings::ZIP_PREFIXES`: A/AT → AT, B → BE, D/DE → DE, E → ES, F/FR → FR,
FL → LI, H → HU, L → LU, RO → RO). Das Land aus dem Präfix hat Vorrang vor der Spalte `Land`;
widersprechen sie sich, gibt es einen Hinweis. Ein unbekanntes Präfix bleibt Teil der PLZ.

### Kontaktdaten

| Spalte | Ziel |
|---|---|
| `E Mail` | `email` (kleingeschrieben) |
| `E Mail zweite`, `E Mail dritte`, `E_Mail vierte` | zusätzliche E-Mail, Kategorie `other`, Label «E-Mail zweite» / «E-Mail dritte» / «E-Mail vierte» (kleingeschrieben) |
| `Telefon G` | Telefonnummer, Kategorie `work` |
| `Telefon p` | Telefonnummer, Kategorie `landline` |
| `Natel` | Telefonnummer, Kategorie `mobile` |
| `Internetseite` | Social Account, Kategorie `website`; mehrere Webseiten durch Komma oder Zeilenumbruch getrennt, Leerzeichen innerhalb einer Adresse werden entfernt |

Ist die Haupt-E-Mail bereits bei einer anderen Person vergeben (auch durch eine frühere Zeile
desselben Imports), wird sie nicht als `email` gesetzt, sondern als zusätzliche E-Mail
(Kategorie `other`, Label «Duplikat») erfasst. Es gibt keinen Duplikatabgleich von Personen.

**Telefonnummern bereinigen** (`PhoneNumberCleaner`): Ist eine Telefonnummer als Ganzes ungültig
oder enthält sie Zusatzangaben, wird in der Zelle nach einer gültigen Nummer gesucht.
Zusatzangaben sind Buchstaben (Namen, «Fax», «Direktwahl», Kommentare), eine Durchwahl am Ende
(`/28`, `(33)`) oder eine offene Klammer. Sie werden auch bei einer als Ganzes gültigen Nummer
bereinigt, da hitobito sie sonst stillschweigend verwerfen oder eine Durchwahl an die Nummer
anhängen würde (`+49 89 1234-612/611` → `+49 89 1234612` statt `+49 89 1234612611`).

Gefunden wird die erste gültige Nummer; sie wird im internationalen Format übernommen, der
Originalwert als Notiz «Original Telefonnummer Geschäft/Privat: <Wert>» bzw. «Original
Natelnummer: <Wert>» abgelegt und der Report erhält einen Hinweis. Zusatzangaben und weitere
Nummern der Zelle (z.B. Fax, Sekretariat) bleiben nur in dieser Notiz. Findet die Bereinigung
keine Nummer, wird als letzte Möglichkeit der ganze Wert geprüft, ausser die Nummer steht nur in
einem Kommentar (`(079 123 45 67 nicht mehr benützen)` gilt als ungültig). Gültige Nummern ohne
Zusatzangaben werden unverändert übernommen, auch in anderer Schreibweise wie `044/6681801`,
`(0)44 668 18 01` oder `+41 (0)44 668 18 01`.

- Mehrere Nummern werden getrennt bei Zeilenumbruch, mehreren Leerzeichen, ` / `, `/` vor einer
  neuen Nummer (`+` oder `0`), «oder» und «fax»
  (`034 123 45 67 / Fax 034 123 45 68` → `+41 34 123 45 67`).
- Kommentare in Klammern mit Text sowie Text vor und nach der Nummer werden entfernt
  (`041 123 45 67 (Pfarramt)`, `Ge: 062 123 45 67`, `041 123 45 67 Direktwahl`).
- Eine Durchwahl `/<1–3 Ziffern>` oder `(<1–3 Ziffern>)` am Ende wird entfernt
  (`026 123 45 67/28`, `026 123 45 67 (33)`).
- Eine Ländervorwahl mit 0 statt + als eigene Gruppe (der Schweiz oder des Landes der Person)
  wird zuerst international gelesen (`041 44 123 45 67` → `+41 44 123 45 67`,
  `041 (0)26 123 45 67` → `+41 26 123 45 67`, `049 30 12345678` bei Land DE → `+49 30 12345678`).
- `(0)` am Anfang wird zu `0`.
- Die Zürcher Vorwahl `01` (2002 durch `044` ersetzt) wird bei Schweizer Nummern zu `044`
  (`01 123 45 67` → `+41 44 123 45 67`).
- Nummern ohne Ländervorwahl werden mit dem Land der Person geprüft, ohne Land als Schweizer
  Nummer (`(030) 1234567-8` bei Land DE → `+49 30 12345678`).

Nicht bereinigt werden können u.a. alte 6-stellige Nummern (`031 12 34 56`), abgeschnittene
Nummern und Nummern ohne Vorwahl; sie gelten als ungültig (siehe unten). Steht in einer
Telefonspalte eine gültige E-Mail, wird sie als zusätzliche E-Mail (Kategorie `other`, Label
«aus <Spalte>», z.B. «aus Telefon G») übernommen.

### Weitere Personenfelder

| Spalte | Ziel | Logik |
|---|---|---|
| `Sprache` | `language` | deutsch → `de`, franz → `fr`; ein anderer Wert lehnt die Zeile ab |
| `Konfession` | `confession` | Evang.-ref. → `reformiert`, Röm.-kath. → `katholisch`, Christkath. → `christkatholisch`, Evang.-meth. → `methodistisch`, Evang.-luth. → `lutheranisch`; alle anderen → `other` plus Notiz «Konfession: <Wert>» |

### Tags

Tag-Namen sind die Spaltennamen ohne Doppelpunkt, da der Doppelpunkt in hitobito die Ebenen
eines hierarchischen Tags trennt (z.B. `SchZ: Karte 2025` → Tag `SchZ Karte 2025`).

| Spalten | Tag | Notiz |
|---|---|---|
| `Mitgliederversand: 2025`, `Mitgliederversand: 2026`, `SchZ: 2026 Massenversand` | hierarchisch `<Spalte>:<Wert>`, z.B. `Mitgliederversand 2025:101` | keine |
| `NL`, `SchZ: Karte 2025`, `SchZ: Bestellung 2025`, `SchZ: Bestellung 2026`, `MV: 2026`, `Shop: Es werde grün`, `Shop: Leitfaden Energie sparen`, `Shop: Paroisses vertes`, `Doppelmitgliedschaft oeku/EcoEglise`, `UMS: KUB`, `oeku-NR` | einfach `<Spalte>` | «<Spalte>: <Wert>», ausser der Wert ist nur `x`/`X` |
| `Medienverteiler`, `oeku-NR: 2026` | einfach `Medienverteiler` bzw. `oeku-NR 2026` | immer «<Spalte>: <Wert>» |

**Achtung, `oeku-NR: 2026` ist im Export beschädigt.** Die Werte wurden offensichtlich beim
Bearbeiten in Excel als Zahlen interpretiert und sind dadurch unbrauchbar: Datumswerte haben ihre
Punkte verloren (`14.06201221`, vermutlich aus «14.06.2012» und weiterem Text), andere wurden zu
Dezimalzahlen (`150.4314041`, `-125.22021`), Excel-Datumszahlen (`42605.11412`) oder
wissenschaftlicher Notation (`2.0102E+019`). Im Export vom November 2026 ist die Spalte bei 1520
Datensätzen befüllt, davon 335-mal mit `0`. Was die Werte ursprünglich bedeuteten, lässt sich nicht
rekonstruieren; ob `0` «bezieht keine oeku-NR» heisst, ist nicht geklärt. Die Werte werden deshalb
unverändert als Notiz übernommen, und jede Person mit einem Wert erhält den Tag `oeku-NR 2026`,
auch bei `0`. Eine Auswertung über diesen Tag ist daher nur mit Vorsicht möglich.

### Notizen

Jede Notiz wird einzeln mit dem Root-User als Autor erfasst:

- «Anrede: <Wert>»
- «Konfession: <Wert>» bei Konfessionen, die auf `other` gemappt werden
- die Notizen der Tag-Spalten (siehe oben)
- `Notizen`: unverändert als eine Notiz, inklusive Zeilenumbrüchen
- «Original Telefonnummer …: <Wert>» bei bereinigten Telefonnummern (siehe oben)
- ungültige Werte, die nicht übernommen wurden (siehe unten)

## Ungültige Werte

Ungültige Werte führen nicht zur Ablehnung der Zeile. Sie werden nicht ins Attribut übernommen,
sondern als Notiz abgelegt, die Person erhält einen Tag und der Report einen Hinweis:

| Prüfung | Notiz | Tag |
|---|---|---|
| Telefonnummer (Validierung von `PhoneNumber`), wenn auch die Bereinigung keine gültige Nummer und keine E-Mail findet | «Ungültige Telefonnummer Geschäft/Privat: <Wert>», «Ungültige Natelnummer: <Wert>» | `Datenmigration:Telefonnummer ungültig` |
| E-Mail (Truemail-Regex, Haupt-E-Mail zusätzlich Devise-Regex) | «Ungültige E-Mail: <Wert>», «Ungültige E-Mail zweite: <Wert>» usw. | `Datenmigration:E-Mail ungültig` |
| PLZ (Validierung von `Person` mit dem Land, ohne Land als Schweizer PLZ) | «Ungültige PLZ: <Wert>» | `Datenmigration:PLZ ungültig` |
| Land (siehe oben) | «Ungültiges Land: <Wert>» | `Datenmigration:Land ungültig` |
| Kanton: unbekanntes Kürzel oder Adresse ausserhalb der Schweiz | «Kanton: <KÜRZEL>» | – |

## Log und Report

**Log** (`LOG_FILE`): Modus (Import/Probelauf), Zeitpunkt, CSV- und Report-Pfad, ob die Gruppe
«Import Datenmigration» angelegt wurde, die ID des eingeplanten E-Mail-Validierungsjobs, die
Zusammenfassung (Total, importiert, davon ersetzt und mit Hinweis, abgelehnt, übersprungen) oder
der Grund eines Abbruchs.

**Report** (`LOG_FILE` mit Endung `.csv`): eine Zeile pro Datensatz mit Meldungen, Spalten
`Mitgliedernr.`, `Status`, `Vorname`, `Nachname`, `Organisation`, danach eine Zelle pro Meldung.
Fehlerfrei importierte Datensätze ohne Hinweis erscheinen nicht.

| Status | Bedeutung | Meldungen |
|---|---|---|
| `HINWEIS` | importiert, aber mit Anpassungen | ungültige Werte («… ist ungültig und wurde nicht übernommen»), bereinigte Telefonnummer («… wurde als +41 … übernommen»), E-Mail in einer Telefonspalte als zusätzliche E-Mail übernommen, unbekanntes Land, Widerspruch zwischen Land und PLZ-Präfix, Kanton nicht übernommen, Haupt-E-Mail als «Duplikat» übernommen, bestehende Person ersetzt (nur `force`) |
| `ÜBERSPRUNGEN` | nicht importiert | Mitgliedernummer ist ein Ausreisser; Person mit dieser ID existiert bereits (ohne `force`) |
| `ABGELEHNT` | nicht importiert | Mitgliedernummer fehlt, ist keine Zahl oder kommt mehrfach in der Datei vor; Sprache unbekannt; Validierungsfehler der Person (z.B. weder Name noch Organisation); unerwartete Fehler (Klasse und Meldung) |
