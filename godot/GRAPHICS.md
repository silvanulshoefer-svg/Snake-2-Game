# Arcade-Darstellung und Grafikoptionen

## Comic-PNGs für Gegner – 18.11.2026

Die 17 normalen Gegner `mine`, `beetle`, `chaser`, `bomb`, `thief`, `frost`, `laser`,
`teleport`, `spider`, `poison`, `rammer`, `illusionist`, `summoner`,
`projectile_hunter`, `arsonist`, `electric_beetle` und `gravity_core` verwenden ihre
sechs transparenten Welt-PNGs aus `assets/bosses/comic/Snake_Comic_Enemies/enemies/`.
`enemy_comic_assets.gd` ordnet die Spielwelten zu und lädt jede Textur einmal gemeinsam;
`EnemyView` stellt die Figuren als zentrierte, linear gefilterte `Sprite2D` dar. Die
Manifest-Zielgrössen und das Seitenverhältnis bleiben massgeblich. Warnungen,
Skriptanimationen, Status-/Countdown-Overlays, Explosionen und die vorhandene
Kollisionsgeometrie bleiben getrennt von der Figurendarstellung. Schatten-Schlange,
Maschinenwurm und Chaos-Hydra wurden nicht umgestellt.

## Festes Comic-Redesign 16:9 – 04.11.2026

Die Projekt-Referenz ist **1920×1080** (`window/stretch/mode=canvas_items`, `window/stretch/aspect=keep`). Das native Fenster bleibt wie bisher veränderbar; Spiel und Canvas werden proportional skaliert und bei abweichenden physischen Formaten zentriert lettergeboxt. Die gespeicherten Fenster-/Randlos-/Exklusivmodi, VSync und F11 bleiben unverändert. Vorgabefenster weiterhin1280×720.

Die sechs lokalen Weltbilder sind1322×1190 (nahe10:9), ohne eingebranntes Raster. Sie werden vollständig und proportional mittig eingepasst; dunkle Clear-/Themenfarben füllen freie 16:9-Ränder. Das tatsächliche Board bleibt24×20 mit quadratischen Zellen und exakt programmatisch ausgerichtetem Raster. Seine visuelle Grösse wird auf das dokumentierte leere Mittelrechteck der Weltgrafiken begrenzt, damit Rahmen und Dekoration sichtbar bleiben. Das ist nur Darstellung; logische Rasterzellen, Kollisionen und Speicherformat bleiben unberührt.

Die vorhandenen Menüs erhalten die sechs Weltgrafiken als Canvas-Hintergrund. Settings, Moduswahl, Skin-Galerie, Shop, Pause, Game Over und Sandbox behalten ihre Controls und Aktionen; gemeinsame native Theme-StyleBoxes liefern dunkle Konturen, gelbe Primäraktionen und cyanfarbene Weltakzente. Es wurden keine UI-Grafiken erzeugt.

## Sieben Fähigkeiten und feste HUD-Slots – 31.10.2026

`active_ability_art.gd` ergänzt prozedurale Motive zu den bestehenden Skins und sechs Hintergrundwelten. Es übernimmt keine fremden Assets und erzeugt keine Nodes, Texturen, Shader oder eigenen Gameplaytimer je Effekt. Die Darstellung liest bestätigte Zustände aus Manager, Director und Controller; sie vergibt keine Ladungen, Treffer oder Apfelbelohnungen.

| Fähigkeit | Darstellung |
| --- | --- |
| Frostwelle | Hellblauer expandierender Ring und kleine Schneekristalle; transparente Eiskontur auf getroffenen Gegnern, begrenzte Splitter beim Auftauen. |
| Zeitlupe | Schwache blau-violette Bretttönung und 14 dezente bewegte Zeitmotive; die Rasterzellen und Angriffe bleiben lesbar. |
| Schockwelle | Violetter expandierender Energieimpuls mit kurzen elektrischen Motiven und endlichem Feedback entfernter Projektile. Die Wirkung erfolgt vor der sichtbaren Ausbreitung. |
| Rückspulung | Tatsächliche Körperzustände werden je 0,07 s entlang des alten Weges rückwärts interpoliert; höchstens vier transparente türkis-violette Nachbilder. Portalpfade bleiben getrennt. |
| Phönix | Gold-orange Flammenwirbel, eine kurze Vogelsilhouette und goldener Schutzring; Stufe 3 behält den Schimmer während ihrer fünf Schutzsekunden. |
| Raubtier | Roter Kopfschimmer, helle Augen, sieben kleine Energiemotive und begrenzter Zerstörungsimpuls bei besiegten normalen Gegnern. |
| Doppelgänger | Halbtransparenter blau-violetter Körper mit heller Kontur und eigenen Augen; drei getrennt interpolierte Segmente, Beschwörungsimpuls, Geisterpartikel und 0,35 s Auflösung. |

