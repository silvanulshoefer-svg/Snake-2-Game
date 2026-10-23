# Godot: Prüfungen und gemeinsame Abnahme

Tatsächlich ausgeführt am **23.10.2026** durch KI (Codex), einschliesslich paralleler KI-Prüfung. Keine menschlichen Spieltests behauptet. Umgebung: Windows x64, Godot **4.7.2.stable.official.ed1daf0bf**, GL Compatibility; SQLite über godot-sqlite v4.8. Die Pygame-Referenz ist unverändert.

## Ausgeführte automatische Prüfungen

Alle Befehle im Repository-Ordner, PowerShell. `.tools` ist eine lokale, nicht versionierte Laufzeit; auf anderen Geräten den Godot-Pfad ersetzen.

```powershell
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --editor --quit
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/run_tests.gd
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/test_quit.gd
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --quit-after 5
```

| Prüfung | Ergebnis / Umfang |
|---|---|
| Engine-Version, Editorimport, Szenen/Skripte/GDExtension | Godot vorhanden; Import Exit 0 ohne Skriptfehler |
| `test_rules.gd` | 18 Fälle erfolgreich: Start/reset, Richtung/Umkehr/mehrere Tasten, Nahrung, Wachstum/Punkte, Wände/Körper/Schwanz, Pause, volles Brett; mehrere Zufalls-Seeds |
| `test_scores.gd` | 19 Fälle erfolgreich: reale SQLite-Dateien, Wiederöffnen, Top 10, Gleichstände, Datum/ID, Namen/Unicode/Limit, negative Werte, beschädigte/gesperrte/ungeeignete Pfade, Retry, Legacy-Übernahme und Quellschutz |
| `test_app.gd` | 20 Fälle erfolgreich: sechs Ansichten/Bounds/Fokus, Viewport-Tasten/Maus, alle acht Bewegungstasten, drei tatsächliche Zeitschwellen, Pause/Fokus/Resume/Neustart, Kollision, Textfeld, einmaliges Speichern/Überspringen, neue Szene mit gespeicherten Werten, DB-Fehler, Interpolation/Partikel |
| Gesamtlauf | `GODOT TESTS: 57 passed, 0 failed`, Exit 0 |
| `test_quit.gd` | Eigener Prozess: Shift+Tab fokussiert Beenden, Enter aktiviert nativen Button; tatsächlicher Szenenaustritt, `QUIT_PASS`, Exit 0 |
| Unveränderte Hauptszene | Headless gestartet und nach fünf Frames beendet, Exit 0 ohne Laufzeitfehler; nutzt den echten separaten Godot-Benutzerpfad |
| Pygame-Regression | `.\.tools\python\python.exe -B -m unittest discover -q`: 83 Tests, OK (18 Regeln, 40 App/Eingabe, 18 SQLite, 7 Darstellung/Effekte) |

Die Datenbank-Negativfälle erzeugen absichtlich native `ERROR`-Zeilen mit `file is not a database`, `database is locked` oder `unable to open database file`. Diese Meldungen gehören zu getesteter Fehlerbehandlung; sie sind kein stillschweigend ignorierter Spielfehler. Unerwartete Skriptfehler oder `FAILED` sind zu untersuchen. Erfolgsmarker und Exit-Code prüfen.

Beim tatsächlichen Standardstart wurde die bisherige Datenbank in Godots Benutzerdatei übernommen. Beide enthalten derzeit null Einträge, `PRAGMA quick_check` ist jeweils `ok`, Tabelleninhalte stimmen überein. Die Übernahme gefüllter Ranglisten wurde deshalb an eigenen SQLite-Fixtures geprüft. SHA-256-Abgleich bestätigt: alle 21 geschützten bisherigen Projektdateien einschliesslich Originaldatenbank sind unverändert.

Regel-/Datenbanktests laufen ohne Oberfläche. Integrationstests laden die echte Hauptszene und senden synthetische Ereignisse durch Godots Viewport an native Controls. Unicode-Namen werden im Integrationsfall am Textfeld gesetzt und per Enter gespeichert; echte Text-Keyevents prüfen P/WASD/Leerzeichen und das 16-Zeichen-Limit. Die Datenbank- und App-Tests benutzen ausschliesslich eindeutige `user://tests/…`-Dateien und räumen ihre Fixtures auf. Persistenz wurde über geschlossene/neue Datenbank- und Szeneninstanzen geprüft; ein von Menschen durchgeführter vollständiger Spielneustart ist noch offen.

## Ausgeführte grafische Prüfung

Die Hauptszene wurde in einem `SubViewport` mit 736 × 720 Pixeln unter einem versteckten nativen Windows-Fenster gerendert: OpenGL 3.3 Compatibility auf NVIDIA RTX 3060, Dummy-Audio, kein sichtbares Spiel. Neun PNGs unter dem ignorierten `.artifacts/` wurden durch KI betrachtet: Hauptmenü, Spiel, Pause, Game Over, Top 10 mit langen Namen, Einstellungen, Speicherfehler, Spiel mit DB-Warnung und erfolgreich gespeicherter Zustand. Die Bilder sind lokale Prüfartefakte und keine mitgelieferten Spielassets.

