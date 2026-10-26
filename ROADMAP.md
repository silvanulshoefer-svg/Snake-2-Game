# Roadmap – Snake

Stand der Bestandsprüfung: **2026-10-26**. Dies ist die langfristige Bereichsplanung von Robin und Silvan, keine Aufgabenliste zur selbstständigen Abarbeitung durch Codex. Konkrete Aufträge stehen in [TODO.md](TODO.md); der aktuelle Funktionsumfang und die Bedienung in [README.md](README.md). Nachweise: [JOURNAL.md](JOURNAL.md) und [TESTING.md](TESTING.md).

Planung und Entwicklung werden getrennt beurteilt. `Noch nicht besprochen` bedeutet hier: kein konkreter Beschluss in den bekannten Unterlagen dokumentiert; über Gespräche ausserhalb von Codex liegen keine Angaben vor. `Festgelegt` bezieht sich ausschliesslich auf den bereits ausdrücklich beauftragten Umfang. `Abgeschlossen` bewertet nur diesen Umfang und die genannten Prüfungen, nicht alle denkbaren künftigen Arbeiten oder eine unbekannte menschliche Abnahme. Für neue Bereiche wird keine Funktion vorausgewählt.

## Beschlossene technische Umstellung – 23.10.2026

Der aktuelle Nutzerauftrag gibt die Migration nach **Godot 4 mit GDScript** frei. Sie findet ausschliesslich im neuen Ordner `godot/` auf `migration/godot` statt. Python/Pygame, bisherige Tests, Git-Historie und `data/highscores.sqlite3` bleiben erhalten. SQLite bleibt die Speichertechnologie; die native MIT-Erweiterung godot-sqlite v4.8 verbindet Godot damit. Eine vorhandene Datenbank wird beim ersten Start nur lesend in eine separate Godot-Benutzerdatei übernommen. Kein gemeinsamer Schreibzugriff und keine laufende Synchronisation beider Versionen.

Die bisherige Funktionalität ist übertragen. Godot 4.7.2: 57 automatisierte Tests erfolgreich und native Bilder der sechs Ansichten sowie Fehler-/Speicherzustände geprüft. Die Pygame-Referenz besteht erneut alle 83 Tests. Funktionsvergleich und Architektur: [godot/MIGRATION.md](godot/MIGRATION.md); tatsächliche Prüfungen und Grenzen: [godot/TESTING.md](godot/TESTING.md). Die Migration ist technisch umgesetzt, aber noch nicht von Robin und Silvan freigegeben. Keine Gegner, Power-ups oder neuen Spielregeln beschlossen oder umgesetzt. Kein Commit, Push oder Merge ist durch den Migrationsauftrag erlaubt.

## 1. Grundspiel und Steuerung

### Freigegebene Erweiterung – Grafik, Animationen und Eingaben (23.10.2026)

Der neue Nutzerauftrag gibt ausdrücklich eine Queue mit höchstens drei zukünftigen Turns, flüssigere Darstellung, Fress-/Wachstums-/Todesanimationen sowie je mindestens drei Skins/Hintergründe mit Vorschau und gespeicherter Auswahl frei. Das bestehende Godot-Projekt wird gezielt ergänzt. Raster-, Kollisions-, Futter- und Punkteregeln sowie SQLite-Highscore-Logik bleiben erhalten; kein Gegner, Power-up, zusätzlicher Modus, Shop oder Freischaltsystem ist beauftragt. Die reine Designauswahl wird separat als ConfigFile gespeichert; dies ersetzt keine Highscore-Datenbank.

Umsetzung und technische Teilaufgaben: VIS-01 bis VIS-04 in TODO.md. Architektur/Bedienung: [godot/FEATURES.md](godot/FEATURES.md). Die nachfolgend dokumentierte fehlerfreie menschliche Prüfung durch Silvan betrifft die vorherige Migration; die neue Erweiterung benötigt eine eigene Prüfung (VIS-05). Verantwortliche Person dafür noch nicht zugeordnet. Kein Commit, Push oder Merge für diesen Auftrag.

**Nachtrag zur menschlichen Prüfung:** Laut Nutzermitteilungen vom 23.10.2026 hat Silvan alle Funktionen und Menüs des Godot-Spiels geprüft und keine Fehler festgestellt. Dies ergänzt die nachfolgenden bisherigen technischen Nachweise und damaligen offenen Abnahmestände. Einzelne Methoden, Geräte und Skalierungen sind nicht gesondert dokumentiert. Eine Ablösung der Pygame-Version oder ein Merge sind damit nicht freigegeben; siehe MIG-05 in TODO.md.

