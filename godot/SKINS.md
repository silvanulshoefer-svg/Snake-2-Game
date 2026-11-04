# Themenskins – aktueller Stand 04.11.2026

## PNG-Comicvarianten – Stand 04.11.2026

Sechs zusätzliche, separat gespeicherte IDs verwenden die vom Nutzer gelieferte Draufsicht-PNG-Serie aus `assets/snake_6_worlds/skins/`: `retro_comic` → Ruinen, `cyber_comic` → Neon City, `jungle_comic` → Dschungel, `volcano_comic` → Vulkan, `underwater_comic` → Unterwasser, `space_comic` → Weltraum. Die bisherigen fünf klassischen Muster und sechs prozeduralen Themen-IDs bleiben unverändert. Alle Skins können mit jeder der sechs unabhängigen Welten kombiniert werden.

`manifest.json` enthält Pivot, geschätzte Anschlusspositionen/-normalen, sichtbare Alpha-Bounds, empfohlene Überlappung und SHA-256 der 60 PNGs. Alle Quelldateien sind 128×128 mit echtem Alpha; sichtbare Motive werden nicht anhand der Canvasgröße bemessen. `Sprite2D`-äquivalente Texturfilterung ist linear. Import: Lossless (`compress/mode=0`), Alpha-Randkorrektur Ein, Premultiplied Alpha Aus, keine Mipmaps; die Spielzelle bleibt 28 px.

### Zusammensetzung und Größen

`SnakeComicArt` verwendet die bereits interpolierten `BoardView.visual_positions()`, Rasterzellen und `head_angle()`. Es fügt keine Nodes pro Segment hinzu: die vorhandenen geraden/tapernden PNG-Teile bleiben in ihren bisherigen Batches; ein vorallokierter `MultiMesh` ergänzt ausschliesslich Kurvenverbindungen. Kurven-PNG-Einträge werden beim Laden übersprungen. Die 128×128-Quads bleiben gleichmässig skaliert; ihr Ursprung kommt aus dem Manifest-Pivot. Normale grosse Körperteile erhalten eine Sprite-Skala `C / (rear_connector_y - front_connector_y)`. Bei Neon City beträgt der Anschlussabstand 41 PNG-Pixel, damit ist der Massstab für C=28 px `28/41 ≈ 0,683`; die sichtbare Alpha-Breite von 48 px wird etwa 32,8 px und schliesst mit ungefähr 2,4 px optischer Überlappung an den 28-px-Mittelpunktabstand an. Gerade Platten, Abstände und Skalierung bleiben unverändert. Mittel-/Kleinteile erscheinen nur in der dynamischen Schwanzverjüngung und werden anhand ihrer eigenen Verbindungslänge skaliert.

Der Kopf behält sein Seitenverhältnis. Seine Skala wird aus den sichtbaren Alpha-Breiten von Kopf und grossem Körper gebildet, sodass die Kopfbreite etwa 1,22× der normalen sichtbaren Breite beträgt; das ist eine visuelle Skalierung, keine Änderung der Rasterzelle. Manifest-Pivots/Anschlusspositionen legen Kopf- und Schwanzmittelpunkte fest. Bei sehr kurzen Schlangen werden nur passende Verjüngungsstufen eingesetzt; zusätzliche Länge fügt `body_large`-Teile vor den zwei Übergängen ein, der Schwanz bleibt am tatsächlichen Ende.

An einem Richtungswechsel wird die separate Kurvenplatte nicht verwendet. Stattdessen verbindet ein vierteiliger Bézier-Bogen die unveränderten benachbarten PNG-Platten mit dem vorhandenen dunklen/metallischen Streifenmesh. Seine Rundung ist auf höchstens `0.22 × Zellgrösse` und 30 % der angrenzenden interpolierten Kanten beschränkt, damit nahe Kurven nicht übermässig abgekürzt werden. Das Mesh wird nur an Kurvenzellen ausgegeben; gerade Abschnitte behalten ausschliesslich ihre bisherigen Körper-Sprites. Die Platten auf einer Kurve folgen einer lokalen Winkelhalbierenden, ohne in Grösse oder Seitenverhältnis verändert zu werden. Portal-Kanten werden ausgeschlossen. Kopf-/Schwanz-PNGs bleiben bestehen; das Schwanz-Front-Connectorziel wird aus dem tatsächlichen letzten Platten-Connector berechnet.

Die kurzen separaten PNG-Effekte bleiben auf höchstens acht Instanzen pro Comic-Schlange begrenzt und erhalten die vorhandene `rhythm_accent()`-Phase. Der Rhythmus beeinflusst nur Alpha/Rotation der Effekte; keine Spielwerte. `BoardView._draw()` zeichnet alle bestehenden Schild-/Portal-/Fähigkeits-/Trail-Layer nach der Schlange, also oberhalb der PNGs. Graben färbt den gerenderten Körper über den bereits vorhandenen Depth-Farbpfad, ohne Kollisionsdaten zu verwenden.