Gefunden und behoben: umgebrochene Hinweise erhielten zuerst die einzeilige Text-Minimalbreite und liefen aus Game-Over-Karte/HUD; Breite und Zeilenabstand werden jetzt vorgegeben. Ein Separator erbte Innenränder und wurde zu einer breiten Leiste; jetzt 1 Pixel. Anschliessend alle neun Bilder erneut gerendert und geprüft. Native Controls/Hitboxen, Wachstumsinterpolation und maximal 80 kurzlebige Partikel wurden zusätzlich automatisiert geprüft. Dies ist keine gemessene FPS-/Langzeitprüfung und keine menschliche Bewertung des Spielgefühls.

## Fehlversuche und Grenzen

Der erste Editorlauf unter dem restriktiven Agenten-Sandboxprofil konnte Godots normale Benutzer-/Editorverzeichnisse nicht schreiben und den Root-Zertifikatsspeicher nicht lesen. Während der schrittweisen Dateierstellung fehlten zudem zeitweise referenzierte Skripte. Nach vollständiger Integration und Ausführung mit normalen Benutzerrechten bestand der Editorimport. Beim nativen Bildexport blieben Sandbox-Hinweise zum nicht schreibbaren Shadercache und nicht lesbaren Zertifikatsspeicher; alle Bilder wurden trotzdem ohne Skriptfehler erzeugt. Bei einer absichtlichen NUL-Testfixture erschien eine Engine-Unicode-Diagnose; die ungültige Eingabe wurde durch U+0001 ersetzt, spätere Läufe enthalten diese Diagnose nicht. Fehlgeschlagene Zwischenstände werden nicht als erfolgreiche Prüfungen gewertet.

Keine Tests auf Linux/macOS, Mobile/Web, anderen CPUs, exportierten Spielpaketen, anderem DPI/Skalierungsfaktor oder Teamgerät. Keine echte OS-Tastatur-/Mausbedienung, menschliche Runde, Editor-F5-Prüfung, FPS-Messung oder längere Performance-/Stabilitätsprüfung durchgeführt. Physische Hardlink-/Symlink-Fixtures wurden nicht angelegt; der Quellschutz verwendet zusätzlich Godots Dateiidentitätsprüfung. Aktuelle Spielfläche ist fest 24 × 20; andere Brettgrössen erfordern Layoutarbeit.

## Manuelle Checkliste – Robin und Silvan gemeinsam

Für jeden Punkt erst nach eigener Durchführung abhaken und Datum, Gerät, ausführende Personen sowie tatsächliches Ergebnis im JOURNAL ergänzen. Fehler mit Schritten, erwartetem/tatsächlichem Verhalten und Meldung erfassen. Vor Beginn die Pygame-App schliessen.

- [ ] `godot/project.godot` importieren; keine roten Skript-/GDExtension-Fehler. F5 startet, Fenster-Schliessen und Beenden beenden sauber.
- [ ] Hauptmenü, Highscores, Einstellungen, Spiel, Pause und Game Over mit echter Maus sowie Tab/Shift+Tab/↑/↓/Enter/Leertaste erreichen; Hover/Fokus sichtbar.
- [ ] Mit Pfeilen und WASD spielen; schnelle Tastenfolgen dürfen keine direkte Umkehr erlauben. Apfelaufnahme wächst um ein Segment, zählt einen Punkt und platziert Nahrung frei.
- [ ] Wand- und Selbstkollision prüfen; danach Neustart mit drei Segmenten/null Punkten. Pause-Neustart und Rückkehr ins Hauptmenü prüfen.
- [ ] ESC/P pausieren und fortsetzen; Fensterfokus wechseln. Keine Bewegung während Pause, kein sichtbarer Rücksprung beim Fortsetzen.
- [ ] Einfach, Normal und Schwer in jeweils neuer Runde vergleichen; nach Schliessen/Öffnen wieder Normal.
- [ ] Game Over: gültigen Namen (auch Umlaute) speichern, leeren/ungültigen Namen ablehnen; nur ein Eintrag pro Runde. Neustart ohne Speichern darf keinen Eintrag erzeugen.
- [ ] Spiel vollständig beenden und neu öffnen: eigene gespeicherte Einträge/Rekord bleiben. Top 10 und ältere Einträge bei gleichem Punktestand prüfen.
- [ ] Bei vorhandenen alten Highscores vor dem ersten Godot-Start deren Sicherung behalten: übernommene Einträge vergleichen, Originaldatei bleibt erhalten. Eine vorhandene Godot-Datei wird nicht erneut importiert.
- [ ] Auf euren Geräten längere Runde spielen: flüssige Bewegung, Raster/Apfel/Partikel, Textumbrüche, keine abgeschnittenen Menüs bei Windows-Skalierung prüfen. Auffällige Ruckler dokumentieren; bisher keine gemessene FPS-Zusage.
- [ ] Testergebnisse und Freigabe oder konkrete Restfehler dokumentieren. Pygame-Version bis zur ausdrücklichen Freigabe behalten.

Der Benutzerordner lässt sich über Godot **Projekt → Benutzerdatenordner öffnen** erreichen. Standard hier: `%APPDATA%\SnakeSilvanRobinGodot\highscores.sqlite3`; dies ist eine andere Datei als `data/highscores.sqlite3` der Referenz. Startanleitung: [../README.md](../README.md). Architektur: [MIGRATION.md](MIGRATION.md).
