# Maschinenwurm – erster Boss in Runde 10

**Allgemeine Nutzerfreigabe28.10.2026:** «commit push and merge» bestätigt gemäss AGENTS Prüfung/Zufriedenheit mit dem aktuellen Bossstand einschliesslich Reparatur und beauftragt GIT-09. BOSS-04/WORM-03 für die allgemeine Abnahme abgeschlossen; konkrete Personen/Geräte/Dauer/Einzelmethoden nicht genannt. Die folgenden früher offenen Prüfstände und manuellen Checklisten bleiben historische Nachweise beziehungsweise Anleitungen.

Stand: **27.10.2026**, BOSS-01 bis BOSS-04. Technisch implementiert und automatisiert geprüft; menschliche Beurteilung von Schwierigkeit und Gestaltung bleibt BOSS-04 offen. Keine neuen externen Assets oder Abhängigkeiten.

## Start und Ablauf

Im Hauptmenü **Teststart: Runde wählen → Runde 10** verwenden. Der normale Roguelike-Durchlauf erreicht denselben Kampf nach Runde 9. Es gelten die normale Anfangslänge von drei Segmenten, Äpfel/Wachstum und Guthabenregeln. Neustart beginnt wieder bei Runde 1.

Das **2,4 Sekunden** lange Intro zeigt Warnsymbol, Bossname, Abdunklung und Materialisierung. **Enter/Leertaste** oder der Button überspringen es. Schlange und Bosslogik stehen dabei; Kollisionen und Richtungsqueue sind inaktiv. Erst danach starten volle **60 Sekunden**. **P/Esc** pausiert auch Intro, Boss, Angriffe, Überlebensanzeige und Animationen.

| Restzeit | Phase | Verhalten |
|---|---|---|
| 60–40 s | 1 – Jäger | Verfolgung mit gefährlichem Körper; langsamer als die Schlange auf allen drei Schwierigkeiten. |
| 40–20 s | 2 – Laser | Weiterhin Verfolgung; horizontal oder vertikal vorgewarntes Laserfeuer. |
| 20–0 s | 3 – Überlastung | Schnellere Bewegung, häufigere Laser und angekündigte temporäre Gefahrenflächen. |

Das HUD zeigt **MASCHINENWURM**, Zeit, Phase, Rundenäpfel und Guthaben. **ÜBERLEBEN** ist bei 60 s voll und bei 0 s leer; es sind keine Lebenspunkte. Phasenwechsel erhalten einen kurzen Lichtakzent. Der Boss kann weder verletzt noch getötet werden. Bei Zeitablauf werden Körper/Angriffe sofort logisch entfernt; eine harmlose **0,8-s-Abschlussanimation** klingt aus. Der normale Rundenabschluss und danach Runde 11 folgen wie bisher.

## Körper und faire Angriffe

Sieben Teile bilden Kopf, fünf Panzersegmente und Schwanz. **Jeder Teil belegt 3×3 Rasterfelder.** Die Kollisionsfläche ist die Vereinigung dieser tatsächlichen Felder, kein grosses umschliessendes Rechteck. Die 19 gespeicherten Kopfpositionen liefern alle drei Schritte einen Segmentanker; der Körper folgt damit der wirklichen Kopfspur. Gerade benötigt der Wurm 21×3 der unveränderten 24×20 Zellen. Benachbarte Flächen dürfen sich in einer Kurve überlappen; nicht benachbarte Teile dürfen sich nicht kreuzen. Der ganze Körper bleibt innerhalb des Bretts.

**Darstellungskorrektur 06.11.2026:** Die feste Segmenthülle wird gleichmässig auf **126×126 px** (3×42-px-Rasterzellen) skaliert, entsprechend ungefähr **1,56×** der vorherigen Hüllenkante. Das Modell bleibt bei neun Kollisionszellen je Segment; Angriffswerte, Bewegung und sichere Spawnlogik bleiben unverändert.

Spawn prüft alle Teile, Schlange, Nahrung, Kopfdistanz, Vorausfelder und freien Routenraum. Ohne sichere Position wartet der Boss und kündigt eine spätere Ankunft vollständig an. Neue Bewegungsflächen werden vor dem Schritt markiert. Bereits angekündigte Bewegungen bleiben gefährlich, wenn die Schlange nachträglich hineinzieht.

