# Arbeitsjournal

Nur nachvollziehbare Angaben verwenden. Keine Beiträge, Entscheidungen, verantwortlichen Personen oder Tests erfinden. Unbekanntes als offen kennzeichnen; Teambeiträge und KI-Unterstützung getrennt nennen.

Nach jeder Entwicklungsaufgabe und jeder relevanten Projektänderung ergänzt Codex diesen Nachweis automatisch gemäss [AGENTS.md](AGENTS.md). Aufgaben stehen in [TODO.md](TODO.md), langfristige Beschlüsse in [ROADMAP.md](ROADMAP.md). Arbeiten ausserhalb von Codex können Robin und Silvan mit tatsächlichem Datum und klarer Urheberschaft nachtragen. Keine Arbeitszeiten erfinden.

Einträge werden chronologisch vom ältesten zum neuesten Datum geführt. Die bisherigen Einträge bleiben inhaltlich unverändert; sie wurden am 23.10.2026 nur zeitlich geordnet. Aussagen wie damalige nächste Schritte oder frühere offene Technikentscheidungen beschreiben ihren damaligen Stand. Fehlende Angaben alter Einträge werden nicht nachträglich erfunden.

## Einheitliche Vorlage für zukünftige Einträge

### JJJJ-MM-TT – Titel / TODO-ID

1. **Datum:** Tatsächliches Datum (Europe/Zurich).
2. **Verantwortliche Person:** Name nur bei bekannter Zuständigkeit, sonst Nicht zugeordnet.
3. **Ziel beziehungsweise Aufgabe:** Auftrag und betroffene TODO-ID.
4. **Durchgeführte Arbeiten und Mitwirkende:** Tatsächliche Tätigkeiten und zuordenbare Beiträge.
5. **Einsatz von KI:** Werkzeug, Auftrag, übernommene Ergebnisse und bekannte menschliche Prüfung; gegebenenfalls kein KI-Einsatz.
6. **Wichtige Entscheidungen:** Nur tatsächlich beschlossene Punkte mit bekannter Grundlage; Vorschläge ausdrücklich als solche kennzeichnen.
7. **Aufgetretene Probleme:** Beobachtung, Auswirkungen und Reproduktion soweit bekannt.
8. **Lösungen beziehungsweise Lösungsversuche:** Auch fehlgeschlagene Versuche, keine erfundenen Erfolge.
9. **Durchgeführte Tests und Ergebnisse:** Befehl/Methode, Prüfgegenstand, Ergebnis und Grenzen; nicht durchgeführte Tests ausdrücklich benennen.
10. **Offene Probleme und nächste Schritte:** Fehlende Angaben und noch ausstehende Prüfungen.
11. **Betroffene Dateien / GitHub:** Dateinamen und nur tatsächlich bekannte Issues oder Commits; sonst keine verknüpft.

## Einträge

### 2026-10-21 – Projektorganisation / V-01

- **Verantwortliche Person:** Offen; Ausführung durch KI (Codex) im Auftrag des Nutzers.
- **Erledigte Arbeiten:** Vorhandene README gelesen und sichtbare Projektdateien durchsucht. AGENTS.md, TODO.md und JOURNAL.md erstellt; README erweitert und bisher genannte Namen erhalten. GitHub-Vorgehen vorgeschlagen. Keine Spielfunktionen programmiert.
- **Entscheidungen:** Gemäss Auftrag ausschliesslich Projektorganisation erstellt. Keine Aufgaben eigenständig Personen zugewiesen; unbekannte Angaben offen gelassen.
- **Schwierigkeiten und offene Probleme:** Dateisuche zeigte nur README.md; keine Spielvorlage oder Lizenzdatei gefunden. Vollständiges Team, Technik und Termine offen. GitHub-Einstellungen nicht verändert.
- **Prüfungen:** Inhalte gegen den Nutzerauftrag geprüft. PowerShell-Prüfung erfolgreich: alle vier Dateien vorhanden und nicht leer, 17 TODO-Aufgaben mit konsistenten Tabellenspalten und ohne zugewiesene Person, alle drei lokalen README-Linkziele vorhanden. Abschliessende Dateisuche zeigte ausschliesslich diese vier Markdown-Dateien ausserhalb von `.git`. Keine Spiel-, Laufzeit- oder Datenbanktests ausgeführt, da kein entsprechender Code vorhanden ist.
- **KI-Einsatz:** Codex untersuchte Dateien und erstellte die Dokumentation. Menschliche Prüfung noch offen; keine menschlichen Entwicklungsbeiträge behauptet.
- **Nächste Schritte:** Team klärt V-02 und wählt mit Lizenzprüfung die Grundlage (V-03); danach Umgebung planen.

