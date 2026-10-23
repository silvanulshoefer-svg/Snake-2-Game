# Darstellung, Animationen und Designauswahl

Aufträge vom **23.10.2026**: bestehendes Godot-Snake verbessern und anschliessend die Gestaltung nach Bildreferenz anpassen. Keine Gegner, Power-ups, zusätzlichen Modi oder anderen Kollisions-/Punkteregeln. Silvans frühere Funktionsprüfung betrifft die Migrationsversion. Zur aktuellen Version meldet der Nutzer inzwischen „ich habs getestet, ist alles gut“; einzelne Prüfmethoden und ausführender Name nicht gesondert genannt. Details in [TESTING.md](TESTING.md).

## Bewegung und Eingaben

Das Regelmodell bewegt die Schlange weiterhin in ganzen Zellen auf einem 24 × 20-Brett. Die Darstellung speichert die vorherigen und aktuellen Zellen und interpoliert jede Position anhand des Anteils am aktuellen Bewegungsintervall. Die drei Geschwindigkeiten bleiben 180/120/75 ms pro Zelle. Nur die Grafik kennt Pixel; Kollision, Wachstum, Nahrung und Punkte verwenden ausschliesslich Rasterkoordinaten.

Ein verbundener Körperpfad enthält auch die tatsächlichen Rasterecken. Die Darstellung rundet diese mit kurzen Kreisbögen ab und zeichnet einen zusammenhängenden Körper mit einem zum Ende hin schmalen Schwanz. Es gibt keine viereckigen Segmentstempel oder Leuchthalos. Der Kopf dreht sich über den kurzen Winkel zur neuen Richtung. Bei Pause bleiben Bewegungsanteil und visuelle Historie unverändert; beim Fortsetzen wird die bisherige Position weiterverwendet. Lange Frames holen höchstens einen Raster-Schritt nach, sodass keine vorgemerkten Wendungen in einem einzigen Sprung verschwinden.

`scripts/core/snake_rules.gd` speichert maximal **drei zukünftige Richtungswechsel**. Eine neue Richtung wird gegen den letzten Queue-Eintrag geprüft, sonst gegen die aktuelle Richtung. Gleiche Richtung, direkte Umkehr, nicht-kardinale Werte und Eingaben bei voller Queue werden ignoriert. Jeder reguläre Schritt entnimmt höchstens den ältesten Turn. Beispiel: rechts → schnell oben/links/unten → drei aufeinanderfolgende Schritte nach oben, links und unten. Ob ein gültiger Weg anschliessend den eigenen Körper trifft, entscheidet weiterhin die normale Kollisionserkennung.

`scripts/input/input_router.gd` liefert Godots unverbrauchte Tastenereignisse an das Modell. Pfeile und WASD teilen dieselbe Queue; Texteingaben werden zuerst von nativen Controls verarbeitet. Pause löscht vorgemerkte Turns und nimmt keine neuen Spielrichtungen an. Start, Neustart, Rückkehr ins Hauptmenü, Kollision und Sieg leeren die Queue ebenfalls.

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
| Hintergrund Klassisch | `classic` | Dunkelblaues, ruhiges Raster |
| Hintergrund Sternennacht | `starlight` | Indigo mit Mond, Sternen und Sternbildern |
| Hintergrund Abendrot | `dusk` | Warme Terrakottatöne, Sonne und Hügel |
| Hintergrund Garten | `garden` | Dunkelgrüne Blattformen am Rand |
| Hintergrund Papier | `paper` | Helles Creme, Punktraster und Heftlinie |
| Hintergrund Lagune | `lagoon` | Petrol mit Wasserlinien und konzentrischen Konturen |

Alle 30 Muster-/Hintergrundkombinationen lassen sich mit einer eigenen Farbe verbinden und sind kosmetisch. Kopf, Körper und Schwanz verwenden dieselbe Grundfarbe; kein Design verändert Tempo, Punkte, Länge oder Kollision. Die Referenz dient als Gestaltungsvorlage; die Formen entstehen prozedural ohne übernommene Bilddatei oder zusätzliche Bibliothek.

`scripts/presentation/snake_art.gd` wird von Spiel, Menüillustration und Vorschauen gemeinsam verwendet. Ein `ArrayMesh` zeichnet den durchgehenden Körper mit schmalem Rand für helle/dunkle Farben. Gerade Abschnitte verwenden wenige Punkte; Kurven, Verdauungswelle und Schwanz erhalten mehr Details. Ein kleines gecachtes Motiv-Mesh wird per `MultiMesh` entlang des Körpers wiederholt. Es entsteht kein Tween oder Node pro Segment. Hintergrundgeometrie ist statisch und gecacht; Vorschau und Spiel verwenden denselben Renderer mit abgerundeten Grenzen.

