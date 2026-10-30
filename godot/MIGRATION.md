# Migration: Python/Pygame → Godot 4/GDScript

Stand: **30.10.2026**. Das aktuelle Spiel läuft ausschliesslich mit Godot 4 und GDScript. Der ausdrückliche Nutzerauftrag vom 30.10.2026 gibt die Ablösung und Entfernung des nicht mehr verwendeten Python/Pygame-Prototyps samt ausschliesslich dazugehörigen Tests und Startkonfigurationen frei. Für das Godot-Spiel und seine GDScript-Tests wird kein Python-Spielcode benötigt. Belegte weiterhin benötigte Python-Werkzeuge bleiben erhalten; die Bestandsprüfung und entfernten Dateien sind in [../README.md](../README.md) und [../JOURNAL.md](../JOURNAL.md) dokumentiert.

Die persönliche ursprüngliche Datenbank `data/highscores.sqlite3` bleibt unangetastet. Der schreibgeschützte Legacy-Import und das SQLite-Schema des Godot-Spiels bleiben unverändert. Drittanbieter-Lizenzhinweise und Git-Historie bleiben erhalten. Der aktuelle Auftrag erlaubt ausdrücklich Commit, Push und Merge; die damaligen Beschränkungen unten gelten als historische Angaben.

Aktueller Funktionsumfang: [../README.md](../README.md). Die nachfolgenden Abschnitte dokumentieren ausschliesslich die ursprüngliche Übertragung vom **23.10.2026**, einschliesslich des damaligen Funktions-, Test- und Freigabestands. Sie sind kein aktueller Nachweis für später ergänzte Gegner, Bosse, Shop oder Darstellungssysteme; deren tatsächliche Prüfungen stehen in [TESTING.md](TESTING.md).

**Ursprünglicher Auftrag (23.10.2026):** vorhandenes Snake 2.0 gleichwertig übertragen, keine zusätzlichen Spielmechaniken entwickeln. Arbeitsbranch: `migration/godot`. Damals blieb die bisherige Version vollständig erhalten; Ablösung, Commit, Push und Merge waren durch den Migrationsauftrag nicht freigegeben.

## Analyse und Vorgehen

Zuerst wurden AGENTS, ROADMAP, TODO und README sowie die acht Python-Spielmodule, Tests und lokalen Laufzeiten gelesen. Die Referenz benutzt ein regelbasiertes Rastermodell, getrennte Eingaben/Menüzustände, Pygame-Zeichenfunktionen und SQLite über die Python-Standardbibliothek. Es gibt keine wiederverwendbaren Bilddateien: Schlange, Äpfel und Effekte werden prozedural gezeichnet. Kein Sound, keine Gegner, Power-ups, zusätzlichen Maps oder Spielmodi sind vorhanden.

Migrationsplan und Umsetzung:

1. Bestand sichern, `migration/godot` anlegen, Godot-Verfügbarkeit und SQLite-Anbindung prüfen.
2. Regeln und Speicherung getrennt portieren, danach Godot-Szene, Darstellung, native Menüs und Controller verbinden. Nach grösseren Schritten Parser, Regel-/Datenbanktests und anschliessend Integration prüfen.
3. Native Bilder prüfen, Fehler beheben, Referenz-Tests wiederholen und Start/Test/Abnahme dokumentieren. Menschliche Freigabe offen lassen.

## Funktionsvergleich