### 2026-10-21 – Zweierteam und KI-Neuentwicklung / V-05

- **Verantwortliche Person:** Offen; Ausführung durch KI (Codex) im Auftrag des Nutzers.
- **Erledigte Arbeiten:** README, AGENTS und TODO auf Robin und Silvan als Zweierteam angepasst. Übernahme eines Open-Source-Spiels aus der aktiven Planung entfernt; Neuentwicklung mit vollständiger Programmierung durch KI dokumentiert. Historischen Eintrag erhalten.
- **Entscheidungen:** Nutzer hat Zweierteam, Verzicht auf ein Open-Source-Spiel als Grundlage und vollständige KI-Programmierung vorgegeben. Menschliche Zuständigkeiten wurden nicht zugewiesen.
- **Schwierigkeiten und offene Probleme:** Technik, Termine, menschliche Zuständigkeiten, Projektlizenz und schulische KI-Vorgaben bleiben offen.
- **Prüfungen:** Inhalte auf die angeforderten Anpassungen geprüft. PowerShell-Prüfung erfolgreich: aktive Planung ohne frühere Dreiergruppen- oder Spielvorlagen-Annahmen, beide Namen und KI in README/AGENTS/TODO vorhanden, 18 TODO-Zeilen mit korrekten Spalten, lokale README-Linkziele vorhanden. Keine Spieltests ausgeführt, da in diesem Schritt keine Spielfunktionen erstellt wurden.
- **KI-Einsatz:** Codex hat ausschliesslich die Organisationsdokumente angepasst. Menschliche Prüfung noch offen.
- **Nächste Schritte:** Technik und Anforderungen für die Implementierung festlegen; offene Rahmenbedingungen ergänzen.

### 2026-10-21 – Klassisches Snake-Grundspiel / G-01, G-02, R-00, T-00

- **Verantwortliche Personen:** Robin und Silvan gemeinsam für die menschliche Prüfung, vom Nutzer in diesem Auftrag bestätigt. Programmierung und automatisierte Prüfung durch KI (Codex).
- **Erledigte Arbeiten:** Klassisches Snake mit Python/Pygame neu implementiert. Spiellogik, Eingabebefehle, Darstellung, Konfiguration und Hauptschleife getrennt. Menü, Punkte, Äpfel, Wachstum, Umkehrsperre, Wand-/Körperkollisionen, Pause und Neustart umgesetzt. requirements.txt, Tests, VS-Code-Startkonfiguration, Testplan und Abhängigkeitshinweise ergänzt. README, TODO und AGENTS aktualisiert. Keine Erweiterungen wie Gegner oder Datenbank implementiert.
- **Entscheidungen und Begründung:** Python/Pygame gemäss Nutzerauftrag. Für die reproduzierbare Windows-Testumgebung Python 3.13.9 und Pygame 2.6.1 genutzt; das vorhandene Python 3.14 bleibt unverändert. Rasterlogik ohne Pygame erlaubt isolierte Tests. Höchstens ein gültiger Richtungswechsel pro Schritt verhindert unmittelbare Umkehr durch schnelle Tasteneingaben. Vollständig belegtes Brett beendet die Runde erfolgreich, ohne eine endlose Apfelsuche. Die menschliche Prüfung übernehmen beide Teammitglieder gemeinsam; weitere Rollen nicht vergeben.
- **Schwierigkeiten und Fehler:** Python und Git waren im Sandbox-Suchpfad nicht direkt verfügbar. Python 3.14 war installiert; für Pygame 2.6.1 wurde eine portable Python-3.13-Testumgebung unter dem ignorierten Ordner `.tools` eingerichtet. Ein beim Review erkannter Timingfehler hätte Wartezeit im Menü oder in Pause als Bewegung nach Start/Fortsetzen übernommen. Die Hauptschleife verwirft diese Zeit jetzt; zwei Regressionstests prüfen den tatsächlichen Loop.
- **Prüfungen:** Gesamtlauf `.\.tools\python\python.exe -m unittest discover -v`: alle 37 Tests erfolgreich (18 Modelltests, 19 Eingabe-/Integrationstests; siehe TESTING.md). Simulierte Tastatur-/Mausereignisse und SDL-Dummy-Anzeige; keine echten Tastendrücke. `main.py` zusätzlich mit echtem Windows-SDL-Treiber in unsichtbarem Fenster gestartet und per synthetischem QUIT sauber beendet. Menü, laufendes Spiel, Pause und Game Over als Bilder gerendert und durch KI visuell geprüft. VS-Code-JSON, lokale Links, TODO-Status und `git diff --check` geprüft. Keine menschliche Spielrunde, keine F5-Prüfung in VS Code und kein zweites Teamgerät getestet.
- **KI-Einsatz:** Codex erstellte Code, Tests und Dokumentation; parallele KI-Teilaufgaben lieferten Darstellung, Tests und ein unabhängiges Code-Review. Keine menschliche Programmierleistung behauptet. Menschliche Abnahme durch Robin und Silvan noch offen.
- **Offene Probleme:** Keine offenen Fehler in den ausgeführten Basisprüfungen festgestellt. Manuelle Abnahme, weitere Rahmenbedingungen, Projektlizenz und spätere Erweiterungen bleiben offen. Der lokale Commit ist beauftragt; ein Push ist ausdrücklich nicht beauftragt.
- **Nächste Schritte:** Robin und Silvan führen die manuelle Checkliste in TESTING.md durch und tragen Ergebnisse ein. Danach nächste Erweiterung gemeinsam festlegen.

