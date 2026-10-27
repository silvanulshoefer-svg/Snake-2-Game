# Gegner – aktueller Stand 27.10.2026

Roguelike enthält Gegner in Runden 1–9 und 11. Runden 10/20 bleiben ohne implementierten Boss, 12–19 ohne Gegner. Das Brett bleibt 24×20 Zellen; Zeiten und Guthabenregeln stehen in [ROGUELIKE.md](ROGUELIKE.md). Die temporäre Startrundenauswahl bleibt zum Testen verfügbar. Klassisches Snake verwendet keine Gegner oder Steuerungseffekte.

Allgemeine Nutzerfreigabe des aktuellen Stands am 27.10.2026 durch «commit push and merge» gemäss AGENTS (ADV-03, REWORK-04, SPIDER-02). Die folgende manuelle Checkliste bleibt eine Anleitung; einzelne Methoden, Geräte und Dauer wurden nicht mitgeteilt und gelten nicht als nachgewiesen.

## Typen, Rastergrössen und Ablauf

| Runde | Gegner | Körper | Mechanik |
|---|---|---|---|
| 1 | Stachelmine | 2×2 | Alle vier Felder erhalten 1,1 s Spawnwarnung, sind danach 2,1 s tödlich. 0,35 s Pause vor neuer Standortwarnung. |
| 2 | Wanderkäfer | 2×2 | Ein angekündigter Schritt alle ca. 0,267 s, doppelt so schnell wie vorher. Kurve nach drei gelungenen Schritten; Randumkehr und vollständige Zielprüfung. |
| 3 | Verfolger | 4 lang, 2 breit | Horizontal 4×2, vertikal 2×4. Kopf, segmentierter Körper und Ende als eigene längliche Weltmotive. Ein angekündigter Schritt alle ca. 0,567 s, weiterhin vorausschauende Verfolgung. |
| 4 | Zeitbombe | 2×2 | Drei Sekunden Countdown; Körper plus ein umlaufender Feldrand bilden im Inneren eine vollständig markierte 4×4-Fläche mit 16 Feldern. Genau diese Fläche explodiert 0,7 s; vorher ungefährlich. |
| 5 | Apfeldieb | 1×1 | Ein Schritt alle 0,25 s, doppelt so schnell wie vorher. Bleibt harmlos; Diebstahl ersetzt nur Nahrung, ohne Guthaben/Punkte/Wachstum abzuziehen. |
| 6 | Frostgeist | 1×1 | Schnelle angekündigte Schritte alle 0,32 s, Eisfelder 0,25 s vorgewarnt und 3,2 s aktiv. Frost wirkt 1,6 s und verzögert Richtungen, nicht das Bewegungstempo. |
| 7 | Laserwächter | je 1×1 | Ganze Reihe/Spalte: 1 s Pause, 1,15 s Warnung, 0,5 s Laser; Achse wechselt. Nach 20 aktiven Rundensekunden kommt ein zweiter unabhängiger Wächter mit eigener Spawnwarnung hinzu. |
| 8 | Teleportgeist | 3×3 | 0,85 s Aufenthalt, dann 0,9 s Warnung aller neun Zielfelder. Ganze Fläche vor Ankunft erneut geprüft; unsichere Ziele verfallen. Tempo sonst erhalten. |
| 9 | Netzspinne | 2×2 | Alle 0,30 s ein angekündigter Schritt. Hinterlässt zusammenhängende Netzflächen nach je zwei Schritten: 0,28 s Warnung, 4 s aktiv, höchstens 32 Zellen. Aktiver Kopfkontakt stoppt die ganze Schlange 0,75 s; danach 0,5 s Immunität. |
| 11 | Giftpilz | je 1×1 | Drei nacheinander angekündigte Manhattan-Ringe mit Radien 1–3, je 0,9 s Warnung/0,45 s Abstand. Aktive Wolken je 4,4 s. Ab 20 aktiven Sekunden ein zweiter unabhängiger Pilz. |

Alle Körper ausser Apfeldieb und Bombe sind nach der Spawnwarnung tödlich. Die Bombe verletzt ausschliesslich während ihrer Explosion. Gelbe hohle Rastermarkierungen sind Vorwarnungen; rot gerahmte Flächen sind tödlich. Frost und Netze selbst verursachen keinen direkten Tod. Dekorative Details begründen keine zusätzlichen Trefferzellen.

