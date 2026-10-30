# Abhängigkeiten des Godot-Spiels

Das Spiel verwendet Godot 4 mit GDScript und SQLite als Datenbank. Der nicht mehr verwendete Python/Pygame-Prototyp wird gemäss ausdrücklichem Nutzerauftrag vom 30.10.2026 aus dem Repository entfernt; er ist keine Laufzeit-, Build- oder Testabhängigkeit des Godot-Spiels. Vorhandene Herkunfts- und Lizenzhinweise bleiben erhalten. Es wird kein fremdes Snake-Spiel übernommen. Die Lizenz für den eigenen Projektcode bleibt offen.

| Komponente | Verwendung | Version und Herkunft | Lizenz |
|---|---|---|---|
| Godot Engine | Editor, GDScript, Fenster, Eingaben und Darstellung | Lokale Prüflaufzeit: 4.7.2; [Godot-Projekt](https://godotengine.org/) | [MIT; Engine- und Drittkomponentenhinweise erhalten](https://godotengine.org/license/). |
| godot-sqlite | Native SQLite-Anbindung über GDExtension | **v4.8** von 2shady4u; [Release](https://github.com/2shady4u/godot-sqlite/releases/tag/v4.8), [versionsgebundene API](https://github.com/2shady4u/godot-sqlite/blob/v4.8/README.md) | [MIT](https://github.com/2shady4u/godot-sqlite/blob/v4.8/LICENSE.md); Piet Bronders und Jeroen De Geeter. Mitgelieferte Lizenzdateien des Addons unverändert erhalten. |
| SQLite | Dauerhafte lokale Highscores, gleiches Schema wie bisher | In der nativen Erweiterung enthalten; keine Python- oder Server-Abhängigkeit für Godot | [Public Domain laut SQLite-Projekt](https://www.sqlite.org/copyright.html). |

## Installation und native Dateien

Unter `addons/godot-sqlite` liegt eine **Desktop-Teilmenge des offiziellen v4.8-Releases**. Die übernommenen Dateien bleiben unverändert: GDExtension-/Plugin-Dateien, MIT-Lizenz sowie Debug-/Release-Bibliotheken für **Windows x64**, **Linux x64** und die **macOS-Frameworks**. Nicht mitgeliefert sind mobile Plattformen, Web und Windows ARM. Die originale `.gdextension` kann weitere Plattformpfade nennen; diese Plattformen sind dadurch nicht Teil unseres Pakets.

Die `.gdextension`-Datei und die zur verwendeten Engine/Prozessorarchitektur passenden nativen Bibliotheken müssen gemeinsam verfügbar sein. Tatsächlich geprüft wurde Windows x64 mit Godot 4.7.2. Die enthaltenen Linux-/macOS-Dateien und Exporte wurden noch nicht praktisch getestet; ihre blosse Verfügbarkeit ist kein Kompatibilitätsnachweis.

Bei Weitergabe der Engine oder Erweiterung deren Lizenz- und Copyright-Hinweise mitliefern; der Engine-Lizenzlink steht oben. Godot enthält weitere Komponenten mit eigenen Hinweisen. Die MIT-Lizenzen dieser Werkzeuge legen keine Projektlizenz für unseren selbst erstellten Spielcode fest.

## Verwendete SQLite-Schnittstelle

`scripts/data/score_store.gd` lädt die native Klasse dynamisch mit `ClassDB.instantiate("SQLite")`. Ohne registrierte Erweiterung liefert `open()` eine verständliche Fehlermeldung; die Datei benötigt zum Parsen keine statische `SQLite`-Klassenreferenz. Es gibt keinen stillen Wechsel auf JSON.

Gemäss [API von v4.8](https://github.com/2shady4u/godot-sqlite/blob/v4.8/README.md) verwendet der Adapter:

- `path`, `default_extension = ""`, `read_only` und `verbosity_level` vor `open_db()`;
- `query_with_bindings(sql, values)` für gebundene Namen, Punkte, Zeitstempel und Limits;
- `query_result` für kopierte Ergebnis-Dictionaries und `error_message` zur Fehlerweitergabe;
- `close_db()` zum Schliessen sowie `backup_to()` ausschliesslich zum Kopieren einer schreibgeschützten Alt-Datenbank in eine neue temporäre Datei.

SQL-Bezeichner und Schema sind feste Projektkonstanten. Neue Werte werden nicht in SQL-Zeichenketten eingebaut. Der Adapter setzt einen SQLite-Sperrtimeout von einer Sekunde. Eine leere Rangliste ist nur zusammen mit leerem `error_message` ein erfolgreicher Abruf; `best_score()` liefert bei Fehler `-1` statt eines erfundenen Rekords. Beschädigte Dateien werden nicht zurückgesetzt.

## Datenformat und Übernahme vorhandener Daten

Godot speichert standardmässig unter `user://highscores.sqlite3`, also im Godot-Benutzerdatenordner, nicht in der ursprünglichen Projektdatei `data/highscores.sqlite3`. `open()` akzeptiert einen optionalen Legacy-Pfad. Ohne vorhandene Quelle startet eine neue leere Datenbank. Existiert die Zieldatei schon, wird sie verwendet und nicht aus alten Daten überschrieben.

Bei erstmaliger Übernahme wird die Quelle mit `read_only = true` geöffnet und geprüft. Die [SQLite-Backup-API](https://www.sqlite.org/backup.html) erstellt über das Addon eine temporäre Kopie. Ein SHA-256-Vergleich prüft anschliessend die unveränderte Quelldatei; erst danach wird die fertige Kopie zum noch fehlenden Ziel umbenannt. Gleiche Quell-/Zielpfade und bestehende Dateisystem-Aliase werden über normalisierte Pfade und [DirAccess.is_equivalent](https://docs.godotengine.org/en/stable/classes/class_diraccess.html#class-diraccess-method-is-equivalent) abgewiesen. Die ursprüngliche Datei wird weder wiederhergestellt noch für Schreibzugriffe geöffnet. Während der Übernahme darf kein anderes Programm die Quelldatei ändern. Die Entfernung des alten Spielcodes ändert weder die persönliche Quelldatei `data/highscores.sqlite3` noch diesen Importweg oder das Schema.

Das bestehende Schema `highscores(id, name, score, created_at)` bleibt erhalten. Rangfolge: Punkte absteigend, dann Datum und ID aufsteigend. Unicode-Buchstaben und Zahlen sowie normale Leerzeichen, `_` und `-` sind zulässig; Namen werden nur an normalen Rand-Leerzeichen gekürzt und müssen danach 1–16 Zeichen haben. Nichtnegative 64-Bit-Punkte und UTC-Zeitstempel im Format `YYYY-MM-DDTHH:MM:SS.ffffff+00:00` bleiben mit der bisherigen Datenbank vergleichbar. Für Unicode-Kategorien wird Godots [PCRE2-RegEx](https://docs.godotengine.org/en/stable/classes/class_regex.html) verwendet; UTC basiert auf der [Systemzeit](https://docs.godotengine.org/en/stable/classes/class_time.html).

## Tests und Grenzen

`tests/test_scores.gd` bietet `run() -> Dictionary` mit `passed` (bestandene Testfälle) und `failures` (konkrete Meldungen). Die nativen Tests erzeugen ausschliesslich eigene SQLite-Dateien unter einem eindeutigen `user://tests/scores-…`-Ordner und entfernen diesen nach dem Lauf. Sie schreiben weder die echte Godot-Rangliste noch die ursprüngliche Pygame-Datenbank.

Am **23.10.2026** mit Godot **4.7.2**, godot-sqlite **v4.8** und Windows tatsächlich ausgeführt:

```powershell
.\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script res://tests/run_tests.gd
```

Ergebnis: **37 Testfälle erfolgreich**, davon **19 SQLite-Fälle** in dieser Suite und 18 Regeltests; Exitcode 0. Die SQLite-Fälle prüfen Persistenz über neue Instanzen, Top 10 und Gleichstände, Namen/Zeichenlimit, gebundene Werte, Zeitformat, Fehler bei geschlossener/kaputter/gesperrter Datenbank, erneutes Speichern nach Entsperrung sowie Legacy-Übernahme mit unverändertem Quellhash und Vorrang einer bestehenden Zieldatei. Gleich benannte, absolute, mit `./` abgewandelte und unter Windows anders geschriebene Quell-/Zielpfade werden abgewiesen; eine unabhängige bytegleiche Kopie bleibt beschreibbar.

Die native Erweiterung schreibt bei den absichtlich erzeugten Negativfällen SQL-Fehler in die Konsole; geprüft wurde dabei die erfolgreiche Fehlerweitergabe ohne Absturz. Der Standard-Sandbox fehlen Schreibrechte im Godot-Benutzerdatenordner; der Datenbanklauf erfolgte mit freigegebenem Zugriff auf den isolierten Test- und Logordner. Physische Symlink-/Hardlink-Fixtures, andere Betriebssysteme, Exporte und eine menschliche Bedienung wurden hier nicht geprüft. Die Fehlerbehandlung bei vollständig fehlendem Addon ist im Adapter vorhanden, wurde aber nicht durch Entfernen des installierten Addons praktisch getestet. Parserprüfungen beider Skripte waren erfolgreich.
