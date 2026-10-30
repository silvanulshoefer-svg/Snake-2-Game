# Godot: Prüfungen und gemeinsame Abnahme

## Flüssige Gegnerbewegung – 30.10.2026 / MOTION-01 bis MOTION-04, GIT-10

Auftrag ausschliesslich für Präsentation: vorhandene Gegner, beide Bosse und Teilobjekte zwischen bestätigten Rasterpositionen zeichnen. Architektur und Trennung der zusätzlichen visual_*-Felder in [GRAPHICS.md](GRAPHICS.md). Ausgang968f7b3 nach abgeschlossener Bossveröffentlichung,283 Dateihashes vor Änderungen gesichert. Bestehende Spiellogik, Zeiten, Wegfindung, Designs, Schlangeninterpolation und Eingaben werden nicht geändert.

### Tatsächlich ausgeführte Prüfungen

- **Neue Fokussuite45/0,Exit0:**36 Fälle in test_enemy_motion.gd und9 Mainfälle in test_enemy_motion_app.gd. Befehl `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://.artifacts/motion_tests_focus.gd --log-file <absolut>/.artifacts/motion_focus_final.log`, mit autorisierten isolierten user://tests-Dateien. Kontinuierliche Zwischenpunkte/Endpunkte, unterschiedliche Schrittintervalle einschliesslich65ms-Rammbock, kurze Winkeldrehung,30/60/120/144 synthetische FPS, stabile unabhängige Teilspuren, keine next_cell-Vorhersage, Pause/Resume/Reset/Teleports, sieben Wurmteile und vier Hydrateile, diagonale Kugeln, neue/entfernte/umsortierte Jägerprojektile und sechs Weltformen geprüft. Main bestätigt unveränderte Actor-/Director-Snapshots und Folgeticks, originale Körperuhr trotz früherem Projektil-/Minionablauf, sofortige logische Körperkollision vor visueller Ankunft, normalen Tod/Cleanup, Rundenwechsel, F11/Resize/FIFO und bestehende klassische Snakeinterpolation.
- **Bestehende Art-/Animationsfälle45/0,Exit0:**19 normale Animation-,12 Wurm-Art- und14 Hydra-Artfälle unverändert erfolgreich, `.artifacts/enemy_motion_compile_final.log`. Keine vorhandenen Prüffiles an neue visuelle Erwartungen angepasst.
- **Native vollständige EnemyView-Probe79042/0,Exit0:** `.artifacts/enemy_motion_native.gd`, Aufruf Godotconsole `--path godot --script ../.artifacts/enemy_motion_native.gd`, verstecktes Windows-Fenster; finale stdout/stderr/exit unter `.artifacts/enemy_motion_native_final_*`. Alle18 normalen Typen und beide Bosse über sechs Welten und vier synthetische FPS-Werte; Zwischenpunkte/Endpunkte, aktuelle autoritative Rasterflächen, unabhängige Kreaturen/Projektile, Gelenke/Hälse, pixelgleiche Pause und480 Randpositionen.17760 Präsentationssamples (present/_process/geometry) mit begrenzter lokaler CPU-Messung: Mittel0,397705ms, Maximum3,466ms. Keine GPU-/Bildzeit-/FPS-Garantie daraus abgeleitet.27PNG unter `.artifacts/enemy_motion_native_final/`, alle tatsächlich vom Art-Agenten betrachtet: drei Atlanten sowie je sechs Wurm-/Hydra-/Schatten-/Jägerbilder. Keine offenen Grafikbefunde.
- **Native vollständige Main-Szene3859/0,Exit0:** `.artifacts/motion_scene_native_final.gd`, Godotconsole `--path godot --script ../.artifacts/motion_scene_native_final.gd --log-file <absolut>/.artifacts/motion_scene_native_final.log`. Separates verstecktes Fenster, echte Main-Szene in SubViewport, automatische Ticks aus, isolierte Dateien und Mock-Displaybackend. Sechs Welten×fünf Formate960×864/640×576/1280×720/1440×900/2560×1080,66PNG unter `.artifacts/motion_scene_native_final/`. Intro/Skip/volle60s, alle drei Hydra-Phasen mit ausdrücklich synthetischen Angriffszuständen, HUD/Brett-/Weltausschnitt-/Controlgrenzen, quadratische Zellen, Pause samt pixelgleicher kompletter Ansicht, finale Auflösung/Sieg/Replay geprüft. Root betrachtete Cyber-Mindestansicht und Unterwasser-Ultrawide; keine erkannten Clips. Keine neue reale OS-Vollbildprobe daraus abgeleitet.
- **Zwei zusätzliche echte Rammbock-Regressionen, Fokus47/0,Exit0:** nach unabhängigem Review echte Actor.snapshot/advance_time ohne künstliches step_seconds: letzte65ms-Chargekante trotz sofortigem Cooldown einschliesslich5ms Modellüberhang, halber/exakter Endpunkt, Drehung am gleichen Rasteranker mit3×2→2×3-Footprint, Mittelpunkt/Rect/Winkel und sofortiger neuer Rasterkollision. Archivierter Fokuslog `.artifacts/motion_focus_rammer_final.log`; tatsächlicher Aufruf der gleichen Fokussuite verwendete den historischen Lognamen motion_rammer_before_fix.log, beide Fixes waren beim Prozessstart bereits enthalten. Kein ausgeführter Vorfix-Fail→Pass-Nachweis für diese beiden Fälle behauptet.
- **Vollständige finale Regression843/0 in38Suiten,Exit0:**796 bestehende Fälle unverändert plus38Motion und9Main. Befehl `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd --log-file <absolut>/.artifacts/enemy_motion_full_suite_release.log`; isolierte Testdateien. Neue Suiten im zentralen Runner registriert, alle bisherigen Tests byteidentisch. Ein früher841/0-Lauf vor den zwei zusätzlichen Reviewfällen bleibt als enemy_motion_full_suite_pre_review.log erhalten. Keine Parser-/Skriptfehler oder fehlgeschlagene Fälle; absichtliche SQL-/ConfigFile-Fehlfixtures erzeugen bekannte Negativdiagnosen.
- **Abschluss auf SourceFreeze2:** Native EnemyView-Probe nach beiden Rammerkorrekturen unverändert79042/0,Exit0 wiederholt, `.artifacts/enemy_motion_native_release_*`.27PNG in enemy_motion_native_release sind SHA256-byteidentisch zu27 vollständig betrachteten finalen Bildern; keine neuen Bildbefunde.17760 CPU-Samples, Mittel0,433012ms/max4,296ms unter lokaler Parallelbelastung, weiterhin keine GPU-/FPS-Garantie. Native Mainprobe nach den Korrekturen ebenfalls3859/0,Exit0/66PNG erneut erfolgreich; Root betrachtete finale Mindest-/Ultrawidebilder.
- **Statischer Schutz-/Dokumentationsaudit:** `.tools/python/python.exe -B .artifacts/enemy_motion_audit.py` erfolgreich:268 geschützte Ausgangsdateien byteidentisch, darunter sämtliche Modelle/Balance/Navigation/Input/DB/Display/Spieler-Snake/Legacy/Assets und bestehende Tests.17Dokumente/142 lokale Links,103Skript-UIDs/112TODO-IDs geprüft, historischer Journalprefix erhalten. Drei neue UID-Roundtrips mit ResourceUID3/0,Exit0 (`enemy_motion_uid_check.log`). `git diff --check` sauber. Unabhängiger statischer Review nach beiden Korrekturen ohne offene Befunde; kein eigener Laufzeitnachweis des Reviewers.
- **Separates Beenden:** `--headless --path godot --script res://tests/test_quit.gd --log-file <absolut>/.artifacts/enemy_motion_quit.log`: QUIT_PASS/Exit0, synthetisches natives Shift+Tab/Enter aktiviert bestehenden Quitpfad. Keine neue manuelle Bedienung behauptet.

Native Umgebung Windows x64, Godot4.7.2/OpenGL3.3 Compatibility/NVIDIA RTX3060Laptop. Finale EnemyView-stderr enthält den bekannten eingeschränkten Zertifikatsspeicherhinweis, keine Skript-/Parser-/Triangulationsfehler; finale Main-stderr leer. Alle lokalen Bilder/Logs/Helfer bleiben ignoriert, persönliche Spielstände/Optionen und Nutzerfenster unberührt.

### Erkannte Probleme und Korrekturen

Erster Fokus32/34: vereinfachte Hydra-Projektilfixture mit duration/remaining benötigte diesen Zeit-Fallback; ergänzt, echter Actor liefert bereits move_seconds/move_left. Ein Jägerhelfer hatte anfangs keine tatsächlichen Timerwerte; Fixture korrigiert. Zusätzlicher Test für gleichzeitigen neuen Schuss/umsortierte alte Kugeln deckte eine greedy-ID-Zuordnung auf: stärkste Trajektorienmatches nun global priorisiert. Finale36 Fälle enthalten beide Randfälle. App-Erstlauf konnte eingeschränkt seine isolierte SQLite-Datei nicht öffnen; mit zulässigem Zugriff wiederholt, alle9 bestanden. Ein relativer Logpfad erzeugte anfangs einen user://-Pfadhinweis; finale Pfade absolut.

Erste native Probe77157/0 nach eigenen Assertions meldete zusätzlich23 tatsächliche Invalid-polygon/Triangulationsdiagnosen: nahezu unsichtbare verschwindende Blatt-/Flammenfunken kollabierten bei Float32-Zeichenpunkten. Bestehender Spark-Guard überspringt nun Reste bis0,01px; eigener Regressionstest und finale79042er-Probe ohne diese Diagnosen. Eigene Assertions allein wurden nicht als fehlerfreier Renderer ausgegeben. Ein zu kleiner Kreaturen-Atlasausschnitt nur im QA-Helfer korrigiert und separater Unitsatlas ergänzt.

Unabhängiger Review belegte zwei Rammergrenzen statisch: letzter Schritt setzt im Modell bereits cooldown und fiel visuell auf160ms zurück; bei reiner Footprintdrehung am gleichen Anker blieben visuelle Zielmitte/Rechteck veraltet. Ausschliesslich Präsentation korrigiert:65ms-Kante mit Cooldown-Überhang, bestätigte Poseänderungen auch bei gleicher cell. Zwei neue echte Actorregressionen und alle finalen Prüfungen bestanden. Vorfix-Lauf nicht mehr möglich, weil Korrektur parallel bereits gespeichert war; kein erfundener Fail→Pass-Test.

### Freigabe und verbleibende Grenzen

Die anschliessende Nutzernachricht «commit, push and merge» gilt gemäss AGENTS als allgemeine menschliche Prüfung/Zufriedenheit und ausdrücklicher Git-Auftrag (MOTION-04/GIT-10). Konkrete Personen, Geräte, Dauer oder Einzelmethoden wurden nicht genannt. Synthetische FPS prüfen Zeitunabhängigkeit, keine gemessene30/60/120/144Hz-Monitorausgabe. Nicht neu durchgeführt: menschliche Echtspiel-/20-Runden-/60s-Bossdurchläufe, Editor-F5, Export, andere GPUs/Monitore/DPI/Plattformen, erneute reale OS-Vollbildumschaltung oder Pygame-Tests. Bestehende Display-/Menü-/Speicher-/Regeltests bleiben Teil der Regression.

Für eine spätere konkrete Gerätebeurteilung: schnelle Kurven und Rammbock mit VSync an/aus beobachten; beide Bosse, Pause während einer Bewegung und Teleports prüfen; alle sechs Welten sowie F11/Fenstergrössen auf dem eigenen Monitor ansehen. Diese vorgeschlagenen Methoden sind durch die allgemeine Freigabe nicht einzeln nachgewiesen.

## Nutzerfreigabe und Boss-Veröffentlichung – 28.10.2026 / GIT-09

«commit push and merge» bestätigt gemäss AGENTS die allgemeine menschliche Prüfung/Zufriedenheit mit beiden Bossen und der Wurmreparatur. BOSS-04/HYDRA-04/WORM-03 sind für diese allgemeine Abnahme abgeschlossen. Konkrete Prüfpersonen, Geräte, Dauer oder Methoden wurden nicht mitgeteilt; vorgeschlagene Einzelprüfungen sind damit nicht zusätzlich nachgewiesen. Frühere offene Stände unten bleiben als Verlauf erhalten.

Für die Veröffentlichung wurden vorhandene796/0 Gesamttests,6921/0 Hydra-Art-,3859/0 Main- und6421/0 Wiederherstellungskontrollen/88 Bilder sowie QUIT_PASS geprüft. Keine unerwartete Produktänderung seit dem finalen Lauf erkannt, keine erneute Laufzeitsuite behauptet. Unabhängiger Releaseaudit ohne Befund; Schutz-/Dokumentationsaudit und konkrete Commit-/Push-/Merge-Ergebnisse stehen in TODO/JOURNAL unter GIT-09. Begrenzte frühere CPU-/Geräteprüfungen bleiben in ihren dokumentierten Grenzen.

## Chaos-Hydra und gezielte Wurmreparatur – 27.10.2026

Zwei getrennte ausdrückliche Nutzeraufträge: Hydra-Endboss in20, danach Reparatur des bestehenden Wurms in10. Aufbau/Parameter und menschliche Checklisten in [HYDRA.md](HYDRA.md) beziehungsweise [BOSS.md](BOSS.md). HYDRA-04 und WORM-03 bleiben für echte Spielbeurteilung offen. Keine Git-Veröffentlichung; der zuvor noch uncommittete Maschinenwurmstand wurde vor Beginn als264-Dateien-Baseline gesichert. Ältere Zahlen und Freigaben unten sind historische Nachweise.

### Gemeinsame Regression und Grenzen

Die vollständige Godot4.7.2-Suite bestand **796 Tests,0 Fehler,Exit0**, `.artifacts/hydra_worm_full_suite.log`:700 vorherige Fälle,33 Hydra-Actor-,24 Hydra-App-,14 Hydra-Art-,16 Wurmnavigations- und9 Wurm-Recovery-Appfälle. Befehl `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd`, mit absolutem `--log-file` und zulässigen isolierten Testdateien. Elf alte Prüffiles gezielt an Runde20/Intro/finalen Delay und BOSS_IDS angepasst; keine alten Fälle entfernt, insbesondere27 Wurm-/17 Boss-App-/12 Wurm-Artfälle weiter erfolgreich. Absichtliche SQL-/ConfigFile-Fehlfixtures erzeugen erwartete Negativdiagnosen, keine Parser-/Skriptfehler.

Nach diesem ersten796er-Lauf erhielt ausschliesslich die Präsentation einer neuen Wurm-Spawnwarnung einen kleinen Adapter: vorhandene Intro-Materialisierung statt vollfarbiger Aktivdarstellung. Actorphase, volle1,2s und Kollision bleiben unverändert. Betroffene Suiten/native Wiederherstellung und vollständige Abschlussregression wurden auf diesem finalen Adapter erneut erfolgreich geprüft; tatsächlicher Schlussnachweis im Abschlussnachtrag unten.

Nicht neu durchgeführt: menschlich gespielter60s-Kampf/kompletter20-Runden-Echtzeitlauf, lange Schlangen durch echtes Spielen, reguläres Editor-F5, Export, andere GPU/DPI/Monitore/Betriebssysteme oder Pygame-Test. Raster-/Zeitfixtures sind keine menschliche Spielabnahme. Begrenzte Suchbudgets beweisen keine Fairness bei beliebigen zukünftigen Eingaben und keine harte Framezeit. Native Umgebung Windows/OpenGL3.3/NVIDIA RTX3060Laptop, bekannter eingeschränkter Root-Zertifikatsspeicherhinweis. Persönliche Datenbanken/Anzeigeoptionen und Nutzerfenster blieben unberührt; Helfer/Logs/Bilder sind ignorierte lokale Artefakte.

### Hydra: tatsächlich ausgeführte Prüfungen

