# Musikgebundene visuelle Akzente

Die vorhandenen Musikstücke, der echte Apfelbiss und die Registrierkasse bleiben als Dateien unverändert. Synchronisiert werden nur geeignete Darstellungsteile. Keine Bewegung, Kollision, Wirkungsdauer, Betäubung, Apfelgutschrift oder Eingabe wartet auf einen Beat.

## Eine Quelle für alle Ansichten

`scripts/audio/music_beat_clock.gd` enthält die exakten Kompositionsdaten der zehn vorhandenen Stücke. Sie stammen aus dem ursprünglichen Generator/Assetmanifest, nicht aus einer laufenden Spektralanalyse. Alle Stücke beginnen auf Beat0 und haben4 Viertel pro Takt. Die tatsächlichen Dateilängen enthalten ganze Takte.

| Musik | BPM | Takte |
|---|---:|---:|
| Cyber Neon / Hauptmenü | 112 | 32 / 32 |
| Dschungel | 108 | 32 |
| Weltraum | 84 | 24 |
| Retro Pixel | 128 | 36 |
| Vulkan | 132 | 36 |
| Unterwasser | 96 | 32 |
| Shop | 104 | 32 |
| Maschinenwurm | 140 | 36 |
| Chaos-Hydra | 156 | 40 |

`AudioManager.rhythm_snapshot()` liest die tatsächliche Musikposition und korrigiert sie entsprechend der [Godot-Dokumentation zur Audiosynchronisation](https://docs.godotengine.org/en/stable/tutorials/audio/sync_with_audio.html): Wiedergabeposition plus Zeit seit dem letzten Mix minus gemeldete Ausgabelatenz. Die Ausgabelatenz wird beim Einrichten einmal abgefragt. Daraus entstehen zyklische Viertel-/Halbbeat-/Taktphasen sowie kurze weiche Impulse. Kleine rückwärtige Abfrageabweichungen werden begrenzt, echte Loops und grössere Seeks bleiben unmittelbar erhalten. Es wird kein eigener Beat-Zeitgeber aufaddiert.

Bei Überblendungen folgt die Phase der hörbar dominanten Musikstimme. Eine kleine Hysterese verhindert ständiges Hin-/Herschalten zwischen zwei fast gleich lauten Stimmen. Die neue Stimme übernimmt, sobald sie klar dominiert. Die beiden Musikspieler bleiben dieselben wie zuvor. Stummgeschaltete Musik läuft intern weiter und liefert weiterhin Rhythmus; ein angehaltener Musikspieler liefert keinen aktiven Beat. Vor dem ersten tatsächlich ausgegebenen Audiobuffer wird kein vorgezogener Startbeat ausgegeben.

Der Controller fragt genau einen Snapshot pro dargestelltem Mainframe ab und verteilt ihn direkt an Spielfeld, Gegnerdarstellung, Welt, Menü und Shop. Es werden keine Menü-Kontexte pro Beat neu aufgebaut. Verdeckte oder angehaltene Weltflächen behalten ihren Zustand und werden nicht zusätzlich rhythmisch neu gezeichnet; der Shop erhält seinen eigenen Lichtimpuls. Bei Spielpause hält die Darstellung ihren letzten Zustand; beim Fortsetzen wird sofort die aktuelle Musikposition gelesen. Das gilt auch für Audioeinstellungen aus einer Pause. Es gibt keine nachzuholenden Rhythmustimer.

## Gestaltung und Grenzen

- **Feuerschweif:** Die bestehenden Spitzen werden im Beat etwas höher und heller; die erste Zählzeit ist stärker. Natürliche Flammenbewegung bleibt erhalten. Bei mehr als24 Flammen wird die Zusatzintensität sanft reduziert, ohne eine Flamme zu entfernen oder ihre Lebensdauer zu verändern. Vertex-/Drawzahl bleiben gleich.
- **Statisches Feld, schwarzes Loch, kosmischer Sog und Schild:** Dezente Ring-, Wirbel-, Körper- und Kopflichtakzente. Vorhandene Partikelbudgets und Bewegungen bleiben erhalten.
- **Bosse:** Nur leuchtende Farbanteile reagieren; Körperkontur, Position, Angriffsflächen und Animationstempo bleiben identisch.
- **Welten:** Cyber/Vulkan stärker, Dschungel/Weltraum/Unterwasser sanfter, Retro mit gestuften Lichtwerten. Weltimpulse zeichnen ausschliesslich vier Bereiche ausserhalb des Spielfelds. Vorhandene Grid-/Kollisionsfelder werden nicht übermalt.
- **Menü/Shop:** Zurückhaltende Hintergrundbeleuchtung, ohne zusätzliche Nodes, Partikelsysteme oder eigene Timer.

Die bestehenden Schalter für Skin-Effekte und Hintergrundanimationen behalten ihre Bedeutung. Zusätzlich schaltet **Einstellungen → Grafik → Musiksynchronisierte Effekte** die neuen Akzente ein/aus. Standard istEin. Die Einstellung wird unabhängig von Audiopegeln in der vorhandenen Erscheinungsbild-Config gespeichert; alte Dateien erhalten den Standard nur im Speicher, unbekannte Schlüssel bleiben erhalten.

## Lautstärken

`AudioManager.sound_gain_db()` setzt **Apfel und Goldapfel auf+3dB**, **gewöhnliche Auswahl-/Bestätigungssounds auf−6dB**. Alle anderen SFX erhalten0dB Zusatz, insbesondere Kauf/Upgrade, Tod und Bossbeginn. Die WAV-/OGG-Dateien und allgemeinen Master/Music/SFX-Regler bleiben unverändert. Limiter, Sammel-Cooldown und maximal zwei Crunch-Stimmen gelten weiterhin. Aktionssounds werden unmittelbar ausgelöst und nicht musikalisch verzögert.

## Tatsächliche Beurteilung

Automatisierte Phasen-/Loop-/Pausen-/Seekprüfungen und eine dreiminütige native Positionsspur decken die technische Synchronisation ab. Native Bilder der tatsächlichen Main-Szene zeigen Feuer und Bossleuchten mit der echten Audiophase. Das ersetzt keinen menschlichen Hör-/Sehtest und keine akustische End-to-End-Latenzmessung. Insbesondere können Gerät, Treiber, Bluetooth und Render-Frametimes zusätzliche Wahrnehmungslatenz verursachen. Keine universelle FPS- oder Gerätelatenzgarantie. Befehle, Messwerte und Grenzen stehen in [TESTING.md](TESTING.md), offene menschliche Beurteilung unter SYNC-04 in [TODO.md](../TODO.md).