Höchstens **zwölf** kurzlebige neue Ereignisse, vier Rückspurnachbilder und ein geteilter Umfang von höchstens 64 Ereignispartikeln bestimmen den Zeichenaufwand. Wellen verwenden einen vorberechneten konstanten Einheitskreis mit 64 Abschnitten und ohne statischen Laufzeitcache; Zeichenpfade werden an der Brettfläche abgeschnitten. Schatten- und Geisterpfade besitzen zusätzlich eine feste Segmentobergrenze; der tatsächliche Doppelgänger hat drei Segmente. Der vollständige Spielerkörper verwendet weiterhin die vorhandene SnakeArt-Interpolation. Es entstehen keine überlappenden Bewegungs-Tweens. Wegsuche und Kollisionsprüfung bleiben an logische Spielschritte gebunden. Tatsächliche native Bild- und Leistungsprüfungen sowie ihre Grenzen stehen in [TESTING.md](TESTING.md); diese festen Budgets sind keine pauschale FPS-Zusage.

Frost hält die betroffene Körperbewegungsinterpolation und deren lokale Akzente an, während bereits aktive Projektile weiterlaufen. Zeitlupe skaliert deren eigene Fortschritte sowie die betreffenden Gegneruhren; sie verwendet keine globale Engine-Zeitskalierung. Betäubung besitzt ein eigenes dezentes umlaufendes Motiv. Beim Ende eines Status geht die Darstellung vom gehaltenen Fortschritt weiter. Spielerbewegung, Apfelflug, HUD und Rundentimer behalten ihr eigenes Tempo. Pause friert auch unfertige neue Effekte ein; Rundeende, Neustart und Hauptmenü leeren die temporären Darstellungszustände.

`ability_status_view.gd` zeigt sieben dauerhaft zugeordnete Plätze: **1 Frost**, **2 Zeitlupe**, **3 Schock**, **4 Rückspulung**, **5 Raubtier**, **6 Doppelgänger**, **7 reserviert**. Symbole werden direkt gezeichnet; Seltenheitsfarbe, Stufe, Ladungen oder Countdown bleiben als Text erkennbar. Gesperrte Plätze zeigen Schloss/fehlenden Besitz, aktive Fähigkeiten eine dezente Hervorhebung. Breite Ansichten verwenden zwei Slotspalten in der Seitenkarte, kompakte Ansichten eine Reihe mit sieben Plätzen in der vorgesehenen HUD-Fläche. Schild, Portal, Shift-Graben und passiver Phönix stehen daneben beziehungsweise darunter; der Schildladebalken endet vor der Portalzeile. Die zusätzliche Fläche wird beim Brettlayout berücksichtigt, damit kein Slot das Spielfeld verdeckt. Das bestehende Boss-HUD bleibt erhalten. Regeln, Tasten und Preise: [SHOP.md](SHOP.md).

**Graben (31.10.2026, BURROW-01 bis BURROW-04 und anschliessende Balanceanpassung):** Ein eigenes prozedurales `burrow_art.gd` färbt dieselbe verbundene Körpergeometrie nach den Tiefen der einzelnen Segmente. Der Kopf bleibt als dunkle Silhouette mit violetter Kontur, Augen und Richtung sichtbar; die übrigen Segmente folgen dem tatsächlichen Rasterverlauf. Vorherige/aktuelle Tiefen werden über den bestehenden Bewegungsfortschritt weich gemischt. Shift und zeitgesteuertes Auftauchen besitzen zusätzlich einen kurzen 0,14-s-Übergang zwischen Rasterschritten. Kleine thematische Löcher öffnen sich an Ein-/Austritt, bleiben bis zum Durchgang des letzten Segments offen und blenden danach aus; Weltfarben passen auch zu Energie-/Unterwasserumgebungen. Seit der Erweiterung auf bis zu drei Verwendungen pro Runde gibt es höchstens sechs logische Löcher: Ein- und Austritte früherer Tunnel bleiben dadurch auch sichtbar, während lange Körpersegmente ihnen noch folgen und der Kopf erneut gräbt. Die begrenzten Zeichenpfade berücksichtigen diese sechs Öffnungen; die bisherige Animationsberechnung bleibt erhalten. Es entstehen keine Effekt-Nodes/Tweens je Segment.

