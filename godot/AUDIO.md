# Audiosystem

Das Spiel enthält zehn originale Musikstücke und 35 Soundeffekte (31 Originalsynthesen, vier bearbeitete CC0-Aufnahmen), vorab von Codex komponiert/synthetisiert beziehungsweise aus den nachgewiesenen Aufnahmen bearbeitet. Die fertigen Dateien liegen unter `assets/audio/`; beim Spielen werden weder Audiodaten erzeugt noch Downloads oder Python benötigt. [Titel, Verfahren, Herkunft und Entwicklungsabhängigkeiten](assets/audio/README.md) und das Manifest dokumentieren die Dateien.

## Aufbau

`scripts/audio/audio_manager.gd` ist ein einzelner Dienst als Kind des bestehenden Main-Controllers. Er lädt die 45 Streams beim Einrichten einmal in einen Cache. Zwei wiederverwendbare Musikspieler überblenden mit einer weichen Kurve über **0,85 Sekunden**. Schnelles Zurückwechseln verwendet eine vorhandene Stimme; eine dritte Anforderung ersetzt nur die leisere der zwei Stimmen. Nach dem Übergang wird die alte Stimme gestoppt. Es werden keine Musik-Tweens oder zusätzlichen Player pro Ereignis erzeugt.

`default_bus_layout.tres` enthält **Master**, **Music** und **SFX**. Music und SFX senden an Master; ein Hard-Limiter mit −1 dB Ausgangsgrenze schützt den Gesamtmix. Der Manager stellt fehlende Busse beim Initialisieren auch ohne Editorlayout bereit. Musik liegt unter den kurzen Vordergrundeffekten.

Der SFX-Pool enthält **acht feste Spieler**. Pro Effekt gelten Cooldowns; normale und goldene Äpfel teilen eine 220-ms-Sammelgrenze, wobei ein Goldklang einen gerade abgespielten normalen Klang ergänzen darf. Menü-Hover wird gedrosselt. Feuer, kosmische Energie und andere dauerhafte Effekte haben längere Wiederholungsgrenzen. Kritische Signale wie Tod oder Phönix haben Vorrang gegenüber leisen Sammel-/Menügeräuschen. Ein Burst sammelt weiterhin alle echten Äpfel, spielt aber nur wenige Klänge ab. Maximal zwei Crunch-Stimmen dürfen gleichzeitig laufen. Der AudioManager beeinflusst weder Guthaben noch Wachstum oder Kollisionen.

## Musikzuordnung

| Spielzustand | Stück |
|---|---|
| Hauptmenü, normale Menüseiten, Game Over/Sieg | One More Spiral (`menu`) |
| Cyber Neon / Hintergrund `classic` | Neon Circuit (`cyber`) |
| Dschungel / `garden` | Canopy After Rain (`jungle`) |
| Weltraum / `starlight` | Orbit of Glass (`space`) |
| Retro Pixel / `paper` | Pocket Constellation (`retro`) |
| Vulkan / `dusk` | Obsidian Engine (`volcano`) |
| Unterwasser / `lagoon` | Luminous Current (`underwater`) |
| Maschinenwurm, Runde 10 | Teeth of the Machine (`boss10`) |
| Chaos-Hydra, Runde 20 | Three Crowns of Chaos (`boss20`) |
| Shop und Bossabschluss vor dem Shop | Quiet Exchange (`shop`) |

Pausieren und Audioeinstellungen innerhalb einer Pause behalten das aktuelle Stück. Die Spieluhren, Gegner und reservierten Apfelflüge bleiben dabei angehalten und erhalten. Die nächste normale Runde verwendet wieder die ausgewählte Weltmusik. Dieselbe Zuordnung gilt für Classic, Roguelike und Sandbox; Bossmusik gilt nur für tatsächliche Bossrunden. Alle zehn Vorbis-Streams laufen als Schleifen; Länge jeweils 61,54–80 Sekunden.

## Ereignisse

