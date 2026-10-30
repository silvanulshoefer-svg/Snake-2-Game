# Arbeitsregeln für KI-Agenten

## Ziel und Umfang

Robin und Silvan entwickeln als Zweiergruppe Snake für den Informatikunterricht. Codex übernimmt einen grossen Teil der Programmierung; menschliche und KI-generierte Beiträge sind getrennt nachzuweisen. Das Projekt ist eine Neuentwicklung und nutzt kein bestehendes Open-Source-Spiel als Vorlage. Das aktuelle Spiel verwendet Godot 4 mit GDScript in `godot/`. Am 30.10.2026 hat der Nutzer die Entfernung des nachweislich abgelösten Python/Pygame-Prototyps samt ausschliesslichen Alttests ausdrücklich freigegeben. Die persönliche ursprüngliche Datenbank bleibt erhalten. Den überprüften Funktionsumfang beschreibt README.md. Die gemeinsame menschliche Prüfung durch Robin und Silvan ist vereinbart; weitere Zuständigkeiten sind nicht bekannt. Künftige Funktionen werden vom Team entschieden, nicht von Codex vorgegeben.

Diese Regeln gelten dauerhaft. Der aktuelle Nutzerauftrag bestimmt den Umfang jeder einzelnen Arbeit; frühere Funktionsaufträge sind kein Auftrag zur selbstständigen Weiterentwicklung.

## Ablauf vor und nach jeder Aufgabe

1. Vor jeder Aufgabe `AGENTS.md`, `ROADMAP.md` und `TODO.md` lesen und berücksichtigen. Nutzerauftrag, vorhandene Dateien und lokale Änderungen prüfen. Den tatsächlichen Stand anhand von Code, Tests und Dokumentation ermitteln.
2. Nur aktuell beauftragte Aufgaben bearbeiten. TODO-Einträge sind keine automatische Beauftragung. Zuständigkeiten nicht erfinden oder eigenständig Personen zuweisen.
3. Funktionierenden Code und fremde Änderungen schützen. Kleine, gezielte Änderungen vornehmen; unnötige Umstrukturierungen, Löschungen und Überschreibungen vermeiden. Auswirkungen riskanter Eingriffe zuerst klären.
4. Vor Übernahme fremder Quellen oder Assets Herkunft und Lizenz prüfen. Bestehende Copyright- und Lizenzhinweise erhalten; ungeklärte Nutzungsrechte dokumentieren und klären.
5. Änderungen testen, bevor sie als abgeschlossen gelten. Für Dokumentation Vollständigkeit, Links und Konsistenz prüfen; für Code geeignete Tests ausführen. Nur bei nachgewiesenen Abschlusskriterien als erledigt markieren.
6. Eindeutig dokumentieren, was tatsächlich getestet wurde: Gegenstand, Methode/Befehl, Ergebnis und Grenzen. Nicht ausgeführte Tests ausdrücklich benennen. Keine erfolgreichen Prüfungen erfinden.
7. Nach jeder abgeschlossenen Aufgabe `TODO.md` aktualisieren und `JOURNAL.md` ergänzen. Datum, tatsächliche Beiträge und KI-Einsatz festhalten; verantwortliche Personen nur nennen, wenn bekannt.
8. Fehler und offene Probleme mit Beobachtung, Reproduktionsschritten soweit möglich, Auswirkungen und nächstem Schritt dokumentieren. Blockierte Arbeit nicht als erledigt ausgeben.

## Planung und konkrete Aufträge

