# Aufgaben und Checklisten – Snake

Stand: **2026-10-23**. Langfristige Bereiche und offene Beschlüsse stehen in [ROADMAP.md](ROADMAP.md); diese Datei verwaltet konkrete Arbeiten und erhält historische Nachweise. Ein TODO-Eintrag ist keine automatische Beauftragung von Codex.

## Regeln und Status

- `Geplant`: konkreter organisatorischer/technischer Auftrag erfasst, noch nicht zur Durchführung vorbereitet oder bestätigt.
- `Bereit`: Kriterien und Voraussetzungen sind klar; Durchführung steht aus. Das ersetzt keinen ausdrücklichen Nutzerauftrag.
- `In Bearbeitung`: aktuell beauftragte Arbeit läuft.
- `Implementiert, aber ungetestet`: Umsetzung vorhanden, passende Prüfung fehlt; nicht abgeschlossen.
- `Abgeschlossen`: nachgewiesene Kriterien und passende Prüfungen für den genannten Umfang erfüllt.
- `Blockiert`: ein ausdrücklich benanntes Hindernis verhindert den Abschluss; fehlende Information und nächster Schritt sind angegeben.

Checkbox nur bei `Abgeschlossen` setzen. Prioritäten sind nicht überliefert und werden als `Nicht festgelegt` geführt, bis das Team sie bestimmt. Zuständige Person ohne belegte Vereinbarung: `Nicht zugeordnet`. KI-Ausführung und frühere Zuordnungen werden separat erhalten. Für alle Einträge ist derzeit kein GitHub Issue verknüpft; die lesende GitHub-Suche am 23.10.2026 lieferte keine Issue-Treffer.

Die Migration erhält alle bisherigen IDs, Titel, Leistungen, Zuordnungen und ursprünglichen Abschlusskriterien. Frühere Status `Erledigt` werden zu `Abgeschlossen`; `Offen` wird nach dem tatsächlichen Teilstand eingeordnet. Historische Basisaufgaben gelten nicht als aktuelle Endabnahme. Unentschiedene Funktionsbereiche am Ende sind ausdrücklich kein aktiver Umsetzungsauftrag.

## 0. Aktueller Auftrag: Migration nach Godot

### MIG-01 – Bestand analysieren und Migration absichern

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Bestehende Regeln, Oberfläche, Speicherung und Tests als Vorlage erfassen; getrennten Migrationsbranch und Ordner anlegen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** `migration/godot` aktiv, Funktionsvergleich dokumentiert, Pygame-Dateien und Quelldatenbank unverändert, Git-Historie erhalten.
- **Nachweis:** KI-Ausführung durch Codex; Vergleich in godot/MIGRATION.md, SHA-256-Abgleich der bisherigen Projektdateien. Keine Git-Veröffentlichung.
- **GitHub Issue:** Keiner verknüpft.

### MIG-02 – Bestehendes Spiel nach Godot 4/GDScript übertragen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Klassische Regeln, sechs Ansichten, Eingaben, drei Geschwindigkeiten und bisherigen visuellen Stil modular übertragen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Unabhängiger Godot-Start ohne Python; Regeln, Navigation, Pause, Neustart, Namenseingabe und Effekte mit geeigneten automatisierten Prüfungen getestet. Menschliche Abnahme separat.
- **Nachweis:** KI-Ausführung durch Codex; 18 Regel- und 20 Integrationsfälle erfolgreich. Editorimport, Hauptszenenstart und native Bildschirmbilder geprüft. Siehe godot/TESTING.md; keine zusätzlichen Spielmechaniken.
- **GitHub Issue:** Keiner verknüpft.

### MIG-03 – SQLite und vorhandene Highscores erhalten

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Native SQLite-Anbindung mit sicherer einmaliger Übernahme in eine separate Godot-Datei.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Echte Datenbank; Persistenz, Top 10, Gleichstände, Validierung, Fehler/Retry und unveränderte Importquelle getestet; Herkunft/Lizenz dokumentiert; kein Speichertechnologiewechsel.
- **Nachweis:** KI-Ausführung durch Codex; 19 SQLite-Fälle erfolgreich, ergänzende Integrationsfälle für Speicherung/Neustart/Fehler. Native godot-sqlite v4.8, MIT-Hinweise erhalten. Originaldatei bleibt unverändert.
- **GitHub Issue:** Keiner verknüpft.

