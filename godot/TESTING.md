# Godot: Prüfungen und gemeinsame Abnahme

## Aktuelle sechs Themenskins – 26.10.2026

Umsetzung und technische Prüfung durch KI (Codex), Windows x64, Godot 4.7.2/OpenGL 3.3 auf RTX 3060 Laptop GPU. Referenz nur als Gestaltungsvorlage; neue Skins vollständig prozedural. Keine neue menschliche Durchführung oder Freigabe behauptet. Regeln, Queue, Highscores und echte Brettgeometrie unverändert.

### Tatsächlich ausgeführte automatische Tests

Abschliessender Befehl: `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd`, **209 bestanden, 0 fehlgeschlagen, Exit 0**. Suite nach den letzten Pixel-/Lava-/Galaxiekorrekturen wiederholt. Ergebnis `.artifacts/themed_suite_final.log`.

| Suite | Bestandene Fälle |
|---|---:|
| Regeln | 28 |
| SQLite | 19 |
| Preferences | 27 |
| Hintergründe | 29 |
| App-Integration | 43 |
| Bestehende Darstellung/Animationen | 29 |
| Umgebung | 5 |
| Rasterlayout | 8 |
| Neue Themenskins | 21 |
| **Gesamt** | **209** |

Neue Prüfungen decken sechs eigene Paletten/Motivgeometrien, erhaltene fünf klassische Muster/Wunschfarbe, degenerierte Pfade, endliche begrenzte Meshes, permanente Kontrastkanten ohne Effekte und 480 Zellen ab. Alle 36 Paare werden mit unveränderten Regeln, Queue, Wachstum, Nahrung, Punkten, Pause und Kollisionen geprüft. Alle sechs Skins durchlaufen Fress-/Wachstums-/Todeszustände und Neustart; Pause hält die Skin-Phase an. ConfigFile-Fälle prüfen Legacy-Dateien ohne neuen Schlüssel, beide unabhängigen Flags, neue Store-Instanzen, ungültige Typen, Erhalt unbekannter Werte, gesperrte/beschädigte Dateien und Sitzungsauswahl trotz Speicherfehlern. App-Fälle ergänzen Galerie, Fokus/Pfeile/Enter/Leertaste, native Viewport-Mausereignisse, vier Fensteränderungen und Stale-Actions.

Separate Prozesse: `.artifacts/themed_process_reload.gd` speichert zunächst Korallen/Unterwasser, eigene Farbe und beide Schalter Aus sowie einen isolierten Testhighscore; ein zweiter Godot-Prozess lädt genau diese Werte und öffnet die Galerie. `THEMED_PROCESS_WRITE_PASS` und `THEMED_PROCESS_RELOAD_PASS`, jeweils Exit 0. Separater Headless-Tastatur-Quit-Test `QUIT_PASS`, Exit 0. Sämtliche Fixtures verwenden eigene Pfade, keine persönlichen Dateien.

Die erwarteten SQL-/ConfigFile-Diagnosen stammen aus absichtlichen Fehlerfixtures. Keine unerwarteten Skript-/Renderdiagnosen in den erfolgreichen abschliessenden Läufen. Die Pygame-Tests wurden für diesen rein Godot-bezogenen Auftrag **nicht erneut ausgeführt**.

### Native Eingaben, Bilder und Sichtbarkeit

