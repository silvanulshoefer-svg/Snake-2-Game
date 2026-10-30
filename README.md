# Snake 2.0 – Informatik-Schulprojekt

Robin und Silvan entwickeln als Zweiergruppe für den Informatikunterricht eine Snake-Adaption. Das Spiel entsteht von Grund auf neu; ein bestehendes Open-Source-Spiel wird nicht übernommen. OpenAI Codex unterstützt als KI-Agent und übernimmt den grössten Teil der Programmierung. Das Team hat wenig Programmiererfahrung; Aufbau und Änderungen sollen deshalb verständlich und nachvollziehbar bleiben. Robin und Silvan prüfen das Grundspiel gemeinsam; weitere Zuständigkeiten sind offen. Tatsächliche menschliche Beiträge und KI-Einsatz werden getrennt dokumentiert.

## Godot: Warnanzeigen, Elektrozone und Fake-Äpfel

Anpassung vom **30.10.2026**: Gewöhnliche Gegner- und Bossbewegungen zeigen keine Zielraster, roten Körper-Kollisionsrahmen oder Richtungspfeile mehr. Gegner und flüssige Animationen bleiben sichtbar, Kollisionen unverändert. Spezialangriffe werden weiterhin gelb angekündigt, auch Rammbockbahnen, Projektile, Laser und Bossangriffe. Der Elektrokäfer entlädt eine maximal6×6 grosse Zone inklusive seines2×2-Körpers. Fake-Äpfel ziehen einmalig einen Guthabenapfel ab, minimal0, ohne Länge oder Punkte zu verändern. Details: [godot/ENEMIES.md](godot/ENEMIES.md); Prüfungen und Grenzen: [godot/TESTING.md](godot/TESTING.md).

## Godot: Power-up-Shop als Grundlage

Neu vom **30.10.2026**: Nach überlebten Runden1–19 öffnet der **POWER-UP-SHOP**, nach Boss10 erst nach dessen bestehender Abschlussanimation. Der Shop hält das Spiel an, zeigt das vorhandene Apfelguthaben und besitzt drei feste Angebotsplätze sowie eine Besitzübersicht. **Nächste Runde** funktioniert ohne Kauf; es gibt kein Neuwürfeln. Nach20 bleibt der finale Sieg, Classic ohne Shop.

Der echte Pool ist bewusst leer: **Noch keine Power-ups verfügbar**. Konkrete Wirkungen, Preise und maximale Stufen entscheidet der Nutzer später. Resource-Definitionen, gewichtete Seltenheiten (Gewöhnlich54,95%, Selten30%, Episch12%, Legendär3%, Galaktisch0,05%), einmalige Käufe, Stufen/Ladungen und Runreset sind vorbereitet. Anleitung und Dateien: [godot/SHOP.md](godot/SHOP.md); tatsächliche Prüfungen und Grenzen: [godot/TESTING.md](godot/TESTING.md). Keine neuen Spielwirkungen, Speicherdateien oder Git-Veröffentlichung für diesen Auftrag.

## Godot: Chaos-Hydra – Finale in Runde 20

**Freigabe vom28.10.2026:** «commit push and merge» bestätigt gemäss AGENTS die allgemeine menschliche Prüfung/Zufriedenheit mit beiden Bosskämpfen und der Wurmreparatur und beauftragt deren Veröffentlichung (GIT-09). BOSS-04/HYDRA-04/WORM-03 sind für diese allgemeine Abnahme abgeschlossen; konkrete Prüfpersonen, Geräte, Dauer oder einzelne Methoden wurden nicht mitgeteilt.

Die **Chaos-Hydra** besitzt einen4×4-Körper und drei unabhängig bewegliche2×2-Köpfe: Zerstörung mit Gefahrenflächen, gezielte Projektile mit fester Flugbahn und Beschwörung endlicher kleiner Verfolger/Blockfelder. Nach einem überspringbaren3-s-Intro beginnen volle60s. Die Phasen **Erwachen**, **Chaos** und **Totales Chaos** erlauben bis zu einem, zwei und drei gleichzeitig angreifende Köpfe. Eine gemeinsame Steuerung begrenzt Gefahren und prüft Fluchtwege; sechs eigene Weltformen behalten dieselben Regeln.

**Teststart: Runde wählen → Runde20** startet direkt das Finale. Bei00:00 enden alle Gefahren sofort, die Köpfe lösen sich nacheinander auf und **ROGUELIKE ABGESCHLOSSEN / ALLE20 RUNDEN ÜBERLEBT!** erscheint mit Apfelsumme/Guthaben und Replay/Hauptmenü. Es gibt keine Runde21. Intro mit Enter/Leertaste überspringen, P/Esc pausiert auch die Auflösung. Aufbau/Parameter und manuelle Spielcheckliste: [godot/HYDRA.md](godot/HYDRA.md); tatsächliche Nachweise/Grenzen: [godot/TESTING.md](godot/TESTING.md). Allgemeine Nutzerfreigabe und gesonderter Veröffentlichungsauftrag siehe oben; nicht genannte Detailprüfungen bleiben ohne Nachweis.

## Godot: Maschinenwurm in Runde 10

Neu vom **27.10.2026**: Der erste Boss besteht aus sieben verbundenen **3×3-Segmenten** mit vollständigen Körperkollisionen und sechs eigenen Weltformen. Nach einem überspringbaren **2,4-s-Intro** gilt es, genau **60 Sekunden** zu überleben: Verfolgung, ab 40 s Rest zusätzlich angekündigte Laser, ab 20 s höheres Tempo und temporäre Gefahrenflächen. Die Anzeige **ÜBERLEBEN** leert sich mit der Zeit; der Boss hat keine Lebenspunkte. Äpfel, Guthaben, Pause, Todesanimation und der normale Übergang zu Runde 11 bleiben erhalten.

Direkt ausprobieren: **Hauptmenü → Teststart: Runde wählen → Runde 10**. Intro mit **Enter/Leertaste** überspringen, mit **P/Esc** pausieren. Aufbau, sechs Designs und zentrale Werte: [godot/BOSS.md](godot/BOSS.md). Technische Nachweise: [godot/TESTING.md](godot/TESTING.md). Die Umsetzung erfolgte auf `feature/chaos-hydra-boss`; Veröffentlichung und allgemeine Nutzerfreigabe vom28.10.2026 stehen unter GIT-09.

**Gezielte Reparatur:** Der Wurm plant jetzt mehrere vollständige Körperzustände voraus, erkennt Stillstand und prüft erreichbaren Fluchtraum auch direkt vor der Bewegung erneut. Unsichere Kombinationen aus Körper/Laser/Feldern werden verworfen. Bei fehlender Route blendet er ungefährlich aus und erscheint erst nach neuer vollständiger Spawnwarnung sicher wieder. Design, Phasen und60s bleiben erhalten; allgemeine Nutzerfreigabe siehe oben.