### 2026-10-21 – Lokale Start- und Bibliotheksprüfung / V-06

- **Verantwortliche Person:** Technische Prüfung durch KI (Codex); menschliche Spielprüfung weiterhin Robin und Silvan gemeinsam.
- **Erledigte Arbeiten:** Projektstruktur, main.py, requirements.txt und VS-Code-Konfiguration geprüft. Vorhandene lokale Python-Testlaufzeit und Pygame kontrolliert; Startbefehl für das VS-Code-Terminal ermittelt. Keine Installation erforderlich; Spiellogik unverändert.
- **Entscheidungen:** Zum sofortigen Spielen die vorhandene Laufzeit `.tools/python/python.exe` verwenden. Eine reguläre `.venv` existiert hier noch nicht; sie ist für diesen Startbefehl nicht erforderlich.
- **Prüfungen:** Python 3.13.9, Pygame 2.6.1 und Import der Spielmodule erfolgreich. SnakeApp mit unsichtbarem Fenster initialisiert, Menü gezeichnet und Pygame beendet; SDL-Treiber `windows`, Fenstergrösse 736 × 720. Kein sichtbares Spiel, kein F5 und keine echte Tastaturbedienung getestet. Die vorhandene Testsuite wurde für diese reine Umgebungsprüfung nicht erneut ausgeführt.
- **Schwierigkeiten und offene Probleme:** Keine fehlenden Laufzeitbibliotheken in der geprüften lokalen Umgebung festgestellt. `.tools` ist nicht versioniert und muss auf einem anderen Gerät nicht vorhanden sein; dort gilt die Installation aus der README.
- **KI-Einsatz:** Codex führte die technische Prüfung durch und ergänzte TODO und Journal. Keine menschliche Abnahme behauptet.
- **Nächste Schritte:** Nutzer startet main.py im VS-Code-Terminal und führt die manuelle Spielprüfung aus TESTING.md durch.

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

### 2026-10-22 – Git-Metadaten vor dem Push wiederherstellen / V-07

