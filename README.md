# Snake – Informatik-Schulprojekt

Robin und Silvan entwickeln als Zweiergruppe eine grafisch überarbeitete Snake-Adaption. Das Spiel entsteht von Grund auf neu; ein bestehendes Open-Source-Spiel wird nicht übernommen. Die KI soll die gesamte Programmierung übernehmen. Die Aufgabenverteilung zwischen Robin und Silvan ist noch offen; tatsächliche menschliche Beiträge und KI-Einsatz werden getrennt dokumentiert.

## Ziel und geplante Funktionen

Geplant sind ein stabiles Snake-Grundspiel, eigene Grafik, Gegner, Power-ups, verschiedene Spielmodi und eine Datenbank für Highscores. Eine geplante Gegner-Mechanik ist, dass die Schlange sich in der Hälfte teilt, damit nicht alles auf einmal verloren geht. Aktuell wird ausschliesslich die Projektorganisation eingerichtet; Spielfunktionen sind noch nicht implementiert.

## Organisation

- [TODO.md](TODO.md): Aufgaben mit Status, Zuständigkeit und Abschlusskriterien
- [JOURNAL.md](JOURNAL.md): Arbeitsjournal mit KI-Nachweis
- [AGENTS.md](AGENTS.md): Regeln für KI-Agenten

## Neuentwicklung und Lizenz

Es wird kein Ursprungsprojekt als Spielgrundlage verwendet. **Offen:** Technik und Lizenz für den neu erstellten Projektcode.

Falls externe Bibliotheken oder Assets verwendet werden, Herkunft und Lizenz prüfen, erforderliche Lizenztexte mitführen und Copyright-Hinweise erhalten. Diese Prüfung bleibt auch bei einer Neuentwicklung mit KI erforderlich.

## Installation

**Offen:** Sprache, Laufzeit und Version, Betriebssysteme, Abhängigkeiten, Datenbanksystem und Einrichtungsschritte. Verifizierte Befehle nach Festlegung der Technik ergänzen.

## Startanleitung

**Offen:** Startbefehl und Konfiguration. Zugangsdaten nicht ins Repository aufnehmen; bei Bedarf eine Beispieldatei ohne Geheimnisse bereitstellen.

## Spielregeln

**Offen:** Steuerung, Punktevergabe, Kollisionen, Spielende sowie genaue Regeln der Gegner, Power-ups und Spielmodi. Gemeinsam festlegen und später mit dem tatsächlichen Verhalten abgleichen.

## Zusammenarbeit auf GitHub – Vorschlag

1. Pro abgegrenzter Aufgabe ein Issue mit TODO-ID, Beschreibung, Abschlusskriterien und Testplan erstellen. Zuständigkeit erst nach Teamabsprache vergeben und in Issue und TODO gleich halten.
2. Pro Aufgabe einen Branch von `main` erstellen, beispielsweise `docs/V-01-projektorganisation` oder später `feature/P-01-powerups`.
3. Kleine, zusammenhängende Commits mit aussagekräftigen Nachrichten erstellen, etwa `docs: Projektorganisation und Arbeitsjournal einrichten` oder später `feat: zeitlich begrenzten Geschwindigkeitsbonus ergänzen`.
4. Einen Pull Request mit Issue-Verweis, Änderungen, tatsächlich ausgeführten Tests und offenen Problemen erstellen. Ein anderes Teammitglied prüft ihn vor dem Zusammenführen. Branch-Schutz für `main` mit Review-Pflicht nach Möglichkeit einrichten.
5. Robin und Silvan verwenden jeweils ihr eigenes GitHub-Konto und ihre korrekte Git-Autoridentität. Gemeinsame Arbeit mit Zustimmung über `Co-authored-by` und im Journal dokumentieren. Bei Squash-Merges beteiligte Autoren erhalten. Issues, PRs und Journal sollen die tatsächlichen Beiträge beider Personen nachvollziehbar machen. Von der KI erstellten Code als KI-Beitrag ausweisen; keine menschliche Programmierleistung behaupten, die nicht erbracht wurde.
6. Nach Prüfung TODO und Journal aktualisieren. Fehler mit Reproduktionsschritten, erwartetem und tatsächlichem Verhalten als Issue erfassen. KI-Einsatz im Journal und im betreffenden PR nennen; menschliche Prüfung festhalten.

Dies ist ein Vorschlag: Issues, Branches, PRs und GitHub-Einstellungen wurden hierdurch noch nicht angelegt oder geändert.

## Noch zu klären

- Aufgabenverteilung zwischen Robin und Silvan
- Technischer Aufbau und Lizenz des neuen Projektcodes
- Technik und schulische Vorgaben zum KI-Einsatz
- Pflichtumfang, Prioritäten, Abgabetermin und Präsentationsvorgaben