- **Fokus57/0,Exit0:**33 reine Actorfälle und24 echte Main-Appfälle, `.artifacts/hydra_tests_final.log`, Aufruf `--headless --path godot --script ../.artifacts/hydra_tests_runner.gd`; zusätzlich Actor33/0 auf letzter Suchbudgetfassung `.artifacts/hydra_logic_unit.log`. Vollständige28 Körper-/Kopfzellen, Bounds, unabhängige Kopfrollen, vollständige feste Zielbahn/Salven, Warnung/Aktivierung/TTL, Gruppenlimits1/2/3, Kreaturen/Blockfelder, lange26-Segment-Korridor-/FIFO-/Schwanz-/Wachstumsfälle geprüft. App:3-s-Intro/Skip/volle60s, Input, Pause auch mit tatsächlichen Kugel/Kreaturfixtures und während final_boss_finish, Phasen/Äpfel/Wallet/Tod/Reset, exakte Siegtexte/Stats/restart/main/no21 und Boss10/Klassisch.
- **Art14/0,Exit0**, `.artifacts/hydra_art_tests.log`, `--headless --path godot --script ../.artifacts/hydra_art_runner.gd`; vier tatsächliche Regionen, harmlose Halslücken, Raster-/Effektzellen, Kopfrotation/Phasen/Intro/Finish/Pause und Rückwechsel zu sieben Wurmteilen. Neue UIDs kanonisch geprüft.
- **Rasterprobe1019908 Kontrollen/0 Fehler,Exit0**, `.artifacts/hydra_actor_probe_final.log`:9172 partitionierte Ticks und491 reale Körper-/Kopfbewegungen über30 deklarierte Fixtures/Phasen. Natürlich beobachtet: alle drei Angriffsarten, Spitzen1/2/3 Gruppen,2 Kugeln und3 Kreaturen. `--headless --path godot --script ../.artifacts/hydra_actor_probe.gd`. Projektilkopf hält während der ganzen angekündigten Salve seine Position, vollständige Bahn bleibt fest.
- **Native Art6921/0,Exit0,33 PNG**, `.artifacts/hydra_native_stdout.log`, `stderr.log`, `exit.txt`:216 Gesamtboss-,312 isolierte Körper-/Kopf- und168 Effektalphas, sechs Welten×drei Phasen, Brettkanten/diagonale Drehung, Intro/Finish/pausiertes Pixelbild/Resume und begrenzter Lifecycle. Godot ohne `--headless`, `--path godot --script ../.artifacts/hydra_native.gd`; explizite Prozess-/Exiterfassung. Root und Artagent betrachteten finalen1200×1920-Welt-/Phasenatlas, Einzelansichten/Angriffe. Keine verbleibenden Überhänge erkannt.
- **Native Main3859/0,Exit0,66 PNG**, `.artifacts/hydra_scene_final_stdout.log`, `stderr.log`, `exit.txt`, mit `--path godot --script ../.artifacts/hydra_scene_native.gd` ohne `--headless`. Sechs Welten bei960×864/640×576/1280×720/1440×900/2560×1080, alle drei Phasen bei960 und Phase3 in allen30 Kombinationen, Intro/Skip/full60, Phasenfeedback/Überlebensanzeige, Pause und endgültiges Cleanup→Auflösung→Victory/no21/Replay geprüft. Echte isolierte Main-Szene, automatic_ticks=false, ausdrücklich gesetzte Zeit-/Angriffsfixtures statt erspielter Szenen. Controls/HUD/Bar/Brett ohne Überlappung, quadratische Zellen und passender Weltausschnitt geprüft. Root betrachtete Cyberphase3/Intro im Minimum, Weltraum-Ultrawide, finale Unterwasserauflösung und Sieg; alle sechs Motive im Atlas. Nach finaler Alpha-/Halskorrektur vollständig erneut gerendert.
- **Wurmdesign-Regressionsbeweis vor seiner Logikreparatur:** Alte native Artprobe erneut997/0,Exit0; alle31 PNG SHA256-identisch zur vorhandenen Baseline. `.artifacts/hydra_worm_regression_stdout.log` und `hydra_worm_pixel_compare.log`. Die Artdatei bleibt auch durch die spätere Reparatur unverändert; Rückzug/Spawnwarnung verwenden ihre vorhandenen Darstellungszustände.
- **Begrenzte CPU-Proben:**30 frische Hydrafixtures je3/65 Snake-Segmente und je90 koordinierte Planungen, `.artifacts/hydra_actor_cpu_final.log`. Spawn Mittel1,5554/2,5166ms, Max2,080/3,762ms; Beginn3,3452/3,6721ms, Max4,933/5,161ms; koordinierte Planung2,2886/15,2297ms, Max7,250/34,717ms. Präsentation2160/0 Kontrollen,720 Headless-Vorbereitungssamples, Mittel0,868469ms/Max2,801ms mit vier Teilen,36 Feldern, sechs Projektilen/fünf Kreaturen als bewusst überbesetzter Darstellungsfixture; `.artifacts/hydra_view_cpu.log`. Keine GPU-/Gesamtbild-/FPS-Garantie, synthetische65er-Körper haben messbare Kosten. Budget1000 pro Escapesuche/2000 pro Actoroperation, keine harte Grenze jedes gerenderten Frames.

Erste native Artprobe fand22 echte dekorative Überhänge in6921 Kontrollen, besonders Blattspitzen bei45° und kantige Minieinheiten. Gezielt verkleinert/abgerundet und vollständig erneut geprüft; anschliessend echte Actor-Kopfversätze und geschwungene Hälse in der Fixture/Art ergänzt und final wiederholt. Eine anfängliche Probe-Assertion prüfte Eindeutigkeit mitten im Zellaufbau; Helfereinrückung korrigiert. Frühe Hydra-Suche bis10000 Knoten verursachte in einer65er-Spezialfixture bis368ms; günstige Spawnfilter, tatsächliche Gefahrenhorizonte und fail-closed1000/2000-Budgets ergänzt, abschliessend wie oben gemessen. Fehlversuche bleiben in lokalen Logs, nicht als erfolgreiche Prüfungen umgedeutet.

### Wurmreparatur: Fehlernachweise und Prüfungen

- **Vorheriges Festfahren reproduziert**, `.artifacts/worm_bug_baseline.log`, Exit0 als Beobachtungsprobe, kein Reparaturerfolg: stationäre kurze Snake, Angriffsplanung unterdrückt,60s mit0,05s-Ticks. Ziele(22,2)/(2,17)/(12,2)/(22,17): letzter Schritt13,75/11,75/10,5/8s, danach46,25–52s Stillstand. Mitte(12,10) blieb beweglich. Vollständige19-Ankerpfade im Log.
- **Vorheriger Einschluss reproduziert** mit isoliert geladener Originaldatei aus Baselinezip, `.artifacts/worm_enclosure_baseline.log`: endliche alte Safety akzeptierte eine geschlossene9-Zellen-Kammer; ein zwischenzeitlich verändertes Gefahrenarrangement liess den alten Commit das letzte Tor einer6-Zellen-Randtasche schliessen. Anfangs untypisierte Leerarray-Helferübergabe korrigiert, endgültiger Beobachtungslauf Exit0.
- **Neue Navigation16/0 plus Recovery-App9/0,Exit0**, `.artifacts/worm_repair_tests_final.log`; Helfer `--headless --path godot --script ../.artifacts/worm_navigation_runner.gd`. Unabhängige feste Rand-/Ecken-/Selbstkörper-/mehrfache Richtungswechsel-/langeSnake-/Ring-/Commit-/kombinierte Laser/Feldfälle. Alle angekündigten Ankünfte/Bounds/19-Ankergeschichte, keine kleinen abgeschlossenen Kreisräume, Recovery bei blockiertem Brett, sichere volle neue Spawnwarnung, normale Queue und Sauberkeit nach Finish/Clear. Main prüft echten Controller, fortlaufende Runde/Snake, Pausieren von Rückzug/Spawnwarnung, Phasenwechsel, Tod/Deadline und Neustart. Alte27 Wurmfälle zusätzlich weiterhin erfolgreich.
- **Fünf60s-Repros nach Reparatur** `.artifacts/worm_navigation_probe.log`, Exit0: die vier Randziele227/237/204/216 Bewegungen bis59,9–60s und3/2/5/4 sichere Wiederherstellungen; Mitte260 Bewegungen, keine Wiederherstellung. Grösste Bewegungslücke2,8s einschliesslich Rückzug/Warten/kompletter Spawnwarnung statt vorheriger Dauerstillstände. Zwei weitere60s-Läufe mit3/65 Segmenten und echten Angriffen in `.artifacts/worm_navigation_perf_final.log`:260/204 Bewegungen,0/5 Recoveries,4520 Geometrie-/Fluchtraumkontrollen ohne Fehler, Laser-/Feldwarnungen und aktive Zustände beide beobachtet. Keine menschlichen Echtzeitkämpfe.
- **Native Wiederherstellung5785/0,Exit0,76 PNG**, erster Lauf `.artifacts/worm_recovery_native_stdout.log`, `stderr.log`, `exit.txt`; `--path godot --script ../.artifacts/worm_recovery_native.gd` ohne `--headless`. Sechs Welten×640×576/1280×720,720 echte Controller-Zeitscheiben,12 pixelidentische Pausebilder,0,6s Rückzug/0,5s Warten/volle1,2s Warnung, sichere Aktivierung,40s-Phasenwechsel, Rundenuhr/Snake weiter, Deadline→11/Reset→1. Deklarierte `_begin_recovery`-/39,8s-Fixture mit sicherer synthetischer Snakeführung, keine erspielte Runde. Root/Artagent betrachteten Rückzug/Warnung/Aktivierung. Dabei zu geringe visuelle Unterscheidung der Spawnwarnung erkannt; finalen Präsentationsadapter siehe Abschlussnachtrag.
- **Begrenzte Wurm-CPU-Probe**, `.artifacts/worm_navigation_perf_final.log`, Exit0: je40 kalte Neuplanungen bei3/65 Segmenten Mittel6,798/6,763ms, Max15,988/9,919ms; einschliesslich Laser-/Feldplanung9,162/9,184ms, Max18,518/13,149ms; Spawn3,222/2,188ms. Vor Optimierung volle Planung bis55,150ms; redundante Historienvalidierung und Hindernisprüfungen reduziert, Mehrheitskomponentenbeweis beschleunigt. Suchkriterien/Geometrie erhalten. Kein Gesamtbild-/GPU-/FPS-Nachweis.

Ein erster Recovery-Appfall benutzte0,6s als einzelnen Frame und erwartete zugleich volle Gegnerbewegung trotz bestehendem One-Step-Hitchcap; auf reguläre0,01s-Frames mit sicherer Rechteckroute korrigiert. Eine erste ergänzende statische Prüfung lief vor Erstellung der beiden neuen Appdateien und meldete diese erwartbar noch fehlend; nach Erstellung234 geschützte Dateien/17 Dokumente/136 lokale Links/106 TODO-IDs/99 Skripte und eindeutige UIDs/19 neue Dateien PASS. Unabhängige Code-/Schutzreviews fanden für Hydra und Wurm keine begründeten Produktfehler. Abschlusskontrollen nach Dokumentationspflege unten; eigene Fairness-/Geräteprüfung weiterhin offen.

### Abschlussnachtrag auf finalem Stand

**Finale Gesamtsuite erneut796/0,36 Suiten,Exit0**, `.artifacts/hydra_worm_full_suite_final.log`, mit demselben oben genannten Runnerbefehl und finalem Spawnwarnungsadapter. Vorher gezielte59/0 Nachkontrollen (9 Recovery-App,12 Wurm-Art,24 Hydra-App,14 Hydra-Art), `.artifacts/boss_view_final_tests.log`: Viewerphase intro mit Fortschritt0 bis knapp1, Actor bleibt während der gesamten Warnung harmlos in spawn_warning und wird erst nach1,2s aktiv. Logscan des finalen Gesamtlaufs:18 erwartete SQL-/Config-Negativdiagnosen, keine Script-/Parserfehler, FAILED-Zeilen, Warnungen, Leaks oder unerwarteten Fehler.

**Finale native Wiederherstellung6421/0,Exit0,88 PNG**, `.artifacts/worm_recovery_native_verified_stdout.log`, `stderr.log`, `exit.txt`; `--path godot --script ../.artifacts/worm_recovery_native_verified.gd` ohne `--headless`. Alle bisherigen Lifecycle-/Safety-/Phasen-/Deadline-/Resetchecks erneut bestanden, jetzt732 Controller-Zeitscheiben und zwölf zusätzliche Materialisierungsbilder nach0,5s. Exakter Aufbaufortschritt0,5/1,2 bei weiter massgeblicher Actorphase spawn_warning,12 pixelgleiche Pausen. Root betrachtete finalen Cyber-Warnaufbau bei640×576 und Dschungelaufbau bei1280×720; Aufbauringe sichtbar, keine Clips erkannt. Die Darstellung verwendet ausschliesslich vorhandene Art; Hydra-Zweig unverändert.

Separater `--headless --path godot --script res://tests/test_quit.gd` mit absolutem Log `.artifacts/hydra_worm_quit.log`: **QUIT_PASS,Exit0**. Statischer `.tools/python/python.exe -B .artifacts/hydra_worm_audit.py` PASS:234 geschützte Baseline-Dateien,17 Dokumente/138 lokale Links,106 eindeutige TODO-IDs mit Pflichtfeldern,99 Skripte/eindeutige UIDs und19 neue Dateien. Historischer Journalprefix erhalten, Index leer und HEAD unverändert; grober Geheimnismustercheck null Treffer, `git diff --check` sauber bis auf reinen CRLF-Hinweis. Nach finalem Journaleintrag nochmals statisch prüfen. Keine Boss-Commits/Pushes/Merges; menschliche Prüfgrenzen wie oben bleiben offen.

## Maschinenwurm in Runde 10 – 27.10.2026 / BOSS-01 bis BOSS-03

Umfang und manuelle Spielcheckliste: [BOSS.md](BOSS.md). Implementierung/Prüfung durch KI (Codex); **BOSS-04 bleibt offen** für menschliche Fairness-, Gestaltungs- und Gerätebeurteilung. Keine Boss-Veröffentlichung. Vorherige Freigaben und Zahlen unten bleiben historische Nachweise.

### Tatsächliche automatische und native Prüfungen

- **Gesamtsuite 700 bestanden, 0 fehlgeschlagen, Exit0:** `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd`, mit absolutem `--log-file` nach `.artifacts/boss_suite_legacy_review.log` und isolierten erlaubten Testdateien. 644 bisherige Fälle plus27 Bosslogik-,17 Boss-App- und12 Bossdarstellungsfälle. Acht alte Tests hatten Runde10 noch als leer erwartet beziehungsweise den neuen Introstart bei ihren alten Prüfzielen nicht berücksichtigt; gezielt angepasst, eigene Bossfälle beobachten das Intro ausdrücklich. Keine Parser-/Skriptfehler; erwartete SQL-/ConfigFile-Negativdiagnosen sind keine Produktfehler.
- **Fokussierte Suiten ebenfalls erfolgreich:**27/0 Actor (`res://.artifacts/boss_logic_focus.gd`),17/0 Main-App (`res://.artifacts/boss_app_focus.gd`),12/0 Darstellung (`../.artifacts/boss_art_runner.gd`), jeweils Godot4.7.2 headless/Exit0. Logs `.artifacts/boss_logic_tests.log`, `boss_app_tests_authorized_final.log`, `boss_art_tests.log`. Körperhistorie, deduplizierte vollständige3×3-Flächen, Bounds/Spawn, alle Schwierigkeiten in Phase1, Zeitphasen, konstante Laserlinien, Warnung/Aktivierung/Ablauf, langes26-Segment-Korridorbeispiel, FIFO/Schwanz/Wachstum und Revalidierung geprüft. Appfälle decken Intro/Skip/Pause, volle60s, grosse Deltas/Deadline, Äpfel/Guthaben, Tod an Kopf/Mitte/Schwanz/Laser/Feld, Reset/Klassisch und Cleanup→11 ab. Die Intro-Erweiterung bei Fokusverlust ist nur codegeprüft; allgemeine ältere Fokusfälle laufen in der Gesamtsuite mit.
- **Raster-/Zeitproben:**182813 Kontrollen/0 Fehler/Exit0 über2500 partitionierte Ticks und486 Bewegungen, alle Angriffsphasen, Bounds und Pfadfolge; `.artifacts/boss_logic_probe_final.log`, Helfer `res://.artifacts/boss_logic_probe.gd` mit `--headless --path godot --script`. Separate9 Zeitgrenzassertions PASS/Exit0, `.artifacts/boss_logic_boundaries.log`, Helfer `res://.artifacts/boss_logic_boundaries.gd`; unter anderem Phasenwechsel an exakten Grenzen und Erhaltung des Bewegungsschrittanteils.
- **Native Bossdarstellung:**997 Kontrollen/0 Fehler/Exit0,31 Bilder;216 Segmentalphas,96 Randfälle und96 Warn-/Aktivflächen, alle sechs Welten/Phasen, Kurven/Gelenke, pixelgleiche Pausebilder und geänderte Resumebilder, Intro/Abschluss/Ablauf. Aufruf Godot ohne `--headless`, `--path godot --script ../.artifacts/boss_native.gd`, absolute Logs `.artifacts/boss_native_final_*`, Bilder `.artifacts/boss_native/`. Separater Atlasrefresh19/0/Exit0 korrigiert ausschliesslich die Helfermontage;31 eindeutige Bilder insgesamt, kein zusätzlicher Produktfix. Root betrachtete den vollständigen6×3-Atlas und Cyberphase3, Darstellungsagent weitere Einzelbilder. Kein beobachteter Clip oder fehlender Teil.
- **Native vollständige Main-Szene:**3724 Kontrollen/0 Fehler/Exit0,63 Bilder, sechs Welten bei960×864,640×576,1280×720,1440×900 und2560×1080. Alle drei Phasen bei960×864 und Phase3 in allen30 Kombinationen;12 Intros,3 pixelgleiche Pause-/Resumeprüfungen,2 Deadline-/Cleanup-/Runde11-Folgen, Überlebensanzeige1→2/3→1/3→0 und Phasenfeedback. Godot ohne `--headless`, `--path godot --script ../.artifacts/boss_scene_native.gd`; native System.Diagnostics.Process-Erfassung mit explizitem Exitfile, `.artifacts/boss_scene_native_verified_*`, Bilder `.artifacts/boss_scene_native/`. Echte isolierte Hauptszene mit deklarierten synthetischen Zeit-/Angriffsfixtures und ausgeschalteten automatischen Ticks, keine erspielten Runden. Sichtbare Controls, Karten/Bar/Phasentext und Brettgrenzen ohne Überlappung geprüft. Root betrachtete Cyberintro640×576, Dschungelphase3 bei1440×900 und Weltraumphase3 bei2560×1080; Darstellungsagent zusätzlich Retro/Vulkanminimum, Pause, Abschluss und11. Keine verbleibenden Clips erkannt.
- **Begrenzte CPU-Proben, keine FPS-Garantie:** Actor mit3 und65 Snake-Segmenten, je100 volle Bewegungs-/Laser-/Feldplanungen: Mittel4,100/4,421ms, Maxima6,967/7,160ms; Spawn2,142/3,669ms, Fightstart3,455/5,611ms im finalen Lauf. Darstellung2160/0 Kontrollen/Exit0,720 Headless-Debug-Vorbereitungssamples über6 Welten×120 mit7 Bosssegmenten,24 Laserwarnfeldern und4 aktiven Blockfeldern: Mittel0,5709ms, Maximum2,328ms; sieben Bosstracks, keine63-Zell-Partikelflut. `.artifacts/boss_logic_probe_final.log` und `boss_view_cpu.log` (`--headless --path godot --script ../.artifacts/boss_view_cpu.gd`). Kein GPU-/Gesamtbild-/Exportbenchmark und kein harter Maximalzeitnachweis.
- **Separater Quit-Test:** `--headless --path godot --script res://tests/test_quit.gd --log-file <absolut>/.artifacts/boss_quit.log`: `QUIT_PASS`, Exit0; synthetische native Shift+Tab/Enter aktivieren Beenden. Normale Animationssuite separat19/0/Exit0, UIDs final mit ResourceUID-Roundtrip geprüft.