### MIG-04 – Migrationsdokumentation und Abschlussprüfung

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Start, Komponenten, Tests, Grenzen und technische Entscheidung nachvollziehbar dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** README, ROADMAP, TODO, JOURNAL, Godot-Test-/Abhängigkeitshinweise konsistent; Links und Git-Diff geprüft; Pygame-Regressionstest erfolgreich; keine Änderungen an der bisherigen Spiellogik.
- **Nachweis:** KI-Ausführung durch Codex; acht Dokumente und 33 lokale Links geprüft, 31 eindeutige TODO-IDs und aktive Pflichtfelder/Status konsistent. 83 Pygame-Tests erfolgreich; 21 bisherige Dateien unverändert, Originaljournal erhalten. Alle Godot-Skripte werden von Git erfasst; Cache/Laufzeiten/Spielstände ausgeschlossen. 14 Addon-Dateien stimmen bytegenau mit dem offiziellen Release überein. Unabhängige KI-Prüfung ohne offene Beanstandung; git diff --check erfolgreich. Menschliche Abnahme bleibt MIG-05.
- **GitHub Issue:** Keiner verknüpft.

### MIG-05 – Godot-Version gemeinsam prüfen und freigeben

Der separate Folgeauftrag vom 23.10.2026 erlaubt Commit und Push der Migration auf `migration/godot`. Die technische Umsetzung bleibt abgeschlossen; die nachfolgende menschliche Abnahme und ein Merge sind damit nicht freigegeben.

- [ ] **Status:** Bereit
- **Beschreibung:** Menschliche Bedienung und sichtbares Spielgefühl anhand godot/TESTING.md prüfen; Ablösung der Referenz ausdrücklich entscheiden.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Robin und Silvan gemeinsam (bestehende Vereinbarung zur menschlichen Spielprüfung).
- **Abschlusskriterien:** Godot-Import/F5, echte Tastatur/Maus, Pause/Fokuswechsel, Spielrunden, Schwierigkeit, Speichern über vollständigen Prozessneustart und Darstellung/Performance auf Teamgeräten mit tatsächlichen Ergebnissen dokumentiert; Freigabe oder konkrete Fehler festgehalten.
- **Nachweis / nächster Schritt:** Noch keine menschliche Godot-Abnahme dokumentiert. Pygame bleibt vollständig erhalten; kein Löschen, Merge oder Push aus dieser Aufgabe ableiten.
- **GitHub Issue:** Keiner verknüpft.

## 1. Vorbereitung und Rahmenbedingungen

### V-01 – Vorbereitung: Projektorganisation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Die erstmalige Projektorganisation als historischen Nachweis erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Vier Dokumente enthalten Regeln, Aufgaben, Journal und GitHub-Vorschlag; Vollständigkeit geprüft; keine Spielfunktionen geändert.
- **Nachweis / Teilstand / Hindernis:** Abgeschlossen am 21.10.2026 für den damaligen Umfang von vier Dokumenten; ROADMAP entsteht erst mit ORG-01.
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen; Ausführung: KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

### V-05 – Vorbereitung: Zweierteam und KI-Neuentwicklung dokumentieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Die bestätigte Zweiergruppe und KI-Neuentwicklung als historischen Stand erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Robin und Silvan als Team dokumentiert; Neuentwicklung und vollständige Programmierung durch KI vorgesehen; aktive Planung angepasst und Journal ergänzt; Dokumentation geprüft.
- **Nachweis / Teilstand / Hindernis:** Bestätigtes Team: Robin und Silvan. Frühere Open-Source-Spielvorlage wurde verworfen; KI-Beiträge bleiben getrennt kenntlich.
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen; Ausführung: KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

### V-02 – Vorbereitung: Team und Rahmen klären