- Galerie-/Menüprüfung `.artifacts/themed_skin_ui_qa.gd`: **903 Kontrollen**, Exit 0, stderr leer. Alle elf Skins per synthetischer Viewport-Maus gewählt; Tastatur-/Fokusverhalten, keine Buttonüberlappungen und sichtbare Bounds bei **640 × 576, 880 × 792 und 960 × 864** geprüft. Zwölf finale UI-/Hero-Bilder einzeln durch KI betrachtet.
- Integrierte Hauptszene `.artifacts/themed_visual_qa.gd`: **224 Kontrollen**, Exit 0, stderr leer. Alle **36 neuen Skin-/Themenpaare** tatsächlich mit Skin-Effekten Ein und Aus gerendert. Rastersegmente, logische Zellen und Punkte bleiben gleich; Effekte verändern sichtbar nur die Darstellung. **69 PNGs**: 36 Effekte-Aus-Paare, sechs passende Effekte-Ein-Bilder, fünf klassische Muster, zehn Menüs bei Design-/Mindestgrösse, zwölf Fress-/Todeszustände.
- Für die Erkennbarkeit ohne Effekte wurden pro Paar drei gerade Körperquerschnitte gegen dieselbe Szene ohne Schlange verglichen. Gemessen wird jeweils der stärkste erhaltene Körper-/Kantenkontrast im 27-Pixel-Querschnitt; der kleinste dieser drei Werte beträgt über alle Paare **5,092:1**, die Werte reichen bis **12,697:1**. Dies sind örtliche Luminanz-Stichproben, kein garantierter Kontrast jedes Körperpixels, kein Barrierefreiheitszertifikat und keine menschliche Wahrnehmungsprüfung. Rohdaten `.artifacts/themed_visibility.json`.
- Alle 36 Effekte-Aus-Paare in sechs Kontaktbögen durch unabhängige KI betrachtet, dazu sechs Effekte-Ein- und zwölf Fress-/Todesbilder einzeln. Keine blockierenden Darstellungsfehler erkannt: auch Wald/Dschungel, Lava/Vulkan, Galaxie/Weltraum und Korallen/Unterwasser lesbar; durchgehende Körper, klare Köpfe/Blickrichtung, runde Kurven beziehungsweise absichtlich kantiger Pixelstil und verjüngte/gestufte Schwänze. Root betrachtete zusätzlich Einzelbilder und kleine Menüs. Nach Korrektur des synthetischen HUD-/Weltkontexts die 69 Aufnahmen und Kontaktbögen erneut erzeugt; Körper-/Mustergeometrie unverändert.

Die native [Übersicht aller 36 Kombinationen](../docs/skins/overview.png) ist im Repository unter `docs/skins/overview.png` gespeichert. Sie zeigt bewusst **Skin-Effekte Aus** und besteht aus zugeschnittenen echten Godot-Aufnahmen mit Beschriftung. Sechs grössere Reihenübersichten, einzelne vollständige Aufnahmen, Logs und Helfer liegen im ignorierten `.artifacts/themed_*`. Vorschaubilder verwenden denselben Renderer und werden innerhalb der Karte geclippt.

### Begrenzte lokale Renderzeitmessung

`.artifacts/themed_performance.gd`: natives verstecktes 960 × 864-SubViewport, insgesamt **32 Profile**, je sechs Aufwärmframes und 30 Messframes. Acht Designs (Einfarbig, Botanik, sechs neue) × drei beziehungsweise 480 synthetische Zellen × Skin-Effekte Aus/Ein. Im 480-Zellen-Fall zusätzlich 80 eingefrorene bestehende Gameplay-Partikel. Boden/Umgebung Dschungel statisch, Hintergrundanimationen Aus, Skin-Phase pro Frame fortgesetzt. Keine parallelen eigenen Test-/Renderläufe während dieser Messung; vorhandene Nutzerprozesse nicht beendet. Gemessen vom `present`-Aufruf bis `RenderingServer.frame_post_draw`, keine isolierte GPU-Zeit.

| 480 Zellen / Skin | Mittel Aus / Ein | p95 Aus / Ein |
|---|---:|---:|
| Einfarbig (Vergleich) | 16,739 / 16,686 ms | 17,537 / 16,718 ms |
| Botanik (Vergleich) | 16,716 / 16,860 ms | 17,006 / 18,086 ms |
| Cyber | 18,082 / 18,920 ms | 21,748 / 23,200 ms |
| Wald | 17,765 / 18,747 ms | 20,465 / 22,689 ms |
| Galaxie | 18,401 / 19,862 ms | 22,720 / 23,726 ms |
| Pixel | 22,053 / 23,386 ms | 28,034 / 27,112 ms |
| Lava | 21,176 / 17,535 ms | 28,720 / 19,530 ms |
| Korallen | 19,620 / 18,059 ms | 24,412 / 21,011 ms |