Im Hauptmenü **Einstellungen** öffnen. Unter **Schlangenfarbe** sechs Vorgaben wählen oder **Eigene Farbe wählen …** öffnen und RGB/Hex einstellen. Die Vorschauen ändern sich während der Eingabe, ohne das Popup neu aufzubauen. Schliessen speichert die Farbe einmal; das Menü wird erst nach dem nativen Schliessvorgang aktualisiert. Unter **Schlangenmuster** und **Hintergrund** eine Karte wählen. Maus sowie Tab/Shift+Tab/↑/↓ und Enter funktionieren. Umrandung, Punkt und „Aktuell“-Text zeigen die Auswahl. Die drei Schwierigkeitsbuttons bleiben vorhanden.

`scripts/data/appearance_catalog.gd` enthält stabile IDs und Paletten. `scripts/ui/appearance_preview.gd` verwendet dieselben Daten für Vorschauen, `scripts/presentation/board_background.gd` zeichnet das ausgewählte Spielfeld. Weitere Designs lassen sich durch zusätzliche Katalogeinträge und passende Muster ergänzen, ohne Rasterregeln umzubauen. Der Hintergrund wird bei Auswahl neu gezeichnet und bleibt während des Spielens statisch.

## Speicherung und Fehler

Die beiden Design-IDs und die deckende RGB-Grundfarbe werden mit Godots [ConfigFile](https://docs.godotengine.org/en/stable/classes/class_configfile.html) unter **`user://appearance.cfg`** gespeichert. Hier unter Windows: `%APPDATA%\SnakeSilvanRobinGodot\appearance.cfg`. Dafür ist `scripts/data/preferences_store.gd` zuständig. Highscores bleiben unverändert in SQLite und werden nicht umgewandelt. Die Schwierigkeit bleibt wie bisher nur für die laufende Sitzung gültig.

Eine erfolgreiche Auswahl wird über eine temporäre Datei im gleichen Verzeichnis gespeichert und anschliessend ersetzt. Bei Schreib-/Ersetzungsfehler bleibt die vorherige Datei erhalten; eine Meldung erklärt, dass die sichtbare Auswahl nur für diese Sitzung gilt. Erneutes Auswählen versucht die Speicherung wieder. Eine beschädigte vorhandene Einstellungsdatei wird nicht überschrieben; nach ihrer externen Reparatur das Spiel neu starten. Unbekannte IDs fallen auf Klassisch zurück. Alte Dateien ohne Farbwert bleiben lesbar und übernehmen im Speicher die bisherige Grundfarbe; blosses Laden schreibt die Datei nicht um. Ungültige Farbwerte werden mit Hinweis durch Mint ersetzt. Eigene Farben sind immer deckend; nicht endliche oder ausserhalb 0–1 liegende Komponenten werden abgelehnt. Zusätzliche Config-Schlüssel bleiben erhalten.

## Prüfung in Godot

Projekt wie bisher über `project.godot` öffnen und **F5** drücken. Automatische Befehle, tatsächliche Ergebnisse, Messungen und Grenzen stehen in [TESTING.md](TESTING.md). Für die neue menschliche Prüfung:

1. In jeder Schwierigkeit schnell oben/links/unten drücken, während die Schlange rechts läuft. Die drei Turns müssen über drei Schritte erfolgen. Vier oder mehr gültige Turns dürfen den Puffer nicht vergrössern; direkte Umkehr und doppelte Richtung bleiben wirkungslos.
2. Mehrere Äpfel fressen: pro Apfel genau ein Punkt und ein Segment, Maulbewegung, Apfelstücke, Verdauungswelle und weiches Wachstum. In einem Effekt pausieren, kurz warten und fortsetzen: Positionen/Effekte dürfen während Pause nicht weiterlaufen oder beim Fortsetzen springen.
3. Wand und Körper treffen: sofortiger Bewegungsstopp, ungefähr eine Sekunde Animation, dann Game Over. Währenddessen Tasten drücken; danach neu starten. Keine alten Effekte oder verzögerte Game-Over-Auslösung dürfen zurückbleiben.
4. Alle fünf Muster und sechs Hintergründe mit Maus/Tastatur vergleichen. Eigene Farbe mehrfach live ändern, Picker schliessen und erneut öffnen. Einfarbig soll gleichmässig gefärbt sein; Botanik zeigt helle Blätter. Weisse Schlange auf Papier und schwarze Schlange im dunklen Raster auf Lesbarkeit prüfen. Spiel vollständig beenden und neu starten: Farbe, Muster und Hintergrund bleiben erhalten; Schwierigkeit startet wieder mit Normal. Highscores weiterhin speichern und neu laden.
5. Längere Runde auf euren Geräten spielen: runde Kurven ohne sichtbare Kästchen, zusammenhängender Körper, schmaler Schwanz, fehlendes Schlangenleuchten, Lesbarkeit, Animationen und Performance beurteilen. Datum, ausführende Person, Gerät und tatsächliche Ergebnisse im Journal festhalten.

Der erfolgreiche aktuelle Spieltest wurde gemeldet; einzelne Checklistenmethoden werden daraus nicht pauschal abgeleitet. Commit und Push sind inzwischen ausdrücklich beauftragt. Keine Freigabe zum Löschen der Pygame-Referenz oder zum Merge.