- [ ] **Status:** Blockiert
- **Beschreibung:** Bekannte Teamangaben von fehlenden schulischen Rahmenbedingungen und Rollen trennen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Team Robin und Silvan bestätigt; Zuständigkeiten, Termin, Pflichtumfang und schulische Regeln zur vollständigen KI-Programmierung dokumentiert.
- **Nachweis / Teilstand / Hindernis:** Teilweise erledigt: Team und gemeinsame menschliche Prüfung bekannt. Blockiert durch fehlenden genauen Schulauftrag, Bewertungsraster, Termine, weitere Zuständigkeiten und schulische KI-Vorgaben. Nächster Schritt: Team liefert die fehlenden Angaben.
- **Bisherige Zuordnung (historisch):** Weitere Rollen nicht zugewiesen; Basisprüfung: Robin und Silvan gemeinsam
- **GitHub Issue:** Keiner verknüpft.

### V-03 – Vorbereitung: Technik und Lizenzen der Neuentwicklung klären

- [ ] **Status:** Blockiert
- **Beschreibung:** Die bereits festgelegte Technik von der noch fehlenden Projektlizenz trennen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Sprache, Architektur und Datenbanksystem festgelegt; Lizenz für neuen Code geklärt; bei externen Bibliotheken und Assets Herkunft, Lizenzen und erforderliche Hinweise dokumentiert.
- **Nachweis / Teilstand / Hindernis:** Teilweise erledigt: ursprüngliche Python/Pygame-Struktur erhalten; am 23.10.2026 Godot-4/GDScript-Migration ausdrücklich beauftragt, SQLite bleibt erhalten. Externe Komponenten in THIRD_PARTY.md und godot/DEPENDENCIES.md dokumentiert. Weiterhin blockiert durch ausstehende Lizenzentscheidung für eigenen Code.
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **GitHub Issue:** Keiner verknüpft.

### V-04 – Vorbereitung: Umgebung und GitHub einrichten

- [ ] **Status:** Geplant
- **Beschreibung:** Die lokale Einrichtung und den vorgeschlagenen GitHub-Ablauf auf den Teamgeräten nachvollziehen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Installation und Start auf zweitem Teamgerät nachvollzogen; GitHub-Ablauf vereinbart und Issues angelegt.
- **Nachweis / Teilstand / Hindernis:** Teilweise erledigt: lokale portable Laufzeit und gültige VS-Code-Konfiguration vorhanden. Echte F5-/Zweitgeräteprüfung und Teamvereinbarung zum GitHub-Ablauf nicht belegt. Die Issue-Suche am 23.10.2026 lieferte keine Treffer; es wurde kein Issue angelegt.
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **GitHub Issue:** Keiner verknüpft.

### V-06 – Vorbereitung: Lokale Spielumgebung zum Spielen prüfen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Die lokale Start- und Bibliotheksprüfung als historischen Nachweis erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Projektstruktur und Einstiegspunkt geprüft; Python 3.13.9 und Pygame 2.6.1 unter `.tools/python` importierbar; Windows-Fenster unsichtbar initialisiert und Menü gezeichnet; konkreter Terminalbefehl mitgeteilt. Kein Test auf zweitem Gerät und keine menschliche Spielrunde behauptet.
- **Nachweis / Teilstand / Hindernis:** Historischer Nachweis vom 21.10.2026; keine menschliche Spielrunde oder F5-Ausführung belegt.
- **Bisherige Zuordnung (historisch):** Prüfung: KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

### V-07 – Vorbereitung: Fehlende Git-Metadaten wiederherstellen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Die dokumentierte Wiederherstellung der Git-Metadaten nachvollziehbar erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Vorhandene Dateien HEAD 2/config 2 geprüft; fehlende HEAD/config daraus ergänzt; Snake-2.0-Branch, Commit e270836, sauberes Arbeitsverzeichnis und bekanntes GitHub-Remote verifiziert.
- **Nachweis / Teilstand / Hindernis:** Historischer Nachweis vom 22.10.2026; damalige HEAD-/config-Reparatur und anschliessender Push sind dokumentiert. Dieser Eintrag erteilt keinen neuen Git-Auftrag.
- **Bisherige Zuordnung (historisch):** KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

## 2. Grundspiel, Grafik und Menüs

### G-01 – Grundspiel: Durch KI neu implementieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Das durch KI erstellte klassische Grundspiel und seine technischen Nachweise erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Neu erstelltes Spiel startet; Bewegung, Steuerung, Futter, Wachstum, Punkte und Spielende implementiert und geprüft; Fehler und KI-Einsatz dokumentiert. Nachweise und Grenzen in TESTING.md.
- **Nachweis / Teilstand / Hindernis:** Code und Tests vorhanden; heutiger Gesamtlauf: 83 Tests erfolgreich. Menschliche Abnahme bleibt T-03.
- **Bisherige Zuordnung (historisch):** Programmierung und automatisierte Prüfung: KI (Codex); menschliche Prüfung: Robin und Silvan gemeinsam
- **GitHub Issue:** Keiner verknüpft.

