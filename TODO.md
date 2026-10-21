# Entwicklungscheckliste

Status: `Offen`, `In Arbeit`, `Blockiert`, `Erledigt`. Checkbox nur bei `Erledigt` setzen. Zuständigkeiten werden erst nach Absprache vergeben. Geplante Einträge sind keine Beauftragung zur Umsetzung. IDs können in GitHub Issues verwendet werden.

| Erledigt | ID | Bereich / Aufgabe | Status | Zuständige Person | Überprüfbare Abschlusskriterien |
|---|---|---|---|---|---|
| [x] | V-01 | Vorbereitung: Projektorganisation | Erledigt | Nicht zugewiesen; Ausführung: KI (Codex) | Vier Dokumente enthalten Regeln, Aufgaben, Journal und GitHub-Vorschlag; Vollständigkeit geprüft; keine Spielfunktionen geändert. |
| [x] | V-05 | Vorbereitung: Zweierteam und KI-Neuentwicklung dokumentieren | Erledigt | Nicht zugewiesen; Ausführung: KI (Codex) | Robin und Silvan als Team dokumentiert; Neuentwicklung und vollständige Programmierung durch KI vorgesehen; aktive Planung angepasst und Journal ergänzt; Dokumentation geprüft. |
| [ ] | V-02 | Vorbereitung: Team und Rahmen klären | Offen | Weitere Rollen nicht zugewiesen; Basisprüfung: Robin und Silvan gemeinsam | Team Robin und Silvan bestätigt; Zuständigkeiten, Termin, Pflichtumfang und schulische Regeln zur vollständigen KI-Programmierung dokumentiert. |
| [ ] | V-03 | Vorbereitung: Technik und Lizenzen der Neuentwicklung klären | Offen | Nicht zugewiesen | Sprache, Architektur und Datenbanksystem festgelegt; Lizenz für neuen Code geklärt; bei externen Bibliotheken und Assets Herkunft, Lizenzen und erforderliche Hinweise dokumentiert. |
| [ ] | V-04 | Vorbereitung: Umgebung und GitHub einrichten | Offen | Nicht zugewiesen | Installation und Start auf zweitem Teamgerät nachvollzogen; GitHub-Ablauf vereinbart und Issues angelegt. |
| [x] | G-01 | Grundspiel: Durch KI neu implementieren | Erledigt | Programmierung und automatisierte Prüfung: KI (Codex); menschliche Prüfung: Robin und Silvan gemeinsam | Neu erstelltes Spiel startet; Bewegung, Steuerung, Futter, Wachstum, Punkte und Spielende implementiert und geprüft; Fehler und KI-Einsatz dokumentiert. Nachweise und Grenzen in TESTING.md. |
| [x] | G-02 | Grundspiel: Regeln und stabile Runde | Erledigt | Umsetzung und automatisierte Prüfung: KI (Codex); menschliche Prüfung: Robin und Silvan gemeinsam | Regeln aus Nutzerauftrag in README dokumentiert; Start, Bewegung, Fressen, Spielende, Pause und Neustart automatisiert geprüft. Menschliche Abnahme separat in T-03 offen. |
| [ ] | G-03 | Grundspiel: Spielmodi | Offen | Nicht zugewiesen | Modi und Unterschiede definiert; jeder vereinbarte Modus auswählbar und nach seinen Regeln geprüft. |
| [ ] | R-01 | Grafik: Gestaltung planen | Offen | Nicht zugewiesen | Entwurf für Spielfeld, Schlange und Oberfläche abgestimmt; Herkunft und Nutzungsrechte geplanter Assets dokumentiert. |
| [ ] | R-02 | Grafik: Gestaltung umsetzen | Offen | Nicht zugewiesen | Entwurf umgesetzt; Lesbarkeit und Darstellung bei vereinbarten Fenstergrössen und laufendem Spiel visuell geprüft. |
| [x] | R-00 | Grafik: Schlichte Basisoberfläche | Erledigt | Umsetzung und Bildprüfung: KI (Codex); menschliche Prüfung: Robin und Silvan gemeinsam | Dunkles Raster, grüne Schlange, roter Apfel, Punkte, Play-, Pause- und Restart-Oberfläche umgesetzt und als Bilder geprüft; vollständige grafische Überarbeitung bleibt R-01/R-02. |
| [ ] | E-01 | Gegner: Verhalten und Umsetzung | Offen | Nicht zugewiesen | Arten, Bewegung, Auftreten und Kollisionen definiert; jedes Verhalten und Interaktion mit Schlange reproduzierbar geprüft. |
| [ ] | P-01 | Power-ups: Effekte und Umsetzung | Offen | Nicht zugewiesen | Effekte, Dauer, Häufigkeit und Kombinationen definiert; Aufnahme, Ablauf und Rücksetzung bei Neustart für jeden Effekt geprüft. |
| [ ] | D-01 | Datenbank: Speicherung entwerfen | Offen | Nicht zugewiesen | System, Highscore-Felder, Sortierung und Validierung dokumentiert; Umgang mit personenbezogenen Angaben geklärt; keine Zugangsdaten eingecheckt. |
| [ ] | D-02 | Datenbank: Highscores integrieren | Offen | Nicht zugewiesen | Speichern, sortierte Anzeige, Persistenz nach Neustart, ungültige Eingaben und Datenbankfehler geprüft. |
| [ ] | T-01 | Tests: Testplan und Fehlerverwaltung | Offen | Nicht zugewiesen | Testfälle für Grundspiel, Modi, Gegner, Power-ups und Datenbank mit erwarteten Ergebnissen erfasst; Fehlerprozess vereinbart. |
| [ ] | T-02 | Tests: Integration und Regression | Offen | Nicht zugewiesen | Testplan auf dokumentierter Version ausgeführt; Ergebnisse und ungetestete Bereiche erfasst; kritische Fehler behoben und erneut geprüft oder offen ausgewiesen. |
| [x] | T-00 | Tests: Automatisierte Basisprüfungen | Erledigt | KI (Codex) | 37 Regel- und Integrationstests erfolgreich; Start mit Windows-Grafiktreiber geprüft; Ergebnisse, behobener Timingfehler und Grenzen dokumentiert. |
| [ ] | T-03 | Tests: Menschliche Abnahme des Grundspiels | Offen | Robin und Silvan gemeinsam | Manuellen Plan in TESTING.md auf regulärer Umgebung durchspielen; Gerät, Datum und Ergebnisse dokumentieren; gefundene Fehler beheben und erneut prüfen. |
| [ ] | A-01 | Präsentation: Dokumentation und Beiträge | Offen | Nicht zugewiesen | Installation, Start und Regeln aktuell; Quellen, Lizenzen, Teambeiträge und KI-Einsatz nachvollziehbar dokumentiert. |
| [ ] | A-02 | Präsentation: Demo und Vortrag | Offen | Nicht zugewiesen | Ablauf und Redeanteile vereinbart; Demo mit vereinbarten Funktionen geprobt; Grenzen und offene Fehler benannt. |

## Offene Probleme

- Team: Robin und Silvan; gemeinsame menschliche Prüfung des Grundspiels vom Nutzer bestätigt. Weitere menschliche Zuständigkeiten bleiben offen. Die KI übernimmt die Programmierung.
- Basis umgesetzt mit Python/Pygame. Details der späteren Datenbank und Projektlizenz offen (V-03); Pygame-Hinweise in THIRD_PARTY.md.
- Installation auf zweitem Gerät, VS-Code-F5 und menschliche Spielprüfung offen (V-04/T-03). Testnachweise und Grenzen in TESTING.md.
- Weitere Zuständigkeiten, Termine und schulische KI-Regeln sind offen (V-02). Gegner, Power-ups, weitere Modi, Datenbank und vollständige Grafiküberarbeitung bleiben spätere Aufgaben.
