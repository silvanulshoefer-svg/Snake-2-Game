# Snake Roguelike – Comic-UI, Version 2

139 separate RGBA-PNGs für die vorhandene Oberfläche. Keine Texte, fertigen Menüseiten oder Spielprogramme. Die mitgelieferte Bestandsaufnahme ist die Grundlage der Zuordnung. Bestehende Hintergründe, Schlangen, Layouts und Mechaniken bleiben im Projekt erhalten; sie sind nicht erneut in diesem ZIP enthalten.

## Inhalt

- 22 neu illustrierte, freigestellte Power-up-Icons mit 128 × 128 Pixeln; keine Kartenrahmen und keine Upgrade-Duplikate.
- 5 transparente Shoprahmen mit jeweils exakt 726 × 760 Pixeln.
- Wiederverwendbare Panels, fünf Buttonzustände in zwei Grössen, Eingabefelder, Schalter, Slider, Scroll- und Fortschrittselemente.
- Navigation, HUD und vier Ability-Slot-Zustände; HUD-/Navigationsicons und Äpfel mit 64 × 64 Pixeln.
- 9 Feedbackanimationen mit je 6 einzelnen PNG-Frames, 256 × 256 Pixel. Reroll und Seltenheitsglanz sind neu illustriert; sieben Sequenzen stammen aus dem vorhandenen Comic-Erweiterungspaket.

## Auftrag an den Coding-Agenten: Godot 4

1. Den Ordner beispielsweise nach `res://art/comic_ui_v2/` kopieren. Nur Grafikressourcen an vorhandenen Controls austauschen. Texte, Signale, Eingaben, Spielregeln, Bildschirmpositionen und responsive Berechnungen beibehalten.
2. PNGs verlustfrei importieren; Filter Linear verwenden. Für UI keine Mipmaps benötigen. Transparenz erhalten, kein farbiges Hintergrundrechteck hinzufügen. Texturen nicht auf ihre sichtbare Boundingbox beschneiden: Die gelieferten Canvasgrössen und Animationsmittelpunkte sind absichtlich einheitlich.
3. `manifest.json` ist die verbindliche Dateiliste. `png_pixels` beschreibt physische PNG-Pixel. `source_patch_px` enthält NinePatch-Ränder in der Reihenfolge links, oben, rechts, unten. `logical_patch_units` beschreibt ihre gewünschte sichtbare Dicke. Content-Margins für Text sind unabhängig davon und müssen zum bestehenden Layout passen.
4. NinePatchRect oder StyleBoxTexture verwenden und nur die Mitte/geraden Schienen strecken. Die meisten UI-Texturen sind mit 2 Pixeln pro logischer Einheit exportiert. Die Quellränder dürfen deshalb nicht ungeprüft als gleich grosse logische Ränder übernommen werden. Eine Möglichkeit ist ein Grafik-Unterelement mit doppelter interner Grösse und visueller Skalierung 0,5; das bestehende äussere Control behält seine logische Grösse. Eine gleichwertige Theme-Integration ist möglich. Godot halbiert StyleBox-Texturränder nicht automatisch. Die im Manifest genannten Mindestgrössen beachten.
5. Beispiele: Shoprahmen 726 × 760 ergibt regulär 363 × 380 logische Einheiten; seine Höhe darf per NinePatch dem bestehenden Bereich 328–380 folgen. Panel 1344 × 784 entspricht 672 × 392; Eingabe 992 × 104 entspricht 496 × 52. Diese Werte sind keine neuen Bildschirmpositionen. Die bestehende Menütransformation des logischen 736 × 720-Canvas bleibt erhalten. Shop und HUD verwenden ihre eigenen vorhandenen Koordinatenräume.
6. Buttons: normal, hover, pressed, disabled und selected an die vorhandenen Zustände binden. Kompakte Varianten sind für kleine Schaltflächen vorgesehen. Für auswählbare Tabs/Difficulty/Resolution kann dieselbe vollständige Buttonfamilie verwendet werden. Die zusätzlichen tab_normal/tab_selected sind alternative Tabgrafiken für diese zwei Zustände, keine eigene vollständige Fünfzustandsfamilie. Fokus bei Buttons über die vorhandene Fokusdarstellung erhalten; input_focus für den Texteingabefokus verwenden.
7. Icons proportional in vorhandene Rechtecke einpassen. Power-up-Dateien sind 128 × 128, die Shopdarstellung bleibt 54 × 54. Roter Apfel ist eine gemeinsame Ressource für HUD (22 × 22), Shop (29 × 29) und Spielfeld; keine neuen identischen Dateien anlegen. Äpfel im Spielfeld nach bestehender Zeichenlogik innerhalb der 42er-Zelle zeichnen, nicht auf PNG-Pixelmasse vergrössern.
8. Shoprahmen haben eine transparente Mitte. Bei Bedarf base.png als getrennte ruhige Unterlage dahinter verwenden; Icon, Seltenheit, Beschreibung, Preis und Kaufzustand bleiben dynamische Controls. Rahmen niemals in die Power-up-Icons einbacken.
9. Sieben Ability-Slots verwenden die vier gelieferten Slotbilder, wobei ein Slot reserviert bleibt. Keine zusätzliche Fähigkeit oder Tastenbindung erfinden. Cooldownwerte und Masken stammen aus der vorhandenen Laufzeitlogik; slot_cooldown ist nur die grafische Grundfläche.
10. Effekte als vorhandene UI-Feedbacksequenzen mit frame_00 bis frame_05 einsetzen, 12 fps, einmalig; 256er-Canvas mit Mittelpunkt (128,128) beibehalten. Completion wird für Rundenabschluss und Sieg gemeinsam genutzt. Hover/Klick werden durch Buttonzustände dargestellt. Bei deaktivierten Animationen bestehende Einstellung respektieren. Keine prozeduralen Spieleffekte oder Gegner ersetzen.

