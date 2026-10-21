# Snake – Informatik-Schulprojekt

Robin und Silvan entwickeln als Zweiergruppe eine Snake-Adaption. Das Spiel entsteht von Grund auf neu; ein bestehendes Open-Source-Spiel wird nicht übernommen. Die KI übernimmt die Programmierung. Robin und Silvan prüfen das Grundspiel gemeinsam; weitere Zuständigkeiten sind offen. Tatsächliche menschliche Beiträge und KI-Einsatz werden getrennt dokumentiert.

## Ziel und geplante Funktionen

Die erste Version enthält klassisches Snake mit automatischer Bewegung, Äpfeln, Wachstum, Punkten, Kollisionen, Pause und Neustart. Die schlichte 2D-Oberfläche bietet ein dunkles Raster, eine grüne Schlange und einen roten Apfel sowie Start-, Pausen- und Game-Over-Bildschirm.

Später geplant: überarbeitete Grafik, Gegner, Power-ups, weitere Spielmodi und Highscore-Datenbank. Diese Erweiterungen sind noch nicht implementiert; Punkte gelten nur für die aktuelle Runde.

## Organisation

- [TODO.md](TODO.md): Aufgaben mit Status, Zuständigkeit und Abschlusskriterien
- [JOURNAL.md](JOURNAL.md): Arbeitsjournal mit KI-Nachweis
- [AGENTS.md](AGENTS.md): Regeln für KI-Agenten
- [TESTING.md](TESTING.md): tatsächlich ausgeführte Prüfungen und offene manuelle Tests
- [THIRD_PARTY.md](THIRD_PARTY.md): externe Abhängigkeiten und Lizenzhinweise

## Neuentwicklung und Lizenz

Das Grundspiel ist eine Neuentwicklung mit Python und Pygame. Es wird kein Ursprungsprojekt als Spielgrundlage verwendet. Die Grafiken werden mit Zeichenfunktionen erstellt; externe Bilddateien sind nicht nötig. **Offen:** Lizenz für den neu erstellten Projektcode.

Pygame ist eine externe Bibliothek; siehe [THIRD_PARTY.md](THIRD_PARTY.md). Bei weiteren Bibliotheken oder Assets Herkunft und Lizenz prüfen und erforderliche Hinweise erhalten.

## Installation

