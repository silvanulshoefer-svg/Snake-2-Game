# Gegner für Runde 1–5 – 26.10.2026

Der Roguelike-Modus enthält genau einen Gegnertyp pro Runde: **Stachelmine, Wanderkäfer, Verfolger, Zeitbombe, Apfeldieb**. Runden 6–20 bleiben ohne Gegner/Bosse. Klassisches Snake, dessen Highscores, Skins, Hintergründe, Raster und Input-Queue bleiben erhalten. Der aktuelle Rundenplan umfasst 20/40/60 Sekunden pro Runde und insgesamt **740 Sekunden / 12:20 Minuten** aktive Spielzeit; [ROGUELIKE.md](ROGUELIKE.md) enthält die genaue Verteilung.

## Verhalten und Warnungen

| Runde | Typ | Mechanik |
|---|---|---|
| 1 | Stachelmine | 1,1 s gelbe Spawnwarnung, danach 2,1 s stationäre Gefahr. Verschwindet für 0,35 s; neuer Standort erhält eine neue Warnphase. Ein vollständiger Zyklus dauert 3,55 s statt vorher 5,1 s. |
| 2 | Wanderkäfer | Nach Spawnwarnung ein Raster-Schritt alle ca. 0,533 s. Nach drei ausgeführten Schritten plant er zufällig eine freie Rechts- oder Linkskurve, am Rand kehrt er um. Eine inzwischen blockierte Körperzelle führt zum Warten statt zum Hineinspringen. |
| 3 | Verfolger | Nach Spawnwarnung ein angekündigter Schritt alle ca. 0,567 s auf den vorausliegenden Weg der Schlange zu. Ziel ist der Kopf plus höchstens zwei Felder in seiner aktuellen Richtung, am Rand begrenzt. Bevorzugt die Achse mit grösserem Abstand; keine diagonalen Schritte oder Teleportation. |
| 4 | Zeitbombe | Nach Spawnwarnung 3 s sichtbarer Countdown. Ganzer späterer Bereich von Anfang an markiert; letzte 1,3 s auffälliger. Explosion 0,7 s auf genau neun Kreuzfeldern (Mitte und je zwei Felder in vier Richtungen), danach 0,5 s Pause und neuer sicherer Spawn. Ein vollständiger Zyklus dauert 5,3 s statt 7,5 s. |
| 5 | Apfeldieb | Nach Spawnwarnung alle 0,5 s ein Raster-Schritt zum aktuellen Apfel. Nicht tödlich; bei Ankunft wird nur die Nahrung ersetzt. Guthaben, Rundenäpfel, Score und Länge werden durch Diebstahl nicht geändert. |

Alle drei mobilen Typen legen pro Sekunde **50 % mehr Schritte** zurück als vorher; die Intervalle wurden durch 1,5 geteilt. Minenstandorte wechseln rund **44 %**, Bombenzyklen rund **42 % häufiger**. Diese Werte gelten bei fortlaufender aktiver Simulation und sicherem freien Spawn; blockierte Bewegungen oder fehlender Spawnplatz führen weiterhin zum Warten. Der schnellere Apfeldieb erhöht die Konkurrenz um Nahrung und bleibt ungefährlich. Unterschiedliche Verhaltensweisen bedeuten keine garantierte mathematisch gleiche Schwierigkeit; das Spielgefühl der neuen Werte wird separat in BAL-03 beurteilt.

Die übrigen vier Typen töten bei Kontakt mit aktiven Gefahrenzellen. Die ursprüngliche Todesanimation läuft, anschliessend endet der ganze Run. Der Körper wird bei Gegnerbewegungen berücksichtigt; bewegliche Gegner springen nicht unangekündigt auf bestehende Körpersegmente. Der angekündigte nächste Schritt bleibt während eines vollständigen Bewegungsintervalls sichtbar. Der Apfeldieb weicht auch dem Kopf aus.

**Gelbe hohle Markierungen** sind Vorwarnungen und noch ungefährlich. **Rot umrandete Felder** sind aktuelle tödliche Flächen. Die Bombenexplosion verwendet exakt die zuvor angekündigten Zellen, ohne versteckte Kollisionsradien. Der Dieb besitzt türkise Ecken und ein kleines Apfelsymbol. Alle Anzeigen bleiben innerhalb des unveränderten Bretts.

Die Figuren werden einheitlich **35 % grösser** gezeichnet. Eine Mine beziehungsweise ein beweglicher tödlicher Gegner belegt weiterhin genau die sichtbar rot markierte Rasterzelle; die grössere Zeichnung füllt diese jetzt stärker aus. Einzelne dekorative Spitzen können über deren Rand reichen, lösen in Nachbarzellen aber keine Treffer aus. Beim Seeigel wurden bis zu sechs logische Pixel Spitzenüberhang gemessen; die Randberechnung enthält zusätzliche Reserve. Am Brettrand wird ausschliesslich die Zeichnung nach innen versetzt; Rasterposition, Warnung und Trefferzelle bleiben unverändert. Die Bombe nutzt als einzige grössere Trefferfläche die vollständig angekündigten neun Zellen. Dadurch entstehen keine unsichtbaren zusätzlichen Nachbartreffer.

