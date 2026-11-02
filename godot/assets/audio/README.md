# Originales Audio – Snake

Alle zehn Musikstücke und 35 Soundeffekte wurden für dieses Projekt von Codex mit `tools/generate_audio.py` komponiert beziehungsweise synthetisiert. Keine heruntergeladenen Audiodateien, Samples, MIDI-Dateien, fremden Melodien oder Trainingsdatensätze wurden als Material verwendet. Es gibt daher keine fremden Audio-Quellen oder Asset-Lizenzpflichten. Die tatsächliche KI-Erstellung wird hier ausdrücklich ausgewiesen; eine menschliche Komposition oder Hörabnahme wird nicht behauptet.

Die mitgelieferten `.ogg`- und `.wav`-Dateien funktionieren unmittelbar in Godot. Python und seine Bibliotheken sind ausschliesslich optionale Entwicklungswerkzeuge; das Spiel generiert nichts zur Laufzeit und benötigt keinen Download.

## Musik

| Datei | Originaltitel | Tempo | Länge | Klanggestaltung |
|---|---|---:|---:|---|
| `music/cyber.ogg` | Neon Circuit | 112 BPM | 68,57 s | Synthbass, elektronischer Beat, mehrstimmige Arpeggien |
| `music/jungle.ogg` | Canopy After Rain | 108 BPM | 71,11 s | Tom-/Holzpercussion, Flöte, synthetische Vogelrufe |
| `music/space.ogg` | Orbit of Glass | 84 BPM | 68,57 s | Schwebende Akkorde, FM-Glocken, zurückhaltende Impulse |
| `music/retro.ogg` | Pocket Constellation | 128 BPM | 67,50 s | Puls-/Dreieckklänge, Arcade-Motiv und Chip-Beat |
| `music/volcano.ogg` | Obsidian Engine | 132 BPM | 65,45 s | Tiefer Sägezahnbass, dunkle Akkorde, treibende Drums |
| `music/underwater.ogg` | Luminous Current | 96 BPM | 80,00 s | Weiche Akkorde, fliessende Glockenmelodie und Blasenimpulse |
| `music/menu.ogg` | One More Spiral | 112 BPM | 68,57 s | Eingängiges eigenes Titelmotiv mit Synthbegleitung |
| `music/shop.ogg` | Quiet Exchange | 104 BPM | 73,85 s | Ruhige Marimba-/Synthbegleitung, weiche Percussion |
| `music/boss10.ogg` | Teeth of the Machine | 140 BPM | 61,71 s | Industrieller Rhythmus, metallische FM-Klänge, bedrohlicher Bass |
| `music/boss20.ogg` | Three Crowns of Chaos | 156 BPM | 61,54 s | Schneller dichter Bossbeat, dramatische Mollmelodie, synthetische Chorakkorde |

Jede Komposition besitzt vier Abschnitte mit unterschiedlichen Melodievarianten, Instrumentierung, Rhythmusdichte und Antwortarpeggien. Die musikalische Taktlänge wird beibehalten; ausklingende Stimmen und Delay werden um die Loopgrenze geschrieben. Eine 8-ms-Endpunktkorrektur beseitigt verbleibende Oszillator-Sprünge ohne eine stille Lücke. Godot setzt die Vorbis-Streams auf Loop. Musik ist Stereo-Vorbis mit 22.050 Hz; diese bewusste Bandbreite passt zum Synth-/Arcade-Stil und hält alle fertigen Audiodateien zusammen unter 6 MiB.

## Soundeffekte

35 kurze originale Stereo-PCM-WAV-Dateien mit 22.050 Hz/16 Bit: `apple`, `apple_gold`, `purchase`, `upgrade`, `shop_open`, `reroll`, `round_complete`, `round_start`, `death`, `enemy_destroyed`, `boss_spawn`, `boss_destroyed`, `shield`, `portal`, `sprint`, `frost`, `slow`, `shock`, `rewind`, `phoenix`, `predator`, `double`, `burrow`, `apple_breeder`, `fire_tail`, `snake_king`, `cosmic`, `unstoppable`, `black_hole`, `ui_select`, `ui_confirm`, `luck`, `magnet`, `static_field`, `time_thief`.

Die Instrumente verwenden additive und Frequenzmodulations-Synthese, bandbegrenzte Harmonische, ADSR-artige Hüllkurven, gefiltertes Rauschen, Frequenzverläufe, Stereoverteilung und Delay. Die Effekte sind Einzelimpulse und werden nicht als dauerhafte Fähigkeitsschleifen abgespielt. Gleichzeitigkeit und Wiederholungsrate begrenzt der AudioManager.

## Reproduzieren und prüfen

Entwicklungsabhängigkeiten der tatsächlich verwendeten Umgebung: Python 3.13, NumPy 2.5.4 und SoundFile 0.14.0 mit gebündeltem libsndfile/Vorbis. Bibliothekscode befindet sich nur im ignorierten lokalen Werkzeugordner. NumPy/SoundFile verwenden BSD-Lizenzen, libsndfile LGPL; diese Encoder/Entwicklungsbibliotheken werden nicht mit dem Spiel ausgeliefert.

```powershell
& .\.tools\python\python.exe tools/generate_audio.py
& .\.tools\python\python.exe tools/generate_audio.py --verify
```

Die Noten, Rauschfolgen und Arrangements verwenden feste Seeds. Container-Metadaten des OGG-Encoders können sich zwischen Generierungen ändern; Bitidentität wird nicht zugesichert. Der Generator schreibt `manifest.json` mit Hashes, exakter Länge, Pegel, RMS, Loopstatus, Seed und Dateigrösse. Die Prüfung dekodiert alle Dateien, kontrolliert Hashes/Format/Stereo, endliche nichtstille Samples, Peak-Headroom und mindestens 60 Sekunden je Musikstück. Sie ersetzt keine subjektive Hörprüfung. Eine solche Hörabnahme wurde in dieser Entwicklungsumgebung nicht durchgeführt.

Ein erster Versuch mit einem gesamten Musikbuffer pro libsndfile-Aufruf führte unter Windows zu einem Encoder-Stacküberlauf. Die gespeicherte Implementierung verwendet geprüfte 4096-Frame-Schreibblöcke; dies betrifft nur die einmalige Offline-Erzeugung, nicht Godot.