### G-02 – Grundspiel: Regeln und stabile Runde

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Regeln, Spiellauf, Pause und Neustart im bestehenden Grundspiel nachvollziehen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Regeln aus Nutzerauftrag in README dokumentiert; Start, Bewegung, Fressen, Spielende, Pause und Neustart automatisiert geprüft. Menschliche Abnahme separat in T-03 offen.
- **Nachweis / Teilstand / Hindernis:** Automatisierte Prüfung vorhanden; eine menschlich gespielte vollständige Runde ist weiterhin nicht dokumentiert.
- **Bisherige Zuordnung (historisch):** Umsetzung und automatisierte Prüfung: KI (Codex); menschliche Prüfung: Robin und Silvan gemeinsam
- **GitHub Issue:** Keiner verknüpft.

### R-00 – Grafik: Schlichte Basisoberfläche

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Die ursprüngliche Basisoberfläche als historischen Entwicklungsschritt erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Dunkles Raster, grüne Schlange, roter Apfel, Punkte, Play-, Pause- und Restart-Oberfläche umgesetzt und als Bilder geprüft; vollständige grafische Überarbeitung bleibt R-01/R-02.
- **Nachweis / Teilstand / Hindernis:** Historischer Stand vom 21.10.2026. Der damalige Hinweis auf eine spätere Grafiküberarbeitung ist inzwischen durch R-01/R-02 vom 22.10. erfüllt; die Originalkriterien bleiben unten als Zeitzeugnis erhalten.
- **Bisherige Zuordnung (historisch):** Umsetzung und Bildprüfung: KI (Codex); menschliche Prüfung: Robin und Silvan gemeinsam
- **GitHub Issue:** Keiner verknüpft.

### R-01 – Grafik: Gestaltung planen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Den nach Nutzerauftrag umgesetzten Snake-2.0-Stil und seine Herkunft nachweisen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Arcade-Entwurf gemäss Snake-2.0-Auftrag mit Navy/Mint/Cyan/Coral, klarer Typografie und vollständig gezeichneten Assets umgesetzt; Bildprüfung dokumentiert. Menschliche Beurteilung bleibt T-03.
- **Nachweis / Teilstand / Hindernis:** Stil bereits für Snake 2.0 beauftragt und umgesetzt, kein neu beschlossener Grafikstil. Menschliche Beurteilung bleibt T-03.
- **Bisherige Zuordnung (historisch):** Ausführung: KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

### R-02 – Grafik: Gestaltung umsetzen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Die umgesetzte Darstellung, Animation und begrenzten Effekte mit ihren Prüfgrenzen nachweisen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Neon-Oberfläche mit Interpolation und begrenzten Apfelpartikeln umgesetzt; sechs Ansichten und Fehlerzustand als Bilder geprüft; Rendering-Performance gemessen. Nachweise und Grenzen in TESTING.md.
- **Nachweis / Teilstand / Hindernis:** Render-/Effekttests heute erfolgreich. Bild- und Performance-Nachweise stammen vom 22.10.2026 und wurden heute nicht wiederholt.
- **Bisherige Zuordnung (historisch):** Ausführung und technische Prüfung: KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

### M-01 – Menüs: Snake-2.0-Navigation und Schwierigkeit

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Die vorhandenen Menüs und Geschwindigkeiten mit ihren Eingaben prüfen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Hauptmenü, Pause, Game Over, Highscores und Einstellungen per simulierten Tastatur-/Mausereignissen geprüft; drei Geschwindigkeiten, Neustart und Hauptmenü funktionieren. Keine echte Bedienung behauptet.
- **Nachweis / Teilstand / Hindernis:** Sechs Ansichten vorhanden. Menünavigation und drei Bewegungsschwellen automatisiert geprüft; zusätzliche Spielmodi sind damit nicht implementiert.
- **Bisherige Zuordnung (historisch):** Ausführung und automatisierte Prüfung: KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