Laser werden **1,25 s** gelb angekündigt und sind **0,5 s** aktiv. Ein sichtbarer Projektor markiert den bei der Ankündigung festgelegten Ausgangspunkt; der Wurm bewegt sich weiter, die angekündigte Linie verschiebt sich nicht heimlich. Phase3 erzeugt zusätzlich kleine **2×2-Flächen**, **1,2 s** gelbe Warnung und **2,2 s** aktive Zeit. Helle/rot umrandete aktive Angriffsflächen unterscheiden sich vom normalen Raster. Normale Körperbewegungen haben seit ADJUST-01 keine Ziel-/Kollisionsraster oder Richtungspfeile mehr; Segmentgrafik, Interpolation und tatsächliche Trefferzellen bleiben erhalten.

Neue Angriffe prüfen die Kombination aus Körper, nächster Körperposition und bestehenden Warn-/Aktivflächen. Die begrenzte Fluchtsuche berücksichtigt Schlangenlänge, FIFO-Turns, beweglichen Schwanz und mögliches Wachstum über mindestens zwölf Schritte beziehungsweise die längere Warn-/Aktivdauer. Höchstens 5000 Suchzustände; fehlt ein nachgewiesener Weg, wird der Angriff ausgelassen. Bei Aktivierung wird erneut geprüft; unsichere Flächen verfallen. Das ist eine Prüfung des aktuellen Zustands, keine Garantie für beliebige spätere Eingaben oder den gesamten Kampf. Lange Schlangen und enge Situationen brauchen zusätzlich menschliche Balancingbeurteilung.

## Gezielte Navigationsreparatur vom 27.10.2026

Der spätere Nutzerauftrag meldete dauerhafte Stillstände an Wänden/eigenem Körper und vollständig eingeschlossene Spieler. Die ursprüngliche Wahl bewertete nur den nächsten Schritt und einen statischen freien Raum. Sie sah die künftige Körperform nicht, behandelte den hinteren Körper bei der Raumabschätzung dauerhaft als Hindernis und hatte keinen Wiederherstellungspfad. Eine kurze Snake konnte ausserdem die endliche Fluchtsuche innerhalb einer geschlossenen3×3-Kammer durch Kreisfahren bestehen. Beim tatsächlichen Bewegungsschritt fehlte eine erneute Fluchtprüfung.

`scripts/enemies/worm_navigation.gd` plant jetzt begrenzt mehrere **vollständige19-Anker-Zustände** voraus. Jeder Kandidat simuliert den wirklichen Kopfpfad und alle sieben3×3-Teile; dadurch werden auch später freiwerdende Schwanzbereiche berücksichtigt. Eine begrenzte Auswahl guter Routen hält die Kosten klein. Kurzer Routecache, Besuchskosten für wiederholte Positionen und erneute Validierung vermeiden unnötiges Pendeln. Nur der nächste vollständig markierte Schritt wird tatsächlich ausgeführt; es gibt keine unmarkierten Positionssprünge.

Die Fluchtprüfung verbindet zwei Nachweise: Der vom Schlangenkopf erreichbare Raum muss mindestens **24 Zellen beziehungsweise Schlangenlänge+12** bieten und darf nicht vom grösseren freien Aussenraum abgeschnitten sein. Zusätzlich simuliert die Zeitsuche echte Länge, FIFO-Turns, Schwanzfreigabe und Wachstum; am Ende müssen weiterhin mindestens12 tatsächlich zugängliche freie Zellen übrig sein. Ein einzelner freier Nachbar oder das Kreisen in einer kleinen abgeschlossenen Tasche reicht nicht. Aktuelle und angekündigte Wurmkörper sowie sämtliche Laser-/Feldwarnungen und aktiven Gefahren werden gemeinsam berücksichtigt.

Diese Prüfung läuft sowohl bei der Planung als auch **unmittelbar vor der angekündigten Ankunft**. Haben sich Schlange, Queue oder Gefahren seitdem verändert, wird eine unsichere Ankunft verworfen und eine Alternative gesucht. Neue Angriffe und deren Aktivierung prüfen denselben kombinierten Raum. Wer bewusst in den bereits vollständig angekündigten Körper fährt, kann weiterhin durch normalen Kontakt sterben.