Die Tiefenfarbe folgt einer geordneten Distanz entlang des Körpers, einschliesslich getrennter Portalpfade. Für die Farbabtastung wird in höchstens 14 Pixel Abstand gelesen; die tatsächlich gezeichnete Geometrie behält die bisherige Detailreduktion und ergänzt nur nötige Tiefenübergänge. Optionale Parameter im vorhandenen SnakeArt-Ribbon-/MultiMeshbau mischen Farben während des bestehenden Aufbaus. Normale Körper ohne Tiefenprofil verwenden dieselben Standardparameter wie zuvor. Die anfängliche Variante mit nachträglichem Meshlesen und räumlichen Abfragen war bei 240 Segmenten deutlich langsamer und wurde verworfen; tatsächliche Zwischenmessungen und Grenzen stehen in [TESTING.md](TESTING.md).

Das Fähigkeits-HUD behält Graben neben den sieben neuen Slots als weitere Statuszeile: violettes Symbol, Stufe, Shift, verbleibende Verwendungen als Rest/Maximum, bereit/verbraucht und verbleibende Felder beziehungsweise Sekunden. Nach der letzten abgeschlossenen Verwendung wird das Symbol ausgegraut; zu jeder neuen Runde zeigt es das vollständig aufgefüllte Kontingent. Die bisherigen Schild-/Portalzeilen bleiben erhalten. Schildring wird bei unterirdischem Kopf rein visuell gedämpft/ausgeblendet, während seine unveränderten Ladungen oberirdische Restsegmente schützen können. Regeln und Preise: [SHOP.md](SHOP.md).

**Goldapfel und Magnet (LUCK-01 bis LUCK-04,30.10.2026):** collectible_apple_art.gd zeichnet eine eigene konstante Apfelsilhouette mit metallischen Flächen, Reflexband, Blatt, transparentem Schimmer und drei Glitzerpunkten. Beim Fang Goldblitz/zehnMotive und schwebendes+5; normale Magnetfänge sechsdezenteMotive. Höchstens vierkurzeSammeleffekte und eine fliegende Frucht, keine neuen Nodes/Tweens/Shader. Der Controller führt apple_flight.gd mit derselben interpolierten Kopfposition wie BoardView fort; nach Richtungs-/Portalwechseln bleibt der Apfel kontinuierlich. Die Flugbewegung bleibt auch bei deaktivierten kosmetischen Animationen sichtbar, da sie den tatsächlichen Sammelzeitpunkt vermittelt. Rundenspiel/Pause besitzen den Flugzeitfortschritt; Grafik kann kein Guthaben auslösen. Sechs vorhandene Welten/Skins unverändert. Regeln/Preise: [SHOP.md](SHOP.md); tatsächlich geprüfte Bilder und Leistungsgrenzen: [TESTING.md](TESTING.md).

**Schutzschild und Wandportal (PU-01 bis PU-04,30.10.2026):** Neue rein prozedurale Effekte in ability_art.gd folgen der interpolierten Kopfposition: transparenter blauer Ring mit vier Energiepunkten, begrenzter Trefferblitz/Schockwelle und Ladeimpuls sowie zwei elliptische Portalwirbel in den sechs bestehenden Weltfarben. Höchstens acht kurzlebige Effektereignisse, keine Effekt-Nodes oder Shader. Portalpfade werden vor Rundung/Ribbonbau an der Spielfeldgrenze getrennt; globale Körperdistanz erhält Muster, Breite und nur den echten Schwanz. Der normale Pfad und die vorhandenen Skins bleiben ohne Portal unverändert. Kopf zuerst, folgende Segmente zellenweise, keine Verbindung durch das Brett. Der Fähigkeits-HUD zeigt Stufen, Restladungen/∞ und Schildladezeit/-fortschritt seitlich oder kompakt in der Fusszeile; bestehende Bossbalken/Steuerung bleiben erhalten. Keine Audioinfrastruktur vorhanden, deshalb kein Sound ergänzt. Architektur/Preise: [SHOP.md](SHOP.md); tatsächliche Bilder/Leistungswerte/Grenzen: [TESTING.md](TESTING.md).