Drei Zellen bei neuen Skins: Mittel **16,658–16,665 ms**, p95 **16,674–16,797 ms**. Die getrennten Aus-/Ein-Durchläufe enthalten Scheduler-/Treiber-/Frame-Takt-Einflüsse; niedrigere Ein-Werte bedeuten nicht, dass Effekte grundsätzlich schneller sind. Bei vollem Brett maximal **836 Motive**, **4485 Ribbon-Vertices**, insgesamt **22 Nodes** über die Profile; kein Node je Segment. `THEMED_PERF_PASS profiles=32`, Exit 0, stderr leer; Rohdaten `.artifacts/themed_performance.json`. **Keine Zusage konstanter 60 FPS im Maximalfall**. 30 Frames sind kein Langzeitbenchmark; frühere Messungen unten betreffen andere Stände und Bedingungen.

### Fehler, Korrekturen und offene Prüfung

Der erste isolierte neue Skin-Testlauf bestand 20/21 Fälle: ein 15-ms-Tween hatte nach nur 50 ms nicht verlässlich abgeschlossen; auf 90 ms Wartezeit und aussagekräftige Fehlerausgabe korrigiert, danach 21/0 und Gesamtsuite 209/0. Die erste UI-Bounds-/Eingabeprüfung bestand 903 Kontrollen, die anschliessende Bildprüfung fand dennoch einen Vorschauüberlauf: Godot clippt die eigenen Zeichenbefehle eines Controls nicht über `clip_contents`. Eine geclippte Kind-Zeichenfläche behebt dies; erneute 903/0 und zwölf Bilder sauber. Eine frühe native Probe führte zu gezielten Verbesserungen an Pixel-Schwanz, verbundenen Lavarissen und Nebeltransparenz. Diese Probe wird nicht als finaler Bildnachweis verwendet.

Ein erster Prozessneustart-Helfer nutzte einen relativen Pfad ausserhalb des Projekts und wurde nicht geladen; mit absolutem Skriptpfad beide Prozesse erfolgreich. Der vollständige Editorimport in diesem laufenden Arbeitsprojekt scheiterte an einer durch vorhandene Godot-Prozesse gesperrten SQLite-Hot-Reload-DLL. Nutzerprozesse nicht beendet; isolierter Parser und tatsächliche Spiel-/Testprozesse funktionieren. Ein dabei erzeugter `~*.dll`-Reloadcache wird gezielt ignoriert; mitgelieferte Originalbibliotheken bleiben erhalten. Zwölf Importdateien wurden von Godot nur von CRLF auf LF umgeschrieben; ihre ursprünglichen Bytes wiederhergestellt. Keine Bild-/Importeinstellungen geändert.

Abschlussabgleich: **57 geschützte Dateien byteweise unverändert**, darunter Regeln/Queue, Brett-/Hintergrundrenderer, Projektkonfiguration, Pygame, vorhandene Assets/Importdateien und tatsächliche persönliche Datenbanken/Einstellungen. Die fünf bisherigen Skin-Definitionen und alle Weltmetadaten sind identisch; vollständiger vorheriger Journaltext erhalten. Zwölf Dokumente, 68 lokale Links, 54 eindeutige TODO-IDs mit Pflichtfeldern/Status und 26 eigene GDScript-Dateien auf Whitespace geprüft. `git diff --check` erfolgreich. Branch `feature/themed-snake-skins`, HEAD unverändert `e54aab9`, Index leer. Die Übersicht ist bytegleich mit dem nativen QA-Ergebnis (2064 × 1910 Pixel).

Noch **manuell**: tatsächliches Öffnen/Neuimportieren im Editor nach regulärem Schliessen anderer Instanzen, längere Runden mit allen Skins und schwierigen Farbpaaren, subjektive Gestaltung/Animationen, schnelle Wendungen/Fressen/Pause/Neustart, eigene DPI-/Monitor-Konfiguration und andere Geräte. Neue menschliche Abnahme SKIN-04 sowie die früheren offenen Prüfpunkte bleiben offen. Keine Datenlöschung und kein Commit, Push oder Merge für diesen Auftrag.