Voraussetzungen: **Python 3.13 (64 Bit)** und VS Code mit der Microsoft-Python-Erweiterung. Python gibt es auf [python.org](https://www.python.org/downloads/windows/). Für Pygame 2.6.1 wird hier Python 3.13 verwendet; die dokumentierte Windows-Installation setzt ein passendes Binärpaket voraus. Bei einem bereits installierten Python 3.14 zusätzlich Python 3.13 einrichten.

Im Projektordner das VS-Code-Terminal öffnen und unter Windows/PowerShell ausführen:

```powershell
py -3.13 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

Falls `py` nicht verfügbar ist, den Pfad zur installierten Python-3.13-`python.exe` anstelle von `py -3.13` verwenden. Wenn `python --version` bereits 3.13 meldet, funktioniert auch `python -m venv .venv`.

Die Abhängigkeit ist auf `pygame==2.6.1` festgelegt. Die virtuelle Umgebung muss nicht aktiviert werden; die Befehle verwenden ihren Interpreter direkt. Eine Datenbank wird im Grundspiel nicht benötigt. Die Einrichtung einer virtuellen Umgebung ist in der [Python-Dokumentation](https://docs.python.org/3.13/library/venv.html) beschrieben.

## Startanleitung

```powershell
.\.venv\Scripts\python.exe main.py
```

In VS Code mit `Strg+Umschalt+P` → `Python: Select Interpreter` den Interpreter `.venv\Scripts\python.exe` auswählen. Danach lässt sich `main.py` über den Python-Startbutton oder mit F5 und der beiliegenden Konfiguration **Snake starten** ausführen. Die Microsoft-Erweiterung Python Debugger wird für F5 benötigt.

Auf macOS/Linux (noch nicht auf diesen Plattformen getestet): `python3.13 -m venv .venv`, danach `.venv/bin/python -m pip install -r requirements.txt` und `.venv/bin/python main.py`.

Bei `No module named pygame` die Abhängigkeiten mit genau dem Interpreter installieren, mit dem das Spiel gestartet wird. Bei `No available video device` in einer lokalen Sitzung mit grafischem Desktop starten.

## Spielregeln

- **Play** anklicken oder **Enter/Leertaste** drücken, um zu starten.
- **Pfeiltasten oder WASD:** Richtung ändern. Die Schlange bewegt sich automatisch alle 120 ms um eine Zelle auf dem 24 × 20 grossen Raster.
- Direkte Umkehr ist gesperrt. Pro Bewegungsschritt wird höchstens ein gültiger Richtungswechsel angenommen; sehr schnelle weitere Eingaben bis zum nächsten Schritt werden ignoriert.
- **Roter Apfel:** ein Segment Wachstum und ein Punkt. Der nächste Apfel erscheint ausschliesslich auf einer freien Zelle.
- Eine Kollision mit Wand oder Körper beendet die Runde. Eine Schwanzzelle darf betreten werden, wenn sie im selben Schritt frei wird.
- **ESC oder P:** pausieren/fortsetzen; im Pausenbildschirm funktioniert auch der Button oder Enter/Leertaste. Bei Fokusverlust pausiert das Spiel automatisch und muss bewusst fortgesetzt werden.
- **Restart** oder **Enter/Leertaste** nach Game Over: neue Runde mit drei Segmenten und null Punkten.
- Ist das gesamte Brett gefüllt, endet die Runde erfolgreich und kann neu gestartet werden.
- Zum Beenden das Fenster schliessen.

## Aufbau

```text
main.py                 Einstiegspunkt
snake_game/
  model.py              Game, Snake, Direction, GameState; Regeln ohne Pygame
  controls.py           InputHandler; Ereignisse in Befehle übersetzen
  app.py                SnakeApp; Fenster, Zustandswechsel und Zeitschritte
  view.py               GameView; Raster, Schlange, Apfel, Menüs und Buttons
  settings.py           GameConfig; Brettgrösse, Fenster und Geschwindigkeit
tests/
  test_model.py          Regeltests ohne Grafikabhängigkeit
  test_app.py            Eingabe- und Integrationstests mit SDL-Dummy-Anzeige
```

Die Logik verwendet Rasterkoordinaten; nur die Darstellung rechnet in Pixel um. Die Anwendung rendert mit bis zu 60 Bildern pro Sekunde und steuert die Logik mit festen Zeitschritten. Diese Trennung erlaubt spätere Erweiterungen, ohne jetzt zusätzliche Spielsysteme einzubauen.

## Tests

```powershell
.\.venv\Scripts\python.exe -m unittest discover -v
```

Ergebnisse, Grenzen und manueller Testplan stehen in [TESTING.md](TESTING.md). Die menschliche Abnahme durch Robin und Silvan ist noch offen.

## Zusammenarbeit auf GitHub – Vorschlag

1. Pro abgegrenzter Aufgabe ein Issue mit TODO-ID, Beschreibung, Abschlusskriterien und Testplan erstellen. Zuständigkeit erst nach Teamabsprache vergeben und in Issue und TODO gleich halten.
2. Pro Aufgabe einen Branch von `main` erstellen, beispielsweise `docs/V-01-projektorganisation` oder später `feature/P-01-powerups`.
3. Kleine, zusammenhängende Commits mit aussagekräftigen Nachrichten erstellen, etwa `docs: Projektorganisation und Arbeitsjournal einrichten` oder später `feat: zeitlich begrenzten Geschwindigkeitsbonus ergänzen`.
4. Einen Pull Request mit Issue-Verweis, Änderungen, tatsächlich ausgeführten Tests und offenen Problemen erstellen. Ein anderes Teammitglied prüft ihn vor dem Zusammenführen. Branch-Schutz für `main` mit Review-Pflicht nach Möglichkeit einrichten.
5. Robin und Silvan verwenden jeweils ihr eigenes GitHub-Konto und ihre korrekte Git-Autoridentität. Gemeinsame Arbeit mit Zustimmung über `Co-authored-by` und im Journal dokumentieren. Bei Squash-Merges beteiligte Autoren erhalten. Issues, PRs und Journal sollen die tatsächlichen Beiträge beider Personen nachvollziehbar machen. Von der KI erstellten Code als KI-Beitrag ausweisen; keine menschliche Programmierleistung behaupten, die nicht erbracht wurde.
6. Nach Prüfung TODO und Journal aktualisieren. Fehler mit Reproduktionsschritten, erwartetem und tatsächlichem Verhalten als Issue erfassen. KI-Einsatz im Journal und im betreffenden PR nennen; menschliche Prüfung festhalten.

Dies ist ein Vorschlag: Issues, Branches, PRs und GitHub-Einstellungen wurden hierdurch noch nicht angelegt oder geändert.

## Noch zu klären

- Weitere Aufgabenverteilung zwischen Robin und Silvan
- Lizenz des neuen Projektcodes und spätere Datenbanktechnik
- Schulische Vorgaben zum KI-Einsatz
- Pflichtumfang, Prioritäten, Abgabetermin und Präsentationsvorgaben