- **Bereich:** Grundlegendes Snake-Verhalten und Bedienung.
- **Aktueller Stand:** Automatische Rasterbewegung, Pfeiltasten/WASD, Wachstum, Punkte, freie Apfelpositionen, Umkehrsperre, Kollisionen, Pause, Neustart und Spielende bei vollem Brett implementiert und automatisiert geprüft. Menschliche Abnahme offen.
- **Planungsstatus:** Festgelegt für das bestehende Grundspiel; weitere Arbeiten offen.
- **Entwicklungsstatus:** Abgeschlossen für den bisherigen technisch geprüften Umfang; menschliche Abnahme siehe T-03.
- **Spätere Beschlüsse:** Offen; noch keine weiteren Beschlüsse eingetragen.

## 2. Grafik und Animationen

### Beschlossene Themenskins – 26.10.2026

Der aktuelle Nutzerauftrag gibt sechs zusätzliche rein kosmetische Designs nach Bildreferenz frei: Cyber, Wald, Galaxie, Pixel, Lava und Korallen. Alle müssen auf allen sechs Welten sichtbar bleiben; neue eigene Paletten, Muster, Köpfe und Schwanzdetails ergänzen die fünf erhaltenen klassischen Muster mit Wunschfarbe. Permanente Hell-/Dunkelkontur sichert die Darstellung unabhängig vom zusätzlichen Schimmer. Dieser ist über einen eigenen gespeicherten Skin-Effektschalter bedienbar. Auswahl/Vorschau in einer fokussierten Galerie; Regeln, Input-Queue, Highscores, Animationen und Brettgrösse bleiben erhalten. SKIN-01 bis SKIN-03 technisch umgesetzt und geprüft: 209 Godot-Tests, alle 36 neuen Kombinationen nativ, Galerie mit synthetischen nativen Eingaben und begrenzte lokale Renderzeitmessung. Menschliche Prüfung SKIN-04 offen. Umsetzung lokal auf feature/themed-snake-skins; kein Commit, Push oder Merge für diesen Auftrag. Architektur und spätere Ergänzungen: [godot/SKINS.md](godot/SKINS.md).

### Beschlossene Rasterkorrektur und integrierte Böden – 23.10.2026

Der neue Nutzeranhang korrigiert die zuvor gewünschte strikte visuelle Trennung: Themen sollen nun mit ruhigen Böden ins Spielfeld reichen, grössere Dekorationen weiterhin am Rand bleiben. Höchste Priorität ist das gleichmässige Raster. GRID-01 bis GRID-03 setzen dies um: gemeinsame Zellgeometrie, ganzzahlige physische Zellgrösse, eine uniforme Transformation für Welt/Spiel/UI, echte 1-Pixel-Rasterlinien und sechs lokale Bodenassets. Bestehende 24 × 20 Zellen, Snake-Regeln, Input-Queue und Highscores bleiben unverändert. 183 automatisierte Tests und native Pixelprüfung bei fünf Fenstergrössen erfolgreich; aktuelle menschliche Beurteilung offen. Kein Commit, Push oder Merge.

### Beschlossenes Hintergrundsystem – 23.10.2026

Der neue angehängte Nutzerauftrag gibt sechs Themenwelten nach Bildreferenzen frei: Cyber Neon, Dschungel, Weltraum, Retro Pixel, Vulkan und Unterwasser. Höchste Priorität ist eine gemeinsame neutrale Gameplay-Zone; sämtliche Umgebungsgrafiken, Partikel und Animationen bleiben ausserhalb. Freigegeben sind lokale Assets, klare Rahmen, weiche Übergänge, gespeicherter Animationsschalter und proportionale Fensteranpassung. Tatsächliche Brettgrösse, Rasterkoordinaten, Eingaben/Queue, Kollisionen, Punkte und Highscores bleiben erhalten. Dies sind kosmetische Themen, keine neuen Maps oder Modi. ENV-01 bis ENV-04 technisch umgesetzt: 166 Tests erfolgreich, native Trennung über 30 Skin-/Themenpaare pixelgleich geprüft. Menschliche Prüfung ENV-05 offen; Performancegrenzen des synthetischen Maximalfalls in godot/TESTING.md dokumentiert. Kein Commit, Push oder Merge im aktuellen Auftrag.

**Historischer Prüfnachtrag vor dem Hintergrundauftrag (23.10.2026):** Der Nutzer hat die vorherige Gestaltung getestet und meldet „ist alles gut“. Einzelmethoden, Gerät und Name für diesen Test wurden nicht gesondert genannt. Commit und Push auf `migration/godot` wurden anschliessend ausdrücklich beauftragt und mit `5a7adcb` ausgeführt; kein Merge und keine Löschung der Pygame-Referenz. Frühere Angaben zu damals fehlender menschlicher Prüfung bleiben als Verlauf erhalten. Dies ist keine Freigabe für die neue Hintergrundänderung.

### Beschlossene Designanpassung – 23.10.2026