Nach drei fehlgeschlagenen Schritten beziehungsweise1,25s ohne Fortschritt wird ein sicherer Rückzug ausgelöst: Alle Wurmangriffe enden, der Körper ist sofort ungefährlich und blendet **0,6s** mit der vorhandenen Abschlussgrafik aus. Danach wartet er0,5s und sucht eine vollständig sichere neue Position. Die neue Ankunft verwendet sichtbar die vorhandene Materialisierung mit Aufbauringen; erst nach der bestehenden **vollen1,2-s-Spawnwarnung** wird er wieder gefährlich. Ohne sicheren Platz wartet er weiter. Rundentimer und Phasen laufen normal weiter; Pause hält auch diese Sequenz an. Die sechs Designs, normale Abschlussanimation,60s und bisherigen Angriffswerte bleiben erhalten.

Neue zentrale Werte in `boss_balance.gd`: Planungstiefe14, Auswahlbreite6, maximal260 Kandidaten, Routecache4 Schritte und48 zuletzt besuchte Kopfpositionen; Stillstandsschwellen, Rückzugsdauer und Fluchtraumgrenzen sind dort ebenfalls konfigurierbar. Technische Nachweise und alte Fehlreproduktionen in [TESTING.md](TESTING.md), menschliche Reparaturbeurteilung WORM-03 offen. Die begrenzte Vorausschau verhindert nachgewiesene Boss-Einschlüsse; sie schliesst eigene spätere Selbst-/Wandkollisionen durch Spielerentscheidungen nicht aus.

## Festfahr-Korrektur und Kopfdreher vom 30.11.2026

Stand des Codes: Der oben beschriebene Rückzug (`_begin_recovery`) wird seit einer früheren Änderung nicht mehr aufgerufen. Belegte Festfahr-Ursache auf dem 40×20-Brett: Der Kopf rollt sich an Wand oder Ecke ein, und ein **eigener 2×2-Block** liegt direkt neben der Hülle. Vorwärts-, Rückwärts- und Drehbewegungen schieben jedes 4×4-Segment um einen Pfadindex, deshalb überdeckt immer ein Segment den Block. Ohne Eskalation blieb der Wurm bis Blockende oder Rundenende stehen.

Korrektur in `machine_worm_boss.gd`/`worm_navigation.gd` (gleiche Regeln für Normal, Schwer und Extrem):
- Blöcke halten einen freien Ring von `BLOCK_BODY_CLEARANCE` Zellen um die aktuelle und die angekündigte Hülle. Laser laufen nicht durch die eigene Hülle und lassen mindestens eine Vorwärtslage frei.
- Der Körper betritt keine eigenen Warn-, Laser- oder Blockzellen und keine neuen Spielerzellen. Bereits überdeckte Zellen sperren nicht, z. B. bei einem geschützten Spieler im Körper.
- Stirbt die gemeinsame Strahlsuche vor Tiefe 14, wird jede erste Richtung einzeln mit geteiltem Knotenbudget bewertet. Gewählt wird der Zug, mit dem der ganze Körper am längsten überlebt.
- **Kopfdreher:** Bei `STUCK_FAILED_STEPS` abgelehnten Schritten, bei Pendeln (höchstens `OSCILLATION_MAX_CELLS` Kopffelder in `OSCILLATION_WINDOW` Zügen, Abklingzeit `HEAD_TURN_COOLDOWN_STEPS`) oder wenn weder Vorwärts- noch Rückwärtszug existiert, wird der Pfad umgekehrt. Kollisionszellen bleiben identisch, nur die Enden drehen in `HEAD_TURN_SECONDS` (0,45 s) per Überblendung. Ist kein Kopfdreher möglich, wird es beim nächsten Bewegungstakt erneut versucht.
- Weiterhin unvermeidbar: Wenn Spielerkörper eine Verschiebung blockieren, wartet der Wurm, bis der Spieler weiterfährt. Er fährt nie in den Spieler.

Nachweise: `tests/test_worm_stuck.gd`, Einträge im Journal vom 30.11.2026 (WORM-STUCK-01).

## Sechs eigene Darstellungen

| Welt | Gestalt |
|---|---|
| Cyber Neon | Robotischer Panzerwurm mit Sensoren und Neon-Energie. |
| Dschungel | Gepanzerter Tausendfüssler mit Beinen und leuchtenden Augen. |
| Weltraum | Ausserirdischer Wurm mit orbitalen mechanischen Bauteilen. |
| Retro Pixel | Kantiger Pixel-Mech mit eigener Platten-/Sensorgestaltung. |
| Vulkan | Steinpanzer, glühende Spalten und Lavakern. |
| Unterwasser | Mechanischer Tiefsee-Aal mit Flossen und Lichtorganen. |

