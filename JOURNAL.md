# Arbeitsjournal

Nur nachvollziehbare Angaben verwenden. Keine Beiträge, Entscheidungen, verantwortlichen Personen oder Tests erfinden. Unbekanntes als offen kennzeichnen; Teambeiträge und KI-Unterstützung getrennt nennen.

## Vorlage zum Kopieren

### JJJJ-MM-TT – Titel / TODO-ID / Issue oder PR

- **Verantwortliche Person:** Name oder offen
- **Mitwirkende und tatsächliche Beiträge:**
- **Erledigte Arbeiten:**
- **Entscheidungen und Begründung:** Tatsächliche Entscheidungen; Vorschläge als solche kennzeichnen.
- **Schwierigkeiten, Fehler und offene Probleme:** Beobachtung, Reproduktion, Auswirkungen und gegebenenfalls Issue-Link.
- **Prüfungen:** Gegenstand, Methode/Befehl, Ergebnis, relevante Version; nicht ausgeführte Tests und Grenzen ausdrücklich nennen.
- **KI-Einsatz:** Werkzeug/Modell soweit bekannt, Auftrag, übernommene Ergebnisse und menschliche Prüfung; gegebenenfalls kein Einsatz.
- **Nächste Schritte:**

## Einträge

Historische Einträge geben den damaligen Stand wieder. Neue Einträge stehen jeweils oben.

### 2026-10-22 – Git-Metadaten vor dem Push wiederherstellen / V-07

- **Verantwortliche Person:** Technische Ausführung durch KI (Codex) im Auftrag des Nutzers.
- **Erledigte Arbeiten:** Fehlende Git-Dateien HEAD und config aus den vorhandenen Dateien HEAD 2 und config 2 wiederhergestellt. Die Kopien zuvor auf den erwarteten Branch und das bekannte GitHub-Repository geprüft; vorhandene Dateien nicht überschrieben.
- **Schwierigkeiten:** Ohne HEAD wurde fälschlich das übergeordnete Unterrichts-Repository erkannt. Keine Änderungen an diesem übergeordneten Repository vorgenommen. Für folgende Git-Aktionen den Git-Pfad des Snake-Projekts ausdrücklich angegeben.
- **Prüfungen:** Wiederhergestellte Metadaten zeigen feature/snake-2-menus-highscores, Commit e270836 und origin https://github.com/silvanulshoefer-svg/Game_Silvan-Robin.git; Arbeitsverzeichnis vor diesem Journaleintrag sauber. Keine Spielfunktionen geändert oder erneut getestet.
- **Entscheidungen und KI-Einsatz:** Bestehende Git-Historie erhalten; Reparatur durch Codex dokumentiert. Keine menschlichen Beiträge behauptet.
- **Nächste Schritte:** Dokumentationsnachweis committen und den vom Nutzer beauftragten Feature-Branch pushen.

### 2026-10-22 – Snake 2.0: Arcade-Grafik, Menüs und SQLite / R-01, R-02, D-01, D-02, M-01, T-04

