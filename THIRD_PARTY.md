# Externe Komponenten

Es wird kein vorhandenes Snake-Spiel übernommen. Der Spielcode wurde für dieses Projekt durch KI neu erstellt. Eine Lizenz für diesen Projektcode wurde vom Team noch nicht festgelegt.

| Komponente | Verwendung | Version | Herkunft und Lizenz |
|---|---|---|---|
| Pygame | Fenster, Eingaben, 2D-Zeichenfunktionen, Schriften und Zeitmessung | 2.6.1 | [Projekt und Paket](https://pypi.org/project/pygame/2.6.1/), [Quellcode](https://github.com/pygame/pygame); LGPL 2.1, Lizenztext im installierten Paket unter `pygame/docs/generated/LGPL.txt`. |
| Python | Laufzeit und Standardbibliothek einschliesslich unittest | Testlauf: 3.13.9 | [Python](https://www.python.org/), [Lizenz](https://docs.python.org/3/license.html). Python wird nicht im Repository verteilt. |
| SQLite über `sqlite3` | Lokale, dauerhafte Highscore-Datenbank | Testlauf: SQLite 3.50.4 | Bestandteil der hier verwendeten Python-Laufzeit; [Python-sqlite3-Dokumentation](https://docs.python.org/3.13/library/sqlite3.html), [SQLite-Herkunft und Lizenz](https://www.sqlite.org/copyright.html). Keine zusätzliche pip-Abhängigkeit. |

Pygame wird unverändert über `requirements.txt` installiert; seine Dateien und mitgelieferten Hinweise bleiben im installierten Paket erhalten. Das Repository enthält keine Pygame-Binärdateien. Mitgelieferte Komponenten besitzen zusätzliche Hinweise im Pygame-Paket. Vor einer späteren Verteilung als ausführbares Gesamtpaket die dann mitzuliefernden Lizenz- und Herkunftshinweise prüfen.

Schlange, Raster, Buttons und Apfel werden zur Laufzeit selbst gezeichnet. Die Oberfläche nutzt eine Systemschrift oder Pygames Ersatzschrift. Es werden keine externen Bild-, Musik- oder Schriftdateien ins Repository aufgenommen.