## Ganze Körper, Bewegung und Rand

`cell` ist die obere linke Rasterzelle. `body_cells_at(anchor, heading)` liefert die tatsächlichen belegten Felder; `body_cells`, `next_body_cells`, `heading`, `next_heading` und `footprint_size` stehen im Snapshot. Spawn, Reservierungen, Kollision und angekündigte Bewegung lesen dieselben Körperflächen. Der Verfolger dreht erst beim tatsächlichen angekündigten Schritt; bei blockierter oder nicht vollständig passender neuer Fläche wartet er. Kein Körper darf teilweise ausserhalb des Bretts stehen.

Die Bombe warnt von Anfang an ihre gesamte spätere Fläche. Am Rand wird nur die überstehende Explosion abgeschnitten, niemals der 2×2-Körper. Dadurch bleiben beispielsweise an einer Ecke neun gültige Explosionsfelder; es gibt keine unsichtbaren Treffer ausserhalb des Bretts. Warnung und aktive Fläche sind stets gleich.

Neue Körper und Teleportziele müssen vollständig frei von Schlange, Nahrung und fremden Reservierungen sein. Mindestabstand vier Manhattan-Zellen zum Kopf und drei vorausliegende Felder gelten für die gesamte Spawnfläche. Warnungen werden vor Aktivierung erneut geprüft; fehlt Platz, wartet der Gegner. Neue mobile Frost-/Spinnenziele blockieren im normalen Spiel weiterhin keine drei Vorausfelder. Während eines Netzstopps darf die Spinne einen bereits angekündigten vollen Schritt in den ruhenden Kopf oder Körper ausführen; alle vier Spinnenzellen bleiben tödlich.

Die begrenzte Sicherheitsprüfung neuer Angriffe berücksichtigt sechs mögliche Snake-Schritte, bereits vorgemerkte Turns, beweglichen Schwanz, mögliches Wachstum und aktive fremde Gefahren. Laser/Giftringe ohne sicheren Weg warten bis zu dreimal je 0,4 s und werden andernfalls ausgelassen. Dies ist keine Garantie für jede spätere Eingabe oder die ganze Runde.

## Frost: verzögerte Richtungsänderungen

Das frühere erhöhte Snake-Tempo ist vollständig entfernt. Einfach/Normal/Schwer bleiben auch bei Frost 0,18/0,12/0,075 s pro Raster-Schritt. `FROST_TURN_DELAY_SECONDS = 0.30` ist die Mindestwartezeit je akzeptiertem Richtungswunsch; angewendet wird er beim ersten nachfolgenden fälligen Raster-Schritt.

Die einzige Richtungsqueue bleibt die vorhandene FIFO mit höchstens drei Turns. Die zentrale Verwaltung speichert parallel nur deren verbleibende Wartezeiten. Jeder neue Frost-Turn bekommt seine eigene Frist; auch schon beim Eintritt vorgemerkte Turns werden verzögert. So lässt sich der Effekt nicht durch Vorpuffern umgehen. Ablehnung von 180-Grad-Wenden/Duplikaten und Queuekapazität bleiben beim Regelmodell. Richtungen gehen weder verloren noch werden sie doppelt ausgeführt.

Ein laufender Froststatus stapelt oder verlängert sich durch weitere Felder nicht. Nach Ablauf werden die Wartezeiten auf null gesetzt, die noch gültigen Richtungen bleiben in der FIFO und laufen wieder normal. Pause leert wie bisher die Queue, hält aber den Status an. Frostfelder verblassen vor ihrem Ende.

## Netze: kurzer Bewegungsstopp und Immunität

Der Auftrag zur Netzspinne ersetzt die frühere Abbiegesperre vollständig. Jeder neue Kopfkontakt mit einer aktiven Netzzelle hält die **gesamte Schlange für 0,75 s** an (`WEB_STOP_SECONDS`): kein Vorwärtsschritt, kein Richtungswechsel. Spinne, andere Gegner und Rundentimer laufen weiter. Beim Pausieren stehen auch Netzstopp und Immunität still.

