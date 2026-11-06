# Umgebungsgrafiken

Sechs neue lokale Rastergrafiken für die sechs beauftragten Themenwelten. Erstellt am **23.10.2026** durch KI (Codex) mit dem eingebauten Werkzeug **`image_gen.imagegen`**, je eine getrennte Generierung pro Motiv. Keine CLI, kein Atlas und keine externen Stockgrafiken.

Die vom Nutzer bereitgestellten sechs Bilder dienten ausschliesslich als visuelle Referenzen für die Themen und Randgestaltung. Sie sind keine Bearbeitungsziele und wurden weder kopiert noch als Projekt-Assets eingebunden. Die Herkunft beziehungsweise Nutzungsrechte dieser Referenzbilder sind nicht gesondert angegeben. Für die neuen Grafiken werden hier keine fremden Urheber oder erfundenen Lizenzfreigaben behauptet. Bestehende Drittanbieter-Lizenzhinweise des Projekts bleiben unberührt.

## Dateien und Einsatz

Alle PNGs haben **1322 × 1190 Pixel**, ein Seitenverhältnis nahe **10:9**, und sind unveränderte Kopien der jeweiligen Werkzeugausgabe. Die eingebauten Generierungen werden zunächst unter `C:\Users\silva\.codex\generated_images\...` gespeichert; nur die nachstehend genannten Projektkopien werden vom Spiel verwendet.

Das Godot-Hauptfenster verwendet die Referenz **1920 × 1080** und stretch mode `canvas_items` mit aspect `keep`. Die Bilder bleiben im Originalverhältnis vollständig sichtbar und zentriert; die übrig bleibenden 16:9-Seitenflächen zeigen die dunkle Theme-Grundfarbe. Bei abweichenden Fensterformaten letterboxt Godot die komplette 16:9-Canvas. Die Weltgrafiken enthalten kein Raster; das quadratische 24×20-Spielraster wird ausschliesslich passend zur echten Spielfeldgeometrie gezeichnet.

| Datei | Thema |
| --- | --- |
| [cyber_neon.png](cyber_neon.png) | Cyber Neon |
| [jungle.png](jungle.png) | Dschungel |
| [space.png](space.png) | Weltraum |
| [retro_pixel.png](retro_pixel.png) | Retro Pixel |
| [volcano.png](volcano.png) | Vulkan |
| [underwater.png](underwater.png) | Unterwasser |

Die Grafik beschreibt ausschliesslich die **dekorative Umgebung**. Die mittlere Fläche ist bewusst leer. Das Spiel zeichnet seine eigene feste, dunkle Gameplay-Fläche samt echtem Raster darüber; Textur und dekorative Effekte dürfen nur ausserhalb dieser Fläche sichtbar sein. Weder die zentrale Leerstelle dieser Bilder noch deren Pixelmasse definieren Raster- oder Kollisionskoordinaten. Die Referenzbilder enthielten bereits eingezeichnete Punkte und Raster; die neuen Grafiken enthalten diese absichtlich nicht.

Für die aktuelle 1920×1080-Canvas werden die Bilder vollständig und proportional eingepasst; es erfolgt kein Zuschnitt. Die leeren 16:9-Ränder zeigen die dunkle Theme-Grundfarbe. `retro_pixel.png` soll mit nächster Nachbarfilterung angezeigt werden; andere Themen können linear gefiltert werden. Die Bilder selbst enthalten keine Animation; begrenzte äussere Effekte werden separat im Godot-Darstellungssystem erzeugt.

## Tatsächliche Prüfung

Alle sechs Ergebnisse wurden unmittelbar nach der jeweiligen Generierung visuell betrachtet: Thema, äusserer Rahmen, ruhige Mitte, fehlendes Raster, fehlende Schlange/Nahrung sowie fehlender Text geprüft. Die PNG-Kopfzeilen und Dateigrössen wurden lokal kontrolliert. Es erfolgte keine nachträgliche Pixelbearbeitung, Grössenänderung oder Kompression durch ein anderes Werkzeug. Dies ist eine Asset-Prüfung; Tests der Godot-Integration und manuellen Spielbarkeit sind gesondert in `godot/TESTING.md` zu dokumentieren.

## Vollständige Generierungsprompts

Die folgenden Prompts wurden unverändert mit `transparent_background: false` übergeben. Das Werkzeug wurde ohne Referenzdateipfade und ohne letzte Konversationsbilder aufgerufen, weil neue Motive statt Bildbearbeitungen beauftragt waren.

