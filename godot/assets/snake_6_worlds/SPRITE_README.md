# Schlangenskins – sechs Welten

Dieses Paket enthält neue Comicgrafiken nach der gelieferten Stilreferenz. Alle Schlangenteile sind für die Vogelperspektive entworfen. Die seitliche Perspektive, Umgebungen, Beschriftungen und optionalen Gold-/Dunkelvarianten der Referenztabelle werden nicht übernommen.

## Inhalt und Koordinaten

Pro Welt gibt es einen Kopf, drei gerade Körperbreiten, zwei 90°-Kurven, zwei verjüngende Übergänge, eine Schwanzspitze und einen eigenen Effekt. Jede Grafik liegt als einzelne transparente PNG vor. Die Ausgabefläche ist 128 × 128 Pixel; das eigentliche Motiv ist kleiner. Dadurch haben alle Sprites einen stabilen transparenten Rand. Hochauflösende Arbeitsbilder gehören nicht zu den Spieltexturen.

Die sechs Ordner entsprechen Ruinen, Neon City, Dschungel, Vulkan, Unterwasser und Weltraum. `manifest.json` enthält tatsächliche Dateigrössen, Alpha-Messwerte, Motivgrenzen, Drehpunkte, geschätzte Anschlüsse und Dateiprüfsummen. Die Koordinaten beziehen sich auf die linke obere Ecke der fertigen 128-Pixel-PNG: +X nach rechts, +Y nach unten. Ein Motiv schaut nach oben; Schwanzspitzen laufen nach unten aus. Bei Kurven liegt der kopfseitige Anschluss oben und der schwanzseitige Anschluss links oder rechts.

## Auftrag an den Coding-Agenten

1. Den Ordner `skins` nach `res://assets/snake_6_worlds/skins/` kopieren und `manifest.json` neben `skins` ablegen. Keine eigenen Ersatzgrafiken zeichnen, keinen seitlichen Kopf einsetzen. Keine der verworfenen Cyber-Entwürfe aus vorherigen Arbeitsschritten verwenden.
2. Die Bilder als `Texture2D` importieren: Kompression **Lossless**, **Fix Alpha Border** ein, **Premult Alpha** aus. Für diesen glatten Comicstil am gemeinsamen `Node2D` **Texture Filter = Linear** einstellen. Bei starkem Herauszoomen Mipmaps erzeugen und **Linear With Mipmaps** wählen. Godot 4 stellt Filterung am `CanvasItem` ein, nicht im alten Godot-3-Importdialog.
3. Pro Teil eine `Node2D`-Instanz mit einem Kind `Sprite2D` und optional zwei `Marker2D` für Anschlüsse verwenden. Alle Teile sind Geschwister unter einem Schlangen-Root. Körperteile nicht ineinander verschachteln, sonst vererben sie die Bewegung und Drehung mehrfach.
4. Die Manifestwerte lesen. `Visual.centered = false` und `Visual.offset = -Vector2(pivot_px[0], pivot_px[1])` setzen. Markerpositionen sind `connector.position_px - pivot_px`. Die Nodeposition ist damit die Position des festgelegten Drehpunkts. PNG-Bildmitte und Anschluss sind unterschiedliche Dinge.
5. Bei einem ungedrehten Parent gilt für nach oben gezeichnete Gerade/Kopf: `rotation = direction.angle() + PI / 2.0`. Oben entspricht 0°, rechts 90°, unten 180°, links −90°. `look_at()` richtet die +X-Achse aus und benötigt dieselbe 90°-Korrektur.
6. Die Verbindung über Anschlüsse berechnen. Hinteren Anschluss des kopfwärts liegenden Teils und vorderen Anschluss des nächsten Teils zur Deckung bringen. Im gemeinsamen Parent-Koordinatensystem gilt: `next.position = joint - ((front_px - pivot_px) * next.scale).rotated(next.rotation)`. Die Anschlussnormalen müssen nach dem Drehen gegeneinander zeigen. Keine Abstände aus der PNG-Höhe ableiten; diese enthält transparente Ränder.
7. **Wachstum durch zusätzliche Mittelstücke.** Die vorhandene Schlange nicht insgesamt strecken. Die Bewegungslogik speichert einen längeren Pfad von Kopf nach Schwanz. Regulär `body_large` wiederholen. `body_medium` und `body_small` dienen den schmaleren Bereichen; sie sind keine abwechselnden Dekoelemente. Übergangsfolge: Kopf → grosse Mittelstücke → `taper_large_to_medium` → mittlere Mittelstücke → `taper_medium_to_small` → kleine Mittelstücke → Schwanzspitze. Bei kurzer Schlange die Anzahl der wiederholten Mittelstücke reduzieren; Verjüngungen in derselben Reihenfolge beibehalten. Der Körper bleibt aus oben sichtbaren Einzelteilen aufgebaut.
8. Für Rasterbewegung bei jeder Körperposition die beiden Nachbarrichtungen prüfen: gegenüberliegend = Gerade, rechtwinklig = passende Kurve. Beide Kurven lassen sich in 90°-Schritten drehen. Die gelieferten Kurven haben grosse Anschlussbreite. Für schmalere Kurven gleichmässig skalieren und die Abstände anhand der skalierten Anschlüsse neu berechnen. Dies verkürzt auch den Kurvenradius; bei fester Rasterzellengrösse sind schmale Kurven daher gesondert abzustimmen.
9. Effekte unabhängig vom Körper als `Sprite2D` platzieren und mit einem `Tween` skalieren/ausblenden. Sie sind Einzelbilder, keine fertigen Animationsframes. Der einzelne Kopf ist ebenfalls keine belegte Idle-/Bewegungs-Frameserie. Für Bewegung kann die Position leicht federn; Kopf und Anschluss dürfen dabei nicht auseinanderlaufen. Eine Animation mit mehreren gezeichneten Frames ist nicht Bestandteil dieses Pakets.
10. Kollisionen aus dem Körperkern ableiten, nie aus transparentem Rand, Blättern, Korallen oder Effektpartikeln. Die Grafik bestimmt nicht die Spiellogik. Animation, Trefferprüfung und Wachstum getrennt halten.

