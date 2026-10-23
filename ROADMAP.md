# Roadmap – Snake

Stand der Bestandsprüfung: **2026-10-23**. Dies ist die langfristige Bereichsplanung von Robin und Silvan, keine Aufgabenliste zur selbstständigen Abarbeitung durch Codex. Konkrete Aufträge stehen in [TODO.md](TODO.md); der aktuelle Funktionsumfang und die Bedienung in [README.md](README.md). Nachweise: [JOURNAL.md](JOURNAL.md) und [TESTING.md](TESTING.md).

Planung und Entwicklung werden getrennt beurteilt. `Noch nicht besprochen` bedeutet hier: kein konkreter Beschluss in den bekannten Unterlagen dokumentiert; über Gespräche ausserhalb von Codex liegen keine Angaben vor. `Festgelegt` bezieht sich ausschliesslich auf den bereits ausdrücklich beauftragten Umfang. `Abgeschlossen` bewertet nur diesen Umfang und die genannten Prüfungen, nicht alle denkbaren künftigen Arbeiten oder eine unbekannte menschliche Abnahme. Für neue Bereiche wird keine Funktion vorausgewählt.

## 1. Grundspiel und Steuerung

- **Bereich:** Grundlegendes Snake-Verhalten und Bedienung.
- **Aktueller Stand:** Automatische Rasterbewegung, Pfeiltasten/WASD, Wachstum, Punkte, freie Apfelpositionen, Umkehrsperre, Kollisionen, Pause, Neustart und Spielende bei vollem Brett implementiert und automatisiert geprüft. Menschliche Abnahme offen.
- **Planungsstatus:** Festgelegt für das bestehende Grundspiel; weitere Arbeiten offen.
- **Entwicklungsstatus:** Abgeschlossen für den bisherigen technisch geprüften Umfang; menschliche Abnahme siehe T-03.
- **Spätere Beschlüsse:** Offen; noch keine weiteren Beschlüsse eingetragen.

## 2. Grafik und Animationen

- **Bereich:** Erscheinungsbild und visuelle Bewegung.
- **Aktueller Stand:** Dunkle Arcade-Oberfläche mit Neon-Akzenten, gezeichneter Schlange und Äpfeln, Raster, Interpolation und begrenzten Partikeln. Rendering-Tests sowie dokumentierte KI-Bild- und synthetische Performance-Prüfung vorhanden; menschliche Beurteilung offen.
- **Planungsstatus:** Festgelegt für den vorhandenen Snake-2.0-Stil; weitere Gestaltung offen.
- **Entwicklungsstatus:** Abgeschlossen für die beauftragte technische Überarbeitung; Abnahme und Skalierungsprüfung offen.
- **Spätere Beschlüsse:** Offen; kein neuer Grafikstil oder zusätzlicher Effekt beschlossen.

## 3. Benutzeroberfläche und Menüs

- **Bereich:** Menüführung, Einstellungen und Bedienbarkeit.
- **Aktueller Stand:** Hauptmenü, Spiel, Pause, Game Over, Highscores und Einstellungen. Drei Geschwindigkeiten derselben Snake-Mechanik; Menüführung per Maus/Tastatur automatisiert geprüft. VS-Code-Startkonfiguration vorhanden, F5-Bedienung nicht geprüft.
- **Planungsstatus:** Festgelegt für die bestehenden Menüs; weitere Arbeiten offen.
- **Entwicklungsstatus:** Abgeschlossen für den automatisiert geprüften Menüumfang; echte Bedienung weiterhin offen.
- **Spätere Beschlüsse:** Offen; noch keine Erweiterung eingetragen.

## 4. Gegner

- **Bereich:** Künftige Arbeiten im Bereich Gegner und ihrer Mechaniken.
- **Aktueller Stand:** Keine Gegner implementiert; kein konkretes Konzept dokumentiert.
- **Planungsstatus:** Noch nicht besprochen.
- **Entwicklungsstatus:** Nicht begonnen.
- **Spätere Beschlüsse:** Offen; werden von Robin und Silvan festgelegt.

## 5. Power-ups und Fähigkeiten

- **Bereich:** Künftige Arbeiten an Power-ups und Fähigkeiten.
- **Aktueller Stand:** Keine Power-ups oder Fähigkeiten implementiert; kein konkretes Konzept dokumentiert.
- **Planungsstatus:** Noch nicht besprochen.
- **Entwicklungsstatus:** Nicht begonnen.
- **Spätere Beschlüsse:** Offen; werden von Robin und Silvan festgelegt.

## 6. Spielmodi

- **Bereich:** Spätere Entscheidungen über Spielmodi und deren Regeln.
- **Aktueller Stand:** Ausschliesslich klassisches Snake. Einfach/Normal/Schwer sind Geschwindigkeiten desselben Spiels und keine zusätzlichen Spielmodi.
- **Planungsstatus:** Noch nicht besprochen für zusätzliche Modi.
- **Entwicklungsstatus:** Nicht begonnen für zusätzliche Modi.
- **Spätere Beschlüsse:** Offen; keine Regeln oder Modi vorausgewählt.

## 7. Maps und Level