Stand: **27.10.2026**, ARC-01 bis ARC-05. Alle 24×20 Rasterfelder, 18 Gegnertypen, 108 Weltformen, elf Skins und beide Spielmodi bleiben erhalten. Allgemeine Nutzerfreigabe des Redesigns durch «commit, push and merge» gemäss AGENTS (ARC-05/GIT-08). Konkrete Personen, Geräte, Dauer oder Einzelmethoden wurden nicht genannt; die vorgeschlagenen manuellen Einzelprüfungen bleiben ohne eigenen Nachweis.

**Folgeauftrag Maschinenwurm, 27.10.2026:** Runde10 ergänzt sechs eigenständige Bossformen, Gelenke/Panzer, pausierbare Intro-/Laser-/Phasen-/Überhitzungs-/Abschlussanimationen sowie ein responsives Boss-HUD. Architektur/Parameter in [BOSS.md](BOSS.md), aktuelle technische Nachweise in [TESTING.md](TESTING.md). BOSS-04 ist eine eigene noch offene menschliche Beurteilung; die obige Freigabe betrifft das vorherige Redesign.

**Finale Chaos-Hydra:** Sechs weitere eigenständige Bossformen mit4×4-Kern und drei2×2-Köpfen, animierten dekorativen Hälsen, rollenbezogenen Lade-/Schuss-/Beschwörungsakzenten und gestaffeltem Intro/Abschluss. Vorhandene Wurmgrafik bleibt erhalten;31 native Wurmbilder vor dessen separater Logikreparatur sind pixelgleich zur vorherigen Baseline geprüft. Aufbau und Parameter in [HYDRA.md](HYDRA.md), Prüfungen/Grenzen in TESTING.md. Eigene menschliche Beurteilung HYDRA-04/WORM-03 offen.

## Bedienung und Speicherung

**Hauptmenü → Einstellungen → Grafik & Anzeige** öffnet die Grafikseite.

| Option | Verhalten |
|---|---|
| Fenster | Frei vergrösserbares Fenster mit gemerkter Inhaltsauflösung. |
| Randlos | Godots `MODE_FULLSCREEN` füllt den aktuellen Bildschirm ohne Fensterrand. |
| Exklusiv | `MODE_EXCLUSIVE_FULLSCREEN`, sofern das native Fenstersystem eine eigene Implementierung bietet. Fehlende Unterstützung deaktiviert die Auswahl; gespeicherte Auswahl fällt auf randlos zurück. |
| Fensterauflösung | Die bestehenden physischen Fenstergrössen bleiben auswählbar. Die 16:9-Canvas bleibt bei allen Grössen unverzerrt; abweichende Fensterformate zeigen dunkle Letterbox-Balken. |
| VSync | Synchronisation ein/aus; der tatsächlich übernommene Treiberzustand wird zurückgelesen. |
| F11 | Aus allen Ansichten ins zuletzt gewählte Vollbild und zurück zur gemerkten Fenstergrösse; Tastaturwiederholung wird ignoriert. |

Im Vollbild ändert eine Auflösungsauswahl die gemerkte **Fenstergrösse** für die Rückkehr; Vollbild verwendet den aktuellen Bildschirm. Freies Fensterziehen merkt die neue Grösse nach 0,4 Sekunden; beim Beenden wird eine ausstehende Änderung gespeichert. Während eines F11-Wechsels wird vorübergehender Fokusverlust bis zu 0,3 Sekunden nachgeprüft; bleibender Fokusverlust pausiert weiterhin.

`user://display.cfg` enthält ausschliesslich `[display] mode`, `window_size` und `vsync`. Appearance/Moduswahl bleiben in `appearance.cfg`, Highscores in SQLite. Die Datei wird über eine temporäre Datei atomisch ersetzt. Unlesbare Dateien bleiben erhalten; Änderungen gelten dann für die Sitzung mit sichtbarer Meldung. Ungültige oder nicht mehr passende Auflösungen verwenden einen passenden Standard. Laden allein schreibt keine Datei. Standard: Fenster1280×720 mit VSync, soweit verfügbar. Der bisherige benutzerdefinierte Datenordner bleibt unverändert.