## Aktuelle Rasterkorrektur und integrierte Themenböden – 23.10.2026

Anlass ist der neue Nutzerbericht über ungleichmässige Rasterfelder und eine zu harte visuelle Trennung. Prüfung durch KI (Codex), Windows x64, Godot 4.7.2/OpenGL 3.3 auf RTX 3060 Laptop GPU. Keine menschliche Abnahme dieser Korrektur behauptet.

### Nachgewiesene Ursache und Korrektur

Die bisherigen logischen 24 × 20 Zellen und ihre 28-Pixel-Koordinaten waren korrekt. Native Rekonstruktion der alten Darstellung zeigt beim Standardfenster 880 × 792 den Faktor 0,916667: eine Zelle wird 25,6667 Bildpixel breit. Abstände wechseln zwischen 25/26 Pixeln. Nicht antialiaste Linien unter einem Pixel Breite verschwinden zusätzlich: im horizontalen Bildscan waren nur 16 statt 23 senkrechte Linien sichtbar, mit Abständen bis 51 Pixeln. Bei 640 × 576 fehlten Linien auf beiden Achsen. Im Hochformat kam eine geringe unabhängige Achsenrundung hinzu (22,4 gegenüber 22,39352 Pixeln).

`BoardLayout` liefert jetzt Zellzentren, Rastersegmente und eine gemeinsame uniforme Transformation. Die physische Zellgrösse ist ganzzahlig, der Brettursprung liegt auf halben Bildpixeln und Godot-Hairlines bleiben genau einen Bildpixel breit. Welt, Schlange und UI teilen dieselbe Anpassung; zusätzliches Window-Stretch ist deaktiviert. Die Umgebung füllt den übrigen Platz durch proportionalen Zuschnitt. Modell/Queue/Kollisionen wurden nicht angepasst, um das Raster passend zu machen.

### Tatsächlich ausgeführte automatische Prüfungen

| Suite | Ergebnis |
|---|---|
| Regeln / `test_rules.gd` | 28 erfolgreich; unverändert |
| SQLite / `test_scores.gd` | 19 erfolgreich; Highscore-Adapter unverändert |
| Einstellungen / `test_preferences.gd` | 27 erfolgreich; Speicherung unverändert |
| Hintergründe / `test_backgrounds.gd` | 29 erfolgreich; sechs Bodenassets, Geometrie statt identischer Innenfarbe, proportionale Ausschnitte, Mischgewichte, dezenter Rahmen und bestehende Effektgrenzen |
| Anwendung / `test_app.gd` | 38 erfolgreich; synthetische Mausereignisse nach vier Resizes, gemeinsame CanvasLayer-Transformation, Floor-/Umgebungsgewichte auch bei Farb-/Skinwechsel mitten im Fade sowie bisherige Spielfunktionen |
| Darstellung / `test_presentation.gd` | 29 erfolgreich; vorhandene Schlangen-/Animationsregression |
| Umgebung / `test_environment.gd` | 5 erfolgreich; unveränderte Effekte/Tween-Lebenszyklen, Skalierungstest prüft jetzt exakte Uniformität und ganzzahlige Zellpixel |
| Layout / `test_grid_layout.gd` | 8 erfolgreich; logische Brettdaten, alle Rastersegmente, physische Zellgrössen, Pixelzentren, alle 480 Zellzentren bei fünf Grössen, Fensterabdeckung und Vorschauproportionen |
| Gesamter Headless-Runner | **183 bestanden, 0 fehlgeschlagen**, Exit 0 |
| Editorimport / Quit | Neue Assets/Skripte importiert, Exit 0; separater Headless-Shift+Tab-/Enter-Quit-Test `QUIT_PASS`, Exit 0 |

Es gelten weiterhin die unten dokumentierten Start-/Testbefehle. Erwartete SQL-/ConfigFile-Diagnosen betreffen absichtliche Negativ-Fixtures. Keine persönlichen Dateien als Testfixtures verwendet. Für diese Korrektur keine neuen Pygame- oder Leistungsbenchmarks; frühere Nachweise weiter unten bleiben historisch und werden nicht als aktueller Erfolg umgedeutet.

