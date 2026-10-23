# Godot: Prüfungen und gemeinsame Abnahme

## Aktuelle Designanpassung – 23.10.2026

**Menschlicher Prüfnachtrag:** Nutzer meldet am 23.10.2026 zur aktuellen Version: „ich habs getestet, ist alles gut.“ Dies ist ein berichteter erfolgreicher Spieltest. Ausführender Name, Gerät, Dauer, einzelne Methoden und vollständiger Prozessneustart wurden nicht gesondert angegeben; technische Einzelpunkte werden daraus nicht erfunden. Anschliessend Commit und Push ausdrücklich beauftragt. Die untenstehenden offenen Detailprüfungen bleiben eine Checkliste, keine Behauptung fehlgeschlagener Bedienung.

Ausführung der technischen Prüfungen durch KI (Codex), Windows x64, Godot 4.7.2/GL Compatibility. Runder Körper ohne Leuchten, verjüngter Schwanz, neue Fressreaktion, fünf Muster, sechs Hintergründe und freie Grundfarbe. Regelmodell, Input-Node, Highscore-Adapter, Pygame und tatsächliche Spielerdaten bleiben geschützt. Silvans früheres Ergebnis bleibt unten als historischer Nachweis erhalten.

| Tatsächlich ausgeführte Prüfung | Ergebnis |
|---|---|
| Regeln / `test_rules.gd` | 28 erfolgreiche Fälle, unveränderte Regeln und Queue |
| SQLite / `test_scores.gd` | 19 erfolgreiche Fälle, unveränderter Adapter |
| Einstellungen / `test_preferences.gd` | 20 erfolgreiche Fälle: alle 30 Designkombinationen, sechs Farbvorgaben und eigene Farbe, neue Instanz, alte Dateien ohne Farbwert, ungültige/nicht endliche Farben, Dateifehler und Retry |
| Hintergründe / `test_backgrounds.gd` | 12 erfolgreiche Fälle: sechs verschiedene Motive, Geometrie/abgerundete Grenzen, Raster, Cache und gemeinsame Vorschau |
| Anwendung / `test_app.gd` | 33 erfolgreiche Fälle: bestehende Abläufe, 21 Einstellungsbuttons plus nativer Farbwähler, Live-Vorschau ohne Neuaufbau, Popup schliessen/speichern, neue Szene, ungültige Aktionen und Verlassen der Einstellungen |
| Darstellung / `test_presentation.gd` | 29 erfolgreiche Fälle: bisherige Animationen plus runder zusammenhängender Körper, gleichmässige Grundfarbe, Schwanzverjüngung, Muster, begrenzte/pausierbare Verdauungswelle und wiederverwendete Motivgeometrie |
| Gesamtlauf | **141 bestanden, 0 fehlgeschlagen**, Exit 0 |
| Editor, Standardstart und Beenden | Editorimport Exit 0 ohne Skriptfehler; Hauptszene mit `--quit-after 5` Exit 0; separater Tastatur-Quit-Test `QUIT_PASS`, Exit 0 |
| Unveränderte Pygame-Referenz | Erneut **83 Tests erfolgreich**, Exit 0 |

Die Terminalbefehle im historischen Abschnitt bleiben gültig. Absichtlich beschädigte SQLite-/ConfigFile-Fixtures erzeugen erwartete Fehlerdiagnosen; diese werden nicht als unerwartete Spielfehler gewertet. Neue Tests verwenden isolierte Dateien. Native Prüfung öffnete den tatsächlichen Farbwähler, änderte die Farbe dreimal, schloss ihn und lud eine neue Hauptszene mit derselben temporären Einstellungsdatei: Farbe, Botanik und Papier korrekt wiederhergestellt (`NATIVE_COLOR_ROUNDTRIP_PASS`). Keine persönlichen Einstellungen überschrieben. Echte Mausbewegungen, Farbeingabe durch Menschen und vollständiger menschlicher App-Neustart bleiben offen.

### Aktuelle native Bilder und Renderbelastung

Ein verstecktes Windows-Fenster mit 736 × 720-SubViewport erzeugte **21 Bilder**: sechs Hintergründe, fünf Muster, Hauptmenü/Einstellungen/Farbwähler, weisse Schlange auf Papier, schwarze Schlange im dunklen Raster, Fressen, Verdauung, Pause, Sterben und Game Over. Alle durch KI betrachtet; keine relevanten Darstellungsfehler festgestellt. Keine sichtbare menschliche Spielprüfung. Die prozeduralen Motive sind neu erstellt; die Nutzerreferenz wird nicht als Bildasset eingebunden.

