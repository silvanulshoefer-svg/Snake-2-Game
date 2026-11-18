# Externe Komponenten

Es wird kein vorhandenes Snake-Spiel übernommen. Der Spielcode wurde für dieses Projekt durch KI neu erstellt. Eine Lizenz für diesen Projektcode wurde vom Team noch nicht festgelegt.

## Aktuelles Godot-Spiel

Das Spiel unter `godot/` verwendet Godot 4 mit GDScript und native SQLite-Anbindung. Es benötigt keine Python- oder Pygame-Laufzeit.

| Komponente | Verwendung | Version | Herkunft und Lizenz |
|---|---|---|---|
| Godot Engine | Editor, GDScript, Fenster, Eingaben und Darstellung | Lokale Prüflaufzeit: 4.7.2 | [Godot-Projekt](https://godotengine.org/), [MIT-Lizenz und Drittkomponentenhinweise](https://godotengine.org/license/). Die Engine wird nicht im Repository verteilt. |
| godot-sqlite | Native SQLite-Anbindung über GDExtension | v4.8 | [Offizielles Release](https://github.com/2shady4u/godot-sqlite/releases/tag/v4.8); MIT, Copyright Piet Bronders und Jeroen De Geeter. Die mitgelieferte [Lizenzdatei](godot/addons/godot-sqlite/LICENSE.md) bleibt unverändert erhalten. |
| SQLite | Lokale, dauerhafte Highscore-Datenbank | In godot-sqlite enthalten | [Herkunft und Public-Domain-Hinweis](https://www.sqlite.org/copyright.html). Kein Datenbankserver und keine Python-Abhängigkeit. |

Enthaltene Plattformbibliotheken, Schnittstelle und Verteilungsgrenzen stehen in [godot/DEPENDENCIES.md](godot/DEPENDENCIES.md). Bei einer Weitergabe von Engine oder Erweiterung deren Lizenz- und Copyright-Hinweise mitliefern; die Werkzeuglizenzen legen keine Lizenz für unseren eigenen Spielcode fest.

Schlange, Raster, Buttons und Äpfel werden im Spiel gezeichnet. Die lokalen Umgebungsgrafiken und Böden stammen aus dem eingebauten Bildgenerator; Herkunft und Prompts stehen in der [Umgebungsdokumentation](godot/assets/backgrounds/README.md) und [Bodendokumentation](godot/assets/backgrounds/floors/README.md). Es sind keine externen Musik- oder Schriftdateien eingebunden.

## Comic-Gegner- und Bossgrafiken – 18.11.2026

Das vom Nutzer bereitgestellte `Snake_Roguelike_Comic_Enemies.zip` liefert die in
`godot/assets/bosses/comic/Snake_Comic_Enemies/` importierten Einzelgrafiken. Die
beigefügte `README_DE.md` beschreibt einen integrierten Bildgenerator und erhebt keinen
Anspruch auf Exklusivrechte. Das Archiv enthält keine separate Lizenzangabe; eine
Weitergabe ausserhalb dieses Projekts benötigt daher eine vorgängige Klärung der
Nutzungsrechte.

## Historische Komponenten des abgelösten Python/Pygame-Prototyps

Die folgenden Hinweise dokumentieren die Herkunft der früheren Version und bleiben als Nachweis erhalten. Der Python-Spielcode, seine ausschliesslichen Prototyptests und `requirements.txt` wurden auf Nutzerauftrag entfernt; der alte Stand ist weiterhin in der Git-Historie enthalten. Diese Komponenten sind keine Abhängigkeiten des aktuellen Godot-Spiels.

| Komponente | Verwendung | Version | Herkunft und Lizenz |
|---|---|---|---|
| Pygame | Fenster, Eingaben, 2D-Zeichenfunktionen, Schriften und Zeitmessung | 2.6.1 | [Projekt und Paket](https://pypi.org/project/pygame/2.6.1/), [Quellcode](https://github.com/pygame/pygame); LGPL 2.1, Lizenztext im installierten Paket unter `pygame/docs/generated/LGPL.txt`. |
| Python | Laufzeit und Standardbibliothek einschliesslich unittest | Testlauf: 3.13.9 | [Python](https://www.python.org/), [Lizenz](https://docs.python.org/3/license.html). Python wird nicht im Repository verteilt. |
| SQLite über `sqlite3` | Lokale, dauerhafte Highscore-Datenbank | Testlauf: SQLite 3.50.4 | Bestandteil der hier verwendeten Python-Laufzeit; [Python-sqlite3-Dokumentation](https://docs.python.org/3.13/library/sqlite3.html), [SQLite-Herkunft und Lizenz](https://www.sqlite.org/copyright.html). Keine zusätzliche pip-Abhängigkeit. |

Pygame wurde damals unverändert über `requirements.txt` installiert; seine Dateien und mitgelieferten Hinweise liegen im installierten Paket. Das Repository enthält keine Pygame-Binärdateien. Mitgelieferte Komponenten besitzen zusätzliche Hinweise im Pygame-Paket. Bei einer Weitergabe des historischen Prototyps dessen Lizenz- und Herkunftshinweise berücksichtigen.

Der Prototyp zeichnete Schlange, Raster, Buttons und Apfel selbst und verwendete eine Systemschrift oder Pygames Ersatzschrift. Für diese damalige Version wurden keine externen Bild-, Musik- oder Schriftdateien ins Repository aufgenommen.


## CC0-Audioaufnahmen für Apfel und Shop – 02.11.2026

- `apple.wav`/`apple_gold.wav`: bearbeitete Aufnahme „apple - bite 01.wav“, **Anthousai**, https://freesound.org/people/Anthousai/sounds/398756/ – **CC0 1.0**.
- `purchase.wav`/`upgrade.wav`: bearbeitete Aufnahme „Vintage cash register.m4a“, **Tompalompa**, https://freesound.org/people/Tompalompa/sounds/475915/ – **CC0 1.0**.
- Freigabe auf beiden Originalseiten am02.11.2026 geprüft. Lizenz: https://creativecommons.org/publicdomain/zero/1.0/ . Codex hat Ausschnitte/Filter/Pegel/Fades/Resampling bearbeitet, nicht die Aufnahmen erstellt. Verwendet werden öffentliche HQ-MP3-Vorschauen; Entwicklerquellen und Hash-/Bearbeitungsnachweise: [tools/audio_sources/README.md](tools/audio_sources/README.md). Google-Snake-Dateien wurden nicht übernommen. Alle übrigen Audiobestandteile behalten ihre bestehenden Herkunftsangaben.