## Godot: Arcade-Redesign und Grafikoptionen

**Flüssige Gegnerbewegung, 30.10.2026:** Alle vorhandenen beweglichen Gegner und beide Bosse erhalten zeitbasierte Zwischenpositionen wie die Spielerschlange. Wurmteile, Hydra-Köpfe, Schattenkörper, Projektile und Kreaturen bleiben verbunden beziehungsweise unabhängig animiert. Designs und Spielregeln bleiben erhalten; Treffer und farbige Warn-/Gefahrfelder verwenden weiterhin die echten Rasterpositionen. Aufbau und Prüfungen: [GRAPHICS](godot/GRAPHICS.md), [TESTING](godot/TESTING.md). Neue menschliche Freigabe und Git-Veröffentlichung werden unter MOTION/GIT-10 in TODO/JOURNAL dokumentiert.

Neu vom **27.10.2026**: gemeinsames Arcade-Theme, animierte Buttons und Menüübergänge, übersichtlichere Panels und individuelle Animationen für alle 18 Gegner in ihren sechs Welten. Das 24×20-Brett nutzt mit quadratischen Zellen den verfügbaren Platz; breite Fenster zeigen HUD-Karten seitlich, kompakte Fenster eine obere Leiste. Die sechs Themenwelten setzen sich im dynamischen Randbereich fort.

Unter **Einstellungen → Grafik & Anzeige** stehen Fenster, randloses und unterstütztes exklusives Vollbild, passende Fensterauflösungen und VSync zur Auswahl. **F11** schaltet Vollbild/Fenster um und stellt die gemerkte Fenstergrösse wieder her. Anzeigeoptionen werden getrennt von Designs und Highscores gespeichert. Bedienung/Architektur: [godot/GRAPHICS.md](godot/GRAPHICS.md); tatsächliche Nachweise/Grenzen: [godot/TESTING.md](godot/TESTING.md). Mit «commit, push and merge» hat der Nutzer am27.10.2026 den aktuellen Stand allgemein freigegeben (ARC-05/GIT-08); konkrete Personen, Geräte, Dauer oder Einzelmethoden wurden nicht mitgeteilt.

## Godot: Roguelike – 20 Runden

Klickt im Hauptmenü auf das gesamte **SNAKE-Banner** mit der Schlange, um **Klassisch** oder **Roguelike (20 Runden)** auszuwählen. Die Auswahl ist markiert und führt zurück ins Hauptmenü. Dort zeigt das Banner den gewählten Modus; **Spielen** startet ihn. Das Banner ist auch per Tastatur erreichbar. Die Auswahl bleibt in der vorhandenen `user://appearance.cfg` unter `[game] mode` gespeichert; ältere Dateien starten weiterhin klassisch. Bei einem Speicherfehler gilt die Auswahl für die Sitzung und eine Meldung informiert darüber.

Der klassische Modus und seine SQLite-Highscores bleiben erhalten. Im Roguelike überlebt ihr genau20 zeitgesteuerte Runden. Alle normalen Runden1–9 und11–19 enthalten jeweils einen eigenen Gegnertyp; Runde10 enthält den Maschinenwurm und Runde20 die Chaos-Hydra. Die Shopgrundlage ist integriert; konkrete Power-ups sind noch nicht enthalten. Ein **roter Apfel** kennzeichnet die Rundenäpfel, eine **goldene Apfelmünze** das Guthaben, sowohl im HUD als auch auf dem Rundenabschluss.

| Runden | Dauer pro Runde |
|---|---|
| 1–5 | 00:20 |
| 6–9 | 00:40 |
| 10 | 01:00 Maschinenwurm; Timer erst nach dem Intro |
| 11–19 | 00:40 |
| 20 | 01:00 Chaos-Hydra; Timer erst nach dem Intro |

Das HUD zeigt Runde, Countdown, Rundenäpfel und Apfelguthaben je nach Fensterformat oberhalb oder seitlich des Spielfelds. Jeder gefressene Apfel wächst wie bisher um ein Segment und erhöht beide Apfelzähler genau einmal. Pause mit **ESC/P** hält auch den Timer an. Bei **00:00** stoppt das Spiel und öffnet nach Runden1–19 den Shop (nach10 zuerst die bisherige harmlose Bossauflösung). Dort könnt ihr beliebig lange bleiben; erst **Nächste Runde** startet nach kurzem Schliessen weiter.

Jede neue Runde beginnt mit der ursprünglichen Schlange aus **drei Segmenten**, Startrichtung rechts, gültiger Nahrung und leerem Eingabepuffer. Der Rundenapfelzähler startet bei null; das Guthaben bleibt im laufenden Durchlauf erhalten. Nach Runde 20 erscheint **SIEG!**, keine Runde 21. Eine Kollision beendet den gesamten Durchlauf mit der vorhandenen Todesanimation. **Neuer Durchlauf** beginnt wieder bei Runde 1 und Guthaben null, auch beim Neustart aus der Pause.

Das Guthaben wird **im Arbeitsspeicher des aktuellen Durchlaufs** gehalten. Es wird nicht als klassischer Highscore gespeichert; eine Fortsetzung nach Schliessen der App ist nicht implementiert. Hauptmenü oder neuer Durchlauf beendet den bisherigen Run. Die Wahl von Skins, Hintergrund und Effekten bleibt wie bisher separat gespeichert.

Technischer Aufbau, Erweiterungspunkte und kurze manuelle Testanleitung: [godot/ROGUELIKE.md](godot/ROGUELIKE.md). Zentrale Zeiten und Bossflags stehen in `godot/scripts/roguelike/round_schedule.gd`. Keine Änderungen an Skins, Hintergrundwelten, Kollisionsregeln, Input-Queue oder bestehender Datenbank nötig. Tatsächliche Prüfnachweise und Grenzen: [godot/TESTING.md](godot/TESTING.md).

Der vorangegangene Stand mit Banner-Moduswahl bestand **296 Godot-Tests**; dessen Ergebnisse bleiben historisch in der Testdokumentation erhalten. Aktuelle Gegnerprüfungen stehen in [godot/TESTING.md](godot/TESTING.md). Ein vollständiger Durchlauf benötigt **12:20 Minuten aktive Spielzeit**, zuzüglich Boss-Intro, Pausen und Übergängen. Konkrete Langzeit-/Gerätemessungen werden nur dokumentiert, wenn tatsächlich durchgeführt.

### Gegner in Runde 1–5