Beim Eintritt werden vorgemerkte Turns und ihre Frost-Wartezeiten gelöscht. Während des Stillstands eingegebene Richtungen werden verworfen; danach werden nur frische Eingaben angenommen. Es werden keine Bewegungsintervalle angesammelt oder beim Loslaufen nachgeholt. Die Darstellung übernimmt beim Netzeintritt die tatsächlichen Rasterpositionen und friert sie ein, damit der Kopf sichtbar auf dem Netz steht und keine alte Interpolation beim Weiterlaufen zurückspringt.

Während eines Stopps wird kein weiterer Stopp ausgelöst. Nach Ablauf beginnt **0,5 s Immunität** (`WEB_IMMUNITY_SECONDS`). Auch ein während der Immunität betretenes Nachbarnetz hält nicht erneut fest. Dieselbe Zelle löst nach Ende der Immunität ohne neues Betreten keinen weiteren Stopp aus; ein später neu betretenes aktives Netz kann wieder wirken. So kann die Schlange die zusammenhängende Netzfläche verlassen. Stopp und Immunität zählen aktive Echtzeit, auch wenn ein langer Frame die Gegner-/Bewegungssimulation begrenzt. Frost bleibt separat unverändert.

Die 2×2-Spinne bleibt beweglich und gefährlich. Während die Schlange festklebt, darf sie in eine vorher angekündigte 2×2-Zielfläche laufen, auch wenn diese irgendein ruhendes Schlangensegment berührt. Das verwendet die normale Todesanimation und beendet den Run. Ohne Netzstopp bleiben die vorhandenen Bewegungssicherheitsprüfungen erhalten; Spawns müssen weiterhin frei sein.

Nach je zwei gelungenen Schritten erzeugt die Spinne im freien Bereich hinter ihrem Körper einen zusammenhängenden 2×2-Netzfleck. An Rändern oder bei Belegung wird die grösste freie zusammenhängende Teilfläche verwendet. Vorwarnung 0,28 s, aktive Lebensdauer 4 s, höchstens 32 Zellen. Wiederholtes Überlaufen verlängert alte Felder nicht. Deutliche radiale Fäden, Ringe und Verbindungen zu Nachbarzellen unterscheiden die Netze vom Brettgitter; Warnungen sind goldfarben und auslaufende Netze verblassen. Sechs neue Spinnenformen sind an die grössere Fläche angepasst, gleichmässig skaliert und mit Details für Beine/Körper versehen.

[Native Übersicht der sechs Spinnen und Netzflächen](../docs/enemies/spider-stop-overview.png). Die vorangegangenen Abbiegesperren und ihre damaligen Korrekturen bleiben im Journal und historischen Testnachweisen dokumentiert. Allgemeine menschliche Freigabe: SPIDER-02; Grenzen siehe oben.

## Zwei unabhängige Gegner nach 20 Sekunden

Der Director verwaltet `actors`; `enemy` bezeichnet weiterhin die erste Instanz für vorhandene Integrationen. In Runde 7/11 entsteht ab `SECOND_ACTOR_AFTER_SECONDS = 20.0` genau eine zweite Instanz. Beide erhalten eigene Phasen, Angriffszeiten und Effektlisten. Die Schwelle verwendet die echte aktive Rundenzeit, auch wenn ein langer Frame die Bewegungssimulation begrenzt. Ein neuer Gegner bekommt seine volle Spawnwarnung; ohne sicheren Spawnplatz wartet er.

Giftwolken beider Pilze dürfen sich überschneiden. Jede Quelle verwaltet ihre eigenen Lebensdauern; eine Zelle bleibt gefährlich, solange mindestens eine aktive Quelle sie belegt. Die Gesamtgefahr ist die Vereinigung der Felder, nicht eine einzelne überschreibbare Wolkenliste. Reservierungen verhindern Spawns aufeinander; die Fluchtprüfung sieht bereits aktive fremde Angriffe.

Pause stoppt Rundenzeit, sämtliche Gegnerphasen, Effekte und Snapshotanimationen. Abschluss, Tod, Neustart, Hauptmenü und Moduswechsel löschen alle Instanzen, Warnungen, Wolken und Steuerungseffekte. Bossrunden und bisher unbesetzte spätere Runden bleiben unverändert.

## Weltabhängige Darstellung

Alle zehn Typen behalten sechs Weltvarianten: Cyber Neon, Dschungel, Weltraum, Retro Pixel, Vulkan und Unterwasser. Die vergrösserten Formen passen gleichmässig in ihre gesamte Körperfläche; der Verfolger erhält sechs neu aufgebaute längliche Kreaturen/Maschinen mit Kopf, Körper und Ende. Es werden keine quadratischen Sprites nur in die Länge gezogen. Mechanik und Rasterflächen sind in jeder Welt identisch; Hintergrundassets und Snake-Skins bleiben erhalten.