### Cyber Neon — `cyber_neon.png`

```text
Use case: stylized-concept.
Asset type: finished raster environment artwork for a top-down 2D Snake game, not a mockup or screenshot.
Primary request: a sophisticated CYBER NEON arena border, inspired by a dark futuristic arena surrounded by turquoise illuminated technology. Create an original production game asset.
Composition: near-square 10:9 canvas, target 960x864. Perfectly straight overhead view, no perspective, no horizon. A wide frame of layered charcoal metal and brushed dark titanium embraces the entire perimeter. Thin cyan and teal luminous channels, restrained blue accents, tiny circuit details, chamfered armor corners, engraved technical panels. Intricate but clean, premium hand-painted 2D game art with crisp material detail.
CRITICAL CENTRAL SAFE ZONE: leave the rectangle from x=12.5% to 87.5% and y=14% to 86% completely empty and very dark neutral navy. This central blank space is deliberate; the game draws an opaque neutral board on it later. All visible machinery, glowing pipes, armor details and colored illumination must remain outside that rectangle. Strongest visual detail at four corners. Inner edge straight and rectangular with subtly cut armor corners; never a circular tunnel.
Lighting: cyan-lit perimeter against nearly black metal, tasteful local bloom only at outer perimeter.
Absolutely NO GRID, NO squares or game pieces, NO food, NO snake, NO text, NO interface, NO logos, NO watermark. No objects or light spots floating inside the blank central rectangle. Flat 2D border illustration, not a realistic room. Opaque background.
```

### Dschungel — `jungle.png`

```text
Use case: stylized-concept.
Asset type: original finished top-down 2D game environment border artwork, no gameplay drawn.
Primary request: a lush JUNGLE world framing a dark rectangular empty arena, premium richly hand-painted fantasy game art.
Canvas: near-square 10:9, about960x864. Perfect overhead view with no horizon and no perspective. Lush tropical leaves, ferns, tangled delicate vines and moss-covered boulders cluster along all four outer edges and especially the corners. Varied broad emerald and lime leaves overlap naturally, with a few tiny pale flowers and small mossy stones; rich organic detail, warm restrained sunlight grazing only outer foliage, dense atmospheric forest edges. Jewel-green vegetation against deep cool shadow. Do not make a scenic landscape or a circular pond.
CRITICAL COMPOSITION: The central rectangular area from x=12.5% to87.5% and y=14% to86% must be completely clear, uniformly very dark neutral blue-green, no objects at all. Every leaf, rock, vine, root, flower, firefly and shaft of light stays strictly in the outer border outside that rectangle. The central calm void will later receive an opaque game board; strongest plants and rocks must remain at the extreme outer corners so they stay visible after overlay. Keep the framing lush, detailed and asymmetric, polished painted texture, sophisticated layered materials.
NO GRID anywhere, NO game pieces, NO snake, NO food or apples, NO glowing gameplay dots, NO text, NO interface, NO logos, NO watermark. No moving or floating objects in central blank space. Opaque background.
```

### Weltraum — `space.png`

```text
Use case: stylized-concept.
Asset type: production raster border environment for an overhead 2D arcade game.
Primary request: SPACE theme, original exquisite painted cosmic border inspired by purple-blue galaxies, cropped planets and asteroid fields surrounding a blank dark rectangular playfield.
Canvas near-square10:9, target960x864. Orthographic flat top-down border composition, not a perspective space corridor. Deep indigo-violet nebula ribbons and rich starfields occupy only the outer perimeter. One large partially cropped purple planet at extreme upper left, one luminous blue planet cropped at extreme lower right, smaller irregular faceted gray-purple asteroids scattered along the remaining outer edge. Tasteful magenta and cobalt cosmic atmosphere, detailed rocky craters and celestial color gradients. Strongest shapes at extreme corners, elegant cinematic painted 2D game art.
Central safe zone: The rectangle x12.5% to87.5%, y14% to86% is entirely empty nearly-black neutral navy. No star specks, asteroids, planet edges, nebula strands or light points within this central rectangle. All decoration is confined to a perimeter band, because the game overlays an opaque board in the middle. This is a decorative border, never a circle or vignette enclosing a small hole.
NO grid of any kind, NO interface lines, NO text, NO logos, NO watermark, NO snake or fruit, NO bright isolated colored cubes, NO game pieces, NO central lights. Opaque background. Crisp rich original 2D space illustration suitable as a finished game asset.
```

### Retro Pixel — `retro_pixel.png`