| Vorhandene Funktion / Vorlage | Godot-Übertragung | Tatsächlicher Nachweis |
|---|---|---|
| `model.py`: 24 × 20, drei Startsegmente, automatischer Schritt, ein Punkt/Segment pro Apfel | `core/snake_rules.gd`, `snake_body.gd`, `snake_board.gd` | Regeltests und Integration: Bewegung, Wachstum, Punkte, Neustart |
| Pfeile/WASD, eine gültige Wendung je Schritt, direkte Umkehr verboten | `input/input_router.gd` → Regeln | Alle acht Zuordnungen und native Viewport-Tasten getestet |
| Nahrung nur auf freien Zellen, Wand-/Selbstkollision, freigegebene Schwanzzelle, volles Brett gewinnt | Reines Rastermodell, RNG für freie Nahrung | Regeln, mehrere RNG-Seeds, Sieg und beide Kollisionsarten getestet |
| `app.py`/`menus.py`: Hauptmenü, Spiel, Pause, Game Over, Highscores, Einstellungen | Controller + native Buttons/LineEdit/Container auf CanvasLayer | Sechs Ansichten, Fokus, Grenzen, Tastatur-/Mausereignisse; separater Quit-Prozess |
| ESC/P, Fokusverlust, Fortsetzen, Neustart, Hauptmenü | Input-Signale, Window-Fokussignal, explizite Zustandswechsel | Pause ohne Bewegung, Zeitreset, Resume ohne visuellen Rücksprung getestet |
| `settings.py`: Einfach/Normal/Schwer, .18/.12/.075 Sekunden, nur App-Sitzung | Controller-Intervalle und Einstellungsmenü | Tatsächliche Bewegungsschwellen getestet; Normal beim neuen App-Start |
| `view.py`/`effects.py`: dunkles Navy/Mint/Cyan/Coral, Rundungen, Augen, Apfel, Raster, Interpolation, kleine Partikel | `presentation/board_view.gd` und UI-Theme | Native Bilder, Interpolation/Growth-Tail und max. 80 Partikel/Lebensdauer geprüft |
| `scores.py`: echte lokale SQLite-Datei, Name/Punkte/UTC-Datum, Top 10, stabile Gleichstände | `data/score_store.gd` + godot-sqlite v4.8 | 19 echte Dateitests; zusätzliche Speicher-/Neustart-/Fehlerintegration |
| Namen 1–16, Buchstaben/Zahlen/Leerzeichen/`_`/`-`, Speichern freiwillig und einmal pro Runde | Unicode-RegEx, SQL-Parameterbindung, deaktivierter Speicherzustand | Ungültige/Unicode-Namen, Limit, Enter, doppelte Speicherung und Überspringen getestet |
| Fehlermeldung bei defekter/gesperrter DB, Spielen bleibt möglich | Fehlerzustand ohne Reset; erneuter Versuch über Highscores/Speichern | Korrupte, gesperrte, ungeeignete Pfade und Retry in eigenen Fixtures getestet |
| Bisherige Daten unter `../data/highscores.sqlite3` | Erstmalige schreibgeschützte Übernahme in `user://highscores.sqlite3` | Quelle/Ziel getrennt; Quellhash und vorhandener Zielvorrang getestet |
| Bestehende Python-Testbasis | Unverändert erhalten | Erneut 83 Tests erfolgreich; kein Python-Code für Godot nötig |

Die Tabelle dokumentiert technische Nachweise, keine menschliche Abnahme. Es sind keine fehlenden bestehenden Spielfunktionen aus den ausgeführten Prüfungen bekannt. Sichtbares Spielgefühl, tatsächliche OS-Eingaben und andere Geräte sind weiterhin ungeprüft.

## Struktur und Erweiterbarkeit

```text
godot/
  project.godot                 Eigenständiges Godot-4.7-Projekt, GL Compatibility
  scenes/main.tscn              Zusammengesetzte Startszene
  scripts/game_controller.gd    Verbindet Schritte, Zustände, Menüs und Speicherung
  scripts/core/
    snake_rules.gd             Rasterregeln ohne UI, Nodes oder Datenbank
    snake_body.gd              Körperzellen und Richtung
    snake_board.gd             Spielfeldgrenzen und freie Zellen
  scripts/input/input_router.gd Unverbrauchte Spieltasten → Signale
  scripts/presentation/
    board_view.gd              Node2D: Zeichnen, Interpolation, Partikel
  scripts/ui/snake_menus.gd     Native Godot-Control-Menüs und Textfeld
  scripts/data/score_store.gd   SQLite-Adapter, Validierung, Import
  addons/godot-sqlite/          Native Desktop-Erweiterung samt MIT-Lizenz
  tests/                       Regeln, echte SQLite-Dateien, Szene/Eingaben, Quit
```