## Faire Platzierung und lange Schlangen

Jede Kandidatenzelle muss im Brett liegen, frei von Schlange und Apfel sein und mindestens vier Manhattan-Schritte vom Kopf entfernt liegen. Die drei unmittelbar vorausliegenden Felder werden zusätzlich ausgeschlossen. Bei der Bombe gilt dies für die gesamte Kreuzfläche; sie wird deshalb mit ausreichend Randabstand erzeugt.

Nach Ablauf der Spawnwarnung wird dieselbe Sicherheitsprüfung erneut ausgeführt. Ist der Bereich inzwischen belegt oder dem Kopf zu nahe, erscheint dort keine Gefahr; der Gegner wartet und versucht erneut eine sichere Platzierung. Fehlt bei einer langen Schlange Platz, gibt es keinen gefährlichen Ersatzspawn. Wiederholung frühestens nach 0,5 s. Ein neuer Minen-/Bombenstandort unterscheidet sich vom vorigen.

Neue Nahrung wird im Roguelike bei Bedarf ausserhalb reservierter Gegner-/Warnflächen platziert. Der Dieb reserviert ausschliesslich seine aktuelle Zelle: Würde sein geplantes Zielfeld reserviert, würde ein Apfel vor seinem Erreichen verschwinden. Gibt es auf einem nahezu vollen Brett vorübergehend keinen sicheren Nahrungsplatz, wartet die Platzierung bis zum nächsten aktiven Tick. Dadurch wird weder Nahrung in die Schlange gelegt noch ein zusätzlicher Vollbrett-Sieg ausgelöst.

## Aufbau und Lebenszyklus

- `scripts/enemies/enemy_balance.gd`: zentrale Zuordnung Runde → Typ und alle Balancingwerte.
- `enemy_base.gd`: faire Platzierung, Vorwarnung, gemeinsame Phasen und sichere kardinale Bewegung.
- `mine_enemy.gd`, `beetle_enemy.gd`, `chaser_enemy.gd`, `bomb_enemy.gd`, `thief_enemy.gd`: jeweils eigenes Verhalten.
- `enemy_director.gd`: genau eine Instanz; `start_round`, `advance_time`, `hits_snake`, `reserved_cells`, `snapshot`, `clear`. Meldet `lethal` und `food_stolen`, verändert weder Regeln noch Food/Wallet selbst.
- `scripts/game_controller.gd`: verbindet aktive Runden mit dem Director, reagiert auf Ereignisse und ersetzt Nahrung. Verwendet für Gegnerkontakte die bestehende Todesanimation.
- `scripts/presentation/enemy_view.gd`: reine `Node2D`-Zeichnung als Kind der vorhandenen Brettansicht, mit derselben Transformation/Zellgeometrie. `present(snapshot, background_id)` und `clear()`; keine Physik oder eigene Timer/Tweens.
- `scripts/data/enemy_appearance_catalog.gd`: 30 kosmetische Varianten und ein thematischer Fallback für spätere Einträge.

Ein neuer Run oder Rundenstart setzt den Director neu auf. Nach erfolgreichem Abschluss, Tod, Hauptmenü oder Moduswechsel werden Gegner und Zeichnung vollständig entfernt. Bei Pause finden keine Gegnerticks statt; die Ansicht verwendet unverändert dieselbe Snapshot-Zeit. Auch Blinken, Countdown und Bewegungsankündigung stehen damit still.

Der Rundentimer zählt weiterhin echte vollständige Frame-Zeit. Gegner nutzen dagegen dieselbe begrenzte aktive Simulationszeit wie die bestehende Schlange: höchstens ein Snake-Bewegungsintervall pro Frame. Zusätzlich überschreitet ein Gegnertick höchstens eine Phasen-/Bewegungsgrenze. Dies verhindert, dass nach einem langen Frame eine Warnung und mehrere Angriffe ungesehen nachgeholt werden. Unter sehr niedriger Bildrate wird dadurch die Gegneraktion langsamer, während der Rundentimer korrekt weiterläuft. Bei einem Ablauf am selben aufgelösten Zeitpunkt hat der Rundenabschluss Vorrang. Bei normaler Bildrate zählen die Gegner ihre aktiven Frame-Deltas ohne besondere Frameabhängigkeit.

## Darstellung pro Welt

| Welt | Mine | Käfer | Verfolger | Bombe | Dieb |
|---|---|---|---|---|---|
| Cyber Neon | Elektronische Mine | Laufroboter | Sicherheitsdrohne | Energiebombe | Sammelroboter |
| Dschungel | Stachelblüte | Blattkäfer | Raubtier | Samenkapsel | Affe |
| Weltraum | Weltraummine | Weltraumdroide | Tentakel-Alien | Plasmaladung | Sammler-Alien |
| Retro Pixel | Pixel-Mine | Pixel-Käfer | Pixel-Monster | Pixel-Bombe | Pixel-Dieb |
| Vulkan | Lavastein | Lavakäfer | Feuergeist | Vulkanausbruch | Feuerkobold |
| Unterwasser | Seeigel | Krabbe | Raubfisch | Unterwassermine | Apfelfisch |