- **Verantwortliche Personen:** Implementierung und technische Prüfung durch KI (Codex). Die bisher vereinbarte menschliche Prüfung durch Robin und Silvan gemeinsam bleibt offen; keine weiteren Rollen zugewiesen.
- **Erledigte Arbeiten:** Bestehende Struktur und Regeln analysiert, Basis vor Umbau getestet. Hauptmenü mit Spielen/Highscores/Einstellungen/Beenden, vollständige Pause- und Game-Over-Menüs, Tastaturnavigation und Namenseingabe ergänzt. SQLite-Speicherung mit Top 10, Rekord, UTC-Datum und Validierung integriert. Drei Geschwindigkeiten sowie Arcade-Darstellung mit Interpolation und begrenzten Partikeln umgesetzt. README, TODO, AGENTS, TESTING und Abhängigkeitshinweise aktualisiert. Frühere uncommittete Startprüfungs-Einträge erhalten.
- **Entscheidungen und Begründung:** Python 3.13/Pygame 2.6.1 beibehalten, keine zusätzliche pip-Abhängigkeit. Rasterregeln in model.py unverändert. Separate Module für Menüzustand, SQLite und rein visuelle Effekte. SQLite öffnet kurze Verbindungen pro Operation, keine Abfragen pro Frame. Spielstände unter data/highscores.sqlite3, Ordner von Git ausgeschlossen. Freiwillige Namen mit 1–16 Zeichen; Speichern pro Runde einmal, alternativ Ergebnis überspringen. Schwierigkeiten gelten für die App-Sitzung und teilen sich eine Rangliste. Kein Sound vorhanden, deshalb kein Lautstärkeregler.
- **Schwierigkeiten und behobene Fehler:** Beim Review visuellen Rücksprung nach Fortsetzen entdeckt und reproduziert: alte Interpolationspositionen wurden erneut angezeigt. Anzeigehistorie beim Fortsetzen zurückgesetzt und Regressionstest ergänzt. Beschädigte/gesperrte Datenbanken führen zu sichtbaren Meldungen, ohne Daten zurückzusetzen oder das Spiel zu beenden.
- **Prüfungen:** Vor Umbau alle bisherigen 37 Tests erfolgreich. Nach DB-Schritt 18 Regel- und 18 SQLite-Tests erfolgreich. Nach Integration 75 Tests, nach zusätzlicher Effektprüfung und Resume-Regression abschliessend 83 Tests erfolgreich via `.\.tools\python\python.exe -m unittest discover -q`. Die 83 Tests bestehen aus 18 Regeln, 18 SQLite, 40 App/Eingabe und 7 Darstellung/Effekte. Echte temporäre SQLite-Dateien, Persistenz über neue Instanzen, Sortierung und Fehler/Retry geprüft. main.py zusätzlich mit echtem Windows-Grafiktreiber in unsichtbarem Fenster gestartet und sauber beendet; Standard-DB existiert und ist lesbar. Sechs Ansichten plus Fehlerzustand als Bilder durch KI geprüft. Lokale synthetische Zeichenzeit: kurze Schlange 1,125 ms im Mittel, Extremfall 480 Segmente/80 Partikel 10,656 ms (p95 13,160 ms). Vollständige Methoden und Grenzen in TESTING.md.
- **KI-Einsatz:** Codex erstellte Implementierung, Tests und Dokumentation. Parallele KI-Arbeit für Datenbank/Tests und Darstellung sowie unabhängiges Code-Review genutzt. Keine menschlichen Programmierbeiträge oder Spieltests behauptet.
- **Offene Probleme:** Keine offenen Fehler in ausgeführten Prüfungen bekannt. Echte Bedienung, sichtbares Spielgefühl, Windows-Skalierung, F5 und zweites Gerät noch nicht geprüft. Projektlizenz, schulische KI-Regeln, Termine und weitere Aufgabenverteilung offen. Gegner und Power-ups nicht implementiert.
- **Abschlussprüfung der Projektdateien:** JSON-Konfigurationen, lokale Dokumentationslinks, eindeutige TODO-IDs, Status/Checkbox-Konsistenz und unveränderte requirements.txt erfolgreich geprüft; `git diff --check` ohne Fehler. Datenbankdatei, Laufzeit und QA-Bilder werden von Git ignoriert.
- **Nächste Schritte:** Lokalen Feature-Commit erstellen, ausdrücklich ohne Push. Robin und Silvan führen die aktualisierte manuelle Checkliste durch und ergänzen echte Ergebnisse.

### 2026-10-21 – Lokale Start- und Bibliotheksprüfung / V-06