[Neue native Übersicht der 30 vergrösserten Varianten](../docs/enemies/rebalance-overview.png). Die früheren Übersichten dokumentieren historische kleinere Körper und sind keine aktuellen Grössennachweise. Neue Zeichnungen entstehen als eigener prozeduraler Code, ohne externe Sprites oder neue Bibliotheken.

## Zentrale Parameter und Dateien

`enemy_balance.gd` enthält die Zuordnung Runde→Typ, `SPAWN_*`, `SAFE_*`, alle `*_STEP_SECONDS`, `*_WARNING_SECONDS`, `*_ACTIVE_SECONDS`, Feldlebensdauern/-zahlen, `FROST_TURN_DELAY_SECONDS`, `FROST_STATUS_SECONDS`, `WEB_STOP_SECONDS`, `WEB_IMMUNITY_SECONDS`, `SECOND_ACTOR_AFTER_SECONDS` und `BOMB_BLAST_MARGIN`. Körpergrössen werden je Typ als `body_size` festgelegt; `body_cells_at` berechnet sie richtungsabhängig.

`enemy_base.gd` enthält Körper-/Spawn-/Bewegungsgeometrie, `advanced_enemy_base.gd` endliche Effektfelder und Fluchtsuche; einzelne Typdateien enthalten das Verhalten. `enemy_director.gd` führt die Instanzen und ihre gemeinsame Rasterbelegung zusammen. `scripts/roguelike/control_effects.gd` verwaltet Frost/Netze und die Wartezeiten der bestehenden FIFO. `game_controller.gd` verbindet alles chronologisch mit dem Rundentimer und dem Regelmodell. `enemy_view.gd` zeichnet reine Snapshots ohne eigene Angriffstimer oder Physik; alle Animationen verwenden Snapshotzeit.

## Manuelle Prüfung (REWORK-04, Netzspinne zusätzlich SPIDER-02)

1. Über die temporäre Testhilfe Runde 1–5 einzeln starten: ganze 2×2-Mine, schneller 2×2-Käfer, Verfolgerkopf/-körper/-ende in allen Richtungen und vollständig angekündigte 4×4-Bombe erkennen. Einzelne Körperzellen und Bombenrand-/Eckfälle gezielt berühren. Dieb bleibt harmlos und zieht kein Guthaben ab.
2. Runde 6 mit Einfach/Normal/Schwer: Frost betreten, schnell mehrere legale Turns drücken. Richtungen müssen spürbar verspätet in FIFO-Reihenfolge eintreten; das Grundtempo bleibt gleich. Vor Eintritt gepufferte Turns dürfen Frost nicht umgehen. Ablauf, Pause und Neustart prüfen.
3. Runde 9: 2×2-Spinne und zusammenhängende Netze in allen Welten erkennen. Aktives Netz betreten: ganze Schlange 0,75 s unverändert, während Spinne und Countdown weiterlaufen. Tasten während Stopp verwerfen, danach automatisch weiterfahren und 0,5 s Immunität zum Verlassen prüfen. Pause mitten im Stopp und in der Immunität testen. Spinne in ein ruhendes Körpersegment laufen lassen: bekannte Todesanimation und Game Over; Neustart ohne alte Netz-/Statusreste.
4. Runde 7/11 echt bis Sekunde 20 spielen, vorher pausieren und fortsetzen. Zweite Figur mit voller Warnung, beide Angriffszyklen und überlappende Giftfelder beobachten. Bei Abschluss/Tod darf kein Rest bleiben.
5. Alle sechs Welten, verschiedene Skins, längere Schlangen, kleine/maximierte Fenster und eigene DPI prüfen. Danach klassisches Snake mit Turn-Queue, Nahrung und Highscores vergleichen. Tatsächliche Personen/Methoden/Geräte und Ergebnisse im Journal festhalten.

Automatische Tests, native Bilder, Fehler und tatsächliche Grenzen stehen in [TESTING.md](TESTING.md). Standbilder und beschleunigte Zustandsprüfungen sind keine menschliche Echtzeit-/Fairnessabnahme.
