# Prüfungen des klassischen Grundspiels

## Tatsächlich ausgeführt am 2026-10-21

Ausführung durch KI (Codex), Windows, Python 3.13.9 (64 Bit), Pygame 2.6.1. Die lokale portable Testlaufzeit liegt unter `.tools/python`, ist über `.gitignore` ausgeschlossen und gehört nicht zum Repository. Auf anderen Geräten die Umgebung gemäss README einrichten.

| Prüfung | Methode | Ergebnis |
|---|---|---|
| Regeln | `python -m unittest tests.test_model -v` | 18 Tests erfolgreich: automatische Bewegung, alle Richtungen, Umkehrsperre und schnelle Eingaben, Wachstum/Punkte, freie Äpfel nach wiederholtem Erzeugen, alle Wände, Körper, frei werdende Schwanzzelle, volles Brett, Pause und Neustart. |
| Pygame-Integration | `python -m unittest tests.test_app -v` mit SDL-Dummy-Anzeige und simulierten Ereignissen | 19 Tests erfolgreich: alle acht Bewegungstasten, ESC/P, Enter/Leertaste, Maus-Hitbox, Menü, Pause, Neustart, Timer, Fokusverlust, Kollision, Zeichenaufrufe aller Zustände und sauberes Beenden. Zwei Regressionstests prüfen, dass Wartezeit vor Start/Fortsetzen keinen sofortigen Schritt verursacht. |
| Gesamtlauf | `python -m unittest discover -v` | Alle 37 Tests gemeinsam erfolgreich. |
| Einstiegspunkt | `main.py` über `runpy.run_path(..., run_name='__main__')`, Pygame-Fenster mit `HIDDEN`, synthetisches QUIT nach Start | Start mit echtem SDL-Treiber `windows` und anschliessendes sauberes Beenden erfolgreich. Kein sichtbares Fenster und keine echte Benutzereingabe. |
| Visuelle Darstellung | Menü, laufendes Spiel, Pause und Game Over in 736 × 720 Pixel gerendert und als Bilder durch KI betrachtet | Raster, Farben, Texte, Punktestand und Buttons sichtbar; keine überlappenden Elemente in diesen Ansichten festgestellt. Bilder lokal unter `.artifacts`, nicht versioniert. |
| Projektdateien | VS-Code-JSON geparst, lokale Dokumentationslinks und TODO-Status geprüft; `git diff --check` | Prüfungen erfolgreich. Die F5-Konfiguration wurde dadurch nicht interaktiv ausgeführt. |

Die obigen `python`-Befehle wurden tatsächlich mit `.\.tools\python\python.exe` ausgeführt. Im regulär eingerichteten Projekt den Interpreter `.\.venv\Scripts\python.exe` verwenden. Die Tests verwenden Python-unittest ohne zusätzliche Testbibliothek.

## Noch manuell durchzuführen – Robin und Silvan gemeinsam

Die folgenden Prüfungen sind **nicht** als durchgeführt markiert. Datum, Gerät, Ergebnis und gefundene Fehler nach der Prüfung im Journal ergänzen.

- [ ] Installation nach README auf euren regulären Entwicklungsumgebungen und einem zweiten Teamgerät durchführen.
- [ ] In VS Code den richtigen Interpreter wählen; Startbutton und F5-Konfiguration ausprobieren.
- [ ] Play mit der Maus starten. Mit Pfeiltasten und WASD eine Runde spielen, einschliesslich schneller Richtungswechsel und Umkehrversuchen.
- [ ] Mehrere Äpfel sammeln; Wachstum und sichtbaren Punktestand prüfen.
- [ ] Gegen Wände und nach Wachstum gegen den eigenen Körper fahren; Endbildschirm und Score prüfen.
- [ ] ESC/P und Fortsetzen-Button ausprobieren; während der Pause darf sich die Schlange nicht bewegen.
- [ ] Zu einem anderen Fenster wechseln: automatische Pause prüfen, anschliessend bewusst fortsetzen.
- [ ] Mehrfach per Restart-Button und Enter neu starten; Schlange und Punkte müssen zurückgesetzt sein.
- [ ] Darstellung, Schriftgrösse und Buttonbedienung bei eurer Bildschirmauflösung und Windows-Skalierung prüfen.
- [ ] Fenster während Spiel und Pause schliessen; kein hängen bleibender Prozess.

Nicht geprüft: menschliches Spielgefühl, F5 in einer echten VS-Code-Sitzung, Installation auf einem zweiten Gerät, macOS/Linux oder andere Python-Versionen. Erweiterungen wie Gegner oder Datenbank existieren noch nicht und wurden nicht getestet.

## Fehler festhalten

Ein Fehlerbericht enthält Version/Commit, Betriebssystem, Python/Pygame-Version, Reproduktionsschritte, erwartetes und tatsächliches Verhalten sowie gegebenenfalls Fehlermeldung oder Bildschirmfoto. Im Journal und bei Bedarf als GitHub Issue dokumentieren. Nach einer Korrektur den betroffenen Fall erneut prüfen.