- **Verantwortliche Person:** Technische Prüfung durch KI (Codex); menschliche Spielprüfung weiterhin Robin und Silvan gemeinsam.
- **Erledigte Arbeiten:** Projektstruktur, main.py, requirements.txt und VS-Code-Konfiguration geprüft. Vorhandene lokale Python-Testlaufzeit und Pygame kontrolliert; Startbefehl für das VS-Code-Terminal ermittelt. Keine Installation erforderlich; Spiellogik unverändert.
- **Entscheidungen:** Zum sofortigen Spielen die vorhandene Laufzeit `.tools/python/python.exe` verwenden. Eine reguläre `.venv` existiert hier noch nicht; sie ist für diesen Startbefehl nicht erforderlich.
- **Prüfungen:** Python 3.13.9, Pygame 2.6.1 und Import der Spielmodule erfolgreich. SnakeApp mit unsichtbarem Fenster initialisiert, Menü gezeichnet und Pygame beendet; SDL-Treiber `windows`, Fenstergrösse 736 × 720. Kein sichtbares Spiel, kein F5 und keine echte Tastaturbedienung getestet. Die vorhandene Testsuite wurde für diese reine Umgebungsprüfung nicht erneut ausgeführt.
- **Schwierigkeiten und offene Probleme:** Keine fehlenden Laufzeitbibliotheken in der geprüften lokalen Umgebung festgestellt. `.tools` ist nicht versioniert und muss auf einem anderen Gerät nicht vorhanden sein; dort gilt die Installation aus der README.
- **KI-Einsatz:** Codex führte die technische Prüfung durch und ergänzte TODO und Journal. Keine menschliche Abnahme behauptet.
- **Nächste Schritte:** Nutzer startet main.py im VS-Code-Terminal und führt die manuelle Spielprüfung aus TESTING.md durch.

### 2026-10-21 – Klassisches Snake-Grundspiel / G-01, G-02, R-00, T-00

- **Verantwortliche Personen:** Robin und Silvan gemeinsam für die menschliche Prüfung, vom Nutzer in diesem Auftrag bestätigt. Programmierung und automatisierte Prüfung durch KI (Codex).
- **Erledigte Arbeiten:** Klassisches Snake mit Python/Pygame neu implementiert. Spiellogik, Eingabebefehle, Darstellung, Konfiguration und Hauptschleife getrennt. Menü, Punkte, Äpfel, Wachstum, Umkehrsperre, Wand-/Körperkollisionen, Pause und Neustart umgesetzt. requirements.txt, Tests, VS-Code-Startkonfiguration, Testplan und Abhängigkeitshinweise ergänzt. README, TODO und AGENTS aktualisiert. Keine Erweiterungen wie Gegner oder Datenbank implementiert.
- **Entscheidungen und Begründung:** Python/Pygame gemäss Nutzerauftrag. Für die reproduzierbare Windows-Testumgebung Python 3.13.9 und Pygame 2.6.1 genutzt; das vorhandene Python 3.14 bleibt unverändert. Rasterlogik ohne Pygame erlaubt isolierte Tests. Höchstens ein gültiger Richtungswechsel pro Schritt verhindert unmittelbare Umkehr durch schnelle Tasteneingaben. Vollständig belegtes Brett beendet die Runde erfolgreich, ohne eine endlose Apfelsuche. Die menschliche Prüfung übernehmen beide Teammitglieder gemeinsam; weitere Rollen nicht vergeben.
- **Schwierigkeiten und Fehler:** Python und Git waren im Sandbox-Suchpfad nicht direkt verfügbar. Python 3.14 war installiert; für Pygame 2.6.1 wurde eine portable Python-3.13-Testumgebung unter dem ignorierten Ordner `.tools` eingerichtet. Ein beim Review erkannter Timingfehler hätte Wartezeit im Menü oder in Pause als Bewegung nach Start/Fortsetzen übernommen. Die Hauptschleife verwirft diese Zeit jetzt; zwei Regressionstests prüfen den tatsächlichen Loop.
- **Prüfungen:** Gesamtlauf `.\.tools\python\python.exe -m unittest discover -v`: alle 37 Tests erfolgreich (18 Modelltests, 19 Eingabe-/Integrationstests; siehe TESTING.md). Simulierte Tastatur-/Mausereignisse und SDL-Dummy-Anzeige; keine echten Tastendrücke. `main.py` zusätzlich mit echtem Windows-SDL-Treiber in unsichtbarem Fenster gestartet und per synthetischem QUIT sauber beendet. Menü, laufendes Spiel, Pause und Game Over als Bilder gerendert und durch KI visuell geprüft. VS-Code-JSON, lokale Links, TODO-Status und `git diff --check` geprüft. Keine menschliche Spielrunde, keine F5-Prüfung in VS Code und kein zweites Teamgerät getestet.
- **KI-Einsatz:** Codex erstellte Code, Tests und Dokumentation; parallele KI-Teilaufgaben lieferten Darstellung, Tests und ein unabhängiges Code-Review. Keine menschliche Programmierleistung behauptet. Menschliche Abnahme durch Robin und Silvan noch offen.
- **Offene Probleme:** Keine offenen Fehler in den ausgeführten Basisprüfungen festgestellt. Manuelle Abnahme, weitere Rahmenbedingungen, Projektlizenz und spätere Erweiterungen bleiben offen. Der lokale Commit ist beauftragt; ein Push ist ausdrücklich nicht beauftragt.
- **Nächste Schritte:** Robin und Silvan führen die manuelle Checkliste in TESTING.md durch und tragen Ergebnisse ein. Danach nächste Erweiterung gemeinsam festlegen.