Die Hauptszene enthält die Nodes `Input`, `BoardView` und `Interface/Menus`. Die Nodes senden Signale an den Controller. Die Regeln kennen weder Pixel noch Menüs; nur die Darstellung rechnet Rasterzellen in 28-Pixel-Zellen um. Native Controls erhalten Eingaben zuerst; dadurch lösen WASD/P im Namensfeld keine Spielaktionen aus. Menüs werden bei Zustands-/Datenänderungen aufgebaut, nicht pro Frame. SQLite wird beim Start, bei Highscores/Game Over oder beim Speichern abgefragt, nicht im Zeichenloop.

Spätere Gegner/Power-ups können nach gesondertem Auftrag eigene Szenen/Nodes und Regelkomponenten erhalten; der Controller verbindet sie mit Brett und Darstellung. Zusätzliche Maps können die Brettdaten verwenden, Spielmodi eigene Regeln und Zustandsübergänge einbringen. Es gibt bewusst noch keine solchen Systeme oder Platzhalter-Spielmechaniken. Andere Brettgrössen erfordern auch eine Anpassung der festen 736 × 720-Darstellung; sie sind noch kein fertiges Map-System.

## Speicherentscheidung

| Möglichkeit | Vorteil | Aufwand / Nachteil | Entscheidung |
|---|---|---|---|
| Native SQLite-GDExtension | Gleiche echte Datenbank, SQL-Sortierung/Transaktionen und vorhandenes Schema; kein Python nötig | Native Dateien und Lizenz mitliefern; Engine-/Plattformkompatibilität prüfen | Verwendet: godot-sqlite v4.8, Windows x64 geprüft |
| JSON über Godot FileAccess | Keine native Zusatzbibliothek, gut lesbar | Speichertechnologie würde sich ändern; Import, Validierung und robuste Dateiersetzung selbst umsetzen | Nicht verwendet; bräuchte vorab Rückfrage |
| Python-Hilfsprozess für SQLite | Vorhandenes `sqlite3` verwendbar | Python-Laufzeit und Prozesskommunikation nötig; Godot wäre nicht unabhängig | Nicht verwendet |

SQLite bleibt erhalten; deshalb findet kein zustimmungspflichtiger Wechsel der Speichertechnologie statt. Der Speicherort ist getrennt, damit ein Godot-Test keine bisherige Rangliste überschreibt. Details zu Version, Quelle, Lizenz, SQL-API und Backup stehen in [DEPENDENCIES.md](DEPENDENCIES.md). Hintergrund: [offizielles Godot-Beispiel für Dateispeicherung](https://docs.godotengine.org/en/stable/tutorials/io/saving_games.html), [SQLite-Addon-Release](https://github.com/2shady4u/godot-sqlite/releases/tag/v4.8).

Die alte App vor der Übernahme schliessen. Nur wenn Godots Zieldatei fehlt, wird die vorhandene Quelle schreibgeschützt geprüft und mit der SQLite-Backup-API in eine temporäre Datei kopiert. Nach Quellhashprüfung wird die Kopie als neue Zieldatei bereitgestellt. Eine vorhandene Godot-Datei hat Vorrang; keine Zusammenführung oder laufende Synchronisation. Ohne Quelle startet Godot leer. Beschädigte Dateien bleiben erhalten und erzeugen eine Meldung.

## Damals offener Umfang (23.10.2026)

- Gemeinsame manuelle Prüfung und ausdrückliche Freigabe durch Robin und Silvan; [TESTING.md](TESTING.md).
- Godot-Exportpakete, Linux/macOS, weitere Architekturen und Skalierungen wurden nicht getestet. Mitgeliefert sind nur Windows/Linux x64 und macOS-Bibliotheken des Addons.
- Kein Sound vorhanden; deshalb kein Lautstärkeregler. Schwierigkeitswahl bleibt wie bisher sitzungsbezogen.
- Projektlizenz für eigenen Code und schulische Vorgaben bleiben offen; Drittanbieterhinweise erhalten.
- Am 23.10.2026 waren im Rahmen dieses Migrationsauftrags weder Commit, Push, Merge noch Entfernen der Pygame-Referenz ausgeführt. Die aktuelle Ablösefreigabe steht am Anfang dieses Dokuments.
