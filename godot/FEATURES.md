# Darstellung, Animationen und Designauswahl

**Arcade-Redesign vom 27.10.2026:** gemeinsames Theme und animierte native Buttons, überarbeitete Menüs, responsive HUD-Karten, dynamisch maximal grosses Brett und Themenränder. Alle 18 Gegnertypen mit sechs Weltformen besitzen eigene Präsentationsanimationen; KI/Kollisionen bleiben erhalten. Einstellungen → Grafik bietet gespeicherte Anzeigeoptionen und F11. Aktuelle Architektur/Bedienung: [GRAPHICS.md](GRAPHICS.md), tatsächliche Prüfungen: [TESTING.md](TESTING.md). Frühere feste Bildschirmangaben unten beschreiben die ursprüngliche Darstellung; lokale Rasterkoordinaten bleiben gültig.

Darstellungsaufträge vom **23. und 26.10.2026**: bestehendes Godot-Snake verbessern, Themenwelten/Böden und gleichmässiges Raster erstellen, danach sechs zusätzliche Themenskins mit gemeinsamem Kontrast und neuer Skin-Galerie ergänzen. Diese Aufträge änderten keine Spielmodi oder Kollisions-/Punkteregeln. Frühere menschliche Erfolgsmeldungen betreffen den vorherigen Stand; neue menschliche Prüfung offen. Details in [TESTING.md](TESTING.md).

Der anschliessend ausdrücklich beauftragte Modus **Roguelike – 20 Runden** verwendet dieselbe Darstellung und Richtungsqueue. Runden-HUD, Abschluss und Sieg ergänzen die Menüs; Timer, Guthaben und Resets sind in [ROGUELIKE.md](ROGUELIKE.md) beschrieben. Klassisch bleibt ein volles Brett ein unmittelbarer Sieg; im Roguelike hält die endgültige Schlangenansicht bis zum Rundenablauf an. Konkrete Folgeaufträge ergänzen je einen eigenen Gegnertyp in allen normalen Runden 1–9 und 11–19 mit insgesamt108 thematischen Zeichenvarianten in einer separaten Node; Architektur/Warnungen in [ENEMIES.md](ENEMIES.md). Der Gravitationskern beeinflusst ausschliesslich im aktiven Kopfkontaktfeld das Bewegungstempo, bei erhaltener FIFO. Der neue erste Boss in Runde10 ergänzt sieben verbundene3×3-Teile, sechs eigene Formen, Intro, drei Phasen und Überlebensanzeige; Details in [BOSS.md](BOSS.md). Die später beauftragte Shopgrundlage ist in [SHOP.md](SHOP.md) beschrieben; konkrete Power-ups und neue Maps sind weiterhin nicht umgesetzt. Bestehende Snake-Skins und Weltgrafiken bleiben erhalten.

Der finale Boss ergänzt separat die Chaos-Hydra in Runde20:4×4-Körper, drei2×2-Köpfe, sechs eigene Designs und thematische Angriffe, gestaffeltes Intro, unabhängige Hälse/Köpfe sowie Auflösung vor besonderem Sieg. Gemeinsame Koordination begrenzt Gruppen/Gefahren und prüft Auswege. Darstellung bleibt von Rasterlogik getrennt; Details in [HYDRA.md](HYDRA.md). Die später ausdrücklich beauftragte Wurmreparatur nutzt dessen vorhandene Abschlussdarstellung auch für sichere Rückzüge, ohne neue Weltgrafik.

Im folgenden Menüauftrag öffnet das gesamte bestehende SNAKE-Banner die Moduswahl mit markierter Auswahl. Der im Hauptmenü sichtbare und unter `[game] mode` in `appearance.cfg` gespeicherte Modus wird erst mit **Spielen** gestartet. Hover-/Fokusrahmen und Klickhinweis machen das Banner bedienbar; Maus und Tastatur nutzen native Buttons. Gemeinsame code-native Icons zeigen roten Apfel und goldene Apfelmünze in HUD und Ergebnis-Statcards. Die Spielfläche und bestehende Spielgrafiken bleiben unverändert.

## Bewegung und Eingaben