Native Umgebung: Windows, OpenGL3.3, NVIDIA RTX3060 Laptop. Bekannt eingeschränkter Zertifikatsspeicherhinweis; keine nativen Skriptfehler. Datenbanken/Design-/Anzeigeoptionen der Helfer sind isoliert; persönliche Spielstände und laufende Nutzerfenster wurden nicht verändert. Helfer, Logs und PNGs sind ignorierte lokale Prüfartefakte.

### Probleme, Korrekturen und Grenzen

Ein erster App-Fokuslauf konnte unter der eingeschränkten Umgebung seine Test-SQLite-Datei nicht schreiben; erlaubt und isoliert wiederholt. Ein App-Test wartete vor der Finishpose nicht auf zwei Präsentationsframes; Helfer korrigiert. Eine zunächst frei gewählte Test-UID war nicht kanonisch; korrigiert und Roundtrip geprüft. Erste Zusatzlogikproben enthielten ungültige untypisierte Leerarrays in Helferzuweisungen, korrigiert. Frühe unoptimierte Spawnprüfung lag bei etwa58–63ms; günstige vollständige Kandidatenfilterung vor der begrenzten Routensuche ergänzt. Ein früheres65-Segment-Sample hatte83,019ms; finale begrenzte Messung ist kein universeller Zeitnachweis.

Die erste native Artfixture nutzte eine ungültige PackedByteArray.hash-Methode; auf globale hash-Funktion korrigiert. Erste Montagen schnitten nur im Helfer den unteren Schwanz ab; Atlasgrösse korrigiert. Die erste Gesamtansichtsfixture versuchte spätere Teststarts aus playing statt main; Helfer verwendet nun den vorhandenen Hauptmenüpfad. Deren nächste Barassertion ignorierte die beabsichtigte0,0001-Quantisierung; Toleranz passend korrigiert. Alle finalen Läufe vollständig wiederholt. Kein Produktfehler aus diesen Helferfehlern abgeleitet.

Unabhängiger lesender Code-/Schutzaudit fand keine begründeten Korrektheitsfindings; keine erneute Suite durch den Reviewer. Neue Angriffe werden bei begrenztem Suchbudget ausgelassen, wenn kein Weg nachgewiesen ist. Das belegt keine Fairness bei jeder künftigen Eingabe. **Nicht neu durchgeführt:** menschlich gespielter60s-Kampf/20-Runden-Echtzeitlauf, lange Schlangen durch echtes Spielen, reguläres Editor-F5, Export, andere Geräte/GPU/DPI/Plattformen oder erneuter Pygame-Test. BOSS-04 enthält diese menschliche Beurteilung; frühere allgemeine Freigabe ARC-05 gilt dafür nicht.

## Nutzerfreigabe und Veröffentlichung – 27.10.2026 / ARC-05, GIT-08

Die anschliessende Nutzernachricht «commit, push and merge» bestätigt gemäss AGENTS die allgemeine menschliche Prüfung/Zufriedenheit mit dem aktuellen Redesign und autorisiert seine Veröffentlichung. ARC-05 ist für diese allgemeine Abnahme abgeschlossen. Konkrete Personen, Geräte, Dauer oder Einzelmethoden wurden nicht mitgeteilt; vorgeschlagene Einzelprüfungen sind dadurch nicht nachgewiesen. Die folgenden damaligen offenen Abnahmestände bleiben als Verlauf erhalten.

Für den Git-Auftrag werden vorhandene Nachweise644/0 Gesamtsuite,5730/0 native Animationskontrollen und8684/0 native Gesamtszenenkontrollen mit46 Bildern sowie Anzeige-/F11-Proben geprüft. Produktcode bleibt unverändert; keine erneute Laufzeitsuite behauptet. Abschlussaudit und tatsächliche Commit-/Push-/Merge-Ergebnisse stehen unter GIT-08 in TODO/JOURNAL.

## Arcade-Redesign und Anzeigeoptionen – 27.10.2026 / ARC-01 bis ARC-04

Umfang: gemeinsames Theme/Buttons und alle Menüs, individuelle Animationen für 18 Gegner/108 Weltformen, Grafikseite/F11/Speicherung, maximal grosses responsives 24×20-Brett und dynamische Themenränder. Architektur und manuelle Checkliste: [GRAPHICS.md](GRAPHICS.md). Menschliche Redesignbeurteilung ARC-05 offen; frühere Freigaben betreffen den vorherigen Stand.

### Tatsächliche Prüfungen

- **Gesamtsuite 644 bestanden, 0 fehlgeschlagen, Exit 0.** `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd`, mit absolutem `--log-file` nach `.artifacts/arcade_suite_verified.log` und zulässigen isolierten user://-Testdateien. 569 bisherige Fälle plus31 Display-,7 responsive Geometrie-,11 Controller-,7 UI- und19 Animationsfälle. Zwei alte feste Geometrieannahmen und die erwartete Einstellungsbuttonliste gezielt an das beauftragte Layout angepasst. Alle funktionalen Änderungen einschliesslich finaler Menüskalierung vor diesem Lauf gespeichert. Keine Skript-/Parserfehler oder fehlgeschlagenen Fälle; absichtliche SQL-/ConfigFile-Negativfixtures erzeugen bekannte Fehlerdiagnosen.
- **Fokussierte Prüfungen:** Display31/0 (`display_tests_final.log`), UI7/0 (`arcade_ui_final.log`), Animation19/0 (`arcade_enemy_tests_final.log`), Controller11/0 (`arcade_app_focus.log`), jeweils Exit0. Controllerfälle bestätigen tatsächliche Dieb-Ankunft/Fressfeedback ohne Spielergutschrift, Feedback am berührten Körpersegment bei normalem Todescleanup und angehaltenen/fortsetzbaren Weltübergang.
- **Native Anzeigeprobe17/0, Exit0:** `.artifacts/display_native_probe_final.log`, separates verstecktes Windows-Testfenster mit isolierter Datei. Reale Set/Get-Prüfung Fenster1280×720, VSync aus/an, randloses/exklusives Vollbild, Rückkehr zur exakten Fenstergrösse, ungültige Auflösung und neue Managerinstanz mit wiederhergestellten Optionen. Keine persönliche Displaydatei oder OS-Videomodusänderung.
- **Unabhängige Integration153/0, Exit0:** `.artifacts/display_integration_review_final.log`. Acht Runden1/6/9/12/16/17/18/19 erhalten durch F11 Regeln/FIFO/Schrittfortschritt/Futter/Rundensnapshot/Gegnersnapshot; stale Grafikaktionen/Pause/Fixtureguard geprüft.63 Grössen640×576 bis7680×2160 halten Brett sichtbar und Themenausschnitt deckungsgleich.
- **Fokusguard separat12/0 headless und12/0 nativ, jeweils Exit0:** `.artifacts/display_focus_review.log` und `display_focus_native_review.log`. Sofortige gewöhnliche Fokusverlustpause, Queueerhalt während F11-Guard, zweiter Wechsel verlängert Frist, genau eine ausstehende Prüfung, sicherer Screenwechsel. `has_focus()` war in beiden Fixtures true; verzögerte Pause bei dauerhaft fehlendem echten OS-Fokus ist nur codegeprüft und bleibt manuell offen.
- **Native Gegneranimationen5730 Kontrollen/0 Fehler, Exit0:** `.artifacts/arcade_enemy_native_stdout.log`, `arcade_enemy_native_stderr.log`, `arcade_enemy_native_exit.txt`.1296 Körperalphas (18×6×4 Richtungen×3 Animationszeiten),168 Effekt- und192 Kreaturenalphas. Sechs pausierte Weltbilder pixelgleich und nach Resume verändert; begrenzte Lifecycle-/Trefferereignisse und Ablauf nach Cleanup geprüft. Sechs Weltatlanten unter `.artifacts/arcade_enemy_native/`, alle vom Darstellungsagenten betrachtet; keine beobachteten Clips/Formverluste.
- **Native vollständige Szene8684 Kontrollen/0 Fehler, Exit0:** `.artifacts/arcade_native_verified_stdout.log`, `arcade_native_verified_stderr.log`, `arcade_native_verified_exit.txt`; Helfer `godot/.artifacts/arcade_visual_qa.gd`.46 finale PNGs unter `.artifacts/arcade_native/`: sechs Menüseiten,30 Spielbilder über alle Welten und fünf Formate, fünf Ergebnis-/Pausenansichten und fünf Mindestmenüs.640×576,1280×720(16:9),1440×900(16:10),2560×1080(21:9),768×1024. Echte Hauptszene in SubViewport mit synthetischen Zuständen, deaktivierten Ticks, isolierten Datenpfaden und Mock-Grafikbackend. Gesamtes Brett, quadratische Zellen, passende Worldausschnitte, sichtbare Aktionen und HUD ausserhalb des Bretts geprüft. Root betrachtete finale Hauptmenü-/Grafikmindestansicht, Hochformat-Weltraum und Rundenabschluss, davor Cyber-Ultrawide und Dschungelminimum; keine verbleibenden Überlagerungen/Clips erkannt.
- **UI einzeln:**13 native Menü-/Overlay-/HUD-Bilder unter `.artifacts/arcade_ui_native/`, alle Menügruppen vom UI-Agenten betrachtet. Reine Controls-Fixtures, keine Spielerdaten; eigener nativer Wrapper lieferte keinen auswertbaren ExitCode. Dieser fehlende Einzel-Exitnachweis wird nicht als Erfolg erfunden; vollständige native Szene oben hat explizit erfassten Exit0.
- **Begrenzte Präsentationsprobe2160/0, Exit0:** `godot/.artifacts/arcade_presentation_probe.gd`, `.artifacts/arcade_presentation_probe_final.log`. Drei repräsentative Typen7/17/19×sechs Welten×120 Present-/Zeit-/Geometrieschritte, inklusive48 Feuerfelder beziehungsweise sechs Kreaturen; Tracks/Ereignisse bleiben begrenzt. Headless-Debug auf diesem Gerät: durchschnittlich0,4893ms, höchstens2,2420ms für diese CPU-Vorbereitung. Keine GPU-Zeichenzeit, gesamte Bildzeit, FPS- oder Fremdgerätegarantie daraus abgeleitet.
- **Separater Beenden-Test:** `--headless --path godot --script res://tests/test_quit.gd` mit absolutem `.artifacts/arcade_quit.log`: QUIT_PASS, Exit0, synthetisches Shift+Tab/Enter, keine Fehlerdiagnosen.

Native Umgebung: Windows x64, Godot4.7.2, OpenGL3.3 Compatibility, NVIDIA GeForce RTX3060 Laptop GPU. Eingeschränkte native/headless Helfer melden den bekannten Windows-Zertifikatsspeicherhinweis; finale native stderr enthält keine Skriptfehler. Kein fehlerfreies stderr behauptet. Keine menschlich erspielten Runden aus den synthetischen Fixtures abgeleitet.

### Zwischenbefunde und Grenzen

Die erste CPU-Fixture änderte nur aggregierte Snapshotfelder, während die Akteurunterliste unverändert blieb. Helfer auf konsistenten Einzelsnapshot korrigiert; finale Probe bestätigt ausdrücklich sieben Tracks/sechs Kreaturen/48 Effektfelder. Ausschliesslich finale Messwerte übernommen. Ein Python-Pipeversuch traf wegen Windows-Zeichenkodierung keine erwartete Umlautstelle und schrieb nichts; anschliessend ASCII-Zahlenfelder gezielt ersetzt.

Acht Originaldateien wurden während der Bestandsaufnahme erneut unter «2»-Namen statt am Originalpfad gefunden. Gegen78bfb869 inhaltsidentisch geprüft, unter `.artifacts/arcade_cloud_copies` gesichert und zurückbenannt; keine fremden Änderungen ersetzt, Ursache offen. Die erste Layoutprobe hatte eine mit Godots Environment kollidierende Testkonstante; korrigiert. Ein zweiter Grenzvergleich sah eine0,000015-Designeinheiten hohe Floatkante als Überlappung; nach tatsächlicher Messung auf0,001-Toleranz für die innere Fläche geprüft, kein sichtbarer Produktüberstand.

Erste eingeschränkte Display-Dateitests konnten ihre isolierten user://-Fixtures nicht schreiben; mit zulässigem Zugriff erfolgreich wiederholt. Ein UI-Helfer fehlte zunächst der absolute Logpfad; korrigiert. Anfangshelfer verwendeten Rect2i.is_empty statt has_area beziehungsweise eine nicht vorhandene Managerproperty; nur ignorierte Helfer korrigiert. Direkte ps1-Ausführung war von bestehender ExecutionPolicy abgelehnt; geprüfte Befehle inline ausgeführt, keine Systempolicy geändert. Eine Prozessinventur war im Sandboxkontext nicht zugänglich; eigener alter Layouthelfer über seine Execsession beendet. Einzelnes HUD-Ä nach Windows-Pipeverlust gezielt korrigiert. Ein erster Dokumentationspatch traf eine unvollständige Kontextzeile und schrieb nichts; mit exakter Zeile wiederholt.

Der erste Gesamtlauf (637 bestanden, vier Fehlermeldungen) lud noch alte gecachte Präsentations-/Menüdateien mit später ergänzten Bomben-/Footerfällen; zusätzlich alte Erwartung der unveränderten Menü-/Spielbretttransformation angepasst. Ein echter Welt-Tween-Resumehinweis wurde durch Leeren der abgeschlossenen Tweenreferenz behoben. Danach643/0, anschliessend finale Menüskalierung/ein zusätzlicher Test und644/0. Erste native Gesamtszene8609/0 mit noch kleinerer Menüskalierung; finale8684/0 ersetzt deren46Bilder. Der erste Start-Process-Wrapper hatte ein leeres ExitCode-Feld; finale System.Diagnostics.Process-Ausführung zeichnet tatsächlichen Exit0 explizit auf. Keine alten Zwischenzahlen als finale Nachweise ausgegeben.

Nicht ausgeführt: neuer Pygame-Lauf, reguläres Editor-F5, Exporte, andere Betriebssysteme/GPU/DPI/Monitore, vollständiger menschlicher Echtzeitdurchlauf und tatsächliche Fokusübernahme eines anderen Programms während F11. ARC-05 bleibt hierfür und für Lesbarkeit/Spielgefühl offen. Keine externen Assets, neuen Abhängigkeiten, Commits, Pushes oder Merges. Statischer Schutz-/Link-/UID-/TODO-Abgleich und Dateiumfang im Journal.

## Nutzerfreigabe und Veröffentlichung – 27.10.2026 / END-03, GIT-07

Die anschliessende Nutzernachricht «commit push and merge» bestätigt gemäss AGENTS die allgemeine menschliche Prüfung/Zufriedenheit mit dem aktuellen Stand einschliesslich Runden 17–19 und autorisiert die Veröffentlichung. END-03 ist in diesem Umfang abgeschlossen. Konkrete Personen, Geräte, Dauer und Einzelmethoden wurden nicht genannt; die vorgeschlagenen Einzelprüfungen sind dadurch nicht nachgewiesen. Die folgenden damaligen offenen Abnahmestände bleiben als Verlauf erhalten.

Für die Veröffentlichung werden die vorhandenen Nachweise 569/0 Gesamtsuite, 15/0 unabhängige Grenzkontrollen und 1122/0 native Kontrollen mit separat 52/0 Gravitationsnachkontrollen geprüft. Produktcode bleibt bei diesem Git-Auftrag unverändert; keine erneute Laufzeitsuite behauptet. Statischer Abschlussaudit sowie tatsächliche Commit-/Push-/Merge-Ergebnisse stehen unter GIT-07 in TODO/JOURNAL.

## Letzte normale Gegner 17–19 – 27.10.2026 / END-01, END-02

Neu: Brandstifter, Gravitationskern und Beschwörer mit je sechs Weltformen. Verhalten, Parameter und zusätzliche manuelle Checkliste: [ENEMIES.md](ENEMIES.md). Menschliche Beurteilung END-03 ist offen; die früheren Freigaben gelten für ihre jeweiligen vorherigen Stände.

### Tatsächliche Prüfungen und Ergebnisse