## Gemeinsames Interface

`ui/arcade_theme.gd` hält Farben, Abstände, Konturen, Schatten, Eingabefelder und native Buttonzustände zusammen. Installierte Systemschriften verwenden Segoe UI Variable Display/Bahnschrift/Segoe UI mit Arial-/Sans-Fallback; keine fremde Schriftdatei übernommen. `arcade_button.gd` ergänzt begrenzte Hover-, Klick- und Fokus-Tweens. Auswahl bleibt durch Kontur, Farbe und Markierung erkennbar.

Banner, Moduswahl, Skin-Galerie, Weltvorschauen, Einstellungen, Highscores, Pause, Game Over, Rundenergebnis und Sieg verwenden dieselbe Designsprache. Kurze Alphaübergänge verschieben keine Klickziele. Rote Äpfel/goldene Apfelmünzen, Namensfeld, Fokusnavigation und temporäre Testhilfe bleiben erhalten. Menübuttons bleiben bei Pause bedienbar.

## Responsives Brett und Ränder

Das Brett bleibt **24×20**, im Verhältnis 6:5 mit quadratischen Zellen. Lokale Koordinaten `Rect2(32,106,672,560)` und 28 Designeinheiten pro Zelle bleiben erhalten. `board_layout.gd` berechnet den grössten in den freien Platz passenden **ganzzahligen physischen Zellabstand**. Eine uniforme Bretttransformation gilt gemeinsam für Snake, Äpfel, Gegner, Warnungen, Effekte und Raster. Gittergrenzen liegen auf Pixelzentren.

Breite Ansichten verwenden rechts HUD-Karten. Kompakte/Hochformatansichten verwenden eine obere Leiste und einen unteren Bedienhinweis. Werte aktualisieren vorhandene Controls ohne Neuaufbau. Overlays werden im Fenster zentriert; Nichtspielmenüs nutzen ihre eigene proportionale Skalierung mit mindestens 16 Pixeln Aussenabstand. Live-Resize verändert weder Zellen, Richtungsqueue, Schrittfortschritt noch Timerzustand.

`world_environment.gd` erhält tatsächlichen Brett-Ausschnitt und vollständige Canvasgrenzen. Die sechs Weltbilder werden ganz eingepasst, nicht zugeschnitten; nicht vom Bild bedeckte Letterbox-Ränder bleiben dunkel. Neonimpulse, Blätter, Sterne, Pixel, Glut und Blasen liegen ausschliesslich in vier Aussenregionen. Ein zurückhaltender äusserer Rahmen ergänzt Tiefe. Dekoration erzeugt keine Spielfelder oder Kollisionen.

## Gegneranimationen

Alle sechs Weltformen jedes Typs bleiben erhalten; Weltpalette und Motiv werden auch für Animationen verwendet.

### Flüssige Rasterbewegung – 30.10.2026 / MOTION-01 bis MOTION-04

Zuvor wechselten die gezeichneten Körper sofort zur aktuellen Rasterposition; die Timeline ergänzte nur kleine lokale Bewegungs- und Drehakzente. Die neue `enemy_motion.gd` verwendet dasselbe Prinzip wie die Spielerschlange: vorherige und aktuelle bestätigte Position getrennt speichern und anhand des echten Schrittintervalls linear dazwischen zeichnen. Richtungswechsel verwenden den kurzen Winkelbogen. Das vorhandene Schlangenmodul selbst bleibt unverändert; die neue Komponente berücksichtigt stattdessen die unterschiedlichen Gegnerintervalle und unabhängigen Teilobjekte.

`enemy_view.gd` hält autoritative Geometrie und zusätzliche `visual_center`, `visual_rect`, `visual_angle` getrennt. Normale Körper, Schattensegmente, Wurmteile, Hydra-Kern/Köpfe, Projektile und Kreaturen besitzen eigene stabile Präsentationsspuren. Gelenke und Hälse verbinden die gezeichneten Posen; der Schattenkörper behält echte Rasterecken. Es wird nie auf eine lediglich angekündigte `next_cell` zugefahren. Teleports, Relokation und neue Spawnphasen setzen die passende Spur zurück. Stationäre Gegner erhalten keine künstliche Ortsbewegung.

