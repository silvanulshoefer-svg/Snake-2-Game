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

Historische Einträge geben den damaligen Stand wieder. Die Anpassung zum Zweierteam und zur KI-Neuentwicklung ist im folgenden Eintrag dokumentiert.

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