## Geometrie und Grenzen

Die Bestandsaufnahme beschreibt 40 × 20 Spielfeldzellen zu 42 × 42 und das Referenzrechteck (120,120,1680,840). Ältere Angaben zu 28 × 14 oder 60er-Zellen sind dafür nicht massgeblich. Dieses Paket enthält keinen neuen Rasterhintergrund und ändert die bestehenden 13 Hintergrundbilder nicht.

Alle PNGs wurden auf tatsächliche Alpha-Transparenz, Abmessungen, freie Aussenkanten und Dateiintegrität geprüft. Power-ups wurden zusätzlich bei 54 Pixeln, Äpfel bei 42 Pixeln visuell beurteilt. Handgezeichnete Formen behalten kleine Asymmetrien; exportierte Panelschienen wurden für wiederholbares Strecken vereinheitlicht. Leichte Lichtkanten gehören zur Illustration.

Es lag die technische Bestandsaufnahme vor, jedoch kein ausführbares Godot-Projekt und keine optionalen SVG-Originale. Ein Import-/Interaktionstest in Godot wurde daher nicht durchgeführt. Nach Einbau insbesondere Fokus, Kontrast, kleine Fenster, Shopkarten und native Popups prüfen. Keine unbekannten Popupabmessungen annehmen. Bossanzeige enthält Name, Runde, Phase und Überlebenszeit; keine neue Boss-Lebensleiste hinzufügen. Der Fortschrittsbalken gehört zum vorhandenen Bossintro.

## Dokumentation und Herkunft

`docs/UI_ZUORDNUNG.md` ordnet Ressourcen den vorhandenen Ansichten zu. `manifest.json` enthält Grössen, Ränder, Verwendungen, Alpha-Messwerte und SHA-256. `docs/PRUEFBERICHT.json` protokolliert die technische Prüfung. Auftrag und Bestandsaufnahme sind unter `docs/` erhalten.

56 neue Quellillustrationen wurden mit dem integrierten Bildgenerator erstellt. Die Einzeldateien wurden danach freigestellt, zugeschnitten, skaliert beziehungsweise für NinePatch aufbereitet. Ausgewählte bereits vorhandene Comic-Symbole, Schienen und sieben Effektsequenzen wurden weiterverwendet; Details und Generierungsprompts stehen in `docs/GENERIERUNG.json` sowie den Provenienzangaben im Manifest. Dieses Dokument behauptet keine Exklusivität oder zusätzliche Rechte an fremden Vorlagen. Keine externen Markenlogos oder Schriftdateien sind enthalten.