Formen, Motive, Konturen und sparsame Snapshot-Animationen unterscheiden die Designs. Die sechs Hintergründe verwenden dieselben logischen Gefahrenzellen. Ein Hintergrundwechsel berührt keinen Director-Zustand. Es wurden keine Platzhalterbilder, externen Sprites oder neuen Bibliotheken eingeführt.

Die [native Übersicht aller 30 Varianten](../docs/enemies/overview.png) zeigt vergrösserte Ausschnitte der tatsächlichen Godot-Ausgabe. Die gezeigten Positionen sind reine Darstellungsfixtures; Mechanik und Kontakte werden separat getestet. Die Übersicht ist Dokumentation und keine zusätzliche Spieltextur.

## Balancing anpassen und später erweitern

In `enemy_balance.gd` lassen sich `VISUAL_SCALE`, `MOBILE_SPEED_FACTOR`, die drei Bewegungsintervalle, `BEETLE_TURN_STEPS`, `CHASER_LOOKAHEAD_CELLS`, `SPAWN_WARNING_SECONDS`, `SPAWN_RETRY_SECONDS`, `SAFE_HEAD_DISTANCE`, `SAFE_FORWARD_CELLS`, Minenzeit/-pause sowie Bomben-Countdown, Dringlichkeitsgrenze, Explosionsdauer/-radius und Pause ändern. `MIN_MOVE_WARNING_SECONDS` hält die getestete Untergrenze für angekündigte Bewegungen fest; aktuell sind alle Intervalle mindestens 0,5 s. Die Darstellung liest die Dringlichkeit aus dem Bombensnapshot und zeichnet dessen tatsächliche Zellen; sie enthält keine zweite Warnzeit- oder Radiuskonfiguration. Nach Änderungen die Gegner-/App-Tests ausführen und Reaktionszeit mit echten Runden beurteilen.

Für spätere Gegner eine eigene Verhaltensklasse und explizite Rundenzuordnung ergänzen; Director und Katalog gezielt erweitern. Der Katalog liefert auch ohne individuelle Variante die Palette und Motive der Welt. Bossrunden 10/20 bleiben bisher reine Metadaten. Es sind keine Bossbedingungen, Gegnerkombinationen, Power-ups oder Käufe implementiert.

## Kurze manuelle Prüfung

1. Klassisch starten: normale Steuerung, Apfel, Pause und Highscores ohne Gegner prüfen. Über das Banner Roguelike wählen.
2. Runde 1: `00:20`, freie angekündigte Mine. Warnfeld betreten und verlassen; dort darf während Warnung keine plötzliche Mine auf der Schlange entstehen. Aktive Mine gezielt berühren: Todesanimation, Game Over, neuer Run mit Guthaben null.
3. Runde 2/3 über echte Übergänge erreichen. Schnelle Patrouille mit häufigeren Kurven/Randumkehr und vorausschauende Verfolgung vergleichen. Mehrere schnelle Turns sowie Pause mitten in einer Bewegungsankündigung prüfen. Der bereits angekündigte Schritt darf durch eine neue Schlangenrichtung nicht überraschend ersetzt werden.
4. Runde 4: ab Countdown alle neun Kreuzfelder erkennen. Während Warnung ungefährlich; während Explosion genau diese Felder tödlich. Diagonale und dritte Felder ausserhalb der Arme bleiben sicher. Vor und während der Explosion pausieren, warten und fortsetzen; nichts darf im Hintergrund ablaufen.
5. Runde 5: Dieb einen Apfel zuerst erreichen lassen. Neuer Apfel frei; eigene Werte/Länge unverändert. Selbst vorher fressen: wie bisher genau ein Segment und je ein Zählerpunkt. Kontakt zum Dieb muss ungefährlich bleiben.
6. Nach jeder Runde auf Abschluss warten: kein Gegner-/Explosionsrest, keine automatische Fortsetzung. Nächste Runde mit drei Segmenten, passendem Gegner und erhaltenem Guthaben. Runde 6 muss `00:40` und keine Gegner zeigen; 10/20 je `01:00`, noch ohne Boss. Keine Runde 21.
7. Alle sechs Welten, mehrere Skins, kleine/maximierte Fenster und eigene DPI prüfen. Längere Schlangen und unterschiedliche Schwierigkeiten auf faire Warn-/Reaktionszeit beurteilen. Nur tatsächlich ausgeführte Prüfungen, Person, Gerät und Ergebnisse im Journal nachtragen.

Automatisierte Tests, native Bildnachweise, zwischenzeitliche Fehler und bekannte Grenzen stehen in [TESTING.md](TESTING.md). Die subjektive Spiel-/Balancingbeurteilung des geänderten Stands ist BAL-03 in [TODO.md](../TODO.md); frühere Rückmeldungen bleiben dort separat erhalten.