### 2026-10-21 – Zweierteam und KI-Neuentwicklung / V-05

- **Verantwortliche Person:** Offen; Ausführung durch KI (Codex) im Auftrag des Nutzers.
- **Erledigte Arbeiten:** README, AGENTS und TODO auf Robin und Silvan als Zweierteam angepasst. Übernahme eines Open-Source-Spiels aus der aktiven Planung entfernt; Neuentwicklung mit vollständiger Programmierung durch KI dokumentiert. Historischen Eintrag erhalten.
- **Entscheidungen:** Nutzer hat Zweierteam, Verzicht auf ein Open-Source-Spiel als Grundlage und vollständige KI-Programmierung vorgegeben. Menschliche Zuständigkeiten wurden nicht zugewiesen.
- **Schwierigkeiten und offene Probleme:** Technik, Termine, menschliche Zuständigkeiten, Projektlizenz und schulische KI-Vorgaben bleiben offen.
- **Prüfungen:** Inhalte auf die angeforderten Anpassungen geprüft. PowerShell-Prüfung erfolgreich: aktive Planung ohne frühere Dreiergruppen- oder Spielvorlagen-Annahmen, beide Namen und KI in README/AGENTS/TODO vorhanden, 18 TODO-Zeilen mit korrekten Spalten, lokale README-Linkziele vorhanden. Keine Spieltests ausgeführt, da in diesem Schritt keine Spielfunktionen erstellt wurden.
- **KI-Einsatz:** Codex hat ausschliesslich die Organisationsdokumente angepasst. Menschliche Prüfung noch offen.
- **Nächste Schritte:** Technik und Anforderungen für die Implementierung festlegen; offene Rahmenbedingungen ergänzen.

### 2026-10-21 – Projektorganisation / V-01

- **Verantwortliche Person:** Offen; Ausführung durch KI (Codex) im Auftrag des Nutzers.
- **Erledigte Arbeiten:** Vorhandene README gelesen und sichtbare Projektdateien durchsucht. AGENTS.md, TODO.md und JOURNAL.md erstellt; README erweitert und bisher genannte Namen erhalten. GitHub-Vorgehen vorgeschlagen. Keine Spielfunktionen programmiert.
- **Entscheidungen:** Gemäss Auftrag ausschliesslich Projektorganisation erstellt. Keine Aufgaben eigenständig Personen zugewiesen; unbekannte Angaben offen gelassen.
- **Schwierigkeiten und offene Probleme:** Dateisuche zeigte nur README.md; keine Spielvorlage oder Lizenzdatei gefunden. Vollständiges Team, Technik und Termine offen. GitHub-Einstellungen nicht verändert.
- **Prüfungen:** Inhalte gegen den Nutzerauftrag geprüft. PowerShell-Prüfung erfolgreich: alle vier Dateien vorhanden und nicht leer, 17 TODO-Aufgaben mit konsistenten Tabellenspalten und ohne zugewiesene Person, alle drei lokalen README-Linkziele vorhanden. Abschliessende Dateisuche zeigte ausschliesslich diese vier Markdown-Dateien ausserhalb von `.git`. Keine Spiel-, Laufzeit- oder Datenbanktests ausgeführt, da kein entsprechender Code vorhanden ist.
- **KI-Einsatz:** Codex untersuchte Dateien und erstellte die Dokumentation. Menschliche Prüfung noch offen; keine menschlichen Entwicklungsbeiträge behauptet.
- **Nächste Schritte:** Team klärt V-02 und wählt mit Lizenzprüfung die Grundlage (V-03); danach Umgebung planen.