### Native Messung am integrierten Spiel

Die echte Hauptszene wurde in nativen SubViewports mit synthetischen Eingaben ausgeführt. Dieselbe eingefrorene Szene wurde mit/ohne das tatsächliche `lines`-Kommando aus `BoardBackground.geometry_snapshot()` gerendert. Pixel-Differenzen messen so den Produkt-Rasterlayer über seinen tatsächlichen Boden; kein nachgebildetes Ersatzraster.

| Physische Fenster-/Viewportgrösse | Zellabstand X und Y | Gemessene Innenlinien |
|---|---:|---|
| 640 × 576 | 18 Pixel | 23 senkrecht / 19 waagrecht |
| 880 × 792 | 25 Pixel | 23 senkrecht / 19 waagrecht |
| 960 × 864 | 28 Pixel | 23 senkrecht / 19 waagrecht |
| 1280 × 720 | 23 Pixel | 23 senkrecht / 19 waagrecht |
| 768 × 1024 | 22 Pixel | 23 senkrecht / 19 waagrecht |

Alle Linien genau **ein Bildpixel breit**, jeder Abstand je Achse konstant. Tatsächliche Transformationsketten, drei Segmentzentren und Nahrungszentrum stimmen überein. Nach jedem Resize mit echten synthetischen Viewport-Mausevents Einstellungen, Farbwähler, Hauptmenü, Spielen, ESC/Pause und Fortsetzen erfolgreich bedient. Popup 330 × 527 liegt in allen fünf Viewports vollständig sichtbar. `GRID_INTEGRATED_NATIVE_PASS`, **488 Kontrollen**, Exit 0, stderr leer. Fünf Spielbilder und zwei Farbwählerbilder einzeln betrachtet; keine erkennbaren Fehler.

Weitere native Hauptszenenprüfung: alle 30 Skin-/Themenpaare behalten dieselben Rastersegmente. Sechs Böden sind tatsächlich sichtbar und verschieden. Boden-/Umgebungsgewichte stimmen in drei Übergangsbildern überein; Rasterpositionen ändern sich nicht. Animationen Ein/Aus beeinflussen den statischen Boden und das Raster nicht. **24 zusätzliche Bilder** in vier Kontaktbögen durch KI geprüft: sechs Themen, vier Muster, Schwarz/Weiss, Ein/Aus, drei Übergänge, vier Menüs, zwei Farbwählergrössen und Standardfenster 880 × 792. Drei davon zusätzlich einzeln betrachtet. `GRID_VISUAL_QA_PASS`, **66 Kontrollen**, Exit 0, stderr leer. Bilder/Logs/Helfer liegen unter dem ignorierten `.artifacts/grid_*`.

Die neuen lokalen Boden-PNGs sind je 1254 × 1254. Ihre PNG-Daten, Originalgleichheit, Prüfsummen und fehlende Raster/Gameplay-Objekte wurden separat geprüft; [vollständige Prompts und Herkunft](assets/backgrounds/floors/README.md). Dunkle Tönung erhält den Kontrast; reine schwarze Schlange ist weiterhin hauptsächlich über ihre Kontur erkennbar. Alle Muster und Nahrung sind in den betrachteten Bildern erkennbar.

Abschliessender Schutz-/Dokumentationsabgleich: 36 Dateien aus dem Snapshot vor dieser Korrektur per SHA-256 unverändert, einschliesslich beider tatsächlicher Datenbanken, persönlicher Einstellungen, Pygame, Regeln, Eingaben, SnakeArt, Menüs und alter Umgebungsbilder. Skin-Definitionen mit Snapshot und HEAD identisch; vollständiger bisheriger Journaltext erhalten. Elf Dokumente, 58 lokale Links, 49 eindeutige TODO-IDs mit Status/Pflichtfeldern und 25 eigene GDScript-Dateien auf Whitespace geprüft. Sechs Boden-PNGs mit zusammen 19.252.933 Bytes entsprechen ihren dokumentierten Prüfsummen. `git diff --check` erfolgreich; Hinweise zur LF-/CRLF-Konvertierung sind keine Fehler. Branch `migration/godot`, HEAD weiterhin `5a7adcb`, Index leer; kein Commit, Push oder Merge.

