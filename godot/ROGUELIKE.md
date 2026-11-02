# Roguelike-Grundsystem – 26.10.2026

**Shopgrundlage vom30.10.2026:** Runden1–19 führen jetzt zum pausierten Power-up-Shop, Wurm10 nach seiner vorhandenen harmlosen Abschlussanimation. Drei feste Angebotsplätze, vorhandenes Wallet und Runbesitzverwaltung vorbereitet; Produktionspool leer, keine konkreten Spielwirkungen. Nach20 bleibt der Sieg, Classic unverändert. Architektur/Bedienung und spätere Erweiterung: [SHOP.md](SHOP.md).

**Darstellung vom 27.10.2026:** HUD-Karten stehen je nach Fensterformat oben oder seitlich; Brett und sechs Themenränder passen sich ohne Rasterverzerrung an. Neue Gegneranimationen und gespeicherte Anzeigeoptionen/F11 ändern keine der hier beschriebenen Regeln. Details: [GRAPHICS.md](GRAPHICS.md).

Der Modus ergänzt das klassische Snake um **20 aufeinanderfolgende Überlebensrunden**. Er nutzt dieselben Snake-Grundregeln,24×20 Zellen, Skins, Hintergründe und Animationen. Alle normalen Runden1–9 und11–19 enthalten je einen eigenen Gegnertyp; Frost verzögert Richtungswechsel, Netze halten die ganze Schlange kurz an und gewähren danach Immunität. Gegner und Rundentimer laufen während des Netzstopps weiter. In Runde7/11 kommt nach20 aktiven Sekunden ein zweiter unabhängiger Wächter beziehungsweise Pilz hinzu. Ab12: Elektrokäfer, Projektiljäger, Rammbock, apfelfressende Schatten-Schlange und Illusionist mit längenverkürzenden falschen Äpfeln.17–19: Brandstifter mit Feuerflächen, versetzbarer Gravitationskern mit zonengebundenem Tempoeffekt und Beschwörer mit endlichen kleinen Verfolgern; siehe [ENEMIES.md](ENEMIES.md). Runde10 enthält den Maschinenwurm, Runde20 die Chaos-Hydra. Shopoberfläche und Kaufverwaltung sind vorbereitet; konkrete Power-ups/Wirkungen und neue Maps sind nicht implementiert. Die klassische Rangliste bleibt unverändert und nimmt keine Roguelike-Ergebnisse auf.

**Maschinenwurm:** Vor Runde10 läuft ein überspringbares2,4s-Intro; erst danach beginnen volle60s. Enter/Leertaste überspringt, P/Esc pausiert auch das Intro. Bossname, Phase und eine zeitabhängig leerende Überlebensanzeige ergänzen das HUD. Aufbau, Laser-/Überlastungsphasen, Parameter und manuelle Abnahme: [BOSS.md](BOSS.md).

**Chaos-Hydra:** Vor Runde20 läuft ein überspringbares3-s-Intro, danach ebenfalls volle60s. Drei Köpfe koordinieren Flächen, feste Projektilsalven und endliche Kreaturen/Blockfelder; die drei Phasen liegen bei40/20s Rest. Bei00:00 sofortiges Cleanup, dann pausierbare1,2-s-Auflösung und besonderer Sieg mit Gesamtsammlung/Guthaben, Replay/Hauptmenü und keiner21. Aufbau/Parameter: [HYDRA.md](HYDRA.md).

Zur Moduswahl das grosse SNAKE-Banner im Hauptmenü anklicken oder per Tastatur aktivieren. Die markierte Auswahl führt zurück ins Hauptmenü; **Spielen** verwendet den dort sichtbaren Modus. `selected_mode` ist von `mode` des laufenden Spiels getrennt und wird in der bestehenden `appearance.cfg` als `[game] mode` gespeichert. Diese Auswahl speichert keinen laufenden Durchlauf und kein Guthaben. Alte Dateien ohne den Schlüssel bleiben beim Laden unverändert und verwenden Klassisch.