Das Regelmodell bewegt die Schlange weiterhin in ganzen Zellen auf einem 24 × 20-Brett. Die Darstellung speichert die vorherigen und aktuellen Zellen und interpoliert jede Position anhand des Anteils am aktuellen Bewegungsintervall. Die drei Geschwindigkeiten bleiben 180/120/75 ms pro Zelle. Nur die Grafik kennt Pixel; Kollision, Wachstum, Nahrung und Punkte verwenden ausschliesslich Rasterkoordinaten.

Ein verbundener Körperpfad enthält auch die tatsächlichen Rasterecken. Die Darstellung rundet diese normalerweise mit kurzen Kreisbögen ab; Pixel behält bewusst rechtwinklige Kanten und einen gestuften Schwanz. Beide Varianten bleiben zusammenhängend. Klassische Muster bleiben ohne Leuchten; neue Themenskins haben optionale dezente Oberflächenakzente. Der Kopf dreht sich über den kurzen Winkel zur neuen Richtung. Bei Pause bleiben Bewegungsanteil und visuelle Historie unverändert; beim Fortsetzen wird die bisherige Position weiterverwendet. Lange Frames holen höchstens einen Raster-Schritt nach, sodass keine vorgemerkten Wendungen in einem einzigen Sprung verschwinden.

`scripts/core/snake_rules.gd` speichert maximal **drei zukünftige Richtungswechsel**. Eine neue Richtung wird gegen den letzten Queue-Eintrag geprüft, sonst gegen die aktuelle Richtung. Gleiche Richtung, direkte Umkehr, nicht-kardinale Werte und Eingaben bei voller Queue werden ignoriert. Jeder reguläre Schritt entnimmt höchstens den ältesten Turn. Beispiel: rechts → schnell oben/links/unten → drei aufeinanderfolgende Schritte nach oben, links und unten. Ob ein gültiger Weg anschliessend den eigenen Körper trifft, entscheidet weiterhin die normale Kollisionserkennung.

`scripts/input/input_router.gd` liefert Godots unverbrauchte Tastenereignisse an das Modell. Pfeile und WASD teilen dieselbe Queue; Texteingaben werden zuerst von nativen Controls verarbeitet. Pause löscht vorgemerkte Turns und nimmt keine neuen Spielrichtungen an. Start, Neustart, Rückkehr ins Hauptmenü, Kollision und Sieg leeren die Queue ebenfalls.

Im Roguelike und in der Sandbox lösen die sechs aktiven Fähigkeiten standardmässig über 1–6 (zusätzlich Num 1–6), Graben über Shift und Sprint durch Halten der Leertaste aus. Unter **Einstellungen → Tastenbelegung** lassen sich alle acht Fähigkeiten separat belegen; Escape bricht eine laufende Tastenauswahl ab. Bewegungs-, Pause- und Systemtasten sowie bereits vergebene Fähigkeitstasten werden abgelehnt. Die Zuordnung wird zusammen mit den übrigen Spielereinstellungen gespeichert. Das HUD zeigt bei Fähigkeiten, Graben und Sprint jeweils die aktuelle Belegung.

## Animationen und Lebenszyklus

- **Fressen:** Die Logik vergibt sofort genau einen Punkt und ein Segment. Rein visuell öffnet sich das Maul, der Kopf wird kurz gestaucht und die Punkteanzeige pulsiert. Der gegessene Apfel schrumpft und verblasst; Schalenstücke und Saftpartikel bewegen sich vom Biss weg. Eine kleine Verdauungswelle läuft über den Körper. Neue Nahrung ist sofort die vom Modell bestimmte freie Zelle.
- **Wachsen:** Das neue Schwanzsegment beginnt klein an der alten Schwanzposition und wächst weich. Körperverbindungen verhindern Lücken. Mehrfaches schnelles Fressen unterbricht die Steuerung nicht.
- **Sterben:** Nach einer Kollision ist das Modell sofort beendet. Der Controller wechselt vorübergehend auf `dying`: keine Steuerung, Menüaktionen oder Speicherung. Ein Trefferimpuls mit kurzem Zittern, Zusammenziehen und Verblassen läuft standardmässig eine Sekunde. Erst das Signal `death_finished` öffnet Game Over. Ein gefülltes Brett bleibt ein Sieg und spielt keine Todesanimation.
- **Pause/Neustart:** Bewegung, Partikel, Apfel-/Wachstumseffekte und Tweens werden gemeinsam pausiert. Neustart verwirft die vorherige Historie und beendet alte Tweens; deren Callback kann keine neue Runde beenden.