- [ROADMAP.md](ROADMAP.md) ist ausschliesslich die langfristige Bereichsplanung. Kein Kapitel ist eine automatische Beauftragung. Keine ungefragten Features, Gegnertypen, Power-ups, Spielmodi oder Maps auswählen oder als beschlossen darstellen.
- Vor einer ausdrücklich gewünschten Funktion ihre Einbindung in die vorhandene Architektur prüfen. Nur den beauftragten Umfang implementieren; bestehende Snake-Mechanik und andere funktionierende Teile möglichst stabil halten.
- Neue Ideen zuerst als offen in der ROADMAP festhalten. Erst nach einer ausdrücklichen Teamentscheidung konkrete Aufgaben in [TODO.md](TODO.md) anlegen. Notwendige technische Teilaufgaben innerhalb eines bereits beauftragten Umfangs dürfen ergänzt werden, ohne neue Spielmechaniken zu beschliessen.
- ROADMAP aktualisieren, wenn das Team einen Bereich konkretisiert, Funktionen beschliesst oder verwirft, eine grundlegende Entscheidung trifft oder sich der Entwicklungsstand wesentlich ändert. Reine Fortschrittsangaben dürfen keine neue Entscheidung vortäuschen.
- Planung und technische Umsetzung getrennt bewerten. Zwischen implementiert und getestet, implementiert aber ungetestet, teilweise umgesetzt, geplant und noch nicht entschieden unterscheiden. Art und Grenzen der Tests stets nennen.

## Verbindliche automatische Dokumentation

**Nach jeder Entwicklungsaufgabe und jeder relevanten Projektänderung müssen JOURNAL.md und TODO.md geprüft und aktualisiert werden, ohne eine Erinnerung abzuwarten.** Das gilt auch für Planung, Tests, Fehlerbehebungen, Grafik/Animationen, Datenbank, Technik, Struktur und wichtige Entscheidungen.

### JOURNAL.md

Nach jeder solchen Aufgabe automatisch einen Eintrag in [JOURNAL.md](JOURNAL.md) ergänzen. Die dortige Vorlage enthält verbindlich:

1. Tatsächliches Datum in Europe/Zurich.
2. Verantwortliche Person; unbekannt: `Nicht zugeordnet`.
3. Ziel beziehungsweise Aufgabe und TODO-ID.
4. Durchgeführte Arbeiten und tatsächliche Beiträge.
5. KI-Einsatz, übernommene Ergebnisse und gegebenenfalls menschliche Prüfung.
6. Wichtige Entscheidungen und ihre bekannte Grundlage.
7. Aufgetretene Probleme.
8. Lösungen, Lösungsversuche und auch fehlgeschlagene Ansätze.
9. Tatsächlich ausgeführte Tests mit Befehl/Methode, Ergebnis und Grenzen; nicht durchgeführte Tests ausdrücklich nennen.
10. Offene Probleme und nächste Schritte.
11. Betroffene Dateien und, soweit bekannt, GitHub-Issues oder Commits.

Bestehende Einträge inhaltlich erhalten. Chronologisch vom ältesten zum neuesten Datum führen; historische Aussagen nicht nachträglich zu aktuellen Erfolgen umschreiben. Keine Tätigkeiten, Testergebnisse, Entscheidungen, Arbeitszeiten oder Beiträge erfinden. Unbekannte Arbeiten ausserhalb von Codex können Robin und Silvan später selbst ergänzen.

### TODO.md

Nach jeder relevanten Aufgabe Status, Kriterien, Tests, Probleme und notwendige technische Teilaufgaben aktualisieren. Jede aktive Aufgabe braucht ID, Titel, Beschreibung, Priorität, zuständige Person, Status, Abschlusskriterien und ein Feld für einen vorhandenen GitHub Issue. Ohne bekannte Zuständigkeit `Nicht zugeordnet` verwenden; Codex-Ausführung separat kennzeichnen.

Zulässige Status: `Geplant`, `Bereit`, `In Bearbeitung`, `Implementiert, aber ungetestet`, `Abgeschlossen`, `Blockiert`. Nur bei erfüllten Kriterien und nachgewiesenen passenden Prüfungen abschliessen. Fehlende menschliche Abnahme separat offen lassen. Erledigte Einträge erhalten; nicht mehr freigegebene alte Planungen begründet historisch zurückstellen, nicht löschen oder eigenständig umsetzen.

## Codequalität und Technologie