## Anschlüsse und ehrliche Grenzen

Bei der Randbereinigung werden Alpha-Werte unter 8/255 entfernt. In den Arbeitsbildern lagen solche fast unsichtbaren Pixel teilweise weit vom Motiv entfernt; sie würden sonst Zuschnitte verfälschen. Diese Bereinigung kann sehr schwache äussere Leuchtränder verkürzen. Sichtbare Konturen und teiltransparente Kanten bleiben erhalten. Bei wiederholbaren geraden Mittelstücken nutzt `body_width_px` vorne und hinten dieselbe wirksame Breite; `measured_width_px` hält die ursprüngliche Silhouettenmessung fest. Das verhindert, dass sich kleine Messunterschiede beim Verlängern der Schlange zu einer immer grösseren Skalierung addieren.

Für den kompakten Export werden die Motive auf ihre sichtbare Alpha-Grenze zugeschnitten und auf feste Bauteilmasse normalisiert: Kopf 76 × 88, gerade Körperteile 48/36/24 × 48, Kurven 88 × 88, Übergänge 48/36 × 48, Spitze 24 × 48 und Effekte 64 × 64 Pixel. Die Motive sitzen jeweils mittig auf transparenter 128 × 128-Pixel-Fläche. Diese Normalisierung kann das Seitenverhältnis einer Arbeitszeichnung ändern. Sie ist eine einmalige Exportaufbereitung; beim Wachsen im Spiel werden keine vorhandenen Teile gestreckt.

`godot/SnakeSkinPart.gd` ist ein optionaler Anschlusshelfer. Den Eintrag aus `manifest.json` an `configure(entry)` übergeben, danach die Rotation setzen und `attach_next(next_part)` aufrufen. Er ergänzt weder Bewegungslogik noch Kollisionssystem. Der Helfer wurde hier nicht in einer gestarteten Godot-Engine ausgeführt.

