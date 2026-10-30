# Testnachweise und manueller Testplan

## Aktuelles Godot-Spiel

Das Spiel und die automatisierte Regression verwenden **Godot 4 mit GDScript**. Die aktuellen Befehle, Ergebnisse, bekannten Diagnosen und manuellen Prüfpunkte stehen in [godot/TESTING.md](godot/TESTING.md); Installation und Start in [README.md](README.md#godot-öffnen-und-starten).

Die weiterhin benötigten Spieltests liegen unter `godot/tests/` und laufen mit der Godot-Engine. Die früheren Python-Tests unter `tests/` prüften ausschliesslich den inzwischen abgelösten Pygame-Prototyp; sie sind keine Godot-Testskripte und wurden mit diesem entfernt. Der alte Quell- und Teststand bleibt in der Git-Historie vor der Bereinigung erhalten, beispielsweise im Commit `2f30f00`.

## Historischer Nachweis: Python/Pygame – 2026-10-22

Die nachfolgenden Ergebnisse und die damalige manuelle Checkliste dokumentieren ausschliesslich den **früheren Python/Pygame-Stand**. Sie sind keine aktuellen Godot-Ergebnisse oder heutigen Installationsanweisungen. Alte Dateinamen und Befehle beziehen sich auf diesen historischen Git-Stand.

Ausführung durch KI (Codex), Windows, Python 3.13.9 (64 Bit), Pygame 2.6.1, SQLite 3.50.4. Damals wurde die ignorierte portable Laufzeit unter `.tools/python` verwendet. Die Tests verwendeten unittest und temporäre SQLite-Dateien; es wurden keine erfundenen Ranglisten-Einträge in der tatsächlichen Spieldatenbank angelegt.

| Prüfung | Ausgeführter Befehl / Methode | Ergebnis |
|---|---|---|
| Bestehende Mechanik vor Umbau | `.\.tools\python\python.exe -m unittest discover -q` | Alle bisherigen 37 Tests erfolgreich. |
| Regeln nach Umbau | `python -m unittest tests.test_model -q` | 18 Tests erfolgreich, unter anderem Bewegung, Umkehrsperre, Wachstum, freie Äpfel, Wand-/Körperkollision, Schwanzzelle und volles Brett. `model.py` ist gegenüber dem Basis-Commit unverändert. |
| SQLite | `python -m unittest tests.test_scores -v` | 18 Tests erfolgreich: echte Dateien, Persistenz über neue Store-Instanz, Top 10, Punkte-/Datums-/ID-Sortierung, Validierung, kaputte DB bleibt unverändert, Ordnerfehler, Lese-/Schreibsperre und Erholung nach Entsperrung. |
| App und Eingabe | `python -m unittest tests.test_app -v` | 40 Tests erfolgreich: sämtliche Menüwege, simulierte Maus/Tastatur, drei tatsächliche Bewegungsschwellen, Pause/Fokus/Neustart, Unicode-Namen, Backspace/Zeichenlimit, Speichern/Überspringen, echte Speicherung und Rekord nach neuer App-Instanz, DB-Fehler und erneutes Speichern ohne Duplikat, Zeitregressionen. |
| Darstellung und Effekte | `python -m unittest tests.test_view -v` | 7 Tests erfolgreich: Partikelgrenze und Ablauf, Bewegung/Rücksetzung der Effekte, Hitboxen passen und überlappen nicht, Zeichnen verändert weder Regeln noch UI-Daten, Wachstumsinterpolation und eingefrorene Partikel in Pause. |
| Gemeinsamer Abschlusslauf | `.\.tools\python\python.exe -m unittest discover -q` | Alle **83 Tests** erfolgreich. |
| Nativer Start | `main.py` über `runpy.run_path(..., run_name='__main__')` mit unsichtbarem Pygame-Fenster und synthetischem QUIT | Echter SDL-Treiber `windows`; Start und Beenden erfolgreich. Standarddatei `data/highscores.sqlite3` existiert und Schema ist lesbar. Keine sichtbare Spielrunde oder echte Tastaturbedienung. |
| Bildprüfung | Alle sechs Screens sowie Namens-/DB-Fehlerzustand in 736 × 720 Pixel gerendert und als Bilder durch KI geprüft | Keine überlappenden Elemente in den geprüften Ansichten festgestellt; lange Namen, zehn Ranglistenzeilen, Fehlermeldungen und unbekannter Rekord dargestellt. Bilder unter `.artifacts`, nicht versioniert. |
| Projektdateien | VS-Code-JSON geparst, lokale Dokumentationslinks, TODO-Spalten/Status/eindeutige IDs und unveränderte requirements.txt geprüft; `git diff --check` | Erfolgreich. Spieldaten, Laufzeit und QA-Bilder werden von Git ignoriert. |

Die verkürzten `python`-Befehle wurden damals mit `.\.tools\python\python.exe` ausgeführt. Eine Wiederholung erfordert den damaligen Quell-/Teststand aus der Git-Historie und dessen Python/Pygame-Umgebung.

### Gemessene Zeichenzeiten

Lokales, synthetisches Rendering mit SDL-Dummy-Anzeige, 736 × 720 Pixel, je 30 Aufwärmbildern und 120 Messbildern ohne FPS-Limit. Gemessen wurde der `draw`-Aufruf, kein sichtbarer Monitor-/Eingabetest. Das p95 bezeichnet die Zeit, unter der 95 Prozent der Messbilder lagen.

| Zustand | Mittelwert | p95 |
|---|---|---|
| Hauptmenü | 2,049 ms | 2,873 ms |
| Spiel, kurze Schlange | 1,125 ms | 1,526 ms |
| Rangliste, zehn Einträge | 3,050 ms | 4,196 ms |
| Synthetische Schlange mit 300 Segmenten | 8,923 ms | 12,812 ms |
| Synthetischer Extremfall: 480 Segmente + 80 Partikel | 10,656 ms | 13,160 ms |

Das Ziel von 60 Bildern pro Sekunde entspricht rund 16,7 ms pro Bild. Die Messung ist ein lokaler Anhaltspunkt und keine Garantie für andere Geräte. Raster, Hintergrund, Schriften und Glows werden wiederverwendet; maximal 80 Partikel laufen kürzer als 0,7 Sekunden. Pro Bild werden keine DB-Abfragen ausgeführt.

### Behobener Fehler

Beim Review fiel ein visueller Rücksprung nach Pause auf: alte Interpolationspositionen wurden nach dem Fortsetzen erneut abgespielt. Die Anzeigehistorie wird beim Fortsetzen jetzt zurückgesetzt. Ein App-Regressionstest erzeugt einen echten Wachstumsschritt und prüft identische sichtbare Positionen vor und nach Fortsetzen sowie unveränderte Spielsegmente und Punkte.

### Historisch offene manuelle Prüfung des Pygame-Prototyps

Diese damaligen Prüfungen sind **nicht** als durchgeführt markiert und werden durch die Ablösung nicht nachträglich als bestanden ausgegeben. Der aktuelle Godot-Prüfumfang steht in [godot/TESTING.md](godot/TESTING.md).

- [ ] Installation nach README auf euren regulären Entwicklungsumgebungen und einem zweiten Teamgerät; Startbutton und F5 in VS Code ausprobieren.
- [ ] Alle Hauptmenü- und Untermenüaktionen mit Maus sowie ↑/↓, Tab, Umschalt+Tab, Enter und ESC bedienen; Hover und Fokus prüfen.
- [ ] Mit Pfeiltasten und WASD mehrere Runden spielen; schnelle Wendungen, Äpfel, Wachstum, Punkte sowie Wand-/Körperkollision prüfen.
- [ ] Einfach, Normal und Schwer wählen und das Spielgefühl bei den unterschiedlichen Geschwindigkeiten vergleichen.
- [ ] ESC/P, Fortsetzen, Pause-Neustart und Hauptmenü ausprobieren; zu einem anderen Fenster wechseln und automatische Pause prüfen.
- [ ] Namen einschliesslich Umlauten und Leerzeichen eingeben; leeren/zu langen Namen versuchen, speichern und dieselbe Runde nicht doppelt speichern können.
- [ ] Spiel vollständig schliessen, neu starten und eigenen Eintrag samt Punkten/Datum/Rekord in der Rangliste prüfen. Testdaten sind dann echte eigene Spielstände.
- [ ] Namenseingabe ohne Speichern per Neustart/Hauptmenü verlassen; Rücksetzen auf drei Segmente und null Punkte prüfen.
- [ ] Darstellung, Animationen, Partikel, lange Namen und Lesbarkeit bei eurer Auflösung und Windows-Skalierung beurteilen; längere Spielrunde auf spürbare Aussetzer prüfen.
- [ ] Fenster aus Spiel und Untermenüs schliessen; kein hängen bleibender Prozess.

Damals offen blieben menschliches Spielgefühl, echte Tastatur-/Mausbedienung, F5, Installation auf zweitem Gerät, andere Betriebssysteme und andere Python-Versionen. In den damaligen Tests waren keine offenen Fehler bekannt. Gegner und Power-ups waren in dieser Version noch nicht vorhanden und wurden nicht getestet.

## Historischer Nachweis: Basisversion am 2026-10-21

Damals waren 18 Modell- und 19 App-Tests erfolgreich (37 insgesamt). Zusätzlich wurden nativer unsichtbarer Start, vier gerenderte Ansichten, JSON-Konfiguration, Dokumentationslinks, TODO-Konsistenz und `git diff --check` geprüft. Die damalige Version hatte noch keine Highscore-Datenbank. Die zugehörige historische manuelle Checkliste steht oben.

## Fehler festhalten

Ein Fehlerbericht zum aktuellen Spiel enthält Version/Commit, Betriebssystem, Godot-Version, Reproduktionsschritte, erwartetes und tatsächliches Verhalten sowie gegebenenfalls Fehlermeldung oder Bildschirmfoto. Im Journal und bei Bedarf als GitHub Issue dokumentieren. Nach einer Korrektur den betroffenen Fall erneut prüfen.