Der Controller ergänzt ausschliesslich seine Renderkopie um den originalen Bewegungsresttimer `_motion.left`. Der öffentliche `phase_left` kann wegen eines früheren Projektil-/Feldablaufs kürzer sein und bleibt für die bestehende Spielplanung unverändert. Bossteile und Einheiten liefern ihre vorhandenen Fortschritts-/Schritttimer. Modellzeit und Renderdelta werden nicht doppelt addiert; eine fehlende Modelluhr in isolierten Präsentationsfixtures fällt auf Delta zurück. Es entstehen keine Bewegungs-Tweens und keine Änderungen an KI, Kollisionsregeln oder Attacken.

Während einer Bewegung liegt das Motiv kurz zwischen vorheriger und aktueller Zelle, höchstens innerhalb des jeweiligen bestätigten Schritts. Sämtliche Trefferentscheidungen bleiben sofort auf den echten Rasterfeldern. Seit ADJUST-01 werden normale Körper-/Zielraster, Bewegungspfade und Richtungspfeile in der Präsentation ausgelassen; logische Warn-/Gefahrfelder bleiben für KI/Kollision unverändert. Nur Spezialangriffe und Erscheinungswarnungen werden als gelbe Warnfelder gezeichnet, aktive Angriffe behalten ihre erkennbare Gefahrdarstellung. Pause hält auch unfertige visuelle Kanten an; Cleanup verwirft alte Spuren, damit Neustart/Rundenwechsel keine Bewegung übernehmen. Zeichnungen, Paletten und sechs Weltvarianten bleiben erhalten. Prüfungen und Grenzen unter MOTION und ADJUST in [TESTING.md](TESTING.md); allgemeine menschliche Freigabe MOTION-04 betraf die vorherige Bewegungserweiterung, ADJUST-05 bleibt separat offen.

### Bisherige typbezogene Akzente

**Verfolgerkurven (CHASER-01,30.10.2026):** Der längliche Runde3-Körper verwendet einen eigenen reinen Renderpfad mit fester106×50-Lokalgeometrie und konstantem Kardinalmassstab107/106. Er wird nicht mehr in das zwischen112×56 und56×112 interpolierte Rechteck eingepasst und erhält keine zusätzliche Gesamtkörper-Gaitskalierung. Das beseitigt den früheren Grössenverlust bei Zwischenwinkeln. Vorhandene Körperzeichnungen/Beinakzente und alle sechs Designs bleiben erhalten. Der vorhandene kurze Winkelbogen richtet die Kopfspitze vor dem Ende des normalen linearen Schritts aus; alle Körperteile bleiben im gemeinsamen starren Transform verbunden. An Bretträndern wird nur die kleinstmögliche nötige Translation des rotierten Motivs vorgenommen, ohne Skalierung. Diese Korrektur ist zustandslos und geht am gültigen Endpose wieder auf null zurück. Logische4×2/2×4-Kollision, KI, Tempo und gemeinsame EnemyMotion-Komponente bleiben unverändert. Tatsächliche Vor-/Nachtests und Grenzen unter CHASER in [TESTING.md](TESTING.md); menschliches Spielgefühl separat CHASER-03.

| Gegner | Individuelle Animation |
|---|---|
| Mine | Warnlicht und Stacheln. |
| Wanderkäfer | Wechselnde Beine und kleiner Körpernachlauf. |
| Verfolger | Körperwelle und lebendiger Kopf. |
| Zeitbombe | Zunehmend schnelles Blinken und endliche Explosionsfragmente. |
| Apfeldieb | Laufgang und Fressreaktion beim tatsächlichen Diebstahl. |
| Frostgeist | Schwebebewegung und Frostakzente. |
| Laserwächter | Aufladen und Energiebewegung im Strahl. |
| Teleportgeist | Auflösungs-/Materialisierungsfragmente nach tatsächlichem Positionswechsel. |
| Netzspinne | Beinzyklus und Webbewegung. |
| Giftpilz | Sporenatmung und bewegte Giftakzente. |
| Elektrokäfer | Beine, elektrische Funken und Entladung. |
| Projektiljäger | Geschützrückstoss und bewegte Projektilakzente. |
| Rammbock | Anlauf, Sturmbetonung und Erholung. |
| Schatten-Schlange | Segmentwelle und Fress-/Wachstumsreaktion. |
| Illusionist | Magische Gesten und schimmernde Täuschungsäpfel. |
| Brandstifter | Gehbewegung, Flammen und Hitzeakzente. |
| Gravitationskern | Rotierende Energieringe und Feldwellen. |
| Beschwörer | Beschwörungsgesten, Portale und Kreaturengang. |

