# Laufzeitoptimierung vom03.11.2026

> **Historisch:** Alle Messwerte dieser Datei stammen vom 03.11.2026 und sind veraltet. Aktuelle Messungen und die Änderung vom 02.12.2026 stehen im JOURNAL (Eintrag «Gesamtoptimierung … OPT-05/OPT-06»).

Die Optimierung senkt die gemessenen CPU-Kosten bei unveränderten Modellverläufen. Dichtere Szenen bleiben teilweise durch Zeichenskripte und Renderer begrenzt. Keine Grafik-/Audioqualität, Preise, Wahrscheinlichkeiten, Geschwindigkeiten oder Wirkungsdauern wurden zur FPS-Steigerung reduziert. Die vorherige uncommittierte Musik-Synchronisation ist vollständig Teil des Ausgangsstands.

## Gefundene Kosten und Änderungen

|Bereich|Beobachtung / Umsetzung|
|---|---|
|Gegnerdarstellung|Der normale Mainframe präsentierte Gegner zweimal; bei Projektilen über14ms. Eine Präsentationsnummer verhindert nur die zweite identische Aktualisierung innerhalb desselben Mainframes. Direkte advance()-Aufrufe behalten ihre sofortige Darstellung. Frische, bereits vom Modell getrennte Snapshots gehen ohne weitere tiefe Kopie an den View; andere Aufrufer behalten das Kopierverhalten.|
|Zeitgrenzen|Die Simulation baute vollständige Gegner-/Warn-/Projektildarstellungen für einen einzigen Zeitwert. next_update_boundary() fragt dieselben Fristen direkt ab.1280 exakt gleiche Werte in20 Gegnerfamilien mit wechselnden Statusbedingungen geprüft. Keine Angriffsverzögerung/Verteilung über spätere Frames.|
|Schlange / Magnet|Native Array.find-Abfragen ersetzen temporäre Körperkopien beziehungsweise GDScript-Schleifen pro Segment. visual_head_position() berechnet den benötigten Kopfpunkt ohne den gesamten Körper; Portal-/Interpolationswerte stimmen überein. Leere Zusatzapfelpfade werden ausgelassen.|
|Status / Gefahren|Faktorabfragen bauen keine Anzeige-Dictionaries mehr. Feuerzellen werden je Konfiguration einmal indiziert, vollständige Körper nur bei tatsächlichem Bedarf berechnet; Deduplication behält die bisherige Reihenfolge. Projektil-Kontaktkörper wird innerhalb des unveränderlichen Sweeps einmal gelesen. Keine längerlebigen Gameplay-Caches mit veralteten Kollisionen.|
|Darstellungsdaten|Gegnergefahren/Effekte werden je neuem Snapshot wiederverwendet; Projektilidentitäten werden über Zelle/Richtung indiziert, inklusive alter First-match-Regel. Alle Indizes werden bei Snapshotwechsel/clear verworfen. Nicht benötigte passive Daten werden nicht nochmals in die aktive Effektansicht tief kopiert.|
|Feuer / Äpfel|Gemeinsame Flammenspitzen und Tints einmal pro Draw berechnen. Statische Apfeltessellation einmal behalten und nur verschieben; gleiche Farben/Vertexzahlen, Positionsabweichung unter0,0001Pixel im Vergleich. Natürliche Bewegung und echte Beatquelle bleiben erhalten.|
|HUD|Dictionaryvergleich statt vollständiger Stringserialisierung der Fähigkeiten. Unveränderte HUD-Daten überspringen Arbeit; Layout nur bei wirklicher Grössen-/Strukturänderung. Panel-/Slot-StyleBoxen bleiben erhalten. Bewegte Balken/Zustände aktualisieren weiterhin sofort.|
|Stabilität|Native Dschungel-Hydra zeigte selten nicht triangulierbare Blätter bei senkrechter/zusammengefallener Halsnormalen. Nur diese degenerierten Posen erhalten eine gültige lokale Blattgeometrie; normale Blätter, Halsbewegung, Bosskörper und Kollision bleiben erhalten.724 Winkel-/Grenzprüfungen ergänzt.|

