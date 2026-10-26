# Roguelike-Grundsystem – 26.10.2026

Der Modus ergänzt das klassische Snake um **20 aufeinanderfolgende Überlebensrunden**. Er nutzt dieselben Snake-Regeln, Steuerung, Geschwindigkeiten, 24 × 20 Zellen, Skins, Hintergründe und Animationen. Seit dem Folgeauftrag treten genau fünf Gegnertypen in Runde 1–5 auf; siehe [ENEMIES.md](ENEMIES.md). Runde 6–20 bleibt ohne Gegner. Bosskämpfe, Power-ups, Käufe, Shop und neue Maps sind nicht implementiert. Die klassische Rangliste bleibt unverändert und nimmt keine Roguelike-Ergebnisse auf.

Zur Moduswahl das grosse SNAKE-Banner im Hauptmenü anklicken oder per Tastatur aktivieren. Die markierte Auswahl führt zurück ins Hauptmenü; **Spielen** verwendet den dort sichtbaren Modus. `selected_mode` ist von `mode` des laufenden Spiels getrennt und wird in der bestehenden `appearance.cfg` als `[game] mode` gespeichert. Diese Auswahl speichert keinen laufenden Durchlauf und kein Guthaben. Alte Dateien ohne den Schlüssel bleiben beim Laden unverändert und verwenden Klassisch.

## Rundenplan

| Runde | Sekunden | Besonderheit |
|---|---:|---|
| 1–5 | 20 | Je ein eigener Gegner |
| 6–9 | 40 | Noch ohne Gegner |
| 10 | 60 | Internes Bossrunden-Flag, kein Boss |
| 11–19 | 40 | Noch ohne Gegner |
| 20 | 60 | Internes Bossrunden-Flag, kein Boss, danach Sieg |

`scripts/roguelike/round_schedule.gd` ist die zentrale Konfiguration: `ROUND_COUNT`, `ROUND_DURATIONS`, `BOSS_ROUNDS`, `duration_for`, `is_boss_round`, `round_data`. Änderungen an Zeiten benötigen keine Anpassung des HUD oder der Snake-Regeln. Aktuell haben Bossrunden ausschliesslich das Flag und 60 Sekunden Dauer. Der gesamte Plan umfasst **740 Sekunden / 12:20 Minuten reine Spielzeit**; Pausen und Abschlussbildschirme kommen hinzu. Die früheren Zeiten 30/60/90 Sekunden wurden mit dem Gegnerauftrag ausdrücklich ersetzt.

## Zustände und Zuständigkeiten

`scripts/roguelike/round_manager.gd` verwaltet Rundennummer, Timer, Rundenäpfel und abgeschlossene Runden. Der `RefCounted`-Manager kennt weder Godot-Menüs noch Snake-Objekte oder SQLite. Seine Zustände sind `IDLE`, `RUNNING`, `PAUSED`, `ROUND_COMPLETE`, `GAME_OVER`, `VICTORY`. Er gibt über `snapshot()` Daten für die Oberfläche aus. Der bestehende Controller verbindet diese Zustände mit dem Spiel.

```mermaid
flowchart TD
    A[Neuer Durchlauf: Runde 1] --> B[Runde läuft]
    B -->|ESC / P / Fokusverlust| C[Pause]
    C -->|Fortsetzen| B
    B -->|Kollision| D[Game Over nach Todesanimation]
    B -->|Zeit abgelaufen, Runde 1–19| E[Rundenabschluss: kein Timer]
    E -->|Nächste Runde| F[Schlange und Rundenwerte zurücksetzen]
    F --> B
    B -->|Zeit abgelaufen, Runde 20| G[Sieg]
    C -->|Neuer Durchlauf| A
    D -->|Neuer Durchlauf| A
    G -->|Erneut spielen| A
```

Nur `ROUND_COMPLETE` erlaubt `start_next_round()`. Während Spiel, Pause, Tod oder Sieg bleiben veraltete Next-Aktionen wirkungslos. Wiederholte Abschlüsse verändern Zähler/Guthaben nicht erneut. Nach Runde 20 liefert Next immer false. Hauptmenü bricht den Run ab und leert seinen Zustand; klassisches Spielen bleibt direkt startbar.

## Timer und Grenzfälle