Der anschliessende Nutzerauftrag ersetzt das Schlangenleuchten und die viereckigen Körperstempel durch einen durchgehenden runden Körper mit verjüngtem Schwanz. Freigegeben sind eine deutlichere Fressreaktion, einfarbige Standardschlangen mit frei wählbarer Farbe, verschiedene Muster einschliesslich Botanik nach Bildreferenz sowie stärker unterschiedliche Hintergründe. ART-01 bis ART-04 in TODO.md setzen diesen rein visuellen Umfang um. Fünf Muster, sechs Hintergründe und freie RGB-Farbe sind integriert; 141 automatisierte Godot-Tests bestehen. Regeln, Input-Queue, Highscore-Adapter und Pygame-Referenz bleiben unverändert. Menschliche Beurteilung der neuen Gestaltung bleibt Teil von VIS-05; keine neuen Spielmechaniken oder Git-Veröffentlichung beauftragt.

- **Bereich:** Erscheinungsbild und visuelle Bewegung.
- **Aktueller Stand:** Godot: flache Schlange ohne Leuchten, runder Körper, schmaler Schwanz, Mund-/Apfel-/Verdauungseffekte; unabhängige Muster-, Farb- und Hintergrundauswahl. Ruhiges Raster, Interpolation und begrenzte Partikel bleiben erhalten. Automatisierte Tests und native KI-Bild-/Performanceprüfung; menschliche Beurteilung offen. Pygame-Stil als Referenz erhalten.
- **Planungsstatus:** Festgelegt für die beauftragte Designanpassung; weitere Gestaltung offen.
- **Entwicklungsstatus:** Abgeschlossen für die beauftragte technische Überarbeitung; Abnahme und Skalierungsprüfung offen.
- **Spätere Beschlüsse:** Weitere Gestaltung offen; aktueller Designbeschluss siehe oben.

## 3. Benutzeroberfläche und Menüs

**Freigegebene Menüanpassung – 26.10.2026:** Der anschliessende Nutzerauftrag ersetzt den direkten Roguelike-Startbutton durch die Auswahl über das vollständig anklickbare SNAKE-Banner. Klassisch/Roguelike werden markiert gewählt, ins Hauptmenü übernommen und in der vorhandenen Einstellungsdatei gespeichert. Play startet die gewählte Variante. Roter Apfel und goldene Apfelmünze kennzeichnen Rundenäpfel/Guthaben konsistent im HUD und Rundenabschluss. Dies ändert keine Rundendauern, Apfelzählung oder Spielregeln. Konkrete Prüfung und Status: MENU-01/MENU-02 in TODO.md.

- **Bereich:** Menüführung, Einstellungen und Bedienbarkeit.
- **Aktueller Stand:** Hauptmenü, Spiel, Pause, Game Over, Highscores und Einstellungen in beiden Versionen. Godot bietet zusätzlich die Auswahl Klassisch/Roguelike, Runden-HUD, Rundenabschluss und eigenen Sieg. Drei Geschwindigkeiten derselben Snake-Mechanik; Menüführung per Maus/Tastatur automatisiert und mit synthetischen nativen Eingaben geprüft. Godot verwendet native Controls. VS-Code-Konfiguration der Pygame-Referenz erhalten; aktuelle menschliche Editor-/Spielprüfung noch offen.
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

### Beschlossenes Roguelike-Grundsystem – 26.10.2026

Der neue Nutzeranhang beauftragt **Roguelike – 20 Runden** als zusätzlichen Modus neben dem erhaltenen klassischen Snake. Runden 1–5 dauern je 30 Sekunden, 6–9 und 11–19 je 60 Sekunden, 10/20 je 90 Sekunden. Die letzten beiden sind intern als Bossrunden markiert; aktuell gibt es keine Gegner oder Bossbedingungen. Sichtbarer bildratenunabhängiger Timer, Rundenäpfel, Gesamtäpfel und getrenntes verfügbares Guthaben sind umgesetzt. Pause, Tod und Abschluss stoppen den Countdown. Die nächste Runde beginnt ausschliesslich nach Spieleraktion mit drei Startsegmenten, neuer freier Nahrung, leerer Queue und zurückgesetzten Effekten. Guthaben bleibt im laufenden Durchlauf erhalten; ein neuer Run setzt es zurück. Nach Runde 20 folgt ein eigener Sieg, keine Runde 21.

Der zentrale RoundManager und der Rundenplan sind von Regeln, Wallet und UI getrennt. Das Guthaben liegt nur im Arbeitsspeicher dieses Durchlaufs; keine neue Save-Datei oder Fortsetzung nach App-Ende beschlossen. Der Rundenabschluss ist ein späterer Shop-Einstiegspunkt. Langfristiges Ziel laut Auftrag: Gegner/Herausforderungen je Runde, Bosse in 10/20 und Käufe mit Äpfeln zwischen Runden. Konkrete Gegner, Fähigkeiten, Preise und zusätzliche Siegbedingungen bleiben offen und sind nicht implementiert. Keine neuen Maps oder Änderungen an Skins/Welten/Queue/Kollisionsregeln.