Die Geschichte bleibt auf höchstens9 Posen plus begrenzter Route; Ghostsuche/Bewegung bleiben an ihre bisherigen logischen Grenzen gebunden. Kein unnötiger Ringpuffer-/Thread-/Speicherformatumbau. Audio besitzt bereits zwei Musik-/acht SFX-Spieler und45 gecachte Dateien; neue Messungen zeigten dort keinen lohnenden Umbau. Alle45 Audio-Dateien und AudioManager gegenüber dem Eingang dieses Auftrags unverändert. Shopgenerierung/Rerolls sind begrenzte Aktionsarbeit; Speichern bleibt atomar im pausierten Shop, nie pro Spielframe.

**Verworfener Versuch:** Drei getrennte Warnstriche wurden testweise gemeinsam eingereicht. Nativ bei1/1,25/2-facher Skalierung pixelidentisch, aber kein belegter zusätzlicher Frame-/Drawcallvorteil. Der Versuch wurde vollständig zurückgenommen; keine vereinfachten Warnsymbole oder entfernten Animationen.

## Methode und Messergebnisse

Native Prozesse, gleiche Godot-Version/1280×720/Compatibility/NVIDIA RTX3060 Laptop/WASAPI.15 Szenarien, je20 Warmupframes und120 gemessene echte Renderframes; gemeinsame feste Seeds und1/120s Simulationsschritt. Tatsächliche Main-Szene/Schlangenbewegung/Gegner/Fähigkeiten und laufende Musik, isolierte user://tests-Dateien. Die Matrix verwendet den gemeinsamen Sandboxpfad mit Unsterblichkeit, damit alle Fälle über die komplette Stichprobe aktiv bleiben; sie ist kein menschlicher normaler Spielrun. Vorher ist die gesicherte Arbeitskopie inklusive Beat-Arbeit, **kein sauberer HEAD-Benchmark**. Bei passiven Tests sind Time Thief und Unaufhaltsam nicht aktiviert, damit sie die Messrunde nicht vorzeitig beenden.48 Projektilobjekte sind ein bewusst dichter Sandboxfall, keine neue normale Spawnregel.

Je **61 Prüfungen/0 Fehler**, tatsächliche Modellzustände und alle aufgezeichneten Zwischenverläufe in sämtlichen15 Fällen identisch. Live-Nodes bleiben je63 beziehungsweise66 bei Bossen. Zeitmessung mit Time.get_ticks_usec(), CPU-Teilkosten über ausschliesslich im Benchmark installierten Controller, Render-CPU/GPU über RenderingServer-Viewportmessung. Teilkosten können verschachtelt sein und dürfen nicht einfach addiert werden. Kein bedienter Editor-Profiler und keine Systemauslastungsprozente. RAM bezeichnet Godots statische Allokationen, nicht OS-Working-Set; Videospeicher bezeichnet den Enginezähler.

In jeder Zelle **vorher /nachher**. FPS ist1000/mittlere Framezeit; p99 ist die hohe Framezeit, kein separat gemittelter 1-%-Low-FPS-Wert.

|Szenario|FPS|Frame-Mittel ms|Frame-p99 ms|Frame-Max ms|CPU-Logik-Mittel ms|
|---|---:|---:|---:|---:|---:|
|Ohne Power-ups|59.92 /56.92|16.69 /17.57|17.96 /25.90|18.31 /27.73|2.87 /2.53|
|100 Segmente|45.45 /52.03|22.00 /19.22|26.46 /31.30|30.66 /46.10|4.19 /2.40|
|200 Segmente|44.06 /54.85|22.70 /18.23|29.80 /26.65|31.15 /26.88|3.97 /2.02|
|8 Gegner|38.29 /45.38|26.11 /22.04|34.74 /29.38|35.69 /30.48|10.80 /6.81|
|8 Jäger /48 Projektile|10.29 /12.80|97.19 /78.12|414.32 /399.28|442.70 /414.14|28.77 /15.27|
|240 Flammen|54.84 /56.26|18.23 /17.77|25.72 /24.83|27.75 /26.27|4.01 /3.10|
|Schwarzes Loch /8 Gegner|46.70 /53.36|21.41 /18.74|39.11 /24.98|40.42 /29.30|6.29 /3.84|
|Sog /30 Äpfel|51.90 /53.58|19.27 /18.67|26.17 /23.33|26.39 /24.96|3.15 /2.08|
|Geisterschlangen|50.10 /44.38|19.96 /22.53|26.07 /28.99|28.47 /33.73|4.57 /3.87|
|Boss10|19.27 /31.94|51.91 /31.30|72.80 /45.92|72.89 /48.70|10.82 /4.04|
|Boss20|22.89 /41.74|43.69 /23.96|52.95 /36.44|53.93 /36.44|10.62 /3.82|
|Gravitationsfelder|23.84 /41.25|41.94 /24.24|53.42 /31.67|57.15 /34.74|11.69 /4.36|
|Passive kombiniert|16.15 /26.20|61.93 /38.17|141.34 /85.59|243.46 /110.30|21.95 /9.89|
|Extrem /200 Segmente|47.41 /53.93|21.09 /18.54|28.75 /24.84|29.18 /24.98|4.27 /2.05|
|Passive +Musik/Beat|18.23 /20.58|54.87 /48.59|154.61 /132.40|176.83 /146.91|19.11 /13.52|