Die vollständige Asset-/Prompt-/Alpha-Dokumentation und das Originalmanifest liegen unter `godot/assets/snake_6_worlds/`. Die separate In-Project-Testszene ist `tests/comic_sprite_visual.tscn` (Q/E Skin, T Effekte, Space Animation); sie zeigt gerade kurze/lange Schlangen, 90°-, S-, U- und Mehrfachkurven sowie Schwanzverjüngungen mit derselben Compositor-Klasse wie das Spiel. Native Vergleichsbilder liegen ausserhalb der Projektdateien unter `.artifacts/comic_sprite_test/`, `.artifacts/comic_sprite_capture/` und `.artifacts/comic_curve_motion/`.

Die sechs Comic-Texturfamilien ergänzen die nachfolgend beschriebenen prozeduralen Themenskins; sie überschreiben diese nicht.

## Bisherige prozedurale Themenskins – historischer Stand 26.10.2026

Sechs zusätzliche rein kosmetische Designs nach der gelieferten Bildreferenz. Die Referenz ist kein verwendetes Spritesheet: Kopf, Körper, Motive und Schwanz werden lokal durch GDScript gezeichnet. Keine neuen Texturdateien, Generatoraufrufe oder Abhängigkeiten für die Skins. Die vorhandenen Hintergrundbilder und ihre Herkunft bleiben erhalten. Die [36er-Übersicht](../docs/skins/overview.png) besteht aus tatsächlich gerenderten Godot-Aufnahmen mit **Skin-Effekten aus**.

| Skin / ID | Palette und Körper | Kopf und Schwanz |
|---|---|---|
| Cyber / `cyber` | Petrol/Cyan, technologische Panzerlinien und kleine magentafarbene Kontakte | Visor-/Leiterbahnmaske, schmaler Schaltkreisschwanz |
| Wald / `jungle` | Gelbgrün, dunklere überlappende Blatt-/Schuppenformen | Blattkrone, helle Augen, organisch verjüngtes Ende |
| Galaxie / `galaxy` | Violett/Blau, zurückhaltende Nebelflächen, Sterne und Lichtpunkte auf dem Körper | Heller Sternakzent, violettblauer Kometenschwanz |
| Pixel / `retro` | Grüne Farbstufen, quadratische Pixelmotive, rechtwinklige Körperkanten | Pixelgesicht und vier stufige Schwanzbreiten |
| Lava / `lava` | Dunkler Basalt mit verbundenen orange-roten Rissen | Felsmaske, Glutakzente bis zur Spitze |
| Korallen / `coral` | Türkis/Blau, helle maritime Schuppen und lavendelfarbene Details | Perlen-/Flossendetails, schmaler maritimer Schwanz |

`classic`, `arctic`, `ember`, `floral`, `scales` bleiben mit ihren bisherigen Namen und frei wählbarer deckender RGB-Farbe erhalten. Die neue Themenpalette ersetzt nur die Darstellung; sie überschreibt eure gespeicherte klassische Wunschfarbe nicht.

## Gemeinsame Darstellung und Kontrast

`scripts/data/appearance_catalog.gd` enthält `LEGACY_SKIN_IDS`, `THEMED_SKIN_IDS`, Namen, Paletten, Muster, Kopf-/Körper-/Schwanzbeschreibungen, Effektbezeichnung und Motivabstand. `skin(id, color)` gibt bei klassischen Mustern die Wunschfarbe und bei Themenskins deren eigene Palette zurück. Vorschauen werden prozedural mit derselben API wie das Spiel erstellt.

`scripts/presentation/snake_art.gd` stellt die gemeinsamen Funktionen bereit:

- `skin_path`: runde Verbindungen für klassische/organische Designs, rechtwinkliger Pfad für Pixel.
- `build_skin_ribbon`: zusammenhängendes Körper-Mesh; neue Skins mit mehreren Farbbändern für eine helle Kante, Volumen und dunkle Aussenkontur.
- `make_skin_pattern_mesh` und `update_skin_pattern_batch`: kleines Motiv einmal erstellen und mit einem MultiMesh entlang des Körpers wiederholen. Beim Wechsel wird der Cache erneuert; Einfarbig blendet Motive aus und behält die letzte sichere Mesh-Referenz.
- `draw_skin_head`: blickrichtungsabhängiger Kopf und skinbezogene Gesichtsdetails, einschliesslich vorhandener Maulreaktion.

Jeder neue Skin verwendet dieselbe **permanente helle Kante plus dunkle Aussenkontur**. Die Grundpalette bleibt erhalten; es findet kein automatischer Farbwechsel beim Themenwechsel statt. Beide Konturen, Oberflächenmuster und Sterne/Lavarisse bleiben auch bei ausgeschalteten Skin-Effekten sichtbar. Ihre Erkennbarkeit hängt daher nicht vom zusätzlichen Lichtschimmer ab. Native Stichproben und KI-Bildprüfung über alle 36 Kombinationen sind in [TESTING.md](TESTING.md) dokumentiert; dies ersetzt keine Prüfung auf euren Monitoren.