| Runde | Gegner | Verhalten |
|---|---|---|
| 1 | Stachelmine | Zusammenhängende 2×2-Mine: vier angekündigte und danach vorübergehend tödliche Felder; wechselt den Standort. |
| 2 | Wanderkäfer | 2×2 Felder gross, doppelt so schnell wie vorher; angekündigte Kurven und Randumkehr berücksichtigen den ganzen Körper. |
| 3 | Verfolger | Vier Felder lang, zwei breit, mit eigenem Kopf/Körper/Ende. Dreht mit der angekündigten Bewegung und verfolgt vorausschauend. |
| 4 | Zeitbombe | 2×2-Körper, drei Sekunden Countdown; markiert Körper und umlaufenden Rand als 4×4-Explosion. Nur aktiv tödlich, am Brettrand abgeschnitten. |
| 5 | Apfeldieb | Läuft doppelt so schnell wie vorher zum Apfel. Bleibt 1×1 und ungefährlich; Diebstahl erzeugt nur neue Nahrung ohne Guthabenabzug. |

**Gelbe hohle Markierungen** kündigen Positionen oder den nächsten Schritt an; **rot umrandete Zellen** sind tödlich. Die Bombe zeigt ihre ganze spätere Fläche frühzeitig und hebt die letzten Countdownsekunden deutlicher hervor. Der Apfeldieb ist türkis markiert. Alle fünf Gegner erhalten je nach Welt eigene Formen und Motive; ihre Mechanik bleibt gleich.

Die neuen Grössen sind tatsächliche Rasterflächen und bestimmen Spawn, Bewegung, Warnung und Kollision. Der Verfolger ist richtungsabhängig 4×2 oder 2×4 Felder gross; seine sechs Designs besitzen eigenständige längliche Formen. Neue Formen und Effekte behalten ihre Weltvarianten. Details und aktuelle Balancingwerte: [godot/ENEMIES.md](godot/ENEMIES.md).

Neue Gegner spawnen mit Abstand zum Kopf auf freien Feldern; ein inzwischen belegter Spawn wird vor Aktivierung verworfen. Fehlt bei einer langen Schlange sicherer Platz, wartet der Gegner. Pause stoppt Gegnerzeit und Animation; Abschluss, Tod oder Neustart entfernen Gegner und Angriffe. Balancingwerte stehen zentral in `godot/scripts/enemies/enemy_balance.gd`, Zeiten weiterhin in `round_schedule.gd`. Aufbau und manuelle Prüfung: [godot/ENEMIES.md](godot/ENEMIES.md).

### Neue Gegner in Runde 6–9 und 11 – 27.10.2026