- **Verantwortliche Person:** Technische Ausführung durch KI (Codex) im Auftrag des Nutzers.
- **Erledigte Arbeiten:** Fehlende Git-Dateien HEAD und config aus den vorhandenen Dateien HEAD 2 und config 2 wiederhergestellt. Die Kopien zuvor auf den erwarteten Branch und das bekannte GitHub-Repository geprüft; vorhandene Dateien nicht überschrieben.
- **Schwierigkeiten:** Ohne HEAD wurde fälschlich das übergeordnete Unterrichts-Repository erkannt. Keine Änderungen an diesem übergeordneten Repository vorgenommen. Für folgende Git-Aktionen den Git-Pfad des Snake-Projekts ausdrücklich angegeben.
- **Prüfungen:** Wiederhergestellte Metadaten zeigen feature/snake-2-menus-highscores, Commit e270836 und origin https://github.com/silvanulshoefer-svg/Game_Silvan-Robin.git; Arbeitsverzeichnis vor diesem Journaleintrag sauber. Keine Spielfunktionen geändert oder erneut getestet.
- **Entscheidungen und KI-Einsatz:** Bestehende Git-Historie erhalten; Reparatur durch Codex dokumentiert. Keine menschlichen Beiträge behauptet.
- **Nächste Schritte:** Dokumentationsnachweis committen und den vom Nutzer beauftragten Feature-Branch pushen.

### 2026-10-23 – Langfristige Projektorganisation / ORG-01

1. **Datum:** 2026-10-23 (Europe/Zurich).
2. **Verantwortliche Person:** Nicht zugeordnet. Ausführung und technische Prüfung durch KI (Codex); keine neue menschliche Zuständigkeit vergeben.
3. **Ziel beziehungsweise Aufgabe:** Langfristig nutzbare Organisation auf tatsächlichem Repository-Stand einrichten; keine Spielfunktionen, keine Codeänderung, kein Commit oder Push.
4. **Durchgeführte Arbeiten und Mitwirkende:** Repository, Spielmodule, Tests, Konfiguration und vorhandene Dokumentation analysiert. ROADMAP mit zwölf offenen Bereichen, getrennten Planungs-/Entwicklungsstatus und zehn vorläufigen Phasen erstellt. AGENTS um dauerhafte Pflegepflichten ergänzt. Alle 25 bisherigen Aufgaben mit IDs und Angaben erhalten; aktive Aufgaben strukturiert, G-03/E-01/P-01 begründet historisch zurückgestellt. README um aktuellen Bestandsnachweis, Technologie und Ablauf ergänzt. Journalvorlage vereinheitlicht und alle bisherigen Einträge in aufsteigende Zeitfolge gebracht.
5. **Einsatz von KI:** Codex erstellte Organisationsdokumente; parallele KI-Prüfungen sichteten Code/Tests und die vorhandene Dokumentation. Keine menschlichen Programmier-, Test- oder Planungsbeiträge behauptet. Die bestehende Vereinbarung zur gemeinsamen menschlichen Prüfung durch Robin und Silvan bleibt als solche dokumentiert.
6. **Wichtige Entscheidungen:** Gemäss Nutzerauftrag keine neuen Features ausgewählt. Bisherige allgemeine Ideen sind keine konkrete Umsetzungsfreigabe. Fehlende Prioritäten und Zuständigkeiten nicht erfunden. Schulauftrag und Bewertungsraster mangels Repository-Datei als offen geführt. Git-Aktionen bleiben ausdrücklich untersagt für diesen Auftrag.
7. **Aufgetretene Probleme:** Alte Dokumente enthielten historische Zukunftsaussagen, einen überholten aktuellen Implementierungsauftrag und pauschale offene Aufgaben trotz bereits erfüllter Teilkriterien. Ausserdem fehlten Roadmap, neue Aufgabenfelder und einheitliche zukünftige Journalfelder. Der erste automatische Dokumentationsprüflauf scheiterte beim Unicode-Textvergleich im Prüfsystem nach Übertragung durch die PowerShell-Pipeline; kein Spielfehler.
8. **Lösungen beziehungsweise Lösungsversuche:** Aktuellen Stand von historischen Kriterien getrennt; frühere Kriterien und Zuordnungen erhalten. T-01/T-02 auf bereits beschlossenen Prüfumfang bezogen und frühere Kriterien als historischen Text behalten. Basis-Testzahl 37 bleibt historisch; aktuelle 83 getrennt nachgewiesen. Prüfskript mit ASCII-kodierten Unicode-Escapes erneut ausgeführt: erfolgreich; der erfolglose Versuch änderte keine Dokumente oder Spieldateien.
9. **Durchgeführte Tests und Ergebnisse:** Am 23.10.2026 `.\.tools\python\python.exe -B -m unittest discover -q` ausgeführt: 83 Tests erfolgreich (18 Modell, 40 App/Eingabe, 18 SQLite, 7 Darstellung/Effekte), Python 3.13.9/Pygame 2.6.1/SQLite 3.50.4. Beide VS-Code-JSON-Dateien erfolgreich geparst; F5 nicht ausgeführt. Lesende GitHub-Issue-Suche für das Projekt lieferte keine Treffer; keine externen Änderungen vorgenommen. Abschliessende Prüfung erfolgreich: 21 übrige Projektdateien per SHA-256 unverändert, keine unerwarteten Projektdateien; alle 25 bisherigen Aufgaben samt Originalangaben und sechs vollständige alte Journaleinträge erhalten, sieben Einträge chronologisch; 23 aktive Aufgabenkarten mit Pflichtfeldern/zulässigen Status; zwölf Roadmap-Bereiche, zehn Phasen, lokale Links und verbindliche Pflege-/Git-Regeln geprüft. Unabhängige KI-Dokumentenprüfung ohne sachliche Beanstandung. Keine neuen Bild-, nativen Start- oder Performance-Prüfungen und keine echten menschlichen Spieltests durchgeführt.
10. **Offene Probleme und nächste Schritte:** Menschliche Abnahme, F5 und zweites Gerät bleiben offen. Team liefert genauen Schulauftrag, Bewertungsraster, Termine, schulische KI-Regeln, weitere Zuständigkeiten/Prioritäten und Lizenzentscheidung. Neue Funktionen erst gemeinsam beschliessen, dann Roadmap und konkrete TODO ergänzen; keine Konzepte vorausgewählt.
11. **Betroffene Dateien / GitHub:** AGENTS.md, ROADMAP.md, TODO.md, JOURNAL.md und README.md. Keine Issues verknüpft, kein Commit, Push oder Merge erstellt. Vorhandene Dateien ausserhalb dieser fünf Dokumente werden nicht bearbeitet.