### Zwischenstände und Grenzen

Ein erster isolierter Bodenlauf bestand 26/29 Fälle: Bilder waren noch nicht als Godot-Texturen importiert, eine Prüfung verwendete sRGB- statt linearer Luminanz und eine Float-Toleranz war zu streng. Import und Prüfannahmen korrigiert; anschliessend 29/0 und vollständige 183/0. Die früheren Skalierungstests liessen eine Achsenrundung zu und prüften nur Rücktransformation; sie konnten den tatsächlichen Linienverlust nicht erkennen. Jetzt durch direkte Bildpixelmessung und strengere Geometrieprüfung ergänzt.

Noch manuell: längere Runden, tatsächliche Animationswahrnehmung, eigene dunkle Farben, echtes Fensterziehen/Maximieren, andere DPI-/Monitor-Konfigurationen und andere Geräte. Die Brettgrösse passt sich beim Ziehen absichtlich in kleinen Zellpixel-Stufen an; das Raster bleibt quadratisch. Einzelbilder sind kein Nachweis zeitlicher Flüssigkeit. Keine neue 60-FPS-Garantie, keine Freigabe zum Löschen der Referenz und kein Commit/Push/Merge.

## Historischer Nachweis: vorheriges strikt getrenntes Hintergrundsystem

## Aktuelles Hintergrundsystem – 23.10.2026

Umsetzung und technische Prüfung durch KI (Codex), Windows x64, Godot 4.7.2/GL Compatibility. Der erfolgreiche Nutzerbericht für `5a7adcb` gilt für den vorherigen Stand. Noch keine menschliche Prüfung des jetzt getrennten Hintergrundsystems gemeldet.

| Tatsächlich ausgeführte Prüfung | Ergebnis |
|---|---|
| Regeln / `test_rules.gd` | 28 erfolgreiche Fälle; Regelmodell und Input-Queue unverändert |
| SQLite / `test_scores.gd` | 19 erfolgreiche Fälle; Highscore-Adapter unverändert |
| Einstellungen / `test_preferences.gd` | 27 erfolgreiche Fälle; zusätzlich boolescher Animationsschalter, Legacy-Dateien ohne Schlüssel, Typfehler, dauerhafte Speicherung und Erhalt bei Farb-/Designwechseln |
| Hintergründe / `test_backgrounds.gd` | 22 erfolgreiche Fälle; gemeinsame Fläche/Raster, exakte Grenzen, äusserer Rahmen, sechs lokale/cached Assets, unverzerrte Texturausschnitte, Vorschau, Animationen, Clipping, Normalisierung und gültige Effektpolygone |
| Anwendung / `test_app.gd` | 36 erfolgreiche Fälle; bestehende Steuerung/Menüs/Highscores sowie unabhängige Umgebung, gleiches lokales Brett, nativer Toggle per Maus/Enter, Persistenz und ignorierte veraltete Aktionen |
| Schlange / `test_presentation.gd` | 29 erfolgreiche Fälle; ursprünglicher Schlangenrenderer unverändert |
| Umgebung / `test_environment.gd` | 5 erfolgreiche Fälle; echter nativer Tween, schnelle Neuauswahl, Aus, Pause/Sichtbarkeit, ungültige Geometrie und Fensterskalierung |
| Gesamtsuite | **166 bestanden, 0 fehlgeschlagen**, Exit 0 |
| Import / Beenden / Neustart | Editorimport Exit 0 ohne Skriptfehler; separater Tastatur-Quit-Test `QUIT_PASS`; weiterer Godot-Prozess lädt das gespeicherte Thema Vulkan, Botanik, eigene Farbe und Animationen-Aus aus isolierter Datei: `WORLD_PROCESS_RELOAD_PASS`, Exit 0 |