## 3. Highscores und Datenbank

### D-01 – Datenbank: Speicherung entwerfen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Das bestehende lokale Datenmodell, Validierung und Umgang mit Spielständen dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** SQLite-Schema für Namen, Punkte und UTC-Datum mit stabiler Sortierung und Validierung dokumentiert; lokale Speicherung freiwilliger Spielernamen erläutert; Spieldaten werden von Git ignoriert.
- **Nachweis / Teilstand / Hindernis:** SQLite speichert freiwilligen Namen, Punkte und UTC-Zeitstempel lokal. Datenordner ist von Git ausgeschlossen. Keine Zugangsdaten nötig.
- **Bisherige Zuordnung (historisch):** Ausführung: KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

### D-02 – Datenbank: Highscores integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Die tatsächliche SQLite-Speicherung, Rangfolge und Fehlerbehandlung nachweisen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Speichern nach Game Over, Top 10, Rekordanzeige, Persistenz nach neuer App-Instanz, ungültige Eingaben und Datenbankfehler an echten temporären SQLite-Dateien geprüft; menschliche Abnahme T-03 offen.
- **Nachweis / Teilstand / Hindernis:** Echte temporäre SQLite-Dateien prüfen Persistenz, Top 10, Gleichstände, Validierung und Fehler/Retry. Menschliche Speicherung nach eigener Spielrunde bleibt T-03.
- **Bisherige Zuordnung (historisch):** Ausführung und automatisierte Prüfung: KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

## 4. Tests und Abnahme

### T-00 – Tests: Automatisierte Basisprüfungen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Den früheren Basis-Testlauf als historischen Nachweis erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** 37 Regel- und Integrationstests erfolgreich; Start mit Windows-Grafiktreiber geprüft; Ergebnisse, behobener Timingfehler und Grenzen dokumentiert.
- **Nachweis / Teilstand / Hindernis:** Historischer Basislauf vom 21.10.2026: 37 Tests. Diese Zahl wird nicht nachträglich durch die neueren 83 ersetzt.
- **Bisherige Zuordnung (historisch):** KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

### T-04 – Tests: Snake-2.0-Regression, Datenbank und Darstellung

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Die vorhandenen Snake-2.0-Prüfungen mit klaren Grenzen erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Alle 83 Tests erfolgreich; SQLite-Persistenz und Fehlerpfade, Menüs, Namenseingabe, Schwierigkeiten, Rendering und Partikel geprüft; nativer unsichtbarer Start, Bildprüfung und synthetische Performance-Messung dokumentiert.
- **Nachweis / Teilstand / Hindernis:** Am 23.10.2026 erneut 83 Tests erfolgreich: 18 Modell, 40 App/Eingabe, 18 SQLite, 7 Darstellung/Effekte. F5, echtes Spielen und zweite Umgebung dadurch nicht nachgewiesen.
- **Bisherige Zuordnung (historisch):** KI (Codex)
- **GitHub Issue:** Keiner verknüpft.

### T-01 – Tests: Testplan und Fehlerverwaltung

- [ ] **Status:** Geplant
- **Beschreibung:** Den bereits vorhandenen Testplan und Fehlerprozess für den beschlossenen Umfang im Team bestätigen; keine unbeschlossenen Erweiterungen als Testauftrag festlegen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Prüfumfang für bereits beschlossene Funktionen, erwartete Ergebnisse und Fehlerprozess im Team bestätigt und dokumentiert; keine unentschiedenen Funktionen vorausgesetzt.
- **Nachweis / Teilstand / Hindernis:** Teilweise erledigt: TESTING.md, 83 Tests mit Assertions und ein Fehlerberichtsformat existieren. Die frühere pauschale Einbeziehung noch unentschiedener Funktionen wird zurückgestellt; die Teamfreigabe des aktuellen Prüfprozesses ist nicht nachgewiesen.
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **GitHub Issue:** Keiner verknüpft.
- **Historischer Kriterienstand (keine Freigabe zusätzlicher Funktionen):** Testfälle für Grundspiel, Modi, Gegner, Power-ups und Datenbank mit erwarteten Ergebnissen erfasst; Fehlerprozess vereinbart.

### T-02 – Tests: Integration und Regression