```text
Use case: stylized-concept.
Asset type: finished genuine PIXEL ART forest perimeter texture for a top-down 2D game.
Primary request: RETRO PIXEL forest world surrounding a completely blank dark rectangular playfield, original high-quality pixel art in classic16-bit overhead RPG style.
Composition near-square10:9 target960x864. Pure straight overhead view with NO perspective and NO horizon. A thin forest perimeter along all four outer edges, dense jewel-green pixel tree crowns on thick brown trunks clustered especially at the four corners, chunky mossy gray pixel stones, tiny pixel ferns and a few tiny yellow-orange wildflowers. Bottom edge a strip of lush dark pixel grass and rocks, left and right edges tall dense trees. Strong readable pixel clusters, intentional visible square pixels, limited green/teal/brown/gray palette, carefully stepped outlines, no smooth painted surfaces or blur. Pixel-art quality akin to a hand-crafted16-bit forest tileset, NOT voxel and NOT3D render.
CRITICAL central safe zone: rectangle x12.5%-87.5%, y14%-86% is entirely blank uniform deep neutral navy. Every tree, branch, rock, grass tuft and flower remains outside that central rectangle. The rectangle has no floor texture, no tile marks; game overlays neutral board later. Perimeter may be lush asymmetrical but never form a circular hole.
NO GRID anywhere. NO snake, NO apples, NO food, NO player or characters, NO bright colored cubes/game pieces. NO words, UI, symbols, logo or watermark. No decorative objects inside the central void. Genuine hard-edged pixel art throughout, opaque background.
```

### Vulkan — `volcano.png`

```text
Use case: stylized-concept.
Asset type: original production raster perimeter environment for a top-down 2D game.
Primary request: VOLCANO world, an intricate border of dark basalt rock with glowing orange lava seams, framing a completely empty dark rectangular game area.
Canvas near-square10:9, target960x864. Perfect orthographic overhead composition, no horizon, no perspective. Jagged charcoal and deep brown volcanic boulders surround all four extreme edges. Rich sharp basalt facets and cracked cooled volcanic crust, narrow incandescent orange-red lava channels threaded between rocks only along the perimeter. A few ember sparks at the outside corners, restrained atmospheric orange edge light, strong molten gold-orange contrast against dark stone. Premium hand-painted 2D game background, tactile detailed rock textures. Strongest rocks/lava at extreme corners. Natural asymmetrical border with a straight rectangular inner clearance, not a circular crater and not a landscape.
CRITICAL SAFE ZONE: The rectangle from x12.5% to87.5% and y14% to86% is completely blank uniform very dark neutral charcoal navy. NO lava, cracks, stones, embers, smoke or red illumination crosses into this central rectangle; it will be covered by an opaque board in the game. There are no cracks or texture marks within the central area. Artwork only frames the outside.
NO GRID anywhere, NO food or apples, NO snake, NO characters, NO bright colored cubes or game pieces, NO words, NO interface, NO logo and NO watermark. No lava flowing through the center. Opaque background.
```

### Unterwasser — `underwater.png`

```text
Use case: stylized-concept.
Asset type: polished original hand-painted environment border for an overhead 2D game.
Primary request: UNDERWATER world surrounding a large clear dark rectangular arena. Rich turquoise-blue submerged perimeter with layered sea rocks, curling kelp, branching purple and blue corals and small translucent bubbles at outer edges.
Canvas near-square10:9 about960x864. Flat orthographic top-down framing, NO horizon and NO perspective seabed landscape. Dense detailed marine plants and cobalt slate boulders frame all four edges; larger blue-lavender branching coral and aqua kelp especially in lower outer corners, a few delicate pale sea fans, tiny bubbles clinging to upper side edges. Deep underwater indigo-turquoise palette with beautiful restrained caustic highlights only on perimeter rock/kelp, cinematic yet readable premium painted 2D game art. Strongest details at extreme corners; water has sophisticated soft depth, not flat neon outlines.
CRITICAL central clearance: rectangle x12.5%-87.5% and y14%-86% must be completely empty dark neutral navy, no rays, bubbles, plants, stones, fish, coral, lights or particles there. Every decorative object and light effect stays outside this rectangle. Game overlays an opaque calm board in the middle. The border frames a rectangular space, never a circular hole. Ensure enough rich marine detail along all extreme outside edges.
NO GRID anywhere, NO snake, NO food or apples, NO bright colored cubes, NO game pieces, NO fish/characters, NO text, NO interface, NO logos or watermark. Opaque background.
```