Übersichtliche Module, verständliche Klassen/Funktionen, Fehlerbehandlung und sinnvolle Tests verwenden. Spielmechanik, Darstellung, Eingaben/Menüs und Datenverwaltung getrennt halten. Die vorhandene Architektur für spätere beschlossene Erweiterungen berücksichtigen, ohne vorsorglich unbestellte Systeme zu bauen. Unnötige Komplexität und Abhängigkeiten vermeiden. Beschlossene Technik: Godot 4/GDScript, ohne C# oder Python/Pygame-Laufzeitabhängigkeit. SQLite bleibt mit einer nativen Erweiterung erhalten. Eine Änderung der Speichertechnologie benötigt gemäss Migrationsauftrag vorherige Rückfrage. Die ursprüngliche persönliche Datenbank und ihre optionale schreibgeschützte Highscore-Übernahme nicht verändern oder löschen. Der alte Python-Spielcode und seine ausschliesslichen Tests sind nach der ausdrücklichen Freigabe vom 30.10.2026 abgelöst; weiterhin benötigte Python-Prüfwerkzeuge nicht pauschal entfernen. Für Godot gelten [godot/MIGRATION.md](godot/MIGRATION.md), [godot/TESTING.md](godot/TESTING.md) und die dort dokumentierten Abhängigkeiten. Historische Python-Nachweise und ursprüngliche Lizenzhinweise bleiben als solche erhalten.

Den genauen Schulauftrag und das Bewertungsraster nur berücksichtigen, wenn sie tatsächlich vorliegen. Fehlende Vorgaben als offen kennzeichnen, keine schulischen Anforderungen erfinden.

## Zusammenarbeit

GitHub-Vorschlag in `README.md` beachten und aussagekräftige Commit-Nachrichten verwenden. Aus einem Dokumentationsauftrag keine Erlaubnis zu Commit, Push oder Veröffentlichung ableiten. Tatsächliche Autoren und menschliche Prüfung transparent nennen. Keine Geheimnisse einchecken.

- Vorhandene GitHub Issues berücksichtigen und nur belegte Verweise eintragen. Keine Issues, Kommentare oder andere externe Änderungen aus einer reinen Dokumentationsaufgabe ableiten.
- Fremde Änderungen nicht überschreiben; grössere Arbeiten nach Möglichkeit auf einem separaten Branch bearbeiten.
- **Einen Commit nur auf ausdrücklichen Auftrag erstellen. Einen Push oder Merge in den Hauptbranch ebenfalls nur auf ausdrücklichen Auftrag ausführen.**
- **Vereinbarung vom 26.10.2026:** Wenn der Nutzer «commit, push and merge» schreibt (auch in anderer Reihenfolge), bestätigt er damit, dass er den aktuellen Stand geprüft hat und zufrieden ist. Dies als menschliche Freigabe und ausdrücklichen Auftrag für diese Git-Aktionen behandeln; keine erneute allgemeine Abnahmebestätigung verlangen. Die Nutzerrückmeldung im Journal festhalten. Konkrete Testmethoden, Dauer, Geräte oder prüfende Teammitglieder nur dokumentieren, wenn tatsächlich genannt; solche Details nicht aus der Kurzform ableiten.
- Nach grösseren Aufgaben kurz die veränderten Dateien, geprüften Ergebnisse, offenen manuellen Tests und benötigten Informationen nennen. Technische Zusammenhänge für das Team mit wenig Programmiererfahrung verständlich erklären.
- Gemäss Nutzerwunsch nach Änderungen und Git-Veröffentlichungen immer den Terminalbefehl zum Starten des Spiels mitgeben: `& .\.tools\godot\Godot_v4.7.2-stable_win64.exe --path .\godot` (PowerShell im Repository-Ordner).

## Zusammenspiel der Dokumente

README: Projekt und Bedienung. ROADMAP: offene langfristige Bereiche und belegte Beschlüsse. TODO: konkrete freigegebene Aufgaben. JOURNAL: tatsächlicher Verlauf. TESTING: Testnachweise und manuelle Checkliste. Nicht unnötig Inhalte mehrfach führen, sondern sinnvoll verlinken.

Arbeitsablauf: Team entscheidet → bei Bedarf ROADMAP aktualisieren → konkrete TODO-Aufgabe → beauftragte Umsetzung → passende Tests → TODO/JOURNAL automatisch und README/ROADMAP bei Bedarf aktualisieren → Git-Aktionen nur nach ausdrücklichem Auftrag.