- [ ] **Status:** Geplant
- **Beschreibung:** Die abschliessende Regression der zur Abnahme bestimmten Version mit dem tatsächlich freigegebenen Testumfang dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Freigegebener Prüfplan auf dokumentierter Abnahmeversion ausgeführt; technische und menschliche Ergebnisse sowie ungetestete Bereiche festgehalten; bekannte Fehler behoben und erneut geprüft oder ausdrücklich offen.
- **Nachweis / Teilstand / Hindernis:** Teilweise erledigt: technische Regression heute erfolgreich, frühere Bild-/Start-/Performance-Nachweise vorhanden. Eine vollständige menschliche Abnahme und abschliessende Freigabeversion fehlen noch; siehe T-03 und TESTING.md.
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **GitHub Issue:** Keiner verknüpft.
- **Historischer Kriterienstand (keine Freigabe zusätzlicher Funktionen):** Testplan auf dokumentierter Version ausgeführt; Ergebnisse und ungetestete Bereiche erfasst; kritische Fehler behoben und erneut geprüft oder offen ausgewiesen.

### T-03 – Tests: Menschliche Abnahme von Snake 2.0

- [ ] **Status:** Bereit
- **Beschreibung:** Die bestehende manuelle Checkliste gemeinsam am echten Spiel ausführen und Ergebnisse nachtragen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Robin und Silvan gemeinsam (bestehende Vereinbarung)
- **Abschlusskriterien:** Aktuellen manuellen Plan in TESTING.md auf regulärer Umgebung durchspielen; Gerät, Datum und Ergebnisse dokumentieren; gefundene Fehler beheben und erneut prüfen.
- **Nachweis / Teilstand / Hindernis:** Bereit für die gemeinsame menschliche Durchführung; bisher keine Ergebnisse von Robin oder Silvan dokumentiert. Tests dürfen nicht allein aus der KI-Prüfung als menschlich bestanden gelten.
- **Bisherige Zuordnung (historisch):** Robin und Silvan gemeinsam
- **GitHub Issue:** Keiner verknüpft.

## 5. Dokumentation und Projektabschluss

### A-01 – Präsentation: Dokumentation und Beiträge

- [ ] **Status:** Geplant
- **Beschreibung:** Die vorhandene Dokumentation und Beitragsnachweise für die später festgelegte Abgabe prüfen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Installation, Start und Regeln aktuell; Quellen, Lizenzen, Teambeiträge und KI-Einsatz nachvollziehbar dokumentiert.
- **Nachweis / Teilstand / Hindernis:** Teilweise erledigt: README, Journal, Quellen-/Lizenzhinweise und Testnachweise vorhanden. Projektlizenz, menschliche Abnahme und genaue Abgabevorgaben noch offen.
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **GitHub Issue:** Keiner verknüpft.

### A-02 – Präsentation: Demo und Vortrag

- [ ] **Status:** Geplant
- **Beschreibung:** Demo und Vortrag anhand der noch mitzuteilenden schulischen Vorgaben vorbereiten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Ablauf und Redeanteile vereinbart; Demo mit vereinbarten Funktionen geprobt; Grenzen und offene Fehler benannt.
- **Nachweis / Teilstand / Hindernis:** Noch keine Demo-/Vortragsprobe oder Redeanteile belegt; keine Termine oder Sprecherzuordnung erfinden.
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **GitHub Issue:** Keiner verknüpft.

### ORG-01 – Langfristige Projektorganisation einrichten

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Bestand analysieren, ROADMAP mit offenen Bereichen erstellen, AGENTS/TODO/JOURNAL/README konsistent überarbeiten und alle bisherigen Einträge erhalten.
- **Priorität:** Nicht festgelegt; aktuell ausdrücklich beauftragt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch KI (Codex).
- **Abschlusskriterien:** Zwölf Roadmap-Bereiche und zehn vorläufige Phasen ohne konkrete neue Featureentscheidungen; verpflichtende automatische TODO-/Journalpflege; alle aktiven Aufgaben mit Pflichtfeldern und gültigen Status; bestehende Journal-/Aufgabeneinträge erhalten; Dokumentation geprüft; Spielcode unverändert; kein Commit oder Push.
- **Nachweis / Teilstand / Hindernis:** Am 23.10.2026 abgeschlossen: 83 bestehende Tests erfolgreich; alle 25 alten Aufgaben und sechs alten Journaleinträge erhalten; 23 aktive Aufgabenkarten mit Pflichtfeldern und gültigen Status; zwölf Roadmap-Bereiche und zehn Phasen geprüft. Hashvergleich von 21 übrigen Projektdateien unverändert; Links und Pflegepflichten geprüft. Kein Commit oder Push.
- **Nachträglicher Git-Auftrag:** Die zunächst unveröffentlichten Dokumentationsänderungen dürfen gemäss separatem Nutzerauftrag vom 23.10.2026 jetzt committet und auf den bestehenden Feature-Branch gepusht werden; dies ändert den ursprünglichen Organisationsauftrag nicht.
- **GitHub Issue:** Keiner verknüpft.