Der Controller übergibt dem Manager die tatsächliche gültige Frame-Zeit. `advance_time(delta)` summiert sie ohne Begrenzung auf einen Bewegungsschritt; kompensierte Addition verringert Rundungsdrift. Pause, Rundenabschluss, Game Over und Sieg nehmen keine Zeit mehr an. Ungültige, negative oder nicht endliche Deltas werden ignoriert. Der Countdown wird auf volle Sekunden **aufgerundet**, damit `00:00` erst bei abgeschlossenem Timer erscheint. Restwerte von höchstens einer Nanosekunde werden auf null gesetzt, um reproduzierte Gleitkomma-Reste nach geteilten Zeitschritten zu beseitigen; grössere echte Restzeiten bleiben aktiv.

Bewegung und Countdown sind getrennt: Die bisherige Grenze von höchstens einem Snake-Schritt pro Frame bleibt erhalten, während der Timer das vollständige Delta zählt. Der Controller vergleicht den ersten fälligen Schritt zeitlich mit der Deadline. Liegt eine Kollision davor, endet der Run sofort und die Todesanimation läuft bei gestopptem Timer. Ein Schritt exakt bei Ablauf wird nicht mehr ausgeführt; der Rundenabschluss hat Vorrang.

Gegner verwenden dieselbe begrenzte aktive Simulationszeit wie die Snake-Bewegung. Ein langer Frame darf keine komplette Vorwarnung und mehrere Angriffe unsichtbar überspringen. Der Rundentimer verbraucht trotzdem die volle reale Frame-Zeit. Gegneraktionen vor einem Snake-Schritt sowie Kontakte nach dem Schritt verwenden dieselben ganzen Zellen. Pause enthält keine Gegnerticks; Rundenabschluss und Tod räumen Director und Ansicht auf. Einzelheiten und bewusstes Verhalten bei sehr niedriger Bildrate: [ENEMIES.md](ENEMIES.md).

Falls alle 480 Zellen vorzeitig gefüllt sind, bleibt das klassische Regelmodell bei `WON`. Der Roguelike-Timer läuft trotzdem weiter, ohne weitere Bewegung; dies ist noch kein Roguelike-Sieg. Die Grafik zeigt alle endgültigen Zellzentren. Pause/Fortsetzen funktioniert auch in diesem Fall. Erst der Ablauf entscheidet über Abschluss beziehungsweise Sieg nach Runde 20.

## Äpfel, Guthaben und Rücksetzung

`scripts/roguelike/apple_wallet.gd` trennt `total_collected` und `balance`. Aktuell erhöht jeder echte Apfel beide Werte um eins. Der Controller meldet die Sammlung ausschliesslich nach einer tatsächlichen Score-Erhöhung des unveränderten Snake-Schritts. Grafik, UI-Refresh oder erneute Darstellung desselben Zustands zählen keinen Apfel. Der Rundenmanager führt `round_apples` separat.

Beim Rundenwechsel bleibt dasselbe Wallet-Objekt erhalten; nur `round_apples` und Timer werden neu initialisiert. Der Controller ruft `rules.start_round()` auf und setzt dadurch ursprüngliche Startposition, drei Segmente, Richtung rechts, Score null, freie neue Nahrung und leere Turn-Queue zurück. BoardView/Feedback werden mit ihren bestehenden Reset-Methoden bereinigt; alte Todestweens können keine neue Runde beenden.

Der Apfeldieb meldet Diebstahl als separates Ereignis; nur die Nahrung wird auf ein freies, nicht reserviertes Feld versetzt. Score, Länge und Wallet bleiben gleich. Neue Nahrung wird im Roguelike bei Bedarf von Gegner-/Warnfeldern ferngehalten. Falls auf einem nahezu vollen Brett kein sicherer Platz frei ist, wird die Nahrung vorübergehend ausgesetzt und beim nächsten aktiven Tick erneut platziert; dies erzeugt keinen falschen Vollbrett-Sieg.

Ein komplett neuer Run, Hauptmenü oder App-Ende verwirft das Guthaben. Es liegt **nur im Arbeitsspeicher des aktuellen Durchlaufs**, ohne neue Save-Datei und ohne Fortsetzung über App-Neustart. Vorhandene SQLite-Spielstände und kosmetische ConfigFiles werden nicht umgestellt. Roguelike-Game-Over/Sieg hat keine Namenseingabe oder Speichern-Aktion für die klassische Rangliste; auch ein veralteter Save-Aufruf wird abgewiesen.

## Oberfläche und spätere Erweiterung