## Extrem: gesparte Äpfel als zusätzliche Startsegmente

Extrem übernimmt weiterhin Schwer für die Spielerschlange und verwendet dieselben schnelleren/grösseren Gegnerprofile; [Details](ENEMIES.md#extrem--02112026). Der Folgeauftrag vom 02.11.2026 entfernt die bisherige guthabenabhängige Bonuszeit vollständig. Die unten stehenden regulären Rundenzeiten gelten auf allen Schwierigkeiten, auch bei den Bossen.

Beim Rundenstart wird die bisherige frische Basislänge drei um das dann verbleibende Apfelguthaben verlängert. Shopkäufe verringern die Vorschau und damit die nächste Startlänge; die Berechnung selbst verbraucht kein Guthaben. Keine Aufsummierung alter Zusatzsegmente. Normales Wachstum innerhalb einer Runde bleibt erhalten, der bisherige Körperreset zwischen Runden bleibt Grundlage. Nur die tatsächliche Brettkapazität begrenzt die Startlänge (24×20 = 480, maximal 477 zusätzliche). Eine zusammenhängende Rasterformation stellt eindeutige gültige Zellen und einen legalen ersten Schritt sicher, bei voller Belegung durch Freigabe der Schwanzzelle.

Sandbox: separater endlicher Testwert, ohne gesetzten Wert keine Zusatzsegmente trotz unbegrenzter Käufe. Wertänderung wirkt erst beim nächsten Runden-/Neustart; Timerreset allein verlängert die Schlange nicht. Bedienung: [README](../README.md#neue-schwierigkeit-extrem). Nachweise und Grenzen: [TESTING.md](TESTING.md#extrem-startlänge-statt-bonuszeit--02112026--xlg-01-bis-xlg-03).

## Temporäre Startrundenauswahl

Zum Testen gibt es im Hauptmenü **Teststart: Runde wählen**. Der Dialog bietet alle 20 Runden mit der jeweiligen Dauer und startet unabhängig vom normalen ausgewählten Modus einen frischen Roguelike-Test. Schlange, Queue, Gegner, Statuswerte und Guthaben werden zurückgesetzt; übersprungene Runden bringen keine Äpfel oder Belohnungen. Abbrechen startet nichts. Die Auswahl gilt nur für diesen Start, schreibt keine Einstellungsdatei und keine klassischen Highscores. Danach gelten normale Übergänge und Sieg nach 20; Neustart beginnt regulär wieder bei 1.

Die gesamte Hilfe liegt in `scripts/dev/round_test_tools.gd`. **Sofort ausschalten:** dort `const ENABLED: bool = false` setzen. Button und Testaktionen sind dann deaktiviert. Die zugehörige Testsuite überspringt sich bei deaktivierter Hilfe.

**Später vollständig entfernen:**

1. Die mit `ROUND_TEST_TOOLS` markierten Preloads und Aufrufe in `scripts/game_controller.gd` und `scripts/ui/snake_menus.gd` entfernen.
2. `scripts/dev/round_test_tools.gd` und `.gd.uid` löschen.
3. `tests/test_round_tools.gd` und `.gd.uid` sowie dessen Registrierung/`await`-Zuordnung in `tests/run_tests.gd` entfernen. Die markierten Testbutton-Ausnahmen in `tests/test_app.gd` und `tests/test_mode_selection.gd` ebenfalls entfernen.
4. Diese Bedienhinweise/README aktualisieren, TODO/JOURNAL ergänzen und die verbleibende Suite inklusive `test_quit.gd` prüfen. Historische Nachweise erhalten.

Es wurden keine temporären Felder, Methoden oder Speicherformate in RoundManager, RoundSchedule oder Wallet ergänzt. Nur die Hilfsdatei verwendet den vorhandenen internen Rundenstart; nach Entfernen der markierten Anbindungen bleibt der normale Startpfad bestehen.

## Rundenplan

| Runde | Sekunden | Besonderheit |
|---|---:|---|
| 1–5 | 20 | Je ein eigener Gegner |
| 6–9 | 40 | Frostgeist, Laserwächter, Teleportgeist, Netzspinne |
| 10 | 60 | Maschinenwurm; zusätzliches Intro vor dem Timer |
| 11 | 40 | Giftpilz |
| 12–16 | 40 | Elektrokäfer, Projektiljäger, Rammbock, Schatten-Schlange, Illusionist |
| 17–19 | 40 | Brandstifter, Gravitationskern, Beschwörer |
| 20 | 60 | Chaos-Hydra; Intro vor Timer, danach Auflösung und finaler Sieg |

`scripts/roguelike/round_schedule.gd` ist die zentrale Rundenkonfiguration: `ROUND_COUNT`, `ROUND_DURATIONS`, `BOSS_ROUNDS`, `duration_for`, `is_boss_round`, `round_data`. Runde10/20 verwenden zusätzlich die festen60s/Phasengrenzen aus `scripts/enemies/boss_balance.gd` beziehungsweise `hydra_balance.gd`; spätere Daueränderungen müssten dort konsistent erfolgen. Der gesamte Plan umfasst **740 Sekunden / 12:20 Minuten reine Spielzeit**; Boss-Intros, Pausen und Abschlussbildschirme kommen hinzu. Die früheren Zeiten30/60/90s wurden mit dem Gegnerauftrag ausdrücklich ersetzt.

## Zustände und Zuständigkeiten

`scripts/roguelike/round_manager.gd` verwaltet Rundennummer, Timer, Rundenäpfel und abgeschlossene Runden. Der `RefCounted`-Manager kennt weder Godot-Menüs noch Snake-Objekte oder SQLite. Seine Zustände sind `IDLE`, `RUNNING`, `PAUSED`, `ROUND_COMPLETE`, `GAME_OVER`, `VICTORY`. Er gibt über `snapshot()` Daten für die Oberfläche aus. Der bestehende Controller verbindet diese Zustände mit dem Spiel.

```mermaid
flowchart TD
    A[Neuer Durchlauf: Runde 1] --> B[Runde läuft]
    B -->|ESC / P / Fokusverlust| C[Pause]
    C -->|Fortsetzen| B
    B -->|Kollision| D[Game Over nach Todesanimation]
    B -->|Zeit abgelaufen, Runde 1–19| E[Power-up-Shop: kein Timer]
    E -->|Nächste Runde nach Schliessanimation| F[Schlange und Rundenwerte zurücksetzen]
    F --> B
    B -->|Zeit abgelaufen, Runde 20| G[Sieg]
    C -->|Neuer Durchlauf| A
    D -->|Neuer Durchlauf| A
    G -->|Erneut spielen| A
```

Nur `ROUND_COMPLETE` erlaubt `start_next_round()`. Der Controller zeigt dafür den Shop und startet erst nach dessen0,14s-Schliessanimation weiter; Session- und Screenguards verwerfen alte Callbacks. Nach Wurm10 bleibt zuerst `boss_finish` mit unveränderter Dauer und pausierbarer harmloser Grafik erhalten. Während Spiel, Pause, Tod oder Sieg bleiben veraltete Next-Aktionen wirkungslos. Wiederholte Abschlüsse verändern Zähler/Guthaben nicht erneut. Nach Runde 20 liefert Next immer false. Hauptmenü bricht den Run ab und leert seinen Zustand; klassisches Spielen bleibt direkt startbar.

## Timer und Grenzfälle

Der Controller übergibt dem Manager die tatsächliche gültige Frame-Zeit. `advance_time(delta)` summiert sie ohne Begrenzung auf einen Bewegungsschritt; kompensierte Addition verringert Rundungsdrift. Pause, Rundenabschluss, Game Over und Sieg nehmen keine Zeit mehr an. Ungültige, negative oder nicht endliche Deltas werden ignoriert. Der Countdown wird auf volle Sekunden **aufgerundet**, damit `00:00` erst bei abgeschlossenem Timer erscheint. Restwerte von höchstens einer Nanosekunde werden auf null gesetzt, um reproduzierte Gleitkomma-Reste nach geteilten Zeitschritten zu beseitigen; grössere echte Restzeiten bleiben aktiv.

Bewegung und Countdown sind getrennt: Die bisherige Grenze von höchstens einem Snake-Schritt pro Frame bleibt erhalten, während der Timer das vollständige Delta zählt. Der Controller vergleicht den ersten fälligen Schritt zeitlich mit der Deadline. Liegt eine Kollision davor, endet der Run sofort und die Todesanimation läuft bei gestopptem Timer. Ein Schritt exakt bei Ablauf wird nicht mehr ausgeführt; der Rundenabschluss hat Vorrang.

Gegner verwenden dieselbe begrenzte aktive Simulationszeit wie die Snake-Bewegung. Ein langer Frame darf keine komplette Vorwarnung und mehrere Angriffe unsichtbar überspringen. Der Rundentimer verbraucht trotzdem die volle reale Frame-Zeit. Gegneraktionen vor einem Snake-Schritt sowie Kontakte nach dem Schritt verwenden dieselben ganzen Zellen. Pause enthält keine Gegnerticks; Rundenabschluss und Tod räumen Director und Ansicht auf. Einzelheiten und bewusstes Verhalten bei sehr niedriger Bildrate: [ENEMIES.md](ENEMIES.md).

Im aktiven Gravitationsfeld gilt für den Kopf ein einzelner Faktor1,45. Die Basisintervalle von Einfach/Normal/Schwer bleiben unverändert; das effektive Bewegungsintervall ist Basis/Faktor. Eintritt, Austritt und Feldablauf erhalten elapsed/Intervall, also denselben sichtbaren Fortschritt entlang der laufenden Rasterkante. Die bestehende FIFO wird weder geleert noch dupliziert. Das Limit eines Snake-Schritts je Frame bleibt bestehen; ein Tempowechsel darf keine mehreren künftigen Schritte ansammeln. Beschwörungshäufigkeit und Mengenlimit richten sich nach voller aktiver Rundenzeit, auch wenn die Angriffs-/Bewegungssimulation bei einem langen Frame begrenzt bleibt. Neue Beschwörungen behalten ihre vollständige Warnung.

Falls alle 480 Zellen vorzeitig gefüllt sind, bleibt das klassische Regelmodell bei `WON`. Der Roguelike-Timer läuft trotzdem weiter, ohne weitere Bewegung; dies ist noch kein Roguelike-Sieg. Die Grafik zeigt alle endgültigen Zellzentren. Pause/Fortsetzen funktioniert auch in diesem Fall. Erst der Ablauf entscheidet über Abschluss beziehungsweise Sieg nach Runde 20.

## Äpfel, Guthaben und Rücksetzung

`scripts/roguelike/apple_wallet.gd` trennt `total_collected` und `balance`. Aktuell erhöht jeder echte Apfel beide Werte um eins. Der Controller meldet die Sammlung ausschliesslich nach einer tatsächlichen Score-Erhöhung des unveränderten Snake-Schritts. Grafik, UI-Refresh oder erneute Darstellung desselben Zustands zählen keinen Apfel. Der Rundenmanager führt `round_apples` separat.

Shopkäufe verwenden `try_spend()` desselben Wallets; nur `balance` wird vermindert, `total_collected` bleibt erhalten. Shopdefinitionen/-zustände sind von den Snake-Regeln getrennt. Beim Rundenwechsel bleibt dasselbe Wallet-Objekt erhalten; nur `round_apples` und Timer werden neu initialisiert. Der Controller ruft `rules.start_round()` auf und setzt dadurch ursprüngliche Startposition, drei Segmente, Richtung rechts, Score null, freie neue Nahrung und leere Turn-Queue zurück. BoardView/Feedback werden mit ihren bestehenden Reset-Methoden bereinigt; alte Todestweens können keine neue Runde beenden.

Der Apfeldieb meldet Diebstahl als separates Ereignis; nur die Nahrung wird auf ein freies, nicht reserviertes Feld versetzt. Score, Länge und Wallet bleiben gleich. Die Schatten-Schlange verwendet denselben Ereignisweg, wächst dabei ausschliesslich selbst. Ihr nächster geplanter Kopf reserviert das Ziel nicht vorzeitig, damit sie den Apfel tatsächlich erreichen kann. Alle aktuellen Körpersegmente bleiben belegt.

Falsche Illusionistenäpfel erscheinen getrennt auf freien Feldern mit Abstand zum Kopf und einer violetten Aura. Ausschliesslich Kopfkontakt verbraucht einen Fake und entfernt bis zu drei eigene Schwanzsegmente; die ursprüngliche Mindestlänge drei bleibt erhalten. Score, Rundenzähler, Guthaben und akzeptierte Richtungen bleiben gleich. Ein Fake an der Mindestlänge wird trotzdem einmalig verbraucht. Die Darstellung entfernt die betroffenen Schwanzsegmente bei erhaltener Kopfinterpolation und bestehenden Fress-/Todesanimationen.

Neue echte Nahrung wird im Roguelike bei Bedarf von Gegner-/Warnfeldern, Projektilen und Fakes ferngehalten. Falls auf einem nahezu vollen Brett kein sicherer Platz frei ist, wird die Nahrung vorübergehend ausgesetzt und beim nächsten aktiven Tick erneut platziert; dies erzeugt keinen falschen Vollbrett-Sieg.

Seit dem Folgeauftrag vom02.11.2026 wird der letzte normale Shop inklusive Guthaben dauerhaft als Checkpoint gespeichert. Hauptmenü oder App-Ende erhalten ihn; Fortsetzen öffnet denselben Shop und wiederholt eine unterbrochene nächste Runde. Ein bestätigter neuer Run sowie endgültiger Tod/Sieg entfernen ihn. Sandbox und Classic schreiben diesen normalen Checkpoint nicht. Die bestehenden SQLite-Highscores und kosmetischen ConfigFiles werden nicht umgestellt. Format, Grenzen und Bedienung: [RUN_CHECKPOINTS.md](RUN_CHECKPOINTS.md). Roguelike-Game-Over/Sieg hat keine Namenseingabe oder Speichern-Aktion für die klassische Rangliste; auch ein veralteter Save-Aufruf wird abgewiesen.

## Oberfläche und spätere Erweiterung

Das HUD bleibt oberhalb des ursprünglichen Bretts: Runde, Zeit, Rundenäpfel und Guthaben. Die letzten zehn Sekunden werden farblich hervorgehoben. `SnakeMenus.update_round_hud` aktualisiert nur bestehende Labels; der Countdown baut keine Controls neu auf und verändert keinen Tastaturfokus. Rundenabschluss und Sieg halten die Snake-Darstellung an. Die Siegesdekoration zeichnet höchstens 18 kleine Punkte ohne zusätzliche Nodes oder wachsende Partikellisten.

Die gemeinsame Zeichen-Control `scripts/ui/apple_counter_icon.gd` zeichnet einen roten Apfel für Sammlung und eine goldene Apfelmünze für Guthaben. Die Icons sind jeweils 22 × 22 logische Pixel gross, fangen keine Eingaben ab und werden in HUD und Ergebnis-Statcards wiederverwendet. Es werden keine Emoji-Schriften, externen Bilder oder neuen Abhängigkeiten benötigt.

Der bisherige Abschlussgrenzpunkt öffnet jetzt den **Power-up-Shop**. Resource-Definitionen, feste gewichtete Angebote, Kauf-/Besitzverwaltung und `Wallet.try_spend()` sind vorbereitet; der Produktionspool ist leer. Konkrete Spielwirkungen bleiben einem späteren Auftrag vorbehalten. Aufbau und Erweiterung: [SHOP.md](SHOP.md). Zusätzliche Rundeneigenschaften können `RoundSchedule.round_data()` erweitern. Der EnemyDirector verwendet die explizite Typzuordnung aus EnemyBalance, einschliesslich Maschinenwurm in10 und Chaos-Hydra in20. Zusätzliche Fähigkeitstypen bleiben offen.

## Kurze manuelle Testanleitung

1. Spiel wie in der [README](../README.md) öffnen, über das SNAKE-Banner **Klassisch** auswählen und **Spielen** drücken. Einen Apfel fressen; Punkte, Wachstum, Pause und Highscores wie bisher prüfen. Ins Hauptmenü zurückkehren.
2. Über das Banner **Roguelike (20 Runden)** auswählen und **Spielen** drücken. Erwartet: Runde 1/20, `00:20`, Rundenäpfel/Guthaben null, Schlange mit drei Segmenten und angekündigte Stachelmine. Einen Apfel fressen: beide Zähler um eins, ein zusätzliches Segment; roter Apfel und goldene Apfelmünze unterscheiden die Werte.
3. Während des Countdowns **ESC oder P** drücken, einige Sekunden warten und fortsetzen. Zeit und Schlange müssen während Pause unverändert bleiben. **Neuer Durchlauf** in der Pause startet absichtlich wieder bei Runde 1 mit Guthaben null.
4. Runde 1 überleben und auf Warnfelder achten. Bei `00:00` müssen Bewegung, Timer und Gegner stoppen; Angriffe verschwinden. Auf dem Abschlussbildschirm einige Sekunden warten: keine automatische Fortsetzung. **Nächste Runde** wählen: Runde 2 mit `00:20`, Wanderkäfer, Länge drei und Rundenäpfeln null; bisheriges Guthaben erhalten.
5. In einer neuen Runde eine Wand oder den Körper treffen. Timer stoppt sofort; nach der Todesanimation erscheinen erreichte/abgeschlossene Runden und Gesamtäpfel. Kein Next-/Highscore-Speichern. **Neuer Durchlauf** setzt alles zurück.
6. Für die vollständige Langzeitabnahme alle20 Runden spielen. Ab Runde6 gilt `00:40` mit Gegnern in6–9 und11–19; Runde10 enthält den Maschinenwurm und Runde20 die Chaos-Hydra, beide mit Intro und `01:00`. Neue Mechaniken einzeln über die Testhilfe prüfen, besonders feste Geschoss-/Sturmrichtung, gegnerisches Wachstum, Verkürzung ohne Guthabenänderung, Feuerlinien, Tempowechsel, Kreaturen und die Bosschecklisten in BOSS.md/HYDRA.md. Nach Runde20 muss der besondere Siegesbildschirm nach der Kopfauflösung erscheinen, ohne Runde21. **Erneut spielen** beginnt bei Runde1.
7. Mehrere Skins/Welten, kleine und maximierte Fenster, eigene DPI-Einstellung und Menünavigation per Maus/Tastatur prüfen. Danach klassische Highscores erneut öffnen: Roguelike hat keine Einträge erzeugt. Tatsächliche Person, Datum, Gerät und Ergebnisse im Journal ergänzen.

Automatisierte Übergänge verwenden künstlich vorgegebene Deltas und sind kein menschlich gespielter 12:20-Minuten-Durchlauf. Ausgeführte Tests, Fehler und Grenzen stehen in [TESTING.md](TESTING.md); die neue Gegner-/Balancingbeurteilung für17–19 bleibt END-03 in der [TODO](../TODO.md).