- **Gesamtsuite: 569 bestanden, 0 fehlgeschlagen, Exit 0.** `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd`, mit absolutem `--log-file` nach `.artifacts/endgame_suite_final.log` und zulässigem Zugriff auf isolierte Testdateien. Bisherige 517 Fälle plus 33 neue Gegner- und 19 neue Controllerfälle; fünf alte Leer-Rundenannahmen gezielt erweitert. Keine Skript-/Parserfehler oder fehlgeschlagenen Fälle; bekannte SQL-/ConfigFile-Negativfixtures erzeugen erwartete Fehlerdiagnosen. Alle funktionalen Produktänderungen einschliesslich Beschwörungsrampe 32 s vor diesem Lauf gespeichert, danach ausschliesslich Dokumentation/Helfer/UIDs.
- **Fokus: 52/0, Exit 0**, `.artifacts/endgame_targeted_tests_final.log`, beide neuen Suiten mit ignoriertem Runner `godot/.artifacts/endgame_targeted.gd` und absolutem Logpfad. Ein früherer Fokus 48/0 lag vor vier zusätzlichen Grenzfällen und wird nicht als finale Fallzahl ausgegeben. Isolierte temporäre SQLite-/Configpfade, synthetische Eingaben und Zeitschritte; keine menschliche Spielrunde.
- **Unabhängige Integrationsprobe: 15 Kontrollen, 0 Fehler, Exit 0**, `godot/.artifacts/endgame_boundary_review.gd`, `.artifacts/endgame_boundary_review.log`. Gravitationsablauf bei allen drei Schwierigkeiten, normalisierter Bewegungsfortschritt, Basisintervall/FIFO, Kreaturablauf vor gleichzeitigem Snake-Schritt, bestehender tödlicher Kontakt vor späterem Ablauf und ein 32,1 s-Hitch mit genau einem Schritt, voller Rundenzeit und erreichter Beschwörungsrampe ohne übersprungene Spawnwarnung. Bekannter Windows-Zertifikatsspeicherhinweis, keine Skriptfehler.
- **Logik-/Leistungsprobe: 45035 Rasterkontrollen, Exit 0**, `godot/.artifacts/endgame_logic_probe.gd`, `.artifacts/endgame_logic_probe.log`. Drei Typen je 750 zeitlich partitionierte Ticks, alle Gefahren im Brett, bis sechs Kreaturen beobachtet. Begrenzte Headless-Debugmessung bei 3/65 Segmenten:100 echte Feuerplanungen durchschnittlich 0,33/0,43 ms, zehn Kreatur-Spawnplanungen 5,72/6,74 ms, einmaliger Arsonist-Start 15,26/12,74 ms. Rastervorauswahl und höchstens 24 vollständige Platzierungsprüfungen reduzierten vorherige unnötige Vollbrett-Fluchtsuchen (Start 119/170 ms, Kreaturplanung etwa 46 ms). Keine gesamte Bildzeit, kein Langzeit-/FPS-/anderes-Geräte-Ergebnis daraus abgeleitet. Bekannter Zertifikatsspeicherhinweis.
- **Native Darstellung: 1122 Kontrollen, 0 Fehler, Exit 0**, `.artifacts/endgame_visual_final_stdout.log`, `endgame_visual_final_stderr.log`, `endgame_visual_final_exit.txt`.216 echte Körper-Alphas (drei Typen × sechs Welten × vier Richtungen × drei Animationszeiten),360 Randgeometrien,96 Feuer-/Gravitationseffekt-Alphas und 144 Kreaturen-Alphas.45 einzigartige PNGs einschliesslich drei Mindestansichten. stderr enthält ausschliesslich den bekannten eingeschränkten Windows-Zertifikatsspeicherzugriff (125 Bytes); keine Skriptfehler und kein fehlerfreies stderr behauptet.
- **Gezielte native Gravitationskorrektur: 52 Kontrollen, 0 Fehler, Exit 0**, `.artifacts/endgame_gravity_refresh_stdout.log`, `endgame_gravity_refresh_stderr.log`, `endgame_gravity_refresh_exit.txt`.13 Gravitationsbilder (sechs Warn-/sechs Aktivbilder und Mindestansicht) durch produktgetreue Fixtures ersetzt:7×7 minus neun Kernzellen =40 Statusfelder, Radius 3, Warnung 0,9 s/Lebensdauer 2,8 s direkt aus Balance. Ursprünglicher Helfer hatte für Vollbilder ein zu grosses rundes Feld gesetzt; Renderer/Produkt waren korrekt. Die 1122 er Alpha-/Randprüfung bleibt gültig,52 gezielte Nachkontrollen werden separat geführt;45 finale einzigartige Bilder bleiben bestehen. Bekannter Zertifikatsspeicherhinweis, keine Skriptfehler.
- **Separater Beenden-Test:** `--headless --path godot --script res://tests/test_quit.gd`, absolutes Log `.artifacts/endgame_quit.log`: `QUIT_PASS`, Exit 0, keine Fehlerdiagnosen. Native synthetische Shift+Tab-/Enter-Ereignisse in isolierter Hauptszene.

### Nachgewiesenes Verhalten

Ganze 2×2-/3×3-Spawn-/Körperflächen, erneute Prüfung von Nicht-Ankerfeldern, Warten bei Platzmangel, konsistente Warn-/Gefahren-/Reservierungszellen und Deep-Copy-Snapshots. Brandstifter erzeugt mehrere zusammenhängende vorgewarnte Gruppen mit Ablauf und Mengenlimit; Aktivierung auf neu belegten Segmenten oder kollektiv unsichere Flächen wird verworfen. Ein 24-Segmente-Korridor mit erst nach 18 Schritten erreichbarem Ausgang prüft explizit den längeren Sicherheitshorizont statt nur unmittelbarer Ausweichzüge. Bestehende FIFO, beweglicher Schwanz und mögliches Wachstum werden berücksichtigt.

Gravitationsradius und natürliche Feldphasen vollständig geprüft: maximal 40 Statuszellen, vollständige Warnung, aktive Lebensdauer und Ablauf. Nur aktiver Kopfkontakt beschleunigt, kein Stapeln; Betreten/Verlassen/Ablauf erhalten elapsed/Bewegungsintervall und alle akzeptierten Turns. Volle neun Teleportfelder erneut geprüft, alter Kern während Zielwarnung tödlich, belegtes Ziel verfällt, alte Felder werden nicht mitgenommen. Framecap, Pause, Reset und klassische Basisintervalle bleiben erhalten. Beschwörungen warnen/revalidieren Körper, Nahrung und fremde Reservierungen, verfolgen kardinal mit sichtbarer Absicht, besitzen unabhängige Schritt-/Ablauffristen und bleiben begrenzt. Ramp und Maximalzahl werden vor Rundenschluss erreicht. Rundenwechsel, Tod, Neustart, Hauptmenü und Klassisch entfernen Effekte/Kreaturen/Tempo. Bisherige Gegner, Timer, Apfelguthaben, Input-Queue, Skins, Animationen und Speicherung bestehen die vollständige Regression.

### Native Bilder, Probleme und Grenzen

Windows x 64, Godot 4.7.2, OpenGL 3.3 Compatibility, NVIDIA GeForce RTX 3060 Laptop GPU. Versteckte Hauptszene mit isolierten Datenpfaden, deklarierte Darstellungsfixtures und synthetische Zustände, keine natürlich erspielten Situationen. Helfer `.artifacts/endgame_visual_qa.gd`, Bilder `.artifacts/endgame_native_final/`,960×864 sowie 640×576. [Übersicht aller 18 neuen Weltvarianten](../docs/enemies/endgame-overview.png). Der Darstellungsagent betrachtete finale Übersicht, Vulkan-Feuerflächen, Weltraumgravitation samt 3×3-Ziel, Dschungelkreaturen/Absichten und Unterwassermindestansicht; nach Gravitationsfixturekorrektur Warn-/Aktiv-/Mindestbilder nochmals betrachtet. Root betrachtete Übersicht, Gravitationsbild vor/nach Korrektur, Dschungel-Kreaturen und Unterwasser-Mindestansicht. Keine verbliebenen abgeschnittenen Körper/Effekte oder Spielerüberlagerungen erkannt. Feuer-/Statuszeichen unterscheiden sich vom Brettgitter; Gravitationsstatus bleibt violett, der tödliche Kern rot gerahmt.

Ein erster unnötig breiter `--editor`-Parseraufruf konnte eingeschränkte Editor-Benutzerdaten nicht schreiben und erzeugte Zertifikatshinweise; nicht als sauberer Editor-Nachweis gewertet. Zwölf Importdateien bekamen Statusmarkierungen, ihr tatsächlicher Inhaltsdiff blieb leer; ein vorbereiteter Wiederherstellungshelfer schrieb null Dateien. Danach ausschliesslich isolierter reiner Parser (PASS) und native Helferszenen. Root aktualisierte nach erneut leerem Inhaltsdiff nur Git-Statusdaten der ursprünglichen Importpfade; keine vorgemerkte Änderung und kein Assetbild geändert. Einzelne Dateisuche verwendete einen ungültigen Windows-Wildcardpfad; anschliessend konkrete Pfade genutzt. Zeitweise verzögerte Helferaufrufe wurden nicht als Erfolg ausgegeben. Der erste statische Archivvergleich meldete wegen mitverglichener CRLF-Enden alle alten Balancewerte fälschlich als geändert; Vergleichshilfe auf getrimmte Zeilenenden korrigiert, Produktkonstanten unverändert und erneuter Audit PASS. Keine Nutzerprozesse oder globalen Systemeinstellungen verändert.

Statische Schutz-/Link-/TODO-/UID-Prüfung gegen f8e1521:194 bisherige Dateien, einschliesslich aller alten Gegner, Eingaberouter, ControlEffects, Regelmodell, Brettdarstellung, Skins/Hintergrundbilder und Pygame, unverändert (Git-Zeilenendennormalisierung für Text).78 alte Balancekonstanten erhalten,73 eigene Skripte mit eindeutigen UIDs,88 eindeutige TODO-IDs und gültige Pflichtfelder; Journalprefix bleibt erhalten. Aktuelle Schlusszahlen/Dateiumfang im Journal. Keine neue Abhängigkeit oder fremde Grafik; keine Commits, Pushes oder Merges.

Noch manuell END-03: häufige Feuerflächen mit langen Schlangen und gepufferten Turns, tatsächliche Reaktionszeit bei×1,45-Tempo, lesbare Standortwechsel und Kreaturen in allen Welten/Schwierigkeiten auf eigenen Geräten spielen. Die begrenzte Fluchtsuche sichert eine mögliche Route im aktuellen Zustand; sie schützt nicht vor späteren Fehlentscheidungen. Keine vollständige Echtzeitabnahme, reguläres Editor-F 5, andere DPI/Plattformen, Exporte, Langzeit-/FPS-Nachweise oder erneute Pygame-Tests für diesen Auftrag. Endboss 20 nicht implementiert.

## Allgemeine Freigabe der Gegner 12–16 – 27.10.2026 / GIT-06

Der Nutzer bestätigt mit «commit push and merge» gemäss AGENTS die Prüfung/Zufriedenheit mit dem aktuellen Stand und autorisiert die Veröffentlichung. LATE-03 ist damit für die allgemeine Abnahme abgeschlossen. Konkrete Personen, Geräte, Dauer und Einzelmethoden sind nicht mitgeteilt; daraus wird keine vorgeschlagene Einzelprüfung oder neue technische Messung als durchgeführt abgeleitet. Frühere offene Abnahmestände darunter bleiben historische Angaben. Die Veröffentlichung verwendet die vorhandenen 517/0 automatischen Tests, 1637/0 nativen Kontrollen und 17/0 unabhängigen Grenzprüfungen samt Grenzen. Kein erneuter Lauf am unveränderten Produktcode; Git-Ergebnisse unter GIT-06 in TODO/JOURNAL.

## Gegner für Runden 12–16 – 27.10.2026 / LATE-01, LATE-02

Fünf neue Typen: Elektrokäfer, Projektiljäger, Rammbock, Schatten-Schlange und Illusionist. Genaues Verhalten, Parameter und manuelle Checkliste: [ENEMIES.md](ENEMIES.md). Neue menschliche Beurteilung LATE-03 bleibt offen; die frühere Freigabe weiter unten betrifft den vorherigen Stand.

### Tatsächliche Prüfungen und Ergebnisse

- **Gesamtsuite: 517 bestanden, 0 fehlgeschlagen, Exit 0.** `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd` mit absolutem `--log-file` nach `.artifacts/late_suite_final.log` und zulässigem Zugriff auf isolierte Testdateien. 469 bisherige Fälle plus 33 neue Gegner- und 15 neue Appfälle; bestehende Leer-Rundenannahmen gezielt auf 17–19 angepasst. Keine Skript-/Parserfehler oder fehlgeschlagenen Fälle; bekannte SQL-/ConfigFile-Negativfixtures erzeugen erwartete Fehlerdiagnosen. Die spätere rein optische Vulkan-Projektilkonturkorrektur ist durch den abschliessenden nativen Lauf unten geprüft; kein erneuter voller Headless-Lauf danach behauptet.
- **Neue Suiten fokussiert: 48/0, Exit 0**, `.artifacts/late_targeted_tests.log`. Vor der vollständigen Suite ausgeführt; die letzte Erweiterung des Snapshot-Kopietests ist im anschliessenden 517er-Lauf enthalten. Reine Tests und echte Controller-Szenen mit eigenständigen temporären SQLite-/Configpfaden, synthetischen Zeit-/Eingabeereignissen.
- **Unabhängige Grenzprobe: 17 Kontrollen, 0 Fehler, Exit 0**, `.artifacts/late_boundary_review.gd` und `late_boundary_review.log`. Bestehender Projektilkontakt vor Ablauf/Bewegung, Gegnerankunft vor gleichzeitiger Schwanzfreigabe, Rammbockkontakt, Fake-Ablauf exakt bei 0,12 s gegenüber 0,120001 s, FIFO-/Guthabenerhalt und gleichzeitiger Zugriff beider Schlangen auf denselben Apfel ohne doppelte Spielergutschrift. Bekannter Windows-Zertifikatsspeicherhinweis, keine Skriptfehler. Keine zusätzliche menschliche Prüfung daraus abgeleitet.
- **Logik-Smoke:** Alle fünf Typen instanziiert und je 700 an den Snapshotfristen partitionierte Ticks; sämtliche Gefahrenzellen innerhalb des Bretts, tatsächlicher Schatten-Apfeldiebstahl beobachtet. Ignorierte Probe `godot/.artifacts/late_logic_probe.gd`; eingeschränkter Prozess mit Logpfad-/Zertifikatshinweisen, kein sauberer Exportnachweis.
- **Native Schlussprüfung: 1637 Kontrollen, 0 Fehler, Exit 0**, `.artifacts/late_visual_final_stdout.log`, `late_visual_final_stderr.log`, `late_visual_final_exit.txt`. 360 tatsächliche Alpha-Silhouetten (fünf Typen × sechs Welten × vier Richtungen × drei Animationszeiten), 600 Randgeometrien und 60 Effekt-Alphaproben (vier Projektilrichtungen und falscher Apfel je Welt an zwei Ecken). Zusätzlich geknickte Schattenkörper pixelweise gegen die Vereinigung der belegten Zellen geprüft; Rammbock behält während Warnung seine aktuelle tödliche Körperausrichtung. Insgesamt 92 PNGs. stderr enthält ausschliesslich den bekannten eingeschränkten Windows-Zertifikatsspeicherzugriff; keine Skriptfehler, kein fehlerfreies stderr behauptet.
- **Separater Beenden-Test:** `--headless --path godot --script res://tests/test_quit.gd`, absolutes Log `.artifacts/late_quit.log`: `QUIT_PASS`, Exit 0, keine Fehlerdiagnosen. Native synthetische Shift+Tab-/Enter-Ereignisse aktivieren Beenden in einer isolierten Hauptszene.

### Nachgewiesenes Verhalten

Alle belegten Körperfelder, freie Spawnlinien der Schatten-Schlange, Warnaktivierung nach erneut belegter Nicht-Ankerzelle und Warten bei Platzmangel geprüft. Elektroring entspricht zwölf Nachbarfeldern plus vier Körperfeldern und korrektem Eck-Clipping. Projektile werden erst nach vollständiger Warnung erzeugt, nehmen die Kopf-Zielrichtung am Schusszeitpunkt an und behalten sie. Eigene Geschossfristen, maximale Anzahl, Randentfernung und Kontakte mit Körpersegmenten sind geprüft. Rammbockrotation, ganze Warnspur, feste Richtung und jede einzelne überstrichene Körperfläche treffen ohne Tunneln; danach Erholung.

Schattensegmente bleiben zusammenhängend/eindeutig, direkte Umkehr ist gesperrt, freigegebener Schwanz darf betreten werden. Apfelsuche, Wachstum, Schwierigkeits-Schrittzeit und einmaliger Diebstahl ohne Playermutation geprüft. Illusionistenfakes sind begrenzt, zeitlich endlich und getrennt von echter Nahrung/Körpern; nur Kopfkontakt konsumiert. Verkürzung entfernt bis zu drei Schwanzsegmente bis Länge drei, bei erhaltener Punktzahl, Wallet, FIFO und Kopfinterpolation. Kein erneuter Konsum oder Bonus durch Fakes. Echte Spieleräpfel zählen weiterhin einmal. Pause friert alle neuen Phasen/Geschosse/Lebensdauern; Abschluss/Tod/Hauptmenü/Neustart und klassischer Start entfernen sämtliche Reste. Bestehende Runden 1–11, Frost-/Netzsteuerung, Timer, Skins, Speicherung und klassischer Modus bestehen ihre Regression.

### Native Bilder, Zwischenfehler und Grenzen

Windows x64, Godot 4.7.2, OpenGL 3.3 Compatibility, NVIDIA GeForce RTX 3060 Laptop GPU. Helfer `.artifacts/late_visual_qa.gd`, Bilder `.artifacts/late_native_final/`. Hauptszene mit isolierten Datenpfaden, bewusst gesetzte Darstellungsfixtures und synthetische Zeiten; keine als natürlich erspielt ausgegebenen Situationen. 960×864 sowie Mindestansichten 640×576. [Übersicht aller 30 neuen Varianten](../docs/enemies/late-overview.png). Root betrachtete die finale Übersicht, Vulkan-Sturmkorridor, Unterwasserprojektile und aktive Dschungel-Entladung; zusätzlich frühere Fake-Mindestansicht und Hunterwarnung. Der Darstellungsagent betrachtete finale Übersicht, die genannten Typen sowie Vulkanprojektile, gewachsene Weltraum-Schatten-Schlange und finale Mindestansicht mit Fakes. Keine verbleibenden abgeschnittenen Körper/Effekte oder Spielerüberlagerungen in diesen Bildern erkannt. Unterschiedliche Weltformen und durchgehend helle/dunkle Konturen; violette Aura/Täuschungszeichen trennen Fakes von echter Nahrung.

Erster eingeschränkter Testversuch konnte isolierte user://-Testdateien nicht anlegen und wurde als eigener Prozess beendet; kein Produktfehler oder Erfolg daraus behauptet. Erster Fokuslauf enthielt Testcodefehler durch nicht verfügbares Vector2i.dot und eine untypisierte Arrayliteralübergabe; Tests korrigiert, danach 48/0 und volle Suite erfolgreich. Ein nativer Helfer verwendete reset statt reset_visuals und endete über eigenen Watchdog. Die anfängliche Montage hatte falsch dekodierte Beschriftung und eine störende Spielerfixture im Schattenausschnitt; UTF-8-Verarbeitung und reine Darstellungsfixture korrigiert, finale Bilder neu erzeugt. Nach zusätzlicher thematischer Projektilform fand ein Zwischenlauf acht echte Vulkan-Flammenschweif-Konturfehler durch scharfe Linienverbindungen; Schweif stumpfer/inset gezeichnet, finaler vollständiger nativer Lauf erfolgreich. Ein Root-Bildleseversuch verwendete einen nicht vorhandenen Dateinamen, anschliessend tatsächliche Bilder geöffnet. Keine Nutzerprozesse oder Systemeinstellungen verändert.