**Gravitationsfeld-Optimierung (REPAIR-02,30.10.2026):** Nur Runde18 zeichnet seine unveränderten Feldbögen, Warnrahmenecken/Rauten, Chevrons und kleinen Funken mit wiederverwendbarer Geometrie. Vier Bögen mit je14Stützpunkten, Radien/Winkel/Farben, gelbe Warnung,40Feldzellen und Funkenbewegung bleiben erhalten; weiche Alpharänder übernehmen das Antialiasing. Höchstens neun Meshes gehören jeweils der EnemyView und werden mit ihr freigegeben. Es entstehen keine zusätzlichen Nodes, globalen Caches, Shader oder neuen Timer; vorhandene Präsentationsuhr pausiert weiterhin. Die beiden View-Delegationen betreffen nur gravity_core-Warnmarker und gravity-Feldeffekte. Andere Gegner/Feuer und der feste Verfolgertransform bleiben unverändert. Tatsächliche native Vorher-/Nachherwerte, AA-Bildvergleich und Grenzen: [TESTING.md](TESTING.md).

`enemy_animation_timeline.gd` beobachtet Kopien echter Snapshots und verwaltet reine Präsentationszeit; `enemy_animation_art.gd` zeichnet zusätzliche Motive. Spawn-/Verschwinde-/Treffereffekte sind endlich. Kollisionsfeedback verwendet tatsächlich getroffene Segmente vor dem normalen Cleanup; danach bleibt keine lebende Gefahr zurück. Fressen wird erst nach bestätigtem Logikereignis animiert.

Angriffswarnungen und aktive Angriffsflächen bleiben auf ihren wirklichen Rasterzellen sichtbar. Reine Körper-Kollisionsrahmen und gewöhnliche Bewegungsvorschauen entfallen. Die Ortsinterpolation bewegt weiterhin nur das Motiv; die lokalen Bewegungsakzente bleiben innerhalb seiner Zeichenfläche. Pause hält Präsentationszeit, Gegnerakzente, Weltpartikel und Weltübergänge an. Neustart/Übergänge leeren alte Zustände. Höchstens24 Akzenttracks,32 kurzlebige Ereignisse und32 Weltpartikelkommandos; die getrennte Bewegungsinterpolation ist ebenfalls begrenzt. Keine zusätzlichen Physikobjekte oder Partikel-Node pro Zelle.

## Architektur und Prüfung

`data/display_preferences.gd` validiert und speichert; `presentation/display_manager.gd` verwaltet Fenstersystem, VSync, Resize und Testbackend. `board_layout.gd` liefert Geometrie, `snake_menus.gd` Navigation/Controls, `enemy_view.gd` reine Präsentation. Der Controller verbindet Grafikabsichten/F11, Geometrie und bestätigte Feedbackereignisse.

Testszenen mit `automatic_ticks=false` öffnen keine echte Displaydatei und schalten kein natives Nutzerfenster um. Mockbackends und separate versteckte Testfenster prüfen Optionen ohne persönliche Einstellungen zu verändern. Ergebnisse, Befehle, native Bilder und Grenzen: [TESTING.md](TESTING.md).

Für ARC-05 auf dem eigenen Gerät prüfen: F11 während Spiel/Pause/Namenseingabe, beide verfügbaren Vollbildmodi und Rückkehr, Neustart/Monitorwechsel, VSync und eigene DPI. Alle Gegner per Teststart in sechs Welten mit langen Schlangen auf Lesbarkeit und ruhige Effekte beurteilen. Andere Betriebssysteme, Exporte und ein vollständiger menschlicher Echtzeitdurchlauf bleiben ohne Nachweis.

API-Grundlagen: offizielle Godot-Dokumentation [Window](https://docs.godotengine.org/en/stable/classes/class_window.html) und [DisplayServer](https://docs.godotengine.org/en/stable/classes/class_displayserver.html). Keine externen Assets oder neuen Abhängigkeiten.