Wegen deutlich schwankender Rechnerlast wurden Vorher und Nachher abschliessend unmittelbar nacheinander mit derselben Benchmarkversion ausgeführt. Ein früherer Kontrolllauf desselben finalen Codes steht ebenfalls im JSON; dies ist keine Auswahl der jeweils günstigsten Werte. Ein gepaartes Vorher-/Nachhersample bei schwankender Desktoplast, keine statistisch abgesicherte Beschleunigungs- oder Gerätegarantie. Leichte Fälle bleiben nahe60fps; weniger CPU-Arbeit bedeutet dort Reserve. Einzelne Frame-/p99-Werte können trotz niedrigerer Logikzeit schlechter ausfallen. Volle Rohkennwerte inklusive Render-CPU/GPU, Speicher, Callzahlen und Vergleichshashes: [JSON](benchmarks/performance_2026-11-03.json).

## Ressourcen und Speicherung

Native Abschlussprobe: **182.878s**, **3171 Frames**,100 Sandboxrundenwechsel über alle20 Runden, sechs Welten/Skins, Normal/Extrem und mehrere Fähigkeiten, danach fünf normale Roguelike-Runden mit tatsächlichen Shop-Exit-Tweens sowie Classic-Richtungseingabe. Die fünf normalen Rundenenden werden durch direktes Fortschreiten der Modellzeit ausgelöst; Shop-Exit-Tweens laufen tatsächlich im nativen Loop. Das sind Funktions-/Speicherübergänge, kein vollständiges Durchspielen dieser fünf Runden. Die Classic-Richtung wird über den normalen Controllercallback ausgelöst; physische Tastaturbedienung ist damit nicht belegt. **248/0**, finale Logs ohne Parser-/Laufzeit-/Polygonfehler. Aufnahmen der sechs Welten und beider Bosse gesichtet.

|Zyklus nach Rückkehr ins gleiche Hauptmenü|Statischer Engineheap MiB|Videozähler MiB|Nodes /Orphans|Ressourcen|
|---|---:|---:|---:|---:|
|1|82.59|94.90|45 /0|170|
|2|83.13|94.93|45 /0|170|
|3|83.44|96.99|45 /0|170|
|4|83.44|96.93|45 /0|170|
|5|83.44|98.96|45 /0|170|

Flammen, Flüge und Decoys jeweils vollständig freigegeben; Player/Assetloads bleiben begrenzt. Main samt Kindern am Schluss freigegeben. Heap-/GPU-Warmup und Schwankungen sind sichtbar; kein stetig wachsender Node-/Ressourcenbestand in dieser Probe. Drei Minuten beweisen keine universelle Leckfreiheit oder mehrstündige Stabilität.

Zwanzig echte Shop-Checkpoints: Median **8.717ms**, Maximum **12.129ms**, anschliessendes Laden erfolgreich. Messung im pausierten Shop; Dateisystem/Treiber/Hardware können schwanken. Unverändertes JSON-Format, Prüfsumme, .tmp/.bak-Absicherung und SQLite-Highscores. Kein spekulativer asynchroner Schreibumbau.

## Prüfungen und Grenzen