Die Einzelbilder wurden separat erzeugt und anschliessend zugeschnitten und auf Spielgrösse gebracht. Die Anschlüsse im Manifest werden aus der sichtbaren Silhouette geschätzt. **Eine pixelgenau nahtlose Kachelung ist nicht garantiert.** Manche Motive besitzen dunkle Abschlusslinien oder leicht gerundete Enden. Die im Manifest vermerkte Überlappung ist ein Startwert; im Spiel muss der Agent die Übergänge je Skin visuell prüfen. Kleine Farbsäume und Unterschiede in Plattenrhythmus oder Anschlussbreite können bestehen bleiben.

Die Referenz liefert weder echte Draufsichten noch fertig konstruierte Verbindungspunkte. Die gelieferten Draufsichten sind neue Interpretationen. Schattierung und Dekoration dürfen nicht als seitliche Ansicht der Schlange interpretiert werden. Ein Bildgenerator garantiert weder mathematisch identische Breiten noch vollständig symmetrische Augen. Grössere Kurven sind feste 90°-Bilder, keine frei verformbare Haut.

## Abnahme in Godot 4

Vor dem Positionieren Anschlussbreiten abgleichen. Bei gleichmässig skalierten Teilen gilt `next_scale = current_rear_width_px * current_scale / next_front_width_px`. Den nächsten Teil mit `Vector2.ONE * next_scale` skalieren und dann seine Anschlussposition ausrichten. `SnakeSkinPart.attach_next()` erledigt diesen Abgleich standardmässig. Das gleicht unterschiedliche Generierungsproportionen aus; die verjüngenden Teile behalten ihr eigenes Verhältnis von vorderer zu hinterer Breite. Diese Skalierung beim Aufbau eines Skins festlegen, nicht als Wachstumseffekt animieren. Die sichtbaren Kurven können dadurch grösser als 128 Pixel auf dem Bildschirm werden, während ihre PNG-Datei 128 × 128 Pixel bleibt.

- Jeden Skin auf hellem, dunklem und farbigem Hintergrund prüfen. Der schwarze Hintergrund einer Bildvorschau darf nicht mit schwarzem Bildinhalt verwechselt werden; die gemessenen Alpha-Werte stehen in `docs/transparenzbericht.json`.
- Kurze und lange Schlange nebeneinander testen. Kopfgrösse und Körperbreite bleiben beim Wachsen gleich; nur die Zahl der Mittelstücke und die Pfadlänge steigen.
- Gerade und beide Kurven in allen vier Drehungen prüfen. Übergänge zu mittlerem und kleinem Körper sowie zur Spitze ohne sichtbare Löcher ausrichten. Die tatsächliche Anschlussbreite beachten und bei Bedarf geringfügig überlappen.
- Prüfen, dass alle Motive in der Vogelperspektive bleiben, Effekte separat laufen und Kollisionen dem Körperkern folgen.
- Die mitgelieferte Übersicht und Anschlussvorschau dienen der Sichtprüfung. Eine Prüfung im laufenden Godot-Projekt ersetzt das nicht. Ohne tatsächlich gestartetes Godot wird kein erfolgreicher Engine-Test behauptet.

## Offizielle Godot-Quellen

- [Sprite2D: centered und offset](https://docs.godotengine.org/en/stable/classes/class_sprite2d.html)
- [Bildimport, Alpha und Mipmaps](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html)
- [CanvasItem: Texturfilter](https://docs.godotengine.org/en/stable/classes/class_canvasitem.html)
- [Node2D: Drehung und look_at](https://docs.godotengine.org/en/stable/classes/class_node2d.html)

Die verwendeten Generierungsanweisungen stehen in `docs/generierung.json`. Generiert mit dem integrierten Bildwerkzeug; keine API-/CLI-Ersatzgenerierung.