Die erste Ribbon-Darstellung erreichte bei 480 Zellen ca. 49,989 ms Mittel/58,052 ms p95. Nach adaptiver Pfadunterteilung und gebündelten wiederverwendeten Mustern lief die folgende Messung mit **480 Zellen und 80 eingefrorenen Partikeln**, je 90 Frames nach acht Aufwärmframes:

| Muster | Klassisch: Mittel / p95 | Papier: Mittel / p95 |
|---|---|---|
| Einfarbig | 18,883 / 30,445 ms | 20,224 / 27,807 ms |
| Bänder | 18,933 / 30,061 ms | 18,408 / 22,236 ms |
| Mosaik | 18,637 / 27,804 ms | 19,908 / 28,469 ms |
| Botanik | 18,785 / 24,171 ms | 18,489 / 24,682 ms |
| Schuppen | 17,973 / 28,995 ms | 18,756 / 29,585 ms |

Gemessen auf NVIDIA GeForce RTX 3060 Laptop GPU/OpenGL 3.3, von Darstellungsaktualisierung bis `RenderingServer.frame_post_draw`. Dies ist eine synthetische lokale Frame-/Treiber-Messung mit VSync-Einfluss, kein isolierter GPU-Benchmark, kein Langzeittest und keine Leistungszusage für andere Geräte. Die Messung erfolgte vor der abschliessenden kleinen Kurvenkorrektur auf kreisförmige Viertelbögen; danach Geometrie-/Regressionslauf und Bilder erneut geprüft. Vier andere Hintergründe wurden funktional und als Bilder, aber nicht in dieser langen Zehn-Kombinationen-Messung geprüft. Lokale ignorierte Helfer: `.artifacts/redesign_native_qa.gd`, `redesign_picker_roundtrip.gd`, `redesign_performance.gd` sowie deren Bilder/Logs.

### Gefundene Probleme und Korrekturen dieser Anpassung

- Ein Gesamtlauf stürzte beim Schliessen des nativen Farbwählers ab, weil dessen Callback das Menü synchron neu aufbaute. Aktualisierung jetzt zusammengefasst und verzögert nach dem Schliessvorgang, mit Prüfung von Szene und Bildschirm. Anschliessend Gesamtsuite und nativer Farbwähler-Roundtrip erfolgreich.
- Anfänglich lokal gehaltene Menü-/Vorschau-Meshes wurden zu früh freigegeben; die Nodes behalten jetzt ihre Mesh-Ressourcen. Beschriftung und Popup-Kontrast des Farbwählers wurden nativ geprüft und korrigiert.
- Der native Lauf meldete beim Wechsel von Muster zu Einfarbig `mesh_get_aabb: mesh is null`, obwohl die Tests bestanden. Ein gezielter Wechsel-Repro bestätigte den Ressourcenfehler. Das kleine letzte Motiv-Mesh bleibt jetzt gültig, bei null sichtbaren Instanzen. Derselbe Repro und der vollständige native 21-Bilder-Lauf sind danach ohne Fehlerdiagnosen erfolgreich; Lebenszyklusregression ergänzt.
- Die anfänglich zu dichte Ribbon-Geometrie wurde wie oben gemessen vereinfacht; Motive teilen kleine Meshes. Kurven verwenden echte runde Viertelbögen statt eingeschnittener Ecken. Überlagerte Verdauungswellen sind gemeinsam auf 20 Prozent Verbreiterung begrenzt.
- Ein erster isolierter Preferences-Helfer verwendete einen falschen relativen Skriptpfad; mit absolutem Helferpfad 20 Fälle erfolgreich. Fehlgeschlagene Zwischenläufe werden nicht als bestandene Tests gewertet.

### Noch manuell prüfen