Begrenzte Headless-Debugmessung der Schattenplanung: 100 Planungen bei Startlänge fünf auf 24×20, Mittelwert 8,33 ms je Planung im unabhängigen Lauf. Das ist keine gesamte Bildzeit, kein Langzeit-/FPS-Nachweis und keine Aussage zu anderen Geräten oder langen Körpern. Keine neue Bibliothek, kein externes Sprite, keine Hintergrundbildänderung. Statischer Abgleich schützt frühere Dateien und Balancewerte; genaue Ergebnisse im Journal. Lokale umbenannte Dateikopien, Git-HEAD und später erneut fehlender Git-Index wurden geprüft/wiederhergestellt, inhaltsgleiche Kopien unter .artifacts gesichert. Nach Wiederherstellung von sechs identischen Importkopien Schlussaudit PASS: 177 geschützte Dateien, 14 Dokumente/102 lokale Links, 84 TODO-IDs, 66 eigene Skripte/UIDs, 52 alte Balancekonstanten. Zwischenzeitlicher Metadaten-Auditfehler und ungeklärte Ursache im Journal dokumentiert; kein Produktfehler daraus abgeleitet.

Noch manuell LATE-03: Warnzeiten/Tempo, Zielwahl auf vier Rasterrichtungen, sehr schneller Sturm, Apfelkonkurrenz sowie sichere Unterscheidung der Fakes mit langen Schlangen und allen Welten/Schwierigkeiten auf eigenen Geräten beurteilen. Reguläres Editor-F5, andere DPI/Plattformen, Exporte, kompletter Echtzeitdurchlauf und erneute Pygame-Tests wurden für diesen Auftrag nicht ausgeführt. Kein Commit, Push oder Merge.

## Allgemeine Nutzerfreigabe – 27.10.2026 / GIT-05

Der Nutzer bestätigt mit «commit push and merge» gemäss AGENTS die Prüfung/Zufriedenheit mit dem aktuellen Stand und autorisiert die Veröffentlichung. ADV-03, REWORK-04 und SPIDER-02 sind für diese allgemeine Abnahme abgeschlossen. Konkrete Methoden, Geräte, Dauer und prüfende Personen sind nicht mitgeteilt; keine vorgeschlagene Einzelprüfung oder zusätzliche technische Prüfung wird daraus abgeleitet. Die nachfolgenden früheren offenen Abnahmestände bleiben historische Angaben. Für die Veröffentlichung werden die vorhandenen 469/0 automatischen Tests und 328/0 nativen Kontrollen samt dokumentierten Grenzen geprüft, ohne den unveränderten Produktcode erneut zu testen. Git-Ergebnisse stehen in TODO/JOURNAL unter GIT-05.

## Netzspinne mit vollständigem Bewegungsstopp – 27.10.2026 / SPIDER-01

Neue Runde-9-Spinne: 2×2 echte Kollisionszellen, sechs angepasste Darstellungen, zusammenhängende endliche Netzflächen und 0,75 s vollständiger Snake-Stopp statt der früheren Abbiegesperre. Danach 0,5 s Immunität; Gegner und Rundenuhr laufen weiter. Aktueller Aufbau/Parameter: [ENEMIES.md](ENEMIES.md). Menschliche Beurteilung SPIDER-02 offen; frühere Nachweise darunter bleiben historisch erhalten.

### Tatsächliche Prüfungen und Ergebnisse

- **Gesamtsuite: 469 bestanden, 0 fehlgeschlagen, Exit 0**, `.artifacts/spider_suite_final.log`. Befehl `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd` mit absolutem `--log-file` und zulässigem Zugriff auf isolierte Benutzer-Testdateien. Keine `SCRIPT ERROR`, Parserfehler oder `FAILED`; erwartete SQL-/ConfigFile-Negativfixtures bleiben erhalten. 454 bisherige Fälle mit gezielt geänderten Erwartungen plus vier Effekt-, fünf Akteur- und sechs Appfälle. Keine neue Runnerregistrierung nötig.
- **Gezielter Lauf: 93/0, Exit 0**, `.artifacts/spider_focused_allowed.log`; dieser lief noch vor dem zusätzlichen Appfall für weiterlaufende andere Gegner, der im vollen 469er-Lauf enthalten ist. Geprüfte Suiten im Fokus: 13 ControlEffects-, 15 Geometrie-/Mehrinstanz-, 31 erweiterte Gegner-, zunächst 29 App- und fünf Rundenauswahlfälle.
- **Native Darstellung: 328 Kontrollen, 0 Fehler, Exit 0**, `.artifacts/spider_stop_visual_stdout.log`, `spider_stop_visual_stderr.log`, `spider_stop_visual_exit.txt`. 72 tatsächliche Alpha-Silhouetten (sechs Welten × vier Richtungen × drei Animationszeiten), 120 Randgeometrien und 32 PNGs: sechs Netzflächenansichten, 24 Randansichten und zwei Mindestansichten. Im eingeschränkten Prozess meldet Windows ausschliesslich den bekannten nicht lesbaren Zertifikatsspeicher; keine Skriptfehler. Dieser Umgebungsfehler wird nicht als fehlerfreies stderr ausgegeben.
- **Unabhängige Szenenprobe:** `.artifacts/spider_review_probe.gd`, Exit 0, `SPIDER REVIEW: PASS; failures=0`. Aktivierung unter bereits stehendem Kopf, genaue Stopp-/Immunitätsgrenzen, eingefrorene sichtbare und logische Positionen, weiterlaufende Gegner-/Rundenuhren, Immunitätspause, kein Retrigger auf derselben Zelle und rücksprungfreie Fortsetzung. Umgebungs-Zertifikatshinweis und relative Logpfadwarnung in diesem Reviewlauf; kein GDScript-Fehler. Kein zusätzlicher sauberer Vollregressionslauf daraus behauptet.
- **Hauptszenen-Parser/Start:** `--headless --path godot --quit-after 3`, Exit 0 ohne Fehlerdiagnosen, `.artifacts/spider_stop_parse.log`. Nach funktionalen Änderungen die vollständige Suite oben erfolgreich; anschliessend ausschliesslich Produktionskommentar/Dokumentation angepasst.

### Nachgewiesenes Verhalten

Alle vier Spinnenzellen kollidieren mit Kopf und Körper. Ganze Spawn-/Zielflächen passen ins Brett. Nach je zwei Schritten entstehen im freien Bereich hinter dem 2×2-Körper bis vier zusammenhängende Netzzellen; freie Teilflächen bleiben zusammenhängend. Vorwarnung 0,28 s, aktive Lebensdauer 4 s, maximal 32 Zellen. Alte Felder werden nicht unbegrenzt erneuert.

Während 0,75 s bleiben sämtliche logischen Snake-Zellen und ihre dargestellten Positionen unverändert, bei allen drei Schwierigkeiten. Auch die Richtung bleibt gleich. Queue und Frost-Bereitschaftszeiten werden am Anfang gelöscht; während Stopp gedrückte Richtungen werden verworfen. Nach Ablauf bewegt sich die Schlange ohne aufgestaute Schritte automatisch weiter. Auch ein langer Frame verbraucht die vollständige reale aktive Stopp-/Immunitätsdauer; die bestehende Begrenzung der Gegner-/Snake-Simulation bei solchen Frames bleibt erhalten. Anhalten in der Mitte eines Frames, Ende unmittelbar an einer Bewegungsgrenze und Rundenablauf während Stopp sind geprüft.

Immunität beginnt erst mit dem Stoppende, zunächst mit vollen 0,5 s; überzählige Framezeit verbraucht korrekt deren Rest. Kein erneuter Stopp während Stillstand oder Immunität. Wiederholte Abfragen derselben Netzzelle lösen danach ohne neues Betreten keine Dauerfalle aus; ein späteres neues aktives Netz darf wieder festhalten. Pause friert Spinne, Stillstand, Immunität und Rundentimer gemeinsam ein. Tod, Rundenwechsel, Hauptmenü und Neustart räumen auf. Frost und klassisches Snake bestehen weiterhin die vorhandenen Regressionen.

Gegnerzeit und Rundenuhr laufen während Netzstopp weiter. Der Director übergibt den tatsächlichen Stoppzustand vor dem Spinnentick; dadurch kann ein vollständig angekündigter 2×2-Schritt in ein beliebiges ruhendes Segment ausgeführt werden. Geprüft ist, dass dieser Kontakt über die bestehende Todesanimation und Game-Over-Logik endet. Ausserhalb des Netzstopps bleiben die bisherigen Bewegungssicherheitsprüfungen erhalten.

### Native Bildprüfung und Grenzen

Godot 4.7.2, Windows x64, OpenGL 3.3 Compatibility, NVIDIA GeForce RTX 3060 Laptop GPU. Ignorierter Helper `.artifacts/spider_stop_visual_qa.gd`, Bilder `.artifacts/spider_stop_native/`. Die Hauptszenenbilder verwenden deklarierte Darstellungsfixtures mit isolierten Datenpfaden, keine behaupteten natürlich erspielten Situationen. [Übersicht der sechs Spinnen-/Netzvarianten](../docs/enemies/spider-stop-overview.png). Root betrachtete diese Übersicht sowie kleine Vulkan- und Unterwasserrandansicht; der Darstellungsagent betrachtete ebenfalls die sechs Designs, Netzflächen und ausgewählte Voll-/Randbilder. Keine blockierende Verzerrung, unlesbaren Netzverbindungen oder abgeschnittenen Körper erkannt. Radiale Ringe/Fäden und Verbindungen unterscheiden Netze vom geraden Brettgitter.

Beim Netzkontakt wird die zuletzt verzögert interpolierte Darstellung einmal auf die tatsächlichen Rasterzellen gesetzt. Dieser bewusste Rasterabschluss sorgt dafür, dass die eingefrorene sichtbare Schlange auf der wirklichen Netzzelle steht; nach dem Stopp wird keine alte Interpolationskante rückwärts abgespielt. Es gibt während des Stopps keine weitere Positionsbewegung. Diese Wahl wurde in der unabhängigen Review und Appprüfung berücksichtigt.

Ein erster fokussierter Sandboxlauf konnte 61 isolierte SQLite-Fixtures nicht öffnen und war kein gültiger Erfolg; der erlaubte Wiederholungslauf und die volle Suite bestanden. Ein nativer PowerShell-Helfer wurde zuerst durch die Prozess-Ausführungsrichtlinie blockiert; nur dessen eigener Aufruf nutzte anschliessend einen prozesslokalen Bypass, keine Systemeinstellung geändert. Ein Bildleseversuch verwendete einen falschen Dateinamen, danach tatsächliche Dateien geöffnet. Keine Produktkorrektur aus diesen Helferfehlern abgeleitet und keine Nutzerprozesse beendet.

Noch manuell SPIDER-02: Runde 9 auf Einfach/Normal/Schwer mit längeren Schlangen und allen Welten spielen, Immunität zum Verlassen zusammenhängender Netzflächen sowie Bedrohung durch die bewegliche 2×2-Spinne beurteilen. Pause mitten in Stillstand/Immunität, Tod und Neustart auf eigenen Geräten/DPI prüfen. Keine neue menschliche Abnahme, kein Leistungsbenchmark, Export, anderes Gerät/andere Plattform oder erneuter Pygame-Test. Kein Commit, Push oder Merge; alle vorherigen uncommitteten Arbeiten erhalten.

## Überarbeitete Gegner, Steuerung und Verstärkung – 27.10.2026

REWORK-01 bis REWORK-03 technisch abgeschlossen; neue menschliche Spiel-/Balancingprüfung REWORK-04 offen. Gegenstand: echte grössere Rasterkörper, doppeltes Käfer-/Diebtempo, 4×4-Bombe, Frost-Richtungsverzögerung, zuverlässige Netze und zweiter Wächter/Pilz nach 20 aktiven Sekunden. Aktuelles Verhalten und Parameter: [ENEMIES.md](ENEMIES.md). Die früheren Nachweise darunter gelten für ihre jeweiligen historischen Versionen.

### Abschlussnachweise

- **Gesamtsuite: 454 bestanden, 0 fehlgeschlagen, Exit 0.** Befehl `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd`; absolutes Log `.artifacts/rebalance_suite_final.log`. 425 bisherige Fälle mit gezielt geänderten Erwartungen plus 15 neue Geometrie-/Mehrinstanzfälle, fünf neue Appfälle und neun neue reine Steuerungseffektfälle. Keine `SCRIPT ERROR`, Parserfehler oder `FAILED`; erwartete SQL-/ConfigFile-Diagnosen stammen weiterhin aus absichtlich ungültigen Fixtures. Renderer bereits vor Prozessstart final gespeichert; danach keine Produktänderung.
- **Fokuslauf: 110/0, Exit 0**, `.artifacts/rebalance_focused_after.log`: 45 Gegnerfälle, 15 neue Geometrie-/Mehrinstanzfälle, 26 erweiterte Gegnerfälle und 24 Appfälle. Separater reiner Steuerungslauf 9/9, `.artifacts/rebalance_control.log`.
- **Geometrie-Smoke: 310610 Kontrollen, Exit 0**, `.artifacts/rebalance_geometry_smoke.log`: 20 Seeds × sechs vergrösserte Typen × 100 Ticks, ganze aktuelle/geplante Körper, Warn-/Gefahren-/Reservierungsflächen im Brett, Flächenkontakte, Rotation, Rand-Clipping, externe Reservierungen und doppelte Geschwindigkeiten. Der eingeschränkte Prozess meldete einen Windows-Zertifikatsspeicherhinweis, keine Skriptfehler. Keine Leistungs- oder Langzeitgarantie aus dieser hohen Anzahl einfacher Assertions.
- **Unabhängige Reviewprobe: neun reine Steuerungsfälle und 363 weitere Kontrollen, Exit 0**, `.artifacts/rebalance_review_probe.log`. Je 30 Seeds für Runde 7/11: kein zweiter Gegner bei 19,9999 s, genau zwei ab 20,0 s, volle 1,1-s-Warnung, keine Körper-/Snake-Überlappung, keine dritte Instanz durch wiederholte Synchronisation, vollständiges Clear. Zusätzlich zeitversetzte Frost-Eingaben mit je eigener Fälligkeit.
- **Native Abschlussprüfung: 1498 Kontrollen, 0 Fehler, Exit 0, stderr leer**, `.artifacts/rebalance_visual_final_stdout.log`, `rebalance_visual_final_stderr.log`, `rebalance_visual_final_exit.txt`. 360 echte Alpha-Silhouetten, 600 Randgeometrieproben und 80 PNGs. Ein separater überlappungsbezogener Zwischenlauf 42/0/12 Bilder wird nicht zur finalen Zahl addiert, da inhaltlich überlappend.
- **Startszene und Beenden:** `--headless --path godot --quit-after 5` Exit 0 ohne Fehler, `.artifacts/rebalance_main_final.log`; `--headless --path godot --script res://tests/test_quit.gd` meldet `QUIT_PASS`, Exit 0, `.artifacts/rebalance_quit.log`. Fehlende neue UID mit Godots ResourceUID erzeugt, keine willkürliche UUID und kein erneuter Assetimport.

### Was die Tests nachweisen

Ganze 2×2-Minen/Käfer/Bomben, 4×2/2×4-Verfolger und 3×3-Teleportgeister treffen auf allen belegten Feldern. Freier Spawn und Bewegung verwenden dieselben Flächen, blockierte Rotation wartet. Bombenwarnung und aktive 4×4-Fläche sind identisch; am Rand werden ausschliesslich ausserhalb liegende Explosionszellen entfernt, beispielsweise neun Zellen an einer Ecke. Bombe vorher/nachher ungefährlich. Tatsächliche Schrittfolgen messen verdoppeltes Käfer-/Diebtempo; Diebstahl verändert kein gesammeltes Guthaben.

Frost verändert keine der drei Snake-Grundgeschwindigkeiten. Mehrere Richtungen und vor Eintritt gepufferte Turns warten mindestens die zentralen 0,3 s; FIFO, Kapazität und Umkehrverbot bleiben erhalten. Unterschiedlich spät eingegebene Turns besitzen eigene Wartezeiten, keine vorzeitige Übernahme der ersten Fälligkeit. Ablauf gibt verbleibende Turns wieder normal frei, ohne Verlust/Duplikate. Netze wirken auch an früher von der Sicherheitsprüfung unterdrückten Anfahrten; benachbarte Zellen lösen neu aus. Alte Turns und Eingaben während Sperre tauchen danach nicht auf. Pause hält Timer an, Ende/Neustart/Wechsel räumen auf. Klassische Regel-/App-/SQLite-Suiten bestehen weiterhin.

Wächter/Pilze erhalten getrennte Zyklen, warnen nach dem 20-s-Spawn vollständig, werden nicht mehrfach nacherzeugt und reagieren korrekt auf Pause, lange Frames und Rundenende. Überlappende Giftquellen bleiben getrennt; Auslaufen einer Quelle hebt eine andere aktive Gefahr nicht auf. Die Darstellung bevorzugt aktive Wolken vor überlappenden Warnungen und zeigt die längste aktive Restdauer. Der Director reserviert Körper/Angriffsflächen der anderen Instanz vor einem neuen Spawn.

### Native Ausgabe und tatsächliche Bildprüfung

Windows x64, Godot 4.7.2, OpenGL 3.3 Compatibility, NVIDIA GeForce RTX 3060 Laptop GPU; versteckte Hauptszene mit eigenen SQLite-/Einstellungspfaden. Helfer `.artifacts/rebalance_visual_qa.gd`, Bilder `.artifacts/rebalance_native_final/`. Körper und Angriffsphasen sind ausdrücklich gesetzte Darstellungsfixtures mit passendem Roguelike-HUD, keine behaupteten natürlich erspielten Situationen. Die 80 Bilder: 30 Grundansichten, 18 weitere Verfolgerrichtungen, zwölf Bombenphasen, sechs Teleportziele, zwölf Mehrgegneransichten und zwei Mindestansichten (640×576, sonst 960×864).