- **Bereich:** Spätere Planung von Spielfeldern, Umgebungen und Leveln.
- **Aktueller Stand:** Ein festes Raster mit 24 × 20 Zellen ist vorhanden; keine zusätzlichen Maps oder Levelsysteme implementiert.
- **Planungsstatus:** Noch nicht besprochen für Erweiterungen.
- **Entwicklungsstatus:** Nicht begonnen für Erweiterungen dieses Bereichs.
- **Spätere Beschlüsse:** Offen; kein Map- oder Levelkonzept vorausgewählt.

## 8. Highscores und Datenbank

- **Bereich:** Dauerhafte Ergebnisverwaltung und Datenspeicherung.
- **Aktueller Stand:** Echte lokale SQLite-Datenbank mit Namen, Punkten und UTC-Zeitstempel; Top 10, stabile Sortierung, Rekord, Validierung und Fehlerbehandlung automatisiert geprüft. Alle Geschwindigkeiten teilen dieselbe Rangliste. Eigener menschlicher Neustart-/Speichertest noch nicht nachgewiesen.
- **Planungsstatus:** Festgelegt für das vorhandene lokale System; weitere Arbeiten offen.
- **Entwicklungsstatus:** Abgeschlossen für den automatisiert geprüften Umfang; menschliche Abnahme offen.
- **Spätere Beschlüsse:** Offen; noch keine weitere Datenfunktion beschlossen.

## 9. Sound und Musik

- **Bereich:** Spätere Planung der akustischen Gestaltung.
- **Aktueller Stand:** Kein Sound und keine Musik; deshalb auch kein Lautstärkeregler vorhanden.
- **Planungsstatus:** Noch nicht besprochen.
- **Entwicklungsstatus:** Nicht begonnen.
- **Spätere Beschlüsse:** Offen; keine Inhalte oder Soundfunktionen vorausgewählt.

## 10. Weitere Funktionen

- **Bereich:** Platz für spätere, vom Team eingebrachte Erweiterungen.
- **Aktueller Stand:** Kein zusätzlicher Funktionsumfang festgelegt.
- **Planungsstatus:** Noch nicht besprochen.
- **Entwicklungsstatus:** Nicht begonnen.
- **Spätere Beschlüsse:** Offen; bewusst ohne konkrete Vorschläge.

## 11. Tests und Optimierung

- **Bereich:** Nachweis von Funktion, Stabilität, Performance und später zu prüfender Spielbalance.
- **Aktueller Stand:** 83 automatisierte Tests am 23.10.2026 erfolgreich. Frühere Bildprüfung, nativer unsichtbarer Start und synthetische Zeichenzeitmessung sind für den 22.10. dokumentiert. Menschliche Spielabnahme, F5, zweites Gerät und andere Skalierungen bleiben offen.
- **Planungsstatus:** Festgelegt für bestehende technische Prüfungen; menschliche Abnahme vorbereitet. Weiterer Umfang offen.
- **Entwicklungsstatus:** Teilweise umgesetzt.
- **Spätere Beschlüsse:** Offen; Prüfbedarf neuer Funktionen erst nach deren Beschluss konkretisieren.

## 12. Projektabschluss

- **Bereich:** Dokumentation, Präsentation, Fachgespräch und abschliessende Prüfung.
- **Aktueller Stand:** Projekt-, Test- und Arbeitsdokumentation vorhanden. Der genaue Schulauftrag, das Bewertungsraster, der Abgabetermin sowie Präsentations-/Fachgesprächsvorgaben sind im Repository nicht vorhanden. Ein durchgeführter Vortrag oder eine Abnahme ist nicht belegt.
- **Planungsstatus:** In Planung; schulische Rahmenbedingungen offen.
- **Entwicklungsstatus:** Teilweise umgesetzt.
- **Spätere Beschlüsse:** Offen; schulische Vorgaben und Abschlussumfang nachtragen.

## Vorläufige Entwicklungsphasen

Diese Reihenfolge ist unverbindlich, enthält keine Termine und darf vom Team geändert werden. Sie genehmigt keine noch unentschiedenen Funktionen. Prüfungen und Dokumentation begleiten jede freigegebene Phase, nicht erst den Abschluss.

1. Grundspiel
2. Grafische Überarbeitung
3. Menü und Benutzeroberfläche
4. Highscores und Datenbank
5. Gegner
6. Power-ups
7. Spielmodi
8. Maps und Level
9. Sound und weitere Erweiterungen
10. Tests und Abschluss

## Offene Entscheidungen

- Gegnerkonzept festlegen.
- Power-up- und Fähigkeitenkonzept festlegen.
- Zusätzliche Spielmodi festlegen.
- Weitere grafische Entwicklung festlegen; bestehender Stil ist dokumentiert.
- Map- und Levelkonzept festlegen.
- Sound- und Musikkonzept festlegen.
- Weitere Erweiterungen festlegen.
- Projektlizenz und schulischen Abschlussrahmen klären.

Beschlüsse werden erst eingetragen, sobald Robin und Silvan sie tatsächlich getroffen und mitgeteilt haben. Erst danach entstehen passende konkrete Aufgaben in TODO.md.