VIS-05 bleibt **Bereit, Nicht zugeordnet**. [FEATURES.md](FEATURES.md#prüfung-in-godot) enthält die aktualisierte Schrittfolge: echte Maus-/Tastaturbedienung einschliesslich Farbwähler, schnelle Turns, Kurven/Schwanz/fehlendes Leuchten, Fressen und Pause mitten im Effekt, Tod/Neustart, Kombinationen/Lesbarkeit und Speicherung nach vollständigem Beenden/Öffnen. Längere Runden, andere Geräte, Bildschirm-Skalierungen, Plattformen und Exporte nicht neu geprüft. Keine menschliche Freigabe zur Ablösung der Pygame-Version und keine Git-Veröffentlichung.

## Historischer Nachweis: Animationen, Queue und erste Designs – 23.10.2026

Ausführung durch KI (Codex), auf diesem Windows-x64-Rechner mit Godot 4.7.2/GL Compatibility. Silvans weiter unten dokumentierte menschliche Prüfung betrifft die vorherige Migrationsversion. Für die neue Erweiterung wurde noch kein menschlicher Spieltest gemeldet.

| Tatsächlich ausgeführte Prüfung | Ergebnis |
|---|---|
| Unveränderte Commit-Referenz in isolierter Kopie | Nach Registrierung der nativen SQLite-Erweiterung 57 Tests erfolgreich |
| Regelmodell / `test_rules.gd` | 28 Fälle erfolgreich: bisherige Rasterregeln plus FIFO, Kapazität 3, queued-relative Umkehr/Duplikate, Pausen-/Neustart-/Ende-Reset |
| Unveränderte SQLite-Suite / `test_scores.gd` | 19 Fälle erfolgreich; Highscore-Adapter nicht geändert |
| Neue ConfigFile-Suite / `test_preferences.gd` | 15 Fälle erfolgreich: neun Kombinationen, neue Instanz, ungültige IDs, zusätzliche Schlüssel, beschädigte Datei, Write-/Replacefehler mit erhaltenen Bytes und Retry |
| App-/Eingabesuite / `test_app.gd` | 29 Fälle erfolgreich: native Viewport-Ereignisse, Queue bei Geschwindigkeiten/Schrittgrenze, Pause inklusive Effekten, delayed Game Over/Eingabesperre, Neustart, Menü/Design-Persistenz, Fehler und Highscores |
| Neue Darstellungssuite / `test_presentation.gd` | 24 Fälle erfolgreich: Interpolationsgrenzen/Kurven/Kopfrotation, Wachstum und tatsächliche Fressposition, Grenzen/Lebensdauer der Effekte, native Tween-Pause, Todesdauer/Einmaligkeit/Reset, alle Designs und 480-Zellen-Geometrie |
| Gesamtsuite nach allen Korrekturen | **115 bestanden, 0 fehlgeschlagen**, Exit 0 |
| Projektimport, Hauptszene, Beenden | Headless-Editorimport Exit 0 ohne Skriptfehler; Hauptszene `--quit-after 5` Exit 0; separater nativer Tastatur-Quit-Test `QUIT_PASS`, Exit 0 |
| Erhaltene Pygame-Version | Erneut 83 Tests erfolgreich; keine Pygame-Datei geändert |

Die weiter unten aufgeführten Terminalbefehle bleiben gültig. Testdatenbanken und Einstellungsdateien sind isolierte Test-Fixtures, keine persönlichen Dateien. Persistenz wurde mit erneut geöffneten Store-/Szeneninstanzen geprüft; ein echter, durch Menschen bedienter vollständiger Neustart bleibt Teil der neuen manuellen Checkliste. Erwartete SQLite-/ConfigFile-Fehlerdiagnosen entstehen ausschliesslich durch absichtlich beschädigte, ungeeignete oder gesperrte Fixtures.

Abschlussprüfung: 23 bisherige geschützte Dateien einschliesslich beider tatsächlichen Highscore-Datenbanken und unverändertem ScoreStore per SHA-256 gleich; bestehender Journaltext samt Silvans Prüfnachträgen erhalten. Dokumentationslinks, TODO-Status/Pflichtfelder, eigene GDScript-Whitespace und `git diff --check` erfolgreich. Keine Git-Veröffentlichung, HEAD unverändert `29b4494`.

### Native Grafik- und Performanceprüfung

Unsichtbares Windows-Fenster mit 736 × 720-SubViewport, OpenGL 3.3 Compatibility auf NVIDIA GeForce RTX 3060 Laptop GPU. 18 Ansichten/Varianten wurden als Bilder erzeugt (Menüs, drei Designpaare, Fehler, Fressen/Pause, Tod und volles Brett); zusätzlich sieben gezielte Aufnahmen für korrigiertes Fressen, fünf Kurvenpositionen und die Mitte des Sterbens. KI-Bildprüfung; kein sichtbares menschliches Spiel.

Die erste Darstellung vieler einzelner Segmente/Verbindungskreise war im Extremfall zu langsam: Kontrollmessung mit 480 Segmenten ca. 70,2 ms im Mittel, p95 85,3 ms. Ein erster neunfacher Messlauf überschritt deshalb das 45-Sekunden-Limit des QA-Helfers. Anschliessend Körper/Muster in einem MultiMesh gebündelt, kleine prozedurale Texturen wiederverwendet und Kreise auf echte Kurven begrenzt. Die zweite vollständige Messung bestand für alle neun Kombinationen mit **480 Segmenten und 80 eingefrorenen Partikeln**:

| Skin | Klassisch | Sternennacht | Abendrot |
|---|---|---|---|
| Klassisch | 16,670 / 16,765 ms | 17,084 / 19,386 ms | 16,736 / 17,006 ms |
| Arktis | 16,686 / 16,691 ms | 16,922 / 18,244 ms | 17,044 / 18,766 ms |
| Glut | 16,683 / 16,776 ms | 16,782 / 17,536 ms | 16,714 / 16,869 ms |

Werte: Mittelwert / p95 über je 120 Frames nach zwölf Aufwärmframes; Zeit vom Aktualisieren der Darstellung bis `RenderingServer.frame_post_draw`. Alle 480 Zellen sind synthetisch vorgegeben; Logik und Partikelfortschritt stehen für diese Renderbelastung still. Kurze Kontrollschlange: ca. 16,7 ms. Diese lokale Frame-/Treiber-Messung ist kein isolierter GPU-Benchmark, keine FPS-Garantie für andere Geräte und kein Langzeittest. Helfer und Bilder liegen unter dem ignorierten `.artifacts/` (`enhancement_native_qa.gd`, `enhancement_bench.gd`, `enhancement_motion_qa.gd`); sie sind lokale Prüfartefakte.

### Gefundene Probleme und Korrekturen

- Abendrot-Gradient überdeckte zuerst die abgerundeten Ecken; Bänder an die Rundung angepasst und neu gerendert.
- Bei einem absichtlich veralteten Darstellungssnapshot landeten Apfelreste/Partikel an der alten Nahrung. Effekte verwenden jetzt die tatsächliche neue Kopfzelle; Regression und gezielte native Aufnahme erfolgreich.
- Ein kombinierter Lauf meldete 114 erfolgreiche Fälle und eine Tween-Grenzverletzung. Der Test zählte fremde UI-Tweens mit; er prüft jetzt die eigenen erzeugten Tweenreferenzen, genau einen aktiven Impuls und alle vorherigen beendet. Abschliessend 115/0.
- Zwischenläufe während des Umbaus enthielten noch die alte Ein-Turn-Erwartung. Die isolierte Referenz benötigte zunächst den GDExtension-Import. Ein erster Preferences-Lauf scheiterte an Sandbox-AppDatarechten, der erneute Lauf mit normalen Benutzerrechten bestand. Ein QA-Kontrollskript verwendete zunächst `Engine` statt `OS` für den Prozessmodus; Helfer korrigiert. Keine dieser fehlgeschlagenen Prüfungen wird als Erfolg gezählt.

### Neue manuelle Prüfung

Unter [FEATURES.md](FEATURES.md#prüfung-in-godot) steht die kurze Schrittfolge. Prüft mit echten Tasten besonders drei schnelle Turns und volle Queue, Fressen/Wachsen während Bewegung, Pause mitten im Effekt, ungefähr einsekündigen Tod mit Eingabesperre, sauberen Neustart sowie alle Designpaare und deren Auswahl nach vollständigem Beenden/Öffnen. Highscores erneut speichern/laden und längere Runden auf euren Geräten beurteilen. Diese neue Prüfung ist **VIS-05, Nicht zugeordnet**. Andere Plattformen, Skalierungen, Exportpakete und menschliches Spielgefühl sind weiterhin nicht für diese Erweiterung nachgewiesen.

## Historischer Nachweis: ursprüngliche Migration

Tatsächlich ausgeführt am **23.10.2026** durch KI (Codex), einschliesslich paralleler KI-Prüfung. Keine menschlichen Spieltests behauptet. Umgebung: Windows x64, Godot **4.7.2.stable.official.ed1daf0bf**, GL Compatibility; SQLite über godot-sqlite v4.8. Die Pygame-Referenz ist unverändert.

## Ausgeführte automatische Prüfungen

**Nachtrag zur menschlichen Überprüfung (Nutzermitteilungen vom 23.10.2026): Silvan hat alle Funktionen und Menüs des Spiels geprüft und keine Fehler festgestellt.** Dies ist der berichtete menschliche Funktionstest. Tatsächliches Prüfdatum, Gerät und einzelne Methoden wurden nicht gesondert angegeben; zusätzliche Geräte-/Skalierungsprüfungen, gemessene FPS oder eine Freigabe zur Ablösung der Pygame-Version werden daraus nicht abgeleitet. Die detaillierte Checkliste bleibt als Vorlage bestehen; ihre technischen Einzelmethoden werden nicht nachträglich erfunden. Die oben und nachfolgend beschriebenen automatisierten Prüfungen bleiben Codex zugeordnet.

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