[Neue Übersicht der 30 vergrösserten Varianten](../docs/enemies/rebalance-overview.png). Root betrachtete alle 30, Dschungel-Verfolger, Vulkan-Bombenwarnung, zwei Cyber-Laser, zwei Dschungelpilze und das neunfeldrige Unterwasser-Teleportziel. Der Darstellungsagent betrachtete ebenfalls Übersicht sowie ausgewählte Mehrgegner-, Teleport- und Mindestansichten. Kopf, länglicher Körper/Ende, zusammenhängende Flächen und Warnlinien erkennbar; kein blockierendes Clipping festgestellt. Standbilder ersetzen keine Wahrnehmung beim Spielen.

### Zwischenfehler und Grenzen

Ursache des vorherigen Netzproblems im Code nachvollzogen: `web_lock_is_safe` konnte die Wirkung bei erkanntem Kontakt verwerfen, und ein boolescher Dauerkontakt behandelte benachbarte Netze als dieselbe Berührung. Beide Bedingungen entfernt beziehungsweise durch Zellwechselerkennung ersetzt; Dauerwerte allein wurden nicht als Lösung ausgegeben.

Erster voller erlaubter Zwischenlauf: 450 Fälle bestanden, vier Fälle mit insgesamt 59 fehlgeschlagenen Assertions aus überholten/falsch angepassten Fixtures. Korrigiert: Diebtempo hatte die alte Messstrecke bereits beendet; falsche Erwartungskoordinate eines rechteckigen Verfolgers; Teleportkörper fälschlich als zusätzlicher Angriff gezählt; frühere Frost-Hitch-Annahme setzte den inzwischen entfernten Temposchub voraus. Keine Produktfehler aus diesen Testfehlern behauptet. Ein Sandboxlauf konnte isolierte Benutzerdateien nicht schreiben und wurde im eigenen Prozess beendet; nicht als Erfolg gewertet.

Erste native Messung fand 24 Konturfehler: asymmetrische Orbitminenzeichnung und scharfe Feuergeist-Schweifkante waren nicht ausreichend von den neuen Grenzen abgedeckt. Ausrichtung/Kontur korrigiert; abschliessende Messung sauber. Beschriftung des neuen Übersichtsbilds hatte zunächst falsch dekodierte Umlaute; Montagehelper auf korrekte UTF-8-Verarbeitung gestellt und PNG erneut geprüft. Frühere Native-/Sandboxläufe mit Zertifikatsspeicherhinweis gelten nicht als sauberer Schlusslauf; finale Ausgabe ohne Hinweis.

Noch manuell: REWORK-04 mit echten Runden, längeren Schlangen, allen sechs Welten und drei Schwierigkeiten. Besonders 0,3-s-Richtungsverzögerung, erzwungenes Geradeausfahren im Netz, grössere Drehfläche und zwei gleichzeitige Angreifer auf Fairness beurteilen. Die entfernte Netz-Sicherheitsunterdrückung bedeutet, dass schlecht angefahrene Netze nun zuverlässig sperren und zu Kollisionen führen können. Keine neue menschliche Abnahme, kein vollständiger Echtzeitdurchlauf, neuer Leistungsbenchmark, Export, zweite Plattform oder erneuter Pygame-Test behauptet. Keine Git-Veröffentlichung; vorhandene uncommittete Arbeit und die Testhilfe erhalten.

## Temporäre Startrundenauswahl – 27.10.2026 / DEV-01