ROUND-01 bis ROUND-03 technisch umgesetzt und geprüft: **272 Godot-Tests**, native UI-Prüfung bei drei Grössen sowie integrierter Lauf aller 20 Runden mit synthetischen Zeitschritten und Eingaben. Dies ist kein menschlich gespielter 18:30-Minuten-Durchlauf; ROUND-04 bleibt offen. Umsetzung lokal auf `feature/roguelike-rounds`, kein Commit, Push oder Merge. Architektur, genaue Zeiten und manuelle Anleitung: [godot/ROGUELIKE.md](godot/ROGUELIKE.md); Nachweise und Grenzen: [godot/TESTING.md](godot/TESTING.md).

- **Bereich:** Klassischer Modus und beschlossenes Roguelike-Rundensystem.
- **Aktueller Stand:** Klassisches Snake erhalten; Roguelike-Grundsystem implementiert und technisch geprüft. Einfach/Normal/Schwer bleiben Geschwindigkeiten der Snake-Mechanik.
- **Planungsstatus:** Festgelegt für das 20-Runden-Grundsystem; konkrete spätere Inhalte offen.
- **Entwicklungsstatus:** Abgeschlossen für ROUND-01 bis ROUND-03; menschliche Abnahme und spätere Systeme offen.
- **Spätere Beschlüsse:** Gegner-/Bossverhalten, Power-ups/Shop und weitere Modi erst nach ausdrücklicher Konkretisierung umsetzen.

## 7. Maps und Level

- **Bereich:** Spätere Planung von Spielfeldern, Umgebungen und Leveln.
- **Aktueller Stand:** Ein festes Raster mit 24 × 20 Zellen ist vorhanden; keine zusätzlichen Maps oder Levelsysteme implementiert.
- **Planungsstatus:** Noch nicht besprochen für Erweiterungen.
- **Entwicklungsstatus:** Nicht begonnen für Erweiterungen dieses Bereichs.
- **Spätere Beschlüsse:** Offen; kein Map- oder Levelkonzept vorausgewählt.

## 8. Highscores und Datenbank

- **Bereich:** Dauerhafte Ergebnisverwaltung und Datenspeicherung.
- **Aktueller Stand:** Echte lokale SQLite-Datenbank mit Namen, Punkten und UTC-Zeitstempel in beiden Versionen; Top 10, stabile Sortierung, Rekord, Validierung und Fehlerbehandlung automatisiert geprüft. Godot speichert unabhängig unter `user://highscores.sqlite3` und übernimmt bisherige Einträge einmalig lesend. Alle Geschwindigkeiten des klassischen Modus teilen dieselbe Rangliste. Roguelike schreibt dort keine Ergebnisse oder Guthaben; seine Zähler gelten nur für den aktuellen Run. Eigener menschlicher Neustart-/Speichertest des aktuellen Stands noch nicht nachgewiesen.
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
- **Aktueller Stand:** Am 26.10.2026 abschliessend 272 Godot-Tests erfolgreich, darunter 63 neue Manager-/Roguelike-App-Fälle; 300 native UI- und 359 integrierte Kontrollen, alle 20 Runden mit synthetischen Deltas sowie 66 kosmetische Kombinationen geprüft. 30 integrierte Aufnahmen durch KI betrachtet. Kein vollständiger Echtzeitdurchlauf, neuer Leistungsbenchmark, Export oder erneuter Pygame-Test für diesen Auftrag. Frühere Editor-/Test-/Leistungsnachweise bleiben historische Ergebnisse in godot/TESTING.md. Aktuelle menschliche Spielabnahme, Editor-F5, zweites Gerät und eigene DPI-/Monitorkonfiguration offen.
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

Die beschlossene Migration und gemeinsame Abnahme der vorhandenen Funktionen erfolgen vor neuen Spielmechaniken; daraus entstehen keine zusätzlichen Funktionsfreigaben.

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
- Roguelike-Inhalte und allfällige weitere Spielmodi über das beschlossene Rundengrundsystem hinaus festlegen.
- Weitere grafische Entwicklung festlegen; bestehender Stil ist dokumentiert.
- Map- und Levelkonzept festlegen.
- Sound- und Musikkonzept festlegen.
- Weitere Erweiterungen festlegen.
- Projektlizenz und schulischen Abschlussrahmen klären.

Beschlüsse werden erst eingetragen, sobald Robin und Silvan sie tatsächlich getroffen und mitgeteilt haben. Erst danach entstehen passende konkrete Aufgaben in TODO.md.