Das HUD bleibt oberhalb des ursprünglichen Bretts: Runde, Zeit, Rundenäpfel und Guthaben. Die letzten zehn Sekunden werden farblich hervorgehoben. `SnakeMenus.update_round_hud` aktualisiert nur bestehende Labels; der Countdown baut keine Controls neu auf und verändert keinen Tastaturfokus. Rundenabschluss und Sieg halten die Snake-Darstellung an. Die Siegesdekoration zeichnet höchstens 18 kleine Punkte ohne zusätzliche Nodes oder wachsende Partikellisten.

Die gemeinsame Zeichen-Control `scripts/ui/apple_counter_icon.gd` zeichnet einen roten Apfel für Sammlung und eine goldene Apfelmünze für Guthaben. Die Icons sind jeweils 22 × 22 logische Pixel gross, fangen keine Eingaben ab und werden in HUD und Ergebnis-Statcards wiederverwendet. Es werden keine Emoji-Schriften, externen Bilder oder neuen Abhängigkeiten benötigt.

Der Abschlussbildschirm ist der spätere **Shop-Einstiegspunkt**. Eine künftige Shop-Ansicht kann das bestehende Wallet lesen; erst mit einem späteren Auftrag würde eine geprüfte Ausgabemethode ergänzt, die `balance` reduziert und `total_collected` unverändert lässt. Bis dahin gibt es keine Kaufmechanik. Zusätzliche Rundeneigenschaften können `RoundSchedule.round_data()` erweitern. Boss-/Gegnersysteme könnten dessen Kennzeichnung lesen, sind aber weder vorhanden noch konkret ausgewählt. Keine vorsorglichen Gegner- oder Fähigkeitstypen beschlossen.

## Kurze manuelle Testanleitung

1. Spiel wie in der [README](../README.md) öffnen, über das SNAKE-Banner **Klassisch** auswählen und **Spielen** drücken. Einen Apfel fressen; Punkte, Wachstum, Pause und Highscores wie bisher prüfen. Ins Hauptmenü zurückkehren.
2. Über das Banner **Roguelike (20 Runden)** auswählen und **Spielen** drücken. Erwartet: Runde 1/20, `00:20`, Rundenäpfel/Guthaben null, Schlange mit drei Segmenten und angekündigte Stachelmine. Einen Apfel fressen: beide Zähler um eins, ein zusätzliches Segment; roter Apfel und goldene Apfelmünze unterscheiden die Werte.
3. Während des Countdowns **ESC oder P** drücken, einige Sekunden warten und fortsetzen. Zeit und Schlange müssen während Pause unverändert bleiben. **Neuer Durchlauf** in der Pause startet absichtlich wieder bei Runde 1 mit Guthaben null.
4. Runde 1 überleben und auf Warnfelder achten. Bei `00:00` müssen Bewegung, Timer und Gegner stoppen; Angriffe verschwinden. Auf dem Abschlussbildschirm einige Sekunden warten: keine automatische Fortsetzung. **Nächste Runde** wählen: Runde 2 mit `00:20`, Wanderkäfer, Länge drei und Rundenäpfeln null; bisheriges Guthaben erhalten.
5. In einer neuen Runde eine Wand oder den Körper treffen. Timer stoppt sofort; nach der Todesanimation erscheinen erreichte/abgeschlossene Runden und Gesamtäpfel. Kein Next-/Highscore-Speichern. **Neuer Durchlauf** setzt alles zurück.
6. Für die vollständige Langzeitabnahme alle 20 Runden spielen. Ab Runde 6 gilt `00:40`, bei 10/20 `01:00`; dort erscheinen vorerst keine Gegner/Bosse. Nach Runde 20 muss der eigene grüne Siegesbildschirm erscheinen, ohne Runde 21. **Erneut spielen** beginnt bei Runde 1.
7. Mehrere Skins/Welten, kleine und maximierte Fenster, eigene DPI-Einstellung und Menünavigation per Maus/Tastatur prüfen. Danach klassische Highscores erneut öffnen: Roguelike hat keine Einträge erzeugt. Tatsächliche Person, Datum, Gerät und Ergebnisse im Journal ergänzen.

Automatisierte Übergänge verwenden künstlich vorgegebene Deltas und sind kein menschlich gespielter 12:20-Minuten-Durchlauf. Ausgeführte Tests, Fehler und Grenzen stehen in [TESTING.md](TESTING.md); die neue Gegner-/Balancingbeurteilung bleibt ENEMY-04 in der [TODO](../TODO.md).