Die Motive folgen dem Körperpfad auch durch Kurven. Retro verwendet dieselben Mittellinien, aber rechtwinklige Kanten und einen gestuften Schwanz; die Musterbreite folgt dessen Stufen. Dekorative Ränder oder Flossen sind keine Kollisionskörper.

## Animationen, Effekte und Grenzen

`BoardView` übernimmt weiterhin vorherige/aktuelle Rasterpositionen, Interpolation, Wachstum, Maulimpuls, Apfel-/Verdauungseffekte und den Todesfortschritt. Nur die Darstellung wird angepasst. Die logische Schlange, Input-Queue, 24 × 20 Zellen, Geschwindigkeiten und Highscores bleiben unverändert.

`skin_effects_enabled` steuert die zusätzlichen Oberflächenakzente. Höchstens zwölf kleine Schimmermarken werden im vorhandenen Mesh gezeichnet; es gibt keine zusätzlichen Nodes oder Partikel pro Segment. Pause hält `_skin_phase` und alle bestehenden Animationen an. `animate_effects = false` deaktiviert ebenfalls die zusätzlichen Skin-Effekte. Neustart verwirft die vorherigen visuellen Zustände.

Motivanzahl und Meshgrösse wachsen mit der sichtbaren Schlange. Beim geprüften 480-Zellen-Fall wurden maximal 836 Motivinstanzen und 4485 Ribbon-Vertices gemessen; Tests sichern diesen Fall unter 1000 Instanzen und 9000 Vertices ab. Das sind Grenzen für das bestehende Spielfeld, keine allgemeine Garantie für beliebig grosse künftige Maps. Lokal war Retro am aufwendigsten. Eine zeitliche Messung auf euren Geräten und längere Runden bleiben erforderlich.

## Auswahl und Speicherung

**Einstellungen → Skin auswählen** öffnet zwölf Themenkarten und die separate Reihe der fünf klassischen Muster. Die sechs PNG-Comics verwenden die gelieferten Draufsicht-Texturen als Kopf/Körper/Schwanz und behalten die prozeduralen Varianten separat. Name, Auswahlkontur, Häkchen und aktuelle Vorschau sind sichtbar. Maus, Tab/Shift+Tab, Pfeile und Enter/Leertaste funktionieren; ESC oder der Zurück-Button führt zu den Einstellungen. Die Vorschau verwendet bei PNG-Comics den gleichen `SnakeComicArt`-Compositor wie das Spiel.

**Skin-Effekte** und **Hintergrundanimationen** sind unabhängig. `PreferencesStore` speichert die Skin-ID und den booleschen Schlüssel `skin_effects` gemeinsam mit Hintergrund, Wunschfarbe und bisherigem Umgebungsschalter in `user://appearance.cfg`. Fehlender Schlüssel: Ein; ungültiger Typ: Hinweis und sicherer Standard. Blosses Laden schreibt keine alte Datei um. Bestehende Fehlerbehandlung, temporäres Speichern und Erhalt unbekannter Config-Schlüssel gelten weiter. Highscores bleiben in ihrer bisherigen SQLite-Datei. PNG-Comic-Effekte verwenden die bestehende `rhythm_accent()`-Quelle und sind ausschliesslich visuell.

## Einen weiteren Skin ergänzen

1. Eine neue stabile ID in `THEMED_SKIN_IDS` und einen Eintrag in `SKINS` ergänzen. Vorhandene IDs nicht umbenennen. Benötigte Farbwerte an einem vorhandenen Themenskin orientieren: `head`, `body`, `tail`, `outline`, `rim`, `highlight`, `accent`, `secondary`, `shadow`, `eye`, `pupil`. Dazu Name, Muster, Designs, Effekt und Motivabstand angeben.
2. Ein vorhandenes Muster wiederverwenden oder in `SnakeArt` das Motiv und gegebenenfalls Kopfdetails ergänzen. Für eine neue Form nur den Darstellungszweig erweitern; keine Spielregeln ändern.
3. Die Galerie liest die Katalog-IDs. Bei mehr als den derzeit sechs Themenkarten ihre Rasterhöhe beziehungsweise Seiteneinteilung in `SnakeMenus._skins_menu` mit anpassen; die aktuelle Anordnung ist für sechs neue und fünf klassische Designs gestaltet.
4. Neue Palette, Kontrast ohne Effekte, Kurven, Animationen, Speicherung und alle sechs Hintergründe prüfen. `test_themed_skins.gd`, die Integrationsfälle und die native Übersicht ergänzen.

Dies ist eine Anleitung zur späteren Erweiterung, kein Auftrag für einen weiteren Skin. Ausgeführte Tests und offene menschliche Abnahme stehen in [TESTING.md](TESTING.md), SKIN-01 bis SKIN-04 in der [TODO](../TODO.md).