Eigene Kopf-, Panzer- und Schwanzformen statt vergrösserter normaler Gegner. Gerippte Doppelschläuche und Gelenklager verbinden die wirklichen Segmentzentren. Idle-Energie, Bewegungsimpulse, innere Drehung beim Richtungswechsel, Spawnringe, Laserladung/Schuss, Phasenakzente, begrenzte Überhitzungsfunken und Abschlussfade sind pausierbar. Die sichtbare feste Panzerhülle bleibt auf den aktiven 3×3-Flächen; innere Rotation erzeugt keine verzögerten Trefferflächen. Alle sechs Formen nutzen dieselbe Logik.

## Zentrale Parameter und Dateien

`scripts/enemies/boss_balance.gd` enthält die Bosswerte:

| Bereich | Vorgaben |
|---|---|
| Intro / Abschluss | 2,4 / 0,8 s |
| Phasenbeginn | 20 / 40 vergangene Sekunden, entsprechend 40 / 20 s Rest |
| Körper | 7 Teile, je 3×3, Pfadabstand 3 |
| Bewegung | Phase 1 mindestens 0,25 s und 1,25× Spielerintervall; Phase 2 0,22 s; Phase 3 0,16 s |
| Spawn | 1,2 s Warnung, 0,5 s erneuter Versuch; Kopfdistanz 5, Vorausfelder 3 |
| Laser | Intervalle 3,2 / 1,9 s; Warnung 1,25 s, aktiv 0,5 s, maximal 2 Gruppen |
| Gefahrenfelder | Intervall 3,2 s, Warnung 1,2 s, aktiv 2,2 s, 2×2-Muster, maximal 12 Zellen |
| Fluchtsuche | Mindestens 12 Schritte, maximal 5000 Suchzustände |

Die Rundendauer bleibt zentral im bestehenden `scripts/roguelike/round_schedule.gd` bei 60 s. `DURATION_SECONDS` im Bossbalance-Modul beschreibt dieselbe feste Vorgabe für die Überlebensanzeige. Eine spätere bewusste Daueränderung müsste beide Werte und Phasengrenzen konsistent halten.

`machine_worm_boss.gd` verwaltet reine Rasterlogik und Snapshots; `worm_navigation.gd` die gezielte Vollkörper-/Raumplanung. `enemy_director.gd` wählt ihn nur für Runde10. `game_controller.gd` verbindet Intro, Timer, Eingaben, Tod und Abschluss. `machine_worm_art.gd`/`enemy_view.gd` zeichnen getrennt von der Logik; der Navigationsrückzug verwendet die unveränderte vorhandene Finishgrafik. `enemy_appearance_catalog.gd` ergänzt sechs Wurmformen separat zu den108 normalen Gegnerformen und den sechs späteren Hydraformen. `snake_menus.gd` und `board_layout.gd` passen Boss-HUD/Intro dem Fenster an.

## Prüfung und manuelle Abnahme

Die tatsächlichen Befehle, Ergebnisse und Grenzen stehen in [TESTING.md](TESTING.md). Automatische Regression, native Bilder und begrenzte CPU-Proben ersetzen kein eigenes Spielen. Für BOSS-04 insbesondere:

1. Teststart 10 auf allen drei Schwierigkeiten und in allen sechs Welten spielen; Intro abwarten/überspringen und dort pausieren.
2. Ganze 60 s mit echten Eingaben überleben: Phasen bei 40/20 s, ausreichend sichtbare Warnungen, faire Auswege mit langer Schlange und engen Kurven beurteilen.
3. Kopf-, Mittel- und Schwanzkontakt sowie Laser/Felder, Pause/Resume, Tod und Neustart prüfen; Übergang nach 11 und Guthaben kontrollieren.
4. Eigene Fenster/Vollbild/F11/DPI und Monitorauflösung auf Lesbarkeit, Flüssigkeit und zurückhaltende Effekte prüfen. Andere Geräte/Exporte und reguläres Editor-F5 sind noch nicht neu nachgewiesen.