Für Kopf, Punkte und Todesfortschritt werden gebundene [Godot-Tweens](https://docs.godotengine.org/en/stable/classes/class_tween.html) verwendet. Pro Kopf-/Punkteimpuls ersetzt eine neue Animation die vorherige. Partikel sind auf 80 begrenzt; höchstens je vier Apfel-, Wachstums- und Verdauungseffekte bleiben aktiv. Auch überlappende Verdauungswellen verbreitern den Körper insgesamt höchstens um 20 Prozent. Die Todesdauer ist am Controller über `death_duration` anpassbar. Diese Animationen beeinflussen keine Kollisionszellen.

## Skins und Hintergründe

| Auswahl | ID | Gestaltung |
|---|---|---|
| Muster Einfarbig | `classic` | Durchgehende frei gewählte Grundfarbe, kein Körpermuster oder Farbverlauf |
| Muster Bänder | `arctic` | Helle Querbänder auf der Grundfarbe |
| Muster Mosaik | `ember` | Helle geometrische Motive auf der Grundfarbe |
| Muster Botanik | `floral` | Stiele, Blätter und Punkte nach der gelieferten Bildreferenz |
| Muster Schuppen | `scales` | Wiederholte helle Schuppenbögen |
| Skin Cyber | `cyber` | Cyanfarbene Techniklinien, Panzersegmente und Visor |
| Skin Wald | `jungle` | Gelbgrüne Blätter/Schuppen und organischer Kopf |
| Skin Galaxie | `galaxy` | Violettblauer Nebel und Sterne auf dem Körper |
| Skin Pixel | `retro` | Klare Pixelmotive, kantige Verbindungen und gestuftes Ende |
| Skin Lava | `lava` | Basalt mit verbundenen orange-roten Rissen |
| Skin Korallen | `coral` | Türkise Schuppen, maritime Akzente und Flossendetails |
| Cyber Neon | `classic` | Technischer Metallrahmen und pulsierende türkise Lichtelemente |
| Dschungel | `garden` | Dichte Blätter, Felsen, leichte Blattbewegung und Sonnenstrahlen |
| Weltraum | `starlight` | Planeten, Nebel, Asteroiden und langsam driftende/funkelnde Sterne |
| Retro Pixel | `paper` | Pixelbäume und Felsen, stufig bewegte Randvegetation; Nearest-Filter |
| Vulkan | `dusk` | Dunkler Basalt, Lava, pulsierende äussere Risse und Glut |
| Unterwasser | `lagoon` | Korallen, Wasserpflanzen, Blasen und dezente Lichtstrahlen |

Die bisherigen 30 Muster-/Hintergrundkombinationen bleiben mit freier Farbe erhalten. Sechs Themenskins ergänzen 36 Kombinationen mit eigenen Paletten und dauerhaftem Hell-/Dunkelrand, auch bei ausgeschalteten Skin-Effekten. Kein Design verändert Tempo, Punkte, Länge oder Kollision. Die Schlange bleibt prozedural gezeichnet, Themenumgebung und Boden verwenden vorhandene lokale PNGs. Es wurden keine Referenzbilder als Spieltexturen kopiert und keine zusätzliche Bibliothek eingeführt. Details, Kontrast und Anleitung für weitere Designs: [SKINS.md](SKINS.md).

`scripts/presentation/snake_art.gd` wird von Spiel, Menüillustration und Vorschauen gemeinsam verwendet. Ein `ArrayMesh` zeichnet den durchgehenden Körper mit Kontrastkante, bei Themenskins zusätzlichen Farbbändern. Gerade Abschnitte verwenden wenige Punkte; Kurven, Verdauungswelle und Schwanz erhalten mehr Details. Ein kleines gecachtes Motiv-Mesh wird per `MultiMesh` entlang des Körpers wiederholt. Es entsteht kein Tween oder Node pro Segment. Höchstens zwölf zusätzliche Schimmermarken werden im bestehenden Mesh gezeichnet; Effekte-Aus lässt die statische Gestaltung erhalten.

Im Hauptmenü **Einstellungen** öffnen. Unter **Klassische Farbe** sechs Vorgaben wählen oder **Eigene Farbe wählen …** öffnen und RGB/Hex einstellen. Die Vorschauen ändern sich während der Eingabe, ohne das Popup neu aufzubauen. Schliessen speichert die Farbe einmal; das Menü wird erst nach dem nativen Schliessvorgang aktualisiert. **Skin auswählen** öffnet sechs grosse Themenkarten und fünf klassische Muster. Alle zeigen den aktuellen Hintergrund; Themenpaletten überschreiben die gespeicherte Wunschfarbe nicht. Maus sowie Tab/Shift+Tab/Pfeile und Enter/Leertaste funktionieren. Markierung, Häkchen und „Aktuell“-Text zeigen die Auswahl; ESC führt zur Einstellung zurück. Hintergrundkarten und drei Schwierigkeitsbuttons bleiben vorhanden.

`scripts/data/appearance_catalog.gd` enthält stabile IDs und Paletten. Die bisherigen IDs bleiben erhalten, damit vorhandene Einstellungsdateien lesbar bleiben; die angezeigten Namen beschreiben jetzt die neuen Themen. Im Menü schaltet **Hintergrundanimationen: Ein / Aus** nur die dekorative Bewegung. Eine bewusste neue Themenauswahl darf auch bei Aus einmalig weich überblenden. Haut-/Farbänderungen erhalten den Animationsschalter.

## Gemeinsame Zellgeometrie und integrierte Themenböden

`scripts/presentation/board_layout.gd` liefert gemeinsam Rasterlinien, Zellzentren und Darstellungsanpassung. Das Brett bleibt lokal **`Rect2(32, 106, 672, 560)`**, mit 24 × 20 Zellen und 28 logischen Pixeln pro Zelle. Im 960 × 864-Entwurf liegt der Inhalt bei (112, 72), das Brett folglich bei (144, 178, 672, 560). Diese logischen Koordinaten und alle Kollisionszellen ändern sich nicht.

Die frühere Bruchpixelskalierung machte beim Standardfenster aus 28 logischen Pixeln 25,6667 Bildpixel. Abstände wechselten dadurch zwischen 25/26 Pixeln; weniger als einen Pixel breite Linien fielen beim Rasterisieren teilweise aus. `BoardLayout.fit_transform` wählt jetzt eine **ganzzahlige physische Zellgrösse** und verwendet für beide Achsen genau deren Verhältnis zu 28. Der Brettursprung wird auf halbe Bildpixel ausgerichtet. Negative Godot-Linienbreite zeichnet Raster als stets einen Bildpixel breite Hairlines. Schlange und Nahrung verwenden dieselbe `cell_center`-Funktion und werden bei der Interpolation nicht einzeln gerundet.

Die Hauptszene hat drei unabhängige Ebenen:

1. **WorldEnvironment** (`Node2D`, Z = −10): lokale Umgebungsgrafik und begrenzte dekorative Effekte. Vier rechteckige Aussenregionen schliessen jeden Gameplay-Pixel aus. Textur-Quellregionen verwenden einen einheitlichen Skalierungsfaktor; keine Verzerrung.
2. **BoardView / BoardBackground**: thematische, abgedunkelte Bodentextur mit proportionalem Ausschnitt, darüber genau 23 senkrechte und 19 waagrechte echte Rasterlinien. Eine einzelne dezente Aussenlinie ersetzt den Doppelrahmen. Danach folgen Schlange, Nahrung und vorhandene Gameplay-Effekte. Alle Themen teilen dieselbe Zellgeometrie.
3. **Interface / SnakeMenus** (`CanvasLayer`): HUD und native Controls. Dunkle Kopf-/Fuss-Unterlagen halten die Schrift auch vor detailreicher Umgebung lesbar.

`scripts/presentation/world_environment.gd` lädt Umgebungstexturen verzögert und hält höchstens sechs im Cache; `BoardBackground` hält separat höchstens sechs Bodentexturen. Unterbrochene **0,45-Sekunden-Tween-Übergänge** senden ihre normalisierten Gewichte über `theme_weights_changed` an den Bodenrenderer. So wechseln Aussenbereich und Boden gemeinsam, ohne das Raster zu verschieben. Farb-/Skinwechsel während eines Übergangs erhalten die Mischung. Höchstens 32 äussere Effektpolygone gleichzeitig; keine dekorativen Physikobjekte oder Kollisionskörper.

Die Böden sind statisch und enthalten keine eigenen Raster, Gameplay-Punkte oder Hindernisobjekte: Cyber-Technikmaterial, Dschungelmoos/-erde, kosmischer Nebel, Pixelmoos/-erde, Basalt und Unterwassersand. Gedämpfte Farbtöne und Deckkraft erhalten den Kontrast. Grosse Dekorationen und die bestehenden bewegten Effekte bleiben ausserhalb des Bretts.

Pause friert die Umgebungszeit ein. Bei **Aus** werden Zeitfortschritt und dekorative Effekte beendet, die statischen Grafiken bleiben. Versteckte Umgebungs-Nodes stellen ihre Verarbeitung und ausstehenden Übergänge ein. Vorschauen verwenden denselben Boden-/Rasterrenderer; sie zeigen keine aufgemalten Gameplay-Punkte. Skin-Vorschauen bleiben innerhalb ihres Miniaturbretts.

**Aktuelle Anzeigevorgabe seit 04.11.2026:** Die feste Referenz ist1920×1080 mit Godot `canvas_items/keep`. Fenster- und Vollbildfunktionen sowie physische Fenstergrössen bleiben gespeichert und unverändert bedienbar; bei anderen Seitenverhältnissen entstehen dunkle Letterbox-Balken. `GameController._apply_display_layout` setzt weiterhin dieselbe logische Transformation auf BoardView, WorldEnvironment und UI-CanvasLayer; Godot skaliert diese Canvas danach einmalig gleichmässig auf die physische Fläche. Menüklicks durchlaufen beide Transformationsstufen. Die sechs 1322×1190-Weltbilder werden ganz eingepasst und nicht beschnitten. Das Raster bleibt programmatisch, exakt24×20 und quadratisch; die Brettfläche sitzt innerhalb des bildspezifischen leeren Mittelbereichs. Native Mausereignisse durchlaufen die Window- und CanvasLayer-Transformationen; der Farbwähler bleibt ein natives Control.

## Weitere Themen ergänzen

Umgebungs- und Bodengrafik lokal unter `assets/backgrounds/` beziehungsweise `assets/backgrounds/floors/` ablegen und Herkunft dokumentieren. Katalogeintrag mit ID, Namen, Asset-/Vorschau-/Bodenpfad, gedämpfter Bodenpalette, Effekt- und Rahmenangaben ergänzen. `WorldEnvironment` ordnet die sechs IDs passenden Effekten zu. Bei einem zusätzlichen Thema Zuordnung, Cache-/Effektgrenzen und Tests anpassen. `BoardLayout`, Regeln und Kollisionskoordinaten bleiben unabhängig. Kein Auftrag für ein siebtes Thema.

Die Umgebungsgrafiken und Prompts stehen in [assets/backgrounds/README.md](assets/backgrounds/README.md), die sechs neuen Boden-PNGs samt Prompts/Prüfsummen in [assets/backgrounds/floors/README.md](assets/backgrounds/floors/README.md). Es sind lokale Spielassets; zur Laufzeit wird keine KI oder Netzwerkverbindung benötigt.

## Speicherung und Fehler

Die beiden Design-IDs, die deckende klassische RGB-Grundfarbe und die unabhängigen booleschen Werte `background_animations` und `skin_effects` werden mit Godots [ConfigFile](https://docs.godotengine.org/en/stable/classes/class_configfile.html) unter **`user://appearance.cfg`** gespeichert. Hier unter Windows: `%APPDATA%\SnakeSilvanRobinGodot\appearance.cfg`. Alte Dateien ohne jeweiligen Animationswert starten mit Ein und werden beim blossen Laden nicht umgeschrieben. Ungültige Typen werden mit Hinweis behandelt. Highscores bleiben unverändert in SQLite; die Schwierigkeit gilt weiterhin nur für die laufende Sitzung.

Eine erfolgreiche Auswahl wird über eine temporäre Datei im gleichen Verzeichnis gespeichert und anschliessend ersetzt. Bei Schreib-/Ersetzungsfehler bleibt die vorherige Datei erhalten; eine Meldung erklärt, dass die sichtbare Auswahl nur für diese Sitzung gilt. Erneutes Auswählen versucht die Speicherung wieder. Eine beschädigte vorhandene Einstellungsdatei wird nicht überschrieben; nach ihrer externen Reparatur das Spiel neu starten. Unbekannte IDs fallen auf Klassisch zurück. Alte Dateien ohne Farbwert bleiben lesbar und übernehmen im Speicher die bisherige Grundfarbe; blosses Laden schreibt die Datei nicht um. Ungültige Farbwerte werden mit Hinweis durch Mint ersetzt. Eigene Farben sind immer deckend; nicht endliche oder ausserhalb 0–1 liegende Komponenten werden abgelehnt. Zusätzliche Config-Schlüssel bleiben erhalten.

## Prüfung in Godot

Projekt wie bisher über `project.godot` öffnen und **F5** drücken. Automatische Befehle, tatsächliche Ergebnisse, Messungen und Grenzen stehen in [TESTING.md](TESTING.md). Für die neue menschliche Prüfung:

1. In jeder Schwierigkeit schnell oben/links/unten drücken, während die Schlange rechts läuft. Die drei Turns müssen über drei Schritte erfolgen. Vier oder mehr gültige Turns dürfen den Puffer nicht vergrössern; direkte Umkehr und doppelte Richtung bleiben wirkungslos.
2. Mehrere Äpfel fressen: pro Apfel genau ein Punkt und ein Segment, Maulbewegung, Apfelstücke, Verdauungswelle und weiches Wachstum. In einem Effekt pausieren, kurz warten und fortsetzen: Positionen/Effekte dürfen während Pause nicht weiterlaufen oder beim Fortsetzen springen.
3. Wand und Körper treffen: sofortiger Bewegungsstopp, ungefähr eine Sekunde Animation, dann Game Over. Währenddessen Tasten drücken; danach neu starten. Keine alten Effekte oder verzögerte Game-Over-Auslösung dürfen zurückbleiben.
4. Alle elf Skins und sechs Themenwelten mit Maus/Tastatur vergleichen, insbesondere ähnliche Farbtöne wie Wald/Dschungel und Lava/Vulkan. Beide Effektschalter getrennt ausschalten; Körpermuster und Kontur müssen bleiben. Eigene Farbe ändern, Picker schliessen und erneut öffnen. Einfarbig bleibt gleichmässig, die Themenskins behalten ihre eigene Palette; Rückkehr zum klassischen Muster stellt die Wunschfarbe dar. Vollständig beenden und neu starten: Farbe, Skin, Thema und beide Schalter bleiben erhalten. Highscores weiterhin speichern und neu laden.
5. Längere Runde auf euren Geräten spielen: durchgehende Kurven, verjüngter Schwanz beziehungsweise absichtlich kantiger Pixelstil, Lesbarkeit, Animationen und Performance beurteilen. Datum, ausführende Person, Gerät und tatsächliche Ergebnisse im Journal festhalten.

Der damals gemeldete erfolgreiche Spieltest betrifft den vorangegangenen Stand (`5a7adcb`), keine neue Abnahme dieses Hintergrundsystems. Einzelne Checklistenmethoden werden daraus nicht abgeleitet. Der damalige Darstellungsauftrag erlaubte keinen Commit, Push, Merge oder das Löschen der Pygame-Referenz. Der separate Nutzerauftrag vom 30.10.2026 gibt die Entfernung des unbenutzten Prototyps sowie Commit, Push und Merge ausdrücklich frei; historische Nachweise bleiben in [MIGRATION.md](MIGRATION.md) und [../JOURNAL.md](../JOURNAL.md) erhalten.