### 2026-10-23 – Git-Sicherung der Projektorganisation / ORG-01, separater Folgeauftrag

1. **Datum:** 2026-10-23 (Europe/Zurich).
2. **Verantwortliche Person:** Nicht zugeordnet; technische Ausführung durch KI (Codex).
3. **Ziel beziehungsweise Aufgabe:** Projektorganisation gemäss ausdrücklichem Folgeauftrag committen und auf den bestehenden Feature-Branch pushen.
4. **Durchgeführte Arbeiten und Mitwirkende:** Projektregeln und aktuellen Git-Stand geprüft; ausschliesslich die fünf Organisationsdokumente für die Git-Sicherung vorbereitet. Den separaten Git-Auftrag in TODO ergänzt.
5. **Einsatz von KI:** Codex führt die beauftragten Git-Schritte aus; keine menschlichen Beiträge behauptet.
6. **Wichtige Entscheidungen:** Bestehenden Branch feature/snake-2-menus-highscores und bekanntes origin-Repository verwenden. Keine Zusammenführung in main beauftragt. Die frühere Einschränkung galt dem vorherigen Organisationsauftrag; der neue Auftrag erlaubt jetzt ausdrücklich Commit und Push.
7. **Aufgetretene Probleme:** Keine neuen Probleme bei der Vorprüfung festgestellt.
8. **Lösungen beziehungsweise Lösungsversuche:** Keine Reparatur erforderlich; keine Code- oder Funktionsänderungen.
9. **Durchgeführte Tests und Ergebnisse:** Dateistatus, Änderungsübersicht und git diff --check geprüft; nur Organisationsdokumente verändert. Keine erneuten Spieltests durchgeführt, da der Spielcode unverändert ist; vorheriger 83-Test-Nachweis bleibt im Organisationseintrag erhalten.
10. **Offene Probleme und nächste Schritte:** Commit erstellen, Branch pushen und Synchronisation prüfen. Offene menschliche Abnahme und schulische Angaben bleiben unverändert.
11. **Betroffene Dateien / GitHub:** AGENTS.md, ROADMAP.md, TODO.md, JOURNAL.md und README.md. Kein Issue verknüpft; der Commit dieses Eintrags dokumentiert den separaten Git-Auftrag.