- Godot-Import nach Pfadkorrektur Exit0; Gesamtsuite **4518/0 in87 Suiten**. Sie umfasst Classic/Roguelike/Sandbox, beide Bosse, alle Stufen/Preise/Glück/Rerolls/automatische Angebote, Speicherstände, Extrem, Portal/Graben/Sprint/Rückspulung, Kollisionen, Audio und Beat. Der Gesamtlauf lud noch die alte reine Hydra-Blattdarstellung; nach deren Korrektur frischer Fokus **2719/0** und native Abschlussprobe **248/0**, keine weitere vollständige Wiederholung behauptet.
- Frischer Fokus: neue2540 Prüfungen plus bestehende Regeln28, Feindstatus25, Apfelflug14, Enemy-Main9, Warnungen20 und Beatdarstellung83. Exakte Zeitgrenzen, lange Körper, Head-only-/Portalkoordinaten, First-match-Projektile, HUD-Werte/Layout und724 Blattgeometrien.
- Direkter Vergleich zur Eingangsdarstellung: **144/0** für Feuer/Äpfel über1/60/240/480 Flammen,30 Äpfel, verschiedene Zeiten/Beatstärken; gleiche Topologie/Farben und praktisch gleiche Punkte. Keine Verringerung des Effektbudgets.
- Absichtliche SQL-/ConfigFile-Negativdiagnosen bleiben. Gesamtsuite meldet beim Shutdown **10 ObjectDB-/6 Ressourcen-/PagedAllocator-Hinweise**, früher teils7/4. Der Ursprung dieser vollständigen Testprozess-Abschlussreferenzen ist nicht isoliert; nicht als behoben oder als Produktionsleckfreiheit ausgegeben. Gezielter Fokus und native Laufzeitfreigabe sind davon getrennt zu beurteilen; technische Nachverfolgung in TODO.
- Keine eigene akustische Hörprüfung, menschliche Spiel-/Rhythmusabnahme oder systematische Messung aller Auflösungen/Geräte. Audioasset-/Mixidentität, native Ausgabe und vorhandene Tests schützen den technischen Stand. Mehrstündige menschliche Belastungsbeurteilung bleibt offen.

## Lokale Dateianomalie

extended_ability_art.gd erschien wiederholt als Datei mit Namenszusatz2. Die Umbenennung verursachte beim Import einen echten fehlenden Preload; die betroffenen Läufe wurden abgebrochen/verworfen. Inhalt aus Ausgangssicherung plus genau den ausgeführten Patches bewiesen, ursprüngliche UID erhalten. Reines Zurückbenennen war nicht dauerhaft: schliesslich eine byteidentische Datei mit neuer Datei-ID angelegt und Kollisionskopien reversibel unter .artifacts gesichert. Auch THIRD_PARTY.md wurde unerwartet unter2-Namen vorgefunden und nach exaktem Eingangshashbeweis frisch kopiert; Inhalt/Lizenzhinweise erhalten. Ursache ungeklärt; keine Synchronisations-/Systemeinstellungen verändert. Finale Prüfungen verwenden den wieder vorhandenen Originalpfad. Zeilenendenänderungen von55 Importdateien plus Buslayout nur nach ursprünglichem SHA-256-Nachweis rückgängig gemacht; keine Parameter geändert. Persönliche Datenbank und historische Journalbytes erhalten.

## Reproduktion und verbleibende Engpässe

```powershell
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/run_tests.gd
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --path .\godot --script res://tests/benchmark_comprehensive.gd
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --path .\godot --script res://tests/benchmark_comprehensive.gd -- case=projectiles frames=120 profile_draw
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --path .\godot --script res://tests/benchmark_lifecycle.gd
```

Die dichte Projektilszene bleibt teuer: zusätzlicher Zeichentimer vor dem verworfenen Warnbündelversuch mass13,842ms mittlere Gegner-Zeichenzeit, Spitze94,615ms und7342 Draw Calls. Kein dauerhaftes60fps-Versprechen für diesen Sandboxfall. Weitere Bündelung von Projektil-/Warngeometrie müsste Alpha-Reihenfolge, AA und Designs separat nachweisen; keine Animationen/Angriffswarnungen deshalb entfernt. Auch kombinierte passive Fähigkeiten behalten aufwendige Anziehungs-/Effektspitzen. Diese Grenzen und mögliche weitere Renderarbeit sind dokumentiert, kein neuer Grafikumbau beschlossen.

Betroffene Produktionsmodule: GameController; SnakeRules; EnemyBase/Director/AbilityStatus/ProjectileHunter; BoardView/EnemyView/ExtendedAbilityArt/ChaosHydraArt; AbilityStatusView. Neue Prüfmodule liegen in tests/. Keine Commits, Pushes oder Merges.