## 6. Historisch zurückgestellte Planung – keine Umsetzungsfreigabe

Die folgenden früheren Einträge bleiben zur Nachvollziehbarkeit erhalten. Ein konkretes Konzept ist nicht beschlossen. Sie sind keine ausführbaren Aufgaben des aktiven Backlogs. Erst nach einer Teamentscheidung die ROADMAP ergänzen und eine passende konkrete Aufgabe anlegen beziehungsweise diese ID begründet reaktivieren.

### G-03 – Grundspiel: Spielmodi

- **Heutige Einordnung:** Noch nicht entschieden; historisch zurückgestellt.
- **Früherer Status:** Offen (damaliger Planungsstand).
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **Ursprüngliche Abschlusskriterien, ausschliesslich als historischer Text:** Modi und Unterschiede definiert; jeder vereinbarte Modus auswählbar und nach seinen Regeln geprüft.
- **Begründung:** Kein konkreter Teamentscheid zum Funktionsumfang dokumentiert. Der allgemeine Bereich wird offen in ROADMAP.md geführt.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **GitHub Issue:** Keiner verknüpft.

### E-01 – Gegner: Verhalten und Umsetzung

- **Heutige Einordnung:** Noch nicht entschieden; historisch zurückgestellt.
- **Früherer Status:** Offen (damaliger Planungsstand).
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **Ursprüngliche Abschlusskriterien, ausschliesslich als historischer Text:** Arten, Bewegung, Auftreten und Kollisionen definiert; jedes Verhalten und Interaktion mit Schlange reproduzierbar geprüft.
- **Begründung:** Kein konkreter Teamentscheid zum Funktionsumfang dokumentiert. Der allgemeine Bereich wird offen in ROADMAP.md geführt.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **GitHub Issue:** Keiner verknüpft.

### P-01 – Power-ups: Effekte und Umsetzung

- **Heutige Einordnung:** Noch nicht entschieden; historisch zurückgestellt.
- **Früherer Status:** Offen (damaliger Planungsstand).
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **Ursprüngliche Abschlusskriterien, ausschliesslich als historischer Text:** Effekte, Dauer, Häufigkeit und Kombinationen definiert; Aufnahme, Ablauf und Rücksetzung bei Neustart für jeden Effekt geprüft.
- **Begründung:** Kein konkreter Teamentscheid zum Funktionsumfang dokumentiert. Der allgemeine Bereich wird offen in ROADMAP.md geführt.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **GitHub Issue:** Keiner verknüpft.

## Offene Informationen und bekannte Grenzen

- Genauer Schulauftrag, Bewertungsraster, Termine, Präsentations-/Fachgesprächsvorgaben und schulische KI-Regeln fehlen.
- Gemeinsame menschliche Prüfung ist Robin und Silvan zugeordnet; weitere Aufgabenverteilung und Prioritäten fehlen.
- Projektlizenz ist offen. Python/Pygame und SQLite sind bereits festgelegt; kein Technologieentscheid wird neu aufgemacht.
- Echte Spielabnahme, F5, zweites Gerät, andere Skalierung/Betriebssysteme sind nicht nachgewiesen; siehe T-03 und TESTING.md.
- In den am 23.10.2026 ausgeführten 83 Tests wurden keine Fehler festgestellt; das schliesst ungetestete Probleme nicht aus.
- Künftige Gegner, Power-ups, Modi, Maps, Sound und weitere Funktionen werden erst vom Team konkretisiert. Keine Typen, Effekte oder Regeln sind vorausgewählt.