Eigene Hilfsdatei `scripts/dev/round_test_tools.gd`, Hauptmenübutton und nativer Dialog für Runden 1–20. Keine Änderung an RoundManager/Wallet/Rundenplan oder Speicherschema. Bedienung, Abschaltung mit `ENABLED = false` und vollständige Entfernung: [ROGUELIKE.md](ROGUELIKE.md#temporäre-startrundenauswahl).

- **Abschlussregression:** `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd`: **425 bestanden, 0 fehlgeschlagen, Exit 0**, `.artifacts/round_tools_suite_final.log`. Vorhandene SQL-/ConfigFile-Negativfälle erzeugen erwartete Diagnosen; keine unerwarteten Skriptfehler im Abschlusslog.
- **Fünf neue Integrationsfälle:** Sichtbarer Dialog mit allen 20 Einträgen, Abbrechen und bestätigter Runde-11-Start über native Buttonsignale; alle 20 Startzustände mit richtiger Zeit/Gegner, drei Segmenten, leerer Queue/Status und null Guthaben ohne übersprungene Belohnungen; ungültige/veraltete Aktionen während Spiel/Pause; normaler klassischer Start, Übergang 11→12, regulärer Neustart ab 1, Sieg nach 20; bytegleiche Einstellungsdatei und unveränderte isolierte Highscores. Eigene SQLite-/ConfigFile-Fixtures; keine persönlichen Daten als Tests.
- **Native Bilder:** `.artifacts/round_tools_native.gd` in verstecktem Windows-Fenster, Godot 4.7.2/OpenGL 3.3/RTX 3060 Laptop GPU: `ROUND_TOOLS_NATIVE_PASS images=4 sizes=2`, Exit 0, `.artifacts/round_tools_native.log`. Bilder unter `godot/.artifacts/round_tools_native/`: Menü und Dialog je bei 960×864 und 640×576. Kleine Menü-/Dialogansicht tatsächlich durch KI betrachtet: Beschriftung, Dropdown und Aktionen lesbar, keine abgeschnittenen Controls erkannt. Dies ist keine menschliche Maus-/Tastaturprüfung.
- **Beenden:** `--headless --path godot --script res://tests/test_quit.gd`, `QUIT_PASS`, Exit 0, `.artifacts/round_tools_quit.log`. Shift+Tab von Spielen erreicht weiterhin Beenden.

Erster Gesamtlauf: 424 erfolgreiche Fälle und eine veraltete Assertion zur exakten Hauptmenübuttonliste. Der normale Fünferumfang wird jetzt nach Ausblenden ausschliesslich des Testbuttons weiterhin unverändert geprüft; anschliessend 425/0. Ein erster Patch-/Bildleseversuch verwendete unpassende Prüfzeile beziehungsweise falschen Ausgabeordner; korrigiert, kein daraus abgeleiteter Produktfehler. Noch nicht durchgeführt: echte menschliche Bedienung, Abschaltung/Entfernung als ausführbarer Releasezustand, andere DPI/Geräte oder Exporte. Keine Commit-/Push-/Merge-Aktion. Historische Gegner-/Testnachweise darunter bleiben erhalten.

## Gegner für Runden 6–9 und 11 – 27.10.2026

ADV-01/ADV-02: Frostgeist, Laserwächter, Teleportgeist, Netzspinne und Giftpilz plus 30 neue kosmetische Weltvarianten. Umsetzung und technische Prüfung durch KI (Codex); menschliche Spielgefühl-/Balancingprüfung **ADV-03 bleibt offen**. Der vorherige Stand der Gegner 1–5 war freigegeben; diese Rückmeldung wird nicht als Abnahme der neuen Gegner gewertet. Verhalten und zentrale Parameter: [ENEMIES.md](ENEMIES.md).

### Tatsächlich ausgeführte Abschlussprüfungen

| Prüfung | Ergebnis und Umfang |
|---|---|
| Vollständige Godot-Regression | **420 bestanden, 0 fehlgeschlagen, Exit 0**; 375 bisherige plus 26 neue reine Simulationen und 19 neue Controller-/Appfälle. Finales Log `.artifacts/advanced_suite_release.log`. |
| Neue gezielte Suiten | **45/0, Exit 0**, `.artifacts/advanced_enemy_focused.log`, ohne Skript-/Laufzeitfehler. Vor der letzten Hitchkorrektur vollständiger Zwischenlauf 419/0; dieser wird nicht als finaler Stand ausgegeben. |
| Native Ausgabe | **1124 Kontrollen, 0 Fehler, Exit 0, stderr leer**, darunter 360 echte Alpha-Silhouettenproben, 600 Randgeometrieproben und 79 PNGs. `.artifacts/advanced_visual_confirmed_stdout.log`, `advanced_visual_confirmed_stderr.log`, `advanced_visual_confirmed_exit.txt`; Bilder `.artifacts/advanced_native_final/`. |
| Editorimport | `--headless --path godot --editor --quit`, Exit 0, keine Skriptfehler; `.artifacts/advanced_editor_import.log`. Neue acht Skript-UIDs erzeugt. Automatisch normalisierte Zeilenenden von zwölf bestehenden Importmetadateien anschliessend anhand der vorherigen SHA-256-Werte bytegenau wiederhergestellt, keine Assetänderung. |
| Hauptszene | `--headless --path godot --quit-after 5`, Exit 0 ohne Fehlerdiagnosen; `.artifacts/advanced_main_release.log`. |
| Separater Beenden-Test | `--headless --path godot --script res://tests/test_quit.gd`, `QUIT_PASS`, Exit 0; `.artifacts/advanced_quit.log`. |

Alle Enginebefehle verwenden `.tools/godot/Godot_v4.7.2-stable_win64_console.exe`. Die Logs wurden mit absolutem `--log-file` in `.artifacts` geschrieben. Wiederholbarer Hauptbefehl im Repository-Ordner:

```powershell
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/run_tests.gd
```

Die vollständige Suite enthält erwartete SQLite-/ConfigFile-Diagnosen aus absichtlich ungültigen Testdateien. Abschlusslog zusätzlich auf unerwartete `SCRIPT ERROR`, Parserfehler und `FAILED` geprüft; keine gefunden. Neue Appprüfungen verwenden ausschliesslich isolierte SQLite-/Einstellungsdateien, keine persönlichen Highscores als Testfixture.

Neue Simulationen prüfen sichere Spawns inklusive vollem Körper, freiem Apfel und vorausliegenden Feldern, belegte Warnziele, lange Schlangen ohne Ausweg, ungültige Deltas, Snapshotkopien, Grenzen/Reservierungen und neue Rundenzuordnung. Frost-/Netzfelder warnen, aktivieren, laufen aus und bleiben zahlenmässig begrenzt. Mobile Schritte bleiben kardinal und angekündigt. Laser verwenden exakt eine Reihe beziehungsweise Spalte; Warnung ausserhalb des Körpers ist ungefährlich, aktive Fläche trifft auch Körpersegmente und verschwindet wieder. Teleportziele bleiben bis zum Wechsel markiert und werden vor Ankunft erneut geprüft. Gift kündigt mehrere Ringe einzeln an, aktiviert nur angekündigte Zellen, löst sich auf und beginnt später einen neuen Zyklus. Alle 30 neuen Weltvarianten besitzen eigene Designs.

Neue Appfälle prüfen alle drei Frost-Geschwindigkeiten, Ende während eines Frames mit erhaltenem Schrittfortschritt, Nichtstapeln/erneuten Eintritt und den unten beschriebenen Hitchfall. Netzsperre leert die Queue, ignoriert synthetische native Tastendrücke, spielt nach Ablauf keine alten Tasten ab und entfällt bei erzwungenem Wand-/Körper-/Gefahrenkontakt. Pause friert alle neuen Typen inklusive aktiver Laser, Teleportwarnung, Felder und Statuszeiten ein. Tod, Abschluss, Neustart und Hauptmenü bereinigen vollständig. Neue Runden behalten das Wallet; Äpfel zählen und wachsen weiterhin genau einmal. Klassische Highscores bleiben von Roguelike-Tod/Save-Aufrufen unberührt. Nach Moduswechsel funktionieren klassisches Tempo, Eingaben und Sammlung. Alle fünf Typen × sechs Hintergründe behalten identische Snapshots und Kollisionen.

### Native Bildprüfung und Grenzen

Windows x64, Godot 4.7.2, OpenGL 3.3 Compatibility, NVIDIA GeForce RTX 3060 Laptop GPU. Ignorierter Helfer `.artifacts/advanced_visual_qa.gd`; echte Hauptszene im versteckten SubViewport mit isolierten Datenpfaden und ausgeschalteten automatischen Ticks. Bilder verwenden ausdrücklich gesetzte Darstellungsfixtures, keine behauptete natürlich erspielte Situation. Der Helper zeigt für jeden Typ die richtige Roguelike-Runde und 40 s. Er trennt nur für diese Offscreenaufnahmen das Fokusverlustsignal ab, damit keine fremde Fensterfokusänderung die Bilder mit einem Menü verdeckt; die Produkt-Pause bleibt unverändert.

360 transparente Körperaufnahmen prüfen tatsächliche Pixelgrenzen für 30 Designs × vier Ausrichtungen × drei Animationszeiten. 600 Geometriekontexte prüfen dieselben Typen/Welten/Ausrichtungen an fünf Innen-/Randpositionen. Die 79 Bilder umfassen 30 Körperansichten, 48 Effekt-/Warn-/Angriffsbilder und eine 640 × 576-Mindestansicht; übrige Aufnahmen 960 × 864. Frost-Verblassen, Netze, Giftwarnung/aktive Wolke, Laser beider Achsen und Teleportmarkierung enthalten. Auch der Pilzkörper während `spreading` bleibt sichtbar. Kein Clipping in den geprüften Konturen.

Die [Übersicht aller 30 neuen Varianten](../docs/enemies/advanced-overview.png) wurde aus den finalen nativen Aufnahmen erstellt. Root betrachtete alle 30 sowie finale aktive Vertikallaser-, Teleport-, Netz- und Mindestansicht; zusätzlich Frost-Verblassen und Giftwarnung/-aktiv aus der vorherigen identischen Effektgeometrie. Der Darstellungsagent betrachtete ebenfalls Übersicht und ausgewählte finale Effektbilder. Keine blockierenden Überlagerungen oder fehlenden Körper erkannt. Standbilder/Pixelprüfungen ersetzen keine menschliche Wahrnehmung während Bewegung.

### Gefundener Produktfehler und Zwischenversuche

Lesende Review plus echte Hauptszenenprobe fand einen Frost-Hitchfall: `elapsed = base_step - 0.001`, Frostkontakt kurz nach Framebeginn, `advance(10.0)`. Die Ein-Schritt-Grenze verhinderte mehrere Bewegungen im selben Frame, liess aber mehr als ein verkürztes Frostintervall im Akkumulator stehen; `advance(0.001)` bewegte sofort erneut. Der Controller verwirft jetzt ganze unterdrückte Schritte und behält nur den Intervallrest. Neue Regression prüft genau eine Bewegung, vollständige zehn Sekunden Rundenzeit und keinen gebankten Folgeschritt; gezielt und anschliessend in 420/0 erfolgreich. Separate Grenzprobe bestätigt Frostablauf 10 µs vor, exakt auf und 10 µs nach einer Snake-Schrittgrenze.

Weitere Korrekturen betrafen Prüfhelfer: erster Gesamtlauf 374 bestandene Fälle und zwei veraltete Kataloggrössen-Assertions; bisherige 30 Designs nun weiter separat geprüft, neue 30 zusätzlich. Frühe fokussierte Läufe scheiterten an Sandbox-AppDatarechten, relativem Logpfad, untypisierten Testarrays, falscher Dictionaryannahme für eine Geometrieliste und fehlendem Effektfeld in einem alten Snapshot. Ein Zellarrayvergleich verlangte unbegründet Reihenfolge statt gleicher Zellmenge. Diese Zwischenstände gelten nicht als erfolgreiche Tests; Abschlusslogs zusätzlich auf Laufzeitfehler geprüft.

Native Helfer: unpassender Direktstart eines Node2D-Skripts beendet; Windows-Zertifikatsspeicherhinweis im eingeschränkten Prozess, falsch gequoteter Logpfad, ein PNG-Schreibfehler während paralleler Kontaktbogenerstellung und ein vorzeitig beendeter Prozess ohne Abschlussmarker. Eine Dateisperre beziehungsweise die Ursache des Prozessendes sind nicht abschliessend belegt. Final in neuem Ausgabeordner ohne gleichzeitiges Bildlesen vollständig erfolgreich; keine Nutzerprozesse beendet und keine globalen Systemeinstellungen geändert.

### Statische Prüfung und offene manuelle Tests

152 geschützte bestehende Dateien bytegleich zur Aufgabenbasis, darunter erste fünf Gegnerklassen und gemeinsame alte Basis, klassische Regeln/Queue, Input, Rundenplan/Wallet, Skins/Welten/Assets, Speicherung und Pygame. Alle alten Balancewerte unverändert. Historischer Journaltext erhalten; 14 Dokumente und lokale Links, 73 eindeutige TODO-IDs (historische zurückgestellte Vorschläge getrennt) sowie 53 eigene GDScripts mit eindeutigen UIDs geprüft; `git diff --check` erfolgreich. Branch `feature/enemies-rounds-6-11`; keine Commits, Pushes, Merges oder externen Änderungen.

ADV-03: neue Runden in Echtzeit auf Einfach/Normal/Schwer spielen, Reaktionszeiten, lange Schlangen, tatsächliches Frosttempo und Netzsteuerung beurteilen. Alle sechs Welten mit eigenen Skins, kleiner/maximierter Ansicht und eigener DPI testen. Die Sicherheitsprüfung sucht nur sechs Schritte weit mit begrenztem Aufwand; sie garantiert keine ganze verbleibende Runde oder jede spätere Eingabe. Checkliste in [ENEMIES.md](ENEMIES.md). Keine neue menschliche Abnahme, kein vollständiger 12:20-Minuten-Echtzeitdurchlauf, Export, zweites Gerät, andere Plattform, Leistungsbenchmark oder erneuter Pygame-Test in diesem Auftrag behauptet.

## Grössere und schwierigere Gegner – 26.10.2026

Folgeauftrag BAL-01/BAL-02: 35 % grössere Figuren, 50 % höheres mobiles Tempo, häufigere Minen-/Bombenzyklen, Käferkurven, vorausschauender Verfolger und neun Bombenfelder. Die positive Nutzerrückmeldung zum vorherigen Stand nennt funktionierende, aber zu einfache Gegner. Anschliessend bestätigt «push commit and merge» gemäss AGENTS die allgemeine Prüfung/Zufriedenheit mit dem neuen Stand; BAL-03 ist damit für diese Freigabe abgeschlossen. Bestimmte prüfende Personen, Methoden, Geräte oder Dauer wurden nicht genannt. Nachfolgende technische Nachweise bleiben unverändert; vorgeschlagene Detailprüfungen sind keine Behauptung ihrer Durchführung. Parameter/Bedienung: [ENEMIES.md](ENEMIES.md).

### Tatsächlich ausgeführte Prüfungen

- **Vollständige Regression: 375 bestanden, 0 fehlgeschlagen, Exit 0.** Befehl `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd`, final mit absolutem `--log-file` nach `.artifacts/balance_suite_final.log`; Exitnachweis `balance_suite_final_exit.txt`. Davon 296 bestehende Fälle, 45 reine Gegner-/Katalogfälle und 34 Gegner-Appfälle. Absichtlich ungültige SQLite-/ConfigFile-Fixtures erzeugen erwartete Diagnosen; keine unerwarteten Skriptfehler im Abschlusslauf.
- **11 neue reine Balancingfälle:** Tatsächlich ausgeführte Schritt- und Zyklusfrequenzen gegenüber den alten Intervallen gemessen, 40–60 % höhere Frequenz bestätigt. Spawnwarnung mindestens eine Sekunde, mobile Ziele mindestens 0,45 s und jeweils während des ganzen tatsächlichen Intervalls stabil. Käferkurve nach drei gelungenen Schritten, Verfolgervorausschau mit Randbegrenzung, kein Austausch eines bereits angekündigten Schritts und Warten bei nachträglicher Körperblockierung. Zweite Bombenarmfelder tödlich, dritte Felder und Diagonalen harmlos. Gezielter Lauf zuvor 45/45, `enemy_balance_pure.log`.
- **Drei neue Appfälle:** 600 Geometriekontexte (fünf Typen × sechs Welten × vier Ausrichtungen × fünf Innen-/Randpositionen), echte Skalierung 1,35 und unveränderte Rasterrechtecke. Dekorative Nachbarüberhänge bleiben harmlos; neun gezeichnete Explosionszellen entsprechen exakt der vorherigen Warnung. Bestehende Pause-, Todes-, Frist-, Neustart-, Classic- und Apfelprüfungen erhalten. Gezielter Lauf 34/34, `enemy_balance_app_final.log`; Gesamtsuite nach der unten genannten Konturkorrektur erneut erfolgreich.
- **Native Pixelprüfung: 360 Fälle, 0 Fehler, Exit 0.** `.artifacts/balance_pixel_probe.gd` zeichnet ausschliesslich den tatsächlichen Körper in einem transparenten 96 × 96 SubViewport. Alle 30 Designs, vier kardinale Ausrichtungen und drei Animationszeiten einschliesslich beider Bein-/Tentakelextreme. Tatsächliches Alpha-Pixelrechteck gegen deklarierte Körperkontur mit separater Halb-Pixel-Rundung geprüft. Finaler Nachweis `balance_pixel_final.log`; keine Aussage über andere GPUs/Plattformen oder alle denkbaren Zwischenzeiten.
- **Native Hauptszene: 697 Kontrollen, 50 Bilder, 30 Kombinationen, zwei Grössen, Exit 0/stderr leer.** `.artifacts/balance_native_qa.gd`, Windows/Godot 4.7.2/OpenGL 3.3/RTX 3060 Laptop. Moduswahl/Start mit synthetischen nativen Klicks, alle sechs Welten bei 960 × 864, kleines Spiel/Pause/Fortsetzen/Abschluss bei 640 × 576. Unverändertes Raster, 35-%-Skalierung, Konturgrenzen, neun Warn-/Gefahrenfelder, sechs dringliche Countdowns/Explosionen, Schlussframechronologie, Bereinigung, Runden 6–20 ohne Gegner und anschliessender klassischer Apfel geprüft. Eigene SQLite-/ConfigFile-Pfade; deklarierte Posen dienen dem Grafikvergleich. Nachweise `balance_native_final_stdout.log`, `balance_native_final_stderr.log`, `balance_native_final_exit.txt`; Bilder in `.artifacts/balance_native/`.

Die aktualisierte [Übersicht aller 30 Varianten](../docs/enemies/overview.png) enthält vergrösserte Ausschnitte der tatsächlichen neuen Ausgabe. Root betrachtete alle 30, die vollständige Vulkanexplosion und die kleine Unterwasser-Countdownansicht. Unabhängige KI betrachtete zusätzlich alle 30 und 14 Einzelbilder (sechs dringliche Countdowns, sechs Explosionen, Minenwarnung und Minimumansicht). Kein blockierendes Clipping oder verdeckter Trefferrahmen erkannt; Warnungen und grössere Zahl erkennbar. Pixel-/Bildprüfung ersetzt keine Beurteilung während echter Bewegung.

Statischer Abschlussabgleich: **154 geschützte Dateien bytegleich zur neuen Schutzbasis**, einschliesslich Controller, RoundSchedule, Core/Input/Wallet, bestehender Skins/Welten/Assets, Speicherverwaltung, Pygame und persönlicher Daten. Alter Journaltext erhalten; 14 Dokumente, 91 lokale Links, 69 eindeutige TODO-IDs mit Pflichtfeldern/Status sowie 45 eigene GDScript-Dateien und eindeutige UIDs geprüft. `git diff --check` erfolgreich; HEAD unverändert, Index leer, keine Löschungen oder Git-Veröffentlichung.

### Gefundene Probleme und Korrekturen

Die erste native Körpermessung fand **268 von 360** Konturgrenzen zu knapp: scharfe Verbindungen der Polygonumrandung ragen weiter heraus als die zunächst angenommene halbe Strichbreite. Beispiel Seeigel: bis sechs logische Pixel dekorativer Überhang bei echter 1,35-Skalierung. Die erste Metadatenprüfung allein erkannte dies nicht. Alle 30 Grenzen aus nativen Messungen und analytischen Grenzen mit zusätzlicher Rasterreserve korrigiert; Rand-Clamp nutzt diese Werte. Formen, Skalierung und Trefferzellen blieben gleich. Danach 360/0 Pixelprüfung, 375/0 Gesamtsuite und 697 native Kontrollen erfolgreich. Fehlversuche `balance_pixel.log` und `balance_pixel_measured.log` erhalten.

Nur Prüfhelfer betroffen: erster neuer Appfixture enthielt eine untypisierte Arraykombination; explizit `Array[Vector2i]` verwendet und sauber wiederholt. Ein relativer `--log-file ../.artifacts/...` wurde von Godot als ungültiger Benutzerpfad behandelt; abschliessend absolute Logpfade beziehungsweise umgeleitete Standardausgabe benutzt. Erster nativer Funktionslauf 637 Kontrollen erfolgreich, aber wegen dieser Logpfad-Diagnose nicht als sauberer Schlusslauf gezählt. Lokales Übersichts-Skript im eingeschränkten Prozess zunächst durch die Ausführungsrichtlinie blockiert; anschliessend mit bewilligtem Werkzeugzugriff erfolgreich ausgeführt. Keine globale Richtlinie verändert, keine Nutzerprozesse beendet.

### Grenzen und nächste Schritte

Manuell BAL-03: erste fünf Runden in Echtzeit spielen, insbesondere 1,1-s-Spawnwarnung, schnelle Käferkurven, Verfolgervorausschau, neunteilige Explosion und Konkurrenz durch den Dieb. Auf Einfach/Normal/Schwer, mit längerer Schlange und eigenen Fenster-/DPI-Einstellungen beurteilen. Kleine Zahlen und dekorative Spitzen gegenüber der verbindlichen markierten Trefferzelle prüfen. Keine neue menschliche Abnahme, kein vollständiger 12:20-Minuten-Echtzeitdurchlauf, Editor-F5, Leistungsbenchmark, Export, zweites Gerät oder Pygame-Test in diesem Auftrag behauptet. Kein Commit/Push/Merge.

## Kürzere Runden und fünf Gegner – 26.10.2026

Aktueller Auftrag: 20/40/60-Sekunden-Runden, genau ein eigener Gegner für Runde 1–5 und 30 kosmetische Varianten auf den sechs bestehenden Welten. Keine Gegner/Bosse in Runde 6–20. Umsetzung, technische Prüfung und Bildprüfung durch KI (Codex); neue menschliche Balancingbeurteilung ENEMY-04 offen. Architektur, Parameter und manuelle Checkliste: [ENEMIES.md](ENEMIES.md).

### Abschliessende automatische Tests

Tatsächlich ausgeführt: `.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd`. Nach dem unten beschriebenen Chronologiefix **361 bestanden, 0 fehlgeschlagen, Exit 0**, Log `.artifacts/enemies_suite_after_chronology.log`. Zuvor kompletter erster Stand 357/0 in `enemies_suite_final.log`; dieser deckte die später ergänzten vier Grenzfälle noch nicht ab. Separater `res://tests/test_quit.gd`: `QUIT_PASS`, Exit 0, `enemies_quit.log`. Isolierte Dateipfade; persönliche Daten nicht als Fixtures verwendet. SQL-/ConfigFile-Diagnosen des Runners stammen aus absichtlich ungültigen Testdateien, keine unerwarteten Skriptfehler im erfolgreichen Abschlusslauf.

| Suite | Bestandene Fälle |
|---|---:|
| Regeln | 28 |
| SQLite | 19 |
| Preferences | 27 |
| Hintergründe | 29 |
| Bestehende App | 43 |
| Darstellung/Animationen | 29 |
| Umgebung | 5 |
| Rasterlayout | 8 |
| Themenskins | 21 |
| RoundManager | 32 |
| Roguelike-App | 31 |
| Banner-Moduswahl | 24 |
| Neue reine Gegner-/Katalogtests | 34 |
| Neue Gegnerintegration | 31 |
| **Gesamt** | **361** |

Neue reine Tests: Seed-Reproduzierbarkeit, genau fünf Rundenzuordnungen, sichere Spawns/erneute Aktivierungsprüfung, volle/lange Schlange, Warnung vor Gefahr, Minenwechsel, langsame kardinale Bewegungen, Randumkehr und angekündigte Verfolgung. Bombencountdown/-dringlichkeit/-kreuz stimmen mit zentralen Parametern überein. Dieb bleibt harmlos und meldet eine Sammlung nur einmal, ohne Regeln zu verändern. Alle Simulationen innerhalb des Bretts, 30 vollständige Designs/Paletten/Fallback und sichere Katalogkopien.

Neue App-Tests: reale Hauptszene mit eigenem SQLite/ConfigFile; richtige Runden, kein Gegner ab 6, Pause in Warnung/Countdown/Explosion, Tod über vorhandene Animation, Bereinigung bei Tod/Abschluss/Main/Neustart, erhaltenes Guthaben und leere neue Runde. Echte Spieleräpfel zählen einmal; Diebstahl erzeugt freie Nahrung ohne Punkte/Wachstum/Guthaben. Nahezu volles Brett mit blockiertem letztem Nahrungsfeld wartet und stellt Nahrung nach Freigabe wieder her, ohne falschen Sieg. Gegnertreffer auch zwischen Snake-Schritten, Klassisch und Highscores bleiben erhalten. Weltwechsel verändert keinen Director, identische Transformation und exakt gezeichnete Kollisionszellen in allen Welten. Vorhandene Zeit-Erwartungen gezielt auf 20/40/60 angepasst.

### Native Darstellung und Bedienung

`.artifacts/enemies_native_qa.gd` führt die echte Hauptszene in einem versteckten nativen SubViewport aus. Erster Lauf: **476 Kontrollen, 46 Bilder, alle 30 Gegner-/Weltpaare**, Exit 0/stderr leer, Windows/Godot 4.7.2/OpenGL 3.3/RTX 3060 Laptop. Modus per synthetischem Banner-/Karten-/Play-Klick gestartet. Native Ansichten prüfen gemeinsame unveränderte Rasterlinien/Zellgrösse, Themewechsel ohne Mechanikänderung, gezeichnete Gefahren gleich den Kollisionszellen, sechs vollständige Bombenkreuze und dringliche Countdownansichten. Pause/Resume und bereinigter Abschluss bei 640 × 576; alle Designs bei 960 × 864. Runde 6–20 ohne Gegner und anschliessender klassischer Start/Apfel geprüft.

Für die 30 vergleichbaren Stilaufnahmen stehen die Gegner bewusst auf derselben expliziten Darstellungsfixture und die Animation bei derselben Snapshot-Zeit. Sie sind keine Behauptung einer natürlich gespielten Runde; Bewegung/Angriffe sind separat automatisch geprüft. Die native Übersicht `docs/enemies/overview.png` (1328 × 1070) setzt vergrösserte Originalausschnitte zusammen; keine neue Spieltextur oder Bildgenerierung.

Root betrachtete die Übersicht mit allen 30 Stilen sowie kleinen Countdown und Vulkanexplosion einzeln. Unabhängige KI prüfte die gesamte Übersicht und alle 16 Zusatzbilder einzeln: sechs dringliche Bomben, sechs Explosionen, Minen-Spawnwarnung sowie kleines Spiel/Pause/Abschluss. Keine blockierende Überlappung/Clipping erkannt; rot gerahmte Gefahren, gelbe Vorwarnung und türkis markierter Dieb unterscheidbar. Mindestgrössen passen; kleine Countdownziffern/Motivdetails und Wahrnehmung während Bewegung bleiben menschlich zu beurteilen. Keine quantitative Kontrast- oder FPS-Messung aus den Bildern abgeleitet.

Nach dem Chronologiefix den nativen Hauptszenenlauf wiederholt und um die vier Schlussframefälle erweitert: **499 Kontrollen, 50 Bilder, 30 Kombinationen, zwei Grössen**, Exit 0/stderr leer. Dieser Lauf meldet **Intel UHD Graphics / OpenGL 3.3** als Adapter; der erste meldete RTX 3060 Laptop. Keine Ursache für die Adapterwahl behauptet. Beide gezeigten Variantenreihen verwenden denselben unveränderten Gegnerrenderer. Auch im nativen Controller gewinnt jetzt ein früherer Bomben-/Verfolgertreffer beziehungsweise bestehender Minenkontakt; bei Gleichstand die Deadline. Restzeiten und bereinigte Gefahr geprüft. Finale Logs `enemies_native_stdout.log`, `enemies_native_stderr.log`, Exit-Datei null; erster Marker in `enemies_native_before_chronology_stdout.log` erhalten. Darstellungsübersicht danach aus finalen Aufnahmen aktualisiert.

Die anschliessende Sichtprüfung der aktualisierten Übersicht fand drei vom Pausenmenü verdeckte Verfolgerbilder: Ein echter Fokusverlust konnte die versteckte Aufnahme-Scene pausieren. Die vorherige reine Geometrieprüfung erkannte diese Überlagerung nicht. Nur den Aufnahmehelfer korrigiert: echte OS-Fokusereignisse für die Offscreen-Fixture abgetrennt, vor jeder Stilaufnahme zusätzlich `screen == playing` geprüft. Die Produkt-Pause/Fokusfunktion bleibt unverändert und ist separat getestet. Alle 30 Stilvergleiche neu aufgenommen: **357 Aufnahme-Kontrollen, 31 Bilder inklusive Spawnwarnung**, `ENEMIES_RECAPTURE_PASS`, Exit 0/stderr leer, RTX 3060 Laptop. Korrigierte Übersicht aus diesen Aufnahmen erstellt; die 50 unterschiedlichen Prüfungsbilder enthalten nun die aktualisierten Stilbilder. Keine erneuten Spielcodeänderungen oder daraus abgeleiteten Leistungsmessungen. Nachweise `enemies_recapture_stdout.log`, `enemies_recapture_stderr.log` und `enemies_recapture_exit.txt`.

### Gefundene Fehler, Korrekturen und Vorbereitungsprobleme

Eine unabhängige lesende Review fand nach dem ersten grünen Gesamtlauf einen echten Ereignisreihenfolgefehler: Der Controller konnte zuerst die ganze Frame-Zeit dem Rundentimer geben und einen früheren Bomben-/Verfolgertreffer im selben Schlussframe überspringen. Repro: Bombencountdown 0,001 s, Rundenrest 0,005 s, `advance(0.01)`; fälschlich Abschluss statt früherem Tod. Auch bestehender Minenkontakt konnte verloren gehen. Vier neue Regressionen zunächst ausgeführt: **1/4 bestanden**, acht fehlgeschlagene Assertions über drei Fälle (`enemy_chronology_before.log`).

Der Controller prüft jetzt bestehenden Kontakt vor jedem Zeitverbrauch und zerlegt aktive Zeit an Gegnerphasen-/Bewegungsgrenzen und der Rundendeadline. Frühere tödliche Ereignisse stoppen exakt, ein wirklicher Gleichstand mit Ablauf beendet die Runde. Danach **4/4 Regressionen**, **31/31 Gegnerintegration**, anschliessend **361/0 Gesamtsuite**, jeweils Exit 0 (`enemy_chronology_after.log`, `enemy_app_chronology_after.log`). Die vorhandene Ein-Schritt-pro-Frame-Begrenzung bleibt; lange Frames überspringen keine kompletten Warn-/Angriffsketten.

Ein früher neuer Integrationstest wartete direkt bei `Timer.timeout` auf Game Over, bevor der Tween-Callback verarbeitet war. Zwei anschliessende Prozessframes im Test wie im bisherigen Helper beheben den Prüfungsfehler; dafür keine Produktänderung. Erste Parser-/UID-Helfer hatten Sandbox-Log-/Zertifikatsdiagnosen oder einen falschen eigenen Skriptpfad; finale berechtigte Parser-/Smoke-Läufe erfolgreich. Kein Editorimport oder Beenden bestehender Nutzerprozesse.

Zu Beginn fehlte `.git/index`: Git meldete alle vorhandenen Dateien als gelöschte/ungetrackte Paare. Alle **141 HEAD-Dateiinhalte** mit Git-Filtern/Zeilenenden gegen HEAD geprüft, keine Abweichung. Ausschliesslich Index per `read-tree HEAD` wieder aufgebaut und lokalen Branch `feature/enemies-rounds-1-5` angelegt; keine Arbeitsdatei überschrieben und kein Commit, Push oder Merge. Ursache des fehlenden Index nicht belegt.

### Manuelle Grenzen

Die sieben Schritte in ENEMIES.md bleiben als echte Spiel-/Balancingprüfung offen: Runden 1–5 selbst mit Warnungen und mehreren Schwierigkeitsgraden spielen, lange Schlangen, Sichtbarkeit kleiner Countdownzahlen/Bewegungsabsichten und Reaktionszeiten beurteilen. Eigene DPI-/Monitore und Fensteränderungen, reguläres Editor-F5 und vollständiger **12:20-Minuten**-Durchlauf nicht aus beschleunigten Fixtures ableiten. Noch keine menschliche Prüfung dieser neuen Gegner gemeldet.

Keine neuen Pygame-Tests, Exporte, anderen Plattformen oder Leistungsbenchmarks. Ein zusätzlicher Zeichen-Node, ein Gegnerobjekt und kleine feste Feldlisten; keine Aussage über konstante 60 FPS oder subjektive Balance. Bestehende Grafiken, Skins, Input-Queue, Kernregeln und Datenverwaltung wurden nicht verändert. Nutzerprozesse und persönliche Daten bleiben unangetastet.

Abschlussabgleich: **109 geschützte Dateien byteweise unverändert**, einschliesslich ursprünglicher Regeln/Queue, Skins-/Brett-/Weltrenderer, Assets/Importdateien, Speicherverwaltung, Pygame und tatsächlicher persönlicher Daten. Vollständiger bisheriger Journaltext erhalten. **14 Dokumente, 89 lokale Links, 66 eindeutige TODO-IDs** samt Pflichtfeldern/Status und **45 eigene GDScript-Dateien mit eindeutigen UIDs** geprüft; `git diff --check` erfolgreich. Branch `feature/enemies-rounds-1-5`, HEAD unverändert `2b7b3f0`, Index leer. Kein Commit, Push oder Merge.

## Banner-Moduswahl und Apfel-Icons – 26.10.2026

Kleiner Folgeauftrag nach dem Rundensystem: gesamtes SNAKE-Banner öffnet eine Auswahl der zwei bestehenden Modi, Auswahl wird markiert und in derselben `appearance.cfg` gespeichert; Play startet sie. Roter Apfel und goldene Apfelmünze kennzeichnen Sammlung/Guthaben in HUD und Ergebnisansichten. Keine Änderung an Kernregeln, Eingabe-Queue, Rundenzeiten, Zählung, Skins, Welten oder Animationen. Technische Durchführung durch KI (Codex), keine neue menschliche Abnahme behauptet.

**Automatisch tatsächlich ausgeführt:** zunächst drei betroffene Suites isoliert **98/0** (24 neue Modus-/Persistenzfälle, bestehende App 43, Roguelike-App 31), danach vollständiger bekannter Headless-Befehl `res://tests/run_tests.gd`: **296 bestanden, 0 fehlgeschlagen, Exit 0**. Separater `res://tests/test_quit.gd`: `QUIT_PASS`, Exit 0. Logs `.artifacts/mode_selection_affected_first.log`, `.artifacts/banner_suite_final.log`, `.artifacts/banner_quit.log`. Die erwarteten SQL-/ConfigFile-Diagnosen stammen aus absichtlich beschädigten Fixtures; keine unerwarteten Skriptfehler.

`test_mode_selection.gd` prüft echte ConfigFiles und Szenen: Legacy-/fehlende Dateien bleiben beim Laden unverändert, beide Werte werden von frischen Instanzen geladen, ungültige Typen/IDs abgewiesen, defekte Daten nicht überschrieben. Auswahlspeicherung erhält Designs/unbekannte Schlüssel, Designänderungen erhalten den Modus. Speicherfehler lassen eine sichtbare Sitzungsauswahl zu. Native synthetische Maus-/Tastaturwege wählen und starten beide Modi, Back/ESC und Settings erhalten die Auswahl, veraltete Aktionen wirken nicht. Auswahl allein startet weder Schlange noch Timer und ändert keine Highscores. Gemeinsame 22-Pixel-Icons unterscheiden Typen und fangen keine Eingaben ab. Die 31 bisherigen Rundentests sind mit dem neuen Auswahlweg erhalten; bestehende App-Tests erwarten statt direktem Roguelike-Button das Banner.

**Nativ tatsächlich ausgeführt:** `.artifacts/banner_native_qa.gd`, versteckter echter Hauptszenen-SubViewport, Windows x64/Godot 4.7.2/OpenGL 3.3/RTX 3060 Laptop. **180 Kontrollen**, **21 Bilder**, bei **640 × 576, 880 × 792, 960 × 864**, Exit 0/stderr leer. Je Grösse alle vier Banner-Ecken mit Innenabstand sowie Titel-/Schlangenbereich synthetisch angeklickt: Auswahl öffnet sich, der ausgewählte Modus erhält Fokus. Hover, beide Markierungen und zurückkehrende Hauptansicht, tatsächlicher Start beider Modi, ein Apfel mit unveränderter Zählung, HUD-/Abschlussicons und erhaltene isolierte Bestleistung 17 geprüft. Root betrachtete Mindest-HUD/-Abschluss und grosse Haupt-/Auswahlansicht einzeln. Unabhängige KI prüfte alle 21 Bilder in drei Kontaktbögen, sechs wichtige Ansichten zusätzlich einzeln: keine blockierenden Überläufe, Icons unterscheidbar/ausgerichtet, Hover dezent und Auswahl klar markiert. Standbilder belegen keine menschliche Wahrnehmung oder Animationsflüssigkeit. Bilder/Logs nur im ignorierten `.artifacts/banner_*`.

**Speicherung in zweitem Prozess:** derselbe native Helfer mit `-- --reload` lädt die zuvor geschriebene isolierte Moduswahl und startet über Play eine neue Runde 1 mit 30 Sekunden. `BANNER_RELOAD_PASS checks=5 images=1`, Exit 0/stderr leer. Es wird kein Guthaben oder laufender Run fortgesetzt. Persönliche Dateien wurden nicht als Fixtures verwendet.

Abschlussabgleich erfolgreich: **105 eindeutige geschützte Dateien** byteweise unverändert gegenüber dem Beginn dieses Folgeauftrags, einschliesslich persönlicher Dateien, Pygame, bestehender Grafiken/Renderer, Regeln/Queue und sämtlicher Rundenmodule. Bereits vorhandene uncommittete Rundensystem-Arbeit und gesamter vorheriger Journaltext erhalten. **13 Dokumente, 78 lokale Links, 61 eindeutige TODO-IDs** mit Pflichtfeldern/Status sowie **33 eigene GDScript-Dateien/eindeutige UIDs** geprüft; `git diff --check` erfolgreich. Gleicher Branch `feature/roguelike-rounds`, HEAD unverändert `4a24b5f`, Index leer. Ein früher UID-Helfer der UI-Arbeit hatte Logpfad-/Zertifikatssandboxdiagnosen; dies war kein Produkttest. Finaler Runner und native Prozesse erfolgreich wie oben.

Noch manuell: Banner mit echter Maus und Tastatur bedienen, beide Auswahlen/Starts und Speicherung nach regulärem Schliessen des Spiels ausprobieren, rote Äpfel/goldene Guthabenicons auf eigenem Monitor beurteilen. Editor-F5, andere Geräte/DPI und vollständiger Roguelike-Echtzeitdurchlauf bleiben offen; frühere Langzeit-/Grafikabnahmen werden nicht daraus abgeschlossen. Keine neuen Pygame-Tests, Exporte oder Leistungsbenchmarks. Kein Commit, Push oder Merge.

## Roguelike-Grundsystem mit 20 Runden – 26.10.2026

Umsetzung und technische Prüfung durch KI (Codex), Windows x64, Godot 4.7.2; native Aufnahmen mit OpenGL 3.3 auf RTX 3060 Laptop GPU. Noch keine menschliche Abnahme dieses neuen Modus. Klassisches Snake, Skins, Welten, Eingabe-Queue, Kollisionen und SQLite bleiben erhalten. Architektur und kurze manuelle Anleitung: [ROGUELIKE.md](ROGUELIKE.md).

### Abschliessende automatisierte Regression

Aus dem Repository-Verzeichnis in PowerShell tatsächlich ausgeführt:

```powershell
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/run_tests.gd
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/test_quit.gd
```

Gesamtsuite **272 bestanden, 0 fehlgeschlagen, Exit 0**, nach den letzten Timer-/Vollbrettkorrekturen ausgeführt; Log `.artifacts/rogue_suite_final.log`. Separater Quit-Test `QUIT_PASS`, Exit 0, `.artifacts/rogue_quit.log`. Die SQL-/ConfigFile-Diagnosen im Runner stammen aus absichtlichen Negativ-Fixtures; keine unerwarteten Skriptfehler im finalen Lauf. Isolierte Testdaten statt persönlicher Dateien.

| Suite | Bestandene Fälle |
|---|---:|
| Regeln | 28 |
| SQLite | 19 |
| Preferences | 27 |
| Hintergründe | 29 |
| Bestehende App-Integration | 43 |
| Darstellung/Animationen | 29 |
| Umgebung | 5 |
| Rasterlayout | 8 |
| Themenskins | 21 |
| Neuer RoundManager | 32 |
| Neue Roguelike-App-Integration | 31 |
| **Gesamt** | **272** |

`tests/test_round_manager.gd`: exakte Dauern aller Grenzen, Bossflags ausschliesslich 10/20, ungültige Rundennummern/Deltas, Pause/Fortsetzen, Timerstopp, mehrfach ausgeführte Aktionen, Guthaben und Neustart. Alle 20 Runden mit manueller Next-Aktion und ohne Runde 21. Zeitmessung mit 1/10/30/60/144/240 FPS sowie langen Deltas; echte Restzeiten bleiben aktiv, arithmetische Reste an der Deadline werden korrekt abgeschlossen.

`tests/test_roguelike_app.gd`: tatsächliche Hauptszene mit isolierter SQLite-/ConfigFile-Ablage, Modusauswahl, Eingaben, einmalige Apfelzählung und Wachstum, Queue, Pause/Fokusverlust, Tod und Callback, Neustart, alle Übergänge und Sieg. Prüft unverändertes Guthaben bei drei Startsegmenten, freie neue Nahrung, leere Queue/Effekte, kein automatisches Next und keinen Roguelike-Save in klassische Highscores. Der Timer zählt das ganze Delta, die bisherige Bewegungsbegrenzung bleibt bestehen; Kollision vor Ablauf gewinnt, bei genau gleicher Deadline endet die Runde. Bei vollem 480-Zellen-Brett bleiben Timer und Pause verwendbar, die Grafik zeigt alle endgültigen Zentren. Zwei Erwartungen im bestehenden App-Test ergänzen ausschliesslich den fünften Hauptmenü-Button; bestehende Testfälle bleiben erhalten.

### Native Oberfläche und integrierter Durchlauf

- `.artifacts/rogue_ui_qa.gd`: **300 Kontrollen**, drei Grössen **640 × 576, 880 × 792, 960 × 864**, **21 Bilder**, Exit 0, final stderr leer. Synthetische native Viewport-Maus-/Tastaturereignisse prüfen alle neuen Ansichten, Buttonbounds und bestehende Fokuswege. Je Grösse 40 HUD-Updates ohne neue Labels/Buttons, wachsenden Szenenbaum oder Fokusverlust. Bilder durch KI geprüft.
- `.artifacts/rogue_native_qa.gd`: tatsächliche Hauptszene im versteckten nativen SubViewport, **359 Kontrollen**, **30 Bilder**, Exit 0, stderr leer. Alle **66 bestehenden Skin-/Hintergrundpaare** mit erhaltenem Raster verwendet; sechs passende Themenpaare abgebildet. Alle 20 Runden mit je einem tatsächlich gefressenen Apfel, vollständigem vorgegebenem Restdelta und synthetischem Klick auf Next durchlaufen. Guthaben 20 beim Sieg, keine Runde 21, Reset/Queue/Timerstopp, Todesanimation, Game Over, neuer Run und danach klassischer Modus geprüft. Start-/Abschlussbilder an den Dauergrenzen, kleines HUD/Abschluss/Sieg, Pause und Timerwarnung aufgenommen. Nicht von jedem der 66 Paare ein eigenes Bild erzeugt.
- Alle 30 integrierten Bilder von unabhängiger KI in drei Kontaktbögen geprüft; 16 wichtige Aufnahmen zusätzlich einzeln. Root betrachtete unter anderem Mindest-HUD, Rundenabschluss, Runde 10, Game Over und kleinen Sieg. Keine blockierende Überlappung oder abgeschnittene Anzeige erkannt. Runde-19-Zahlen nach undeutlicher Tool-Darstellung nochmals als verlustfreie Originalausschnitte bestätigt. Standbilder belegen weder flüssige Wahrnehmung noch menschliche Abnahme.
- Kurze tatsächliche `_process`-Zeitprobe: **1,035957 s** gemessene Wandzeit gegenüber **1,050426 s** Timerverbrauch, etwa **14,5 ms** Unterschied innerhalb der gesetzten 0,13-s-Toleranz. Anschliessend 0,35 s Pause ohne Timeränderung und 0,5 s Fortsetzung mit Countdownfortschritt erfolgreich. Dies ist ein kurzer Frame-Takt-Nachweis, kein Langzeit- oder Performancebenchmark. Die 20 Runden wurden ansonsten mit synthetischen Deltas beschleunigt, nicht 1110 Sekunden in Echtzeit gespielt.

Finale Marker: `ROGUE_UI_NATIVE_PASS checks=300 dimensions=3 screenshots=21` und `ROGUE_NATIVE_PASS checks=359 images=30 cosmetic_pairs=66 rounds=20`. Logs/Bilder/Helfer liegen nur im ignorierten `.artifacts/rogue_*`; Fixtures ausschliesslich in eigenen Testpfaden. Nutzerprozesse wurden nicht beendet.

Statischer Abschlussabgleich: **69 von 71 geschützten Dateien byteweise identisch zum Ausgangsstand**, darunter Pygame, Kernregeln/Queue, Renderer, Assets/Importdateien, Projektdateien und bisherige Tests ausser den gezielt ergänzten Runner-/Menüerwartungen. Zwei persönliche Dateien ausserhalb des Repositorys (`highscores.sqlite3`, `appearance.cfg` im Godot-Benutzerordner) waren beim Abschluss verändert. Ihre Ursache ist nicht belegt; Testpfade auf isolierte Ablagen überprüft, keine persönlichen Inhalte ausgewertet oder zurückgesetzt. Beide gegen eine anschliessende reine Hashaufnahme unverändert. Vollständiger alter Journaltext erhalten; **13 Dokumente, 78 lokale Links, 59 eindeutige TODO-IDs mit Pflichtfeldern/Status, 31 eigene GDScript-Dateien mit eindeutigen UIDs** sowie `git diff --check` erfolgreich geprüft. Branch `feature/roguelike-rounds`, HEAD unverändert `4a24b5f`, Index leer. Kein Commit, Push oder Merge.

### Gefundene Fehler und Korrekturen

1. Ein exakter Restzeitschritt nach einem Apfel konnte durch die Aufteilung am nächsten Bewegungsschritt einen Rest von etwa **3,55 × 10⁻¹⁵ Sekunden** erzeugen. Der native Durchlauf blieb dann bei Runde 1 kurz auf RUNNING. Mit gezielten Manager- und App-Regressionen zunächst reproduziert; kompensierte Summation allein beseitigt bereits gerundete Eingangswerte nicht. `advance_time` klemmt nun Restwerte von höchstens **10⁻⁹ s** auf null. Fälle für 30/60/90 Sekunden und grössere echte Reste erfolgreich, danach vollständige 272/0 und nativer 20-Runden-Lauf. Fehlversuche in `round_manager_precision_regression_before.log`, `roguelike_app_deadline_before.log` und `rogue_native_precision_before_*` erhalten.
2. Ein vorzeitig volles Brett blieb korrekt bis zum Timerende aktiv, die Interpolation konnte aber die vorletzte Ansicht bei Alpha null festhalten. Der Controller präsentiert bei `Rules.WON` jetzt die endgültige Ansicht. App-Regression prüft alle 480 gezeichneten Zentren, einschliesslich Pause/Fortsetzen.
3. Ein weiterer nativer Versuch klickte auf einen frisch aufgebauten Button, bevor Godots Containerlayout fertig war. Nur den Prüfhelfer korrigiert: vor Ermittlung der Klickposition Layout abwarten. Danach 359/0; kein Produktfehler daraus abgeleitet. Erster nicht erhöhter UI-Prozess hatte Zugriffsdiagnosen für AppData/Zertifikate; finaler Lauf mit nötigem Zugriff sauber. Nicht erfolgreiche Versuche nicht als finalen Nachweis gezählt.

### Offene manuelle Prüfung und Grenzen

ROUND-04 bleibt offen: Projekt regulär im Editor öffnen und **F5** starten; neue Modusauswahl, echte Wendungen/Äpfel/Pause, Abschluss ohne automatisches Next, drei Startsegmente bei erhaltenem Guthaben, Tod/Neustart und vollständigen Sieg nach **18:30 Minuten aktiver Spielzeit** prüfen. Die sieben Schritte stehen in [ROGUELIKE.md](ROGUELIKE.md). Eigene DPI-/Monitorwerte, kleine/maximierte Fenster, Lesbarkeit und zeitliche Animationen beim längeren Spielen beurteilen. Person, Datum, Gerät und Resultate selbst dokumentieren.

Kein neuer Editorimport in diesem Auftrag: das beim Skin-Auftrag dokumentierte Hot-Reload-DLL-Hindernis einer bereits geöffneten Godot-Instanz wird nicht durch Beenden fremder Prozesse umgangen. Regulärer Import bei geschlossenen anderen Instanzen bleibt manuell. Runtime/Skripte wurden erfolgreich tatsächlich geladen. Keine neuen Pygame-Tests, Renderzeitbenchmarks, exportierten Builds, anderen Plattformen/Geräte oder vollständiger Echtzeitdurchlauf. Guthaben ist absichtlich nur run-lokal im Speicher, kein App-übergreifender Spielstand. Shop, Gegner, Bosse, Power-ups und neue Maps sind nicht Teil dieser Prüfung.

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