Alle normalen Testbefehle unten bleiben gültig. Erwartete SQLite-/ConfigFile-Diagnosen stammen aus absichtlich beschädigten/gesperrten Fixtures. Persönliche Daten werden nicht als Testdaten verwendet. Abschlussabgleich: 27 geschützte Dateien einschliesslich Pygame, tatsächlicher Datenbanken, persönlicher Einstellungsdatei, Kernregeln, Input-Node und SnakeArt per SHA-256 unverändert; Skin-Definitionen identisch, gesamter vorheriger Journaltext erhalten. Zehn Dokumente, 49 lokale Links, 45 eindeutige TODO-IDs, Pflichtfelder/Status und eigene GDScript-Whitespace geprüft; `git diff --check` erfolgreich. HEAD bleibt `5a7adcb`, Index leer. Für diesen Auftrag keine erneuten Pygame-Spieltests; die früheren 83 erfolgreichen Fälle bleiben historischer Nachweis.

### Native Darstellung und Trennung

Verstecktes Windows-Fenster mit 960 × 864-SubViewport, OpenGL 3.3 auf NVIDIA GeForce RTX 3060 Laptop GPU. Native Hauptszene mit isolierten SQLite-/ConfigFile-Dateien; kein sichtbares menschliches Spiel.

- **30 Skin-/Themenpaare:** tatsächliche Pixel in `Rect2i(144, 178, 672, 560)` pro Skin über alle sechs Themen vollständig identisch. Die Grafik des Bretts bleibt also unabhängig von der Umgebung; Randapfel in Zelle (0, 0) ist sichtbar.
- **Animationsschalter und Übergänge:** Ein/Aus sowie drei Zwischenbilder des Crossfades ändern keinen Pixel im Brett; sichtbare Unterschiede liegen im Aussenbereich. Insgesamt `WORLD_NATIVE_QA_PASS`, **59 Prüfungen**, Exit 0 ohne stderr-Diagnosen nach Korrekturen.
- **23 Bilder** erzeugt und einzeln durch KI betrachtet: sechs Welten, vier zusätzliche Muster, Ein/Aus, drei Übergänge, Schwarz/Weiss, Hauptmenü, Einstellungen mit/ohne Warnung, Farbwähler, Pause und Game Over. Keine erkennbaren Layoutfehler oder Überdeckungen. Schwarze Schlange ist vor allem über die bestehende helle Kontur erkennbar und hat weniger Kontrast als Mint/Weiss.
- **Fenster:** tatsächliches Godot-Window headless auf 640 × 576, 960 × 864, 1280 × 720 und 768 × 1024 gesetzt; logische Fläche bleibt 960 × 864. Hin-/Rücktransformation von Brettkoordinaten geprüft; proportionale Einpassung mit höchstens einem physischen Pixel Rundungsdifferenz über die gesamte Fläche. GPU-Bilder wurden bei 960 × 864 erzeugt; echte andere Monitore/DPI bleiben manuell.

Die sechs PNG-Assets wurden mit dem eingebauten Bildgenerator neu erstellt, lokal kopiert und einzeln geprüft, je 1322 × 1190, zusammen 13.172.590 Bytes. Vollständige Prompts und Herkunft: [assets/backgrounds/README.md](assets/backgrounds/README.md). Es wurden keine Raster oder Gameplay-Punkte aus den Referenzen übernommen.

### Renderbelastung und Grenzen

Abschliessender nativer Messlauf **ohne parallele Godot-Prüfprozesse**, nach Polygonfix. Vollständige Hauptszene, Botanik-Muster, je sechs Aufwärmframes und 60 Messframes; lange Schlange mit 480 synthetischen Zellen und 80 eingefrorenen Gameplay-Partikeln. Umgebungsanimationen laufen bei Ein weiter. Werte sind Mittelwerte vom Aktualisieren der Darstellung bis `RenderingServer.frame_post_draw`:

| Welt | 3 Zellen: Aus / Ein | 480 Zellen: Aus / Ein |
|---|---|---|
| Cyber Neon | 16,783 / 16,722 ms | 27,994 / 40,469 ms |
| Dschungel | 16,532 / 16,811 ms | 28,597 / 42,999 ms |
| Weltraum | 16,657 / 16,907 ms | 23,338 / 43,432 ms |
| Retro Pixel | 16,849 / 16,771 ms | 26,142 / 43,486 ms |
| Vulkan | 16,621 / 16,713 ms | 22,773 / 51,773 ms |
| Unterwasser | 16,560 / 16,940 ms | 27,930 / 43,098 ms |

Kurze Schlange mit Ein: p95 29,458–30,222 ms. Extremfall mit Ein: p95 45,427–55,482 ms; Vulkan enthielt einen einzelnen Ausreisser bis 260,225 ms. Eine synthetische Mischung aller sechs Ebenen mit voller Schlange: Mittel 39,060 ms/p95 48,729 ms. Erzeugung der begrenzten Effektgeometrie separat über je 100 Aufrufe gemessen: 0,647–1,605 ms pro Aufruf. Abschliessender Messlauf `WORLD_PERF_PASS`, Exit 0, stderr leer.

Dies ist eine lokale Frame-/Treiber-Messung mit möglichen Scheduler-/VSync-Einflüssen, kein isolierter GPU-Benchmark oder Langzeittest. **Für den synthetischen Maximalfall sind keine konstanten 60 FPS nachgewiesen.** Animationen-Aus senkte dort die gemessene Belastung; lange reale Spielrunden auf euren Geräten bleiben zu beurteilen. Ein erster Lauf mit paralleler Headless-Suite, stark schwankenden Zeiten und einer Renderdiagnose wird nicht als abschliessender Benchmark gewertet. Helfer/Logs/Bilder liegen ausschliesslich im ignorierten `.artifacts/`.

### Gefundene Probleme und Korrekturen

- Ein zwischenzeitlicher Texturaufruf hatte Texture/Rect vertauscht; Signatur korrigiert, UI-Smoke danach sauber. Menü-Smoke: sieben Ansichten, 22 Aktionen, 23 Fokusfelder, sechs Vorschauen, keine überlappenden Buttons; Fehlermeldung blockiert den Toggle nicht.
- Die neue Testkonstante `Environment` kollidierte mit einer nativen Klasse; in `WorldScript` umbenannt. Danach meldete die strenge Skalierungsannahme bei Hochformat einen Fehler: tatsächliche Einpassung 0,8 gegenüber 0,799769 wegen ganzzahliger Randhöhe. Test berücksichtigt die gemessene Rundung von weniger als einem Pixel; Spielkoordinaten unverändert.
- Längerer nativer Lauf fand ein fast flaches Effektpolygon an einer Vulkan-/Unterwasser-Clipkante. Bereinigung doppelter Punkte, Mindestfläche und Godot-Triangulationsprüfung verhindern die Zeichnung ungültiger Schnipsel. Neue Regressionen enthalten 3.648 Themen-/Zeitkombinationen, konkrete Reprozeiten und Wrapnähe. Gleiche breite Probe: vorher 11 ungültige unter 235.535 Polygonen, nachher 0 unter 235.514; nur winzige Grenzschnipsel verworfen. Vollständige Suite und nativer Lauf nach Fix erneut ausgeführt.

### Noch manuell prüfen

Echte längere Spielrunden mit allen Welten, schnellen Richtungsfolgen, Rand-/Körperkollisionen, Wachstum und Highscore-Speicherung. Animationen Ein/Aus, schnelle Hintergrundwahl, Pause/Fortsetzen und vollständigen App-Neustart mit echten Eingaben prüfen. Fenster ziehen/verkleinern/maximieren und besonders eigene DPI-/Bildschirmeinstellungen, geringe Auflösungen sowie schwarze/eigene Farben beurteilen. Statische Bilder ersetzen keine Beurteilung von Ablenkung, zeitlicher Flüssigkeit und Spielgefühl. Ausführende Person, Gerät und Ergebnisse später im Journal festhalten. Keine Freigabe zum Löschen der Referenz oder zur Git-Veröffentlichung.

## Historischer Nachweis: vorherige Designanpassung – 23.10.2026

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