**Temporäre Testhilfe:** Im Hauptmenü **Teststart: Runde wählen** anklicken, Runde 1–20 wählen und **Testrunde starten** drücken. Startet Roguelike mit frischer Schlange, vollem Rundentimer und Guthaben null direkt in der gewählten Runde. Normale nächste Runden funktionieren weiter; **Neuer Durchlauf** startet wieder bei 1. Auswahl und normal gewählter Spielmodus werden dadurch nicht gespeichert/verändert. Abschalten: `ENABLED = false` in `godot/scripts/dev/round_test_tools.gd`. Vollständige Entfernung: [Anleitung in ROGUELIKE.md](godot/ROGUELIKE.md#temporäre-startrundenauswahl).

| Runde | Gegner | Verhalten |
|---|---|---|
| 6 | Frostgeist | Hinterlässt verblassende Eisfelder. Frost verzögert Richtungswechsel zunächst um 0,3 s, für 1,6 s Statusdauer. Das Bewegungstempo bleibt unverändert. |
| 7 | Laserwächter | Warnt 1,15 s vor einer ganzen Reihe oder Spalte, feuert 0,5 s und wechselt die Achse. Ab Sekunde 20 erscheint ein zweiter unabhängiger Wächter. |
| 8 | Teleportgeist | Belegt 3×3 Felder und markiert alle neun Zielfelder 0,9 s lang. Ein inzwischen belegtes oder unsicheres Ziel wird verworfen. |
| 9 | Netzspinne | 2×2-Körper mit grösseren zusammenhängenden Netzen. Aktiver Kopfkontakt stoppt die ganze Schlange 0,75 s, danach 0,5 s Immunität. Spinne und Rundentimer laufen weiter; eingegebene Turns während Stopp werden verworfen. |
| 11 | Giftpilz | Kündigt drei Rasterringe schrittweise an; aktive Wolken verschwinden nach 4,4 s. Ab Sekunde 20 erzeugt ein zweiter Pilz eigene, überlappbare Wolken. |

Die Körper aller fünf neuen Gegner sind nach ihrer Spawnwarnung tödlich und entsprechend markiert. Neue Gefahren prüfen freien Platz und einen kurzen sicheren Ausweg; bei fehlendem Raum werden Angriffe verschoben oder ausgelassen. Das ist eine begrenzte technische Sicherheitsprüfung, keine Garantie für jede spätere Spielerroute. Jeder Typ besitzt sechs eigene Weltvarianten mit passenden Effekten; die Mechanik bleibt identisch. Runde 10, Rundendauern, Hintergründe und Highscore-Speicherung bleiben erhalten.

Alle Werte stehen in [enemy_balance.gd](godot/scripts/enemies/enemy_balance.gd). Verhalten, Sicherheitsgrenzen, Parameter und manuelle Prüfung: [godot/ENEMIES.md](godot/ENEMIES.md). Tatsächliche Tests: [godot/TESTING.md](godot/TESTING.md). Mit «commit push and merge» hat der Nutzer am 27.10.2026 den aktuellen Stand allgemein freigegeben (ADV-03, REWORK-04, SPIDER-02). Konkrete Testmethoden, Geräte und Dauer wurden nicht genannt; die vorgeschlagenen Einzelprüfungen gelten dadurch nicht als nachgewiesen.

### Neue Gegner in Runde 12–16 – 27.10.2026

| Runde | Gegner | Verhalten |
|---|---|---|
| 12 | Elektrokäfer | Schneller 2×2-Körper. Hält beim Aufladen an und warnt 0,85 s gelb vor einer6×6-Entladung inklusive Körper (zwei zusätzliche Felder je Seite). Maximal36 Felder, am Brettrand abgeschnitten;0,45 s elektrisch gefährlich. |
| 13 | Projektiljäger | Beweglicher 2×2-Jäger. Markiert während 0,7 s seine vier möglichen Schussbahnen und zielt auf den aktuellen Kopf. Beim Schuss wird eine Rasterrichtung festgelegt; bis zu fünf eigenständig fliegende Geschosse verlassen am Rand das Brett. |
| 14 | Rammbock | Drei Felder lang, zwei breit. Warnt eine Sekunde vor seiner Drehung und gesamten Sturmspur; stürmt dann bis zu neun Zellen mit festgelegter Richtung und erholt sich kurz. |
| 15 | Schatten-Schlange | Eigene fünf Startsegmente, erkennbarer Kopf und Schwanz. Sucht Äpfel ungefähr im Spielertempo, wächst beim Fressen und erzeugt neue Nahrung. Ihr gesamter Körper ist tödlich; ihre Äpfel zählen nicht für euch. |
| 16 | Illusionist | Langsamer 2×2-Körper erzeugt bis zu sechs falsche Äpfel mit violetter Aura. Kopfkontakt entfernt den Fake und zieht einmalig einen Guthabenapfel ab, minimal0; Länge und Punkte bleiben erhalten. Unberührte Fakes verschwinden nach6,5 s. |

Alle fünf erhalten je sechs eigene Weltformen und passende Angriffszeichen. Die vorhandene **Teststart: Runde wählen**-Hilfe startet direkt die gewünschte Runde. Parameter, genaue Rasterregeln und Prüfanleitung: [godot/ENEMIES.md](godot/ENEMIES.md). Technische Ergebnisse: [godot/TESTING.md](godot/TESTING.md). Mit «commit push and merge» hat der Nutzer am 27.10.2026 den aktuellen Stand allgemein freigegeben (LATE-03/GIT-06). Konkrete Geräte, Dauer und Einzelmethoden wurden nicht mitgeteilt; die vorgeschlagenen Einzelprüfungen gelten dadurch nicht als nachgewiesen.

### Letzte normale Gegner in Runde 17–19 – 27.10.2026

| Runde | Gegner | Verhalten |
|---|---|---|
| 17 | Brandstifter | Schneller 2×2-Körper erzeugt mehrere zusammenhängende Feuerlinien und kleine Flächen. Nach 0,85 s Warnung brennen sie 3,3 s. Belegte oder nicht sicher umfahrbare neue Flächen werden verworfen. |
| 18 | Gravitationskern | Tödlicher 3×3-Körper mit angekündigten Positionswechseln. Sein vorgewarntes Feld beschleunigt die Schlange bei aktivem Kopfkontakt auf das 1,45-Fache; beim Verlassen oder Ablauf gilt sofort wieder das normale Tempo. |
| 19 | Beschwörer | Langsamer 2×2-Körper erzeugt vorgewarnte, eigenständig verfolgende Kreaturen. Sie verschwinden nach acht aktiven Sekunden; die Häufigkeit und erlaubte Anzahl steigen bis Sekunde 32 auf maximal sechs. |

Jeder neue Typ besitzt sechs eigene Weltformen und passende Effekte. Gravitationsfelder sind violett markiert; nur der Kern selbst ist eine tödliche Körperfläche. Die bestehende Richtungsqueue bleibt erhalten, Tempoeffekte stapeln sich nicht. Über **Teststart: Runde wählen** könnt ihr jede neue Runde direkt testen. Werte und manuelle Checkliste: [godot/ENEMIES.md](godot/ENEMIES.md). Tatsächliche technische Prüfungen: [godot/TESTING.md](godot/TESTING.md). Mit «commit push and merge» hat der Nutzer am 27.10.2026 den aktuellen Stand allgemein freigegeben (END-03/GIT-07); konkrete Personen, Geräte, Dauer oder Einzelmethoden wurden nicht mitgeteilt. Runde 20 enthält weiterhin keinen implementierten Endboss.

## Godot: sechs Themenskins, Themenwelten und freie Farben

Neu vom **26.10.2026**: **Cyber**, **Wald**, **Galaxie**, **Pixel**, **Lava** und **Korallen** besitzen eigene Paletten, Körpermuster, Köpfe und Schwanzdetails. Eine dauerhafte helle Kante mit dunkler Aussenkontur hält sie auf allen sechs Böden sichtbar. Zusätzlicher Oberflächenschimmer lässt sich unabhängig abschalten; die Kontur und die eigentlichen Muster bleiben erhalten. Die fünf bisherigen Muster mit freier Farbe sind weiterhin verfügbar. [Übersicht aller 36 Kombinationen](docs/skins/overview.png), [Technik und neue Skins ergänzen](godot/SKINS.md).

Die sechs Themen setzen sich jetzt mit **passenden ruhigen Böden innerhalb des Spielfelds** fort: Technik, Waldboden, kosmischer Nebel, Pixelboden, Basalt und Unterwasserboden. Grössere Pflanzen, Planeten, Lava und Blasen bleiben am Rand. Das Brett bleibt 24 × 20 Zellen gross; eine feine Umrandung ersetzt den kräftigen Doppelrahmen.

Die Rasterkorrektur passt alle Spielelemente gemeinsam an die Fenstergrösse an. Eine Zelle erhält immer eine ganzzahlige Bildpixelgrösse; sämtliche Rasterlinien bleiben genau einen Bildpixel breit. Dadurch verschwinden die bisherigen wechselnden Abstände und fehlenden Linien bei verkleinertem Fenster. Beim Ziehen des Fensters kann die Brettgrösse in kleinen Stufen wechseln; die Umgebung füllt den restlichen Platz.

Die klassischen Muster zeichnen die Schlange weiterhin **ohne Leuchten**, als durchgehenden runden Körper mit weichen Kurven und schmal auslaufendem Schwanz. Die neuen Themenskins verwenden eigene Oberflächen und dezente optionale Lichtakzente; Pixel hat rechtwinklige Formen und einen gestuften Schwanz. Beim Fressen öffnet sich das Maul, der Kopf reagiert kurz, Apfelstücke und Saftpartikel erscheinen und eine kleine Verdauungswelle läuft über den Körper. Das neue Schwanzsegment wächst weich. Die bestehende Input-Queue mit maximal drei Richtungswechseln und alle Rasterregeln bleiben erhalten. Nach einer Kollision läuft ungefähr eine Sekunde lang eine Todesanimation; danach erscheint Game Over. Pause friert auch die visuellen Effekte ein.

Unter **Einstellungen** wählt ihr unabhängig voneinander:

- **Klassische Farbe:** sechs Farbvorgaben oder **Eigene Farbe wählen …** für eine freie RGB-/Hex-Farbe mit sofortiger Vorschau. Die Themenskins behalten ihre eigenen Paletten; eure klassische Wunschfarbe bleibt gespeichert.
- **Schlangen-Skin → Skin auswählen:** sechs neue Themenkarten und die bisherigen **Einfarbig**, **Bänder**, **Mosaik**, **Botanik**, **Schuppen**. Jede Karte zeigt eine Schlange auf dem aktuell gewählten Hintergrund. Anklicken oder per Pfeilen/Tab und Enter wählen; ESC führt zurück zu den Einstellungen.
- **Hintergrund:** **Cyber Neon**, **Dschungel**, **Weltraum**, **Retro Pixel**, **Vulkan** oder **Unterwasser**. Jede Vorschau zeigt den passenden Themenboden und seine Umgebung. Auswahl wechselt weich über 0,45 Sekunden.
- **Hintergrundanimationen: Ein / Aus:** bewegt ausschliesslich die Umgebung. Aus blendet dekorative Effekte aus; die statische Grafik und das Spielfeld bleiben sichtbar. Pause friert die Umgebungsbewegung ein.
- **Skin-Effekte: Ein / Aus:** schaltet den zusätzlichen Schimmer der neuen Skins unabhängig von der Umgebung. Muster, Kontur, Bewegung sowie Fress-/Wachstums-/Todesanimationen bleiben vorhanden.

Maus und Tastatur bedienen die Auswahl; Karten, Markierung und „Aktuell“-Text zeigen das Ergebnis. Farbe, Skin, Hintergrund und beide Effektschalter bleiben in `user://appearance.cfg` gespeichert, hier `%APPDATA%\SnakeSilvanRobinGodot\appearance.cfg`. Alte Design-Dateien bleiben über die bisherigen IDs lesbar; ein fehlender `skin_effects`-Wert bedeutet Ein, ohne die Datei beim Laden umzuschreiben. Die Schwierigkeit gilt weiterhin nur für die aktuelle Sitzung. Highscores bleiben unverändert in SQLite.

Bei einem Speicherfehler zeigt das Menü eine Meldung; die Auswahl gilt dann nur für die Sitzung. Erneutes Auswählen versucht die Speicherung wieder. Eine beschädigte vorhandene Einstellungsdatei wird nicht überschrieben; nach externer Reparatur das Spiel neu starten. Technischer Aufbau und Bedienung: [godot/FEATURES.md](godot/FEATURES.md). Aktuelle Testnachweise und manuelle Checkliste: [godot/TESTING.md](godot/TESTING.md). Der gemeldete erfolgreiche menschliche Spieltest vom 23.10.2026 betrifft den Stand vor diesem neuen Hintergrundsystem. Für die Themenwelten liegt noch kein menschliches Ergebnis vor.

Die Umgebungsgrafiken liegen lokal unter `godot/assets/backgrounds/`, die sechs neuen Böden unter `godot/assets/backgrounds/floors/`. Herkunft und vollständige Prompts des eingebauten Bildgenerators stehen in der [Umgebungsdokumentation](godot/assets/backgrounds/README.md) und [Bodendokumentation](godot/assets/backgrounds/floors/README.md). Für die Ausführung braucht es keine Bildgenerierung oder Netzwerkverbindung.

Technischer Nachweis des vorangegangenen Skin-Auftrags: **209 Godot-Tests erfolgreich**, alle 36 neuen Kombinationen nativ mit Skin-Effekten Ein/Aus geprüft und durch KI betrachtet. Skin-Galerie mit nativen Maus-/Tastaturereignissen bei drei Grössen sowie tatsächliche Persistenz in einem zweiten Prozess geprüft. Damalige begrenzte lokale Messung: kurze Schlange rund 16,7 ms pro Bild, synthetischer Maximalfall 17,5–23,4 ms Mittel bei den neuen Skins. Methoden und Grenzen in [godot/TESTING.md](godot/TESTING.md); aktuelle Regression siehe Roguelike oben. Echte längere Runden, eigene DPI-Einstellungen und andere Monitore bleiben manuell zu prüfen; keine Zusage konstanter 60 FPS.

## Godot-Migration – Grundlage vom 23.10.2026

Das vorhandene Snake 2.0 ist jetzt zusätzlich in **Godot 4 mit GDScript** unter `godot/` umgesetzt. Der Branch heisst `migration/godot`. Die Python/Pygame-Version, ihre Tests und ihre Datenbank bleiben vollständig erhalten, bis Robin und Silvan die neue Version gemeinsam geprüft und freigegeben haben. Keine Gegner, Power-ups oder neuen Spielmodi wurden ergänzt. Die ursprüngliche Migration wurde mit Commit `29b4494`, die nachfolgende Grafik-/Animationsversion mit `5a7adcb` auf gesonderten Auftrag gepusht. Der aktuelle Hintergrundauftrag untersagt einen neuen Commit, Push oder Merge.

Übertragen sind klassische Regeln und Steuerung, die sechs Ansichten, Pause/Fokusverlust/Neustart, drei Geschwindigkeiten, Neon-Grafik, Interpolation, Partikel sowie echte SQLite-Highscores. **57 Godot-Tests** und ein separater Beenden-Test bestehen; Editorimport und Hauptszenenstart wurden ausgeführt, neun native Bildschirmbilder geprüft. Laut Nutzermitteilungen vom 23.10.2026 hat **Silvan alle Funktionen und Menüs geprüft und keine Fehler festgestellt**. Einzelne Prüfmethoden, Skalierungen und andere Geräte sind nicht gesondert dokumentiert. Die Freigabe zur Ablösung der Pygame-Version bleibt separat offen. Der genaue Funktionsvergleich steht in [godot/MIGRATION.md](godot/MIGRATION.md).

### Godot öffnen und starten

1. **Godot 4.7.2 Standard** verwenden (GDScript; die .NET-Version wird nicht benötigt). Auf diesem Rechner wurde die vorhandene offizielle Download-ZIP nach `.tools/godot/` entpackt. Die Engine ist nicht im Git-Repository enthalten. Auf einem anderen Rechner Godot über das [offizielle Archiv](https://godotengine.org/download/archive/) beziehen.
2. Im Godot-Projektmanager **Importieren** wählen, `godot/project.godot` öffnen und **Importieren & Bearbeiten** bestätigen. Den ersten Import abwarten.
3. Im Godot-Editor **F5** beziehungsweise **Projekt ausführen** drücken. Die Hauptszene ist bereits eingestellt. Bei einer Nachfrage zur Rendertechnik **GL Compatibility** beibehalten.

Direkt im VS-Code-Terminal (PowerShell, im Repository-Ordner):

```powershell
& .\.tools\godot\Godot_v4.7.2-stable_win64.exe --path .\godot
```

Zum Öffnen im Editor:

```powershell
& .\.tools\godot\Godot_v4.7.2-stable_win64.exe --editor --path .\godot
```

Bei einer anderswo installierten Godot-Version den Pfad zur EXE ersetzen. Für Godot braucht ihr **weder Python noch Pygame oder pip**. Die native SQLite-Erweiterung ist unter `godot/addons/godot-sqlite/` mitgeliefert; diesen Ordner mitkopieren. Nur Windows x64 wurde praktisch geprüft; Desktop-Bibliotheken für Linux x64 und macOS sind ebenfalls enthalten, andere Plattformen nicht. Versionen/Lizenzen: [godot/DEPENDENCIES.md](godot/DEPENDENCIES.md).

Pfeiltasten/WASD bewegen, ESC/P pausieren, Menüs per Maus oder Tab/↑/↓ und Enter bedienen. Neu werden bis zu drei gültige Richtungswechsel nacheinander vorgemerkt, jeweils einer pro Raster-Schritt; eine volle Queue ignoriert weitere Eingaben. Direkte Umkehr und gleiche Folgerichtungen bleiben gesperrt. Pause leert den Puffer; pausierte Richtungstasten werden ignoriert. Schwierigkeiten: Einfach 180 ms, Normal 120 ms, Schwer 75 ms pro Zelle; sie gelten nur während derselben App-Sitzung. Nach Game Over freiwillig einen gültigen Namen mit 1–16 Zeichen eingeben und speichern; Neustart/Hauptmenü ohne Speichern verwirft das Ergebnis. Es gibt weiterhin keinen Sound.

### Godot-Highscores

Godot verwendet weiterhin **SQLite**, jetzt unabhängig unter `user://highscores.sqlite3`. Auf diesem Windows-Rechner ist das **`%APPDATA%\SnakeSilvanRobinGodot\highscores.sqlite3`**. Im Editor findet ihr den Ordner über **Projekt → Benutzerdatenordner öffnen**. Namen, Punkte, UTC-Zeitstempel, Top 10 und Gleichstandsortierung bleiben erhalten.

Vor dem ersten Godot-Start die Pygame-App schliessen. Ist noch keine Godot-Datenbank vorhanden, wird `data/highscores.sqlite3` aus dem Repository **nur lesend** in die neue Datei übernommen. Die Originaldatei wird nicht verändert oder gelöscht. Eine bereits vorhandene Godot-Datei wird nicht überschrieben. Danach entwickeln sich beide Ranglisten unabhängig; es gibt keine automatische Synchronisation. Fehlt die alte Datei, beginnt Godot mit einer leeren Liste. Fehlerhafte Datenbanken werden nicht zurückgesetzt; Spielen bleibt möglich, Speichern kann nach Behebung erneut versucht werden. Für eine Sicherung beide Spiele schliessen und die jeweils gewünschte Datei kopieren.

### Godot-Aufbau und Tests

`scenes/main.tscn` verbindet einen Controller, einen Eingabe-Node, die `Node2D`-Darstellung und native `Control`-Menüs auf einem `CanvasLayer`. Regeln, Brett und Schlange liegen unabhängig von der Oberfläche in `scripts/core/`; `scripts/data/score_store.gd` kapselt SQLite. Architektur und vorgesehene Einbindung späterer Erweiterungen: [godot/MIGRATION.md](godot/MIGRATION.md).

```powershell
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --editor --quit
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/run_tests.gd
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/test_quit.gd
```

Der Hauptlauf prüft Regeln, SQLite, Design-Speicherung, Integration und Darstellung; bei Erfolg meldet er `GODOT TESTS: … passed, 0 failed`, der separate Prozess `QUIT_PASS`. Die bewusst beschädigten/gesperrten Testdateien erzeugen erwartete SQLite-/ConfigFile-`ERROR`-Ausgaben; massgebend sind Testergebnis, keine unerwarteten Skriptfehler und Exit-Code 0. Die Tests verwenden eigene temporäre Dateien. Aktuelle Zahlen, ausgeführte Prüfungen und manuelle Checkliste: [godot/TESTING.md](godot/TESTING.md).

## Erhaltene Python/Pygame-Referenz

Die folgenden Abschnitte beschreiben die bisherige Version. Ihre Installation, Startbefehle, Datenpfade und Nachweise bleiben gültig; sie sind keine Voraussetzung für Godot.

## Python/Pygame: Entwicklungsstand

Snake 2.0 erweitert das klassische Grundspiel um eine dunkle Arcade-Oberfläche mit Neon-Akzenten, gerundeter Schlange, animierter Darstellung und kleinen Apfelpartikeln. Dazu kommen vollständige Menüs, drei Schwierigkeitsgrade und dauerhaft gespeicherte SQLite-Highscores. Die bisherige Rasterlogik mit Wachstum, Umkehrsperre und Kollisionen bleibt erhalten.

Stand der Bestandsprüfung: **23.10.2026**. Künftige Entwicklungsbereiche stehen offen in [ROADMAP.md](ROADMAP.md); ihre konkreten Funktionen entscheidet das Team später. Sound ist derzeit nicht vorhanden; deshalb gibt es keinen Lautstärkeregler.

| Einordnung | Überprüfbarer Stand |
|---|---|
| Implementiert und getestet | Klassische Mechanik, sechs Ansichten, Menübedienung mit simulierten Ereignissen, drei Geschwindigkeiten, Darstellung/Effekte und SQLite-System. Am 23.10.2026 erneut 83 automatisierte Tests erfolgreich. Frühere KI-Bildprüfung, unsichtbarer nativer Start und synthetische Performance-Messungen sind für den 22.10. dokumentiert. |
| Implementiert, aber in dieser Hinsicht nicht getestet | VS-Code-F5-Konfiguration ist vorhanden und JSON geprüft; tatsächlicher F5-Start ist nicht nachgewiesen. Echte menschliche Bedienung und andere Bildschirm-Skalierungen wurden nicht als bestanden dokumentiert. |
| Teilweise erledigt | Entwicklungsumgebung und Abschlussvorbereitung: lokale Laufzeit, Dokumentation und technische Nachweise vorhanden; Zweitgeräteprüfung, menschliche Abnahme und schulische Abschlussangaben fehlen. |
| Geplante konkrete Arbeit | Gemeinsame menschliche Abnahme nach TESTING.md und Vervollständigung der bekannten organisatorischen Restaufgaben; siehe TODO.md. |
| Noch nicht entschieden | Konkrete Gegner, Power-ups/Fähigkeiten, zusätzliche Spielmodi, Maps/Level, Sound/Musik und weitere Erweiterungen. Projektlizenz und weitere Zuständigkeiten/Prioritäten sind ebenfalls offen. |

Im aktuellen Code sind keine teilweise begonnenen Gegner-, Power-up-, Map-, zusätzlichen Modus- oder Soundsysteme enthalten. Fehlende Erweiterungen sind kein Fehler des bestehenden Grundspiels. Die Einstellungen gelten nur für die App-Sitzung; alle Geschwindigkeiten teilen dieselbe Rangliste. Eine menschliche Endabnahme wird aus den automatisierten Tests nicht abgeleitet.

## Technologien

| Technologie | Verwendung / geprüfte Version |
|---|---|
| Python | Programmiersprache; lokale Tests mit 3.13.9 (64 Bit). |
| Pygame | Fenster, Grafik, Eingaben und Zeitsteuerung; einzige pip-Abhängigkeit, Version 2.6.1. |
| SQLite / sqlite3 | Dauerhafte lokale Highscores über die Python-Standardbibliothek; geprüfte SQLite-Version 3.50.4. |
| unittest | Automatisierte Tests aus der Python-Standardbibliothek. |
| VS Code / Git / GitHub | Entwicklungsumgebung, Versionsverwaltung und vorgeschlagener Review-Ablauf. F5 und Team-Workflow sind nicht als menschlich erprobt dokumentiert. |

## Organisation

- [ROADMAP.md](ROADMAP.md): langfristige Bereiche, aktueller Stand und offene Teamentscheidungen
- [TODO.md](TODO.md): konkrete Aufgaben mit Status, Kriterien, Priorität, Zuständigkeit und Issue-Feld; historische Einträge bleiben erhalten
- [JOURNAL.md](JOURNAL.md): Arbeitsjournal mit KI-Nachweis
- [AGENTS.md](AGENTS.md): Regeln für KI-Agenten
- [TESTING.md](TESTING.md): tatsächlich ausgeführte Prüfungen und offene manuelle Tests
- [THIRD_PARTY.md](THIRD_PARTY.md): externe Abhängigkeiten und Lizenzhinweise

## Neuentwicklung und Lizenz

Das Grundspiel ist eine Neuentwicklung mit Python und Pygame. Es wird kein Ursprungsprojekt als Spielgrundlage verwendet. Die Grafiken werden mit Zeichenfunktionen erstellt; externe Bilddateien sind nicht nötig. **Offen:** Lizenz für den neu erstellten Projektcode.

Pygame ist eine externe Bibliothek; siehe [THIRD_PARTY.md](THIRD_PARTY.md). Bei weiteren Bibliotheken oder Assets Herkunft und Lizenz prüfen und erforderliche Hinweise erhalten.

## Installation

Voraussetzungen: **Python 3.13 (64 Bit)** und VS Code mit der Microsoft-Python-Erweiterung. Python gibt es auf [python.org](https://www.python.org/downloads/windows/). Für Pygame 2.6.1 wird hier Python 3.13 verwendet; die dokumentierte Windows-Installation setzt ein passendes Binärpaket voraus. Bei einem bereits installierten Python 3.14 zusätzlich Python 3.13 einrichten.

Im Projektordner das VS-Code-Terminal öffnen und unter Windows/PowerShell ausführen:

```powershell
py -3.13 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

Falls `py` nicht verfügbar ist, den Pfad zur installierten Python-3.13-`python.exe` anstelle von `py -3.13` verwenden. Wenn `python --version` bereits 3.13 meldet, funktioniert auch `python -m venv .venv`.

Die einzige zusätzliche Python-Abhängigkeit ist `pygame==2.6.1`. SQLite wird über Pythons mitgeliefertes Modul `sqlite3` verwendet und benötigt keinen Datenbankserver. Die virtuelle Umgebung muss nicht aktiviert werden; die Befehle verwenden ihren Interpreter direkt. Die Einrichtung einer virtuellen Umgebung ist in der [Python-Dokumentation](https://docs.python.org/3.13/library/venv.html) beschrieben.

## Startanleitung

Auf dem bereits eingerichteten lokalen Rechner ist auch die portable Testlaufzeit vorhanden:

```powershell
.\.tools\python\python.exe main.py
```

Diese Laufzeit ist nicht im Git-Repository enthalten. Auf einem anderen Rechner zuerst die obige Installation durchführen und anschliessend starten:

```powershell
.\.venv\Scripts\python.exe main.py
```

In VS Code mit `Strg+Umschalt+P` → `Python: Select Interpreter` den Interpreter `.venv\Scripts\python.exe` auswählen. Danach lässt sich `main.py` über den Python-Startbutton oder mit F5 und der beiliegenden Konfiguration **Snake starten** ausführen. Die Microsoft-Erweiterung Python Debugger wird für F5 benötigt.

Auf macOS/Linux (noch nicht auf diesen Plattformen getestet): `python3.13 -m venv .venv`, danach `.venv/bin/python -m pip install -r requirements.txt` und `.venv/bin/python main.py`.

Bei `No module named pygame` die Abhängigkeiten mit genau dem Interpreter installieren, mit dem das Spiel gestartet wird. Bei `No available video device` in einer lokalen Sitzung mit grafischem Desktop starten.

## Spielregeln

- Im Hauptmenü **Spielen**, **Highscores**, **Einstellungen** oder **Beenden** wählen.
- Menüs mit der Maus oder **↑/↓, Tab, Umschalt+Tab und Enter/Leertaste** bedienen. **ESC** führt aus Untermenüs zum Hauptmenü zurück; im Pausenmenü setzt ESC die Runde fort.
- **Pfeiltasten oder WASD:** Richtung ändern. Die Schlange bewegt sich automatisch auf dem 24 × 20 grossen Raster.
- Direkte Umkehr ist gesperrt. Pro Bewegungsschritt wird höchstens ein gültiger Richtungswechsel angenommen; sehr schnelle weitere Eingaben bis zum nächsten Schritt werden ignoriert.
- **Roter Apfel:** ein Segment Wachstum und ein Punkt. Der nächste Apfel erscheint ausschliesslich auf einer freien Zelle.
- Eine Kollision mit Wand oder Körper beendet die Runde. Eine Schwanzzelle darf betreten werden, wenn sie im selben Schritt frei wird.
- **ESC oder P:** pausieren/fortsetzen. Das Pausenmenü bietet zusätzlich Neustart und Hauptmenü. Bei Fokusverlust pausiert das Spiel automatisch und muss bewusst fortgesetzt werden.
- Nach Game Over Namen eingeben und mit **Enter** im Namensfeld oder **Punktestand speichern** in die Highscore-Liste eintragen. Danach **Neu starten** oder **Hauptmenü** wählen. Erneutes Speichern derselben Runde ist gesperrt. Ungespeicherte Ergebnisse werden beim Verlassen oder Neustart verworfen.
- Jede neue Runde beginnt mit drei Segmenten und null Punkten.
- Ist das gesamte Brett gefüllt, endet die Runde erfolgreich und kann neu gestartet werden.
- Zum Beenden das Fenster schliessen.

## Einstellungen

| Schwierigkeit | Bewegung pro Rasterzelle |
|---|---|
| Einfach | 180 ms |
| Normal | 120 ms |
| Schwer | 75 ms |

Auswahl im Einstellungsmenü mit Klick oder Enter bestätigen; die Markierung zeigt die gewählte Schwierigkeit. Sie gilt für die folgenden Runden in derselben App-Sitzung. Beim nächsten App-Start ist wieder Normal gewählt. Die Highscore-Liste gilt gemeinsam für alle drei Schwierigkeitsgrade.

## Highscores und Speicherung

Die echte SQLite-Datei entsteht beim ersten Start unter **`data/highscores.sqlite3` im Projektordner**. Der Pfad hängt vom Standort des Projekts ab, nicht vom aktuellen Terminalverzeichnis. Der Ordner `data/` wird von Git ignoriert; persönliche Spielstände werden nicht mit einem Commit veröffentlicht.

- Gespeichert werden freiwillig eingegebener Spielername, Punkte und ein UTC-Zeitstempel. Keine Anmeldung oder Netzwerkverbindung erforderlich.
- Namen müssen nach Entfernen äusserer Leerzeichen 1–16 Zeichen enthalten. Erlaubt sind Buchstaben, Zahlen, Leerzeichen, Bindestriche und Unterstriche. Leere Namen, Steuerzeichen und andere Zeichen werden abgewiesen.
- **Highscores** zeigt die besten zehn Einträge: Punkte absteigend, bei Gleichstand älterer UTC-Zeitstempel zuerst; bei identischen Zeitstempeln entscheidet die Einfügereihenfolge. Die Anzeige nennt das Datum in UTC.
- Während des Spiels und bei Game Over wird der bisher gespeicherte Rekord angezeigt. Ein neuer Rekord zählt dauerhaft erst nach erfolgreichem Speichern.
- Bei Datenbankfehlern bleibt das Spiel spielbar und zeigt eine Meldung. Fehlerhafte oder gesperrte Datenbanken werden nicht gelöscht oder durch erfundene Einträge ersetzt. Nach Behebung über Highscores oder Speichern erneut versuchen.

Für eine Sicherung das Spiel schliessen und die Datei kopieren. Auf einem zweiten Gerät für die Übernahme die Datei in dessen `data/`-Ordner legen. Eine leere Installation beginnt mit einer leeren Liste.

## Aufbau

```text
main.py                 Einstiegspunkt
snake_game/
  model.py              Game, Snake, Direction, GameState; Regeln ohne Pygame
  controls.py           InputHandler; Spiel-, Menü- und Texteingabe
  menus.py              Screen und UiState; Navigation, Fokus und Namenseingabe
  scores.py             ScoreStore; echte SQLite-Speicherung und Validierung
  app.py                SnakeApp; verbindet Regeln, Menüs, Datenbank und Zeit
  view.py               GameView; Arcade-Oberfläche und Animationen
  effects.py            Begrenzte Partikeleffekte ohne Einfluss auf Spielregeln
  settings.py           GameConfig und Difficulty; Layout und Geschwindigkeiten
tests/
  test_model.py          Regeltests ohne Grafikabhängigkeit
  test_app.py            Eingabe- und Integrationstests mit SDL-Dummy-Anzeige
  test_scores.py         SQLite-Dateitests in temporären Verzeichnissen
  test_view.py           Rendering-Invarianten, Interpolation und Partikelgrenzen
```

Die Logik verwendet Rasterkoordinaten; nur die Darstellung rechnet in Pixel um und interpoliert zwischen Schritten. Die Anwendung rendert mit bis zu 60 Bildern pro Sekunde und steuert die Logik mit festen Zeitschritten. SQLite-Abfragen finden bei Menü-/Speicheraktionen statt, nicht pro Bild. Diese Trennung erlaubt spätere Erweiterungen, ohne jetzt zusätzliche Spielsysteme einzubauen.

## Tests

```powershell
.\.venv\Scripts\python.exe -m unittest discover -v
```

Ergebnisse, Grenzen und manueller Testplan stehen in [TESTING.md](TESTING.md). Der neue Testlauf vom 23.10.2026 ist zusätzlich in [JOURNAL.md](JOURNAL.md) dokumentiert: 18 Modell-, 40 App-/Eingabe-, 18 SQLite- und 7 Darstellungs-/Effekttests. Die menschliche Abnahme durch Robin und Silvan ist noch offen. F5, ein zweites Gerät und die früheren Bild-/Performance-Prüfungen wurden bei der heutigen Organisationsarbeit nicht erneut praktisch geprüft.

## Zusammenarbeit auf GitHub – Vorschlag

1. Pro abgegrenzter Aufgabe ein Issue mit TODO-ID, Beschreibung, Abschlusskriterien und Testplan erstellen. Zuständigkeit erst nach Teamabsprache vergeben und in Issue und TODO gleich halten.
2. Pro ausdrücklich beauftragter Aufgabe einen passenden Branch verwenden, beispielsweise `docs/ORG-01-projektorganisation`. Den Ausgangsbranch entsprechend dem tatsächlichen Repository-Stand wählen; keine fremden Änderungen überschreiben.
3. Kleine, zusammenhängende Commits mit aussagekräftigen Nachrichten erstellen, etwa `docs: Roadmap und Projektorganisation aktualisieren` oder `test: bestehende Menünavigation prüfen`. Commit, Push und Merge benötigen jeweils einen ausdrücklichen Auftrag.
4. Einen Pull Request mit Issue-Verweis, Änderungen, tatsächlich ausgeführten Tests und offenen Problemen erstellen. Ein anderes Teammitglied prüft ihn vor dem Zusammenführen. Branch-Schutz für `main` mit Review-Pflicht nach Möglichkeit einrichten.
5. Robin und Silvan verwenden jeweils ihr eigenes GitHub-Konto und ihre korrekte Git-Autoridentität. Gemeinsame Arbeit mit Zustimmung über `Co-authored-by` und im Journal dokumentieren. Bei Squash-Merges beteiligte Autoren erhalten. Issues, PRs und Journal sollen die tatsächlichen Beiträge beider Personen nachvollziehbar machen. Von der KI erstellten Code als KI-Beitrag ausweisen; keine menschliche Programmierleistung behaupten, die nicht erbracht wurde.
6. Nach Prüfung TODO und Journal aktualisieren. Fehler mit Reproduktionsschritten, erwartetem und tatsächlichem Verhalten als Issue erfassen. KI-Einsatz im Journal und im betreffenden PR nennen; menschliche Prüfung festhalten.

Die Beschreibung ist ein Vorschlag und erstellt selbst keine Issues, Branches, PRs oder GitHub-Einstellungen. Die lesende Issue-Suche am 23.10.2026 lieferte für das Repository keine Treffer; deshalb sind derzeit keine konkreten Issue-Nummern in TODO.md verknüpft. Bereits tatsächlich durchgeführte Git-Arbeiten bleiben im Journal dokumentiert.

## Ablauf für zukünftige Funktionen

1. Robin und Silvan entscheiden und beauftragen den gewünschten Umfang.
2. Codex hält einen grundlegenden Beschluss in ROADMAP.md fest; ungeklärte Bereiche bleiben offen.
3. Für die beschlossene Funktion entstehen konkrete TODO-Aufgaben mit überprüfbaren Kriterien und bekannten Zuständigkeiten.
4. Codex prüft die Integration in die bestehende Architektur, setzt den Auftrag um und führt passende Tests aus.
5. TODO und JOURNAL werden automatisch aktualisiert, ROADMAP und README bei Bedarf. Ausstehende menschliche Tests bleiben klar offen.
6. Nach eurer Prüfung erfolgen Commit, Push oder Merge nur auf euren ausdrücklichen Auftrag.

## Noch zu klären

- Genauer Schulauftrag und Bewertungsraster; im Repository nicht vorhanden
- Weitere Aufgabenverteilung und Prioritäten zwischen Robin und Silvan
- Lizenz des neuen Projektcodes
- Schulische Vorgaben zum KI-Einsatz
- Pflichtumfang, Abgabetermin sowie Präsentations- und Fachgesprächsvorgaben
- Ergebnisse der noch offenen gemeinsamen menschlichen Abnahme