Der Controller vertont erfolgreiche Apfelgutschriften, Kauf/Upgrade und Reroll sowie Rundenstart/-abschluss, Shopöffnung, Bossankunft und Tod. Fehlgeschlagene Käufe/Rerolls erzeugen keinen Erfolgston. Vorhandene Darstellungseffekte signalisieren Schildtreffer, Portal, aktive Fähigkeiten und Gegner-/Bosszerstörung über `BoardView.audio_effect_requested`; das verändert keine Darstellungs- oder Kollisionsdaten. Graben und Sprint spielen bei tatsächlicher Aktivierung, Apfelzüchter beim erfolgreichen Spawn, Schlangenkönig bei der Beschwörung und Feuer beim Hinterlassen einer Spur. Passive haben eigene Kauf-/Sandboxklänge; sie erzeugen keine laute dauerhafte Audioschleife. Die vollständigen 35 Namen stehen im [Assetnachweis](assets/audio/README.md#soundeffekte).

## Bedienung und Speicherung

**Einstellungen → Audio** oder **Pause → Audio-Einstellungen** öffnet die drei Regler für Gesamt-, Musik- und Soundeffektlautstärke (0–100 %). Musik und Soundeffekte lassen sich unabhängig stummschalten, ohne ihren Reglerwert zu verlieren. Maus und Tastatur funktionieren; Änderungen wirken sofort und werden automatisch in `user://audio.cfg` gespeichert. Zurück aus dem Spiel führt zur weiterhin pausierten Partie; erst Fortsetzen lässt sie weiterlaufen.

Audio verwendet eine eigene ConfigFile. Erscheinungsbild, Grafik-/Vollbildeinstellungen, Run-Checkpoints und SQLite-Highscores bleiben getrennt. Tests setzen `audio_preferences_path` explizit oder erhalten bei `automatic_ticks = false` automatisch einen von ihrer isolierten Datenbank abgeleiteten Audiopfad. Sie überschreiben keine persönlichen Einstellungen.

## Prüfgrenzen

Automatisierte Prüfungen decken importierte Dateien, Routing, echte Loopwiedergabe über das Dateiende, Übergänge, Pool-/Cachegrenzen, Regler, Stummschalter, Persistenz und bestehende Main-Abläufe ab. Eine native WASAPI-Mixeraufnahme bestätigt nichtstille Musik/SFX und Stille bei Stummschaltung. Das beweist funktionierende digitale Wiedergabe, ersetzt aber keine menschliche Beurteilung auf Lautsprechern oder Kopfhörern. Musikalischer Geschmack, reale Ausgabelautstärke und Gerätemischung bleiben menschlich zu prüfen. Tatsächliche Befehle, Ergebnisse und Lastgrenzen stehen in [TESTING.md](TESTING.md).


## Apfelbiss und tatsächlicher Tod – 02.11.2026

`apple.wav` ist inzwischen ein0,24s langer Schnitt einer echten CC0-Bissaufnahme von Anthousai; `apple_gold.wav` verwendet denselben Biss mit leisem Schimmer bei0,27s Gesamtdauer. Kein generiertes Rauschen wird als Apfelbiss verwendet. `purchase.wav` und `upgrade.wav` verwenden beide eine0,68s lange echte Kassenglocke mit nachgesetztem Mechanikklacken von Tompalompa (CC0). Die konkreten Dateien, Urheber, Rechte und Schnittdaten stehen im [Quellennachweis](../tools/audio_sources/README.md). Natürlichkeit, Mischung und der Vergleich mit der gewünschten Google-Snake-Anmutung bleiben mangels eigener akustischer Hörprüfung menschlich zu beurteilen.

`death.wav` ist ein1,62s langer fallender Arcade-Abschluss mit dunklem Intervall und kräftigem tiefem Impuls. Der Controller meldet ihn nur bei tatsächlichem GAME_OVER und merkt sich die Auslösung bis zum nächsten Runden-/Lebensstart. Schild/Phönix verhindern diesen Pfad. Erneutes Anzeigen einer Sandbox-Todesanimation erzeugt keinen zweiten Ton; der nächste echte Tod darf sofort wieder klingen. Eine noch laufende alte Todesstimme wird dabei wiederverwendet, statt weitere Todesklänge zu stapeln; höchste SFX-Priorität schützt den Ton vor Verdrängung.

Währenddessen multipliziert der Manager die Musikspieler temporär mit einer Duck-Hüllkurve:0,12s bis1,5% Pegel, halten bis1,45s, dann weich auf volle Lautstärke bis1,95s. Crossfades bleiben davon unabhängig. Kein Regler-/Buswert und keine gespeicherte Einstellung wird geändert. Ein bewusst gestartetes neues Leben hebt den alten Duck auf. Konstanten im AudioManager erlauben eine gezielte spätere Anpassung. Spielerpool und Streamcache bleiben unverändert.


## Musikgebundene Darstellung und individuelle Pegel

Der AudioManager liefert einen hardwarepositionsbasierten Rhythmussnapshot an die vorhandenen Ansichten. Crunch/Gold erhalten+3dB, gewöhnliche UI-Auswahl/Bestätigung−6dB; Kauf/Upgrade und andere wichtige SFX erhalten keinen zusätzlichen Pegel. Es werden keine Audiodateien verändert. BPM/Takte, Pause/Loops/Crossfades, der gespeicherte Grafikschalter und die Testgrenzen stehen in [MUSIC_SYNC.md](MUSIC_SYNC.md).
