# Aufgaben und Checklisten – Snake

## Comic-Gegner-PNGs – 18.11.2026

### ENEMY-COMIC-01 – Comic-PNGs für 17 Gegner integrieren und technisch prüfen

- **Beschreibung:** Die vorhandenen transparenten Comic-PNGs für `mine`, `beetle`, `chaser`, `bomb`, `thief`, `frost`, `laser`, `teleport`, `spider`, `poison`, `rammer`, `illusionist`, `summoner`, `projectile_hunter`, `arsonist`, `electric_beetle` und `gravity_core` in allen sechs vorhandenen Welten verwenden. Proportionale Anzeigegrössen, Zentrierung, bisherige Richtungsrotationen, Laser-Schussachse und Skripteffekte erhalten. Keine Änderung an Gameplay, Hitboxen, Bossen, Shadow Snake oder unabhängigen Effektgrafiken.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; technische Umsetzung und automatisierte Prüfung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Alle 102 PNGs aus dem Paket sind unverändert importiert und im Projektmanifest enthalten; je Welt die passende Textur, manifestgerechte proportionale Grösse, zentrierter Sprite-Pivot, Alpha und Linear-Filter sind geprüft. Bewegungsausrichtung und Laserachse sowie unveränderte normale/extreme Kollisionszellen sind regressionsgeprüft. Sandbox-Main-Routing, Overlay-Cleanup und Mehrgegner-/Explosionsdarstellung bestehen den fokussierten Godot-Testlauf. Die menschliche Sichtprüfung ist separat in ENEMY-COMIC-02 geführt.
- **Tests / Probleme:** Quellmanifest und Hashes der 102 neuen PNGs stimmen überein; Godot 4.7.2 hat die verlustfreien Alpha-Texturen ohne Grössenlimit importiert. Fokussierter Befehl `& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/run_enemy_comic_art_tests.gd`: **108 bestanden, 0 fehlgeschlagen, Exit 0** (Comic-PNGs 5, Animation 19, Warnvisuals 20, Advanced-App 30, Late-App 15, Endgame-App 19). Enthalten sind alle 17 IDs im echten Main-/Sandbox-Einstieg, alle sechs Weltvarianten, Richtungs-/Hitboxchecks und 20 Headless-Rendererframes mit 17 Gegnern samt Bombenexplosion: zuletzt 6,897 ms Durchschnitt und 6,947 ms Maximum einschliesslich `process_frame`-Wartezeit; das ist kein FPS- oder Hardwarebenchmark. `test_enemy_app.gd` bestand 33 Tests, meldete aber zwei Fehler in `test_enemy_blocked_food_waits_without_false_full_board_win`; das betrifft Nahrungssuche statt Darstellung, wurde in diesem Auftrag nicht verändert und nicht gegen einen sauberen Basisstand verglichen. Ein früher vollständiger `run_tests.gd`-Versuch wurde vor Abschluss abgebrochen, nachdem die noch nicht korrigierte typisierte Leere-Array-Übergabe an `clear()` Laufzeitdiagnosen erzeugte; `clear()` ist korrigiert und im finalen Fokuslauf mitgeprüft. Ein vollständiger Gesamtlauf nach dieser Korrektur liegt nicht vor. Keine ID fehlt oder weicht im Projektcode ab.
- **Git-Ergebnis (18.11.2026):** Featurecommit `88befcae80fa8debde99c1fdb8fc773ffa5901c6` auf `feature/enemy-comic-art`; Mergecommit `332a073856dfe95119f55e969443f075da1564d0` enthält zusätzlich den neueren `origin/main`-Stand. Featurebranch und `main` erfolgreich gepusht; `git ls-remote` bestätigte beide Refs auf demselben Merge-SHA. Kein Pull Request erstellt.
- **GitHub Issue:** Keiner verknüpft.

### ENEMY-COMIC-02 – Comic-Gegner im Sandboxmodus visuell abnehmen

- **Beschreibung:** Die in ENEMY-COMIC-01 integrierten Gegner in einer interaktiven Sandboxrunde sichtbar beurteilen: jeden Gegner mindestens in einer Welt, zusätzlich stichprobenartig alle sechs Welten. Grösse, Zentrierung, Rotation/Schussachse, Kollisionspassung, Warn-/Fress-/Countdown-/Explosionsdarstellung sowie Mehrgegner-Performance prüfen.
- **Priorität / zuständige Person:** Hoch / Robin und Silvan gemäss vereinbarter gemeinsamer Prüfung.
- **Status:** Bereit.
- **Abschlusskriterien:** Tatsächliche Sandboxansicht und stichprobenartige Weltwechsel prüfen; Datum, Prüfer und konkrete Befunde/Reproduktionen dokumentieren. Keine menschliche Abnahme vorwegnehmen.
- **Tests / Probleme:** Headless-Tests prüfen die Einbindung in die echte Main-Sandbox und die Renderer-Geometrie. Eine interaktive Sichtprüfung und menschliche Beurteilung wurden nicht ausgeführt.
- **GitHub Issue:** Keiner verknüpft.

## Comic-Bossgrafiken – 11.11.2026

### BOSS-COMIC-01 – Neue Bossgrafiken integrieren

- **Beschreibung:** Die Comic-Grafiken für Maschinenwurm (Runde 10) und Chaos-Hydra (Runde 20) samt Varianten für alle sechs Welten in die vorhandene Darstellung integrieren. Seitenverhältnis, aktuelle Raster-/Kollisionsgrösse, Ausrichtung, Bewegungsanimationen sowie Hydra-Angriffsanker erhalten; Bosswerte und Spielablauf unverändert lassen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; technische Umsetzung und automatisierte Prüfung durch Codex.
- **Status:** In Bearbeitung.
- **Abschlusskriterien:** Eindeutige Maschinenwurm- und Hydra-Grafiken für alle sechs Welten samt Herkunft liegen vor; Wurmsegmente schliessen ohne Lücken aneinander an und Hydra-Köpfe/Effekte sitzen passend; sichtbare Bossgrössen, Raster und Kollision stimmen überein; geeignete Regressionen bestehen; Runde 10 und 20 sowie Bewegung in alle Richtungen sind visuell geprüft.
- **Tests / Probleme:** Die früher geprüften Comic-Ergänzungs- und UI-Archive waren nicht die gesuchte Quelle; der damalige Befund «keine Bosskörpergrafiken» ist durch das später bereitgestellte richtige `Snake_Roguelike_Comic_Enemies.zip` korrigiert. Das vollständige Archiv enthält 220 Einträge, darunter 213 PNGs, ohne verschachtelte Archive. Darin wurden 54 einzelne Boss-PNGs (Maschinenwurm/Hydra, sechs Welten) und vier gemeinsame Phasen-Overlays eindeutig identifiziert; keine Boss-Spritesheets. Alle 58 Dateien samt gefilterten Manifestdaten importiert; SHA-256-Abgleich gegen das Quellmanifest: 0 Abweichungen. Weltzuordnung: classic/cyber_neon, garden/jungle, starlight/space, paper/retro_pixel, dusk/volcano, lagoon/underwater. Godot 4.7.2 importierte die Bilder; fokussierte Maschinenwurm-/Hydra-Art-Regression: zunächst 31, danach 33 Testszenarien bestanden, jeweils 0 fehlgeschlagen; zusätzlich 12 Renderer-Frames über EnemyView ausgeführt. Die frühere Implementierung drehte die Kurven-PNG anhand der Rasterverbindungen; sie wurde später durch die expliziten Folgeaufträge BOSS-COMIC-03 und BOSS-COMIC-04 ersetzt. Alle importierten Weltbilder bleiben vorhanden. Bossmodell, Kollision, Raster, Phasen und Angriffe blieben unverändert. Nachtests am 13.11.2026: Boss-Art **34/0** mit 12 Renderer-Frames; Beat-Visuals plus Gegnerwarnungen **115/0** nach eng gekoppelten Korrekturen am Test-Recorder und Maschinenwurm-Testfixture. Der vollständige `run_tests.gd`-Lauf wurde manuell bei `test_sandbox_ui.gd` beendet, nachdem der Prozess rund 2,2 GB Speicher belegte; kein Gesamtergebnis. Runde 10/20 und menschliche Sichtprüfung bleiben offen. Quell-README und gefiltertes Manifest sind im Assetordner erhalten; maschinenspezifische absolute Quellpfade wurden aus der Manifestkopie entfernt. Die Quell-README erhebt keinen Exklusivitätsanspruch; eine separate Lizenzangabe liegt im Paket nicht vor.
- **Git-Ergebnis (13.11.2026):** Featurecommit `9ef329dbbe47045740c1b5d81dd6ee13aa02c0b9` auf `feature/boss-comic-art`; Mergecommit `17a93f3b5723e14dc68cbb9a9df82e1e0cddbe34` mit aktuellem `main`. Featurebranch und `main` gepusht; `git ls-remote` bestätigte für beide denselben SHA. Kein Pull Request erstellt.
- **GitHub Issue:** Keiner verknüpft.

### BOSS-COMIC-02 – Maschinenwurm-Kurven an Rasterzellen binden

- **Beschreibung:** Die vorhandenen Maschinenwurm-Grafiken entlang der `head_path`-Zellen fest zeichnen, Kurven an ihrer Eckzelle halten und nur Kopf/Schwanz über die vorhandene Bewegungszeit interpolieren. Bossmodell, Raster, Hitboxen, Angriffe, Phasen und Hydra unverändert lassen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; technische Umsetzung und automatisierte Prüfung durch Codex.
- **Status:** Blockiert.
- **Abschlusskriterien:** Jeder Pfad-Zellschritt erhält ein gleich grosses, unverzerrtes Kopf-, Gerade- oder Kurvenbild mit korrekter Ausrichtung. Kurven bleiben zellfest, bis der interpolierte Schwanz die Zelle verlassen hat. Kopf-/Schwanzinterpolation und bestehende Modell-/Kollisionsgeometrie sind regressionsgeprüft. Runde 10 sowie enge und aufeinanderfolgende Kurven sind visuell geprüft; menschliche Abnahme bleibt separat dokumentiert.
- **Tests / Probleme:** Diese Zwischenlösung wurde auf ausdrücklichen Nutzerauftrag am 11.11.2026 durch BOSS-COMIC-03 zurückgesetzt und ist nicht mehr der aktuelle Rendererstand. Der historische Testlauf vor dem Zurücksetzen bestand mit 34/0; keine native Runde 10 oder menschliche Sichtprüfung.
- **GitHub Issue:** Keiner verknüpft.

### BOSS-COMIC-03 – Bossdarstellung auf den ersten Grafikimport zurücksetzen

- **Beschreibung:** Nur spätere Kurvenänderungen am Maschinenwurm-Renderer rückgängig machen und die beim ersten Comic-Bossgrafikimport dokumentierte Darstellung mit sieben Segmentplatten und 126×126 px Zielgrösse wiederherstellen. Hydra und sonstige Funktionen unverändert lassen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; technische Umsetzung und automatisierte Prüfung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Der Maschinenwurm nutzt wieder sieben vorhandene Kopf-/Körper-/Kurven-/Schwanzgrafiken in seiner ursprünglichen 3×3-Darstellung und Importgrösse; keine zusätzlichen Kurven-/Pfadzellenlösungen oder Endpunkt-Tracks. Hydra, Bossmechanik, Raster/Kollision und andere Features unverändert. Fokussierte Regression besteht; manuelle Runde 10/20 wird separat als ausstehend dokumentiert.
- **Tests / Probleme:** Git enthält keinen Commit der Comic-Erstintegration; die Zuordnung und Grösse wurden über die Einträge BOSS-COMIC-01 in JOURNAL.md, TODO.md und godot/TESTING.md abgeglichen. Godot 4.7.2 Fokuslauf: **33 bestanden, 0 fehlgeschlagen, Exit 0**, einschliesslich 12 Renderer-Frames. Runde 10/20 nicht nativ ausgeführt.
- **GitHub Issue:** Keiner verknüpft.

### BOSS-COMIC-04 – Maschinenwurm-Röhre entlang des Bewegungspfads verbinden

- **Beschreibung:** Die inneren Maschinenwurm-Segmente als ein wiederholtes, texturiertes Rohr mit runden Gelenken entlang des vorhandenen `head_path` darstellen. Kopf- und Schwanzgrafik, 126-px-Grösse sowie sämtliche Raster-/Kollisions- und Bossmechaniken beibehalten; separate starre Kurven-PNG im Körper nicht mehr zeichnen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; technische Umsetzung und automatisierte Prüfung durch Codex.
- **Status:** In Bearbeitung.
- **Abschlusskriterien:** Eine wiederverwendete Line2D folgt den gerasterten Pfadpunkten mit gekachelter vorhandener Körpertextur, runden Übergängen und gleichmässig auf den Modellankern liegenden Gelenken. Kopf/Schwanz, visuelle Interpolation, 126-px-Zielgrösse, Kollisionen, Laserphase und Hydra bleiben erhalten. Fokussierte Regression besteht; manuelle Runde-10-Sichtprüfung wird separat als offen geführt.
- **Tests / Probleme:** Fokussierter Godot-Lauf `tests/run_boss_art_tests.gd`: **34 bestanden, 0 fehlgeschlagen, Exit 0**, darunter 12 Renderer-Frames. Native Runde 10, enge Wendungen und visuelle Beurteilung noch nicht ausgeführt.
- **GitHub Issue:** Keiner verknüpft.

### BOSS-COMIC-05 – Maschinenwurm-Rohrenden und Gelenke verfeinern

- **Beschreibung:** Die vorhandene Maschinenwurm-Röhre an Kopf und Schwanz bündig anschliessen, die Gelenke sichtbar über dem Rohr zeichnen und die Rasterkurven weich runden. Bossgrösse, Position, Spielmechanik, Raster und Kollision unverändert lassen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; technische Umsetzung und automatisierte Prüfung durch Codex.
- **Status:** Blockiert.
- **Abschlusskriterien:** Kopf-/Schwanzgrafik endet am Rohranschluss und folgt dem Endwinkel; Gelenkmitten aus bestehender Grafik sichtbar; Kurven ohne Knick bei gleichbleibender Rohrbreite; beide Rohrenden ohne abgeschnittene Fortsetzung; fokusierte Renderer-Regression besteht. Native Runde 10 mit Kurven in mehreren Richtungen und Sichtprüfung von Kollision/Laserphase separat dokumentiert.
- **Tests / Probleme:** Der Feinschliff wurde auf Nutzerauftrag zurückgesetzt, da das visuelle Ergebnis schlecht war. Der frühere BOSS-COMIC-05-Lauf mit **35/0** ist historisch; der wiederhergestellte BOSS-COMIC-04-Stand wurde erneut mit `tests/run_boss_art_tests.gd` geprüft: **34 bestanden, 0 fehlgeschlagen, Exit 0**, inklusive 12 Renderer-Frames. Native Runde 10 und Sichtprüfung von Kollision/Laserphase bleiben offen. Weitere Darstellungsänderungen benötigen einen neuen Teamauftrag.
- **GitHub Issue:** Keiner verknüpft.

## Sprint-Richtungen und Fähigkeitstasten – 09.11.2026

### INPUT-KEYS-01 – Sprint und bindbare Fähigkeitstasten

- **Beschreibung:** Sprint in allen vier Bewegungsrichtungen und durch Richtungswechsel in der vorhandenen Input-Queue gleich schnell halten. Für jede aktiv auslösbare Fähigkeit eine eigene Taste in den Einstellungen anbieten; Belegung über InputMap ausführen, dauerhaft in der bestehenden Einstellungsdatei speichern und im HUD dynamisch anzeigen. Bewegungstasten, Escape/Pause/Systemtasten und Doppelbelegungen schützen; Zurücksetzen anbieten.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; technische Umsetzung und automatisierte Prüfung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Sprintbewegung und drei gepufferte Richtungswechsel sind für alle Richtungen automatisiert geprüft; alle aktiven Fähigkeiten (Frostwelle, Zeitlupe, Schockwelle, Rückspulung, Jägerinstinkt, Doppelgänger, Graben und Sprint) besitzen eigene InputMap-Aktionen; bisherige Tasten bleiben Standardwerte; Speicherung, Laden, Konflikt-/Schutztastenablehnung, Abbrechen und Zurücksetzen sind geprüft; HUD zeigt gewählte Belegungen; README beschreibt die bisherigen Tasten als Standards und verweist auf die anpassbare Belegung.
- **Tests / Probleme:** Fokussierter Godot-Lauf über `tests/run_controls_tests.gd`: 114 bestanden, 0 fehlgeschlagen, Exit 0. Richtungsabhängige Sprintbedingung wurde im geprüften Bewegungs-/Inputcode nicht gefunden und liess sich im App-Modelltest nicht reproduzieren; die zuvor vorhandene Sandbox-Regression hatte nur eine Queue-Richtung abgedeckt. Im Sprint-Kollisionstest wurde die veraltete feste Position 23 durch den tatsächlichen Brettrand ersetzt. README-Tastenbeschreibungen wurden auf die Standardbelegung und die Einstellungen zum Umbelegen abgeglichen; `git diff --check` ist erfolgreich. Native manuelle Eingabe- und Neustartabnahme bleibt INPUT-KEYS-02.
- **Git-Ergebnis:** Featurecommit `5b56557a87b48ed53ec1ca754a18bd870f60b8d4` wurde auf `feature/input-keybindings` gepusht und per Fast-Forward in `main` zusammengeführt und gepusht.
- **GitHub Issue:** Keiner verknüpft.

### INPUT-KEYS-02 – Tastenbelegung und Sprint nativ abnehmen

- **Beschreibung:** Die neue Eingabe mit echter Tastatur im Sandbox-Modus prüfen: Sprint nach links, rechts, oben und unten sowie beim Richtungswechsel mit bis zu drei Queue-Befehlen; eine aktive Fähigkeit neu belegen und im Spiel auslösen; Neustart und gespeicherte Zuordnung prüfen; Doppeleingabe und geschützte Bewegungs-/Pause-/Escape-Tasten ablehnen lassen; Standardbelegung wiederherstellen und HUD-Tastenanzeige kontrollieren.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; gemeinsame menschliche Prüfung durch Robin und Silvan gemäss bestehender Vereinbarung.
- **Status:** Bereit.
- **Abschlusskriterien:** Tatsächliche manuelle Eingabe und Neustartprüfung auf einem Teamgerät ausführen; Datum, Prüfer, konkrete Resultate und allfällige Reproduktion dokumentieren. Keine menschliche Abnahme vorwegnehmen.
- **Tests / Probleme:** Automatisierte Sandbox-/App-Tests simulieren Tastaturereignisse und prüfen Persistenz sowie Konfliktregeln. Echte Maus-/Tastaturbedienung und menschliche Sichtprüfung wurden nicht ausgeführt.
- **GitHub Issue:** Keiner verknüpft.

## Bossgrössen und Comic-Schwanzvorschau – 06.11.2026

### BOSS-VIS-01 – Bossraster und Darstellung vergrössern

- **Beschreibung:** Die Maschinenwurm-Hüllen auf ihr vorhandenes 3×3-Raster skalieren und die Chaos-Hydra mit dazu passendem Raster/Art vergrössern. Hydra-Spawns müssen die vollständige neue Silhouette berücksichtigen; Boss-HP, Angriffsmuster und Timings bleiben unverändert.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; technische Umsetzung und Prüfung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Maschinenwurm-Rendering deckt exakt die 3×3-Zellen ab; Hydra-Hüllen und Raster stimmen überein; Normal-/Extrem-Spawns bleiben vollständig im Feld und frei von Schlange/Überlappungen; Bossangriffe und bestehende Modellwerte bestehen ihre Regressionen.
- **Tests / Probleme:** Godot-4.7.2-Fokuslauf: Maschinenwurm-Modell 27/0, Boss-App 17/0, Maschinenwurm-Art 13/0, Hydra-Modell 34/0, Hydra-App 24/0 und Hydra-Art 15/0. Hydra-Core neu 6×6 (Extrem 7×6), Köpfe weiterhin 2×2; vollständige Spawnbegrenzung dynamisch aus allen Teilflächen berechnet. Native manuelle Spielrunde bleibt BOSS-VIS-02.
- **GitHub Issue:** Keiner verknüpft.

### BOSS-VIS-02 – Runde 10 und 20 nativ prüfen

- **Beschreibung:** Maschinenwurm und Chaos-Hydra in einer laufenden Spielansicht starten. Sichtgrösse, Angriffe, Feldränder, Kollision, Spawnwarnungen sowie normales Schlangenwachstum beurteilen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; gemeinsame menschliche Prüfung durch Robin und Silvan gemäss bestehender Vereinbarung.
- **Status:** Bereit.
- **Abschlusskriterien:** Beide Runden tatsächlich im Spiel starten und die genannten Punkte prüfen; konkrete Befunde, Datum und allfällige Reproduktion dokumentieren.
- **Tests / Probleme:** Automatisierte Modell-, App- und Art-Regressionen bestanden. Keine interaktive Runde oder native Sichtprüfung in diesem Auftrag ausgeführt.
- **GitHub Issue:** Keiner verknüpft.

### SKIN-PNG-04 – Comic-Schwanz in der Vorschau ausrichten

- **Beschreibung:** Die Schwanzspitze der sechs gelieferten Comic-Skins in der Skinvorschau zum Körper ausrichten. Prüfen, ob derselbe Richtungsfehler im Spiel vorkommt; Kopf, Körpersegmente und Kollisionsregeln unverändert lassen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; technische Umsetzung und Prüfung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Vorschau verwendet die Richtung vom Schwanz zum Körper; Connectorrotation für alle sechs Comic-Manifeste geprüft; Spielrichtung separat geprüft; keine Änderung an Kopf, geraden Segmenten oder Kollision.
- **Tests / Probleme:** Der neue Manifest-/Richtungscheck für alle sechs Comic-Skins und der Vergleich mit der In-Game-Richtung bestanden. Im umfassenderen Skinlauf blieben sieben andere Assertions zu Full-Board-Motiven und unveränderter Boardgrösse fehlgeschlagen; diese Bereiche wurden hier nicht geändert.
- **GitHub Issue:** Keiner verknüpft.

## Vollständige Comic-UI-Integration – 06.11.2026

### GIT-31 – Comic-UI-Integration veröffentlichen

- **Beschreibung:** Den vom Nutzer ausdrücklich freigegebenen Comic-UI-Stand mit separatem Featurecommit veröffentlichen, nach `origin` pushen und in `main` zusammenführen. Keine weiteren Produktänderungen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; Git-Ausführung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Ausschliesslich geprüfte Projektdateien einschliesslich Comic-Assets enthalten; Commit mit korrekter bekannter Autorenidentität und Copilot-Coauthor-Trailer; Featurebranch-Push erfolgreich; Änderungen per Fast-Forward in `main` gemergt und nach GitHub gepusht; Journalergebnis dokumentiert.
- **Tests / Probleme:** Vorhandener Comic-UI-Fokus 1’595/0, sechs native 1920×1080-Ansichten und `git diff --check` erfolgreich. 141 als geändert markierte bestehende Importdateien hatten keinen inhaltlichen Diff; sie wurden beim Staging normalisiert, nicht als separate Produktänderungen committet. Kein Pull Request erstellt: die verfügbaren GitHub-Werkzeuge konnten PRs nur lesen; der Nutzerauftrag autorisierte den direkten Fast-Forward-Merge.
- **GitHub Issue:** Keiner verknüpft.

**Git-Ergebnis 06.11.2026:** Commit `7a1d0a13151182a78dfef3d855fbd1cf8b5d0561` (`feat(ui): integrate comic UI asset pack`) auf `feature/comic-ui-v2` gepusht, lokal per Fast-Forward in `main` gemergt und `main` nach `origin` gepusht. Ergebnisnachtrag in JOURNAL.md folgt als separater Dokumentationscommit.

### COMIC-UI-01 – Comic-UI-v2 integrieren und technisch prüfen

- **Beschreibung:** Das gelieferte Comic-UI-Paket vollständig in die bestehenden Godot-Ansichten einbinden. Dynamische Bedienung, Shop, sieben Fähigkeitsslots, Äpfel und vorhandene Effekte erhalten; keine Änderung an Spielregeln, Menüstruktur, 13 Hintergründen oder dem 40×20-Spielfeld.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; technische Umsetzung und Prüfung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Alle 139 Manifestgrafiken und neun Effektreihen eingebunden; alle 22 Power-up-Icons resourcebasiert im Shop sichtbar; alle fünf Seltenheitsrahmen nutzbar; Menüs und HUD nativ gerendert und betrachtet; Layout/Bedienaktionen durch gezielte UI-, Shop-, Einstellungs-, Sandbox- und Fähigkeitsprüfungen abgedeckt; Assetzuordnung und Testgrenzen dokumentiert. Menschliche Zielgeräteabnahme separat offen.
- **Tests / Probleme:** Comic-UI-Fokus 1’595 bestanden, 0 fehlgeschlagen, Exit 0; enthält Manifest-/Hash-/Import-/Nine-Patch-Prüfungen und Einzelanzeige aller 22 Shop-Icons. Sechs native Godot-Aufnahmen in 1920×1080 (Hauptmenü, Einstellungen, Grafik, Audio, Shop und Roguelike-HUD) geprüft; Shop/HUD zeigen echte UI-Controls und Icons, mit isoliertem Testguthaben und deterministischem Angebot. Zu geringer Kontrast der hervorgehobenen Primäraktionen in Hauptmenü/Shop gefunden, auf lesbare helle Textfarbe korrigiert und automatisiert abgesichert. Absichtliche SQLite-/ConfigFile-Negativfixtures erzeugen erwartete Diagnosen. Keine fehlenden Manifestassets festgestellt. Vollständige Gesamtsuite, Ultrawide-/DPI-Abnahme und menschliche Spielrunde nicht ausgeführt.
- **GitHub Issue:** Keiner verknüpft.

### COMIC-UI-02 – Comic-UI auf Teamgeräten menschlich abnehmen

- **Beschreibung:** Die integrierten Ansichten auf den tatsächlich verwendeten Monitoren und DPI-Einstellungen prüfen. Menünavigation, Hover/Fokus/Disabled-Zustände, Einstellungen, Shop, Pause/Neustart und laufenden HUD-Einsatz beurteilen; Befunde und Reproduktionen festhalten.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; gemeinsame Prüfung durch Robin und Silvan gemäss bestehender Vereinbarung.
- **Status:** Bereit.
- **Abschlusskriterien:** Prüfer, tatsächliches Datum und Gerät/Fenstergrösse soweit bekannt festhalten; konkrete Bedien- und Darstellungsbefunde inklusive allfälliger Probleme dokumentieren. Keine technische oder menschliche Freigabe vorwegnehmen.
- **Tests / Probleme:** Codex hat sechs native 1920×1080-Captures betrachtet und automatisierte UI-/Shoptests ausgeführt. Menschliche Prüfung, physische Zielgeräte, andere Auflösungen/DPI und eine echte manuelle Spielrunde bleiben offen.
- **GitHub Issue:** Keiner verknüpft.

## Gelieferte PNG-Comic-Schlangensprites – 04.11.2026

### SKIN-PNG-01 – Sechs Vogelperspektiv-PNG-Skins integrieren

- **Beschreibung:** Die vom Nutzer gelieferte Sprite-Serie für Ruinen/Retro, Neon City/Cyber, Dschungel, Vulkan, Unterwasser und Weltraum als sechs neue, separat gespeicherte Skin-IDs integrieren. Transparenz, Manifest-Pivots/Anschlüsse, grosse/mittlere/kleine Körperteile, Kurven und zwei Taper-Übergänge verwenden. Alle alten Skin-IDs und Agent-Bs Shop-/Portaländerungen erhalten.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; Codex-Implementierung und technische Prüfung.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Original-PNGs/Hashes unverändert; alle sechs IDs auswählbar/persistiert und unabhängig von sechs Welten; vier Kurvenrichtungen, kurze/lange Schwanz-Taper, Interpolation, Modi und Effekte geprüft; keine Änderung von Gameplay/Raster/Kollision/Highscores. Import, Screenshots und tatsächliche Testresultate dokumentiert. Vollständige Regression oder deren konkrete Blockade festhalten.
- **Tests / Probleme:** Finale 25/0 Skin-Domainprüfungen und 43/0 Main-App-Prüfungen; isolierte bestehende Suiten `test_advanced_enemies.gd`31/0, `test_advanced_enemy_app.gd`30/0 und `test_extended_powerups_app.gd`15/0. Native Main-Captures: 6 kurze + 6 100-Teil-Ansichten, 6 Shield-/Portal-/Phoenix-Overlays und ein Cyber-200-Teil-Fall; separate Testszene zeigt alle acht Formen. Vollständiger `run_tests.gd`-Lauf wurde versucht, blieb nach mehr als fünf Minuten beim bestehenden `test_advanced_enemy_app.gd` ohne Abschlussmarker stehen und wurde nur als eigener Testprozess beendet; kein Gesamtsuite-Erfolg behauptet. Bekannte absichtliche SQL-/Config-Negativdiagnosen nicht als Fehler der PNG-Integration gewertet.
- **GitHub Issue:** Keiner verknüpft.

### SKIN-PNG-02 – Sichtprüfung auf Zielgeräten

- **Beschreibung:** Alpha-Anschlüsse, vier Kurven, kurze/lange Taper und Texturfilterung auf den tatsächlichen Teammonitoren/DPI beurteilen; alle sechs Welten und Power-up-Overlays mit längeren bewegten Durchläufen prüfen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **Status:** Bereit.
- **Abschlusskriterien:** Tatsächlich ausführende Person, Datum, Fenster-/DPI-/Monitorinformationen soweit bekannt sowie konkrete visuelle Befunde und Reproduktionen dokumentiert.
- **Tests / Probleme:** Codex hat native Godot-Aufnahmen erstellt und betrachtet. Menschliche Prüfung auf Zielgeräten, echte längere Eingabe-/Wachstumsdurchläufe und subjektive Nahtbewertung sind nicht erfolgt.
- **GitHub Issue:** Keiner verknüpft.

### SKIN-PNG-03 – Kurven-PNGs durch dynamische Verbinder ersetzen

- **Beschreibung:** Auf Folgeauftrag Kurven-PNGs aus dem aktiven Renderer entfernen. Gerade Körperplatten, Kopf, Schwanz, feste Spriteabstände/-grössen, Gameplay und Portalverhalten erhalten; nur Kurven mit vorallokierten, interpolierten Bézier-Verbindern unter den vorhandenen Sprites füllen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; Codex-Implementierung und gezielte technische Prüfung.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Kurven-PNGs werden nicht geladen oder gezeichnet; unveränderte Geradeaus-Transforms, dynamische 90°-/S-/U-/Mehrfachkurven, Tail-Anschluss, Wachstum/Taper, Interpolation und Portaltrennung geprüft. Keine Spielmechanik oder anderen Designbereiche geändert. Native Hauptszene und Power-up-Layer geprüft; Ergebnisse und Grenzen dokumentiert.
- **Tests / Probleme:** Fokussierter Themenskin-Runner28/0; Power-up-/Shop-/Regel-/Control-Effects-Fokus99/0; Comic-App-Fokus43/0. Sechs native Skin-Testbilder, 19 Main-Captures und fünf Main-Interpolationsansichten auf 1280×720. Erwartete SQL-/Config-Negativdiagnosen im App-Fokus; keine fehlerhaften Assertions. Kein vollständiger Gesamtlauf und keine FPS-Messung.
- **GitHub Issue:** Keiner verknüpft.

### GIT-30 – PNG-Comicstand veröffentlichen

- **Beschreibung:** Auf ausdrücklichen Nutzerauftrag den aktuellen Comic-PNG-Skin- und dynamischen Kurvenstand committen, pushen und per Pull Request in `main` mergen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; Git-Ausführung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Featurecommit gepusht, PR mergebar geprüft und gemergt, lokales `main` mit `origin/main` synchron, Abschluss in JOURNAL/TODO dokumentiert.
- **Tests / Probleme:** Vorhandene fokussierte Nachweise übernommen: Comic28/0, Power-ups/Regeln99/0, Comic-App43/0; keine zusätzlichen Tests für den Git-Auftrag. GitHub meldete keine Commitstatuschecks oder Check-Runs.
- **GitHub Issue:** Keiner verknüpft.

**Git-Ergebnis 04.11.2026:** Featurecommit `bb3d1c6`, [PR #33](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/33) erfolgreich per normalem Mergecommit `084bcf2` in `main` übernommen. Push und lokaler Fast-forward erfolgreich; Arbeitsbaum nach dem Merge sauber. Keine CI-Checks gemeldet.

## Wandportal ohne Rundennachfüllung – 03.11.2026

### BAL-03 – Verbleibende Portalladungen über Runden erhalten

- **Beschreibung:** Ausdrückliche Folgekorrektur: kein automatisches Auffüllen beim Rundenwechsel. Endliche Restladungen bleiben erhalten; vier Stufen, Kauf-/Upgradeverhalten, Stufe4 unbegrenzt und Preise unverändert.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Umsetzung und Prüfungen.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Verbrauchte und teilweise verbrauchte Ladungen bleiben über Runden und Shop-Checkpoints erhalten; aktuelle Beschreibung/HUD konsistent, Stufe4 weiter unbegrenzt.
- **Tests / Probleme:**1504/0 im gezielten Headless-Lauf, Exit0: neue Ladungserwartung, teilweise verbrauchte Checkpoints und echter Main-Rundenwechsel, bestehende Kauf-/Portal-/Shopregression. Kein vollständiger oder nativer erneuter Grafik-/Hardwaretest. Eingeschränkter Zertifikatsspeicher meldet weiterhin eine Umgebungsdiagnose.
- **GitHub Issue:** Keiner verknüpft.

### GIT-29 – Wandportal-Korrektur veröffentlichen

- **Beschreibung:** Auf ausdrücklichen Nutzerauftrag den geprüften BAL-03-Stand committen, pushen und per Pull Request in `main` mergen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Git-Ausführung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Featurecommit auf eigenem Branch, Push erfolgreich, PR geprüft und gemergt, lokales `main` mit `origin/main` synchron und Arbeitsbaum sauber; tatsächliches Ergebnis dokumentiert.
- **Tests / Probleme:** Vorhandener gezielter BAL-03-Nachweis 1504/0, Exit0; keine zusätzlichen Tests für den Veröffentlichungsauftrag. PR #32 mergebar geprüft und erfolgreich gemergt; lokales `main` per Fast-forward mit `origin/main` synchron, Arbeitsbaum sauber. Keine CI-Checks als erfolgreich behauptet.
- **GitHub Issue:** Keiner verknüpft.



## Shop, Wandportal und Gegnerbalance – 03.11.2026

### BAL-01 – Sechs beauftragte Anpassungen integrieren und prüfen

- **Beschreibung:** Shopstart 0,5 s zentral sperren; Wandportal vier Stufen mit Rundennachfüllung und Legacy-Migration; ein Standard-Gratisreroll und zusätzliche Würfelrerolls; zentrale 85-%-Preise samt Rundenskalierung; Gegner-/Projektil-/Bosstempo um10/5/5 % reduzieren; quadratischen2×2-Verfolger mit gleich schneller diagonaler Verfolgung integrieren.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; Codex-Implementierung und technische Tests.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Neue Regeln und Speicherkompatibilität automatisiert nachgewiesen; tatsächliche Main-Shopübergänge sowie sechs Designs prüfen; keine anderen Mechaniken verändern. Ergebnisse und manuelle Grenzen dokumentieren; keine Git-Veröffentlichung.
- **Tests / Probleme:** Finale1475 neue Shop-/Portal-/Migrations-/Preis-/Verfolgerprüfungen im Fokus4714/0; Domänen1698/0. Gesamtlauf6463/60 in88 Suiten: alte Testannahmen korrigiert und alle betroffenen Fälle gezielt nachgeprüft; kein erneut komplett grüner Gesamtlauf behauptet. Zusätzliche App-Prüfung: Portal-/Fähigkeitsdarstellung22+8 erfolgreich, Graben nach Stufe4-Fixture bis auf anschliessend gezielt korrigierten Preisfall erfolgreich. Verbliebene Hook-/Schattenfälle zuletzt2/0. Originale579 Pfade und144 geschützte Hashes geprüft. Native Grafik-/Eingabeprüfung unter BAL-02 offen, OPT-05 bleibt bestehen. Details in godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### BAL-02 – Native Sicht-/Eingabeprüfung auf Zielgerät

- **Beschreibung:** Deaktivierten Shopbutton mit realen Maus-/Tastatur-/Controllerereignissen, gehaltenen Tasten, geladene Shops und alle sechs kompakten Verfolgermotive nativ beurteilen. Headless-Main-/Signalkontrollen und Geometrieprüfungen ersetzen dies nicht vollständig.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **Status:** Blockiert.
- **Abschlusskriterien:** Erneuerte Anmeldung erlaubt nativen Prüflauf; tatsächliche Ergebnisse und verbleibende menschliche Balancebeurteilung dokumentieren.
- **Tests / Probleme:** Automatische Freigabeprüfung konnte wegen widerrufenem Anmeldetoken nicht abgeschlossen werden; nativer Test wurde nicht gestartet. Nutzer wählte anschliessend ausdrücklich «Vorerst nur lokal weiterarbeiten».
- **GitHub Issue:** Keiner verknüpft.

### GIT-28 – Freigegebenen Shop-/Balancestand veröffentlichen

- **Beschreibung:** Nutzerauftrag «commit push and merge» liegt vor und gilt als allgemeine menschliche Freigabe gemäss AGENTS. Anschliessend ausdrücklich vorerst nur lokal weiterarbeiten; Veröffentlichung bis zur erneuten Freigabe zur Fortsetzung zurückgestellt.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; spätere Git-Ausführung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Nach Aufhebung der lokalen Beschränkung Commit/Push/PR-Merge durchführen, main synchronisieren und Ergebnis dokumentieren.
- **Tests / Probleme:** Kein Commit, Push oder Merge für BAL-01 durchgeführt. Git-Aktionen seit der fehlgeschlagenen automatischen Anmeldung nicht versucht; keine erfolgreiche erneute Anmeldung gemeldet.
- **GitHub Issue:** Keiner verknüpft.

**Erneute Freigabe03.11.2026:** Nutzer beauftragt erneut «commit, push and merge» und hebt damit die vorläufige lokale Beschränkung für diese Git-Aktionen auf. Vorhandene Testnachweise werden übernommen; BAL-02/OPT-05 bleiben separat offen.

**Git-Ergebnis03.11.2026:** Featurecommit `3bccc15`, [PR #31](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/31) erfolgreich per Mergecommit `9635cb7` in main übernommen. Lokales main synchronisiert, Feature-/Merge-Bäume identisch und Arbeitsverzeichnis vor diesem Abschlussnachtrag sauber. Keine Remote-Commitstatuschecks gemeldet. Abschlussnotiz separat committed/gepusht.

## Git-Veröffentlichung – 03.11.2026

### GIT-27 – Musik-Synchronisation und Laufzeitoptimierung veröffentlichen

- **Beschreibung:** Vom Nutzer mit «commit push and merge» freigegebenen Stand committen, pushen und in main mergen; Codex führt die Git-Aktionen aus.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Featurecommit und PR gemergt, lokales main synchron und Git-Status sauber; Ergebnis dokumentiert.
- **Tests / Probleme:** Vorhandene Nachweise übernommen: Gesamtsuite4518/0, finaler Fokus2719/0, nativer Lebensdauerlauf248/0 und Lastvergleich je61/0. Keine neuen umfangreichen Tests. OPT-05 Shutdownhinweise und spezifische menschliche Hör-/Langzeitprüfungen bleiben offen.
- **GitHub Issue:** Keiner verknüpft.

**Git-Ergebnis:** Featurecommit `c1dd97b`, [PR #30](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/30) mit Mergecommit `1047bd3` in main übernommen; lokales main per Fast-forward synchronisiert, Feature-/Merge-Bäume identisch. Keine Remote-Commitstatuschecks gemeldet. Abschlussdokumentation separat veröffentlicht.

## Umfassende Laufzeitoptimierung – 03.11.2026

### OPT-01 – Profilieren und Ausgangsstand sichern

- **Beschreibung:** Aktuellen Stand inklusive uncommittierter Beat-Arbeit sichern; fünfzehn Lastszenarien mit echten Main-/Audio-/Renderpfaden, festen Seeds und isolierten Testdateien messen. CPU-Teilkosten, Frametimes, Renderzeit, Speicher und Nodes erfassen.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; Codex-Analyse/Messungen.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Messbarer Ausgangsstand, konkrete priorisierte Engpässe und dokumentierte Messgrenzen; bisherige Änderungen erhalten.
- **Tests / Probleme:** Finales unmittelbar aufeinanderfolgendes Vorher-/Nachherpaar mit je61/0 über15 Fälle, identische Modelle/Zwischenverläufe. CPU-/Render-/Speicherdaten und Grenzen im Performancebericht/JSON;567 Eingangspfade gesichert.
- **GitHub Issue:** Keiner verknüpft.

### OPT-02 – Nachgewiesene Render- und UI-Kosten reduzieren

- **Beschreibung:** Vermeidbare Snapshotkopien, wiederholte Darstellungsberechnungen und UI-Arbeit gezielt verringern; Qualität, Bewegung, Beat und Grafikeinstellungen erhalten.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; Codex-Umsetzung.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Messbare Verbesserung, gleiche Geometrie/aktive Effekte, keine verzögerten Anzeigen; gezielte Regression erfolgreich.
- **Tests / Probleme:** Gleiche Darstellung durch144/0 Geometrievergleiche, vorhandene Warn-/Bewegungs-/Beatprüfungen und native Bilder abgesichert. Warnbündelversuch mangels belegtem Zusatznutzen verworfen. Frischer Fokus2719/0 nach letzter reiner Hydra-Blattkorrektur.
- **GitHub Issue:** Keiner verknüpft.

### OPT-03 – Simulation, Fähigkeiten, Gegner und Ressourcen prüfen

- **Beschreibung:** Bewegungs-/Kollisions-/Status-/Angriffsgrenzen ohne Balancingänderung effizienter abfragen. Audio-Pool, Verlaufsgrenzen, Speicherung und Objektlebensdauer untersuchen; nur belegte Engpässe ändern.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; Codex-Umsetzung.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Eingaben, Portal/Graben/Rückspulung/Sprint/Extrem, Gegner-/Bosszeiten und Soggrenze20 erhalten; Audioassets, persönliche Daten und Runformat geschützt.
- **Tests / Probleme:** Gesamtsuite4518/0, genaue1280 Zeitgrenzenvergleiche aller20 Gegnerfamilien sowie Körper-/Portal-/Statusprüfungen. AudioManager/45 Audiodateien, Balancingressourcen, Eingaberouter, Speichermodelle und persönliche Daten unverändert.
- **GitHub Issue:** Keiner verknüpft.

### OPT-04 – Regression, Lastvergleich und Lebensdauer dokumentieren

- **Beschreibung:** Gezielte Tests, verfügbare Gesamtsuite, fünfzehn native Szenarien vorher/nachher und wiederholte Rundentransitionen prüfen. Wirkungslose/fehlerhafte Optimierungen zurücknehmen; verbleibende Engpässe dokumentieren.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; Codex-Prüfungen/Dokumentation.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Kein bekannter funktionaler Rückschritt; tatsächliche Messwerte/Fehler/Grenzen dokumentiert, TODO/JOURNAL aktuell. Keine Git-Veröffentlichung.
- **Tests / Probleme:** Finale native248/0 über182,878s/3171 Frames/100 Sandboxwechsel, fünf normale Runden mit Shop-Tweens,20 Checkpoints/Laden und Classic-Steuerung. Konstante45 Menünodes/170 Ressourcen/0 Orphans, freigegebene Rundeneffekte. Full-Shutdownhinweise bleiben separat OPT-05 offen; keine menschliche Langzeit-/Gerätegarantie.
- **GitHub Issue:** Keiner verknüpft.


**Abschlussnachweis OPT-01 bis OPT-04:** Gesamtsuite4518/0 in87 Suiten, nach letzter reiner Hydra-Grafikkorrektur frischer Fokus2719/0 und native248/0 über100 Sandboxwechsel/fünf normale Runden; finale15 Lastszenarien je61/0 mit exakt gleichen Modellen/Zwischenverläufen. Ausführliche Messwerte, frühere verworfene Läufe, offene Shutdown-/Dateisystembeobachtung und Testgrenzen in [godot/PERFORMANCE.md](godot/PERFORMANCE.md). Keine Git-Aktionen. Frühere Fehlversuche und deren Nachprüfungen sind im Journal/Testbericht erhalten.

### OPT-05 – Testprozess-Shutdownreferenzen isolieren

- **Beschreibung:** Vollständiger Headless-Lauf meldet am Ende10 ObjectDB-/6 Ressourcen-/PagedAllocator-Hinweise, frühere Läufe teils7/4. Neue Fokussuite/nativer Ressourcenlauf separat ohne laufenden Nodeanstieg; Ursprung der Abschlussreferenzen nicht isoliert.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **Status:** Geplant.
- **Abschlusskriterien:** Ursprüngliche/zusätzliche Referenzen isoliert zugeordnet; Produktions- und Testbereinigung unterscheiden, keine pauschale Freigabe lebender Ressourcen.
- **Tests / Probleme:**4518 Assertions erfolgreich, aber Hinweise bleiben ausdrücklich offen. Nächster technischer Schritt: gezielte Aufteilung/verbose-Ressourcenausgabe der vollständigen Testfolge. Keine neue Funktion beschlossen.
- **Stand 02.12.2026:** Für den Spielstart (`--quit-after 300`) belegt: `--verbose` nennt genau die laufende Menümusik (`menu.ogg`: AudioStreamOggVorbis, OggPacketSequence und zwei Wiedergabeobjekte). Tritt nur auf, wenn die Engine hart beendet, bevor der Mixer gestoppte Stimmen freigibt; der reguläre Beenden-Pfad wartet dafür mit `finish_playback()`. Kein Produktionsleck nachgewiesen, nichts geändert. Hinweise der Gesamtsuite selbst nicht einzeln zugeordnet; Status bleibt Geplant.
- **GitHub Issue:** Keiner verknüpft.

### OPT-06 – Gegner-Zeitgrenze mit Statikfeld korrigieren

- **Beschreibung:** `next_update_boundary()`/`next_effect_boundary()` im Gegnerdirektor ignorierten die Statikfeld-Verlangsamung, die `_countdown` anwendet. Die Simulationsschritte schrumpften dadurch geometrisch; ein Frame lief bis zu ~17-mal durch alle Gegner (Logikspitzen 72–88 ms). Korrektur nur für normale Gegner, Bosse unverändert.
- **Priorität / zuständige Person:** Hoch / Nicht zugeordnet; Claude-Code-Messung und -Umsetzung.
- **Status:** Implementiert, aber ungetestet (menschliche Spielprüfung mit Statikfeld offen).
- **Abschlusskriterien:** Logik-p99 passive Kombination ≥ 5 % besser ohne Regression (erfüllt: 80,5 → 23,8 ms; Beat 82,8 → 19,9 ms); Modelle identisch bis auf vom Nutzer freigegebene Restzeitabweichungen < 1 ns (erfüllt); `test_director_boundary.gd` 2/0, auf HEAD 1/2 (erfüllt).
- **Offen:** Bosse mit Statikfeld (eigene Uhren) nicht geprüft; Projektilszene (Frame-p99 59–64 ms, `enemy_view._synchronize_motion`) und Wurm-Fluchtwegsuche bleiben teuer.
- **GitHub Issue:** Keiner verknüpft.

## Musik und visuelle Akzente synchronisieren – 02.–03.11.2026

### SYNC-01 – Zentralen audiopositionsbasierten Beat und Pegel anbinden

- **Beschreibung:** Exakte BPM-/Takt-/Offsetdaten der zehn bestehenden Stücke verwenden; tatsächliche Wiedergabeposition mit Mix-/Ausgabelatenzkorrektur, Loop-/Seek-/Pause-/Crossfadebehandlung statt eigenem Rhythmustimer. Crunch/Gold +3 dB, UI-Auswahl/Bestätigung −6 dB, Kasse/sonstige SFX unverändert.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Umsetzung/Prüfungen.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Alle zehn Tempi/Loops stimmen; über Minuten kein aufsummierter Drift; Mute stoppt interne Beatquelle nicht; Originaldateien/Busregler unverändert und Aktionssounds ohne Beatverzögerung.
- **Tests / Probleme:** Beat363/0 und native26/0, Exit0; 180,015 s mit10.799 Positionsabfragen und alle zehn echten Dateiloops geprüft. Maximale Abfragedifferenz zur unmittelbar danach gelesenen korrigierten Hardwareposition11,671 ms, keine akustische End-to-End-Latenzmessung. Alle45 WAV/OGG-Dateien laut SHA-256 unverändert. Gesamtsuite2701/0; Details/Grenzen in godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### SYNC-02 – Zurückhaltende Renderakzente und gespeicherten Schalter ergänzen

- **Beschreibung:** Feuerschweif, statisches Feld, schwarzes Loch, kosmisches Leuchten, Schild und Bossleuchten über eine gemeinsame Beatphase akzentuieren. Sechs Welten, Menü und Shop erhalten dezente Stilvarianten; Grafiktoggle persistent. Keine Gameplayänderung.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Darstellung/UI.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Feuer heller/grösser mit stärkerer Eins; natürliche Bewegung dazwischen; keine zusätzlichen Flammenvertices/Partikelnode-Timer, dichte Felder abgeschwächt; vorhandene Grafikschalter/Pause beachten; Spielfeld nicht mit Hintergrundimpulsen übermalen.
- **Tests / Probleme:** Visuell83 und Settings37 im erfolgreichen Gesamt-/Fokuslauf; native visuelle25, Grafik-/Shopbedienung6 und tatsächliche Main-Szene15, jeweils0 Fehler/Exit0. Vertex-/Drawzahlen bei1/60/480 Flammen, zwölf Boss-/Weltkombinationen und unveränderte Bossgeometrie geprüft. Native Bilder von sechs Welten, Menü/Shop, Feuer und Hydra betrachtet. Menschliche Rhythmus-/Mischungsbeurteilung bleibt separat SYNC-04.
- **GitHub Issue:** Keiner verknüpft.

### SYNC-03 – Gesamteinbindung und begrenzte Last prüfen

- **Beschreibung:** Genau eine Beatabfrage pro Mainframe verteilen; Pause/Resume, Sandbox, alle Modi, Tempo/Gameplay und Preference prüfen. Vollständige Tests und gepaarten nativen Lastvergleich dokumentieren.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Integration/Tests.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Keine Änderung von Feuerdauer, Betäubung, Kollision, Geschwindigkeiten, Guthaben oder Queue; keine auffällige gemessene Lastverschlechterung im begrenzten Vergleich. Tatsächliche Methoden/Fehler/Grenzen dokumentieren.
- **Tests / Probleme:** Fokus689/0 und Gesamtsuite2701/0, Exit0. Letzte gezielte Nachprüfung90/0 (Main48, Settings37, Environment5) nach Unterbindung verdeckter Welt-Redraws;500 Dispatches mit fixer Nodezahl/unveränderten Modellen. Native HEAD-/Neu-Lastproben je7/0 bei120/400 Segmenten: identische Modelle und63 Nodes, p95 neu57,200/69,624 ms gegenüber62,675/75,619 ms. Mediane schwanken leicht; Einzelpaar ohne allgemeine FPS-Garantie. Absichtliche Negativdiagnosen und bekannte Gesamtsuite-Shutdownhinweise unverändert, keine fehlgeschlagenen Assertions. Details in godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### SYNC-04 – Menschliche Rhythmus-/Mischungsbeurteilung auf Zielgeräten

- **Beschreibung:** Subtilität, musikalisches Zusammenwirken, Crunch-/Menülautstärken und tatsächliche Geräte-/Ausgabelatenz im echten Run beurteilen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **Status:** Geplant.
- **Abschlusskriterien:** Konkrete Rückmeldung mit Geräten/Methoden nur soweit tatsächlich genannt dokumentieren.
- **Tests / Probleme:** Keine menschliche Abnahme oder eigene akustische Hörprüfung für diesen Folgeauftrag bekannt; native digitale Wiedergabe/Bilder ersetzen dies nicht. Keine allgemeine FPS-/Bluetooth-Latenzgarantie. Keine Git-Veröffentlichung beauftragt oder durchgeführt.
- **GitHub Issue:** Keiner verknüpft.


## Git-Veröffentlichung Biss, Kasse und Todessound – 02.11.2026

### GIT-26 – Freigegebene Soundüberarbeitung veröffentlichen

- **Beschreibung:** Nutzerauftrag «commit push and merge» für aktuellen AUDIO-06/AUDIO-07-Stand ausführen; allgemeine menschliche Freigabe gemäss AGENTS.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Git-Ausführung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Commit, Push, normaler PR-Merge nach main, sauberer synchroner Git-Stand. CC0-Quellen/Nachweise und fertige Sounds enthalten; keine lokalen Bibliotheken, Caches oder Prüfartefakte veröffentlichen.
- **Tests / Probleme:** Vorhandener letzter Fokus212/0 und native12/0, davor Todes-/Schutzfokus260/0 und native10/0, Exit0. Keine neuen umfangreichen Tests. git diff --check erfolgreich; Remote-main gleich Basisd4f3b20. Erneut fehlenden Index aus geprüftem HEAD-identischem index7 wiederhergestellt, Arbeitsdateien unverändert; Ursache unbekannt. Konkrete menschliche Hörmethoden/Geräte nicht genannt.
- **GitHub Issue:** Keiner verknüpft.


- **Ergebnis:** Commitfdc98844089d10f36575e1f318ba53950b2e8560 mit26 freigegebenen Dateien gepusht; [PR #29](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/29) normal gemergt zu4abe13f758e0f2f8b510b868bb1e08125d1f4829. Lokaler main per Fast-forward synchronisiert; Mergebaum identisch zum Featurecommit, Arbeitsbaum vor Ergebnisnachtrag sauber. Keine Commitstatus-Einträge gemeldet; kein CI-Erfolg behauptet. Reiner Ergebnisnachtrag wird separat committed/gepusht.

## Echter Apfelbiss und Registrierkasse – 02.11.2026

### AUDIO-07 – Lizenzierte Aufnahmen statt synthetischem Biss und Kaufakkord

- **Beschreibung:** Echten CC0-Apfelbiss auf0,24s schneiden; Goldvariante0,27s mit leisem Schimmer. Echte Kassenaufnahme als0,68s Glocke/Mechanikfolge für Kauf und Upgrade verwenden. Google-Snake-Datei nicht übernehmen, übrige Sounds/Musik schützen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Recherche, Bearbeitung und Integration.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Herkunft/Urheber/Lizenz und Bearbeitung reproduzierbar dokumentiert; kein generiertes Rauschen als Biss; erfolgreiche Käufe/Upgrades mit Kasse, unbezahlbare/stale Angebote ohne Erfolgsklang. Bestehender Sog-/Lautstärke-/Poolschutz und andere Audiodateien erhalten; tatsächliche Wiedergabe geprüft und fehlende Hörabnahme offengelegt.
- **Tests / Probleme:** Quellen und CC0 auf Originalseiten geprüft; Generator --verify45/45, Godot-Import Exit0. Finaler Fokus212/0 in4 Suiten, native Mixerprüfung12/0, Exit0/saubere Logs; tatsächlicher Main-Kauf/Upgrade, unbezahlbare/stale Angebote, alle drei Modi/Gold/Sog/Todesschutz und feste Player/45 Cacheloads geprüft. Alle anderen41 Musik-/SFX-Dateien sowie AudioManager/Controller byteidentisch zum Stand vor diesem Folgeauftrag. Kein eigener akustischer Hörtest möglich; die genaue Identität des Mechanikimpulses als Schubladenschliessen ist ohne Hörprüfung nicht bestätigt. Er wird als Abschluss nach der echten Kassenglocke gesetzt. Menschliche Klangbeurteilung AUDIO-05 bleibt offen.
- **GitHub Issue:** Keiner verknüpft.


## Apfel-Crunch und Todessound – 02.11.2026

### AUDIO-06 – Knackigen Apfelbiss und eindeutigen Game Over integrieren

- **Beschreibung:** Bisherigen Apfel-Plopp durch körnigen, ungestimmten Crunch ersetzen; Goldvariante mit leisem Schimmer. Dramatischer fallender Todessound mit tiefem Abschluss, einmal je tatsächlichem Tod; Musik kurz ausblenden und wiederherstellen. Bestehende Regler/Pool verwenden.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Synthese/Implementierung/Prüfungen.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Dateien0,2–0,5s beziehungsweise1–2s; Classic/Roguelike/Sandbox lösen korrekt aus, Schild/Phönix ohne Todeston; kein Doppelton bei Menü-/Animationsrückkehr, erneuter echter Tod möglich; maximal zwei Crunch-Stimmen, keine neuen Player oder Runtime-Erzeugung.
- **Tests / Probleme:** Finaler Headless-Fokus260/0 in5 Suiten, davon57 neue Assertions, Exit0/saubere Logs. Native WASAPI-Mixerprobe10/0: alle drei neuen Dateien nichtstill, Musik-RMS während Todesduck deutlich reduziert und danach wiederhergestellt. Generator --verify45/45 und Import erfolgreich. Erster Fokus255/5 wegen falscher Roguelike-Testvergabe über Sandbox-API und altem künstlichem Tod ohne GAME_OVER; Fixtures korrigiert und vollständig nachgeprüft. Keine neue Gesamtsuite oder subjektive Hörprüfung. Klangbeurteilung bleibt AUDIO-05.
- **GitHub Issue:** Keiner verknüpft.


## Git-Veröffentlichung Audiosystem – 02.11.2026

### GIT-25 – Freigegebenes Originalaudiosystem veröffentlichen

- **Beschreibung:** Nutzerauftrag «commit push and merge» für AUDIO-01 bis AUDIO-04 ausführen; allgemeine menschliche Freigabe gemäss AGENTS.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Git-Ausführung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Aussagekräftiger Commit, Push, normaler PR-Merge nach main und sauberer synchroner Git-Stand; keine lokalen Bibliotheken, Caches, Datenbanken oder Testartefakte veröffentlichen.
- **Tests / Probleme:** Vorhandene Gesamtsuite2104/0 in80 Suiten, finaler Mainfokus103/0, native Mixer/Loops17/0 und Mainbedienung14/0, Lastproben je9/0, Exit0. 505 Quell-/Test-/Assethashes unverändert zum geprüften Stand, git diff --check erfolgreich. Keine neuen umfangreichen Tests; bekannte Shutdownhinweise erhalten. Remote-main gleich Basis7e9aa4a.
- **GitHub Issue:** Keiner verknüpft.


- **Ergebnis:** Commit1b75fba79da1b37850e85acc05db4850d1fce8dc mit115 freigegebenen Dateien gepusht; [PR #28](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/28) normal gemergt zu d758509b0e70964ea940ca66f3db4b47a9ddc8de. Lokaler main per Fast-forward synchronisiert, Mergebaum identisch zum Featurecommit und Arbeitsbaum vor Ergebnisnachtrag sauber. Keine Commitstatus-Einträge gemeldet; kein CI-Erfolg behauptet. Reiner Ergebnisnachtrag wird separat committed/gepusht.

## Vollständiges Audiosystem – 02.11.2026

### AUDIO-01 – Originalmusik und Soundeffekte offline erzeugen

- **Beschreibung:** Zehn eigenständige Musikstücke (sechs Welten, zwei Bosse, Menü, Shop) mit mindestens ungefähr60 Sekunden musikalischer Struktur und nahtloser Schleife; mindestens31 passende Soundeffekte. Originale Synthese, reproduzierbares Werkzeug und Herkunft dokumentieren; keine Runtime-Erzeugung.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Erstellung.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Fertige Godot-kompatible komprimierte Musik und kurze SFX vorhanden; Dauer, Pegel, Import und Quellen überprüft; keine manuelle Assetbeschaffung nötig.
- **Tests / Probleme:** 45 fertige unterschiedliche Dateien,10 Stücke61,54–80 Sekunden, zusammen5,79MiB; tools/generate_audio.py --verify erfolgreich. Alle importiert, alle zehn tatsächlichen Loops über ihr Dateiende nativ geprüft. Keine subjektive Hörabnahme behauptet.
- **GitHub Issue:** Keiner verknüpft.

### AUDIO-02 – Zentraler Manager, Busse und Audioeinstellungen

- **Beschreibung:** Master/Music/SFX, zwei überblendende Musikspieler, begrenzter wiederverwendbarer SFX-Pool, Cooldowns und Prioritäten. Einstellungen separat unter user:// speichern; Regler0–100 und getrennte Musik-/SFX-Stummschalter sofort wirksam.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Umsetzung.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Übergänge0,5–1,5 Sekunden ohne dauerhafte Mehrfachmusik; globaler Burstschutz, echte abgespielte Streams, stabile Playerzahl; Einstellungen nach Neustart erhalten und in Menü/Pause erreichbar.
- **Tests / Probleme:** AudioManager85/0, Audio-UI22/0; tatsächliche native Wiedergabe/Loop-/Muteprobe17/0, Exit0. Musik/SFX nichtstille PCM-Ausgabe gemessen, stumm jeweils0; neue Instanz übernimmt gespeicherte Werte. Details godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### AUDIO-03 – Spielereignisse und bestehende Modi anbinden

- **Beschreibung:** Musik nach Welt/Boss/Shop/Menü wählen; Sammlung, Käufe/Upgrades, Reroll, Runden, Tod, Gegner und Fähigkeiten passend vertonen, ohne Spielmechaniken/Animationen zu ändern.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Integration.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Hauptmenü, Classic, Roguelike und Sandbox bleiben spielbar; Audioeinstellungen aus Pause verändern weder Gegner/Timer noch Apfelreservierungen; dauerhaft aktive Fähigkeiten ohne Dauerspam.
- **Tests / Probleme:** Main-Audiointegration60/0, finaler Controller-/Menüfokus103/0, echte native Main-Bedienung14/0 und isolierte native UI4/0, Exit0. Regler, Classic-WASD, Roguelike, Sandbox und Erhalt pausierter Gegner/Flüge/Uhren geprüft. Erste Hydra-Fixture prüfte einen legitimen zweiten Crossfade zu früh; korrigiert/nachgeprüft.
- **GitHub Issue:** Keiner verknüpft.

### AUDIO-04 – Import, Regression und Messgrenzen dokumentieren

- **Beschreibung:** Ressourcen, Parser/Start, tatsächliche Main-Ereignisse, Mixerausgabe/Regler, Speicherpersistenz, Loop-/Crossfadezustand und begrenzte Last prüfen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Prüfungen.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Tatsächliche Befehle/Ergebnisse/Fehlversuche und verbleibende Grenzen dokumentiert; keine erfolgreichen Hörtests erfinden.
- **Tests / Probleme:** Gesamtsuite2104/0 in80 Suiten, Exit0; nach letztem Classic-Sieg-Soundhook finaler Mainfokus103/0. Import Exit0, Schutz-/Hashprüfungen erfolgreich. Native Lastprobe mit120/400 Segmenten bei Stille und Wiedergabe je9/0, identische Endmodelle, konstante Nodes/45 Cacheloads. Einzelproben schwanken und ersetzen keine Zielhardwaremessung. Erwartete SQL-/Configdiagnosen aus Negativtests sowie bestehende Shutdownhinweise sind dokumentiert; keine menschliche Hörabnahme. Details godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### AUDIO-05 – Menschliche Klangbeurteilung auf Zielgeräten

- **Beschreibung:** Musikalische Wirkung, Lautstärkemischung und Klang auf Lautsprechern/Kopfhörern im echten Durchlauf beurteilen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **Status:** Geplant.
- **Abschlusskriterien:** Tatsächliche Rückmeldung und Geräte nur soweit genannt dokumentieren.
- **Tests / Probleme:** Allgemeine Nutzerfreigabe durch «commit push and merge» am02.11.2026 gemäss AGENTS; konkrete Hörmethoden/Geräte nicht genannt.  Allgemeine Nutzerfreigabe durch «commit push and merge» am02.11.2026 gemäss AGENTS. Konkrete Hörmethoden, Geräte oder prüfende Personen nicht genannt; diese konkrete Klangbeurteilung bleibt offen.
- **GitHub Issue:** Keiner verknüpft.


## Git-Veröffentlichung Kosmischer Sog – 02.11.2026

### GIT-24 – Freigegebene Sogbegrenzung veröffentlichen

- **Beschreibung:** Nutzerauftrag «commit push and merge» für COSMIC-01 ausführen; allgemeine menschliche Freigabe gemäss AGENTS.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Git-Ausführung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Commit, Push, normaler PR-Merge nach main und sauberer synchroner Git-Stand; keine Testartefakte veröffentlichen.
- **Tests / Probleme:** Vorhandener Fokus187/0 in7 Suiten, Exit0; git diff --check erfolgreich. Remote-main entspricht Basisbe20677. Keine neuen umfangreichen Tests; keine konkreten menschlichen Testmethoden genannt.
- **GitHub Issue:** Keiner verknüpft.


- **Ergebnis:** Commit797d06141036ec1a06aa32c99920c50f3bf4e7b1 mit12 Dateien gepusht; [PR #27](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/27) normal gemergt zu52788d3591184eb5edc1198914b670d3fab0de59. Lokaler main per Fast-forward synchronisiert, Mergebaum identisch zum Featurecommit und Arbeitsbaum vor Ergebnisnachtrag sauber. Keine Commitstatus-Einträge gemeldet; kein CI-Erfolg behauptet. Reiner Ergebnisnachtrag wird separat committed/gepusht.

## Kosmischen Sog begrenzen – 02.11.2026

### COSMIC-01 – Nur Sogwachstum auf 20 Segmente begrenzen

- **Beschreibung:** Permanente globale Anziehung und volle 1/5-Gutschrift erhalten; Sogwachstum anhand Körper plus vorgemerktes Wachstum auf 20 inklusive Kopf begrenzen. Keine Kürzung bestehender Länge oder fremder Wachstumsansprüche.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Umsetzung und Tests.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Haupt-/Zusatzäpfel und parallele Aufnahmen korrekt; 19→20 und weitere Guthaben, lange Extrem-Schlange unverändert, normales Wachstum ohne Sog unverändert; Selbstkollision/Bewegungsinterpolation erhalten.
- **Tests / Probleme:** Gezielte Headless-Regression187/0 in7 Suiten, Exit0, keine SCRIPT ERROR/ERROR/FAILED-Meldungen im finalen Log. Darin20 galaktische Main-Fälle inklusive drei neuer Integrationsfälle (19→20, parallele echte Äpfel, lange Extrem-Schlange), bestehende Selbstkollision, Bossaufnahme, Magnet und Checkpoints. Erster Lauf durch untypisiertes leeres Array im neuen Test unterbrochen; eigenen Testprozess beendet und Fixture korrigiert. Keine menschliche Spielprüfung, vollständige Gesamtsuite oder neue Performanceprobe. Details godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.


## Git-Veröffentlichung Run-Checkpoints und Shop-Erneuerung – 02.11.2026

### GIT-23 – Freigegebenen Performance-/Checkpointstand veröffentlichen

- **Beschreibung:** Nutzerauftrag «commit push and merge» ausführen; allgemeine menschliche Freigabe gemäss AGENTS, keine konkreten menschlichen Testmethoden genannt.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Git-Ausführung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Commit, Push, normaler Merge nach main, synchroner sauberer Git-Stand; keine Geheimnisse, Laufzeiten oder Testartefakte veröffentlichen.
- **Tests / Probleme:** Vorhandene finale Prüfungen248/0, native23/0, Last18/0 und Prozesswechsel5/0; Gesamtlauf1893/2 mit anschliessend korrigierten und gezielt nachgeprüften Shop-Erwartungen. Keine neuen umfangreichen Tests. Fehlende Git-Konfiguration aus geprüfter erhaltener Kopie wiederhergestellt; drei ungültige Referenzkopien reversibel in .artifacts gesichert. Ursache unbekannt. Remote-main entspricht Basis10352ef.
- **GitHub Issue:** Keiner verknüpft.


- **Ergebnis:** Commit6309014f6aa40c7d06a2e59d7e24f9db62e101f9 gepusht; [PR #26](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/26) normal gemergt zu f1269b96dfda0a8db6ea9992d9a310309dde18e3. Lokaler main per Fast-forward synchronisiert, Mergebaum identisch zum Featurecommit und Arbeitsbaum sauber vor Ergebnisnachtrag. Keine Commitstatus-Eintr?ge gemeldet; kein CI-Erfolg behauptet. Erneut entstandene ung?ltige Referenzkopien nochmals gesichert; Ursache weiterhin unbekannt. Dieser reine Ergebnisnachtrag wird separat committed/gepusht.

## Performance, automatische Shop-Erneuerung und Run-Checkpoints – 02.11.2026

### RUN-01 – Gemessene Performanceengpässe gezielt optimieren

- **Beschreibung:** CPU-/Frametimes mit langen Schlangen und mehreren Effekten vergleichen; unnötige Arrayvergleiche, vollständige HUD-Snapshots und lineare Belegungssuchen reduzieren. Keine Tempo-/KI-/Effektreduktion.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Analyse und Umsetzung.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Reproduzierbare Messung vorher/nachher mit Grenzen; bestehende Bewegungs-, Kollisions-, Welt-, Boss- und Power-up-Tests erhalten; keine pauschale FPS-Zusage.
- **Tests / Probleme:** Basismessung120/400 Segmente durchgeführt; Arrayvergleich innerhalb Segmentschleife als quadratischer Pfad erkannt. Finaler Fokus248/0, native Last18/0 und gepaarte Benchmarks je7/0; letzte Probe rund24/45 % kürzere Framezeiten, starke Messschwankung und verbleibende Spitzen offen ausgewiesen. Geometrie/Breiten exakt mit Originalformeln verglichen; keine allgemeine FPS-Zusage. Details in godot/TESTING.md; Zielgeräte-/Langzeitbeurteilung RUN-04 offen.
- **GitHub Issue:** Keiner verknüpft.

### RUN-02 – Kostenloses automatisches Erneuern leergekaufter Angebotssets

- **Beschreibung:** Nach Kauf aller tatsächlich vorhandenen Karten genau ein neues Set mit aktuellem Glück, Preisen und Maximalstufenausschluss ziehen. Gratisstatus/Zähler des Schicksalswürfels unverändert; bei vollständigem Ausbau verständliche Abschlussanzeige.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Umsetzung und Tests.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Kein Zusatzabzug, keine Rundenauslösung, keine Duplikate/Endlosschleife; ein/zwei/drei Kandidaten und ausgeschöpfter Pool; neue Setgeneration lehnt alte Kaufaktionen ab; native Kaufprüfung.
- **Tests / Probleme:** Gezielter gemeinsamer Fokus324/0 und native23/0; finale betroffene Regression248/0, Exit0. Gesamtlauf1893/2, beide veralteten Shopassertions korrigiert und gesamte Shop-App30/0 nachgeprüft. Keine aktuell offenen funktionalen Fehler. Alte Tests mit festem Angebotsset beziehungsweise alten Sitzungstokens wurden für ausdrücklich geänderte Mechanik angepasst.
- **GitHub Issue:** Keiner verknüpft.

### RUN-03 – Dauerhafte Shop-Checkpoints und Fortsetzen

- **Beschreibung:** Versioniertes, validiertes JSON in user:// mit temporärer Datei, Sicherung und Prüfsumme; nur normale Roguelike-Shops speichern, Menüfortsetzung und Bestätigung vor neuem Run; Tod/Sieg löschen inklusive Sicherungen. SQLite-Highscores/Einstellungen unverändert.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Umsetzung und Tests.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Schwierigkeit, nächste Runde, Wallet/Statistik, vorhandene Besitz-/Ladungs-/Upgradezustände einschliesslich Phönix, Schlangen-/Wachstumsdaten, Kingzähler/Ausdauer, Angebote und RNG sowie Rerollzähler exakt wiederherstellen. Laufende Runde/Sandbox/Classic überschreiben nicht; Korruption/Versionen sauber behandeln; echte Menü-/Ladeprüfung.
- **Tests / Probleme:** Neue Checkpoint-/Automatikprüfungen61/0, gemeinsamer Domänenfokus324/0; native23/0 mit Neuinitialisierung und fünf Bildern. Final64 Checkpoint-/Automatikprüfungen plus übriger Fokus248/0, native23/0, echter Prozesswechsel2/0+3/0, Exit0. Gesamtlauf und nachgeprüfte alte Erwartungen in godot/TESTING.md; kein einzelner komplett grüner Gesamtlauf nach allen Optimierungen behauptet. Menschliche Langzeit-/Hardkill-/Geräteprüfungen RUN-04 offen.
- **GitHub Issue:** Keiner verknüpft.

### RUN-04 – Menschliche Langzeitbeurteilung

- **Beschreibung:** Flüssigkeit auf eigenen Geräten/Auflösungen, längere echte Runs und Fortsetzen nach unerwartetem Prozessende beurteilen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **Status:** Geplant.
- **Abschlusskriterien:** Tatsächliche Rückmeldung dokumentieren; keine unbekannten Geräte/Personen oder Hardwaregarantien behaupten.
- **Tests / Probleme:** Allgemeine Nutzerfreigabe durch «commit push and merge» am02.11.2026. Konkrete Geräte-/Langzeit-/Hardkill-Prüfungen nicht genannt; diese bleiben offen.
- **GitHub Issue:** Keiner verknüpft.


## Git-Veröffentlichung Glück und Schicksalswürfel – 02.11.2026

### GIT-22 – Commit, Push und Merge des freigegebenen Shopstands

- **Beschreibung:** Nutzerauftrag «commit push and merge» für aktuelle Glückprofile und Schicksalswürfel samt Tests/Dokumentation ausführen; allgemeine menschliche Freigabe gemäss AGENTS.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Git-Ausführung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Aussagekräftiger Commit, erfolgreicher Push, normaler PR-Merge nach main, synchroner sauberer lokaler Stand; keine Datenbanken/Caches/Laufzeiten, kein Force-Push. Tatsächliche Ergebnisse dokumentiert.
- **Tests / Probleme:** Vorhandener Fokus560/0 und native256/0, Exit0, Logs ohne aktuelle Script-/Runtimefehler geprüft. Keine neuen umfangreichen Tests oder Spielfunktionen. Remote-main gleich Ausgangsbasis54eb702; fehlende lokale Git-Konfiguration aus erhaltenem Kandidaten mit bestätigter Repository-URL und geprüften Konfigurationsschlüsseln wiederhergestellt. Ursache des Fehlens unbekannt.
- **Ergebnis:** Commit48a74dc5f994e825f30318df6f84e35aae588251 mit28 freigegebenen Dateien gepusht; [PR #25](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/25) bei bestätigter Mergefähigkeit mit erwartetem Head normal gemergt: ad85b4f1692ad8dd45b1c4e343c1efe63ea0f125. Lokaler main per Fast-forward synchronisiert, Mergebaum identisch zum Featurecommit und Arbeitsbaum vor Ergebnisnachtrag sauber. Alle393 Quell-/Test-/Assetdateien zur Veröffentlichungsbasis unverändert, abgesehen von Git-Zeilenendennormalisierung. Keine Commitstatus-Einträge gemeldet; kein CI-Erfolg behauptet. Reiner Ergebnisnachtrag wird zusätzlich committed/gepusht.
- **GitHub Issue:** Keiner verknüpft.


## Schicksalswürfel – 02.11.2026

### DICE-01 – Episches Reroll-Power-up und Sandbox-Testshop

- **Beschreibung:** Drei passive Stufen, Grundpreise10/14/19 mit bestehender4-%-Rundenskalierung. Ein Gratis-Reroll je Besuch, danach feste5/3/1 Äpfel; bestehende Ziehung mit aktuellem Glück wiederverwenden. Sichtbarer Kostenbutton, Kartenanimation und getrennter Sandbox-Testshop.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Codex-Umsetzung und Tests.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Kauf/Upgrade sofort wirksam, Gratiszähler durch Upgrade nicht zurückgesetzt, unzureichendes Guthaben/keine Kandidaten ohne Entnahme, drei eindeutige neue Ziehungen mit Maximalausschluss/Fallback, Besitz erhalten, keine Rundenauslösung, Sandbox mit endlichem und unbegrenztem Testguthaben, geeignete automatisierte und native Prüfungen, Dokumentation.
- **Tests / Probleme:** Neue Domain212/0 und Main38/0; native Wiederholung inklusive sechs Bildnachweisen44/0. Finale Regressionen: 560/0 in15 Suiten, Exit0, keine Script-/Runtimefehler. Dokumentation und Schutzprüfung abgeschlossen; menschliche Beurteilung separat DICE-02. Vorhandene lokale Glückänderungen erhalten. Keine Gitveröffentlichung.
- **GitHub Issue:** Keiner verknüpft.

### DICE-02 – Menschliche Spielbeurteilung

- **Beschreibung:** Schicksalswürfel und wiederholte Shopbesuche in echten Durchläufen beurteilen, insbesondere Lesbarkeit bei eigener Auflösung und Langzeitbalancing.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **Status:** Geplant.
- **Abschlusskriterien:** Tatsächliche Rückmeldung dokumentiert; keine unbekannten Geräte, Methoden oder Personen ergänzen.
- **Tests / Probleme:** Allgemeine Nutzerfreigabe durch «commit push and merge» am02.11.2026 gemäss AGENTS. Konkrete Langzeit-/Auflösungsprüfungen nicht genannt; diese bleiben offen.
- **GitHub Issue:** Keiner verknüpft.


Stand: **2026-11-02**. Langfristige Bereiche und offene Beschlüsse stehen in [ROADMAP.md](ROADMAP.md); diese Datei verwaltet konkrete Arbeiten und erhält historische Nachweise. Ein TODO-Eintrag ist keine automatische Beauftragung von Codex.

## Glück auf jeder Stufe verbessern – 02.11.2026

### LUCK-05 – Exakte neue Shopprofile und Beschreibung

- **Beschreibung:** Stufe1 und3 auf die beauftragte Tabelle ändern; Stufe0/2, Preise und Goldchancen erhalten. Beschreibung jeder Stufe erklärt Shopverbesserung. Vorhandene drei Plätze, Ausschlüsse und proportionaler Fallback bleiben erhalten.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Umsetzung und Tests durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Vier Profile ergeben je10000 Tickets/100 %, alle Plätze verwenden aktuelle Stufe, Galaktisch auf jeder Stufe möglich, maximierte Produkte ausgeschlossen, aktuelle Karten ohne Reroll, künftige Angebote nach Kauf aktualisiert, Gold/Preise und Sandboxvertrag unverändert; passende Tests und Dokumentation.
- **Tests / Probleme:** Betroffener Fokus197/0 nach Wiederherstellung nachweislich identischer falscher Dateinamen, des fehlenden Git-Index und Godot-Importcaches. Native Kauf-/Beschreibungsprüfung: 33/0, alle drei Stufen gekauft, Profile sofort aktiv und aktuelle Karten unverändert; Bilder kontrolliert. Menschliche Langzeitbeurteilung separat LUCK-06. Kein Commit/Push/Merge.
- **GitHub Issue:** Keiner verknüpft.

### LUCK-06 – Menschliche Beurteilung der neuen Glückprofile

- **Beschreibung:** Neue Beschreibung und Angebote in längeren echten Durchläufen beurteilen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **Status:** Geplant.
- **Abschlusskriterien:** Tatsächliche Rückmeldung dokumentiert; keine Einzelprüfungen oder allgemeinen Freigaben erfinden.
- **Tests / Probleme:** Allgemeine Nutzerfreigabe durch «commit push and merge» am02.11.2026 gemäss AGENTS. Konkrete Langzeitprüfungen nicht genannt; diese bleiben offen.
- **GitHub Issue:** Keiner verknüpft.


## Sieben weitere Power-ups – 02.11.2026

### NEW7-01 – Sprint

- **Beschreibung / Abschlusskriterien:** Leertaste halten: 1,5× relativ zum aktuellen Tempo; Ausdauer 2/4/6 s, vollständige Regeneration 8 aktive Sekunden. Fortschritt und Richtungsqueue erhalten. Bestehende Fähigkeiten ohne Besitz unverändert, alle Stufen/Sandbox und passende Darstellung geprüft.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Umsetzung, eigene Grafik und Tests durch Codex.
- **Status:** Abgeschlossen.
- **Tests / Probleme:** Finale Domain22/0 und Main15/0, betroffener Fokus122/0, vollständige Regression1581/0 in73 Suiten, Exit0. Native Eingabe-/Welt-/HUD-/Bossprüfung37/0, sieben echte Shopkarten/Käufe29/0; begrenzte Leistungsprobe5/0. Keine aktuellen Parser-/Scriptfehler; Zwischenläufe, bekannte Shutdownwarnungen und Leistungs-/Abnahmegrenzen in godot/TESTING.md. Allgemeine Nutzerfreigabe unter NEW7-09; konkrete nicht genannte Langzeit-/Einzelprüfungen bleiben ohne Nachweis.
- **GitHub Issue:** Keiner verknüpft.

### NEW7-02 – Statisches Feld

- **Beschreibung / Abschlusskriterien:** Permanenter Radius2/3/4, Bewegung20/30/40 % langsamer, Bosse halbe Wirkung; Projektile und stationäre Angriffstimer unverändert. Bestehende Fähigkeiten ohne Besitz unverändert, alle Stufen/Sandbox und passende Darstellung geprüft.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Umsetzung, eigene Grafik und Tests durch Codex.
- **Status:** Abgeschlossen.
- **Tests / Probleme:** Finale Domain22/0 und Main15/0, betroffener Fokus122/0, vollständige Regression1581/0 in73 Suiten, Exit0. Native Eingabe-/Welt-/HUD-/Bossprüfung37/0, sieben echte Shopkarten/Käufe29/0; begrenzte Leistungsprobe5/0. Keine aktuellen Parser-/Scriptfehler; Zwischenläufe, bekannte Shutdownwarnungen und Leistungs-/Abnahmegrenzen in godot/TESTING.md. Allgemeine Nutzerfreigabe unter NEW7-09; konkrete nicht genannte Langzeit-/Einzelprüfungen bleiben ohne Nachweis.
- **GitHub Issue:** Keiner verknüpft.

### NEW7-03 – Apfelzüchter

- **Beschreibung / Abschlusskriterien:** Alle15/12/9 aktiven Sekunden zusätzliche echte normale/goldene Äpfel auf freien Feldern; eindeutige IDs und Reservierungen, parallele Sog-/Magnetflüge. Bestehende Fähigkeiten ohne Besitz unverändert, alle Stufen/Sandbox und passende Darstellung geprüft.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Umsetzung, eigene Grafik und Tests durch Codex.
- **Status:** Abgeschlossen.
- **Tests / Probleme:** Finale Domain22/0 und Main15/0, betroffener Fokus122/0, vollständige Regression1581/0 in73 Suiten, Exit0. Native Eingabe-/Welt-/HUD-/Bossprüfung37/0, sieben echte Shopkarten/Käufe29/0; begrenzte Leistungsprobe5/0. Keine aktuellen Parser-/Scriptfehler; Zwischenläufe, bekannte Shutdownwarnungen und Leistungs-/Abnahmegrenzen in godot/TESTING.md. Allgemeine Nutzerfreigabe unter NEW7-09; konkrete nicht genannte Langzeit-/Einzelprüfungen bleiben ohne Nachweis.
- **GitHub Issue:** Keiner verknüpft.

### NEW7-04 – Feuerschweif

- **Beschreibung / Abschlusskriterien:** Verlassene Kopffelder brennen2 s; normale Körper1/2/3 s betäubt, Bosse30 % langsamer; aktive Projektile bleiben bestehen, Feuer tötet nicht. Bestehende Fähigkeiten ohne Besitz unverändert, alle Stufen/Sandbox und passende Darstellung geprüft.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Umsetzung, eigene Grafik und Tests durch Codex.
- **Status:** Abgeschlossen.
- **Tests / Probleme:** Finale Domain22/0 und Main15/0, betroffener Fokus122/0, vollständige Regression1581/0 in73 Suiten, Exit0. Native Eingabe-/Welt-/HUD-/Bossprüfung37/0, sieben echte Shopkarten/Käufe29/0; begrenzte Leistungsprobe5/0. Keine aktuellen Parser-/Scriptfehler; Zwischenläufe, bekannte Shutdownwarnungen und Leistungs-/Abnahmegrenzen in godot/TESTING.md. Allgemeine Nutzerfreigabe unter NEW7-09; konkrete nicht genannte Langzeit-/Einzelprüfungen bleiben ohne Nachweis.
- **GitHub Issue:** Keiner verknüpft.

### NEW7-05 – Schlangenkönig

- **Beschreibung / Abschlusskriterien:** Jeder5./4./3. tatsächlich gesammelte Apfel beschwört einen sicheren goldenen Helfer für5 s, Gegner mit Zielverfolgung priorisieren ihn; keine Apfelaufnahme oder eigenen Fähigkeiten. Bestehende Fähigkeiten ohne Besitz unverändert, alle Stufen/Sandbox und passende Darstellung geprüft.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Umsetzung, eigene Grafik und Tests durch Codex.
- **Status:** Abgeschlossen.
- **Tests / Probleme:** Finale Domain22/0 und Main15/0, betroffener Fokus122/0, vollständige Regression1581/0 in73 Suiten, Exit0. Native Eingabe-/Welt-/HUD-/Bossprüfung37/0, sieben echte Shopkarten/Käufe29/0; begrenzte Leistungsprobe5/0. Keine aktuellen Parser-/Scriptfehler; Zwischenläufe, bekannte Shutdownwarnungen und Leistungs-/Abnahmegrenzen in godot/TESTING.md. Allgemeine Nutzerfreigabe unter NEW7-09; konkrete nicht genannte Langzeit-/Einzelprüfungen bleiben ohne Nachweis.
- **GitHub Issue:** Keiner verknüpft.

### NEW7-06 – Zeitdieb

- **Beschreibung / Abschlusskriterien:** Normale Runden pro echtem Apfel um0,5/1/1,5 s verkürzen, Gold zählt einmal, keine Bosswirkung oder Änderung anderer Fähigkeitenuhren; regulärer Abschluss bei0. Bestehende Fähigkeiten ohne Besitz unverändert, alle Stufen/Sandbox und passende Darstellung geprüft.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Umsetzung, eigene Grafik und Tests durch Codex.
- **Status:** Abgeschlossen.
- **Tests / Probleme:** Finale Domain22/0 und Main15/0, betroffener Fokus122/0, vollständige Regression1581/0 in73 Suiten, Exit0. Native Eingabe-/Welt-/HUD-/Bossprüfung37/0, sieben echte Shopkarten/Käufe29/0; begrenzte Leistungsprobe5/0. Keine aktuellen Parser-/Scriptfehler; Zwischenläufe, bekannte Shutdownwarnungen und Leistungs-/Abnahmegrenzen in godot/TESTING.md. Allgemeine Nutzerfreigabe unter NEW7-09; konkrete nicht genannte Langzeit-/Einzelprüfungen bleiben ohne Nachweis.
- **GitHub Issue:** Keiner verknüpft.

### NEW7-07 – Schwarzes Loch

- **Beschreibung / Abschlusskriterien:** Galaktisches dauerhaftes globales Anziehen normaler Gegner mit ungefährlichem Körperkontakt; unabhängige Gefahren bleiben. Schwache Bossanziehung über sichere bestehende Verfolgung, nur Unaufhaltsam zerstört Bosse. Bestehende Fähigkeiten ohne Besitz unverändert, alle Stufen/Sandbox und passende Darstellung geprüft.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Umsetzung, eigene Grafik und Tests durch Codex.
- **Status:** Abgeschlossen.
- **Tests / Probleme:** Finale Domain22/0 und Main15/0, betroffener Fokus122/0, vollständige Regression1581/0 in73 Suiten, Exit0. Native Eingabe-/Welt-/HUD-/Bossprüfung37/0, sieben echte Shopkarten/Käufe29/0; begrenzte Leistungsprobe5/0. Keine aktuellen Parser-/Scriptfehler; Zwischenläufe, bekannte Shutdownwarnungen und Leistungs-/Abnahmegrenzen in godot/TESTING.md. Allgemeine Nutzerfreigabe unter NEW7-09; konkrete nicht genannte Langzeit-/Einzelprüfungen bleiben ohne Nachweis.
- **GitHub Issue:** Keiner verknüpft.

### NEW7-08 – Integration und technische Abnahme

- **Beschreibung:** 21 registrierte Produkte mit unveränderten Raritätsgewichten/Glück/dynamischen Preisen, neue eigene Symbole und HUD ohne Überdeckung, tatsächliche Initialisierung/Eingaben/Animationen, alte Spiel-/Boss-/Speicherfunktionen schützen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Ausführung durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Neue Funktionen passend automatisiert und nativ geprüft, Regression und begrenzte Leistungsprobe dokumentiert, Quellen-/Daten-/Ressourcenschutz bestätigt, TODO/JOURNAL/Benutzerdokumentation konsistent.
- **Tests / Probleme:** Abschluss1581/0 in73 Suiten, Exit0; finaler betroffener Fokus122/0; native37/0 plus Shop29/0, Performance5/0.19 finale PNGs/14 gesichtete Ansichten.406 finale Quell-/Test-/Assethashes,399 Ausgangspfade,162 UIDs/543 Ladepfade und persönliche Daten unverändert geprüft; Dokumentationslinks/Whitespace sauber. Vorläufe und Bosskorrektur dokumentiert. Bei400 Segmenten im Belastungsversuch Median47,260 ms pro Frame, daher keine pauschale60-FPS- oder Langzeitgarantie; Allgemeine Nutzerfreigabe unter NEW7-09, Veröffentlichung ausdrücklich unter GIT-21 beauftragt. Keine konkreten nicht genannten Einzelprüfungen ergänzt.
- **GitHub Issue:** Keiner verknüpft.

### NEW7-09 – Allgemeine menschliche Freigabe

- **Beschreibung:** Allgemeine Freigabe des aktuellen Stands gemäss AGENTS festhalten; nicht genannte Einzelprüfungen bleiben ohne Nachweis.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Dokumentation durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Ausdrückliche Nutzerfreigabe vorhanden.
- **Tests / Probleme:** «commit push and merge» am02.11.2026 bestätigt gemäss AGENTS Prüfung/Zufriedenheit und beauftragt Veröffentlichung. Keine konkreten menschlichen Methoden, Geräte, Dauer oder Personen genannt. Dokumentierte Leistungsgrenzen und nicht belegte Einzelprüfungen bleiben erhalten.
- **GitHub Issue:** Keiner verknüpft.

## GIT-21 – Sieben weitere Power-ups veröffentlichen

- **Beschreibung:** Freigegebenen Stand committen, pushen und per normalem Pull-Request-Merge in main übernehmen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Gitaktionen und Dokumentation durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Featurecommit veröffentlicht, PR-Basis und exakter Head geprüft, Merge erfolgreich, lokaler main synchronisiert und Arbeitsbaum sauber;406 finale Quellhashes erhalten.
- **Tests / Probleme:** Vorhandene1581/0 in73 Suiten und native37/0 sowie Shop29/0 bestätigt; keine neuen umfangreichen Tests. Quell-/UID-/Ladepfad-/Datenschutzprüfung erfolgreich. Leistungs- und Shutdowngrenzen bleiben dokumentiert. Featurecommit4d8afc89726b5846c9433d3ffe06bc1dafa463c0 gepusht; [PR #24](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/24) mit erwartetem Head normal gemergt. Merge da990a34e3615afc9a275cdc7a69587e2c3f5801, lokaler main per Fast-forward synchronisiert.406 finale Quellhashes nach Merge erhalten; Arbeitsbaum vor diesem reinen Ergebnisnachtrag sauber. Keine CI-Status-/Workfloweinträge vorhanden, daher kein CI-Erfolg behauptet. Nachtrag nur TODO/JOURNAL, anschliessend committen/pushen und finalen Status bestätigen.
- **GitHub Issue:** Keiner verknüpft.


## Zwei galaktische Dauerfähigkeiten – 02.11.2026

- **ID / Titel:** GAL-01 – Kosmischer Sog und Unaufhaltsam integrieren.
- **Beschreibung:** Zwei permanente galaktische Ein-Stufen-Passive im bestehenden Shop/Sandbox; globale echte Apfelflüge und Unzerstörbarkeit ausser Selbstkontakt, inklusive Gegnerzerstörung, unbegrenztem Wandübergang und sicherem Bosswiedererscheinen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Umsetzung und Prüfungen durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Grundpreis je 25, vorhandene Seltenheit/Glück/Preissteigerung, unabhängiger Besitz/Reset; eindeutige Apfelbelohnung, sichere Bossrückkehr nach ungefähr zwei Sekunden ohne Phasen-/Rundenreset, Selbstkontakt vor allen Schutzmechaniken; passende Darstellung in allen Welten, Regression und tatsächliche Initialisierung geprüft. Methoden und Grenzen in godot/TESTING.md.
- **Tests / Probleme:** Vollständiger finaler Lauf **1544/0 in 71 Suiten, Exit 0**; neue36/0, betroffener Präsentations-/Fähigkeitenfokus130/0, native Spielprüfung41/0, Sandbox5/0, Rendering25/0 und Acht-Gegner-Logikprobe4/0. Eigene aktuelle Prozesse ohne Parser-/Scriptfehler. Bekannte absichtliche SQLite/Config-Negativdiagnosen und historische SHOP-06-Shutdownmeldungen der Gesamtsuite bleiben dokumentiert. Vorläufe und Fixturekorrekturen in godot/TESTING.md. Schutz-/Pfad-/UID-/Quellhashprüfung erfolgreich. Allgemeine Nutzerfreigabe separat unter GAL-02; Veröffentlichung ausdrücklich unter GIT-20 beauftragt. Nicht genannte menschliche Einzelmethoden bleiben ohne Nachweis.
- **GitHub Issue:** Keiner verknüpft.

- **ID / Titel:** GAL-02 – Allgemeine menschliche Freigabe der galaktischen Fähigkeiten.
- **Beschreibung:** Nutzerfreigabe des aktuellen Stands gemäss AGENTS dokumentieren; nicht genannte Einzelprüfungen bleiben ohne Nachweis.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Dokumentation durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Ausdrückliche Rückmeldung zum geprüften Stand vorhanden.
- **Tests / Probleme:** «commit push and merge» am 02.11.2026 bestätigt gemäss AGENTS Prüfung/Zufriedenheit und beauftragt Veröffentlichung. Keine konkreten menschlichen Methoden, Geräte, Dauer oder Teammitglieder genannt; solche Einzelprüfungen bleiben ohne Nachweis. Technische Ergebnisse unter GAL-01 unverändert.
- **GitHub Issue:** Keiner verknüpft.

## GIT-20 – Galaktische Dauerfähigkeiten veröffentlichen

- **Beschreibung:** Freigegebenen Stand mit Kosmischer Sog und Unaufhaltsam committen, pushen und per normalem Pull-Request-Merge in main übernehmen.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet; Gitaktionen und Dokumentation durch Codex.
- **Status:** Abgeschlossen.
- **Abschlusskriterien:** Featurecommit veröffentlicht, exakter PR-Head und Basis geprüft, Merge erfolgreich, lokaler main synchronisiert, Arbeitsbaum sauber und finale Quellhashes unverändert.
- **Tests / Probleme:** Vorhandene1544/0 und native Prüfungen bestätigt; keine neuen umfangreichen Tests. Lokale falsch benannte Remote-Referenz `main 2` nach Inhaltsvergleich mit GitHub gesichert und zurückbenannt; Spielquellen unverändert. Featurecommit f77ce29ad67c1d79517ca4266d3d1623af0eb92b gepusht; [PR #23](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/23) normal mit erwartetem Head gemergt. Merge20a5fc10cfda0a63092353ae24bfeacb0f6eb150, lokaler main per Fast-forward synchronisiert, alle377 finalen Quellhashes unverändert und Arbeitsbaum vor diesem reinen Ergebnisnachtrag sauber. Keine CI-Status-/Workfloweinträge vorhanden; kein CI-Erfolg behauptet. Nachtrag nur TODO/JOURNAL, anschliessend committen/pushen und finalen Status prüfen.
- **GitHub Issue:** Keiner verknüpft.


## Regeln und Status

- `Geplant`: konkreter organisatorischer/technischer Auftrag erfasst, noch nicht zur Durchführung vorbereitet oder bestätigt.
- `Bereit`: Kriterien und Voraussetzungen sind klar; Durchführung steht aus. Das ersetzt keinen ausdrücklichen Nutzerauftrag.
- `In Bearbeitung`: aktuell beauftragte Arbeit läuft.
- `Implementiert, aber ungetestet`: Umsetzung vorhanden, passende Prüfung fehlt; nicht abgeschlossen.
- `Abgeschlossen`: nachgewiesene Kriterien und passende Prüfungen für den genannten Umfang erfüllt.
- `Blockiert`: ein ausdrücklich benanntes Hindernis verhindert den Abschluss; fehlende Information und nächster Schritt sind angegeben.

Checkbox nur bei `Abgeschlossen` setzen. Prioritäten sind nicht überliefert und werden als `Nicht festgelegt` geführt, bis das Team sie bestimmt. Zuständige Person ohne belegte Vereinbarung: `Nicht zugeordnet`. KI-Ausführung und frühere Zuordnungen werden separat erhalten. Für alle Einträge ist derzeit kein GitHub Issue verknüpft; die lesende GitHub-Suche am 23.10.2026 lieferte keine Issue-Treffer.

Die Migration erhält alle bisherigen IDs, Titel, Leistungen, Zuordnungen und ursprünglichen Abschlusskriterien. Frühere Status `Erledigt` werden zu `Abgeschlossen`; `Offen` wird nach dem tatsächlichen Teilstand eingeordnet. Historische Basisaufgaben gelten nicht als aktuelle Endabnahme. Unentschiedene Funktionsbereiche am Ende sind ausdrücklich kein aktiver Umsetzungsauftrag.

## 0. Aktueller Auftrag: Extrem-Startlänge statt Bonuszeit

### XLG-01 – Bonuszeit durch zusätzliche Startsegmente ersetzen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Zeitverlängerung samt Spezial-HUD vollständig entfernen; pro frischer Runde Basislänge plus verbleibendes Guthaben ohne Verbrauch oder Aufsummierung.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Reguläre Dauer aller Runden/Bosse; Beispiele 0/10/25/50 korrekt; alle Längen bis tatsächlicher Kapazität verbunden, überlappungsfrei und erster Schritt gültig; normales Wachstum erhalten.
- **Tests / Probleme / nächster Schritt:** Abgeschlossen: Domain 12/0 prüft alle 478 möglichen Startlängen (3–480), gültige Erstschritte, Beispiele, Kapazität, Wachstum und reguläre Dauer aller 20 Runden/Bosse; Main 16/0 belegt tatsächliche Starts und keine Addition. Vollsuite 1507/0 in 69 Suiten, Exit 0.
- **GitHub Issue:** Keiner verknüpft.

### XLG-02 – Shopvorschau und endlichen Sandboxwert umstellen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Verbleibende Äpfel und tatsächliche Zusatzlänge nach Käufen anzeigen; bisherigen Sandbox-Zeitwert durch Startlängentestwert ersetzen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Vorschau aktualisiert sofort; unbegrenztes Kaufen erzeugt keine unbegrenzte Länge; Änderungen gelten erst bei neuem Rundenstart, beim Verlassen keine Übernahme.
- **Tests / Probleme / nächster Schritt:** Abgeschlossen: Main 16/0 und Präsentation 11/0 prüfen tatsächliche Käufe, sofortige Vorschau, doppelte Next-Aktionen, finite Sandboxwerte, Neustart-/Timerresetgrenze und Isolation. Native 61/0 mit echtem Mauskauf und Next-Button; normale Kaufwirtschaft unverändert.
- **GitHub Issue:** Keiner verknüpft.

### XLG-03 – Regression und Dokumentation der Mechanikänderung

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Geeignete Domain-/Main-/UI- und native Prüfungen durchführen und tatsächliche Ergebnisse mit Grenzen dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Bestehende Gegnerprofile/Preise/Power-ups geschützt; Tests, Ressourcen und Links geprüft; TODO/JOURNAL und aktuelle Bedienhinweise aktualisiert, historische Nachweise erhalten.
- **Tests / Probleme / nächster Schritt:** Abgeschlossen: Fokus 98/0, vollständige 1507/0 in 69 Suiten, native 61/0 und 17 Bilder (sieben gesichtet). Schutz-/Hash-/Ressourcen-/Linkaudit sauber: 386 Ausgangspfade, 366 unverändert, 20 gezielte Änderungen, 154 UIDs, 466 Preloads. Kein neuer Benchmark oder menschlicher Durchlauf. Bekannte SQL-/Config-Negativdiagnosen und SHOP-06-Shutdownwarnungen dokumentiert; Details in godot/TESTING.md. Nach Erhalt der bisherigen Fähigkeiten-Framebudgets abschliessend 157 betroffene Fälle/0, Exit 0; keine erneute komplette 1508er-Suite nach dieser letzten Absicherung.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Erstimplementierung Extrem (Bonuszeit später ersetzt)

### EXT-01 – Extrem auswählen und Schlangentempo beibehalten

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Extrem zu vorhandenen Stufen ergänzen; Schlangentempo direkt von Schwer übernehmen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Alte Auswahlwerte/Mechaniken erhalten, Extrem über denselben Menüpfad wählbar und Classic ohne Gegner-/Bonussonderregel.
- **Tests / Probleme / nächster Schritt:** Echte Einstellungen/Sandbox und 75-ms-Alias geprüft; neue Main 32/0 und Präsentation 11/0 sowie bestehende Modus-/Classicregression erfolgreich. Alte Werte und Labels erhalten.
- **GitHub Issue:** Keiner verknüpft.

### EXT-02 – Gegner- und Projektiltempo getrennt skalieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Normale Bewegung 30 %, Projektile/Bossbewegung 20 % schneller; Angriffscooldowns durch 1,15 teilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Keine doppelte Zeitlupenskalierung; Muster, Warn-/Aktivzeiten, Rasterkollision und Bounds erhalten.
- **Tests / Probleme / nächster Schritt:** Neue Gegner 40/0 und vorhandene Gegner-/Boss-/Fähigkeitsregression belegen tatsächliche Intervalle, Projektile, Warn-/Aktivzeiten, Zeitlupe und Bounds. Angriffscooldowns /1,15, vollständiger Zyklus wegen erhaltener Warn-/Aktivzeiten nicht exakt +15 %.
- **GitHub Issue:** Keiner verknüpft.

### EXT-03 – Grössere Rasterkörper und passende Darstellung integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Sinnvolle ganzzahlige Rastergrössen für alle normalen Gegner und beide Bosse.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Kollisionsflächen/Visuals übereinstimmend, zusammenhängende Körper/Segmente und sichere Spawns/Routen auch an Rändern; sechs Welten.
- **Tests / Probleme / nächster Schritt:** Neue Gegner 40/0, Präsentation 11/0 und 66 native Ansichten in sechs Welten. Ganze Körper/zusätzliche Segmente samt Rändern, Fähigkeiten und Verbindungen geprüft. Ganzzahlige Kleingegner sind stärker als 25 % vergrössert. Sicherer Spawn darf bei dichter Schlange warten; Spielgefühl unter EXT-07 offen.
- **GitHub Issue:** Keiner verknüpft.

### EXT-04 – Einmalige guthabenabhängige Bonusphase implementieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Am regulären Ablauf min(aktuellem Guthaben,30) Sekunden ohne Verbrauch hinzufügen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Nur Extrem, genau einmal pro Runde, kein erneutes Verlängern durch spätere Äpfel; beide Bosse, Pause, Shop erst nach Gesamtdauer und klarer HUD-Nachweis.
- **Tests / Probleme / nächster Schritt:** Neue RoundManager 22/0 und Main 32/0: einmalige Werte 0/5/15/30/>30, kein Verbrauch/erneute Verlängerung, beide Bosse, Pause, Shop/Sieg und Pickup-Stichtag. Echte Ghost-/Magnet-Grenzfehler korrigiert; Einzel-/Teilframe-Repros gleich und neue drei Regressionen grün.
- **GitHub Issue:** Keiner verknüpft.

### EXT-05 – Sandbox-Auswahl und getrennten Bonus-Testwert anbinden

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Extrem für beliebige Sandboxrunde auswählbar; separater endlicher Guthabentestwert mit Vorschau.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Unbegrenzte Kaufwährung unverändert, Bonus standardmässig deaktiviert, Override setzt/entfernt Quelle, Moduswechsel ohne Zustandsübernahme.
- **Tests / Probleme / nächster Schritt:** Sandboxwahl, beliebige Runden, Testwert -1/0/5/30/>30, eingefrorene Dauer, Reset/F1/Tempo und Rückkehrisolation in Main 32/0 und Präsentation 11/0 belegt. Unbegrenzte Kaufwährung bleibt getrennt.
- **GitHub Issue:** Keiner verknüpft.

### EXT-06 – Regression, Darstellung und Dokumentation abschliessen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neue passende Tests, vorhandene Regression und native Bild-/begrenzte Leistungsprobe durchführen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Tatsächliche Ergebnisse und Grenzen belegt, bestehende Ressourcen/Journalhistorie geschützt und TODO/JOURNAL/README/ROADMAP/TESTING aktuell.
- **Tests / Probleme / nächster Schritt:** Gesamtlauf 1533/1 in 69 Suiten: einziger Fehler veralteter Zeichen-Spy. Nur Spy ergänzt, betroffene 38 alte + 11 neue Fälle 49/0, Exit 0; dadurch alle 1534 Fälle abgedeckt, kein einzelner grüner Gesamtlauf behauptet. Native 336/0 plus sechs Schatten-Spawns, 66 Ansichten; begrenzter aktiver Wurmvergleich ohne FPS-Zusage. Ressourcen/Hash-/Linkaudit sauber; bekannte Zertifikat-/SHOP-06-Diagnosen und menschliche Grenzen dokumentiert. Siehe godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### EXT-07 – Extrem menschlich beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Spielgefühl, Fairness, vergrösserte Körper und die neue guthabenabhängige Startlänge auf eigenen Geräten prüfen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche Rückmeldung dokumentiert; keine unbekannten Prüfmethoden, Geräte oder Zuständigkeiten erfinden.
- **Tests / Probleme / nächster Schritt:** Allgemeine menschliche Freigabe des aktuellen Extremstands durch «commit push and merge» am 02.11.2026 gemäss AGENTS. Keine konkreten menschlichen Einzelmethoden, Geräte, Dauer oder prüfenden Personen genannt; diese Details bleiben ohne Nachweis. Veröffentlichung unter GIT-19.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Startreparatur

### START-01 – Menüskript und vollständige Spielinitialisierung wiederherstellen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Fehlenden Sandbox-Preload und daraus folgenden Menü-/Signalfehler beheben; Classic, Roguelike, Sandbox, Eingaben und tatsächliche Initialisierung prüfen.
- **Priorität:** Kritisch, gemäss Nutzerauftrag.
- **Zuständige Person:** Nicht zugeordnet; Untersuchung, Wiederherstellung, Tests und Dokumentation durch Codex.
- **Abschlusskriterien:** Sandboxoberfläche unter richtigem Pfad vorhanden, Menüsignal korrekt verbunden; keine Parser-/Laufzeitfehler beim Start. Hauptmenü, beide normalen Modi, Sandbox mit Rundenauswahl und zwölf Power-ups, WASD/Pfeile, Äpfel/Gegner, HUD/Timer, F1 und Pause nachgewiesen. Bestehende Inhalte und lokale Änderungen schützen.
- **Tests / Probleme / nächster Schritt:** Fünf Dateien mit Zusatz «2» nach Vergleich mit Gitindex und veröffentlichtem Stand inhaltsgleich auf Originalnamen zurückgeführt; keine Gameplay- oder Signaländerung nötig. Echter Projektstart vor Reparatur reproduziert beide Nutzerfehler trotz Exit 0; danach keine Scriptfehler. 152 bestehende Funktionstests erfolgreich, Exit 0; native gerenderte Maininitialisierung mit 104 Kontrollen ohne Fehler und elf durch Codex gesichteten Bildern. Automatische Bewegung über echten Controllerprozess sowie reale Viewport-Maus-/Tastaturereignisse geprüft. 441 Preloads, 623 zitierte Ressourcenreferenzen und 149 Script-UIDs geprüft. Nur bekannter Windows-Zertifikatsspeicherhinweis beim direkten/nativen Start; erwartete SQL-/Config-Negativdiagnosen in den Testfällen. Verursacher der Umbenennungen nicht nachweisbar. Bestehendes Git-Staging und sonstige Dateien erhalten; Allgemeine Nutzerfreigabe durch «commit push and merge» am 02.11.2026; Veröffentlichung unter GIT-18. Konkrete menschliche Einzelmethoden wurden nicht genannt. Befehle und Grenzen in [godot/TESTING.md](godot/TESTING.md#kritischen-startfehler-reparieren--02112026--start-01). Menschliche Langzeit-/Geräte-/Exportprüfung nicht durchgeführt.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Sandbox und Testmodus

### SBX-01 – Zentralen Sandboxzustand und direkten Rundenstart integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Isolierter Modus mit echten 20 Runden, unveränderten Dauern und beiden Bossen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Bestehende Modelle verwenden; Wiederholung sowie Vor-/Rücksprung erhalten Besitz und füllen Rundennutzungen korrekt auf.
- **Tests / Probleme / nächster Schritt:** Alle 20 Rundeneinstiege, Dauern und Bossintros/-kämpfe sowie Wiederholung und Vor-/Rücksprünge geprüft. 37 neue Domain- und entsprechende Hauptszenenfälle; finale Gesamtsuite 1429/0 in 65 Suiten, Exit 0. Stufen, reguläre Rundennutzungen und durchlaufweiter Phönixverbrauch korrekt. Vollständige Befehle, Fehlversuche, Grenzen und manuelle Checkliste in godot/TESTING.md; Allgemeine Nutzerfreigabe siehe SBX-07; konkrete nicht belegte manuelle Methoden bleiben offen.
- **GitHub Issue:** Keiner verknüpft.

### SBX-02 – Vollständigen Sandbox-Power-up-Shop anbinden

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Alle registrierten Power-ups nach Seltenheit anzeigen; Stufen, Maximum, Reset, Ladungen, Abklingzeiten und Effekte steuerbar.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Explizite unbegrenzte Währung ohne grosse Ersatznummer, vorhandene Definitionen und Wirkungen; normaler Shop unverändert.
- **Tests / Probleme / nächster Schritt:** Alle zwölf registrierten Produkte, fünf Seltenheitsgruppen, unbegrenzter Kauf ohne Abzug, genaue Preise/Stufengrenzen sowie einzelne und globale Testaktionen geprüft. Tatsächliche Grabenladungen 2/2/3/3 aus dem bestehenden Modell mit Domain-/Main-/UI- und nativen Klicktests belegt. Der normale Shop bleibt durch bestehende Regressionen geprüft. Vollständige Befehle, Fehlversuche, Grenzen und manuelle Checkliste in godot/TESTING.md; Allgemeine Nutzerfreigabe siehe SBX-07; konkrete nicht belegte manuelle Methoden bleiben offen.
- **GitHub Issue:** Keiner verknüpft.

### SBX-03 – Unsterblichkeit und gezielte Teststeuerung integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Alle Todesursachen ohne Schild-/Phönixverbrauch überstehen; gültige Körper, Spieler-/Spieltempo, Länge, Äpfel und Gegnersteuerung.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Keine ungültigen Zellen oder Überlappungen, keine dauernde Bewegungssperre; reguläre Kollisionen nach Abschalten sofort aktiv.
- **Tests / Probleme / nächster Schritt:** Acht neue Regel- und entsprechende Hauptszenenfälle: Wand/Selbst/Untergrund, eingeschlossener Kopf, freie Schwanzzelle, gültige Länge, Gegner/Geschosse/Gefahren ohne Schild-/Phönixverbrauch und normale Tödlichkeit nach Abschalten. Spieltempo und getrenntes Spielertempo, gültige normale/goldene Äpfel und Gegnerpause/-erzeugung geprüft. Volles Brett führt auch ohne Countdown zum Sandboxabschluss. Vollständige Befehle, Fehlversuche, Grenzen und manuelle Checkliste in godot/TESTING.md; Allgemeine Nutzerfreigabe siehe SBX-07; konkrete nicht belegte manuelle Methoden bleiben offen.
- **GitHub Issue:** Keiner verknüpft.

### SBX-04 – F1-Oberfläche und Sandboxabschlüsse erstellen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Passende responsive Tabs für Runden, Power-ups, Spieler und Gegner; eigene Todes-/Rundenendebildschirme.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** F1 öffnet/schliesst und pausiert vollständige Simulation samt Animationen; keine abgeschnittenen notwendigen Controls.
- **Tests / Probleme / nächster Schritt:** 14 neue UI- und entsprechende Hauptszenenfälle erfolgreich, inklusive F1 bei Pause/Intro/Tod/Abschluss und echtem Todes-Tween. Native drei Formate und alle Tabs mit echten Maus-/Scrollaktionen geprüft. Belegte Warnungsüberlappung im Modusfehlerzustand korrigiert; 11 native Zusatzkontrollen erfolgreich. Tab/Fokus/Scrollposition erhalten. Vollständige Befehle, Fehlversuche, Grenzen und manuelle Checkliste in godot/TESTING.md; Allgemeine Nutzerfreigabe siehe SBX-07; konkrete nicht belegte manuelle Methoden bleiben offen.
- **GitHub Issue:** Keiner verknüpft.

### SBX-05 – Isolation und Regression nachweisen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Sandboxzustand beim Verlassen entfernen; keine Highscore-, Präferenz- oder Fortschrittsübernahme.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Neue Tests und vorhandene passende Regressionen mit tatsächlichen Befehlen/Ergebnissen; Classic und Roguelike erhalten.
- **Tests / Probleme / nächster Schritt:** 40 neue Hauptszenenfälle und vollständige 1429/0-Regression in 65 Suiten, Exit 0. Isolierte Datenbank-/Präferenzpfade, keine Highscore-/Modus-/Inventarübernahme, Rücksetzen aller Optionen und unveränderte Classic-/Roguelikeabläufe geprüft. 310 eingefrorene Produkt-/Testdateien nach Abschluss unverändert; keine umfangreichen Änderungen nach Testlauf. Vollständige Befehle, Fehlversuche, Grenzen und manuelle Checkliste in godot/TESTING.md; Allgemeine Nutzerfreigabe siehe SBX-07; konkrete nicht belegte manuelle Methoden bleiben offen.
- **GitHub Issue:** Keiner verknüpft.

### SBX-06 – Darstellung, Leistung und Dokumentation abschliessen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Native Prüfung in sechs Welten und mehreren Formaten sowie begrenzte Leistungsprobe; Dokumentation aktualisieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** TODO/JOURNAL/README/ROADMAP/TESTING aktuell, alte Journalhistorie erhalten, Grenzen und fehlende manuelle Nachweise ausdrücklich dokumentiert.
- **Tests / Probleme / nächster Schritt:** 2717 native Kontrollen ohne Fehler, 41 tatsächlich durch Codex betrachtete PNGs; sechs Welten, beide Bosse und drei Formate. Kurze Leistungsmessung mit je 60 Frames/96 Segmenten: Sandbox ohne Effekte 16,67–16,72 ms, mit zwölf Maximalprodukten und fünf aktiven Fähigkeiten 17,42–17,60 ms im Mittel. Zehn Panelzyklen mit konstant 50/528 Nodes; Aufbau rund 309 ms inklusive zweier Renderframes. Keine FPS-/Heap-/Langzeitgarantie; bekannter SHOP-06-Shutdownbefund bleibt. Schutzvergleich und Dokumentationsprüfung ohne Befund, keine Gitveröffentlichung. Vollständige Befehle, Fehlversuche, Grenzen und manuelle Checkliste in godot/TESTING.md; Allgemeine Nutzerfreigabe siehe SBX-07; konkrete nicht belegte manuelle Methoden bleiben offen.
- **GitHub Issue:** Keiner verknüpft.

### SBX-07 – Sandbox menschlich beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Bedienung, Testkomfort, Spielgefühl und Darstellung auf eigenen Geräten prüfen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche Rückmeldung dokumentiert; keine unbekannten Personen, Geräte oder Methoden erfinden.
- **Tests / Probleme / nächster Schritt:** Nutzerfreigabe vom 31.10.2026 durch «commit push and merge» gemäss AGENTS.md: aktueller Stand geprüft und zufrieden. Keine konkreten Methoden, Prüfdauer, Geräte oder Personen genannt. Die allgemeine Abnahme ist dokumentiert; nicht nachgewiesene Einzelmethoden der [manuellen Checkliste](godot/TESTING.md#offene-menschliche-prüfung--sbx-07-nicht-zugeordnet) bleiben als solche offen. Veröffentlichung unter GIT-17.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Sieben Fähigkeiten und feste Fähigkeitenleiste

### ABIL-01 – Daten, Stufen und Shopintegration

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Sieben freigegebene Resources und zentrale Tasten-/Effektdaten in die bestehende Besitz-, Preis- und Shopverwaltung integrieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Preise, Stufen und Seltenheiten stimmen exakt. Angebote sind fest und eindeutig; Ladungen, Abklingzeiten und der Phönixverbrauch bei Upgrades werden korrekt verwaltet. Bestehende Produkte und Glück bleiben erhalten.
- **Tests / Probleme / nächster Schritt:** 35 neue Inventarfälle erfolgreich. Geprüft wurden die exakte Liste mit zwölf Produkten, alle 21 neuen Grundpreise, Stufen, dynamische Rundenpreise, drei feste und eindeutige Angebote, Maximalstufen, Kaufprüfungen des Guthabens und Glückprofile. Frost und Schockwelle können durch eine bewusste zweite Aktivierung erneut verwendet werden; Zeitlupe ist erst 20 Sekunden nach Effektende wieder verfügbar. Phönix-Upgrades erhalten den Verbrauch bereits genutzter Leben. Finale Gesamtsuite: 1330 erfolgreich, 0 fehlgeschlagen, 61 Suiten, Exit 0.
- **GitHub Issue:** Keiner verknüpft.

### ABIL-02 – Frost, Zeitlupe, Schockwelle und Raubtier

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Gegnerstatus und selektive Uhren implementieren; Projektile/aktive Felder von Körpern und Angriffsvorbereitungen trennen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Normale Gegner lassen sich einfrieren und betäuben. Der Bossfaktor 0,75, der Zeitlupenfaktor 0,5 und ihre Kombinationen gelten exakt. Zerstörbare Projektile werden entfernt, aktive Gefahren bleiben bestehen. Raubtier wirkt nur auf normale Gegnerkörper an der Oberfläche.
- **Tests / Probleme / nächster Schritt:** 25 neue Gegnerfälle erfolgreich; zuvor wurden 218 bestehende Domainfälle für Gegner und Bosse separat erfolgreich geprüft. Der finale Gesamtlauf mit 1330 erfolgreichen und 0 fehlgeschlagenen Fällen enthält auch diese Regressionen. Geprüft wurden Frost, Betäubung, 25 % Bossverlangsamung, 50 % Zeitlupe, Kombinationen, aktive Projektile und Felder, unterbrochene Warnungen, beschworene Gegner sowie das Entfernen normaler Gegnerkörper. Bereits vorhandene zeitlich begrenzte Gefahren bleiben erhalten, ohne ihren Erzeuger erneut erscheinen zu lassen. Leere Verweise auf Erzeuger und Statuszustände werden entfernt.
- **GitHub Issue:** Keiner verknüpft.

### ABIL-03 – Rückspulung und Phönix

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Begrenzten tatsächlichen Bewegungsverlauf und sichere Wiederherstellung der kompletten Schlange integrieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Rückspulung über 3/5/8 Schritte berücksichtigt Portale, Graben, Wachstum und sichere Ziele. Länge, Guthaben und Ladungen werden nicht zurückgesetzt. Der Schild hat Vorrang vor Phönix. Wiederbelebung erfolgt sicher; der Verbrauch gilt für den gesamten Durchlauf. Die Schutzdauer beträgt je Stufe 0,15/0,15/5 Sekunden.
- **Tests / Probleme / nächster Schritt:** 14 neue Domainfälle zum Bewegungsverlauf sowie die entsprechenden Prüfungen innerhalb der 36 Main-Fälle erfolgreich. Geprüft wurden exakt 3/5/8 Rückschritte mit 0,07 Sekunden je Schritt, Portale, Wachstum, vollständige Körperlänge, sichere Ersatzziele und abgewiesene Ziele. Unterirdische Zustände erstatten weder Nutzungen noch Zeit; Graben darf während der Rückspulung ablaufen. Phönix rettet nach Wand-, Selbst- und Gegnerkontakt; der Schild wird zuerst verwendet. Schutzzeiten von 0,15/0,15/5 Sekunden, legal frei werdende Schwanzzellen und sichere vollständige Körperzustände wurden geprüft. Danach gelten wieder die normalen tödlichen Kollisionen.
- **GitHub Issue:** Keiner verknüpft.

### ABIL-04 – Doppelgänger und eindeutige Apfelentnahme

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Unabhängige Geisterschlange mit begrenzter rasterbasierter Wegfindung und sichtbarer Bewegung implementieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Die Lebensdauer beträgt 8/12/18 Sekunden; auf Stufe 3 gilt der Geschwindigkeitsfaktor 1,25. Die Geisterschlange meidet Gefahren, Wände und ihren Körper. Echte normale beziehungsweise goldene Äpfel schreiben genau einmal 1 beziehungsweise 5 Guthabenäpfel gut, ohne Wachstum auszulösen. Konflikte mit Magnet und Fake-Äpfeln werden verhindert.
- **Tests / Probleme / nächster Schritt:** 19 neue Domainfälle zum Doppelgänger sowie entsprechende Main-Fälle erfolgreich. Geprüft wurden Breitensuche, Gefahren, eigener Körper, fehlende Wege, 8/12/18 Sekunden Lebensdauer und 25 % zusätzliches Tempo. Weitere Prüfungen betreffen 1/5 Guthabenäpfel ohne Wachstum, das Token der echten Apfelgeneration, Magnetreservierung, ausgeschlossene Fake-Entnahme sowie Tod und Ende des Helfers ohne Erstattung. Ein neuer Main-Fall sichert den Rundenschluss gegenüber einer gleichzeitigen Apfelaufnahme durch den Doppelgänger ab. Die Wegfindung läuft nur bei begrenzten Rasterschritten; es entstehen keine Nodes pro Effekt.
- **GitHub Issue:** Keiner verknüpft.

### ABIL-05 – Fähigkeitenleiste, Eingaben und Animationen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Feste Slots 1–7, passiven Phönix und Shift ausschliesslich für Graben integrieren. Begrenzte eigene Effekte und die Geisterdarstellung funktionieren in sechs Welten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Gesperrte und aktive Slots, Stufen, Ladungen und Abklingzeiten sind sichtbar; kein Spielfeld wird verdeckt. Kompakte und breite Formate, beide Bosse, Pause und die Eingabesperren in Menüs sind geprüft.
- **Tests / Probleme / nächster Schritt:** 8 neue Präsentationsfälle und 114 bestehende Darstellungsfälle erfolgreich. Die nativen Prüfungen ergaben 745 erfolgreiche und 0 fehlgeschlagene Kontrollen mit 24 Art-Bildern sowie 5340 erfolgreiche und 0 fehlgeschlagene Kontrollen mit 46 Main-Bildern. Codex hat alle 70 Bilder tatsächlich gesichtet; der Root-Agent zusätzlich zwei Main-Bildatlanten. Geprüft wurden sechs Welten, die Auflösungen 640 × 576, 1280 × 720 und 2560 × 1080, beide Bosse, vier Grabenstufen, Textbreiten und pixelgleiche Pause. Der tatsächliche aktive Doppelgänger bleibt auch mit `fade = 0` sichtbar; sanftes Auflösen und Rückspulung durch Portale sind geprüft. Der Fortschrittsbalken der Seitenleiste wurde um einen Pixel korrigiert; die 22 bestehenden Fälle waren danach erneut erfolgreich.
- **GitHub Issue:** Keiner verknüpft.

### ABIL-06 – Regression, Performance und Dokumentationsabschluss

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neue Domain-/Main-/Präsentationsfälle und bestehende Regression ausführen, native Bilder und begrenzte Leistungsproben dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Tatsächliche Befehle, Ergebnisse, Grenzen und Fehlversuche sind belegt; der Schutzvergleich umfasst 335 Dateien. TODO, JOURNAL, README, ROADMAP, SHOP, GRAPHICS und TESTING sind aktuell. Die neue ActiveArt-Selbsthaltung ist beseitigt; im finalen Gesamtlauf bleiben ausschliesslich die bekannten Shutdownwarnungen bestehen. Keine Gitveröffentlichung.
- **Tests / Probleme / nächster Schritt:** Gesamtlauf: 1330 erfolgreich, 0 fehlgeschlagen, 61 Suiten, Exit 0; davon 137 neue und 1193 bisherige Fälle. Die 18 erwarteten SQL-/Config-Negativdiagnosen und der bekannte SHOP-06-Shutdownbefund bleiben bestehen; keine Script- oder Parserfehler. Der konstante Einheitskreis beseitigt die zusätzliche ActiveArt-Ressource: final wieder 7 ObjectDB-Instanzen und 4 Resources statt 8/5. Native Prüfungen: 745/0 und 5340/0; die Leistungsprobe unter normalen Bedingungen ergab 576/0. Alle 70 PNG-Bilder wurden gesichtet. Bei 96 Segmenten mit Frost, Zeitlupe, Raubtier und Doppelgänger lag der Mittelwert bei rund 16,66 ms; im Extremfall mit zwölf Effekten und 480 Segmenten bei rund 24,66 ms. Daraus folgt keine FPS- oder Langzeitgarantie. Das Audit umfasst 335 Ausgangsdateien, 303 geschützte Dateien, 29 neue Pfade, 143 UIDs und 160 TODO-IDs. Der bisherige Journalinhalt, 298 eingefrorene Produkt- und Testhashes, HEAD und Index sind erhalten. Vollständige Nachweise, Fehlversuche und die manuelle Checkliste stehen in godot/TESTING.md; ABIL-07 bleibt separat offen. Keine Gitveröffentlichung.
- **GitHub Issue:** Keiner verknüpft.

### ABIL-07 – Neue Fähigkeiten menschlich beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Spielgefühl, Tasten/Leiste, Legendär-/Rückspuleffekte und Zusammenspiel auf eigener Umgebung beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche Rückmeldung dokumentiert; keine unbekannten Personen, Geräte oder Methoden erfinden.
- **Tests / Probleme / nächster Schritt:** Nutzerfreigabe vom 31.10.2026 durch «commit push and merge» gemäss AGENTS.md: aktueller Stand geprüft und zufrieden. Keine konkreten Testmethoden, Geräte, Prüfdauer oder Personen genannt. Die allgemeine Abnahme ist dokumentiert; einzelne nicht nachgewiesene Methoden der [manuellen Checkliste](godot/TESTING.md#offene-menschliche-prüfung--abil-07-nicht-zugeordnet) bleiben als solche offen. Veröffentlichung separat unter GIT-16.
- **GitHub Issue:** Keiner verknüpft.

## Aktuelle Veröffentlichung

### GIT-19 – Extrem mit guthabenabhängiger Startlänge veröffentlichen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Geprüften aktuellen Extremstand samt schnellerer/grösserer Gegner, zusätzlicher Startlänge, Shop-/Sandboxanbindung, Tests und Dokumentation committen, pushen und per Pull Request nach main mergen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Gitaktionen und Dokumentation durch Codex.
- **Abschlusskriterien:** Nutzerfreigabe dokumentiert, geprüfte Dateien ohne lokale Artefakte veröffentlicht, exakter PR-Head normal gemergt, lokaler und entfernter main synchron und Arbeitsbaum sauber.
- **Tests / Probleme / nächster Schritt:** 55 geprüfte Dateien als 70e148dbb4b6d8c66c1bdf68faa841d8c08cf806 committet/gepusht. [PR #22](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/22) nach geprüftem Head/Basis/Mergefähigkeit normal gemergt: 786737c89092221f50d6b84a7f8e3128a27234b7. Lokaler main per Fast-forward identisch zu origin/main, Mergeinhalt identisch zum Featurecommit; Arbeitsbaum sauber vor diesem Ergebnisnachtrag. 357 finale Produkt-/Test-/Resourcehashes auch nach Git-Zeilenendennormalisierung bestätigt. Vorhandene 1507/0 und anschliessend 157/0 sowie native 61/0 unverändert; keine neuen umfangreichen Tests. GitHub statuses=[]/workflow_runs=[], kein CI-Erfolg behauptet. Ergebnisnachtrag ausschliesslich TODO/JOURNAL wird ebenfalls committet/gepusht; anschliessend finaler Statusabgleich. Bekannte Testgrenzen bleiben dokumentiert.
- **GitHub Issue:** Keiner verknüpft.

### GIT-18 – Startreparatur dokumentieren und veröffentlichen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Nutzerfreigabe und verifizierte Wiederherstellung der Startdateien dokumentieren, committen, pushen und nach main mergen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Gitprüfung, Ausführung und Dokumentation durch Codex.
- **Abschlusskriterien:** Ausschliesslich den aktuellen geprüften Unterschied veröffentlichen; keine bestehenden Inhalte verlieren. PR-Head und Mergefähigkeit prüfen, normal mergen, lokalen main und Remote-Synchronität sowie sauberen Arbeitsbaum nachweisen.
- **Tests / Probleme / nächster Schritt:** Drei Reparatur-/Freigabedokumentationen als ffac69494e413c44d0d5d936b8c0a809640c8fa3 committet und gepusht. [PR #21](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/21) nach Head-/Basis-/Mergefähigkeitsprüfung normal gemergt: a8cb86484e3fccfee01b5210246d6b929b0ba2b8. Lokaler main per Fast-forward aktualisiert; kompletter Mergeinhalt identisch zum Featurecommit, Arbeitsbaum sauber und HEAD gleich origin/main vor diesem Ergebnisnachtrag. Alle 373 übrigen Dateien nach Git-Zeilenendenvergleich unverändert, kein neuer Produkt-/Testcode. Vorhandene 152 Funktionstests und 104 native Kontrollen erfolgreich; keine umfangreichen neuen Tests. GitHub meldet leere Status-/PR-Workflowlisten, kein CI-Erfolg behauptet. Reiner Ergebnisnachtrag in TODO/JOURNAL separat committen und pushen; danach finalen Gitstatus und Remote-Synchronität prüfen.
- **GitHub Issue:** Keiner verknüpft.

### GIT-17 – Sandbox und Testmodus veröffentlichen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Den ausdrücklich freigegebenen Sandboxstand samt Tests und Dokumentation committen, pushen und nach main mergen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Gitprüfung, Ausführung und Dokumentation durch Codex.
- **Abschlusskriterien:** Freigegebenen Umfang unverändert veröffentlichen; PR-Head und Mergefähigkeit prüfen, normal mergen und lokalen main sowie sauberen Gitstatus und Remote-Synchronität nachweisen.
- **Tests / Probleme / nächster Schritt:** 32 freigegebene Dateien als e9e74eddc60209a75eddddd111c897b83e9ca4fb committet und gepusht. [PR #20](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/20) mit geprüftem Head und Mergefähigkeit normal gemergt: 97d1fa1972ec85b2af24dd850da91e12c8d0547a. Lokaler main per Fast-forward aktualisiert; kompletter Mergeinhalt identisch zum Featurecommit, Arbeitsbaum sauber und HEAD gleich origin/main vor diesem Ergebnisnachtrag. 310 getestete Produkt-/Testdateien weiterhin unverändert unter Berücksichtigung von Git-Zeilenenden. GitHub meldet keine Commitstatuses und keine PR-Workflowläufe; kein CI-Erfolg behauptet. Vorhandener Gesamtlauf 1429/0, keine umfangreichen neuen Tests. Ergebnisnachtrag ausschliesslich TODO/JOURNAL separat committen und pushen, dann finalen Gitstatus und Remote-Synchronität prüfen. Bekannte SHOP-06-, Leistungs- und nicht belegte manuelle Grenzen bleiben dokumentiert.
- **GitHub Issue:** Keiner verknüpft.

### GIT-16 – Sieben Fähigkeiten und feste Leiste veröffentlichen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Den ausdrücklich freigegebenen Stand der sieben Fähigkeiten samt Leiste, Tests und Dokumentation committen, pushen und nach main mergen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Gitprüfung, Ausführung und Dokumentation durch Codex.
- **Abschlusskriterien:** Freigegebenen Umfang unverändert veröffentlichen; erwarteten PR-Head und Mergefähigkeit prüfen, normales Merge ausführen, lokalen main abgleichen und sauberen Gitstatus sowie Remote-Synchronität nachweisen.
- **Tests / Probleme / nächster Schritt:** 61 freigegebene Dateien als 1ac24783d38ee1ed816f25dc9cc7104567719ff4 committet und gepusht. [PR #19](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/19) mit geprüftem Head und Mergefähigkeit normal gemergt: 5c4fc2f3aa5eaabf2869d81cfbfc764f0a0051e1. Lokaler main per Fast-forward aktualisiert; vollständiger Mergeinhalt identisch zum Featurecommit, Arbeitsbaum sauber und HEAD gleich origin/main vor diesem Ergebnisnachtrag. 298 getestete Produkt-/Testdateien weiterhin unverändert. GitHub meldet keine Commitstatuses und keine PR-Workflowläufe; kein CI-Erfolg behauptet. Vorhandener Gesamtlauf 1330/0, keine umfangreichen neuen Tests. Die neun extern umbenannten Dateien sind ohne Inhaltsverlust wiederhergestellt. Ergebnisnachtrag ausschliesslich TODO/JOURNAL wird separat committet und gepusht; abschliessender Statusabgleich folgt. Bekannte SHOP-06- und Extremleistungsgrenzen bleiben dokumentiert.
- **GitHub Issue:** Keiner verknüpft.

### GIT-15 – Dynamische Preise und Graben samt Balancing veröffentlichen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Geprüfte dynamische Shoppreise, Graben und die anschliessenden Graben-/Magnet-Balancingänderungen samt Tests/Dokumentation committen, pushen und nach main mergen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Gitprüfung, Ausführung und Dokumentation durch Codex.
- **Abschlusskriterien:** Exakt freigegebenen Umfang veröffentlichen; normalen PR-Merge mit erwartetem Head ausführen; Inhalt, finalen Gitstatus und Remote-Synchronität prüfen und tatsächliche SHAs/PR dokumentieren.
- **Tests / Probleme / nächster Schritt:** 47 freigegebene Dateien in84e55491acf585c0657c1d7ebc519729480d973c committet/gepusht. [PR#18](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/18) nach Head-/Base-/Mergefähigkeitsprüfung normal gemergt:4b0314be30ed54f63289b81c1d4c6e5ad7a6392a. Lokaler main per Fast-forward aktualisiert; vollständiger Mergeinhalt exakt gleich Featurecommit, Arbeitsbaum sauber und HEAD=origin/main vor diesem Ergebnisnachtrag. GitHub statuses=[]/workflow_runs=[], keine CI-Erfolge behauptet. Finale Nachtragsprüfung197Links/132UIDs/153TODO-IDs ohne Befund; Produkt-/Testcode unverändert. Fehlende lokale Gitkonfiguration aus geprüften Kopien wiederhergestellt; bekannte SHOP-06-Grenze bleibt dokumentiert. Ergebnisnachtrag ausschliesslich TODO/JOURNAL wird separat committet/gepusht und der abschliessende Gitstatus geprüft.
- **GitHub Issue:** Keiner verknüpft.

## 0. Aktueller Auftrag: Graben-Buff und Magnet-Nerf

### BALANCE-01 – Reichweiten, Grabladungen und HUD anpassen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Ausschliesslich Graben auf 3/5/8 Felder beziehungsweise 5 Sekunden und 2/2/3/3 Verwendungen je Runde setzen; Magnetradius auf 1/2/3 reduzieren. Das HUD zeigt verbleibende und maximale Verwendungen; jede neue Runde füllt sie vollständig auf.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Alle Stufen und Ladungen korrekt; keine Entnahme bei abgewiesener Aktivierung, während eines bereits aktiven Grabens oder in Menüs. Erneutes Graben erhält die Segment- und Lochhistorie. Preise 10/14/18/24 und 4/6/10, dynamische Steigerung, Goldbonus und bestehende Kollisions- und Fluganimation unverändert.
- **Tests / Probleme / nächster Schritt:** Finale Gesamtsuite 1193/0 in 55 Suiten, Exit 0. Graben-Fokus55/0 und Glück/Magnet41/0, beide stderrleer. Native5605/0/56gesichteteBilder in sechs Welten und drei Formaten. Alle Stufen/Ladungen/Rundennachladungen, erhaltene Kollisionen, Fluganimation und Goldbonus geprüft; Preise unverändert. Falsche neue Schwanz-Testerwartung korrigiert und ursprünglichen Fehlversuch erhalten.
- **GitHub Issue:** Keiner verknüpft.

### BALANCE-02 – Regression und Balancingnachweise abschliessen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Alle neuen Werte und Resetpfade sowie die erhaltenen Animationen prüfen, den aktuellen Stand in Anleitung, Shop, Roadmap und Tests dokumentieren, alte Beiträge und Historie erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Tests und Grenzen tatsächlich nachgewiesen; TODO/JOURNAL aktuell, betroffene andere Systeme gegenüber Aufgabenbeginn unverändert; keine eigenständigen Gitaktionen.
- **Tests / Probleme / nächster Schritt:** Abschlussaudit335Ausgangsdateien/316geschützt/197lokaleLinks/132UIDs/152TODO-IDs ohne Befund. Vorheriger unveröffentlichter Preis-/Grabauftrag und alte Journalbytes erhalten; kein neuer Produktdateipfad, kein Commit/Push/Merge. Controller, Rules, Gegner/Bosse, Preisformel, Skins und vollständige Flug-/Geometrieanimation bytegleich zum Aufgabenbeginn; Art nur begrenzte Lochausgabe4→6. Bekannter SHOP-06-Shutdownbefund separat dokumentiert, keine neuen Scriptfehler. Menschliche Prüfung bleibt BURROW-04.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Dynamische Preise und Graben

### PRICE-01 – Rundenabhängige Preise zentral berechnen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Alle bestehenden Grundpreise unverändert mit 4 % je Folgerunde verrechnen und aufrunden. Anstehende Runde = abgeschlossene Runde + 1; angezeigte und abgebuchte Preise je Shopbesuch einfrieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Zentrale konfigurierbare Formel, exakte ganze Preise, feste Angebote/Preise, korrekte Walletguards; keine Änderung an Grundpreisen, Seltenheiten oder Währung.
- **Tests / Probleme / nächster Schritt:** Neue 17 Preisfälle und 76 bestehende Domainfälle bestanden. Frühe/mittlere/späte Runden, 320 Kombinationen aus 16 Grundpreisen und 20 Runden, eingefrorene Käufe und unveränderte Zufallsprofile geprüft. Finale Gesamtsuite 1190/0 in 55 Suiten, Exit 0; Preis-/Shopdokumentation abgeschlossen.
- **GitHub Issue:** Keiner verknüpft.

### BURROW-01 – Aktivierung und segmentgenaue Untergrundregeln

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Graben episch mit vier Stufen, Preisen 10/14/18/24, Shift und einmaliger Nutzung je Runde implementieren. Strecken 2/4/6, danach 5 aktive Sekunden; Tiefe pro Körpersegment und sichere Trennung der Kollisionsansichten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Exakte Distanzen/Zeit/Pause/Reset, oberirdische Restsegmente verwundbar, Untergrund vor Oberflächenangriffen geschützt. Selbstkontakt und gefährliches Auftauchen trotz Schild tödlich; Portal/FIFO/Tempo erhalten; keine Apfelentnahme oder Magnetbelohnung unterirdisch.
- **Tests / Probleme / nächster Schritt:** 14 neue Zustandsfälle sowie 73 bestehende Regel-/Status-/Rundenfälle und 17 Preisfälle zusammen 104/0. Finale Main-Integration 31 neue +90 bestehende Fälle =121/0, Exit 0 / stderr leer. Die zwei anfänglichen Fixturefehler korrigiert und ursprüngliche Logs erhalten; keine Produktänderung dafür. Sieben Gegnerdateien unterscheiden sich nach Rücknahme des Kontaktfilters exakt nicht vom Ausgangsstand. Finale Gesamtsuite 1190/0, keine Scriptfehler.
- **GitHub Issue:** Keiner verknüpft.

### BURROW-02 – Segmentdarstellung und Shift-HUD

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Stufenweise Ein-/Austrittslöcher, sichtbare dunkle Silhouette mit violettem Rand, weltabhängige Partikel und Anzeige für Stufe/Shift/Restfelder beziehungsweise Countdown.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Flüssige per-segmentale Darstellung in sechs Welten, Portalpfade und Skins erhalten, Pause/HUD/kleine und breite Bossansichten korrekt, begrenzte Effekte und angemessene lange Körperleistung.
- **Tests / Probleme / nächster Schritt:** 7 neue Präsentationsfälle mit zusätzlichen Regressionserwartungen bestanden. Final 24856 native Darstellungs- und1115Main-/Boss-HUDkontrollen,41Bilder gesichtet, beide Exit0/stderrleer. Engpass der ersten 240-Segment-Variante94ms behoben: geordnetes Farbprofil und bestehendes LOD, saubere Kurzprobe16,654ms gegenüber16,651ms Oberfläche. Letzter Bildlauf16,790ms, mögliche Überlagerung mit Mainaufnahmen offengelegt. Alle Leistungsgrenzen und Zwischenversuche in godot/TESTING.md; keine Geräte-/FPS-Garantie.
- **GitHub Issue:** Keiner verknüpft.

### BURROW-03 – Regression und Dokumentationsabschluss

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neue Preis-/Grabfälle, bisherige Fähigkeiten und beide Bosse prüfen, native Bilder/Leistungsgrenzen und tatsächliche Beiträge dokumentieren; Schutz anderer Systeme und bestehender Texte nachweisen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Passende automatisierte/native Ergebnisse, bekannte Warnungen und Fehlversuche nachvollziehbar; TODO/JOURNAL/README/ROADMAP/SHOP/GRAPHICS/TESTING aktuell, menschliche Prüfung separat, keine Gitveröffentlichung.
- **Tests / Probleme / nächster Schritt:** Final1190/0 in55Suiten/Exit0,69neueFälle. Bekannter SHOP-06-Shutdownbefund7ObjectDB/4Resources/PagedAllocator bleibt,18erwarteteSQL-/Config-Negativdiagnosen, keineScript-/Parserfehler. Native25971/0/41Bilder und vollständige Dokumentation einschliesslich Fehlversuchen/Leistungsgrenzen. Audit320Ausgangsdateien/289geschützt/193Links/132UIDs/150TODO-IDs ohne Befund; alteJournalbytes/HEAD/Index und bestehende Ressourcen/Balance/Raritäten erhalten.14inhaltsgleich umbenannte Dateien nur auf erwartete Namen zurückgeführt. Branchfeature/burrow-dynamic-prices, keine Gitaktionen; BURROW-04 separat offen.
- **GitHub Issue:** Keiner verknüpft.

### BURROW-04 – Graben und neue Preise menschlich beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Eingaben, Loch-/Segmentübergänge, Gefahr beim Auftauchen, Shoppreise und Spielgefühl in sechs Welten auf eigener Umgebung beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche Rückmeldung dokumentiert; keine unbekannten Personen, Geräte oder Methoden erfinden.
- **Tests / Probleme / nächster Schritt:** Nutzer schreibt am 31.10.2026 «commit, push and merge»; gemäss AGENTS allgemeine menschliche Prüfung/Zufriedenheit und ausdrückliche Gitfreigabe für dynamische Preise, Graben und das aktuelle Balancing. Konkrete Personen, Geräte, Dauer oder Einzelmethoden wurden nicht genannt. Detailcheckliste ohne eigenen Nachweis; Gitabschluss unter GIT-15.
- **GitHub Issue:** Keiner verknüpft.

## Vorherige Veröffentlichung der vier Power-ups

### GIT-14 – Geprüfte Power-ups committen, pushen und mergen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Den geprüften aktuellen Stand mit Schutzschild, Wandportal, Glück, Goldapfel und Apfelmagnet samt Tests/Dokumentation veröffentlichen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Gitprüfung und Ausführung durch Codex.
- **Abschlusskriterien:** Genau geprüften Umfang committen und pushen, PR nach main ohne Forcepush mergen; Inhalt, finalen Gitstatus und Remote-Synchronität prüfen; tatsächliche SHAs/PR dokumentieren.
- **Tests / Probleme / nächster Schritt:** 48 geprüfte Dateien in da34ea435d8022537d27e0e2ab13007b9764cfff committet und gepusht; PR #17 nach Head-/Base-/Mergefähigkeitsprüfung normal gemergt, Merge 6f9935bf777d236905ab99b8e6ee108fd7f7ecd6. Lokaler main per Fast-forward synchronisiert; vollständige Inhaltsgleichheit mit Featurecommit und sauberer Arbeitsbaum vor Ergebnisnachtrag bestätigt. GitHub statuses=[]/workflow_runs=[], keine CI-Erfolge behauptet. Allgemeine Nutzerfreigabe dokumentiert; vorhandene 1121/0-Tests und bekannte SHOP-06-Grenzen unverändert. Ergebnisnachtrag nur TODO/JOURNAL zusätzlich committen/pushen; finalen sauberen synchronen Zustand prüfen.
- **GitHub Issue:** Keiner verknüpft.


## 0. Aktueller Auftrag: Glück, Goldapfel und Apfelmagnet

### LUCK-01 – Zwei weitere Produkte und Glückprofile

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Glück und Apfelmagnet mit drei Stufen in der vorhandenen Resource-/Shop-/Besitzverwaltung ergänzen; eine kombinierte Goldchance, unveränderte feste Angebote und exakte Glückprofile.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Preise 7/9/16 und 4/6/10, Raritäten, nächste Beschreibungen, Maxlevel/Reset/Rundenerhalt; alle Chancen und Ticketprofile geprüft; Schild/Portal erhalten.
- **Tests / Probleme / nächster Schritt:** Neue 18 Domainfälle sowie 24 bestehende Fähigkeits- und 34 Shopfälle bestanden, Exit 0 / stderr leer. Der Nutzer bestätigt für Stufe 3 «nochmal 1/5» als ×1,2 aller höheren Stufen; genaue Tabelle in godot/SHOP.md. Finale Gesamtsuite 1121/0 in 51 Suiten, Exit 0. Keine neue Spielabnahme; LUCK-04 bleibt separat offen.
- **GitHub Issue:** Keiner verknüpft.

### LUCK-02 – Goldapfel und sichtbarer reservierter Magnetflug

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Eigenständiges Goldapfeldesign, genau 5 Walletguthaben / 1 Zähler / 1 Wachstum; Radius 2/4/6, weicher Flug zum bewegten visuellen Kopf, exklusive Reservierung gegen Gegner und doppelte Belohnung.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Ankunft entscheidet einmalig die Belohnung; freie Rasterbewegung/FIFO/Pause/Rundengrenzen korrekt; Fake/Dieb/Schatten/Classic erhalten; sechs Welten und begrenzte Effekte geprüft.
- **Tests / Probleme / nächster Schritt:** Final 14 Modell- und 23 echte Mainfälle bestanden, Exit 0 / stderr leer, einschliesslich fast vollem Brett. Wachstum mit dem nächsten gültigen Schritt vermeidet überlappende Körperzellen. Native 2909 Bild-/Mechanik- plus 393 Leistungskontrollen, 48 gesichtete Bilder, beide Exit 0 / stderr leer. Sechs Welten, 33 konstante Nodes und begrenzte Effekte geprüft; finale Gesamtsuite 1121/0. Grenzen in godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### LUCK-03 – Regression und nachvollziehbare Dokumentation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Gesamttests, neue Mechanikfälle und native Sechswelt-/Leistungsproben ausführen; bisherige unveröffentlichte Schild-/Portaländerungen erhalten; TODO/JOURNAL/SHOP/README/ROADMAP/GRAPHICS/TESTING aktualisieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Ausführung durch Codex.
- **Abschlusskriterien:** Tatsächliche Befehle/Resultate/Grenzen/Fehlversuche dokumentiert; geschützte Dateien und frühere Journaltexte erhalten; manuelle Abnahme separat; keine Gitaktionen.
- **Tests / Probleme / nächster Schritt:** Finale Gesamtsuite 1121/0 in 51 Suiten, Exit 0; bekannter SHOP-06-Ressourcenwarnbefund bleibt. Neue 55 Fälle plus gezielte alte Regressionen und 3302 native Kontrollen/48 Bilder bestanden. Abschlussaudit: 291 geschützte Dateien, 189 lokale Links, 125 Script-UIDs und 144 TODO-IDs ohne Befund; Journalhistorie, HEAD und Index erhalten. TESTING 2.md mit unverändertem Ausgangsinhalt auf erwarteten Namen godot/TESTING.md zurückgeführt. Fehlversuche und Leistungs-/Abnahmegrenzen dokumentiert. Keine Gitaktionen.
- **GitHub Issue:** Keiner verknüpft.

### LUCK-04 – Glück und Magnet menschlich beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Goldmaterial, sichtbarer Flug bei Tempo/Turns/Portalen, Shoptexte und Spielgefühl in sechs Welten auf dem eigenen Gerät beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche Rückmeldung dokumentiert; keine erfundenen Personen/Geräte/Testmethoden.
- **Tests / Probleme / nächster Schritt:** Nutzer schreibt am 30.10.2026 «commit push and merge»; gemäss AGENTS allgemeine menschliche Prüfung/Zufriedenheit und ausdrückliche Gitfreigabe für den aktuellen Stand. Keine konkreten Personen, Geräte, Dauer oder Einzelmethoden genannt. Die detaillierte manuelle Checkliste bleibt ohne eigenen Nachweis; Gitabschluss unter GIT-14.
- **GitHub Issue:** Keiner verknüpft.


## Vorheriger Auftrag: Schutzschild und Wandportal

### PU-01 – Zwei Definitionen und aufwertbare Fähigkeiten integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Ausschliesslich Schutzschild(Selten,6/8/12Äpfel) und Wandportal(Gewöhnlich,5/6/11) mit je drei Stufen in die bestehende Resource-/Shop-/Besitzverwaltung einfügen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Nächste Preise/Beschreibungen/Stufen korrekt, feste einzigartige Angebote mit unveränderten Seltenheitsgewichten/Fallback. Schild schützt Gegner/Angriffe, abStufe2Selbstkontakt und abStufe3Regeneration20aktiveSekunden; Portal1/2/unbegrenztLadungen. Maximalstufen verschwinden, Wallet/Kaufguards/Lifecycle/Runreset erhalten.
- **Tests / Probleme / nächster Schritt:** 24/0neueDomainfälle,22/0Appfälle und bestehendeShopregression erfolgreich. EchteResources/Shopaktionen/Preise/Stufen/Maxima/Wallet/Fallback, SchildgegenKörper/Laser/Projektil/Bosse,20sRegeneration/Freeze/Runreset und Portal1/2/unbegrenzt geprüft. Nur zwei Produktionprodukte; Wahrscheinlichkeiten/Wallet erhalten. Kein Audiosystem, deshalb kein neuer Sound-Unterbau. Allgemeine Regression/Shutdownnachweis unter PU-03, menschliche Abnahme PU-04 offen.
- **GitHub Issue:** Keiner verknüpft.

### PU-02 – Kollisionspriorität und geteilte Portaldarstellung prüfen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Wandteleport vor Ziel-Selbst-/Gegnerprüfung, kurze Schildschutzphase und kontrollierten Selbstkontaktabbruch implementieren. Interpolierte Segmente nacheinander an beiden Rändern zeichnen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Keine Wandrettung durch Schild/keine Gegnerimmunität durch Portal. Kein Doppelverbrauch, kein Körperüberlappen, ungültige Selbstschritte abbrechen und Inputbereinigung. Vier Teleportrichtungen, Segmentfolge/konstante Länge/Richtung, kein quergezogener Ribbon. Effekte/HUD/Pause/Recharge in sechs Welten performant, ohne Eingabesperre oder neue Kollisionsflächen.
- **Tests / Probleme / nächster Schritt:** Native50229/0Kontrollen/46PNG/88Splitmeshes/Exit0/stderrleer; zusätzlich230/0/4Bossbilder/Exit0. VierRichtungen×sechsWelten,100Segment-Körper,0,75Zwischenpose, echteZielkollision mit/ohneSchild, Selbstkontakt ohneÜberlagerung und Folgeeingabe erfolgreich. Alle50Bilder durchCodex betrachtet, keine offenen Grafikbefunde. KurzenativeProbenØ16,65ms mitEffekten,100Segmente18,13ms/max19,71;35Nodeskonstant,8Ereignissemax. KeinLangzeit-/Hardware-/MonitorFPS-Nachweis. NeueHUD-Barüberdeckung behoben, Pause/Cleanup geprüft; PU-04offen.
- **GitHub Issue:** Keiner verknüpft.

### PU-03 – Regression, Dokumentation und Schutzvergleich abschliessen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neue Domain-/App-/Grafikfälle sowie verfügbare Gesamtsuite ausführen und tatsächliche Ergebnisse/Grenzen dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Bosse/andere Gegner/Shopwahrscheinlichkeiten/Runden/Classic/Display geschützt. Ein-/Austritt/Zielkollision/Regen/Pause/Shop/Upgrade/Reset geprüft; native Bilder und begrenzte Leistungsprobe. TODO/JOURNAL/ROADMAP/SHOP/TESTING aktuell, keine Gitveröffentlichung.
- **Tests / Probleme / nächster Schritt:** FinaleGesamtsuite1066/0 in48Suiten/Exit0,1020bestehende+46neueFälle. Ein Zwischenlauf mit nativenShutdownabbruch nach allen bestandenenAssertions dokumentiert; nach expliziter Freigabe der letztenSuitenreferenzen erneuterExit0. BekannterSHOP-06-Befund7ObjectDB/4Resources/PagedAllocator bleibt, keineScript-/Parserfehler. Native50229/0/46PNG plus230/0/4Bossbilder, beideExit0/stderrleer; alle50Bilder betrachtet.275geschützteDateien/184Links/120UIDs/140TODO-IDs, alteJournaltexte/HEAD/Index geprüft. AlteCustom-Shopfixtures explizitisoliert, echteProduktion separatgetestet, keine altenAssertionsentfernt. Anleitung/Entscheidungen/Fehlversuche/Leistungsgrenzen dokumentiert. KeineGitaktionen; PU-04offen.
- **GitHub Issue:** Keiner verknüpft.

### PU-04 – Schild und Portal im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Beide Fähigkeiten, Aufwertungen und Effekte auf eigenem Gerät in sechs Welten einschliesslich beider Bossrunden beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche menschliche Rückmeldung dokumentiert; keine nicht genannten Methoden/Geräte/Personen erfinden.
- **Tests / Probleme / nächster Schritt:** Nutzer schreibt am 30.10.2026 «commit push and merge»; gemäss AGENTS allgemeine menschliche Prüfung/Zufriedenheit und ausdrückliche Gitfreigabe für den aktuellen Stand. Keine konkreten Personen, Geräte, Dauer oder Einzelmethoden genannt. Die detaillierte manuelle Checkliste bleibt ohne eigenen Nachweis; Gitabschluss unter GIT-14.
- **GitHub Issue:** Keiner verknüpft.


## Vorheriger Auftrag: Bewegungsfehler Runde3 und Performance Runde18

### GIT-13 – Verfolgerkorrekturen und Gravitationsoptimierung veröffentlichen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Geprüfte starre Verfolgerdrehung, Spawnkorrektur und Gravitationsoptimierung samt Tests/Dokumentation committen, pushen und über Pull Request nach main mergen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Ausdrückliche Nutzerfreigabe dokumentiert; nur geprüften17-Dateien-Umfang veröffentlichen. Aussagekräftiger Commit/PR, erwarteten Head beim Merge prüfen, main synchronisieren und sauberen Gitstatus bestätigen. Ergebnisse in TODO/JOURNAL festhalten, keine zusätzlichen Produktänderungen oder umfangreichen Tests.
- **Tests / Probleme / nächster Schritt:** Nutzerfreigabe «commit push and merge» gemäss AGENTS; konkrete menschliche Einzelmethoden nicht genannt. Featurecommit7c108ad5e7137697776eb01129a52ea03be0d64f erstellt/gepusht; [PR#16](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/16) mit erwartetemHead normal gemergt: b15a0e6ec8884493ba02ef42730a6748158df345. Lokaler main perFast-forward identisch zu origin/main; Mergeinhalt exakt Featurecommit, Arbeitsbaum vor Ergebnisnachtrag sauber. Vorhandene1020/0Tests,96/0Rendering,98735/0Native und475/0Profil geprüft; kein neuer Laufzeittest. Abschlussaudit283geschützte Dateien/177Links/116UIDs/136TODO-IDs ohne Befund;17Pfade exakt gestaged. GitHub statuses=[]/workflow_runs=[], kein CI-Erfolg behauptet. Nur Ergebnisnachtrag TODO/JOURNAL zusätzlich committen/pushen; bekannte SHOP-06/ADJUST-06 bleiben separat dokumentiert.
- **GitHub Issue:** Keiner verknüpft.

### REPAIR-01 – Horizontal feststeckenden Verfolger verhindern

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Tatsächliche Vier-Richtungs-Rasterbewegung und vertikale Verfolgung wiederherstellen; vorherige starre Drehanimation erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Reproduzierte Ursache mit Modelltest; echte Schritte in vier Richtungen, vertikale Zielwechsel, gültige Rand-/Eckstarts und schnelle Turns geprüft. Tempo,8Kollisionszellen, Bewegungsinterpolation und sechs Designs erhalten; keine Änderung anderer Gegner.
- **Tests / Probleme / nächster Schritt:** Neuer21erModelllauf erfolgreich,200/200Seedstarts mit tatsächlichem vertikalem Erstschritt; vor Fix18/2Fälle,10von200Starts vertikal blockiert. Innenraum führte bereits vorher alle vier Richtungen aus. Ursache war der horizontal zulässige4×2-Startanker y18 ohne passenden2×4-UP/DOWN-Schritt; nur diese unbeweglichen Starts werden ausgeschlossen. Vollständiger erreichbarer Zustandsgraph, echte vertikale Snakeverfolgung,20Turns, Tempo/Kollision/Warnrecheck/Ränder erfolgreich; bestehende Enemy/Rebalance/Turnfälle84/0. Der vorherige reine Viewfix verursachte den Modellfehler nicht und bleibt erhalten. Menschliche Prüfung separat REPAIR-04.
- **GitHub Issue:** Keiner verknüpft.

### REPAIR-02 – Gravitationsfelder anhand nativer Messungen optimieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Framedrops der Runde18 mit echter Hauptszene und Renderer messen, nachgewiesene Engpässe gezielt beheben und Vorher/Nachher vergleichen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Erste/wiederholte/maximal40Feldzellen mit zusätzlichen Effekten in sechs Welten nativ messen; unveränderte Grafikqualität und Mechanik prüfen.3×3-Körper, Feldflächen, Warn-/Wirkzeiten, Tempoeffekt und Sicherheitsprüfungen erhalten. Messmethode und Grenzen dokumentieren.
- **Tests / Probleme / nächster Schritt:** Hauptengpass Renderaufrufe für geglättete Bögen/Warnmarker, zusätzlicher480-Anker-Scan. Finale identische native396Frameprobe über6Welten×3Zyklen475/0: Warnphase117,09→26,35msØ, Aktivierung77,07→21,57, aktiv65,16→19,74; Aktivmaximum106,21→24,78. Drawcalls2808→565Warn/1516→412aktiv. Neun wiederverwendbare View-Meshes, gleiche Geometrie/Farben/Zeiten/Anzahl; finale98735/0Grafik-/Pause-/Cachekontrollen/36Bilder/8betrachteteAtlanten, alle9Meshes nachViewfreefreigegeben. Standortsuche isoliert22,143→0,197msØ, identische Kandidaten/Seedziele/RNG. Synthetischer24Ereignis-Stress weiterSpitzenbis65,82ms und bekannte ADJUST-06-Polygonlogs; keine60FPS-/Langzeitgarantie. Menschliches Spielgefühl REPAIR-04 offen.
- **GitHub Issue:** Keiner verknüpft.

### REPAIR-03 – Regression, Schutzvergleich und Nachweise abschliessen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neue Modelltests registrieren, verfügbare Gesamtsuite ausführen, native Messungen/Bilder prüfen und tatsächliche Grenzen dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Bestehende Tests einschliesslich Bosse/Shop/Gravitation/Animation erhalten und erfolgreich; Schutzvergleich zur294-Dateien-Ausgangsbasis einschliesslich vorheriger uncommitteter Drehanimation. TODO/JOURNAL/TESTING aktuell, menschliche Prüfung separat offen; keine Git-Veröffentlichung.
- **Tests / Probleme / nächster Schritt:** Gesamtsuite1020/0 in46Suiten/Exit0,983bestehende+37neue Fälle. Nach abschliessendem reinen MeshAA-Detail nochmals Renderingregression96/0 und native98735/0/36PNG sowie finales Profil475/0; kein erneuter Gesamtlauf behauptet.18erwartete Negativdiagnosen und bekannter SHOP-06-Shutdown erhalten, keine neuen Script-/Parserfehler.283geschützteBaselinepfade unverändert; vorheriger Chasertransform und alle anderen Zeichen-/Feuerzweige nachgewiesen erhalten.18Dokus/177Links/116UIDs/135TODO-IDs, Journalhistorie/HEAD/Index und Diff geprüft; Nachweise/Probleme/AA-Versuche in TESTING/JOURNAL. Keine Gitaktionen; REPAIR-04 separat offen.
- **GitHub Issue:** Keiner verknüpft.

### REPAIR-04 – Beide reparierten Runden im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Runde3 mit hauptsächlich vertikal bewegter Schlange und Runde18 mit ersten/wiederholten Gravitationsfeldern in sechs Welten auf eigenem Gerät spielen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche menschliche Rückmeldung zu Vier-Richtungs-Verfolgung, konstantem Drehkörper, Frametimes/Spielgefühl und korrekt zurückgesetztem Gravitytempo dokumentiert.
- **Tests / Probleme / nächster Schritt:** Allgemeine menschliche Freigabe durch Nutzerauftrag «commit push and merge» vom30.10.2026 gemäss AGENTS dokumentiert. Konkrete Personen, Geräte, Dauer und einzelne Prüfschritte nicht genannt; deren Durchführung wird nicht behauptet. Technische Nachweise und weiter nutzbare Detailcheckliste in godot/TESTING.md; Gitabschluss unter GIT-13.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Drehanimation des Verfolgers aus Runde3

### CHASER-01 – Starre Körpergrösse beim weichen Drehen erhalten

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Ursache des Schrumpfens analysieren und ausschliesslich Verfolgerdarstellung so korrigieren, dass der längliche Körper bei Drehungen konstante lokale Länge/Breite/Skalierung behält.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Kein Rotations-Fit in interpolierte verschieden grosse Rechtecke, keine Gait-Gesamtskalierung beim Verfolger. Vorhandene Winkel-/Zentrumsinterpolation und sechs Designs erhalten; kürzeste Rotation, Retargeting und feste Körperverbindungen. An Wänden/Ecken minimal begrenzte Translation statt Verkleinerung, kein Endsprung. Logische4×2/2×4-Fläche, Tempo, KI und andere Gegner unverändert.
- **Tests / Probleme / nächster Schritt:** Vorfixverlust0,9943→0,5294 bei45° reproduziert, derselbe Helper nach Fix konstanteScale1,009433962/Exit0.24 neue Fälle und983/0 Gesamttests erfolgreich; native3433/0/13Atlanten, alle6Designs/vierDrehungen/Ecken/12schnelleRetargets betrachtet. Konstanter Körpertransform, keine neuen Lücken/Grössensprünge; Endoffset0. Maximaler Zusatzversatz26,1184px in umfassenden Randfällen, also weniger als eine Zelle. Unabhängiger Review ohne Befund.
- **GitHub Issue:** Keiner verknüpft.

### CHASER-02 – Drehfolgen, Randfälle und unveränderte Spielregeln prüfen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Vier Drehrichtungen, schnelle Folgewechsel, Wände/Ecken und sechs Welten automatisiert/native prüfen sowie bestehende Godot-Regression ausführen und tatsächliche Grenzen dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Passende neue Darstellungs-/Retarget-/Randtests und Regression erfolgreich; natürliche verbundene Motive nativ prüfen. Alle Modelle/Balance/EnemyMotion/andereDarstellungszweige/Bosse/Shop/Input/DB/Designs per Baselinevergleich schützen. JOURNAL/TODO/TESTING und aktuelle Grafikbeschreibung konsistent; kein Commit/Push/Merge.
- **Tests / Probleme / nächster Schritt:**292-Dateien-Baseline auf f0f7c5344974bd3e78ca28e62ad035665decdecb gesichert; damalige Produktänderung ausschliesslich enemy_view.gd.24/0 neue Fälle,983/0 Gesamtsuite und3433/0 native Kontrollen/13betrachteteAtlanten erfolgreich, tatsächlicher maximaler Zusatzversatz26,1184px. Historischer technischer Abschluss der visuellen Aufgabe; die spätere Nutzermeldung zur realen vertikalen Bewegung wird separat unter REPAIR-01 geprüft und behebt eine damals nicht getestete Spawnfalle. Keine rückwirkende Behauptung einer vollständigen Modellpfadprüfung.
- **GitHub Issue:** Keiner verknüpft.

### CHASER-03 – Verbesserte Verfolgerkurven im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Verfolger in Runde3 auf eigenem Gerät bei Kurven, schnellen Wechseln und an Wänden/Ecken in sechs Welten beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche menschliche Rückmeldung dokumentiert; nur bekannte Personen/Geräte/Methoden nennen.
- **Tests / Probleme / nächster Schritt:** Allgemeine menschliche Freigabe durch Nutzerauftrag «commit push and merge» vom30.10.2026 gemäss AGENTS dokumentiert. Konkrete Personen, Geräte, Dauer und einzelne Prüfschritte nicht genannt; deren Durchführung wird nicht behauptet. Technische Nachweise und weiter nutzbare Detailcheckliste in godot/TESTING.md; Gitabschluss unter GIT-13.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Abgelösten Python-Prototyp entfernen

### CLEAN-01 – Python-Bestand und Abhängigkeiten prüfen und bereinigen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Alte Python-Spielversion von weiterhin nötigen Test-/Werkzeugskripten unterscheiden und nur nachweislich ungenutzte Prototypdateien samt ausschliesslichen Tests/Startkonfiguration entfernen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Analyse und Ausführung durch Codex.
- **Abschlusskriterien:** Import-/Aufruferprüfung für gesamtes versioniertes Repository sowie lokale Helfer; keine benötigten Godot-/Build-/Automatisierungsdateien entfernt. Persönliche Daten/Legacy-Import, Godot und weiterhin nötige Python-Werkzeuge erhalten. Entfernte und behaltene Dateien mit Begründung dokumentiert.
- **Tests / Probleme / nächster Schritt:**310-Dateien-Baseline gesichert.15 versionierte Pythondateien gehören nur zum Prototyp; fünf davon sind ausschliessliche Alttests, keine Godot-Tests. requirements.txt enthält nur Pygame, zwei VSCode-Dateien nur Pythonstart/-empfehlungen.18 versionierte Dateien nach Hashprüfung gezielt entfernt, dazu zwei nicht versionierte reine Alt-Pygame-Helfer und14 zugehörige Bytecodecaches.36 andere lokale Pythonhelfer und portable Pythonlaufzeit behalten. Persönliche Datenbank nachweislich noch für optionalen Godot-Import relevant; erhalten.
- **GitHub Issue:** Keiner verknüpft.

### CLEAN-02 – Godot unverändert prüfen und Dokumentation aktualisieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Aktive Pythonstart-/Testanleitungen und überholte Erhaltssperren bereinigen, historische Nachweise erhalten. Unveränderten Godotcode und dessen Tests verifizieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Godot-Gesamtsuite erfolgreich, sämtlicher Laufzeit-/Testcode und Assets byteidentisch zur Baseline; persönliche Daten unverändert. Aktuelle Dokus/Regeln konsistent, historische Journal-/Testbeiträge erhalten und lokale Links gültig.
- **Tests / Probleme / nächster Schritt:** Nach Entfernung959/0 in43Godotsuiten, Exit0, keine Script-/Parserfehler.18 erwartete Negativdiagnosen, bekannter SHOP-06-Aggregatshutdown unverändert dokumentiert.281geschützte Ausgangsdateien byteidentisch, nur18 genehmigte Löschungen/elf Dokus. Historische Ergebnisse/Lizenzen/Journal erhalten, Dokumentlinks/IDs/Diff geprüft; keine neuen Laufzeit-/Test-/Assetänderungen. Aktuelle Befehle/Grenzen in godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### GIT-12 – Pythonbereinigung committen, pushen und mergen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Geprüfte Bereinigung auf ausdrücklichen Nutzerauftrag «commit push und merge» veröffentlichen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung durch Codex.
- **Abschlusskriterien:** Ausschliesslich geprüfte Löschungen/Dokumentationsänderungen committen, Featurebranch pushen, PR mit geprüftem Head normal nach main mergen und finalen Gitstatus synchron/sauber bestätigen. Tatsächliche Ergebnisse im Journal festhalten.
- **Tests / Probleme / nächster Schritt:**29 geprüfte Pfade als5bc45cec746f3ad97d8ba3e7e8499febe74b9b3a committed/gepusht; [PR #15](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/15) mit erwartetem Head normal gemergt:e40b4a04c5326bc48426a99fc52c629d13c0d623. main per Fast-forward synchronisiert, Inhalt identisch zur getesteten Bereinigung und Arbeitsbaum vor Ergebnisnachtrag sauber.959/0/43Godotsuiten,281geschützte Dateien/113Godot-Skripte und persönliche DB unverändert. GitHub statuses=[]/workflow_runs=[], kein CI-Erfolg behauptet. Ergebnis in TODO/JOURNAL dokumentiert, finale Synchronisierung nach dessen Veröffentlichung prüfen. Keine kritischen Blocker; bekannte alte Diagnosen separat offen.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Shop und Gegneranpassungen veröffentlichen

### GIT-11 – Geprüften Shop und Gegneranpassungen committen, pushen und mergen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Aktuellen Stand mit Shopgrundlage und gezielten Gegnerwarnungs-/Elektro-/Fake-Apfeländerungen auf ausdrücklichen Nutzerauftrag veröffentlichen. Keine zusätzlichen Verbesserungen oder umfangreichen neuen Tests.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung und Dokumentation durch Codex.
- **Abschlusskriterien:** Nur geprüfte56 Projektdateien committen/pushen, PR mit geprüftem Head nach main mergen, lokalen main synchronisieren und finalen Gitstatus kontrollieren. Tatsächliche Ergebnisse und bekannte Diagnosen transparent festhalten; keine lokalen Artefakte oder persönlichen Daten veröffentlichen.
- **Tests / Probleme / nächster Schritt:**56 geprüfte Dateien als21d1ba99049c81d5cc035a8948e8f33ffb506ce7 committed und gepusht. [PR #14](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/14) mit erwartetem Head normal gemergt:1abe072711f8f8a446ae130aa9bb4032f2dc4fbc. Lokaler main per Fast-forward synchronisiert, HEAD=origin/main=Merge und Inhalt identisch zum geprüften Featurecommit; Arbeitsbaum vor Ergebnisnachtrag sauber. Bestehende959/0/Fokus103/0/native532/0+5231/0 geprüft; keine neuen Laufzeittests oder Codeänderungen. GitHub statuses=[]/workflow_runs=[], kein CI-Erfolg behauptet. Bekannte SHOP-06/ADJUST-06 offen; keine kritischen Blocker. Allgemeine Nutzerfreigabe ohne erfundene Detailmethoden dokumentiert. Nur Ergebnisnachtrag in TODO/JOURNAL noch separat veröffentlichen und finalen Remotestatus bestätigen.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Gegnerwarnungen, Elektrokäfer und Fake-Äpfel

### ADJUST-01 – Bewegungsvorschauen entfernen, Angriffswarnungen gelb erhalten

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Rein visuelle nächste Positionen, Körper-Kollisionsraster, Wege und Richtungsindikatoren normaler Gegner, Kreaturen und beweglicher Bosskörper entfernen. Spezialangriffe einschliesslich Rammbockbahn sowie sichere Erscheinungswarnungen erhalten und gelb darstellen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Keine sichtbaren normalen Bewegungsvorschauen; erkennbare gelbe Angriffswarnungen bei unveränderten Phasenzeiten, logischen Warn-/Gefahrzellen, KI, Kollisionen und flüssiger Interpolation. Alle sechs Welten prüfen.
- **Tests / Probleme / nächster Schritt:** 20 neue Warnungsfälle plus finale103/0 Animation/Motion/BossArt, native532/0/24PNG und108 pixelidentische next-only-Vergleiche über18Typen×6Welten. Alle24 finalen Bilder betrachtet, gelbe Warnpixel geprüft; unabhängiger Review ohne Befund. Modelle/Motion unverändert.
- **GitHub Issue:** Keiner verknüpft.

### ADJUST-02 – Elektrische Entladung auf 6 × 6 Felder erweitern

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Elektrokäfer bleibt 2 × 2; Entladung umfasst symmetrisch zwei zusätzliche Zellen je Seite, maximal36 Felder inklusive Körper. Warn- und Entladezone stimmen nach Boardclipping überein.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Innen36 eindeutige Zellen und korrekte Ränder/Ecken; vollständige gelbe Vorwarnung und erst danach aktive zusätzliche Gefahr. Bestehende Körperkollision, Tempo, KI, Warn-/Aktivdauer und Pause unverändert.
- **Tests / Probleme / nächster Schritt:** Elektro6/0 gezielt und LateModel34/0, Vollsuite959/0. Innen36 eindeutige Zellen,16 Rand-/Eckkonfigurationen, gleiche Warn-/Aktivzone und unveränderte Phasenfristen. Native Main5231/0 bestätigt gelbe36er-Zone und Ecke16 in6Welten/2Formaten; beauftragte Zonenänderung exakt gegen Baseline rekonstruiert.
- **GitHub Issue:** Keiner verknüpft.

### ADJUST-03 – Fake-Äpfel kosten ein Guthaben statt Schlangenlänge

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Einmaliger Kopfpickup entfernt Fake und zieht genau einen verfügbaren Apfel ab, minimal0. Keine Verkürzung, kein Wachstum oder normaler Einsammeleffekt; vorhandenes Wallet/HUD/Shop verwenden.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** 10→9,3→2,1→0,0→0; wiederholte Kontaktchecks buchen nicht erneut ab. Körperkontakte sammeln nichts, Score/Länge/Queue und normale Äpfel bleiben unverändert. HUD und folgender Shop zeigen echtes Restguthaben.
- **Tests / Probleme / nächster Schritt:** Neue App15/0 plus alteLateApp15/0, Exit0/stderrleer. Guthabenmatrix, Einmalabzug, HUD, unveränderte Länge/FIFO/Punkte/Nahrung, Pause/Körper/Ablauf und Shopanzeige/Kauf geprüft. Native Main bestätigt echten Schritt3→2, HUD2 und anschliessenden Shop2 in allen6Welten.
- **GitHub Issue:** Keiner verknüpft.

### ADJUST-04 – Regression und technische Dokumentation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Gezielte automatisierte und native Prüfungen sowie Gesamtregression ausführen und tatsächliche Grenzen dokumentieren. Vorhandene uncommittete Shoparbeit schützen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Passende neue Tests plus bestehende Boss-/Shop-/Motionfälle erfolgreich; aktuelle306-Dateien-Baseline auf erlaubten Umfang prüfen. JOURNAL/TODO/TESTING und betroffene Bedien-/Mechanikdokumentation konsistent. Keine Gitveröffentlichung.
- **Tests / Probleme / nächster Schritt:** Vollsuite959/0 in43Suiten, Exit0; finale visuelle103/0 und native532/0/24PNG nach letzter kosmetischer Korrektur. Native Main5231/0/64PNG mit explizit separat dokumentierten15 Diagnosen in unveränderter Partikelfunktion (ADJUST-06); SHOP-06 unverändert. Alle923 alten Fälle erhalten,36 neue. Statischer Baseline-/Dokumentationsaudit und unabhängiger Review; Details und Grenzen in godot/TESTING.md. Keine Gitaktionen; menschliche Beurteilung ADJUST-05 offen.
- **GitHub Issue:** Keiner verknüpft.

### ADJUST-05 – Neue Warnanzeigen und beide geänderten Effekte selbst spielen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Auf eigenem Gerät fehlende Bewegungsvorschauen, gelbe Angriffe, grössere Elektrowirkung und Fake-Guthabenabzug beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Allgemeine menschliche Freigabe gemäss AGENTS dokumentiert; nicht genannte Detailmethoden bleiben ohne eigenen Nachweis.
- **Ursprüngliche Detailkriterien (nicht einzeln nachgewiesen):** Tatsächliche menschliche Rückmeldung dokumentiert, nur bekannte Personen/Methoden/Geräte nennen.
- **Tests / Probleme / nächster Schritt:** Neuer ausdrücklicher Auftrag zum Commit-/Push-/Merge-Abschluss bestätigt gemäss AGENTS die allgemeine Freigabe des aktuellen Stands und autorisiert GIT-11. Keine Personen, Geräte, Dauer oder Einzelmethoden genannt; diese Details nicht als geprüft ausgeben.
- **GitHub Issue:** Keiner verknüpft.

### ADJUST-06 – Garten-Partikeldiagnose aus nativer Prüfung eingrenzen

- [ ] **Status:** Bereit
- **Beschreibung:** Bei nativer Main-Prüfung beobachtete Triangulationsdiagnosen aus der unveränderten Garten-Partikelfunktion separat untersuchen; kein automatischer Auftrag zur Änderung bestehender Animationen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Beobachtung durch Codex.
- **Abschlusskriterien:** Ursache reproduzierbar eingrenzen und gegebenenfalls gezielt korrigieren, ohne vorhandene Designs oder Animationen zu verändern; Prüfung mit echter nativer Ausgabe.
- **Tests / Probleme / nächster Schritt:** Mainprobe5231/0/64PNG/Exit0 meldet15mal Invalid polygon data, triangulation failed in enemy_animation_art.gd:212 via draw_event:198. Datei ist SHA256-identisch zur306-Dateien-Baseline; konkrete Ereignisart/Ursache nicht belegt. Sieben betrachtete Mainbilder ohne sichtbaren Befund. Getrennte finale EnemyViewprobe532/0/24PNG ohne diese Renderdiagnosen. Logpfade und Grenzen in godot/TESTING.md; nächster Schritt wäre eine isolierte native Ereignis-/Radiusprobe.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Roguelike-Shop vorbereiten

### SHOP-01 – Datengetriebene Definitionen, Seltenheiten und Kaufverwaltung

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Leeren registrierbaren Power-up-Pool, Resource-Definitionen, fünf zentrale Seltenheiten und feste drei einzigartige Angebote je Shopbesuch vorbereiten. Vorhandenes Apfelwallet für atomare Käufe verwenden, Levels/Ladungen/Voraussetzungen und wirkungsfreie Lifecycle-Schnittstellen verwalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Gewichte5495/3000/1200/300/5 von10000 exakt, nachvollziehbarer Fallback ohne Änderung der Grundgewichte, leere Pools und Maximalstufen korrekt; einmaliger Kauf/Session-/Reentrancyguard, keine Doppelabbuchung. Keine konkreten Produktions-Power-ups oder tatsächlichen Spieleffekte.
- **Tests / Probleme / nächster Schritt:** Resource-Definitionen, zentrale Gewichte und Manager fertig, Produktionsregister leer.34/0 Domainfälle, vollständige10000-Ticketauszählung und80/0 kombinierte neue Shopfälle erfolgreich, jeweilsExit0. Originalwallet bis Runreset gebunden, atomare Ausgaben/Levels/Ladungen/Prereqs/Maxlevel/Session-/Reentrancyguards geprüft. Keine Spielwirkungen oder temporäre Dauer erfunden.
- **GitHub Issue:** Keiner verknüpft.

### SHOP-02 – Hochwertige responsive Shopoberfläche

- [x] **Status:** Abgeschlossen
- **Beschreibung:** POWER-UP-SHOP mit abgeschlossener Runde, Apfelguthaben, drei Karten, Leerzustand, Besitzübersicht und Nächste Runde. Seltenheitsrahmen und begrenzte Animationen einschliesslich Legendär/Galaktisch.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Alle fünf Stile, Hover/Klick/Öffnen/Schliessen, lesbare Karten/Preise/Buttons bei Mindestgrösse und16:9/16:10/21:9 in sechs Welten; keine Neuwürfelaktion oder unsichtbaren Eingabeblocker. Nach Kauf Karten/Balance ohne neue Auswahl aktualisieren. Keine erfundenen Produktangebote.
- **Tests / Probleme / nächster Schritt:** 16/0 UI,882/0 native ShopViewkontrollen/30PNG,13 ausgewählte Ansichten vom UI-Agenten betrachtet. Tatsächliche SubViewportklicks in vier Formaten, alle sechs Themen/fünf Raritäten, Fokus/Badge/Text/Schliessgrenzen geprüft. Main3528/0/64PNG bestätigt echte Integration; Details und Grenzen in godot/TESTING.md. Menschliche Beurteilung SHOP-05 offen.
- **GitHub Issue:** Keiner verknüpft.

### SHOP-03 – Shop zwischen Runden integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Runden1–19 führen nach erfolgreichem Abschluss zum Shop, danach per Nächste Runde in die nächste Runde. Wurm10 behält vorher seine harmlose Abschlussanimation; Hydra20 führt unverändert zum Sieg. Classic ohne Shop.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Während Shop kein laufender Timer/Schlange/Gegner oder sichtbare Gefahr, beliebig lange Wartezeit, kein mehrfaches Öffnen/Reroll, sichere asynchrone Schliessgrenze. Guthaben und gekaufte Zustände im Run erhalten; neue Runs einschliesslich Teststart setzen sie zurück. Unveränderte Bossmechaniken/Steuerung/Kollision/Design-/Displayfunktionen.
- **Tests / Probleme / nächster Schritt:** 30/0 neue Mainfälle plus102/0 Boss/Hydra/Roguelike-Fokus,3528/0 native Mainkontrollen über sechs Welten/fünf Formate und64PNG, jeweilsExit0. Erster-Boss-Finish einschliesslich echtem P/Transform erhalten; keine Gegner/Gefahr im Shop. Weiter/Kauf/Wallet/900s-Warten/Reset/alte Callbacks/Endehooks bei Erfolg und Tod geprüft. Klassisch/Finalboss erhalten.
- **GitHub Issue:** Keiner verknüpft.

### SHOP-04 – Regression und Erweiterungsanleitung

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Verfügbare automatische und native Prüfungen auf Shopintegration erweitern; Architektur, exakte Wahrscheinlichkeiten, Transaktionen und spätere Definitionserweiterung dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Passende Unit-/UI-/Appfälle und vollständige Regression erfolgreich, bestehende Tests erhalten und nur notwendige Shop-Flow-Erwartungen angepasst. Schutzdateiaudit gegen289 Ausgangshashes, native Bilder/Eingaben, konkrete Testbefehle/Resultate/Grenzen in TESTING/JOURNAL. Produktionspool bleibt leer, keine Git-Veröffentlichung für diesen Auftrag.
- **Tests / Probleme / nächster Schritt:** Finale 923/0 in 41 Suiten, Exit 0; native ShopView882/0 und Main3528/0 erfolgreich. Runner gibt erst nach allen Assertions zwei Texturcaches frei und wartet zwei Frames; A/B bestätigt unverändert923/0 und keine verbleibenden Textur-/RIDwarnungen. Restliche Diagnosen beim Aggregatprozessende betreffen vier unveränderte Darstellungsskripte, separat als SHOP-06 offen; keine solche Diagnose in nativen Produktproben oder den kombinierten80 neuen Fällen. Statischer Abschlussaudit:267 geschützte Dateien unverändert,18Dokumente/148Links/111Skript-UIDs/118TODO-IDs, historischer Journalprefix erhalten. Erweiterungsanleitung in godot/SHOP.md, konkrete Nachweise/Grenzen in godot/TESTING.md; unabhängiger Review ohne Shopbefunde. Menschliche Beurteilung SHOP-05 offen.
- **GitHub Issue:** Keiner verknüpft.

### SHOP-05 – Shop im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Fertige leere Shopansicht, Lesbarkeit, Maus/Tastatur und Übergänge nach normalen Runden/Boss10 auf dem eigenen Gerät beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Allgemeine menschliche Freigabe gemäss AGENTS dokumentiert; nicht genannte Detailmethoden bleiben ohne eigenen Nachweis.
- **Ursprüngliche Detailkriterien (nicht einzeln nachgewiesen):** Tatsächliche menschliche Rückmeldung zur neuen Shopgrundlage dokumentiert; nur bekannte Personen/Geräte/Methoden/Dauer nennen.
- **Tests / Probleme / nächster Schritt:** Neuer ausdrücklicher Auftrag zum Commit-/Push-/Merge-Abschluss bestätigt gemäss AGENTS die allgemeine Freigabe des aktuellen Stands und autorisiert GIT-11. Keine Personen, Geräte, Dauer oder Einzelmethoden genannt; diese Details nicht als geprüft ausgeben.
- **GitHub Issue:** Keiner verknüpft.

### SHOP-06 – Ressourcenwarnungen am Ende des aggregierten Testprozesses einordnen

- [ ] **Status:** Bereit
- **Beschreibung:** Verbleibende Godot-Shutdowndiagnosen des vollständigen headless Testrunners untersuchen; keine automatische Beauftragung zu einer Umstrukturierung der geschützten Darstellung.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; bisherige technische Eingrenzung durch Codex.
- **Abschlusskriterien:** Ursache reproduzierbar belegen und entweder gezielt korrigieren oder eine belegte Enginegrenze dokumentieren; alle923 Assertions und Produktdarstellung erhalten.
- **Tests / Probleme / nächster Schritt:** Reproduktion: Godotconsole --headless --verbose --path godot --script res://tests/run_tests.gd. Finale923/0/Exit0, danach7 ObjectDB-Instanzen/4Scriptresources/PagedAllocatorwarnung: appearance_catalog.gd, board_layout.gd, world_environment.gd, board_background.gd. Reines Runnercleanup beseitigt12 Textur-/RIDreste. Native Main/UI, neue Suiten einzeln und kombiniert80/0 sowie isolierte Background29/0 beenden ohne diese Diagnosen. Keine Ursache oder Produktlaufzeitwirkung belegt; nächster Schritt wäre eine getrennte Baseline-/Aggregationsprobe. Details/Logs in godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Flüssige Gegnerdarstellung

### MOTION-01 – Gemeinsame visuelle Bewegungsinterpolation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Alle vorhandenen beweglichen Gegner nach dem bisherigen Schlangenprinzip zwischen bestätigten Rasterpositionen zeichnen; zentrale zeitbasierte Präsentationskomponente mit weichen Drehungen, getrennten Teilobjekten und sauberem Lifecycle.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Reale Schrittintervalle verwenden, keine Vorhersage nach next_cell, keine Änderung von Raster-/Kollisions-/KI-/Angriffs-/Spawn-/Rundenlogik. Pause/Resume, Tod/Reset, Teleports und stationäre Typen korrekt; keine gestapelten Tweens.
- **Tests / Probleme / nächster Schritt:** Gemeinsame Motion-Komponente mit echten Modelluhren, stabilen Teilspuren, begrenzter Historie und weichen Winkeln umgesetzt. Finale843/0 Gesamtsuite,47/0 neue Fokusfälle und unabhängiger Review ohne offene Befunde; Modelle/Balance/Steuerung byteidentisch zur Baseline.
- **GitHub Issue:** Keiner verknüpft.

### MOTION-02 – Verbundene Boss- und Teilobjektgrafiken

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Vorhandene Wurmteile, Hydra-Kern/Köpfe/Hälse, Schattenkörper, Projektile und beschworene Kreaturen an gemeinsame visuelle Posen anbinden. Alle sechs Designs erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Köpfe/Segmente folgen ihren echten vorherigen Rasterpositionen, Gelenke/Hälse bleiben verbunden, Teilobjekte bewegen sich unabhängig. Autoritative Warn-/Gefahrfelder bleiben am Raster. Keine neuen Assets oder Designänderungen.
- **Tests / Probleme / nächster Schritt:** 79042/0 native Releasekontrollen,17760 Samples,480 Randpositionen,27 PNG über alle18+2 Typen und sechs Welten. Alle27 Bilder byteidentisch zu den zuvor vollständig betrachteten Bildern;3859/0 Mainkontrollen mit66 Bildern. Grafikbefunde und Grenzen in godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### MOTION-03 – Regression, FPS-Proben und Dokumentation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Interpolation bei synthetischen30/60/120/144FPS sowie alle bisherigen Regeln und Bedienwege automatisch prüfen; native Darstellung untersuchen und tatsächliche Grenzen dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Passende neue Tests und vollständige Regression erfolgreich; schreibgeschützte Modell-/Balance-/Input-/DB-/Displaydateien per Hashvergleich unverändert. Native Bilder aller Welten/Typen prüfen, konkrete Befehle/Resultate/Fehlversuche/Grenzen in TESTING/JOURNAL festhalten. Ursprünglicher Animationsauftrag ohne Gitfreigabe; anschliessender ausdrücklicher Auftrag GIT-10 separat dokumentiert.
- **Tests / Probleme / nächster Schritt:** Finale843/0 in38Suiten,Exit0 (796 bestehende+38 Motion+9 Main), keine alten Tests geändert. Native79042/0 und3859/0, QUIT_PASS, drei UID-Roundtrips3/0. Statischer Audit268 geschützte Dateien,17Dokumente/142Links/103Skript-UIDs/112TODO-IDs, Journalprefix erhalten; unabhängiger Review ohne offene Befunde. Tatsächliche Befehle/Fehlversuche/Grenzen in TESTING/JOURNAL; allgemeine Freigabe MOTION-04 und Gitauftrag GIT-10 separat.
- **GitHub Issue:** Keiner verknüpft.

### MOTION-04 – Flüssigkeit im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neue Gegnerinterpolation auf dem eigenen Gerät mit schnellen Kurven, beiden Bossen, Pause/Resume und allen sechs Welten beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Allgemeine menschliche Freigabe gemäss AGENTS dokumentiert; nicht genannte Detailmethoden/Geräte nicht als getestet ausgeben.
- **Ursprüngliche Detailkriterien (Einzelmethoden nicht nachgewiesen):** Tatsächliche menschliche Rückmeldung zur neuen Darstellung dokumentiert; nur mitgeteilte Personen, Geräte, Dauer und Methoden nennen.
- **Tests / Probleme / nächster Schritt:** Neue Nachricht «commit, push and merge» vom30.10.2026 bestätigt gemäss AGENTS allgemeine Prüfung/Zufriedenheit und autorisiert GIT-10. Keine Prüfperson, Geräte, Dauer oder Einzelmethoden genannt. Laufende technische Prüfungen werden vor Veröffentlichung abgeschlossen; daraus keine zusätzlichen menschlichen Details ableiten.
- **GitHub Issue:** Keiner verknüpft.

### GIT-10 – Flüssige Gegnerdarstellung veröffentlichen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Nach Abschluss der technischen Prüfungen die neue Gegnerinterpolation auf ausdrücklichen Nutzerauftrag «commit, push and merge» vom30.10.2026 committen, pushen und normal nach main mergen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung durch Codex.
- **Abschlusskriterien:** Passende Tests/Schutzdateiaudit/Dokumentation abgeschlossen, nur geprüfte Projektdateien committen und pushen. PR mit erwartetem Head normal mergen; main synchronisieren, tatsächliche Ergebnisse im Journal dokumentieren. Keine Geheimnisse oder lokalen Testartefakte veröffentlichen.
- **Tests / Probleme / nächster Schritt:**21 geprüfte Projektdateien als cadee598470dd66db6aeace4d7224e865b96981e committed/gepusht. [PR #13](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/13) mit geprüftem Head normal gemergt: b7dfa06833ab5e2511deca93e5df8dca8400d8f8. Lokaler main per Fast-forward synchronisiert, Inhalt identisch zum getesteten Featurecommit und Arbeitsbaum sauber vor Ergebnisnachtrag.843/0 Tests,79042/0 native Gegner-/3859/0 Mainkontrollen und Schutzdateiaudit erfolgreich, unabhängiger Review ohne offene Befunde. GitHub statuses=[]/workflow_runs=[]; kein CI-Erfolg behauptet. Zwischenzeitlich fehlende .git/config aus geprüfter vorhandener config-4-Kopie wiederhergestellt; kein Projektcode betroffen. Ergebnisnachtrag c7a08cb8c3518f54c2321b7bf1bf2238a90fee97 auf main committed/gepusht; HEAD=origin/main=Remote main und sauberer Arbeitsbaum bestätigt. Shopauftrag danach auf eigenem Branch separat begonnen.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Bosskämpfe und Wurmreparatur veröffentlichen

### GIT-09 – Bosskämpfe und Wurmreparatur committen, pushen und mergen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Den aktuellen Stand mit Maschinenwurm10, Chaos-Hydra20 und gezielter Wurmreparatur auf ausdrücklichen Nutzerauftrag «commit push and merge» vom28.10.2026 veröffentlichen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung und Dokumentation durch Codex.
- **Abschlusskriterien:** Allgemeine Nutzerfreigabe dokumentiert, Umfang/Schutzdateien/Tests geprüft,58 Projektdateien sinnvoll committed/gepusht, PR mit erwartetem Head normal nach main gemergt; lokalen main synchronisiert und tatsächliche Ergebnisse nachgetragen. Keine Geheimnisse, ignorierten Daten oder neue Features veröffentlichen.
- **Nachweis / nächster Schritt:** Ausdrückliche allgemeine Nutzerfreigabe vom28.10.2026 gemäss AGENTS.58 geprüfte Projektdateien als b9a59616a9db98e5d061c5ef15968e288311abe1 committed und auf feature/chaos-hydra-boss gepusht. [PR #12](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/12) nach bestätigter Mergefähigkeit mit erwartetem Head normal gemergt:4b8093cd69a1d9f620f79d0f804516b55f4daf5f. Lokaler main per Fast-forward identisch zu origin/main; Mergeinhalt identisch zum Featurecommit, Arbeitsbaum vor Ergebnisnachtrag sauber. Vorhandene796/0 Tests,6921/0 Hydra-Art-,3859/0 Main-/6421/0 Recoverykontrollen und QUIT_PASS geprüft, unabhängiger Audit ohne Befund. Keine erneute Laufzeitsuite, keine zusätzlichen menschlichen Detailmethoden behauptet. GitHub meldete statuses=[]/workflow_runs=[], kein CI-Erfolg daraus abgeleitet. Reiner Ergebnisnachtrag als968f7b313e5a587c89c152c46d34d76cf6530aa7 auf main committed/gepusht; HEAD=origin/main=Remote main bestätigt, Arbeitsbaum sauber. Neuer Animationsauftrag anschliessend separat begonnen.
- **GitHub Issue:** Keiner verknüpft.

## Vorherige Aufträge: Chaos-Hydra und Maschinenwurm-Reparatur

### WORM-01 – Vorausschauende Routen und sichere Wiederherstellung

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Gemeldetes Festfahren an Wand/eigenem Körper reproduzieren und gezielt durch rasterbasierte Vollkörper-Routenplanung, Alternativen, Anti-Oszillation und sichere Wiederherstellung beheben. Bestehendes Design/Phasen/Angriffsarten erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Ganze19-Anker-Kopfhistorie und sieben3×3-Teile samt freiwerdendem Schwanz berücksichtigen; sichere angekündigte Einzelschritte. Stillstand zuverlässig erkennen, Route neu suchen und bei Unlösbarkeit sichtbar/ungefährlich zurückziehen, erst nach vollständiger sicherer Spawnwarnung wieder auftreten. Reproduzierte Wand-/Ecken-/Körperfälle sowie begrenzte60s-Proben und Leistungsprüfung bestehen.
- **Tests / Probleme / nächster Schritt:** Ursprüngliche46,25–52s-Stillstände reproduziert, nach Reparatur fünf60s-Ziele durchgehend bis zum Ende beweglich beziehungsweise sicher wiederhergestellt. Neue16 Navigations-/9 Recovery-Appfälle und finale796/0 Gesamtsuite erfolgreich;6421/0 native Wiederherstellungskontrollen/88 Bilder/12 pixelgleiche Pausen. Zwei weitere60s-Angriffsläufe/4520 Geometrie-/Raumkontrollen, begrenzte CPU-Probe bestanden; Grenzen in godot/TESTING.md. Unveränderte Art für Rückzug und sichtbare Materialisierung wiederverwendet. Menschliche Prüfung WORM-03 offen.
- **GitHub Issue:** Keiner verknüpft.

### WORM-02 – Einschliessen verhindern und Angriffe koordinieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Tatsächlich erreichbaren nutzbaren Fluchtraum prüfen, kleine geschlossene Taschen ausschliessen und Bossbewegung mit Laserwarnungen/aktiven Lasern/temporären Feldern koordinieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Komponenten-/Erreichbarkeitsprüfung plus Länge/Richtung/FIFO/Schwanz/Wachstum; keine Nachbarfeld- oder kurze Kreisfahrprüfung als alleiniger Nachweis. Planung und tatsächliche Ankunft gemeinsam mit aktueller/nächster Körperfläche sowie Warn-/Aktivangriffen revalidieren. Letztes Tor/nahezu geschlossener Ring/lange Snake/Kanten und spätere Eingabeänderung automatisiert geprüft. Unsichere Bewegung/Angriff auslassen, verschieben oder sicher zurückziehen.
- **Tests / Probleme / nächster Schritt:** Alte9-Zellen-Ring-/6-Zellen-Randtasche und blind schliessender Commit unabhängig reproduziert. Komponentenprüfung (mindestens24 bzw.Länge+12, grösster nutzbarer Raum), FIFO-/Tail-/Growth-Suche und terminal12 freie Zellen lehnen diese Fälle ab; Prüfung vor Planung/Ankunft/Angriffsaktivierung. Neue16/0 Navigation,9/0 Main und796/0 Gesamt erfolgreich. Unabhängiger Codereview ohne Befund; eigene zukünftige Steuerfehler bleiben ausserhalb begrenzter Prognose, WORM-03 offen.
- **GitHub Issue:** Keiner verknüpft.

### WORM-03 – Reparatur im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Wurm an Wänden/Ecken/eigenem Körper, mit langer Schlange, fast geschlossenen Ringen und kombinierten Phasen2/3-Angriffen über den echten60s-Kampf prüfen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Allgemeine menschliche Freigabe gemäss AGENTS-Vereinbarung dokumentiert; konkrete nicht genannte Detailmethoden/Geräte nicht als getestet ausgeben.
- **Ursprüngliche Detailkriterien (Einzelmethoden nicht nachgewiesen):** Tatsächliche menschliche Rückmeldung zu Beweglichkeit, Warnung/Wiederherstellung, Auswegen und unveränderter Gestaltung dokumentiert; nur bekannte Personen/Methoden/Geräte nennen.
- **Tests / Probleme / nächster Schritt:** «commit push and merge» vom28.10.2026 bestätigt gemäss AGENTS allgemeine Prüfung/Zufriedenheit mit dem aktuellen Stand und autorisiert GIT-09. Keine Prüfpersonen, Geräte, Dauer oder Einzelmethoden mitgeteilt; vorgeschlagene Einzelprüfungen bleiben ohne eigenen Nachweis. Frühere offene Abnahmestände im Journal bleiben historisch erhalten.
- **GitHub Issue:** Keiner verknüpft.

### HYDRA-01 – Drei Köpfe und koordinierte Angriffe

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Separater Endboss nur in Runde 20: 4×4-Körper und drei unabhängig bewegliche 2×2-Köpfe; Flächen, feste Projektilbahnen, endliche Kreaturen und vorgewarnte Blockfelder. Drei Phasen mit begrenzter gemeinsamer Angriffssteuerung.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Vollständige Körper-/Kopfkollisionen und Bounds, sichere angekündigte Bewegung/Spawn, drei Kopfrollen, Warnung/Aktivierung/Ablauf und Caps; kombinierte Fluchtprüfung mit Länge/FIFO/Schwanz/Wachstum. Zentrale Parameter, passende Logiktests und begrenzte Leistungsprobe; Maschinenwurm unverändert.
- **Tests / Probleme / nächster Schritt:**33/0 Actorfälle,1019908/0 Rasterkontrollen über9172 Ticks/491 Bewegungen und finale796/0 Gesamtsuite erfolgreich. Natürlich alle drei Angriffe/1–2–3 Gruppen beobachtet; Caps und fail-closed1000/2000 Suchbudgets geprüft. Begrenzte CPU-Probe mit3/65 Segmenten, keine FPS-Garantie; Nachweise/Grenzen in godot/TESTING.md. Hydra durch Wurmreparatur unverändert; menschliche Fairnessbeurteilung HYDRA-04 offen. Kein Commit/Push/Merge.
- **GitHub Issue:** Keiner verknüpft.

### HYDRA-02 – Finales Intro, HUD und Sieg integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Überspringbares 3-s-Intro, danach volle 60 s Überleben; Phasen bei 40/20 s Rest. FINAL BOSS/CHAOS-HYDRA, Überlebensanzeige und besondere Auflösung vor finalem Siegesbildschirm.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Introinput/Timer/FIFO, Pause einschliesslich Abschlussanimation, Game Over/Reset/Äpfel/Guthaben korrekt. Sofortiges logisches Cleanup bei Ablauf, danach endliche harmlose Auflösung und Siegtexte/Statistiken/restart/main; keine Runde 21. Runde 10 und Klassisch weiterhin geprüft.
- **Tests / Probleme / nächster Schritt:**24/0 neue Mainfälle und796/0 Gesamt erfolgreich: echtes Intro/Skip/full60, Phasen, aktiveKugel/Kreaturpause, Finale-Pause, exakte Siegtexte/Stats/Replay/Main, keine21 und Boss10/Klassisch erhalten. Elf alte Prüffiles nur an20/Intro/Delay/BOSS_IDS angepasst, keine Fälle entfernt. Native Main3859/0 über6 Welten×5 Formate/66 Bilder; Quit-Test QUIT_PASS/Exit0. Details/Grenzen in godot/TESTING.md, eigene Spielprüfung HYDRA-04 offen.
- **GitHub Issue:** Keiner verknüpft.

### HYDRA-03 – Sechs Hydraformen, Animationen und Nachweise

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Eigenständiger Cyberdrache, Dschungelhydra, kosmische Hydra, Pixel-Endboss, Lavadämon und Tiefseemonster mit erkennbaren Kopfrollen und thematischen Angriffen. Sequenzielles Intro/Auflösung, Hälse, Idle/Bewegung, Laden/Schuss/Beschwörung und Phasenakzente.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung/Bildreview durch Codex.
- **Abschlusskriterien:** Körper/Köpfe deckungsgleich zu Rasterflächen, animierte Hälse klar dekorativ; sechs eigenständige Formen bei identischen Regeln. Native Alpha-/Bounds-/Pause-/Lifecycleprüfung und tatsächliche Bildreview, vollständige Regression und konsistente Dokumentation mit Befehlen/Ergebnissen/Grenzen.
- **Tests / Probleme / nächster Schritt:**14/0 Artfälle,6921/0 nativeKontrollen/33 Bilder,3859/0 zusammengesetzteMain/66 Bilder und tatsächliche KI-Bildreview aller sechs Motive/Phasen erfolgreich. Frühe22 Überhänge gezielt korrigiert und vollständig erneut geprüft.2160/0 Präsentationskontrollen/720 CPU-Samples, Mittel0,868469ms, keine GPU/FPS-Garantie. AlteWurmprobe997/0 und31 PNG pixelgleich; Artdatei weiterhin unverändert. Dokumentation/Schutzaudit, keine externen Assets/Git. Menschliche Gestaltung/Flüssigkeit HYDRA-04 offen.
- **GitHub Issue:** Keiner verknüpft.

### HYDRA-04 – Finale Fairness und Darstellung im echten Spiel prüfen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Hydra über Teststart20 mit allen Welten/Schwierigkeiten, langen Schlangen und eigenen Displays auf Reaktion, kombinierte Fluchtwege, Lesbarkeit und Flüssigkeit beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Allgemeine menschliche Freigabe gemäss AGENTS-Vereinbarung dokumentiert; konkrete nicht genannte Detailmethoden/Geräte nicht als getestet ausgeben.
- **Ursprüngliche Detailkriterien (Einzelmethoden nicht nachgewiesen):** Tatsächliche menschliche Rückmeldung zu Intro, drei Köpfen/Phasen, gleichzeitigen Angriffen, Pause/Neustart/Sieg dokumentiert; keine unbekannten Geräte/Methoden/Personen erfinden.
- **Tests / Probleme / nächster Schritt:** Allgemeine Prüfung/Zufriedenheit durch «commit push and merge» vom28.10.2026 gemäss AGENTS bestätigt; Veröffentlichung unter GIT-09 beauftragt. Konkrete Prüfpersonen, Geräte, Dauer oder Einzelmethoden wurden nicht mitgeteilt. Frühere offene Abnahmestände bleiben als Verlauf erhalten.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Maschinenwurm in Runde 10

### BOSS-01 – Körperpfad, Verfolgung und drei Angriffsphasen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Sieben verbundene3×3-Segmente mit echter Kopfhistorie, vollständigen Rasterkollisionen und sicherem Spawn.60s Überleben; Phasen bei40/20s mit Laserwarnungen und temporären Gefahrenfeldern, kein Boss-HP.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Boss nur10, alle Körperfelder/Bounds/Verfolgung konsistent, Angriffe endlich/voll vorgewarnt und bei Aktivierung revalidiert. Lange Snake/FIFO/Fluchtkombinationen berücksichtigt, zentrale Parameter, passende reine/integrierte Tests und begrenzte Leistungsprobe.
- **Tests / Probleme / nächster Schritt:**27/0 Logikfälle,700/0 Gesamtsuite,182813/0 zusätzliche Rasterkontrollen und9/0 Zeitgrenzassertions erfolgreich. Sichere vollständige Spawnfilterung optimiert; begrenzte Actor-CPU-Probe mit3/65 Segmenten final Mittel4,100/4,421ms, keine FPS-Garantie. Normale Gegnerparameter erhalten. Nachweise/Grenzen in godot/TESTING.md; menschliche Fairnessbeurteilung separat BOSS-04.
- **GitHub Issue:** Keiner verknüpft.

### BOSS-02 – Intro, Überlebens-HUD und Rundenzustände integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Überspringbares2,4s-Intro ohne Bewegung/Kollision/Rundenzeit, danach volle60s. Bossname/Phase/Äpfel/Guthaben und sich leerende Überlebensanzeige; Pause/Reset/Tod/Abschluss/Runde11 erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Intro/Skip/Pause mit sauberer Queue, Rundentimer beginnt erst nach Intro. Phasenwechsel/HUD, Äpfel/Wallet und klassische Regeln korrekt. Sofortiges logisches Cleanup, endliche harmlose Abschlussanimation, native Menü-/Layoutkontrolle und Appregression erfolgreich.
- **Tests / Probleme / nächster Schritt:**17/0 Boss-Appfälle und700/0 Gesamt erfolgreich; Intro/Skip/Pause/full60/Phasen, Äpfel/Wallet/FIFO, Tod/Reset/Klassisch und Deadline/Finish→11 geprüft. Acht alte Prüffiles gezielt an Bossintro/Zuordnung angepasst. Native Gesamtansicht3724/0 mit63 Bildern über6 Welten×5 Formate; keine HUD-/Brettüberlappung. Separater Quit-Test QUIT_PASS/Exit0. Grenzen in godot/TESTING.md, eigene Spielprüfung BOSS-04 offen.
- **GitHub Issue:** Keiner verknüpft.

### BOSS-03 – Sechs Bossdesigns, Animationen und technische Nachweise

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Eigenständiger Roboterwurm, Tausendfüssler, Weltraumwurm, Pixelmech, Lavapanzer und Tiefsee-Aal mit identischen Mechaniken; Kopf/Panzer/Gelenke/Schwanz, Spawn/Bewegung/Laser/Phasen/Überhitzung/Abschluss.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung und Bildprüfung durch Codex.
- **Abschlusskriterien:** Lesbare vollständige Rasterflächen trotz Animation, kein dekorativer Trefferüberhang, native Alpha-/Rand-/Kurven-/Pauseprüfung und tatsächliche Bildreview in allen Welten. Regression und Dokumentation mit tatsächlichen Befehlen/Ergebnissen/Grenzen; keine externen Assets oder eigenständige Git-Veröffentlichung.
- **Tests / Probleme / nächster Schritt:**12/0 Artfälle,997/0 native Bosskontrollen/31 Bilder, separate19/0 Atlasauffrischung sowie3724/0 zusammengesetzte Mainkontrollen/63 Bilder erfolgreich. Alle sechs Formen/Phasen, Segmentalphas, Kurven/Bounds, Warnungen, pixelgleiche Pause und endliche Effekte geprüft; tatsächliche KI-Bildreview dokumentiert.2160/0 Präsentationskontrollen/720 begrenzte CPU-Samples, Mittel0,5709ms. Dokumentation samt godot/BOSS.md und Schutzaudit; keine externen Assets/Git-Veröffentlichung. Menschliche Gestaltung/Flüssigkeit BOSS-04 offen.
- **GitHub Issue:** Keiner verknüpft.

### BOSS-04 – Ersten Boss im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Kampf über Teststart10 mit allen Welten/Schwierigkeiten, langen Schlangen und eigenem Display auf Fairness/Lesbarkeit beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Allgemeine menschliche Freigabe des jetzigen Bossstands einschliesslich Reparatur gemäss AGENTS-Vereinbarung dokumentiert; unbekannte Detailmethoden nicht als nachgewiesen darstellen.
- **Ursprüngliche Detailkriterien (Einzelmethoden nicht nachgewiesen):** Tatsächliche menschliche Rückmeldung zu Intro, Verfolgung, Warnzeiten, Fluchtwegen, Phasen und Grafik dokumentiert; nur bekannte Personen/Methoden/Geräte nennen.
- **Tests / Probleme / nächster Schritt:** «commit push and merge» vom28.10.2026 bestätigt gemäss AGENTS allgemeine Prüfung/Zufriedenheit mit beiden Bossen und Reparatur. Keine konkreten Prüfpersonen, Geräte, Dauer oder Einzelmethoden mitgeteilt. Git-Veröffentlichung unter GIT-09, frühere offene Stände bleiben im Journal erhalten.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Arcade-Redesign veröffentlichen

### GIT-08 – Redesign committen, pushen und mergen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Den geprüften aktuellen Stand mit Arcade-Interface, Gegneranimationen, responsivem Layout und gespeicherten Grafikoptionen auf ausdrücklichen Nutzerauftrag veröffentlichen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung und Dokumentation durch KI (Codex).
- **Abschlusskriterien:** Geprüfte Projektdateien committed/gepusht; normaler PR-Merge nach main bei erhaltener Historie. Lokaler und entfernter main synchron; keine persönlichen Datenbanken, Caches oder Laufzeiten aufgenommen. Freigabe und tatsächliche Git-Ergebnisse dokumentiert.
- **Nachweis / nächster Schritt:** «commit, push and merge» vom27.10.2026 bestätigt gemäss AGENTS allgemeine Prüfung/Zufriedenheit. Commit55378b16ed7fe6c36e0ec3f59745b005b4f96374 mit42 geprüften Projektdateien auf feature/arcade-redesign gepusht. [PR #11](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/11) nach bestätigter Mergefähigkeit mit erwartetem Head normal gemergt:2b3ee95694898caaa579637a7ead93bae0f0e213. Lokaler main per Fast-forward identisch zu origin/main, Mergeinhalt identisch zum Featurecommit, Arbeitsbaum vor Ergebnisnachtrag sauber. Vorhandene644/0 Tests,5730/0 Animations-/8684/0 Gesamtansichtskontrollen und17/0 native Anzeigeprüfungen geprüft; keine neue Laufzeitsuite bei unverändertem Produktcode. Abschlussaudit PASS:209 geschützt,117Links,95TODO-IDs,84Skripte/UIDs,42 erwartete Dateien, keine DB/Caches/Laufzeiten. GitHub meldete keine Commitstatus-/PR-Workfloweinträge; keine CI-Erfolge behauptet. Dieser reine Ergebnisnachtrag wird zusätzlich committed/gepusht. Der anschliessende Bossauftrag wird separat umgesetzt und ist nicht Teil dieser Veröffentlichung.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Arcade-Redesign und Anzeigeeinstellungen

### ARC-01 – Gemeinsames UI-Theme und Menüs überarbeiten

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Einheitlicher Arcade-Look mit wiederverwendbaren Buttons, klarer Typografie, Panels und dezenten Übergängen für alle vorhandenen Menüs und Spielanzeigen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Vorhandene Menüaktionen, Fokus-/Mausnavigation und Namenseingabe erhalten; visuell konsistente Zustände/Übergänge, Grafikeinstieg und responsive HUD-Karten. Geeignete automatisierte und native Prüfungen dokumentiert.
- **Tests / Probleme / nächster Schritt:** Gemeinsames Theme/ArcadeButton, alle Menüseiten und Overlays sowie adaptive HUD-Karten umgesetzt. UI7/0 und Gesamtsuite644/0, Exit0; native Gesamtszene8684/0 mit46 Bildern und betrachtetem Menüminimum. Name-/Maus-/Fokusnavigation und Beenden erhalten. Details/Grenzen in godot/TESTING.md; menschliches Designurteil ARC-05 offen.
- **GitHub Issue:** Keiner verknüpft.

### ARC-02 – Alle Gegner lebendiger animieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Typgerechte Idle-, Bewegungs-, Angriffs-, Spawn-/Verschwinde- und Kollisionsanimationen für 18 vorhandene Typen mit ihren sechs Weltformen ergänzen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Reine Präsentationsanimationen mit unveränderter KI/Kollisionslogik, klar erkennbaren aktiven Gefahren und begrenzten Effekten. Pause und Cleanup korrekt; passende Lifecycle-/Geometrie-/native Prüfungen.
- **Tests / Probleme / nächster Schritt:** Alle18 Typen/108 Formen besitzen eigene Gang-/Angriffsakzente und pausierbare Lifecycle-/Trefferereignisse. Fressfeedback erst nach realem Diebstahl; Treffer am tatsächlichen Segment, normales Cleanup bleibt erhalten. Animation19/0, Gesamtsuite644/0; native5730/0 mit1296 Körper-/168 Effekt-/192 Kreaturenalphas, sechs pixelgleichen Pausebildern und Lifecycle-Ablauf, jeweils Exit0. Keine KI-/Balance-/Regeländerung; menschliches Urteil ARC-05 offen.
- **GitHub Issue:** Keiner verknüpft.

### ARC-03 – Anzeigeoptionen und F11 implementieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Einstellungen → Grafik mit Fenster-, randlosem und unterstütztem exklusivem Vollbild, Fensterauflösungen und VSync. F11 umschalten, Auswahl speichern und beim Start sicher wiederherstellen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** Plattform-/Bildschirmprüfung, sinnvolle ungültige Auflösungsfallbacks, Rückkehr zur gemerkten Fenstergrösse, atomische isolierte Einstellungsdatei und sichtbare Fehler. Automatische Speichertests und verfügbare native Modus-/F11-Prüfung dokumentiert; keine Nutzerdatenänderung in Tests.
- **Tests / Probleme / nächster Schritt:** Separater Manager/atomischer DisplayStore, Bildschirm-/Plattformprüfung, sechs gefilterte Presets, VSync, F11/Fenstergrössenrückkehr und Resize-Speicherung umgesetzt.31/0 Speicher-/Mockfälle,17/0 native Windowskontrollen,153/0 unabhängige Integration und getrennt12/0+12/0 Fokusguardprüfungen, Exit0. Gesamtsuite644/0. Kein Lesen persönlicher Displaydateien in Fixtures, bestehende SQLite/Appearance-Pfade erhalten. Dauerhaft fehlender echter OS-Fokus, andere Plattformen/DPI/Monitore bleiben manuell ARC-05.
- **GitHub Issue:** Keiner verknüpft.

### ARC-04 – Spielfeld und dekorative Ränder responsiv anpassen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Möglichst grosses vollständig sichtbares 24×20-Spielfeld mit ganzzahligen quadratischen Zellen, adaptivem HUD und über das ganze Fenster fortgesetzten sechs Themenwelten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; KI-Ausführung durch Codex.
- **Abschlusskriterien:** 16:9,16:10,21:9 sowie Mindest-/Hochformat geprüft; keine gestreckten Zellen, abgeschnittenen Menüs/HUD oder Dekorationen auf Spielfeldern. Live-Resize bewahrt Regeln, Queue und Pause; Regression, Bildprüfung und begrenzte Leistungsprobe dokumentiert.
- **Tests / Probleme / nächster Schritt:** Maximaler ganzzahliger Zellabstand bei unveränderten lokalen Koordinaten; Sidebar/Topbar, zentrierte Overlays, grössere Nichtspielmenüs und dynamische Aussenregionen umgesetzt.7/0 Layout-,11/0 Controllerfälle und644/0 Gesamtsuite. Native8684/0,46 Bilder aller sechs Welten in fünf Formaten; zusätzliche63 Grössen bis7680×2160 integriert geprüft. Begrenzte CPU-Präsentationsprobe2160/0 mit48 Feuerfeldern/sechs Kreaturen: Mittel0,4893ms, Maximum2,2420ms; keine GPU-/FPS-Garantie. Statischer Schutz-/Link-/UID-Audit PASS, Details/Grenzen in TESTING/JOURNAL; ARC-05 offen.
- **GitHub Issue:** Keiner verknüpft.

### ARC-05 – Redesign im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neues Erscheinungsbild, Gegneranimationen, Lesbarkeit und tatsächliche Anzeigewechsel auf eigenen Monitoren beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche menschliche Rückmeldung mit bekannten Methoden/Geräten dokumentiert; allgemeine Freigabe und einzelne technische Nachweise auseinanderhalten.
- **Tests / Probleme / nächster Schritt:** Allgemeine menschliche Prüfung/Zufriedenheit mit dem aktuellen Stand durch «commit, push and merge» am27.10.2026 gemäss AGENTS bestätigt; GIT-08 veröffentlicht ihn. Konkrete Personen, Geräte, Dauer oder Einzelmethoden wurden nicht genannt und werden nicht daraus abgeleitet. Abschluss gilt für die allgemeine Abnahme; vorgeschlagene Einzelprüfungen und bisherige technische Grenzen sind dadurch nicht zusätzlich nachgewiesen.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: letzte normale Gegner veröffentlichen

### GIT-07 – Gegner 17–19 committen, pushen und mergen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Den geprüften Stand mit Brandstifter, Gravitationskern und Beschwörer für Runden 17–19 auf ausdrücklichen Nutzerauftrag veröffentlichen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung und Dokumentation durch KI (Codex).
- **Abschlusskriterien:** Geprüfte Projektdateien committed und auf Featurebranch gepusht; normaler PR-Merge nach main bei erhaltener Historie. Lokaler und entfernter main synchron; keine persönlichen Datenbanken, Caches oder Laufzeiten aufgenommen. Nutzerfreigabe und tatsächliche Ergebnisse dokumentiert.
- **Nachweis / nächster Schritt:** «commit push and merge» vom 27.10.2026 bestätigt gemäss AGENTS die allgemeine Prüfung/Zufriedenheit des Nutzers. Commit 10e0ffca16646e5f5be15619575c7fbf10481abd mit 34 geprüften Projektdateien erstellt und auf feature/enemies-rounds-17-19 gepusht. [PR #10](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/10) nach bestätigter Mergefähigkeit mit erwartetem Head normal gemergt: a7325c114a35dfad0acde6bc9fee040ec96fb0a5. Lokaler main per Fast-forward identisch zu origin/main, Mergeinhalt identisch zum Featurecommit, Arbeitsverzeichnis vor Ergebnisnachtrag sauber. Vorhandene 569/0 Tests,15/0 Grenzprüfungen,1122/0 native plus separat52/0 Gravitationskontrollen geprüft; keine erneute Laufzeitsuite bei unverändertem Produktcode. Statischer Abschlussaudit PASS:194 geschützte Dateien,107 Links,89 TODO-IDs,73 Skripte/UIDs,78 alte Balancewerte; keine Legacy-/DB-/Cache-/Laufzeitaufnahme. Keine GitHub-Commitstatus-/Workfloweinträge; keine CI-Erfolge behauptet. Dieser reine Ergebnisnachtrag wird zusätzlich committed/gepusht.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: normale Gegner für Runden 17–19

### END-01 – Brandstifter, Gravitationskern und Beschwörer integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Runde 17 mit schnellem 2×2-Brandstifter und endlichen vorgewarnten Feuerlinien/-flächen; Runde 18 mit angekündigt versetzbarem 3×3-Gravitationskern und einmaligem Tempoeffekt im Feld; Runde 19 mit langsamem 2×2-Beschwörer und begrenzten, selbstständig verfolgenden Kreaturen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung und technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Ganze Rasterkörper/freie Spawnflächen, vollständige Warnungen und erneute Sicherheitsprüfungen; Feuer ohne erzwungene Todesfalle im geprüften Horizont. Gravitation nur bei aktivem Kopfkontakt, Faktor nicht stapelbar, sauberer Austritt/Ablauf und FIFO-/Schrittfortschritterhalt. Beschwörungsrampe folgt aktiver Rundenzeit, Kreaturen warnen/verfolgen/laufen aus und bleiben begrenzt. Pause/Cleanup/Timer/Äpfel und übrige Runden/Klassisch erhalten; geeignete reine und App-Tests erfolgreich.
- **Tests / Probleme / nächster Schritt:** Gesamtsuite 569/0, Exit 0, inklusive 33 neuer Logik- und 19 Appfälle; unabhängige Grenzprobe 15/0. Ganze Körper, volle Warnung/Expiry, Feuerflucht über gesamte Dauer und lange Sackgasse, Gravitationsfeld/Faktor/normalisierter Fortschritt/FIFO und vollständiges Cleanup geprüft. Kreaturenwarnung/Verfolgung/eigene Timer/Limit und volle Rundenzeitrampe bis Sekunde 32 erfolgreich. Altbestand/Klassisch unverändert. Keine verbleibenden Produktblocker in diesen Prüfungen; menschliche Beurteilung END-03 offen.
- **GitHub Issue:** Keiner verknüpft.

### END-02 – Weltvarianten, native Nachweise und Dokumentation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Je sechs eigenständige prozedurale Designs für drei neue Gegner, passende Feuer-/Gravitationseffekte und beschworene Weltkreaturen. Bestand und Hintergrundbilder erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Darstellung, KI-Bildprüfung und Dokumentation durch Codex.
- **Abschlusskriterien:**18 neue Varianten mit exakt dargestellten Kollisions-/Statusflächen, klaren Warnungen und Effekten. Native Alpha-/Rand-/Mindestgrössenprüfung und tatsächlich betrachtete Bilder, geeignete Regression und begrenzte Leistungsproben. Tatsächliche Befehle/Ergebnisse/Grenzen in TESTING/JOURNAL; TODO/README/ROADMAP aktuell. Keine externen Assets oder Git-Veröffentlichung.
- **Tests / Probleme / nächster Schritt:**18 neue eigene Weltformen und thematische Effekte/Kreaturen; native 1122/0 Kontrollen mit 216 Körper-/360 Rand-/96 Effekt-/144 Kreaturenproben,45 Bilder, Exit 0. Zu grosse Gravitations-Vollbildfixture korrigiert und 13 Bilder mit 52/0 gezielten Kontrollen erneuert; Produkt korrekt, finale 45 einzigartige Bilder. Übersicht und ausgewählte Voll-/Mindestbilder durch KI betrachtet. Bekannte Zertifikatsspeichergrenze und unnötiger Editor-Parseraufruf mit Schreibwarnungen dokumentiert. Gesamtsuite 569/0, Quit PASS; begrenzte Leistungsprobe und statischer Schutz-/Link-/TODO-/UID-Abgleich erfolgreich. Dokumentation aktuell, keine externen Assets oder Git-Veröffentlichung; END-03 offen.
- **GitHub Issue:** Keiner verknüpft.

### END-03 – Letzte normale Gegner im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Runden 17–19 über die Testhilfe mit allen Welten, drei Schwierigkeiten und langen Schlangen spielen; Feuerwege, Tempowechsel und steigende Kreaturenzahl auf Fairness beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche menschliche Rückmeldung zu Lesbarkeit, Warnzeiten, Ausweichen, FIFO/Tempo, Kreaturen und eigener Anzeige dokumentiert; nur bekannte Personen/Geräte/Methoden nennen.
- **Tests / Probleme / nächster Schritt:** Allgemeine menschliche Prüfung/Zufriedenheit mit dem aktuellen Stand durch «commit push and merge» am 27.10.2026 gemäss AGENTS bestätigt; GIT-07 veröffentlicht ihn. Konkrete Geräte, Dauer, prüfende Personen oder Einzelmethoden wurden nicht genannt und werden nicht daraus abgeleitet. Abschluss gilt für die allgemeine Abnahme; sämtliche vorgeschlagenen Einzelprüfungen sind damit nicht nachgewiesen.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Gegner 12–16 veröffentlichen

### GIT-06 – Neue Gegner committen, pushen und mergen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Den geprüften Stand mit fünf Gegnern für Runden 12–16 und ihren sechs Weltvarianten auf ausdrücklichen Nutzerauftrag veröffentlichen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung und Dokumentation durch KI (Codex).
- **Abschlusskriterien:** Geprüfte Projektdateien committed und auf Featurebranch gepusht; normaler PR-Merge nach main bei erhaltener Historie, lokale/entfernte main-Stände synchron. Keine persönlichen Datenbanken, Caches oder Laufzeiten aufgenommen; Freigabe und tatsächliche Ergebnisse dokumentiert.
- **Nachweis / nächster Schritt:** «commit push and merge» bestätigt gemäss AGENTS die Prüfung/Zufriedenheit des Nutzers. Commit 8e563891f18fbc6e8f3bab934dd3675cbb30e686 mit 36 geprüften Projektdateien erstellt und auf feature/enemies-rounds-12-16 gepusht. [PR #9](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/9) nach bestätigter Mergefähigkeit mit erwartetem Head normal gemergt: f22a282182a6910fe66522d45312cbedf27b39ca. Lokaler main per Fast-forward identisch zu origin/main; Mergeinhalt identisch zum Featurecommit, Arbeitsverzeichnis vor Ergebnisnachtrag sauber. Bestehende 517/0 Tests, 1637/0 native Kontrollen und 17/0 Grenzprüfungen geprüft; keine erneute Laufzeitsuite bei unverändertem Produktcode. Statischer Audit vor Commit PASS:177geschützteDateien,102Links,85TODO-IDs,66Skripte/UIDs,52alteBalancekonstanten. Keine GitHub-Commitstatus-/Workfloweinträge; keine CI-Erfolge behauptet. Dieser reine Ergebnisnachtrag wird zusätzlich committed/gepusht.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Gegner für Runden 12–16

### LATE-01 – Fünf neue Gegner und Interaktionen integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Elektrokäfer (12), Projektiljäger (13), Rammbock (14), Schatten-Schlange (15) und Illusionist (16) in das modulare System integrieren. Rasterkörper, angekündigte Angriffe, eigenständige Projektile, gegnerisches Wachstum und falsche Äpfel mit begrenzter Verkürzung.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung und technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Ganze sichere Spawn-/Körperflächen, sichtbare Warnzeiten, geradlinige Geschosse/Stürme ohne übersprungene Treffer, korrekte Apfelereignisse ohne Guthabenfehler und minimale Snake-Länge drei. Pause/Übergänge/Tod/Neustart räumen vollständig auf; übrige Runden/Klassisch erhalten. Geeignete reine und App-Tests erfolgreich, zentrale Parameter dokumentiert.
- **Tests / Probleme / nächster Schritt:** Gesamtsuite 517/0, Exit 0, darunter 33 neue reine und 15 Appfälle; unabhängige Grenzprobe 17/0. Ganze Körper, Warnungen, Ring-/Randflächen, unabhängige geradlinige Projektile, gesperrter Sturm, Schattenwachstum/Apfeldiebstahl und Fake-Verkürzung bis drei geprüft. FIFO/Punkte/Wallet, Pause/Cleanup und alte Runden/Klassisch erhalten. Kein verbleibender Produktblocker; technische Grenzen in TESTING. Frühere Dateien/52 Balancekonstanten geschützt; lokale Namenskopien gesichert und inhaltsidentisch wiederhergestellt. Menschliches Spielgefühl separat LATE-03.
- **GitHub Issue:** Keiner verknüpft.

### LATE-02 – Sechs Weltdesigns, native Prüfung und Dokumentation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Je sechs eigene prozedurale Formen für fünf neue Gegner und gut erkennbare thematische Angriffs-/Täuschungseffekte; bestehende Welten und Skins erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Darstellung, KI-Bildprüfung und Dokumentation durch Codex.
- **Abschlusskriterien:** Alle 30 Varianten mit konsistenten Rasterflächen, Alpha-/Rand-/Mindestgrössenprüfung und tatsächlich betrachteten Bildern. Bestehende Regression erfolgreich; tatsächliche Befehle/Ergebnisse/Grenzen in TESTING/JOURNAL, README/ROADMAP/TODO aktuell. Keine Fremdassets, Commits, Pushes oder Merges.
- **Tests / Probleme / nächster Schritt:** 30 neue eigene Formen und thematische Effekte. Finale native Prüfung 1637/0, Exit 0: 360 Alpha-/600 Rand-/60 Effektproben, 92 PNGs, Knickkörper pixelweise geprüft; Übersicht und ausgewählte Voll-/Mindestbilder durch KI betrachtet. Acht zwischenzeitliche Vulkan-Projektilkonturfehler korrigiert und vollständig nachgeprüft. Bekannter Zertifikatsspeicherhinweis dokumentiert, keine Skriptfehler. Gesamtsuite 517/0, Beenden QUIT_PASS; Schutz-/Link-/TODO-/UID-Abgleich erfolgreich. README/ROADMAP/TODO/JOURNAL, ENEMIES/FEATURES/ROGUELIKE/TESTING aktualisiert; menschliche Beurteilung LATE-03 offen. Keine externen Assets, kein Commit/Push/Merge.
- **GitHub Issue:** Keiner verknüpft.

### LATE-03 – Gegner 12–16 im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Über die temporäre Rundenauswahl alle neuen Gegner mit drei Schwierigkeiten, längeren Schlangen und sechs Welten spielen; Warnungen, Tempo und falsche Äpfel auf Fairness beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche menschliche Rückmeldung zu Lesbarkeit, Reaktionszeiten, Projektil-/Sturmrichtung, Apfelkonkurrenz und Verkürzung dokumentiert; nur bekannte Personen, Geräte und Methoden nennen.
- **Tests / Probleme / nächster Schritt:** Allgemeine menschliche Prüfung/Zufriedenheit mit dem aktuellen Stand durch «commit push and merge» gemäss AGENTS bestätigt; GIT-06 veröffentlicht ihn. Konkrete Geräte, Dauer, prüfende Personen oder Einzelmethoden wurden nicht genannt und werden nicht daraus abgeleitet. Abschluss gilt für die allgemeine Abnahme, nicht als Nachweis sämtlicher vorgeschlagener Einzelprüfungen.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: geprüften Gegnerstand veröffentlichen

### GIT-05 – Erweiterte Gegner und Testhilfe committen, pushen und mergen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Den vollständig geprüften aktuellen Stand mit Gegnern für 6–9/11, grösseren Körperflächen, Frostverzögerung, Netzstopp/Immunität, zweiten Angreifern und entfernbarer Rundentesthilfe veröffentlichen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung durch KI (Codex).
- **Abschlusskriterien:** Commit mit beauftragten Projektdateien, erfolgreicher Push und normaler PR-Merge nach main bei erhaltener Historie. Keine Datenbanken/Caches/Laufzeiten aufgenommen; lokaler und entfernter main synchron, Ergebnisse/Freigabe dokumentiert.
- **Nachweis / nächster Schritt:** Nutzerfreigabe durch «commit push and merge» gemäss AGENTS. Commit 522537141a9900e78a2bf6064d354374b9dd4b13 mit 54 geprüften Projektdateien auf feature/enemies-rounds-6-11 erfolgreich gepusht. [PR #8](https://github.com/silvanulshoefer-svg/Game_Silvan-Robin/pull/8) normal gemergt: 37224b0adc4936678c06a08d7798b65f2af08907; lokaler main per Fast-forward identisch zu origin/main, Mergeinhalt identisch zum Featurecommit, Arbeitsverzeichnis sauber. Bestehende 469/0 Tests und 328/0 native Kontrollen geprüft, keine neue Laufzeitprüfung bei unverändertem Produktcode. Statischer Abschlussaudit erfolgreich; GitHub meldete keine Commitstatus-/Workflowläufe. Fehlende lokale origin-/Branch-Referenzen gezielt wiederhergestellt, Historie erhalten. Dieser Ergebnisnachtrag wird separat als Dokumentation committed und gepusht; keine weiteren Spielaufgaben daraus abgeleitet.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Netzspinne und kurzer Bewegungsstopp

### SPIDER-01 – Grössere Spinne, Netzflächen und Bewegungsstopp

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Runde 9: echte 2×2-Spinne mit sechs angepassten Weltformen, mehr zusammenhängende endliche Netzzellen. Bisherige Abbiegesperre durch 0,75 s vollständigen Snake-Stopp und kurze anschliessende Immunität ersetzen. Gegner/Rundentimer laufen weiter; angekündigte Spinnenkontakte mit ruhenden Körpersegmenten sind tödlich.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung und technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Alle vier Körperzellen bei Spawn/Bewegung/Kollision korrekt, sichtbare zusammenhängende Netze mit Ablauf. Weder Bewegung noch Richtungswechsel während Stopp; keine Queue-Nachholbewegung oder Dauerfalle. Pause friert alle betroffenen Timer/Spinne, Übergänge/Neustart/Tod räumen auf. Klassische und übrige Gegnerregression erhalten, native sechs Varianten geprüft, Parameter dokumentiert.
- **Tests / Probleme / nächster Schritt:** Finale Gesamtsuite 469/0, Exit 0, einschliesslich 15 neuer Fälle: 0,75-s-Stopp, 0,5-s-Immunität, Echtzeit bei langen Frames, Queue/Interpolation, Pause/Reset und tödliche angekündigte Spinnenkontakte an ruhenden Körpersegmenten. Native Ausgabe 328/0 mit 72 Alpha-/120 Randproben und 32 Bildern; alle sechs Varianten sowie Minimum-/Randbilder durch KI betrachtet. Unabhängige Szenenprobe erfolgreich. Native/review Sandbox meldete Zertifikatsspeicherhinweis, keine Skriptfehler; Details in TESTING. Kein Commit/Push/Merge. Menschliche Fairnessprüfung SPIDER-02 offen.
- **GitHub Issue:** Keiner verknüpft.

### SPIDER-02 – Neue Netzspinne menschlich beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Runde 9 über die Testauswahl auf eigenen Geräten spielen und 2×2-Körper, Netzerkennung, 0,75-s-Stopp, Immunität und tatsächliche Bedrohung beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche Rückmeldung zu Fairness, langen Schlangen, drei Schwierigkeiten, allen Welten und Pause/Weiterlaufen dokumentiert; nur bekannte Personen/Methoden/Geräte nennen.
- **Tests / Probleme / nächster Schritt:** Allgemeine menschliche Freigabe des aktuellen Stands durch «commit push and merge» gemäss AGENTS. Konkrete prüfende Personen, Geräte, Dauer und einzelne Methoden wurden nicht genannt. Diese Details und die vorgeschlagenen Einzelprüfungen werden nicht als durchgeführt behauptet; der Abschluss gilt für die allgemeine Abnahme/Zufriedenheit, nicht als zusätzlicher technischer Testnachweis.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Gegnergrössen, Steuerungseffekte und Verstärkung

### REWORK-01 – Rasterflächen und Gegnerbalance überarbeiten

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Mine/Käfer/Bombe auf 2×2, Verfolger richtungsabhängig 4×2 und Teleportgeist auf 3×3 echte Rasterfelder vergrössern. Bombenexplosion 4×4 mit Randbehandlung; Käfer/Dieb doppelt so schnell. Alle sechs Weltvarianten und bestehende Mechaniken erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung/Prüfung durch KI (Codex).
- **Abschlusskriterien:** Alle Körper-/Warn-/Gefahren-/Spawn-/Bewegungsflächen rastergenau und im Brett, ganze Körper kollidieren korrekt; Verfolger mit eigenständigem langen Design statt Verzerrung. Passende automatische und native Nachweise, klassische Regression erhalten.
- **Tests / Probleme / nächster Schritt:** Finale Gesamtsuite 454/0, Exit 0; darunter 15 neue Geometrie-/Mehrinstanzfälle und angepasste bestehende Prüfungen. Native Ausgabe 1498/0, 360 Alpha-Konturproben, 600 Randproben, 80 Bilder und Übersicht. Echte Körperflächen, Verfolgerrotation, Warn-/Explosionsfläche und doppelte Schrittfrequenzen geprüft. Initial zu knappe Konturen zweier neuer Darstellungen korrigiert, finale native Prüfung sauber. Technische Grenzen in TESTING; menschliches Balancing separat REWORK-04.
- **GitHub Issue:** Keiner verknüpft.

### REWORK-02 – Frostverzögerung und zuverlässige Netzsperre

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Frosttempo vollständig durch zentral konfigurierbare Richtungsverzögerung ersetzen; Ursache übersprungener Netze beheben. Gemeinsame Verwaltung der zeitlich begrenzten Steuerungseffekte und sichere Input-Queue.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung/Prüfung durch KI (Codex).
- **Abschlusskriterien:** Normales Bewegungstempo bei Frost, spürbare Verzögerung von zunächst 0,3 s ohne FIFO-Verlust/Duplikate/Umkehr oder Queue-Bypass. Jedes neue aktive Netz löst Sperre aus, blockierte Eingaben werden verworfen. Pause und Ende/Neustart/Wechsel korrekt, Ursache und Prüfungen dokumentiert.
- **Tests / Probleme / nächster Schritt:** Belegte Ursachen: _web_lock_is_safe konnte die Wirkung still unterdrücken; boolescher Dauerkontakt unterschied benachbarte Netze nicht. Zentrale Verwaltung implementiert; neun reine Fälle plus Appfälle für echte FIFO-Verzögerung, gepufferte Turns, Nachbar-Netze, Ablauf/Pause/Reset erfolgreich. Finale 454/0 mit klassischen Regel-/Steuerungsprüfungen. Grundtempo bleibt bei allen Schwierigkeiten gleich; Eingaben während Netzsperre werden verworfen. Reaktionszeit/Fairness manuell REWORK-04.
- **GitHub Issue:** Keiner verknüpft.

### REWORK-03 – Zweite Wächter und Pilze nach 20 Sekunden

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Runde 7/11 bekommen nach 20 aktiven Rundensekunden einen zweiten Gegner desselben Typs mit eigenem Angriffstimer. Überlappende Giftfelder korrekt verwalten und beide Instanzen bereinigen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung/Prüfung durch KI (Codex).
- **Abschlusskriterien:** Exakte Rundenschwelle unabhängig von Simulationscap, keine Spawnüberlappung mit Schlange oder Gegner, vollständige Warnung, unabhängige Zyklen und sichere kombinierte Gefahren. Pause, Übergänge und vollständiges Cleanup automatisiert geprüft; beide Instanzen sichtbar.
- **Tests / Probleme / nächster Schritt:** Mehrinstanz-Director und native Darstellung implementiert; volle 454/0 Regression. Zusätzlich 30 Seeds pro Runde bei 19,9999/20,0 s, volle Warnzeit, keine Überlappung/Mehrfachverstärkung, getrennte Zyklen, aktive Giftquellen und Cleanup geprüft. Controller berücksichtigt auch lange Frames und Pause. Beide Typen auf allen sechs Welten nativ dargestellt; aktive Giftwolke bleibt bei überlappender Warnung sichtbar. Details/Logs in TESTING.
- **GitHub Issue:** Keiner verknüpft.

### REWORK-04 – Neue Balance menschlich prüfen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neue Körpergrössen, verdoppeltes Tempo, Frostverzögerung, Netzsperren und zwei unabhängige Angreifer in echten Runden beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche Rückmeldung zu Fairness, Reaktionszeit, Richtungsverzögerung, langen Schlangen und allen sechs Welten dokumentiert; nur genannte Methoden/Geräte/Personen eintragen.
- **Tests / Probleme / nächster Schritt:** Allgemeine Nutzerfreigabe durch «commit push and merge» gemäss AGENTS, einschliesslich des aktuellen Nachfolgestands mit Netzstopp. Person/Gerät/Dauer/Einzelmethoden nicht genannt; weitergehende Detailprüfungen nicht daraus abgeleitet. Testauswahl DEV-01 bleibt verfügbar.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: temporär die Startrunde wählen

### DEV-01 – Entfernbare Rundenauswahl zum Testen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Im Hauptmenü eine temporäre Auswahl von Runde 1–20 für frische Roguelike-Teststarts anbieten; eigener Abschaltschalter und dokumentierte einfache Entfernung.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung/Prüfung durch KI (Codex).
- **Abschlusskriterien:** Auswahl/Abbrechen funktionieren; korrekter Timer/Gegner und frische Schlange ohne übersprungene Belohnungen. Normale Starts, Neustarts und Rundenübergänge erhalten; keine Speicherung der Testauswahl. Hilfe vollständig abgegrenzt und Entfernung erklärt; passende Tests erfolgreich.
- **Tests / Probleme / nächster Schritt:** Gesamtsuite 425/0, Exit 0, davon fünf neue Integrationsfälle: Dialog/Abbrechen/Bestätigen, alle 20 Startzustände, ungültige/veraltete Aktionen, normale Starts/Neustarts/Übergänge/Sieg sowie unveränderte Einstellungen/Highscores. Separater Quit-Test QUIT_PASS, Exit 0. Vier native Bilder bei 960×864 und 640×576 erstellt; kleine Menü-/Dialogansicht durch KI betrachtet, kein Clipping erkannt. Ein alter Menütest erwartete exakt fünf Buttons; gezielt um die temporäre Ausnahme ergänzt. Abschaltung/Entfernung in ROGUELIKE dokumentiert. Echte menschliche Bedienprüfung und tatsächliche spätere Entfernung noch nicht durchgeführt; keine Git-Veröffentlichung.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Gegner für Runden 6–9 und 11

### ADV-01 – Fünf neue Gegner und Statuswirkungen integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Frostgeist (6), Laserwächter (7), Teleportgeist (8), Netzspinne (9) und Giftpilz (11) modular ergänzen. Sichere Warnungen, begrenzte Felder, kontrolliertes Frosttempo, kurze Netzsperre mit sicherer Queue und vollständige Bereinigung. Runde 10 sowie Gegner 1–5 unverändert erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Richtige Rundenzuordnung, zentrale Parameter, faire rastergenaue Warn-/Angriffsphasen, geprüfte Statusabläufe und Pausen-/Übergangs-/Neustartbereinigung. Klassisch, Wallet, Highscores und frühere Gegner bestehen die passenden Regressionen.
- **Tests / Probleme / nächster Schritt:** Modular implementiert; finale Gesamtsuite 420/0, davon 26 neue Simulationen und 19 neue Appfälle. Frostablauf inklusive Schrittgrenzen, Nichtstapeln, Netzsperre/Queue und sichere Geradeausroute, Laserphasen, Teleportprüfung, Giftringe/Expiration, lange Schlangen, Pause/Bereinigung, Äpfel/Wallet/Highscores und Classic geprüft. Review fand Frost-Folgeschritt nach Hitch; ganzzahlige unterdrückte Schritte werden nun verworfen, Regression erfolgreich. Alte Gegnerklassen/-werte, RoundSchedule und Kernregeln unverändert. Grenzen/Logs in godot/TESTING.md; menschliche Schwierigkeit/Fairness separat ADV-03.
- **GitHub Issue:** Keiner verknüpft.

### ADV-02 – Weltvarianten und technische Nachweise

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Je sechs kosmetische Varianten und passende Effekte für die fünf neuen Gegner ergänzen, nativ prüfen und Architektur, Parameter sowie Testgrenzen dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung und technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** 30 neue Varianten, identische Mechaniken/Rasterflächen pro Welt, gut erkennbare Warnungen und Gefahren, Frost-Verblassen, geprüfte native Ausgabe und aktualisierte Projektdokumentation. Bestehende Grafiken erhalten.
- **Tests / Probleme / nächster Schritt:** 30 neue Designs plus 30 erhaltene Varianten; final nativ 1124/0, darunter 360 Alpha-Konturproben, 600 Randproben und 79 Bilder in zwei Grössen. Übersicht und ausgewählte Effektbilder durch KI betrachtet; keine blockierenden Darstellungsfehler erkannt. Identische Mechanik bei allen 30 neuen Weltpaaren automatisiert geprüft. Editorimport, Hauptszene und Quit Exit 0. Dokumentation/Links/UIDs/geschützte Dateien und Whitespace geprüft; siehe TESTING/JOURNAL. Neue Formen prozedural, keine fremden Assets. Eigene DPI/Geräte und menschliche Bewegungsbeurteilung offen in ADV-03.
- **GitHub Issue:** Keiner verknüpft.

### ADV-03 – Neue Gegner in echten Runden beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Runde 6–9 und 11 auf eigenen Geräten mit allen Welten, verschiedenen Schwierigkeiten und längeren Schlangen spielen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche menschliche Rückmeldung zu Reaktionszeiten, Frosttempo, Netzsperre/Steuerung, Teleports, Lasern, Gift-Routen und Sichtbarkeit dokumentiert; nur genannte Personen, Methoden und Geräte festhalten.
- **Tests / Probleme / nächster Schritt:** Allgemeine Freigabe des aktuellen Nachfolgestands durch «commit push and merge» gemäss AGENTS. Frühere Frosttempo-/Netzsperrenmechaniken wurden inzwischen ausdrücklich ersetzt; ihre historischen Tests werden nicht nachträglich als menschlich geprüft ausgegeben. Einzelmethoden, Geräte, Dauer und Personen bleiben ohne gesonderte Angaben unbelegt; aktuelle Checkliste in [godot/ENEMIES.md](godot/ENEMIES.md) bleibt Referenz.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: geprüfte Gegner committen, pushen und mergen

### GIT-04 – Gegner und Balancing veröffentlichen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Ausdrücklich freigegebenen Gegnerstand samt Balancing, Tests und Dokumentation committen, pushen und per normalem Pull-Request-Merge nach main übernehmen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung durch KI (Codex).
- **Abschlusskriterien:** Aussagekräftiger Commit, erfolgreicher Push und nachvollziehbarer Merge bei erhaltener Historie; lokaler und entfernter main synchron, keine persönlichen Daten/Caches/Laufzeiten aufgenommen. Freigabe und tatsächliche Ergebnisse im Journal, Startbefehl mitgeteilt.
- **Nachweis:** Nutzerfreigabe durch «push commit and merge» gemäss AGENTS. Commit 2e62815 mit 40 geprüften Projektdateien erstellt und Featurebranch erfolgreich veröffentlicht. PR #7 nach bestätigter Mergefähigkeit mit normalem Merge 9a6e42a nach main übernommen; lokaler main konfliktfrei auf denselben Stand vorgezogen, Merge-Dateibaum identisch zum Feature-Commit. Arbeitsbaum danach sauber. Vor Veröffentlichung 153 geschützte Dateien unverändert (AGENTS bewusst um Startbefehlregel ergänzt), 14 Dokumente/91 Links/70 TODO-IDs/45 Skripte und UIDs sowie Whitespace geprüft. Vorhandene 375/0 und native Ergebnisse für unveränderten Code nicht erneut ausgeführt. Abschlussnachtrag in TODO/JOURNAL separat sichern; Startbefehl wird mitgeteilt.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Gegnerbalancing für Runde 1–5

### BAL-01 – Grösse, Tempo und Angriffszyklen erhöhen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Bestehende fünf Gegner grösser darstellen und ihre Bewegung beziehungsweise Angriffshäufigkeit erhöhen; Käfer häufiger abbiegen und Verfolger vorausschauend planen lassen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Zentrale Grössen-/Tempo-/Intervallwerte, ungefähr 30–50 % grössere Figuren und 40–60 % höhere mobile Geschwindigkeit. Sichtbare faire Warnungen, keine neuen unsichtbaren Trefferflächen oder unsicheren Spawns; grössere angekündigte Bombenfläche. Alle 30 Weltvarianten erhalten. Rundendauern, Eingaben, Apfelzählung, Skins und Hintergründe unverändert.
- **Nachweis:** Zentrale Skalierung 1,35, mobile Intervalle durch 1,5 geteilt; Mine 3,55-s-Zyklus (~44 % häufiger), Bombe 5,3-s-Zyklus (~42 %) und Radius-2-Kreuz. Käfer plant nach drei Schritten eine Kurve, Verfolger höchstens zwei Felder voraus. 45 reine und 34 Appfälle erfolgreich; darunter tatsächliche Frequenzmessungen, stabile Warnziele, neun Gefahrenfelder und 600 Geometriekontexte. Zusätzliche native Konturmessung fand zu kleine Randgrenzen; korrigiert und 360/0 Pixelprüfung sowie vollständige 375/0 Regression danach erfolgreich. Alle 30 Stile erhalten; menschliche Balanceprüfung BAL-03 offen.
- **GitHub Issue:** Keiner verknüpft.

### BAL-02 – Geändertes Balancing technisch prüfen und dokumentieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neue Geschwindigkeiten, Richtungswechsel, Verfolgung, Bombenfläche, Warn-/Kollisionsgeometrie und erhaltene Funktionen automatisiert sowie nativ prüfen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Passende Logik-/App-Regressionen und native Darstellung auf sechs Welten erfolgreich; tatsächliche Ergebnisse und Grenzen in JOURNAL/TESTING, aktuelle Werte in ENEMIES und README. Vorhandene Daten und geschützte Dateien erhalten, kein Commit/Push/Merge.
- **Nachweis:** Finale Gesamtsuite 375/0 und 360 native Pixelprüfungen erfolgreich. Native Hauptszene mit 697 Kontrollen/50 Bildern, allen 30 Varianten und zwei Grössen, Exit 0/stderr leer. Übersicht und 14 zusätzliche Aufnahmen durch unabhängige KI betrachtet; keine blockierenden Darstellungsprobleme. README/ROADMAP/JOURNAL/ENEMIES/TESTING aktualisiert. 154 geschützte Dateien bytegleich, alter Journaltext erhalten, 14 Dokumente/91 lokale Links/69 eindeutige TODO-IDs/45 GDScripts samt UIDs und Whitespace geprüft. HEAD unverändert, Index leer; kein Commit/Push/Merge. BAL-03 bleibt offen.
- **GitHub Issue:** Keiner verknüpft.

### BAL-03 – Neue Schwierigkeit im echten Spiel beurteilen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Nach dem Balancing die Runden 1–5 selbst spielen und Schwierigkeit, Reaktionszeit und Lesbarkeit beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Allgemeine menschliche Rückmeldung und Freigabe des geänderten Stands dokumentiert. Konkrete Einzelprüfungen zu Abbiegen/Verfolgung, Bombenfeldern, Diebstahl, Geräten oder kleinen Fenstern nur als durchgeführt ausweisen, wenn genannt.
- **Nachweis:** «push commit and merge» bestätigt gemäss dauerhafter Vereinbarung Prüfung und Zufriedenheit mit dem aktuellen Stand. Keine prüfende Person, Einzelmethoden, Geräte oder Dauer genannt; diese Details bleiben unbelegt. Frühere Rückmeldung zu funktionierenden, aber zu einfachen Gegnern bleibt historisch erhalten.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: neue Rundendauern und Gegner für Runde 1–5

### ENEMY-01 – Zentrale Zeiten und faire Gegnerlogik

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Rundenplan auf 20/40/60 Sekunden umstellen und Stachelmine, Wanderkäfer, Verfolger, Zeitbombe und Apfeldieb getrennt mit zentralen Balancingwerten implementieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Exakter 20-Runden-Plan, nur ein vorgesehener Typ je Runde 1–5 und keine Gegner 6–20. Freie faire Spawns mit Vorwarnung, nachvollziehbare Rasterbewegung, klarer Bombenbereich; nichttödlicher Diebstahl ohne Punkte-/Guthabenabzug. Bei fehlendem sicheren Platz warten. Logik unabhängig vom Hintergrund und von Darstellung/Speicherung.
- **Nachweis:** RoundSchedule auf 20/40/60 umgestellt; acht modulare Balance-/Basis-/Verhaltens-/Director-Skripte mit genau fünf Typen. 34 pure Gegnerfälle und 32 Managerfälle erfolgreich, einschliesslich fairer Spawns, Revalidierung, voller/langer Schlange, Warnungen, kardinaler Bewegung, Diebstahl und zentraler Parameter. Runde 6–20 leer. Klassische Regeln/Wallet unverändert; neue Gesamtdauer 740 s / 12:20.
- **GitHub Issue:** Keiner verknüpft.

### ENEMY-02 – Integration und sechs thematische Gegnerdarstellungen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Gegner in Roguelike-Lebenszyklus integrieren und fünf Designs jeweils passend zu sechs bestehenden Welten prozedural darstellen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** 30 erkennbare Varianten mit gemeinsamer Zellfläche/Kontur, sichtbare Warnungen und exakt gezeichneter Gefahr. Pause stoppt Gegnerzeit; Abschluss/Tod/Main/Neustart bereinigen alles. Bestehende Todesanimation bei Kontakt, freier neuer Apfel bei Diebstahl, klassisch ohne Gegner. Skins, Raster, Eingaben und Hauptmenü erhalten.
- **Nachweis:** Controller verbindet Ereignisse mit vorhandener Todesanimation/Food/Übergängen, gemeinsame EnemyView unter unveränderter BoardView und zentraler 30-Varianten-Katalog. 31 Appfälle erfolgreich: Pause/Tod/Aufräumen, Äpfel, Diebstahl, freie Nahrung, genaue sichtbare Kollisionszellen, Weltwechsel und späte Ereignisse. Native Wiederholung 499 Kontrollen/50 Bilder auf zwei Grössen; alle 30 Stile sowie Warn-/Explosionsflächen durch KI betrachtet. Native Übersicht in docs/enemies/overview.png; kleine Details/Countdown in Bewegung bleiben menschlich zu beurteilen.
- **GitHub Issue:** Keiner verknüpft.

### ENEMY-03 – Regression, native Gegnerprüfung und Dokumentation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Gegnermechaniken, Zeitplan, Übergänge, Warn-/Kollisionsflächen und erhaltene Spielfunktionen prüfen; Balancing und Grenzen dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Geeignete pure und App-Tests, native Darstellung aller fünf Gegner auf sechs Welten; Pause, Tod, Diebstahl, Zählung, Bereinigung und klassischer Modus geprüft. README/ROADMAP/TODO/JOURNAL und Testnachweis aktuell. Tatsächliche Tests/Grenzen benannt, Daten/Bestand geschützt; kein Commit/Push/Merge.
- **Nachweis:** Abschliessende Gesamtsuite 361/0 und separater Quit-Test erfolgreich. Echter Schlussframefehler nach erstem 357/0-Lauf gefunden, mit vier Regressionen reproduziert (1/4 vor Fix), durch chronologische Teilintervalle behoben (4/4 danach) und volle Suite/native Hauptszene erneut erfolgreich. Finale native Prüfung 499 Kontrollen/50 Bilder, stderr leer; erste 476-Kontrollen-Bildprüfung erhalten. README/ROADMAP/JOURNAL/FEATURES/ROGUELIKE/TESTING und neue ENEMIES-Anleitung/Übersicht aktuell. Schutz-/Link-/Status-/UID-Abgleich siehe JOURNAL. Kein Commit/Push/Merge; ENEMY-04 offen.
- **GitHub Issue:** Keiner verknüpft.

### ENEMY-04 – Gegner mit echten Spielrunden beurteilen

- [ ] **Status:** Bereit
- **Beschreibung:** Auf eigenen Geräten die ersten fünf Runden mit unterschiedlichen Skins/Welten spielen und Fairness, Warnungen sowie Lesbarkeit beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Menschliche Rückmeldung zum tatsächlichen Spielgefühl, Reaktionszeit, langen Schlangen, Gegnern/Warnungen und eigenen Anzeigeeinstellungen dokumentiert. Nur genannte Person, Methoden und Ergebnisse eintragen.
- **Nachweis / nächster Schritt:** Der anschliessende Nutzerauftrag bestätigt, dass die fünf Gegner gut funktionieren, aber zu einfach sind. Person, Gerät und einzelne Testmethoden wurden nicht genannt; die umfassenden Kriterien bleiben damit nicht vollständig belegt. Konkrete Folgearbeit BAL-01 bis BAL-03 erhöht die Schwierigkeit; deren neue menschliche Prüfung steht aus.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: geprüften Stand veröffentlichen

### GIT-03 – Rundensystem und Banner-Anpassungen veröffentlichen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Auf ausdrücklichen Nutzerauftrag den aktuellen Roguelike-/Menüstand committen, pushen und per Pull Request in main mergen; dauerhafte Bedeutung der Git-Kurzform dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung durch KI (Codex). Nutzer bestätigt Prüfung und Zufriedenheit, ohne neue Namenszuordnung.
- **Abschlusskriterien:** Aussagekräftiger Commit mit beauftragten Dateien, erfolgreicher Push und nachvollziehbarer normaler Merge; main lokal/remote synchron. Keine persönlichen Daten/Caches/Laufzeiten aufgenommen. Freigabevereinbarung in AGENTS und tatsächliche Git-Ergebnisse im Journal; bestehende Historie erhalten.
- **Nachweis:** Commit 2344380 mit 27 geprüften Projektdateien erstellt und origin/feature/roguelike-rounds veröffentlicht. Pull Request #6 nach bestätigter Mergefähigkeit konfliktfrei mit normalem Merge f2205ff in main übernommen; lokaler main auf identischen Remote-Stand vorgezogen. Dateibaum des Merge identisch zum Feature-Commit; Arbeitsbaum vor Abschlussnachtrag sauber. Freigabevereinbarung in AGENTS dauerhaft festgehalten. 115 Dateien gegen aktuelle Schutzbasis unverändert; persönliche Daten/Caches/Laufzeiten ausgeschlossen. Vorhandene 296 Tests für unveränderten Code nicht wiederholt. Tatsächliche Git-Ergebnisse in JOURNAL; reinen Abschlussnachtrag zusätzlich sichern.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Banner-Modusauswahl und Apfel-Icons

### MENU-01 – Spielmodus über das Hauptmenü-Banner wählen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Gesamtes Snake-Banner mit Hover/Fokus anklickbar machen; Auswahl Klassisch/Roguelike markieren, speichern und beim nächsten Play verwenden.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Beide Modi per Maus/Tastatur auswählbar; Auswahl kehrt ins Hauptmenü zurück, ist dort sichtbar und nach Neustart erhalten. Alte Einstellungen lesbar, Fehler verständlich, keine Änderung an Spielregeln/Zeiten/Zählern. Hauptmenüdesign weitgehend erhalten.
- **Nachweis:** Gesamtes Banner als nativer Button mit dezentem Hover/Fokus, ausgewählte Karte markiert, Modus im Hauptmenü sichtbar. selected_mode getrennt vom aktiven mode; atomare Speicherung als [game] mode in vorhandener appearance.cfg. 24 neue Auswahl-/Persistenzfälle und beide bestehenden App-Suiten erfolgreich; vollständige Regression 296/0. Native Prüfung aller Bannerbereiche und Starts bei drei Grössen, zweiter Prozess lädt Auswahl und startet frische Runde. Legacy-/defekte Dateien, Schreibfehler und erhaltene andere Einstellungen geprüft; keine Spielregeländerung.
- **GitHub Issue:** Keiner verknüpft.

### MENU-02 – Runde und Guthaben mit unterschiedlichen Apfel-Icons kennzeichnen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Kleinen roten Apfel für Rundenäpfel und goldene Apfelwährung für Guthaben im HUD und Rundenabschluss ergänzen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung und technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Einheitliche Icongrösse, unterschiedliche Formen/Farben, saubere Ausrichtung und Lesbarkeit bei unterstützten Fenstergrössen. Wiederverwendete Darstellung ohne Emoji-/Asset-Abhängigkeit. Beide Modi starten korrekt; geeignete Regression/native Bildprüfung und Grenzen dokumentiert, keine Spiellogikänderung und kein Commit/Push/Merge.
- **Nachweis:** Gemeinsame 22 × 22-Pixel-Control zeichnet roten Apfel und goldene Apfelmünze, ohne Eingaben abzufangen. In HUD und Ergebnis-Statcards verwendet. Native Hauptszene 180 Kontrollen bei 640 × 576, 880 × 792 und 960 × 864; alle 21 Bilder durch KI geprüft, keine blockierende Überlappung oder unklare Markierung. Vollständige Suite 296/0, separater Quit- und zweiter Prozess-Test erfolgreich. 105 geschützte Dateien unverändert, Dokumentation/Links/Status/UIDs geprüft. Echte Monitor-/DPI-/Spielabnahme bleibt separat offen; kein Commit/Push/Merge.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: Roguelike-Grundsystem mit 20 Runden

### ROUND-01 – Zentrale Rundenverwaltung, Timer und Apfelguthaben

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Genau 20 zeitgesteuerte Runden, zentrale Dauern/Bossmetadaten und getrennte Rundenzähler, Gesamtsammlung und Guthaben implementieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Runden 1–5 je 30 s, 6–9/11–19 je 60 s, 10/20 je 90 s; nur 10/20 intern Bossrunden. Countdown unabhängig von Bildrate, Pause/Stopp/Neustart und idempotente Übergänge. Kein automatischer Rundenstart, keine Runde 21, kein Gegner/Boss/Shop. Guthaben im aktuellen Durchlauf zwischen Runden erhalten.
- **Nachweis:** RoundSchedule, RoundManager und AppleWallet separat implementiert. 32 Managerfälle erfolgreich: exakter Plan, Bossflags, alle 20 Runden, kein automatisches Next/keine 21, Wallet/Resets, Pause, ungültige Deltas und mehrere Bildraten. Deadline-Rundungsfehler reproduziert, mit 1-ns-Resttoleranz behoben und Regression erfolgreich. Gesamtsuite 272/0; keine Gegner-/Kaufmechanik. Guthaben bleibt ausschliesslich im aktuellen Run erhalten.
- **GitHub Issue:** Keiner verknüpft.

### ROUND-02 – Modusauswahl, Rundenübergänge und Oberfläche

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neuen Roguelike-Modus ergänzen, klassischen Start erhalten; Rundentimer/-äpfel/Guthaben, Abschluss, neuer Run und Sieg integrieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Klassische Regeln/Highscores unverändert; Roguelike-Werte nicht in klassische Rangliste schreiben. Runde beginnt erst nach Spieleraktion mit Startschlange, freier neuer Nahrung, leerer Queue und sauberen Effekten. Pause/Tod stoppen Timer; 20. Ablauf führt zu eigenem Sieg. HUD verdeckt/verändert kein Spielfeld und bleibt in unterstützten Grössen bedienbar.
- **Nachweis:** Klassischer Start und neue Roguelike-Auswahl, HUD, Abschluss/Sieg und Game-Over-Statistik integriert. 31 neue Appfälle erfolgreich, darunter echte Apfelereignisse, Resets, Tod, Pause, Highscore-Trennung und volles Brett. Native UI 300 Kontrollen bei drei Grössen; integrierte Hauptszene 359 Kontrollen, 20 Runden und 66 kosmetische Paare. Alle 30 integrierten Bilder durch KI geprüft. Kein HUD-Neuaufbau pro Tick, bestehende Fokuswege und Brettgeometrie erhalten. Neuer Durchlauf setzt alles zurück, keine Resume-Datei implementiert.
- **GitHub Issue:** Keiner verknüpft.

### ROUND-03 – Regression, native Prüfung und Dokumentation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Rundenplan, alle Übergänge, Randfälle, klassischen Modus und erhaltene Darstellung prüfen und kurze manuelle Testanleitung erstellen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Geeignete Unit-/App-Tests und native Bilder/Eingaben; Pause, Äpfel, Tod, Sieg, keine Runde 21 und klassischer Modus nachgewiesen. Daten und bestehende Skins/Welten/Regeln erhalten, Dokumente aktuell und Grenzen benannt. Kein Commit/Push/Merge.
- **Nachweis:** Abschliessend 272 Godot-Fälle und separater Quit-Test erfolgreich, Exit 0. Native 300 UI-/359 integrierte Kontrollen ohne finale stderr-Diagnosen; kurzer echter Countdown-/Pause-Nachweis, alle 20 Runden ansonsten synthetisch beschleunigt. 71 Dateien als Schutzbasis, darunter persönliche Daten, Regeln/Queue, Renderer, Assets und Pygame. README/ROADMAP/JOURNAL und godot/ROGUELIKE.md/TESTING.md aktualisiert; Methoden, gefundene Timer-/Vollbrettfehler und Grenzen dokumentiert. Statischer Abschlussabgleich siehe JOURNAL; kein Commit/Push/Merge, menschliche Langzeitprüfung separat ROUND-04.
- **GitHub Issue:** Keiner verknüpft.

### ROUND-04 – Roguelike mit echten Spielrunden prüfen

- [ ] **Status:** Bereit
- **Beschreibung:** Neues Rundensystem auf den eigenen Geräten mit tatsächlichen Eingaben, Pausen und vollständigen Runden beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Runde/Timer/Äpfel/Guthaben, Pause/Neustart, Übergänge, Tod und Sieg sowie Lesbarkeit und längeres Spielen beurteilt. Person, Datum, Gerät und tatsächliche Ergebnisse dokumentiert. Beschleunigte automatisierte Übergänge von echter Spielzeit unterscheiden.
- **Nachweis / nächster Schritt:** Nachträgliche Nutzerfreigabe am 26.10.2026: Der aktuelle Commit-/Push-/Merge-Auftrag bestätigt laut ausdrücklicher Vereinbarung Prüfung und Zufriedenheit. Keine zusätzliche allgemeine Freigabe erforderlich. Person/Gerät/Einzelmethoden und ein vollständiger 18:30-Minuten-Durchlauf wurden nicht genannt; die konkrete Langzeit-/DPI-/Editor-Checkliste bleibt daher als nicht belegter Prüfumfang erhalten. Sieben Schritte in godot/ROGUELIKE.md; die frühere technische Prüfung wird nicht rückwirkend zur menschlichen Durchführung.
- **GitHub Issue:** Keiner verknüpft.

## Vorheriger Auftrag: sechs zusätzliche Themenskins

### GIT-02 – Themenskins veröffentlichen und mergen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Auf ausdrücklichen Nutzerauftrag die geprüften sechs Themenskins und ihre Dokumentation committen, pushen und in main mergen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung durch KI (Codex).
- **Abschlusskriterien:** Aussagekräftiger Commit, erfolgreicher Push und nachvollziehbarer Merge mit erhaltener Historie; lokaler main mit GitHub synchron. Keine persönlichen Daten, Caches oder Laufzeiten eingecheckt. Git-Ergebnisse im Journal dokumentiert; menschliche Skin-Abnahme bleibt separat offen.
- **Nachweis:** Commit c56e652 mit 21 geprüften Projektdateien erstellt und nach origin/feature/themed-snake-skins gepusht. Pull Request #5 konfliktfrei mit Merge-Commit b5d1237 in main übernommen; lokaler main per Fast-Forward synchronisiert. Merge-Dateibaum identisch zum Feature-Commit, Arbeitsbaum danach sauber. Persönliche Daten, Caches und Laufzeiten ausgeschlossen. Abschlussnachtrag in JOURNAL.md; SKIN-04 bleibt offen.
- **GitHub Issue:** Keiner verknüpft.

### SKIN-01 – Sechs modulare Schlangendesigns und gemeinsamer Kontrast

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Cyber, Dschungel, Galaxie, Retro Pixel, Lava und Korallen nach Nutzerreferenz als rein kosmetische Skins mit eigenen Paletten, Köpfen, Mustern und Schwanzdetails ergänzen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Sechs neue eindeutige IDs und vollständige Metadaten; alle fünf vorhandenen Skins/Farben bleiben verwendbar. Gemeinsame Kontrastkante auch ohne optionale Effekte, kontinuierliche Kurven und vorhandene Animationen. Regeln, Queue, Abmessungen und Highscores unverändert.
- **Nachweis:** Sechs eigene Paletten, Motivgeometrien, Köpfe und Schwänze im gemeinsamen Renderer; alte fünf Muster erhalten. Permanente Doppelkontur ohne Effektpflicht. Neue Skin-Suite 21/0, bestehende Darstellung 29/0; alle 36 Paare mit unveränderten Regeln und Animationen geprüft. Native Bilder durch KI betrachtet, keine blockierenden Darstellungsfehler. Details und Erweiterungsanleitung in godot/SKINS.md.
- **GitHub Issue:** Keiner verknüpft.

### SKIN-02 – Skin-Auswahl, Vorschauen und gespeicherte Effekte

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Alle elf Skins mit Namen, Vorschau auf aktuellem Hintergrund, Auswahlmarkierung und Maus-/Tastaturbedienung anbieten; optionale Skin-Effekte unabhängig schalten und speichern.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Sofortige Vorschau, persistierte Auswahl/Effekte, alte ConfigFiles lesbar; Wunschfarbe bei Themenskins erhalten. Fehlerbehandlung und nativer Farbwähler bleiben sicher. Auswahl auch im kleinsten unterstützten Fenster bedienbar.
- **Nachweis:** Elf Karten, Galerie und zwei unabhängige Effektschalter integriert. Native UI-Prüfung 903 Kontrollen bei drei Grössen erfolgreich; Vorschauüberlauf durch geclippte Kind-Zeichenfläche behoben und erneut geprüft. 43 App- und 27 bestehende Preferences-Fälle sowie neue Skin-Persistenzfälle erfolgreich. Separater zweiter Prozess lädt Korallen/Unterwasser, Wunschfarbe und beide Schalter Aus; isolierter Highscore erhalten. Eigene Nutzerdaten nicht verwendet.
- **GitHub Issue:** Keiner verknüpft.

### SKIN-03 – Regression, 36 Kombinationen und Dokumentation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Neue Designs mit bestehenden Regeln, Animationen, Menü/Persistenz und allen sechs Welten prüfen; visuelle Übersicht und begrenzte Leistungsmessung erstellen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Geeignete automatisierte Tests, native Prüfung aller 36 neuen Kombinationen, Animationen und Effekte-Aus; tatsächliche Performance-Methode/Grenzen dokumentiert. TODO/JOURNAL/README/ROADMAP und Testnachweis aktuell. Keine persönlichen Daten geändert; kein Commit/Push/Merge.
- **Nachweis:** Abschliessende Gesamtsuite 209/0 und separater Quit-Test erfolgreich. Native Hauptszene: 224 Kontrollen, alle 36 Paare mit Skin-Effekten Ein/Aus, 69 Aufnahmen; KI-Bildprüfung und native Übersicht docs/skins/overview.png erstellt. 32 Renderprofile gemessen, Methoden/Grenzen in godot/TESTING.md; keine 60-FPS-Zusage für 480 Segmente. Dokumentation/Journal aktualisiert. Schutzabgleich und Links/Status/Whitespace geprüft; manueller Editorimport bei geschlossenen anderen Godot-Instanzen und SKIN-04 offen. Kein Commit/Push/Merge.
- **GitHub Issue:** Keiner verknüpft.

### SKIN-04 – Neue Skins im echten Spiel beurteilen

- [ ] **Status:** Bereit
- **Beschreibung:** Sichtbarkeit, Spielgefühl und zeitliche Animationen der neuen Themenskins auf eigenen Geräten beurteilen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Alle sechs neuen Skins mit Themenwechseln, Effekte Ein/Aus, Kurven, Wachstum/Fressen, Tod/Neustart und längeren Runden geprüft. Verwendete Fenster-/DPI-/Monitor-Einstellungen sowie tatsächliche Person, Datum und Ergebnisse dokumentiert.
- **Nachweis / nächster Schritt:** Menschliche Durchführung noch nicht gemeldet; technische Prüfung SKIN-03 wird separat dokumentiert.
- **GitHub Issue:** Keiner verknüpft.

## Historische Aufträge: Migration und Darstellung

### GIT-01 – Hintergrund- und Rasteränderungen veröffentlichen und mergen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Auf ausdrücklichen Nutzerauftrag die geprüften ENV-/GRID-Änderungen committen, nach GitHub pushen und migration/godot in main mergen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Git-Ausführung durch KI (Codex).
- **Abschlusskriterien:** Aussagekräftiger Commit, erfolgreicher Push und Merge mit erhaltener Historie; lokaler Hauptbranch mit origin/main synchron. Keine persönlichen Daten, Caches oder lokalen Laufzeiten eingecheckt. Git-Ergebnisse nachvollziehbar dokumentiert; offene menschliche Grafikprüfung bleibt separat offen.
- **Nachweis:** Commit 064211d mit 54 Projektdateien erstellt und nach origin/migration/godot gepusht. Pull Request #4 konfliktfrei mit Merge-Commit 1233cb5 nach main übernommen; lokaler Hauptbranch per Fast-Forward aktualisiert. Dateibaum des Merge identisch mit dem geprüften Feature-Commit. Persönliche Daten, Caches und Laufzeiten ausgeschlossen; offene menschliche Prüfung GRID-04/ENV-05 unverändert. Abschlussnachtrag in JOURNAL.md.
- **GitHub Issue:** Keiner verknüpft.

### GRID-01 – Gleichmässiges physisches Raster wiederherstellen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Ursache der sichtbaren Rasterfehler nativ untersuchen und Raster, Schlange, Nahrung sowie UI gemeinsam und gleichmässig skalieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Gemeinsame Zell-/Ursprungsberechnung; unveränderte 24 × 20 logische Zellen. Jede angezeigte Zelle quadratisch mit ganzzahliger Bildpixelgrösse, vollständige gleichmässige Rasterlinien in verschiedenen Fenstergrössen. Zentrierte Spielobjekte und native Maus-/Tastaturbedienung erhalten.
- **Nachweis:** Ursache nativ reproduziert: Bruchpixelabstände und teilweise verschwundene dünne Linien. BoardLayout teilt Zellzentren und Raster, eine uniforme Transformation passt Welt/Spiel/UI an. In fünf nativen Grössen alle 23 senkrechten/19 waagrechten Linien vollständig, genau ein Bildpixel breit und mit konstantem quadratischem Zellabstand gemessen; Zentren und Maus-/Tastaturbedienung erhalten. Acht Layouttests und 488 integrierte native Kontrollen erfolgreich. Einzelheiten in godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### GRID-02 – Themenboden unter dem echten Raster integrieren

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Alle sechs vorhandenen Themen mit ruhigem passendem Boden innerhalb des Spielfelds fortsetzen und harte Paneltrennung abschwächen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Sechs lokale Bodenassets ohne eigenes Raster/Gameplay-Punkte, erkennbare Themen und ausreichender Kontrast. Echter Rasterlayer darüber, unveränderte Skins/Kollisionen; dezente Umrandung. Boden und äussere Umgebung blenden gemeinsam, bestehende Animationen und Schalter bleiben erhalten.
- **Nachweis:** Sechs neue lokale PNG-Böden ohne Raster/Gameplay-Objekte unter dem echten Raster integriert; Prompts/Herkunft in godot/assets/backgrounds/floors/README.md. Dezente einzelne Umrandung und gemeinsame Fade-Gewichte. 29 Hintergrundtests und native Prüfung aller 30 Skin-/Themenpaare erfolgreich. 24 Stil-/Menübilder in Kontaktbögen sowie sieben Grössen-/Pickerbilder einzeln durch KI betrachtet; keine blockierenden Darstellungsfehler erkannt. Menschliche Beurteilung GRID-04 offen.
- **GitHub Issue:** Keiner verknüpft.

### GRID-03 – Regression und Dokumentation der Korrektur

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Geometrie, tatsächliche Bildpixel und bestehende Funktionen prüfen; Rasterursache, Umsetzung und Grenzen dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Geeignete automatisierte Tests und native Aufnahmen erfolgreich; gleiche Rasterpositionen auf allen Themen, keine Doppelraster, Eingaben/Queue/Kollisionen/Highscores erhalten. TODO/JOURNAL/ROADMAP und Bedien-/Testnachweise aktuell. Bestehende uncommittete Arbeit erhalten; kein Commit/Push/Merge.
- **Nachweis:** Gesamtsuite 183 bestanden/0 fehlgeschlagen; Editorimport und separater Quit-Test erfolgreich. Native integrierte Prüfung 488 und Stilprüfung 66 Kontrollen erfolgreich, beide ohne stderr-Diagnosen. Dokumentation mit Ursache, Methodik, Zwischenfehlern und Grenzen aktualisiert. 36 geschützte Dateien per SHA-256 unverändert, Skins identisch, bisheriger Journaltext erhalten; elf Dokumente/58 lokale Links/49 eindeutige TODO-IDs und git diff --check erfolgreich geprüft. Keine neuen Pygame-/Leistungsbenchmarks; manuelle Prüfung GRID-04 offen. Kein Commit/Push/Merge.
- **GitHub Issue:** Keiner verknüpft.

### GRID-04 – Raster und Themen im echten Spiel beurteilen

- [ ] **Status:** Bereit
- **Beschreibung:** Aktuelle Korrektur mit echten Spielrunden, Fensteränderungen und eigenen Anzeigeeinstellungen beurteilen; ergänzt die offene Prüfung ENV-05.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; keine neue menschliche Prüfung gemeldet.
- **Abschlusskriterien:** Alle Themen/Skins, eigene dunkle Farbe, Animationen Ein/Aus, Pause und längere Runden beurteilt. Fenster ziehen/maximieren und verwendete DPI-/Monitorkonfiguration prüfen; Raster bleibt quadratisch, Nahrung/Schlange sichtbar und Bedienung korrekt. Person, Datum, Gerät und Ergebnisse dokumentiert.
- **Nachweis / nächster Schritt:** Automatische und native synthetische Prüfungen erfolgreich; tatsächliche menschliche Bedienung, andere Monitore/DPI und zeitliche Wahrnehmung noch offen. Brettgrösse wechselt beim Resize absichtlich in Zellpixel-Stufen. Frühere menschliche Erfolgsmeldung gilt für den älteren Stand 5a7adcb.
- **GitHub Issue:** Keiner verknüpft.

### ENV-01 – Spielfeld und Themenumgebung trennen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Gemeinsame neutrale Spielfläche mit unverändertem Raster von einer ausschliesslich dekorativen Aussenumgebung trennen; kontrollierte Skalierung ergänzen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** 24 × 20 Zellen, 28-Pixel-Raster und lokale Brettkoordinaten unverändert. Dekoration/Texturen/Effekte auch bei Übergängen vollständig ausserhalb der Gameplay-Zone. Fensteränderungen erhalten Proportionen und Eingabekoordinaten. Mechanik, Skins und Highscore-Adapter bleiben erhalten.
- **Nachweis:** Lokales Brett unverändert, separate WorldEnvironment-Ebene und gemeinsame dunkle Fläche integriert. Native Pixelprüfung über 30 Skin-/Themenpaare sowie Animationen/Übergänge: Gameplay-Pixel identisch. Fenstertransformation bei vier Grössen geprüft; persönliche Daten, Kernregeln und Schlangenrenderer unverändert. Menschliche Beurteilung ENV-05 offen.
- **GitHub Issue:** Keiner verknüpft.

### ENV-02 – Sechs lokale Themenwelten und begrenzte Animationen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Cyber Neon, Dschungel, Weltraum, Retro Pixel, Vulkan und Unterwasser nach Bildreferenzen als lokale Umgebungsgrafiken mit dezenten Ausseneffekten umsetzen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Wiedererkennbare Themen, lokale Assets mit Herkunft/Prompts; keine dekorativen Gameplay-Punkte oder fremden Raster. Texturen gecacht, Effekte begrenzt, unsichtbare Animationen inaktiv. Weiche 0,3–0,6-Sekunden-Wechsel auch bei schneller Auswahl korrekt.
- **Nachweis:** Sechs lokale PNGs mit vollständigen Prompts/Herkunft erstellt und geprüft; 22 Hintergrundtests plus fünf native Umgebungsfälle erfolgreich. Bilder, Ausseneffekte, Cache, 0,45-Sekunden-Tween und schnelle Wechsel geprüft. Seltener degenerierter Randclip behoben; breite Probe danach 235.514 gültige Polygone, null ungültige. Details in godot/TESTING.md.
- **GitHub Issue:** Keiner verknüpft.

### ENV-03 – Auswahl und gespeicherter Animationsschalter

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Sechs aussagekräftige Vorschauen und Hintergrundanimationen Ein/Aus in den Einstellungen anbieten und dauerhaft speichern.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Maus/Tastatur, Auswahlmarkierung und sofortige Vorschau; alte Hintergrund-IDs bleiben lesbar. Auswahl und Animationsschalter nach erneutem Öffnen erhalten. Aus beendet dekorative Bewegung/Partikel, statische Umgebung bleibt sichtbar; Fehlerbehandlung und eigene Farben bleiben funktionsfähig.
- **Nachweis:** 27 Preferences- und 36 App-Fälle erfolgreich; nativer Menü-Smoke mit 22 Aktionen/23 Fokusfeldern. Animationsschalter, Legacy-Dateien, Fehler/Retry und Erhalt bei Farbwechsel geprüft. Separater Godot-Prozess lädt Vulkan, Botanik, eigene Farbe und Aus korrekt. Vorschau/Warnung/Farbwähler nativ betrachtet; persönliche Einstellungsdatei unverändert.
- **GitHub Issue:** Keiner verknüpft.

### ENV-04 – Integration, Bilder, Performance und Dokumentation prüfen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Hintergrundsystem samt Skins, Auflösungen, Steuerung und bestehender Regression prüfen und Ergebnisse dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Automatisierte Prüfungen und native Bilder aller Themen/Skins erfolgreich; Skalierung, Übergänge, Animationen-Aus und tatsächliche Daten unverändert geprüft; Performance gemessen mit benannten Grenzen. TODO/JOURNAL/README/ROADMAP aktuell, offene manuelle Prüfung klar benannt. Kein Commit, Push oder Merge.
- **Nachweis:** Gesamtsuite 166/0, Editorimport/Quit und separater Einstellungs-Neustart erfolgreich. Native 59 Kontrollen und 23 Bilder, vier Fenstergrössen; 25 Renderprofile gemessen. Kurze Schlange etwa 16,5–16,9 ms Mittel; synthetischer Maximalfall mit Animationen 40,5–51,8 ms, keine konstanten 60 FPS nachgewiesen. Keine Renderdiagnosen nach Korrektur. Dokumentation/Journal aktualisiert; detaillierte Methoden/Grenzen in godot/TESTING.md. Kein Commit/Push/Merge.
- **GitHub Issue:** Keiner verknüpft.

### ENV-05 – Themenwelten im echten Spiel beurteilen

- [ ] **Status:** Bereit
- **Beschreibung:** Neue Umgebung, Animationen und Fensteranpassung mit echten Spielrunden und Geräten beurteilen; vorheriger erfolgreicher Nutzerbericht betrifft den Stand vor diesem Hintergrundsystem.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche Themen-/Skinwechsel, Ein/Aus, Pause, schnelle Eingaben, Wachstum/Kollisionen, Highscore und vollständiger Neustart; Fenster/DPI und längere Runden beurteilt. Datum, Person, Gerät und Ergebnisse dokumentiert, allfällige Fehler erfasst.
- **Nachweis / nächster Schritt:** Automatisierte/nativ gerenderte Nachweise in godot/TESTING.md; menschliche Durchführung für diesen Stand noch nicht gemeldet. Besonders lange Schlangen und eigene dunkle Farben auf Lesbarkeit/Performance prüfen.
- **GitHub Issue:** Keiner verknüpft.

### ART-01 – Runde Schlange und verbesserte Fressreaktion

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Schlangenleuchten und eckige Stempel ersetzen; durchgehenden runden Körper, verjüngten Schwanz und klarere Essensanimation umsetzen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Keine Schlangenhalos, runde zusammenhängende Kurven, sichtbar verjüngtes Schwanzende; Einfarbig ohne Muster/Verlauf, weitere unterscheidbare Muster einschliesslich Botanik nach Bildreferenz. Essensanimation rein visuell, pausierbar und begrenzt. Spiellogik/Highscores unverändert; Funktion und Darstellung geprüft.
- **Nachweis:** 29 Darstellungsfälle erfolgreich, darunter Ribbon/Kreisbögen, Schwanzprofil, gleichmässige Farbe, Muster, Effektgrenzen/Pause und Mesh-Lebenszyklus. Native Bilder zeigen runden Körper, spitzen Schwanz, Fressreaktion und keine Schlangenhalos. Regeln und Daten unverändert; menschliche Beurteilung bleibt VIS-05.
- **GitHub Issue:** Keiner verknüpft.

### ART-02 – Einstellbare Schlangenfarbe

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Freie RGB-Farbe und Farbvorgaben mit Live-Vorschau im Menü anbieten und speichern.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Maus/Tastatur, native Farbauswahl und Vorschau ohne Popup-Abbruch; Farbe bleibt nach Wiederöffnen erhalten. Alte Einstellungsdateien bleiben lesbar, ungültige Farben/Dateifehler werden behandelt; Highscore-Daten nicht verändert.
- **Nachweis:** 20 Preferences- und 33 App-Fälle erfolgreich; 30 Designkombinationen, freie Farbe/Vorgaben, Altdateien, ungültige Farben und Fehlerbehandlung. Nativer Picker mehrfach live geändert, geschlossen und in neuer Szene mit gespeicherter Farbe wiederhergestellt. Popup-Absturz durch verzögerte Menüaktualisierung behoben; tatsächliche persönliche Einstellungsdatei unverändert.
- **GitHub Issue:** Keiner verknüpft.

### ART-03 – Sichtbar unterschiedliche Hintergründe

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Sechs ruhige Motive mit deutlicher Form-/Stilvariation und passenden Vorschauen bereitstellen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Raster, Sternennacht, Abendrot, Garten, Papier und Lagune sind unterscheidbar; Lesbarkeit und abgerundete Spielfeldgrenzen bleiben erhalten; Hintergrund statisch/gecached, Vorschau entspricht dem Spiel.
- **Nachweis:** 12 Hintergrundfälle erfolgreich, sechs Motive und Vorschauen nativ betrachtet; Geometrie, Raster, Cache und abgerundete Grenzen geprüft. Weiss/Papier und Schwarz/Klassisch bleiben durch feine Kontur sichtbar. Gestalterische menschliche Abnahme bleibt VIS-05.
- **GitHub Issue:** Keiner verknüpft.

### ART-04 – Integration, Performance und Dokumentation prüfen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Bestehende Regression fortführen, Farben/Muster/Hintergründe und lange Schlangen prüfen; Dokumentation aktualisieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Passende Regel-, Highscore-, Einstellungs-, App- und Darstellungstests erfolgreich; native Bilder und Performance geprüft; Daten erhalten; TODO/JOURNAL/README/ROADMAP aktuell; keine Git-Veröffentlichung.
- **Nachweis:** 141 Godot-Fälle erfolgreich (28 Regeln, 19 SQLite, 20 Preferences, 12 Hintergründe, 33 App, 29 Darstellung). Editorimport, Hauptstart, Quit und nativer Farbwähler-Roundtrip erfolgreich; 83 Pygame-Fälle erfolgreich. 21 native Bilder geprüft, 480-Zellen-/80-Partikel-Messung über zehn Kombinationen dokumentiert. README, ROADMAP, FEATURES, TESTING und JOURNAL aktualisiert; manuelle Prüfung VIS-05 offen. Keine Git-Veröffentlichung.
- **GitHub Issue:** Keiner verknüpft.

### VIS-01 – Eingaben mit drei vorgemerkten Richtungswechseln

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Beauftragte FIFO-Queue im Godot-Regelmodell ergänzen; bestehende Kollisions-, Futter- und Punkteregeln erhalten.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Höchstens drei gültige Turns; Prüfung gegen zuletzt akzeptierte Richtung; ein Turn je Schritt; Duplikate/Umkehr ablehnen; bei Pause, Neustart und Spielende leeren. Geeignete Regeltests bestehen.
- **Nachweis:** 28 Regeltests erfolgreich, darunter zehn zusätzliche Queue-Fälle. Integration wird separat mit VIS-04 geprüft.
- **GitHub Issue:** Keiner verknüpft.

### VIS-02 – Bewegung sowie Fress-, Wachstums- und Todesanimationen

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Darstellung kontinuierlich interpolieren, Kurven verbinden und native begrenzte Tweens für Fressen/Wachsen/Sterben verwenden.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Rasterlogik bleibt unabhängig, keine Körperlücken; Kopf/Futter/Punkte reagieren auf Fressen; neues Segment erscheint weich. Pause friert Bewegung/Effekte ein; etwa einsekündige Todesanimation sperrt Eingaben und öffnet erst danach Game Over; Neustart räumt Effekte auf. Automatisiert und grafisch geprüft.
- **Nachweis:** 24 Darstellungsfälle und 29 Integrationsfälle erfolgreich; Kurvenpositionen, Fressen und Sterben nativ als Bilder geprüft. Performance bei 480 Segmenten/80 Partikeln nach MultiMesh-Optimierung in neun Designkombinationen gemessen. Siehe godot/TESTING.md; menschliche Prüfung bleibt VIS-05.
- **GitHub Issue:** Keiner verknüpft.

### VIS-03 – Skins, Hintergründe und gespeicherte Auswahl

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Je drei rein kosmetische Designs, Vorschau und Auswahl im bestehenden Einstellungsmenü ergänzen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; Umsetzung durch KI (Codex).
- **Abschlusskriterien:** Eindeutige IDs, gemeinsame modulare Kataloge, Maus/Tastatur und sichtbare Vorschau; Auswahl über neue Instanzen erhalten; ungültige IDs und Dateifehler sinnvoll behandelt. Bestehende Highscores und Regeln unverändert.
- **Nachweis:** Je drei Designs mit IDs, Vorschau und nativer Maus-/Tastaturnavigation integriert. 15 Preferences-Tests erfolgreich, einschliesslich neuer Instanz, geschützter alter Datei bei Fehler und Retry; ergänzende App-Integration und native Bildprüfung erfolgreich. Keine Änderungen am Highscore-Adapter.
- **GitHub Issue:** Keiner verknüpft.

### VIS-04 – Integration, Grafikprüfung und Dokumentation

- [x] **Status:** Abgeschlossen
- **Beschreibung:** Vorhandene Tests fortführen, neue Abläufe prüfen, lange Schlangen messen und Architektur/Bedienung dokumentieren.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet; technische Prüfung durch KI (Codex).
- **Abschlusskriterien:** Regel-, SQLite-, App-, Design- und Darstellungsprüfungen erfolgreich; native Bilder und synthetische Performance dokumentiert; ursprüngliche Daten erhalten; README/ROADMAP/TODO/JOURNAL aktualisiert; keine Git-Veröffentlichung.
- **Nachweis:** Isolierte unveränderte Referenz 57 Tests; neue Gesamtsuite 115/0 (28 Regeln, 19 SQLite, 15 Preferences, 29 App, 24 Darstellung). Editorimport, Hauptstart und Quit erfolgreich; 83 Pygame-Tests erfolgreich. Native Bild-/Performanceprüfung und offene manuelle Aufgaben in godot/TESTING.md dokumentiert; Architektur in godot/FEATURES.md. Kein Commit, Push oder Merge.
- **GitHub Issue:** Keiner verknüpft.

### VIS-05 – Neue Darstellung und Eingaben menschlich prüfen

- [ ] **Status:** Bereit
- **Beschreibung:** Neue Animationen, Queue und gespeicherte Designauswahl im echten Spiel prüfen, einschliesslich runder Schlange ohne Leuchten, fünf Mustern, freier Farbe und sechs Hintergründen aus ART-01 bis ART-04. Silvans bisherige fehlerfreie Prüfung gilt für den Stand vor diesen Erweiterungen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet.
- **Abschlusskriterien:** Tatsächliche Spielrunden mit schnellen Tastensequenzen, Pause/Fressen/Verdauungswelle, Tod/Neustart, Kurven/Schwanz und Designwechsel samt nativer Farbeingabe und vollständigem Neustart mit Datum, Person und Ergebnis dokumentiert; Fehler gegebenenfalls erfasst.
- **Nachweis / nächster Schritt:** Nutzer meldet am 23.10.2026: „ich habs getestet, ist alles gut.“ Erfolgreicher menschlicher Spieltest damit berichtet; Name, Gerät und einzelne Methoden nicht gesondert genannt. Detaillierte Checklistenpunkte nicht pauschal als durchgeführt markieren. Commit und Push der geprüften Version ausdrücklich beauftragt; kein Merge. Status Bereit betrifft nur den noch fehlenden detaillierten Nachweis der obigen Einzelkriterien.
- **GitHub Issue:** Keiner verknüpft.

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

- [ ] **Status:** In Bearbeitung
- **Beschreibung:** Menschliche Bedienung und sichtbares Spielgefühl anhand godot/TESTING.md prüfen; Ablösung der Referenz ausdrücklich entscheiden.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Robin und Silvan gemeinsam (bestehende Vereinbarung zur menschlichen Spielprüfung).
- **Abschlusskriterien:** Godot-Import/F5, echte Tastatur/Maus, Pause/Fokuswechsel, Spielrunden, Schwierigkeit, Speichern über vollständigen Prozessneustart und Darstellung/Performance auf Teamgeräten mit tatsächlichen Ergebnissen dokumentiert; Freigabe oder konkrete Fehler festgehalten.
- **Nachweis / nächster Schritt:** Laut Nutzermitteilungen vom 23.10.2026 hat **Silvan alle Funktionen und Menüs des Spiels geprüft und keine Fehler festgestellt**. Der menschliche Funktionstest ist damit als durchgeführt und ohne festgestellte Fehler dokumentiert. Ein Beitrag von Robin wird nicht behauptet. Prüfgerät, tatsächliches Testdatum und einzelne Methoden (etwa Editor-F5, andere Skalierungen oder Prozessneustart) sind nicht gesondert angegeben. Historischer Teilstand: Die Mitteilung vom23.10. allein enthielt keine Ablöse-/Gitfreigabe. Neuer ausdrücklicher Auftrag vom30.10. erlaubt das Entfernen des nachweislich abgelösten Prototyps samt Commit/Push/Merge (CLEAN-01/CLEAN-02/GIT-12). Nicht genannte gemeinsame Geräte-/Einzelmethoden bleiben ohne Nachweis; der offene Detailprüfumfang dieser Aufgabe wird dadurch nicht erfunden.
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
- **Nachweis / Teilstand / Hindernis:** Godot4/GDScript und SQLite festgelegt; alter Python-Prototyp am30.10.2026 nach nachgewiesener Ablösung zur Entfernung freigegeben (CLEAN-01). Historischer Migrationsauftrag vom23.10. blieb damals mit Referenzerhalt. Externe Komponenten in THIRD_PARTY.md und godot/DEPENDENCIES.md dokumentiert. Weiterhin blockiert durch ausstehende Lizenzentscheidung für eigenen Code.
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **GitHub Issue:** Keiner verknüpft.

### V-04 – Vorbereitung: Umgebung und GitHub einrichten

- [ ] **Status:** Geplant
- **Beschreibung:** Die lokale Einrichtung und den vorgeschlagenen GitHub-Ablauf auf den Teamgeräten nachvollziehen.
- **Priorität:** Nicht festgelegt.
- **Zuständige Person:** Nicht zugeordnet
- **Abschlusskriterien:** Installation und Start auf zweitem Teamgerät nachvollzogen; GitHub-Ablauf vereinbart und Issues angelegt.
- **Nachweis / Teilstand / Hindernis:** Teilweise erledigt: lokale portable Godotlaufzeit vorhanden; die ausschliessliche alte Python-VSCode-Startkonfiguration wird mit CLEAN-01 entfernt. Echte F5-/Zweitgeräteprüfung und Teamvereinbarung zum GitHub-Ablauf nicht belegt. Die Issue-Suche am 23.10.2026 lieferte keine Treffer; es wurde kein Issue angelegt.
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

- **Heutige Einordnung:** Historische allgemeine Planung bleibt zurückgestellt; der spätere ausdrückliche Roguelike-Auftrag ist separat in ROUND-01 bis ROUND-04 erfasst.
- **Früherer Status:** Offen (damaliger Planungsstand).
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **Ursprüngliche Abschlusskriterien, ausschliesslich als historischer Text:** Modi und Unterschiede definiert; jeder vereinbarte Modus auswählbar und nach seinen Regeln geprüft.
- **Begründung:** Beim damaligen Planungsstand kein konkreter Teamentscheid dokumentiert. Am 26.10.2026 wurde das 20-Runden-Roguelike-Grundsystem ausdrücklich beauftragt; dies gibt keine weiteren Modi frei. Aktueller Beschluss und offene spätere Inhalte stehen in ROADMAP.md.
- **Priorität / zuständige Person:** Nicht festgelegt / Nicht zugeordnet.
- **GitHub Issue:** Keiner verknüpft.

### E-01 – Gegner: Verhalten und Umsetzung

- **Heutige Einordnung:** Historische allgemeine Planung bleibt zurückgestellt; die später konkret beauftragten fünf Gegner sind separat in ENEMY-01 bis ENEMY-04 erfasst.
- **Früherer Status:** Offen (damaliger Planungsstand).
- **Bisherige Zuordnung (historisch):** Nicht zugewiesen
- **Ursprüngliche Abschlusskriterien, ausschliesslich als historischer Text:** Arten, Bewegung, Auftreten und Kollisionen definiert; jedes Verhalten und Interaktion mit Schlange reproduzierbar geprüft.
- **Begründung:** Beim damaligen Planungsstand kein konkreter Umfang beschlossen. Der neue Auftrag vom 26.10.2026 legt genau fünf Typen für Runde 1–5 fest; weitere Gegner/Bosse bleiben offen. Aktueller Beschluss in ROADMAP.md und konkrete Arbeiten unter ENEMY-01 bis ENEMY-04.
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
- Projektlizenz ist offen. Godot4/GDScript und SQLite sind festgelegt; Python/Pygame-Spielcode ist nach ausdrücklicher Freigabe vom30.10. abgelöst, historische Nachweise und persönliche Daten bleiben erhalten.
- Echte Spielabnahme, F5, zweites Gerät, andere Skalierung/Betriebssysteme sind nicht nachgewiesen; siehe T-03 und TESTING.md.
- In den am 23.10.2026 ausgeführten 83 Tests wurden keine Fehler festgestellt; das schliesst ungetestete Probleme nicht aus.
- Roguelike, normale Gegner, Arcade-Redesign und beide Bosse einschliesslich Wurmreparatur sind technisch geprüft und allgemein vom Nutzer freigegeben (GIT-09/BOSS-04/HYDRA-04/WORM-03). Konkrete nicht genannte Langzeit-/Geräte-/Einzelmethoden bleiben ohne eigenen Nachweis. Die Shopgrundlage ist separat unter SHOP-01 bis SHOP-04 beauftragt und technisch umgesetzt. Konkrete Power-up-Definitionen und Wirkungen, zusätzliche Modi, Maps und Sound benötigen weitere Beschlüsse; dafür keine Typen, Effekte, Preise oder Regeln vorausgewählt.

## UI-INV-01 – UI-, HUD- und Grafik-Bestandsaufnahme
- **Beschreibung:** Ist-Zustand der dynamischen Menüs, des HUD, der Boarddarstellung und der Bilddateien erfassen und eine konkrete Bild-KI-Spezifikation erstellen.
- **Priorität:** Mittel
- **Zuständig:** Nicht zugeordnet
- **Codex-Ausführung:** Analyse und Dokumentation durchgeführt; keine Grafik-/Codeänderung.
- **Status:** Abgeschlossen
- **Abschlusskriterien:** `COMIC_ASSET_SPEC.md` listet vorhandene UI-/Weltgrafiken, fehlende Power-up-Icons, relevante Maße, Einbauorte, Skalierung und offene Grenzen nachvollziehbar auf.
- **Tests/Prüfungen:** Statische Prüfung der Godot-Konfiguration, Builder-/Renderer-Quellen, Ressourcen und PNG-Metadaten. Vorhandene synthetische Screenshotreferenzen dokumentiert. Kein neuer Godot-Lauf, keine neuen Screenshots.
- **Probleme/offene Punkte:** Screenshotserie deckt nicht alle dynamischen Zustände ab; reale Zielmonitor-/DPI-Darstellung nicht geprüft. Die vorherigen uncommitteten Dokuänderungen konnten nach einem Kodierungsfehler nicht wiederhergestellt werden; die Dateien wurden aus HEAD restauriert. Siehe Spezifikation/JOURNAL.
- **GitHub Issue:** Nicht bekannt

## Repository-Synchronisierung – 06.11.2026

### REPO-SYNC-01 – GitHub-Änderungen in lokale Arbeitskopie übernehmen
- **Beschreibung:** Die neuen Änderungen von `origin/main` in die lokale Arbeitskopie integrieren und vorhandene lokale Änderungen erhalten.
- **Priorität / zuständige Person:** Mittel / Nicht zugeordnet; Synchronisierung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien:** `main` ist per Fast-Forward mit `origin/main` synchronisiert; die vom Nutzer ausdrücklich freigegebene GitHub-Fassung von `godot/project.godot` ist übernommen; alle übrigen lokalen Änderungen bleiben erhalten; keine unaufgelösten Konflikte.
- **Tests / Probleme:** `git fetch origin main` und `git merge --ff-only origin/main` erfolgreich. `HEAD` und `origin/main` stimmen überein (0 Commits voraus, 0 zurück); 128 bereits vorhandene lokale Änderungen sind erhalten, `godot/project.godot` wurde nach Rückfrage durch die GitHub-Fassung ersetzt. Keine unaufgelösten Konflikte. Keine Spieltests für die reine Synchronisierung ausgeführt.
- **GitHub Issue:** Keiner verknüpft; die eingehenden Änderungen stammen aus PR #34.

## Repository-Synchronisierung – 16.11.2026

### REPO-SYNC-02 – Neue GitHub-Änderungen lokal übernehmen
- **Beschreibung:** `origin/main` abrufen und die vier fehlenden Commits in die lokale `main`-Arbeitskopie übernehmen, ohne GitHub zu verändern und ohne vorhandene lokale Dokumente zu verlieren.
- **Priorität / zuständige Person:** Mittel / Nicht zugeordnet; Synchronisierung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien:** Lokales `main` steht bei `dacc92d` und ist mit `origin/main` synchron; lokale `JOURNAL.md`-Einträge bleiben neben den Remote-Einträgen erhalten; `TODO 2.md` und `JOURNAL 2.md` bleiben erhalten; keine Änderungen nach GitHub übertragen.
- **Tests / Probleme:** `git fetch origin` und `git merge --ff-only origin/main` erfolgreich; `HEAD` und `origin/main` stimmen überein (0 voraus, 0 zurück). Beim Wiederherstellen der lokalen Dokumente wurde der Journalanhang manuell chronologisch zusammengeführt; `TODO.md` blieb auf dem Remote-Stand. Godot-Import und gezielter Boss-Art-Test: 34 bestanden, 0 fehlgeschlagen, 12 Renderframes. `git diff --check` erfolgreich. Gesamttestsuite und manuelle Sichtprüfung nicht ausgeführt.
- **GitHub Issue:** Keiner; keine GitHub-Schreiboperation ausgeführt.
### WORM-HYBRID-01 – Hybridgrafik für den Maschinenwurm

- **Beschreibung:** Neue Kopf-, Panzer-, Gelenk- und Schwanzgrafiken für alle sechs Welten in Runde 10 integrieren. Der Energiekörper folgt der interpolierten Spur.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Paketierung und Integration durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien:** Alle 24 Texturen laden, gerade und gebogene Spuren bleiben zusammenhängend, Kollisionsgeometrie bleibt unverändert und die alten Körper- und Kurvengrafiken entfallen.
- **Prüfungen:** 24 PNGs anhand der SHA-256 und Abmessungen validiert. Godot-Editorimport und fokussierter OpenGL-Lauf mit 14 bestandenen Fällen sowie Renderaufrufen für alle sechs Welten. Die manuelle Sichtprüfung während einer Spielrunde bleibt offen.
- **GitHub Issue:** Keiner bekannt.

### AUTO-ABILITIES-01 – Automatische Aktivierung der sechs Fähigkeiten

- **Beschreibung:** Roguelike und Sandbox prüfen konkrete Gefahren und verfügbare Äpfel. Die sechs Schalter unter Tastenbelegung verwenden die gespeicherten Spielerpräferenzen.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien:** Alle sechs Fähigkeiten automatisch auslösbar, individuell abschaltbar und weiterhin manuell bedienbar. Sichere Rückspulung fängt passende Kollisionen vor Schild oder Phönix ab.
- **Prüfungen:** Godot-Import und gezielter Main-Szenenlauf der Fähigkeitentests mit 39 bestandenen Fällen und 0 Fehlern. Manuelle Prüfung des Spielgefühls bleibt offen.
- **GitHub Issue:** Keiner bekannt.

### START-RECOVERY-02 – Fehlende Skriptpfade wiederherstellen

- **Beschreibung:** Lokalen Godot-Start nach erneut aufgetauchten Dateikopien reparieren.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Wiederherstellung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** Fehlende Pfade wiederhergestellt, Godot-Import und 30 Frames der Hauptszene ohne Fehler. Fünf gezielte Fähigkeitsprüfungen bestanden. Ressourcenmeldungen erschienen erst beim Beenden dieses Testlaufs.
- **GitHub Issue:** Keiner bekannt.

### AUTO-FORECAST-01 – Gefahren früher erkennen

- **Beschreibung:** Zeitlich abgestimmte Prognose für Schlange, Gegner, Projektile und Bosswarnungen. Automatische Rückspulung höchstens einmal pro Runde.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** Sieben gezielte Godot-Szenenfälle bestanden. Frühe Auslösung, Sprint, Richtungswechsel, Projektil, Bosslaser, Kontrollstatus, Rückspulgrenze und Checkpoint geprüft. Manuelle Prüfung bleibt offen.
- **GitHub Issue:** Keiner bekannt.

### PERF-LOAD-01 – CPU-Arbeit unter Gegner- und Bosslast reduzieren

- **Beschreibung:** Gegnergeometrie pro Snapshot wiederverwenden, Belegungsabfragen innerhalb eines Gegner-Ticks bündeln, Prognose-Snapshots verkürzen und unveränderte Wurmgeometrie behalten.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Prüfungen und Grenzen:** Drei native Vergleichsszenen, je 90 Frames, jeweils fünf Prüfungen bestanden. Protokollierte Zustände und Draw Calls identisch. Projektilfall 23,73 → 21,09 ms im Mittel, Spitze 30,90 → 27,96 ms. 103 fokussierte Prüfungen bestanden. Eine Hydra-Hitbox-Assertion schlägt auch mit dem Renderer aus HEAD fehl. Keine Geräte- oder 60-FPS-Garantie.
- **GitHub Issue:** Keiner bekannt.

### START-RECOVERY-03 – Godot-Dateipfade nach lokalen Konfliktkopien reparieren

- **Beschreibung und Abschluss:** Acht Originalpfade wiederhergestellt. Neue Skins-Navigation erhalten. Ältere Shop-Kopie gesichert und aktuelle Shop-Ansicht aus dem Git-Index wiederhergestellt.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Wiederherstellung durch Codex.
- **Status:** Abgeschlossen
- **Prüfungen:** Godot-Editorimport ohne Fehler und OpenGL-Hauptszenenlauf mit Skins-Auswahl, Weltwechsel und Präferenzprüfung erfolgreich.
- **GitHub Issue:** Keiner bekannt.

### START-RECOVERY-04 – Verschobenes Hauptmenü beim Start beheben

- **Beschreibung:** Fehlendes Gegneranimationsskript stellte den Controllerstart vor dem Menülayout ein. Originalpfad und fehlenden Maschinenwurm-Test aus hashgeprüften lokalen Kopien wiederhergestellt.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Wiederherstellung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** Regulärer Godot-Headless-Start über 20 Frames ohne Skriptfehler. Nativer OpenGL-Test mit 1280 × 720 und 1024 × 768: Menü mittig, Spielfeld im Hauptmenü ausgeblendet, Mausklick auf «Spielen» startet Bewegung.
- **Offen:** Die Ursache der wiederholt fehlenden Originalpfade im synchronisierten Arbeitsordner ist ungeklärt.
- **GitHub Issue:** Keiner bekannt.

### UI-SKINS-GRID – Raster in Skin- und Weltvorschauen entfernen

- **Beschreibung:** Die Vorschaukarten überdecken den gerasterten Innenbereich der Weltbilder mit vorhandenen thematischen Bodentexturen. Die Rahmen bleiben sichtbar.
- **Priorität / Zuständigkeit:** Normal / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** Skin-Vorschauen und alle sechs Weltkarten im nativen Godot-Fenster visuell ohne Raster geprüft. Der Auswahl- und Speichertest war erfolgreich.
- **GitHub Issue:** Keiner bekannt.

### UI-SHOP-FRAME – Textabstand in Angebotskarten korrigieren

- **Beschreibung:** Angebotszeile, Beschreibung, Scrollleiste und Kaufbutton mit Abstand zur gezeichneten Kartenkante platzieren. Preis und Beschreibung erhalten getrennte Bereiche.
- **Priorität / Zuständigkeit:** Normal / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** 17 Shop-UI-Tests bestanden, darunter Rahmenabstand und Scrollbarkeit. «Glück»-Karten in drei Breiten visuell in Godot geprüft.
- **GitHub Issue:** Keiner bekannt.

### RUN-STATS-01 – Roguelike-Statistiken und Achievement-Ereignisse

- **Beschreibung:** Run-Zähler, Sieg-/Niederlage-Zusammenfassung und dauerhafte SQLite-Statistiken mit eindeutiger Run-ID umgesetzt. Zentrale Ereignisse stehen für spätere Achievement-Regeln bereit.
- **Priorität / Zuständigkeit:** Normal / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** Nativer Godot-Integrationstest für Zähler, Shop-Save, Fortsetzung, älteren Save, einmalige Ablage, Phönix, Boss-Respawn, Sieg und Niederlage sowie Ausschluss von Classic und Sandbox erfolgreich. Menschliche Abnahme offen.
- **Offen:** Ein separater Headless-Kurzstart lädt das Spiel, meldet beim Prozessende jedoch verbleibende Objekte und Ressourcen. Der aufgeräumte Szenentest meldet keine Fehler.
- **GitHub Issue:** Keiner bekannt.

### RUN-ACH-01 – 41 Roguelike-Achievements implementieren

- **Beschreibung:** Alle 41 definierten Erfolge mit zentralen Ereignisregeln, SQLite-Profil, Checkpoint-Zählern, scrollbarer Übersicht und animierter Freischaltwarteschlange umgesetzt. Dauerhafte Freischaltungen melden ihre stabile ID für künftige Belohnungen.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** Nativer Achievements-Integrationstest sowie Run-Statistik-Prüfung bestanden. Start, kumulative Schwelle, Geheimhaltung, gleiche Checkpoint-Wiederholung, SQLite-Neuladen, Menü, Popup-Reihenfolge, Gegnerquellen und Sandbox-Abgrenzung geprüft. Kein vollständiger Durchlauf. Menschliche Abnahme offen.
- **GitHub Issue:** Keiner bekannt.

### RUN-CHAR-01 – 13 spielbare Roguelike-Charaktere

- **Beschreibung:** Zentrale Definitionen, Achievement-Freischaltung, Charaktermenü, dauerhafte Auswahl und charaktertreue Run-Fortsetzung umgesetzt.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** Nativer Charaktertest erfolgreich. 28 Regel- und 34 Shop-Tests bestanden. Menü und Winzling mit Unterwasser-Comic-Skin visuell geprüft. Kein vollständiger Durchlauf. Menschliche Abnahme offen.
- **GitHub Issue:** Keiner bekannt.

### RUN-PROFILE-01 – Zwei Spielprofile mit getrenntem Fortschritt

- **Beschreibung:** Bestehende Speicher dem Fortschrittsprofil zugeordnet, zweites Profil und Sandbox-Berechtigung ergänzt sowie bestätigten Reset mit Schutz vor alten Run-Dateien umgesetzt.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** Nativer Profiltest für Wechsel, Neustart, Altstand, Abbruch und Reset mit isolierten Daten erfolgreich. Sechs gezielte Sandbox-Fälle sowie Charakter-, Run-Statistik- und Achievement-Assertions bestanden. Menschliche Abnahme offen.
- **GitHub Issue:** Keiner bekannt.

### DEV-REMOVE-ROUND – Separaten Teststart entfernen

- **Beschreibung:** Hauptmenü-Schaltfläche, Dialog und Runtime-Aktion entfernt. Automatisierte Prüfungen starten ausgewählte Runden über eine Test-Fixture. Die Sandbox-Rundenauswahl bleibt verfügbar.
- **Priorität / Zuständigkeit:** Normal / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** Profiltest, Beenden per Tastatur und neun Gegnerbewegungstests bestanden. Migrierte Tests auf Ladefähigkeit geprüft.
- **GitHub Issue:** Keiner bekannt.

### RUN-POWER-08 – Acht automatische Fähigkeiten und Grafikpaket integrieren

- **Beschreibung:** Kettenblitz, Bombenschweif, Häutung, Schutzdrohne, Goldene Ernte, Rabattjäger, Apfelduplikator und Wurmloch mit je drei Stufen. Paketgrafiken im Shop, HUD und Spielfeld eingebunden.
- **Priorität / Zuständigkeit:** Hoch / Nicht zugeordnet. Umsetzung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien und Prüfungen:** Nativer Fähigkeitentest für Laden, alle Shopstufen, Effekte, Fortsetzung und Sandbox bestanden. 116 bestehende Logikprüfungen für Regeln, Preise, Shop und Sandbox bestanden. Kein vollständiger Spieldurchlauf.
- **GitHub Issue:** Keiner bekannt.

### SKIN-MOD-01 – Körperaufbau der modularen Skins

- **Beschreibung und Priorität** – Die sechs modularen Skins optisch an den Maschinenwurm angleichen. Normal.
- **Zuständigkeit** – Nicht zugeordnet. Ausführung durch Codex.
- **Status** – Abgeschlossen für die technische Umsetzung. Sichtabnahme durch das Team offen.
- **Abschlusskriterien und Prüfung** – Eng überlappende PNG-Panzerplatten mit Gelenken, gemeinsame Darstellung in Vorschau und Spiel. Gezielter nativer Test für Auswahl, Speicherung, Kurve, Sprint und Sandbox mit Exit 0. Kurvenaufnahme geprüft. Keine Gesamtsuite.
- **GitHub Issue** – Keines bekannt.

### STARTUP-RECOVERY-03 – Fehlenden Controller wiederherstellen

- **Beschreibung und Priorität** – Fehlenden Einstiegspunkt und fehlerhaftes Hauptmenü reparieren. Kritisch.
- **Zuständigkeit** – Nicht zugeordnet. Ausführung durch Codex.
- **Status** – Abgeschlossen für den lokalen Start. Ursache der wiederkehrenden nummerierten Dateikopien offen.
- **Abschlusskriterien und Prüfung** – Godot-Import sowie nativer Menütest mit Klick und laufender Schlange bei 1280 × 720 und 1024 × 768 erfolgreich. Keine Gesamtsuite.
- **GitHub Issue** – Keines bekannt.

### BUG-AUDIT-01 – Gezielter Stabilitätsaudit

- **Beschreibung und Priorität** – Reproduzierbare Spielfehler priorisieren und die Korrekturen mit vorhandenen Tests absichern. Hoch.
- **Zuständigkeit** – Nicht zugeordnet. Ausführung durch Codex.
- **Status** – Abgeschlossen für die zwei reproduzierten Spielfehler. Vollständige manuelle Abnahme offen.
- **Abschlusskriterien und Prüfung** – Selbstkollision unter der Erde bleibt mit Häutung tödlich. Fake-Äpfel laufen nach dem Besiegen des Illusionisten regulär ab. Beide Regressionen anhand roter und anschliessend grüner Fähigkeitentests geprüft. Native Start-, Todes-, Neustart- und Checkpoint-Prüfungen erfolgreich.
- **GitHub Issue** – Keines bekannt.

### SKIN-MOD-02 – Modulare Varianten als einzige Comic-Auswahl

- **Beschreibung und Priorität** – Die sechs Comic-Karten in der Galerie durch die modularen Skins ersetzen. Normal.
- **Zuständigkeit** – Nicht zugeordnet. Ausführung durch Codex.
- **Status** – Abgeschlossen. Menschliche Sichtabnahme offen.
- **Abschlusskriterien und Prüfung** – 17 auswählbare Skins, kein Vergleichsreiter, Migration der sechs alten IDs. Nativer Test erfolgreich, 29 Skin-Prüfungen bestanden.
- **GitHub Issue** – Keines bekannt.

### DIST-LINUX-01 – Teilbares Godot-Projekt für Linux

- **Beschreibung und Priorität** – Aktuellen Spielstand als importierbares ZIP für Linux x86-64 bereitstellen. Normal.
- **Zuständigkeit** – Nicht zugeordnet. Ausführung durch Codex.
- **Status** – Abgeschlossen für das Projektpaket. Lauf auf dem Linux-Rechner offen.
- **Abschlusskriterien und Tests** – ZIP mit Linux-SQLite, ohne lokale Spielstände. Entpacken, Godot-Import, Hauptmenü und Spielstart mit Bewegung unter Windows geprüft.
- **GitHub Issue** – Keines bekannt.

### VFX-POLISH-01 – Visuelles Feedback für Spiel und Menüs

- **Beschreibung und Priorität** – Häufige Interaktionen, Bossmomente und seltene Belohnungen im bestehenden Comic-Stil abstufen. Hohe Priorität.
- **Zuständigkeit** – Nicht zugeordnet. Umsetzung und technische Prüfung durch Codex.
- **Status** – In Bearbeitung. Effekte integriert und repräsentativ nativ geprüft. Gleichbleibende Frame-Zeiten unter allen Lasten sind offen.
- **Abschlusskriterien und Nachweise** – Pickups, Sprint, Gegner, Bossgrafiken, Fähigkeiten, Shop und Freischaltungen auf Darstellung und begrenzte Laufzeiten prüfen. Prüfergebnisse und Vergleichsmessungen unter VFX-POLISH-01 im Journal. Vier bereits im Vergleichsstand reproduzierte Assertions zur Bedienung und HUD-Beschriftung sind offen.
- **Offen** – Angenehme Intensität, Lesbarkeit der Warnungen und Spielfluss im persönlichen Spieltest beurteilen. Für eine belastbare Performance-Abnahme insbesondere kurze und lange Schlangen unter reproduzierbaren Hardwarebedingungen vergleichen.
- **GitHub Issue** – Keines bekannt.

### BALANCE-EXTREME-01 – Gameplay-Balancing, Apfelantrieb und Extrem

- **Beschreibung:** Verfolger, Apfelantrieb, Wurmloch, Extrem-Events, Mauszeiger, galaktische Seltenheit und Raubtier gemäss Auftrag anpassen.
- **Priorität:** Hoch
- **Zuständig:** Nicht zugeordnet. Ausführung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien:** Die neuen Werte und Regeln greifen in Spiel und Shop. Gezielte Balancing-Prüfungen bestanden unter Godot headless und mit Windows-Anzeige. Linux-Abnahme und vollständige Bosskämpfe bleiben offen.
- **GitHub Issue:** Keines bekannt.

### ABILITIES-EVENT-01 – Passive Fähigkeiten, PNGs und Ereignismagnet

- **Beschreibung:** Sieben gewöhnliche Fähigkeiten, das Apfelantrieb-Icon, Ereignismagnet und Event-Marathon integrieren.
- **Priorität:** Hoch
- **Zuständig:** Nicht zugeordnet. Ausführung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien:** Acht transparente PNGs, stufengerechte Effekte, Shop sowie Run- und Profilfortschritt mit gezieltem Godot-Test geprüft. Visuelle Abnahme im regulären Spiel und Linux-Prüfung bleiben offen.
- **GitHub Issue:** Keines bekannt.

### AUDIT-RUNTIME-01 – Ability-Timer, Audio-Beenden und Laufzeitprüfung

- Beschreibung und Abschlusskriterien umfassen die Reproduktion und Behebung des typisierten Array-Aufrufs, Audio-Diagnose beim regulären Beenden und repräsentative Tests der kritischen Spielsysteme.
- Priorität hoch. Zuständig nicht zugeordnet. Ausführung durch Codex. Status In Bearbeitung. Kein GitHub-Issue bekannt.
- Array-Regression, reguläres Beenden, alle versionierten Laufzeitskripte und Kurzsimulation der 20 Runden geprüft. Für die weitere Nachprüfung bleiben Abweichungen älterer Gegner- und Boss-Fixtures, erneut auftauchende lokale Konfliktkopien und eine manuelle Linux/UI-Abnahme. Ergebnisse im Journal.

### EVENTS-TEMPO-01 – Verkehrte Welt, Eventchance und Schlangentempo

- **Beschreibung:** Sechstes Event und Eventangebote ab Runde 2 integrieren. Extrem und Blitzschlange gezielt beschleunigen.
- **Priorität:** Hoch
- **Zuständig:** Nicht zugeordnet. Ausführung durch Codex.
- **Status:** Abgeschlossen
- **Abschlusskriterien:** Richtungs-Queue, Auswahl, Fortsetzung und Tempokombination gezielt mit Godot geprüft. Manuelle visuelle Abnahme offen.
- **GitHub Issue:** Keines bekannt.

### PERF-LASER-01 – Laserwarnungen und Framezeiten

- **Priorität:** Hoch. **Zuständig:** Nicht zugeordnet. **Umsetzung:** Codex. **GitHub Issue:** Keines bekannt.
- **Status:** In Bearbeitung. Zeichenaufwand und Framezeiten in Runde 7 messbar verbessert und Lasermechaniken gezielt geprüft. Für den Maschinenwurm und kombinierte Last fehlen stabile Verbesserungsnachweise.
- **Abschlusskriterien:** Reproduzierbare Messungen unter hoher Last und bestandene gezielte Regressionen. Shop-Übergänge bleiben separat zu prüfen. Messgrenzen stehen im Journal.

### UI-SKIN-LABEL-01 – Skin-Namen kürzen

- **Priorität:** Normal. **Zuständig:** Nicht zugeordnet. **GitHub Issue:** Keines bekannt. **Umsetzung:** Codex.
- **Status:** Abgeschlossen. **Abschlusskriterium:** Der Katalog gibt die modularen Skin-Namen ohne Zusatz aus. Headless-Kurzstart durchgeführt. Visuelle Abnahme offen.

### ROGUE-APPLE-UI-01 – Extrem-Bosse, Ereignisse und Apfelfähigkeiten

- **Priorität:** Hoch. **Zuständigkeit:** Nicht zugeordnet. **Codex-Ausführung:** Umsetzung und Tests. **GitHub Issue:** Keines bekannt.
- **Status:** In Bearbeitung. Bossbewegung, Dialoge, Eventkarten, Vulkan und Fähigkeiten implementiert und gezielt getestet.
- **Abschlusskriterien:** Sichere Bossbewegung am Rand, lesbare Dialoge und Eventkarten, korrekte Apfelboni und ladbare alte Shopstände. Manuelle Sichtprüfung in mehreren Auflösungen und längere Bossrunden offen. Testdetails im Journal.

### ROGUE-HUD-BALANCE-01 – Bombenspawn, HUD und Roguelike-Balancing

- **Priorität:** Hoch. **Zuständigkeit:** Nicht zugeordnet. **Codex-Ausführung:** Umsetzung und Tests. **GitHub Issue:** Keines bekannt.
- **Status:** In Bearbeitung. **Abschlusskriterien:** Messbarer Gewinn beim Bombenspawn, korrekte Preise und Bosswarnungen, lesbares HUD. Gezielte Funktionsprüfungen bestanden. HUD-Sichtprüfung in mehreren Fenstergrössen und vollständige Bossrunden offen.

### PERF-RUNDEN-01 – Gegner, Fähigkeiten und Framezeiten im realistischen Spielbetrieb

- **Priorität** Hoch. **Zuständig** Nicht zugeordnet. **Ausführung** Codex. **GitHub-Issue** Keines bekannt.
- **Status** Abgeschlossen. Die technische Prüfung umfasst alle 20 Runden, alle 40 registrierten Fähigkeiten und sechs Events. Für jede Runde und für späte Bossangriffe gibt es wiederholbare kurze Messfälle im vorhandenen Benchmark.
- **Abschlusskriterien und Ergebnis** Platzierungsreihenfolge, Zufallszustände, Modellverlauf, Bosskontakte, Pausieren und Aufräumen geprüft. Messwerte und Grenzen unter PERF-RUNDEN-01 im Journal. Unter kombinierter Hydra-Last liegt das 95. Perzentil weiterhin über dem 60-FPS-Budget. Menschliche Sichtprüfung und Messungen auf dem Linux-Zielgerät offen.

### ART-DIFF-01 – Gegnergrösse, Gefahrenwarnungen und Schwierigkeitskarten

- **Priorität** Hoch. **Zuständigkeit** Nicht zugeordnet. **Ausführung** Codex. **GitHub-Issue** Keines bekannt.
- **Status** Abgeschlossen. Gegnerbilder und Begleiteffekte folgen der belegten Rasterfläche. Warnzonen verwenden farbige Konturen und Gefahrensymbole. Vier Karten starten Runs mit 180, 120, 75 und 70 ms Grundschrittzeit.
- **Abschlusskriterien und Prüfungen** Alle 20 Gegnertypen auf Normal, Schwer und Extrem mit dem Modell verglichen. Zwölf Warnarten im GPU-Bild geprüft. Menü in drei Auflösungen, Auswahl, Rundengrenze und Checkpoint für alle vier Stufen geprüft. Testgrenzen und Befehle im Journal. Menschliche Spielbeurteilung und Linux-Sichtprüfung offen.

### BALANCE-EXTREM-02 – Gegner, Bossnavigation, Schlangenprämie und Eventwelten

- **Priorität** Hoch. **Zuständigkeit** Nicht zugeordnet. **Ausführung** Codex. **GitHub-Issue** Keines bekannt.
- **Status** In Bearbeitung. Spielregeln, Darstellung und Checkpoint-Migration sind implementiert und gezielt geprüft. Die Beurteilung der Spielhärte und stabiler Framezeiten auf den Zielgeräten ist offen.
- **Abschlusskriterien und Nachweis** Geschwindigkeiten, Grössen, Spawnzahlen, getrennte Angriffstakte, sichere Ganzkörper-Teleportation, Prämie und Bossbewegung gemäss Auftrag. 756 Prüfungen im gezielten Godot-Lauf. Die beiden zusätzlichen reproduzierbaren Eck-/Startfälle stehen in `godot/tests/test_worm_navigation.gd`. Messgrenzen und Ergebnisse im Journal vom 29.11.2026.

### VFX-POLISH-02 – Game Feel V2

- **Beschreibung und Priorität** – Gameplay-Animationen für Schlange, Äpfel, Gegner, Bosse und Events erweitern. Gameplay-Darstellung hat Vorrang.
- **Zuständigkeit und Status** – Nicht zugeordnet. Umsetzung durch Codex. In Bearbeitung.
- **Abschlusskriterien und Prüfungen** – Warnfelder und Spiellogik unverändert lassen. Kurze Szenenprüfungen für alle Runden und sechs Events bestanden. Leistung bei hoher Last bleibt offen. Details im Journal.
- **GitHub Issue** – Keines zugeordnet.

### REPAIR-ICLOUD-01 – Spielstart nach iCloud-Duplikaten wiederherstellen

- **Beschreibung** iCloud-Duplikate («Name 2.gd» usw.) in `godot/` überdeckten globale Skriptklassen; das Spiel startete nicht. Duplikate nach `.artifacts/icloud_duplicates_2026-11-30/` verschoben, Godot-Klassencache neu aufgebaut.
- **Priorität** Hoch. **Zuständigkeit** Nicht zugeordnet. **Ausführung** Claude Code (KI). **GitHub-Issue** Keines bekannt.
- **Status** Implementiert, aber ungetestet (menschlicher Start mit Fenster offen). Headless-Start über 300 Frames fehlerfrei.
- **Abschlusskriterien** Spiel startet ohne Skriptfehler (headless erfüllt); Start mit Fenster und kurzes Spielen durch das Team (offen).
- **Offene Teilaufgaben** Git-Referenz «main 2» → main klären (Entscheidung nötig). 41 veraltete Erwartungen in `run_controls_tests.gd` separat prüfen.

### WORM-STUCK-01 – Maschinenwurm bleibt nicht mehr stecken

- **Beschreibung** Festfahren des Bosses in Runde 10 im Bewegungs- und Zustandssystem beheben: Blockabstand zur Hülle, Angriffsfelder als Hindernis, Tiefenvergleich der ersten Züge, Kopfdreher mit Animation. Kein Teleport/Reset.
- **Priorität** Hoch. **Zuständigkeit** Nicht zugeordnet. **Ausführung** Claude Code (KI). **GitHub-Issue** Keines bekannt.
- **Status** Implementiert, aber ungetestet (menschliche Sichtprüfung offen). Automatisierte Tests siehe Journal 30.11.2026 und 02.12.2026.
- **Abschlusskriterien** `test_worm_stuck.gd` 7/0 inkl. Wand in Extrem und Randlücke in Einfach (erfüllt, 02.12.2026); keine neue Fehlerart in den Wurm-Suiten (erfüllt); Rumpfplatte zeigt exakt die Hitbox (erfüllt, Test); Sichtprüfung der Kopfdreher-Animation und der Rumpfplatte in Einfach/Normal/Extrem (offen); kurzer Spieltest Runde 10 durch das Team (offen).
- **Offene Teilaufgaben** Veraltete Suiten `test_worm_navigation.gd`/`test_machine_worm.gd` an 40×20 und 4×4 anpassen (nur nach Freigabe). Git-Index nach iCloud-Umbenennung klären (Entscheidung nötig).

### MOVE-LOCAL-01 – Projekt ausserhalb von iCloud führen

- **Beschreibung** Projekt nach `D:\Informatik Game - Robin & Silvan` kopiert, iCloud-Duplikate archiviert, Git-Referenzen und Index repariert.
- **Priorität** Hoch. **Zuständigkeit** Nicht zugeordnet. **Ausführung** Claude Code (KI). **GitHub-Issue** Keines bekannt.
- **Status** Abgeschlossen (technisch); Start mit Fenster durch das Team offen.
- **Abschlusskriterien** Git konsistent auf d6ad179 (erfüllt); Import und Headless-Start fehlerfrei (erfüllt); Team arbeitet nur noch am neuen Ort (offen).

## Balance und neue Fähigkeiten – 02.12.2026

### BAL-04 – Spinne, Extrem-Tempo, Glück, Grössengewichtung, Runde 5

- **Beschreibung** Spinne in Normal 10 % langsamer und Netzschuss 20 % langsamer; Schlange in Extrem als eigener Faktor 30 % schneller (Mindestschrittzeit 50 ms bleibt); Goldäpfel durch Glück 5/10/20 % als ganzzahlige Prozent-Tickets; Auswahlgewicht innerhalb einer Seltenheit nach Grösse (1/2/3) in der zentralen Ziehung für Shop, Reroll und Ereignisbelohnung; Apfeldieb-Runde 5 dauert 30 s.
- **Priorität** Hoch. **Zuständigkeit** Nicht zugeordnet. **Ausführung** Claude Code (KI). **GitHub-Issue** Keines bekannt.
- **Status** Implementiert, aber ungetestet (menschlicher Spieltest offen).
- **Abschlusskriterien** Gezielte Tests `test_growth_luck_magnet.gd` 13/0 und angepasste Erwartungen in `test_extreme_app.gd`, `test_luck_powerups.gd`, `test_round_manager.gd`, `test_apple_flight.gd`, `test_advanced_enemies.gd`, `test_fate_dice.gd` ohne neue Fehlschläge gegenüber HEAD (erfüllt); Spieltest Runde 5 und 9 sowie Extrem durch das Team (offen).
- **Offene Teilaufgaben / Entscheidungen** Spinne in «Einfach» ist jetzt schneller als in «Normal» (Einfach blieb laut Auftrag unverändert) – Teamentscheidung nötig. Segmentmagnet übernimmt den Reichweitenbonus des Magnet-Charakters nicht – Entscheidung offen.

### POW-NEW-01 – Wachstumsschub und Segmentmagnet

- **Beschreibung** «Wachstumsschub» (Gewöhnlich, Stufen 1–3, Preise 4/6/8, 10/20/30 % Zusatzsegment nur bei Äpfeln mit echtem Wachstum; Kompakter Körper und Apfelantrieb haben Vorrang). «Segmentmagnet» (Selten, Stufen 1–4, Preise 7/10/14/19, Reichweite 1/2/3/4 Felder um jedes Körpersegment; der Kopf bleibt Hauptsammler, nur echte Äpfel, Kollisionszellen unverändert).
- **Priorität** Mittel. **Zuständigkeit** Nicht zugeordnet. **Ausführung** Claude Code (KI). **GitHub-Issue** Keines bekannt.
- **Status** Implementiert, aber ungetestet (menschliche Sichtprüfung offen).
- **Abschlusskriterien** Stufenwerte, Vorrang, Anziehung, Ausschluss von Nicht-Äpfeln, HUD/Übersicht und Laden alter Checkpoints per Test (erfüllt); Sichtprüfung Segmentmagnet-Flug und Platzhalter-Icons im Spiel (offen).
- **Offene Teilaufgaben** Eigene Icons fehlen; Platzhalter: Kompakter Körper bzw. Apfelmagnet. Abweichung: Der Auftrag nannte für den Apfelmagnet «+2/+4/+6 %»; diese Werte gehören zu Goldsucher. Umgesetzt wurde die Apfelmagnet-Mechanik (Reichweite in Feldern), Stufe 4 = 4 Felder.
