# Gegner – aktueller Stand 27.10.2026

**Balance03.11.2026:** Normale Bewegung zentral10 %, Bosskörper und Projektile5 % langsamer. Verfolger nun2×2 und diagonal, Extrem3×3. Frühere Schrittzeiten unten gelten vor diesem zentralen Faktor. Warnzeiten/Muster unverändert; [Details](SHOP_BALANCE.md). Die frühere4×2-Spawnfalle unten ist historisch und mit der Quadratgrundform entfallen.

**Schild-/Portalintegration (PU-01 bis PU-04,30.10.2026):** Tödliche Körper-/Angriffsflächen bleiben unverändert. Der Controller kann einen Treffer durch den gekauften Schild abfangen; ein Wandportal prüft das Ziel weiterhin auf diese Gefahren. Director und beide Boss-Ticks erhalten nur einen optionalen Schutzkontaktparameter, damit bereits abgefangener Kontakt nicht die restliche Gegner-/Bosszeit vorzeitig abbricht. Ohne Schild bleibt der Standardpfad erhalten; Phasen, Angriffe, Warnzeiten, KI und Balancewerte bleiben gleich. Details und Kollisionspriorität in [SHOP.md](SHOP.md), Nachweise in [TESTING.md](TESTING.md).

**Nutzerfreigabe28.10.2026:** Allgemeine Prüfung/Zufriedenheit mit beiden Bossen einschliesslich Wurmreparatur durch «commit push and merge» gemäss AGENTS bestätigt (BOSS-04/HYDRA-04/WORM-03, Veröffentlichung GIT-09). Keine konkreten Personen/Geräte/Dauer/Einzelmethoden mitgeteilt. Die nachfolgenden damaligen offenen Abnahmestände bleiben als Verlauf erhalten.

**Neues Präsentations-Redesign:** Alle 18 Typen/108 Weltformen besitzen individuelle pausierbare Animationen, endliche Spawn-/Verschwinde- und Kollisionsakzente. Mechaniken, Körperzellen, Warnzeiten und Parameter sind unverändert. Architektur und Animationstabelle: [GRAPHICS.md](GRAPHICS.md). Allgemeine Nutzerfreigabe durch «commit, push and merge» am27.10.2026 (ARC-05/GIT-08); konkrete manuelle Einzelmethoden wurden nicht mitgeteilt. Die nachfolgende historische Freigabe betrifft den vorherigen Stand.

**Bossaufträge vom 27.10.2026:** Runde10 enthält den Maschinenwurm mit sieben verbundenen3×3-Teilen, Intro, drei Phasen, Lasern/Gefahrenfeldern und sechs eigenen Designs; Details in [BOSS.md](BOSS.md). Runde20 ergänzt die Chaos-Hydra mit4×4-Kern, drei2×2-Köpfen, koordinierten Flächen/Projektilen/Beschwörungen und sechs eigenen Formen; Details in [HYDRA.md](HYDRA.md). Neue menschliche Beurteilungen bleiben BOSS-04/HYDRA-04 offen. Der anschliessende gezielte Reparaturauftrag behebt Wurmnavigation/Einschluss separat unter WORM-01/WORM-02; WORM-03 für eigene Spielprüfung offen. Frühere Freigaben gelten für die jeweils damaligen Stände.

Roguelike enthält Gegner in allen normalen Runden1–9 und11–19 sowie Bosse in10/20. Das Brett bleibt24×20 Zellen; Zeiten und Guthabenregeln stehen in [ROGUELIKE.md](ROGUELIKE.md). Die temporäre Startrundenauswahl bleibt zum Testen verfügbar. Klassisches Snake verwendet keine Gegner oder Steuerungseffekte.

Allgemeine Nutzerfreigabe des aktuellen Stands einschliesslich Runden 17–19 am 27.10.2026 durch «commit push and merge» gemäss AGENTS (END-03/GIT-07; vorher LATE-03/GIT-06, ADV-03, REWORK-04, SPIDER-02). Die folgende manuelle Checkliste bleibt eine Anleitung; einzelne Methoden, Geräte und Dauer wurden nicht mitgeteilt und gelten nicht als nachgewiesen.

## Typen, Rastergrössen und Ablauf

| Runde | Gegner | Körper | Mechanik |
|---|---|---|---|
| 1 | Stachelmine | 2×2 | Alle vier Felder erhalten 1,1 s Spawnwarnung, sind danach 2,1 s tödlich. 0,35 s Pause vor neuer Standortwarnung. |
| 2 | Wanderkäfer | 2×2 | Ein Schritt alle ca. 0,267 s, ohne visuelle Bewegungsvorschau. Kurve nach drei gelungenen Schritten; Randumkehr und vollständige interne Zielprüfung. |
| 3 | Verfolger | 2×2 | Acht Richtungen, volle Körperprüfung und keine blockierten diagonalen Ecken. Kardinal ca.0,630 s/Schritt, diagonal √2-mal so lange; keine Bewegungsvorschau. |
| 4 | Zeitbombe | 2×2 | Drei Sekunden Countdown; Körper plus ein umlaufender Feldrand bilden im Inneren eine vollständig markierte 4×4-Fläche mit 16 Feldern. Genau diese Fläche explodiert 0,7 s; vorher ungefährlich. |
| 5 | Apfeldieb | 1×1 | Ein Schritt alle 0,25 s, doppelt so schnell wie vorher. Bleibt harmlos; Diebstahl ersetzt nur Nahrung, ohne Guthaben/Punkte/Wachstum abzuziehen. |
| 6 | Frostgeist | 1×1 | Schritte alle0,32 s ohne Bewegungsvorschau, Eisfelder0,25 s gelb vorgewarnt und3,2 s aktiv. Frost wirkt1,6 s und verzögert Richtungen, nicht das Bewegungstempo. |
| 7 | Laserwächter | je 1×1 | Ganze Reihe/Spalte: 1 s Pause, 1,15 s Warnung, 0,5 s Laser; Achse wechselt. Nach 20 aktiven Rundensekunden kommt ein zweiter unabhängiger Wächter mit eigener Spawnwarnung hinzu. |
| 8 | Teleportgeist | 3×3 | 0,85 s Aufenthalt, dann 0,9 s Warnung aller neun Zielfelder. Ganze Fläche vor Ankunft erneut geprüft; unsichere Ziele verfallen. Tempo sonst erhalten. |
| 9 | Netzspinne | 2×2 | Alle0,30 s ein Schritt ohne Bewegungsvorschau. Hinterlässt zusammenhängende Netzflächen nach je zwei Schritten:0,28 s gelbe Warnung,4 s aktiv, höchstens32 Zellen. Aktiver Kopfkontakt stoppt die ganze Schlange0,75 s; danach0,5 s Immunität. |
| 10 | Maschinenwurm | sieben Teile je3×3 | 2,4s Intro, dann60s Überleben; Verfolgung, ab40s Rest angekündigte Laser, ab20s zusätzlich schnellere Bewegung und temporäre Gefahrenfelder. Details in BOSS.md. |
| 11 | Giftpilz | je 1×1 | Drei nacheinander angekündigte Manhattan-Ringe mit Radien 1–3, je 0,9 s Warnung/0,45 s Abstand. Aktive Wolken je 4,4 s. Ab 20 aktiven Sekunden ein zweiter unabhängiger Pilz. |
| 12 | Elektrokäfer | 2×2 | 0,22 s pro Schritt ohne Bewegungsvorschau; nach1,7 s Bewegung0,85 s gelbe6×6-Warnzone im Stillstand und0,45 s Entladung. Maximal36 Felder inklusive vier Körperfelder, an Rändern abgeschnitten. |
| 13 | Projektiljäger | 2×2 | 0,34 s pro Schritt; nach 1,1 s Bewegung 0,7 s Schusswarnung im Stillstand. Geschosse bewegen sich unabhängig alle 0,1 s eine Rasterzelle; höchstens fünf gleichzeitig. |
| 14 | Rammbock | 3 lang, 2 breit | 0,55 s Stillstand, 1 s vollständige Spur-/Rotationswarnung, bis neun Schritte alle 0,065 s in fester Richtung, 0,8 s Erholung. Horizontal 3×2, vertikal 2×3. |
| 15 | Schatten-Schlange | anfangs fünf Zellen | Eigener Kopf/Körper/Schwanz, normale Schwierigkeitsschrittzeit ×1,0. Sucht echte Äpfel, wächst und meldet Diebstahl; blockierte Züge warten. |
| 16 | Illusionist | 2×2 | Schritt alle0,65 s; alle1,7 s bis zwei freie falsche Äpfel, maximal sechs. Lebensdauer6,5 s; einmaliger Kopfkontakt entfernt den Fake und zieht einen Guthabenapfel ab, minimal0, bei unveränderter Länge/Punktzahl. |
| 17 | Brandstifter | 2×2 | Schritt 0,22 s, alle 1,3 s bis zwei neue zusammenhängende Feuergruppen. Linien 3–5 Zellen oder 2×2 Flächen,0,85 sWarnung/3,3 saktiv, maximal 48 Felder. |
| 18 | Gravitationskern | 3×3 | Stationärer Körper mit vorgewarntem Standortwechsel nach 6 s plus 1,1 sZielwarnung. Feldwarnung 0,9 s/aktiv 2,8 s, Intervall 4 s; Radius 3 ergibt im Inneren 40 Statusfelder. Aktiver Kopfkontakt beschleunigt einmalig×1,45. |
| 19 | Beschwörer | 2×2 | Bewegung 0,75 s. Beschwörungsintervall 2,8→1,25 s und Limit 2→6 bis Sekunde 32. Kreaturen je 1×1,0,9 sSpawnwarnung/8 sLebensdauer/0,55 sSchritt; eigene Verfolgung und Bewegungsvorschau. |
| 20 | Chaos-Hydra | Kern4×4, drei Köpfe je2×2 | 3s Intro, dann60s Überleben; Kopf1 Flächen, Kopf2 feste gezielte Projektile/Salven, Kopf3 endliche Kreaturen/Blockfelder. Phasen40/20s Rest mit maximal1/2/3 Kopfgruppen. Auflösung und finaler Sieg, keine21. Details in HYDRA.md. |

Alle Körper ausser Apfeldieb und Bombe sind nach der Spawnwarnung tödlich. Die Bombe verletzt ausschliesslich während ihrer Explosion. Bossintros, Rückzugs- und Abschlussdarstellungen sind ungefährlich; Hydra-Hälse rein dekorativ. Gelbe Rastermarkierungen warnen vor Spezialangriffen oder sicherem Erscheinen; rot gerahmte aktive Angriffsflächen sind tödlich. Normale Gegner-/Bosskörper, ihre nächsten Kollisionszellen und Bewegungsrichtungen bekommen keine Rasteroverlays mehr. Frost und Netze selbst verursachen keinen direkten Tod. Dekorative Details begründen keine zusätzlichen Trefferzellen.

## Extrem – 02.11.2026

Die obige Tabelle beschreibt die unveränderten bisherigen Schwierigkeiten. Nur bei `extreme` konfiguriert der Director vor dem Spawn ein instanzeigenes Profil aus `scripts/enemies/enemy_difficulty.gd`. Normale Bewegung hat Faktor 1,30, Projektile und Bossbewegung 1,20. Angriffscooldowns werden durch 1,15 geteilt; Warnphasen und aktive Gefahrenzeiten bleiben vollständig erhalten. Dadurch ist nicht der gesamte Angriffszustandszyklus exakt 15 % kürzer. Zeitlupe wird danach einmal auf die vorgesehenen Ziele angewandt, ohne die Rundenuhr zu verlangsamen. Stationäre Gegner erhalten keine künstliche Bewegung.

Die Grösse bleibt ganzzahlig und wird für Spawn, Reservierung, Bewegungsplanung, Fähigkeiten und Kollision aus demselben Modell gelesen:

| Bisheriger Körper | Extrem | Umsetzung |
|---|---|---|
| 1×1 | 2×1 | Ein zusätzliches Feld; gilt auch für beschworene Kreaturen |
| 2×2 | 3×2 | Ein zusätzliches Feld auf der Längsachse |
| 3×2 | 4×2 | Ausrichtung folgt dem vorhandenen Richtungsmodell |
| Verfolger2×2 | 3×3 | Neun Felder, starre kompakte Darstellung ohne Grösseninterpolation |
| 3×3 | 4×3 | Vollständige grössere Fläche, keine Teilfelder |
| Schatten-Schlange: fünf 1×1-Segmente | sechs 1×1-Segmente | Ein zusätzliches verbundenes Segment statt dickerer Einzelteile |
| Maschinenwurm: sieben 3×3-Teile | acht 3×3-Teile | 63→72 Felder, rund 14,3 % mehr; Navigation berücksichtigt alle acht |
| Hydra: 4×4-Kern und drei 2×2-Köpfe | 5×4-Kern, Köpfe unverändert | 28→32 Körperfelder, rund 14,3 % mehr |

Bei kleinen Körpern ist ein zusätzliches ganzes Feld deutlich mehr als 25 %; das ist die im Auftrag erlaubte Rasteralternative. Warnung und Gefahr lesen jeweils die tatsächliche Fläche. Die weltabhängige gefüllte Körperkontur deckt die vergrösserte Fläche ab, vorhandene innere Motive bleiben proportional. Wurm/Schatten nutzen echte zusätzliche Segmente; die Hydra erhält zusätzliche Kernplatten. Keine neue Warnung für gewöhnliche Bewegung. Ein nicht vollständig passender Körper wartet auf einen sicheren Spawn; insbesondere wird der achtteilige Wurm nicht durch eine dichte Schlange hindurch erzwungen.

Der Folgeauftrag vom 02.11.2026 ersetzt die frühere Bonuszeit durch eine guthabenabhängige Startlänge der Spielerschlange. Rundendauern, Bossphasen und sämtliche hier beschriebenen Gegnerwerte bleiben erhalten. Steuerung/Bestand der übrigen Schwierigkeiten und ursprüngliche Balancekonstanten bleiben erhalten. Nachweise und Grenzen: [TESTING.md](TESTING.md#schwierigkeit-extrem--02112026--ext-01-bis-ext-07).

## Ganze Körper, Bewegung und Rand

`cell` ist die obere linke Rasterzelle. `body_cells_at(anchor, heading)` liefert die tatsächlichen belegten Felder; `body_cells`, `next_body_cells`, `heading`, `next_heading` und `footprint_size` bleiben im Snapshot. Spawn, Reservierungen, Kollision und interne Bewegungsplanung lesen weiterhin dieselben Körperflächen. Nur die Präsentation unterdrückt nächste Positionen, normale Körperrahmen und Richtungsindikatoren; das beeinflusst keine KI- oder Kollisionsentscheidung. Der Verfolger dreht erst beim tatsächlichen Schritt; bei blockierter oder nicht vollständig passender neuer Fläche wartet er. Kein Körper darf teilweise ausserhalb des Bretts stehen. Die vorhandene flüssige Interpolation bleibt erhalten. Spezialangriffsbahnen wie der Rammbocksturm werden weiterhin vollständig gelb vorgewarnt.

**Verfolger-Startkorrektur (REPAIR-01,30.10.2026):** Der Startanker muss zusätzlich mindestens eine geometrisch passende vertikale Drehbewegung zulassen. Auf dem24×20-Brett entfällt dadurch die unterste horizontale Ankerreihe18: Dort passt zwar4×2, aber weder der gedrehte Schritt nach oben noch nach unten mit2×4. Aus den übrigen Startankern kann diese Falle durch die unveränderten Einzellenbewegungen nicht mehr erreicht werden. Das ändert keine Kollisionsfläche, Schrittzeit, Zielverfolgung oder Darstellung; Hindernisse werden weiterhin durch die bisherigen Sicherheits-/Bewegungsprüfungen behandelt.

Die Bombe warnt von Anfang an ihre gesamte spätere Fläche. Am Rand wird nur die überstehende Explosion abgeschnitten, niemals der 2×2-Körper. Dadurch bleiben beispielsweise an einer Ecke neun gültige Explosionsfelder; es gibt keine unsichtbaren Treffer ausserhalb des Bretts. Warnung und aktive Fläche sind stets gleich.

Neue Körper und Teleportziele müssen vollständig frei von Schlange, Nahrung und fremden Reservierungen sein. Mindestabstand vier Manhattan-Zellen zum Kopf und drei vorausliegende Felder gelten für die gesamte Spawnfläche. Warnungen werden vor Aktivierung erneut geprüft; fehlt Platz, wartet der Gegner. Neue mobile Frost-/Spinnenziele blockieren im normalen Spiel weiterhin keine drei Vorausfelder. Während eines Netzstopps darf die Spinne einen intern geplanten vollen Schritt in den ruhenden Kopf oder Körper ausführen; alle vier Spinnenzellen bleiben tödlich.

Die begrenzte Sicherheitsprüfung neuer Angriffe berücksichtigt sechs mögliche Snake-Schritte, bereits vorgemerkte Turns, beweglichen Schwanz, mögliches Wachstum und aktive fremde Gefahren. Laser/Giftringe ohne sicheren Weg warten bis zu dreimal je 0,4 s und werden andernfalls ausgelassen. Dies ist keine Garantie für jede spätere Eingabe oder die ganze Runde.

## Frost: verzögerte Richtungsänderungen

Das frühere erhöhte Snake-Tempo ist vollständig entfernt. Einfach/Normal/Schwer bleiben auch bei Frost 0,18/0,12/0,075 s pro Raster-Schritt. `FROST_TURN_DELAY_SECONDS = 0.30` ist die Mindestwartezeit je akzeptiertem Richtungswunsch; angewendet wird er beim ersten nachfolgenden fälligen Raster-Schritt.

Die einzige Richtungsqueue bleibt die vorhandene FIFO mit höchstens drei Turns. Die zentrale Verwaltung speichert parallel nur deren verbleibende Wartezeiten. Jeder neue Frost-Turn bekommt seine eigene Frist; auch schon beim Eintritt vorgemerkte Turns werden verzögert. So lässt sich der Effekt nicht durch Vorpuffern umgehen. Ablehnung von 180-Grad-Wenden/Duplikaten und Queuekapazität bleiben beim Regelmodell. Richtungen gehen weder verloren noch werden sie doppelt ausgeführt.

Ein laufender Froststatus stapelt oder verlängert sich durch weitere Felder nicht. Nach Ablauf werden die Wartezeiten auf null gesetzt, die noch gültigen Richtungen bleiben in der FIFO und laufen wieder normal. Pause leert wie bisher die Queue, hält aber den Status an. Frostfelder verblassen vor ihrem Ende.

## Netze: kurzer Bewegungsstopp und Immunität

Der Auftrag zur Netzspinne ersetzt die frühere Abbiegesperre vollständig. Jeder neue Kopfkontakt mit einer aktiven Netzzelle hält die **gesamte Schlange für 0,75 s** an (`WEB_STOP_SECONDS`): kein Vorwärtsschritt, kein Richtungswechsel. Spinne, andere Gegner und Rundentimer laufen weiter. Beim Pausieren stehen auch Netzstopp und Immunität still.

Beim Eintritt werden vorgemerkte Turns und ihre Frost-Wartezeiten gelöscht. Während des Stillstands eingegebene Richtungen werden verworfen; danach werden nur frische Eingaben angenommen. Es werden keine Bewegungsintervalle angesammelt oder beim Loslaufen nachgeholt. Die Darstellung übernimmt beim Netzeintritt die tatsächlichen Rasterpositionen und friert sie ein, damit der Kopf sichtbar auf dem Netz steht und keine alte Interpolation beim Weiterlaufen zurückspringt.

Während eines Stopps wird kein weiterer Stopp ausgelöst. Nach Ablauf beginnt **0,5 s Immunität** (`WEB_IMMUNITY_SECONDS`). Auch ein während der Immunität betretenes Nachbarnetz hält nicht erneut fest. Dieselbe Zelle löst nach Ende der Immunität ohne neues Betreten keinen weiteren Stopp aus; ein später neu betretenes aktives Netz kann wieder wirken. So kann die Schlange die zusammenhängende Netzfläche verlassen. Stopp und Immunität zählen aktive Echtzeit, auch wenn ein langer Frame die Gegner-/Bewegungssimulation begrenzt. Frost bleibt separat unverändert.

Die 2×2-Spinne bleibt beweglich und gefährlich. Während die Schlange festklebt, darf sie mit ihrem2×2-Körper irgendein ruhendes Schlangensegment berühren. Das verwendet die normale Todesanimation und beendet den Run. Ohne Netzstopp bleiben die vorhandenen internen Bewegungssicherheitsprüfungen erhalten; Spawns müssen weiterhin frei sein. Die normale nächste Spinnenposition wird nicht mehr angezeigt, Netzwarnungen bleiben sichtbar.

Nach je zwei gelungenen Schritten erzeugt die Spinne im freien Bereich hinter ihrem Körper einen zusammenhängenden 2×2-Netzfleck. An Rändern oder bei Belegung wird die grösste freie zusammenhängende Teilfläche verwendet. Vorwarnung 0,28 s, aktive Lebensdauer 4 s, höchstens 32 Zellen. Wiederholtes Überlaufen verlängert alte Felder nicht. Deutliche radiale Fäden, Ringe und Verbindungen zu Nachbarzellen unterscheiden die Netze vom Brettgitter; Warnungen sind goldfarben und auslaufende Netze verblassen. Sechs neue Spinnenformen sind an die grössere Fläche angepasst, gleichmässig skaliert und mit Details für Beine/Körper versehen.

[Native Übersicht der sechs Spinnen und Netzflächen](../docs/enemies/spider-stop-overview.png). Die vorangegangenen Abbiegesperren und ihre damaligen Korrekturen bleiben im Journal und historischen Testnachweisen dokumentiert. Allgemeine menschliche Freigabe: SPIDER-02; Grenzen siehe oben.

## Zwei unabhängige Gegner nach 20 Sekunden

Der Director verwaltet `actors`; `enemy` bezeichnet weiterhin die erste Instanz für vorhandene Integrationen. In Runde 7/11 entsteht ab `SECOND_ACTOR_AFTER_SECONDS = 20.0` genau eine zweite Instanz. Beide erhalten eigene Phasen, Angriffszeiten und Effektlisten. Die Schwelle verwendet die echte aktive Rundenzeit, auch wenn ein langer Frame die Bewegungssimulation begrenzt. Ein neuer Gegner bekommt seine volle Spawnwarnung; ohne sicheren Spawnplatz wartet er.

Giftwolken beider Pilze dürfen sich überschneiden. Jede Quelle verwaltet ihre eigenen Lebensdauern; eine Zelle bleibt gefährlich, solange mindestens eine aktive Quelle sie belegt. Die Gesamtgefahr ist die Vereinigung der Felder, nicht eine einzelne überschreibbare Wolkenliste. Reservierungen verhindern Spawns aufeinander; die Fluchtprüfung sieht bereits aktive fremde Angriffe.

Pause stoppt Rundenzeit, sämtliche Gegnerphasen, Effekte und Snapshotanimationen. Abschluss, Tod, Neustart, Hauptmenü und Moduswechsel löschen alle Instanzen, Warnungen, Wolken und Steuerungseffekte. Bossrunden und bisher unbesetzte spätere Runden bleiben unverändert.

## Neue Mechaniken in Runden 12–16

Der Elektrokäfer stellt seine Bewegung während Aufladung/Entladung ein. Die elektrische Zone reicht vom2×2-Körper aus zwei zusätzliche Zellen in jede Richtung: Anker−2 bis Anker+3 auf beiden Achsen, im Inneren6×6 mit36 eindeutigen Feldern inklusive Körper. An den Bretträndern werden ausschliesslich ausserhalb liegende Felder entfernt. Ein einziges attack_cells-Array dient der vollständigen gelben Warnung und der anschliessenden0,45-s-Entladung; die bestehende0,85-s-Warnzeit bleibt erhalten. Der Körper selbst behält seine normale Kollision auch vor der Entladung. Keine Vorschau gewöhnlicher Käferschritte.

Der Projektiljäger warnt seine vier möglichen geraden Rasterbahnen vollständig vor. Ein zusätzliches Zielzeichen verfolgt den Kopf während des Ladens. Beim Schuss wird anhand des aktuellen Kopfs die dominante horizontale oder vertikale Richtung gewählt, danach bleibt jedes Geschoss geradlinig. Die vier vorbereiteten Bahnen ermöglichen diese Zielwahl am tatsächlichen Schusszeitpunkt ohne plötzlich unmarkierte neue Bahn. Geschosse besitzen eigene Positionen und Timer, bleiben beim Weiterlaufen des Jägers aktiv und verschwinden ausserhalb des Bretts. Jeder Rastergrenzübertritt wird separat auf Kopf und Körper geprüft.

Der Rammbock sperrt seine Richtung am Warnbeginn. Alle sechs Felder der angekündigten Drehung und der gesamte mögliche Sturmkorridor werden gezeigt. Während dieser Warnung bleibt sein aktueller Körper tödlich und unverändert ausgerichtet; erst am Ende dreht er. Der Sturm bewegt den ganzen Körper an einzelnen Rastergrenzen, sodass auch ein zwischen Start und Ende liegendes Schlangensegment getroffen wird. Wand oder belegte externe Fläche beendet den Sturm; Erholung und nächste Warnung sind getrennt.

Die Schatten-Schlange startet mit einer vollständig freien, vorgewarnten Fünferlinie. Sie wählt legale vorwärts/seitwärts führende Züge über Apfelentfernung und verfügbaren Raum; Wand, eigener Körper und Spielerschlange werden vermieden. Die freigegebene eigene Schwanzzelle darf ohne Wachstum betreten werden. Wenn kein legaler Zug frei ist, wartet sie. Beim eigenen Fressen wächst sie um eins und meldet einmal einen Apfeldiebstahl. Nur der Controller ersetzt die echte Nahrung, ohne Spielerpunkte, Länge oder Guthaben zu verändern. Die Suche ist begrenzt auf das vorhandene Brett und garantiert kein perfektes Langzeitverhalten.

Illusionistenäpfel liegen getrennt von echter Nahrung, beiden Körpern und vorhandenen Fakes; Kopfabstand und unmittelbare Geradeausfelder bleiben beim Erscheinen frei. Sie besitzen weiterhin eine violette Aura und ein kleines Täuschungszeichen. Allein der Spielerkopf sammelt sie einmalig ein; übrige Körpersegmente bewirken nichts. Der Actor entfernt den Fake vor der apple_penalty-Meldung. Der Controller verwendet das vorhandene Runwallet.try_spend(1), das bei Guthaben0 nichts abbucht, und aktualisiert das HUD sofort. Erneute Kontaktprüfungen finden keinen Fake mehr. Länge, Score, FIFO, Fress-/Wachstumsanimation und normale Nahrung bleiben unverändert; die frühere Verkürzung wird nicht mehr aufgerufen. Derselbe Walletstand erscheint anschliessend im Shop. Abgelaufene Fakes werden vor einem späteren Schritt entfernt. Pause friert auch Geschosse, Sturm, gegnerisches Wachstum und Fake-Lebensdauer ein; die bestehenden End-/Resetpfade löschen alles.

## Letzte normale Runden 17–19

Der Brandstifter markiert ganze zusammenhängende Gruppen nahe seinem Körper. Jede Linie oder Fläche wird als Gruppe vollständig gewarnt und gemeinsam aktiviert oder verworfen. Bestehende Felder werden nicht unbegrenzt erneuert. Bei Anlage und Aktivierung berücksichtigt die Fluchtprüfung alle aktiven und angekündigten Feuerfelder, den ganzen Gegnerkörper, bereits akzeptierte Turns, beweglichen Schwanz und mögliches einmaliges Apfelwachstum. Der geprüfte Horizont reicht mindestens über die gesamte Warn-/Brenndauer bei der gewählten Schwierigkeit; eine lange Schlange hinter einem erst nach 18 Schritten erreichbaren Ausgang ist explizit getestet. Ein nicht nachgewiesener Ausweg oder ausgeschöpftes Suchbudget verwirft die neue Gruppe. Aktivierung direkt unter einem Schlangensegment wird abgebrochen. Auch die mobile Position berücksichtigt vorhandene Feuerflächen. Die Prüfung sichert einen möglichen Weg im aktuellen Zustand; spätere eigene Fehlentscheidungen bleiben tödlich.

Der Gravitationskern erzeugt ein Quadrat um seine mittlere Zelle. Radius 3 umfasst 7×7 Zellen, abzüglich der neun tödlichen Kernzellen maximal 40 violett markierte Statusfelder; am Brettrand gekürzt. Alle Felder werden 0,9 s vorgewarnt. Ausschliesslich aktiver Kopfkontakt setzt `gravity_active`; wiederholte Abfragen oder mehrere Felder stapeln den Faktor nicht. `movement_step_seconds()` liefert Basisintervall/1,45, während `step_seconds()` die unveränderte Schwierigkeit liefert. Eintritt/Austritt/Ablauf reskalieren den laufenden Zeitrest für denselben Rasterfortschritt, ohne Queuezugriff. Der nächste komplette 3×3 Standort wird 1,1 s angekündigt und unmittelbar vor dem Versetzen erneut auf Körper/Nahrung/Abstand/Freiraum geprüft. Der alte Kern bleibt währenddessen tödlich. Bei belegtem Ziel bleibt er stehen; zum Abschluss der Zielwarnung verschwinden die alten Felder, auch bei verworfenem Ziel. Kein aktives Feld wird unangekündigt an den neuen Standort mitgenommen.

**Gezielte Zielsuche-Optimierung (REPAIR-02):** Eine pro Suche neu berechnete Sperrmaske markiert alle3×3-Anker, die Schlange, Nahrung, reservierte Felder, Kopfabstand/Vorlauf oder bisherigen Kern überschneiden. Sie ersetzt wiederholte vollständige Körperprüfungen über480Rasteranker. Kandidaten bleiben in derselben y/x-Reihenfolge; Zufallsziehungen, begrenzte Fluchtraumsuche und abschliessender Sicherheitsrecheck bleiben unverändert. Feldzeiten, maximale40Statuszellen und Gravitytempo ändern sich nicht. Renderprofil und tatsächliche Vorher-/Nachhermessungen stehen in [TESTING.md](TESTING.md).

Der Beschwörer erzeugt je eine neue 1×1 Kreatur mit eigener 0,9 sWarnung. Vor Aktivierung werden Spieler-/Gegnerkörper, Nahrung, Reservierungen und Ausweichweg erneut geprüft. Kreaturen planen unabhängig kardinale Schritte Richtung Kopf; jede Zielzelle ist vorher sichtbar. Ein später besetztes Körpersegment kann den Schritt abbrechen; angekündigter Kopfkontakt und eigener Kontakt mit der Kreatur sind tödlich. Lebensdauer und Bewegung laufen getrennt; kein Refresh oder unbegrenzte Sammlung. Maximal sechs inklusive noch warnender Kreaturen; Anfangslimit zwei steigt bis Sekunde 32. Gleichzeitig verkürzt sich das Beschwörungsintervall von 2,8 auf 1,25 s. Die Rampe verwendet volle aktive Rundenzeit, erreicht ihr Maximum vor 00:00 und überspringt bei langen Frames keine Spawnwarnung.

`endgame_enemy_base.gd` betrifft nur diese drei neuen Klassen. Alle wichtigen Werte stehen in `enemy_balance.gd`: `ARSONIST_*`, `GRAVITY_*`, `SUMMONER_*`, `ENDGAME_ESCAPE_STEPS/SEARCH_LIMIT/PLACEMENT_ATTEMPTS`. Körpermasse stehen weiterhin pro Typ in `body_size`. Die begrenzte Suche hat 5000 Knoten, Platzierung prüft nach günstiger Rastervorauswahl höchstens 24 Kandidaten mit vollständiger Fluchtprüfung. Reicht Platz oder Suchbudget nicht aus, wird gewartet statt erzwungen gespawnt. Änderungen an Lebensdauer, Warnzeit, Musterzahl/-radius/-länge, Bewegungs-/Angriffsintervallen, Tempo-/Rampenfaktor und Maximalzahlen benötigen keinen Eingriff in den Renderer.

Pause hält sämtliche Feld-, Standort-, Beschwörungs-, Bewegungs- und Lebensdauertimer an. Rundenabschluss/Tod/Neustart/Hauptmenü entfernen alle Instanzen und Felder sowie den Tempofaktor. Das bestehende Simulationslimit für lange Frames bleibt erhalten; Gegnerlebensdauern zählen diese begrenzte aktive Simulation, der Rundentimer und die Beschwörungsrampe dagegen volle aktive Echtzeit. Die klassische Steuerung, bisherigen Gegner und ihr Balancing bleiben erhalten.

## Weltabhängige Darstellung

Alle 18 Typen erhalten sechs Weltvarianten: Cyber Neon, Dschungel, Weltraum, Retro Pixel, Vulkan und Unterwasser. Die Formen passen gleichmässig in ihre gesamte Körperfläche; längliche Figuren besitzen eigenständige Motive mit Vorderseite, Körper und Ende. Die Schatten-Schlange zeichnet jedes einzelne belegte Segment samt eigenem Kopf und Schwanz. Mechanik und Rasterflächen sind in jeder Welt identisch; Hintergrundassets und Snake-Skins bleiben erhalten. Die letzten drei Typen ergänzen Flammenroboter/Energiekern/Drohnen-Kommandant, Feuerkäfer/Runenstein/Schamane, Plasmawesen/SchwarzesLoch/Alien-Kommandant, Pixel-Feuergeist/-Energiekugel/-Nekromant, Lavagolem/Magmakern/Feuerdämon und Tiefseekreatur/Strudel/Beschwörer. Auch kleine Kreaturen und Angriffe besitzen thematische Formen.

[Neue native Übersicht der 30 vergrösserten Varianten](../docs/enemies/rebalance-overview.png). Die früheren Übersichten dokumentieren historische kleinere Körper und sind keine aktuellen Grössennachweise. Neue Zeichnungen entstehen als eigener prozeduraler Code, ohne externe Sprites oder neue Bibliotheken.

[Native Übersicht der 30 neuen Varianten in Runden 12–16](../docs/enemies/late-overview.png). Diese Figuren und ihre thematischen Projektile/Angriffszeichen werden separat im neuen `late_enemy_art.gd` ergänzt; bestehende Zeichnungen bleiben erhalten.

[Native Übersicht der 18 neuen Varianten in Runden 17–19](../docs/enemies/endgame-overview.png). Der separate `endgame_enemy_art.gd` ergänzt diese Formen, Feuer-/Gravitationszeichen und kleine Kreaturen; die bisherigen 90 Darstellungen bleiben erhalten.

## Zentrale Parameter und Dateien

`enemy_balance.gd` enthält die Zuordnung Runde→Typ, `SPAWN_*`, `SAFE_*`, alle `*_STEP_SECONDS`, `*_WARNING_SECONDS`, `*_ACTIVE_SECONDS`, Feldlebensdauern/-zahlen, `FROST_TURN_DELAY_SECONDS`, `FROST_STATUS_SECONDS`, `WEB_STOP_SECONDS`, `WEB_IMMUNITY_SECONDS`, `SECOND_ACTOR_AFTER_SECONDS` und `BOMB_BLAST_MARGIN`. Neu: `ELECTRIC_BEETLE_*`, `PROJECTILE_HUNTER_*`, `PROJECTILE_STEP_SECONDS/MAX_COUNT`, `RAMMER_*`, `SHADOW_START_LENGTH/DEFAULT_STEP_SECONDS/STEP_FACTOR`, `ILLUSIONIST_*` und `FAKE_APPLE_*`. `parameters_for` liefert die Werte je Typ. Körpergrössen werden je Typ als `body_size` festgelegt; `body_cells_at` berechnet sie richtungsabhängig.

`enemy_base.gd` enthält Körper-/Spawn-/Bewegungsgeometrie, `advanced_enemy_base.gd` endliche Effektfelder und Fluchtsuche; einzelne Typdateien enthalten das Verhalten. `enemy_director.gd` führt die Instanzen und ihre gemeinsame Rasterbelegung zusammen. `scripts/roguelike/control_effects.gd` verwaltet Frost/Netze und die Wartezeiten der bestehenden FIFO. `game_controller.gd` verbindet alles chronologisch mit dem Rundentimer und dem Regelmodell. `enemy_view.gd` und das neue `late_enemy_art.gd` zeichnen reine Snapshots ohne eigene Angriffstimer oder Physik; alle Animationen verwenden Snapshotzeit.

## Manuelle Prüfung (REWORK-04, Netzspinne zusätzlich SPIDER-02)

1. Über die temporäre Testhilfe Runde 1–5 einzeln starten: ganze 2×2-Mine, schneller 2×2-Käfer, Verfolgerkopf/-körper/-ende in allen Richtungen und vollständig angekündigte 4×4-Bombe erkennen. Einzelne Körperzellen und Bombenrand-/Eckfälle gezielt berühren. Dieb bleibt harmlos und zieht kein Guthaben ab.
2. Runde 6 mit Einfach/Normal/Schwer: Frost betreten, schnell mehrere legale Turns drücken. Richtungen müssen spürbar verspätet in FIFO-Reihenfolge eintreten; das Grundtempo bleibt gleich. Vor Eintritt gepufferte Turns dürfen Frost nicht umgehen. Ablauf, Pause und Neustart prüfen.
3. Runde 9: 2×2-Spinne und zusammenhängende Netze in allen Welten erkennen. Aktives Netz betreten: ganze Schlange 0,75 s unverändert, während Spinne und Countdown weiterlaufen. Tasten während Stopp verwerfen, danach automatisch weiterfahren und 0,5 s Immunität zum Verlassen prüfen. Pause mitten im Stopp und in der Immunität testen. Spinne in ein ruhendes Körpersegment laufen lassen: bekannte Todesanimation und Game Over; Neustart ohne alte Netz-/Statusreste.
4. Runde 7/11 echt bis Sekunde 20 spielen, vorher pausieren und fortsetzen. Zweite Figur mit voller Warnung, beide Angriffszyklen und überlappende Giftfelder beobachten. Bei Abschluss/Tod darf kein Rest bleiben.
5. Alle sechs Welten, verschiedene Skins, längere Schlangen, kleine/maximierte Fenster und eigene DPI prüfen. Danach klassisches Snake mit Turn-Queue, Nahrung und Highscores vergleichen. Tatsächliche Personen/Methoden/Geräte und Ergebnisse im Journal festhalten.

## Manuelle Prüfung für Runden 12–16 (LATE-03)

1. Teststart12: schnellen2×2-Käfer ohne Bewegungsvorschau verfolgen. Vollständige gelbe6×6-Warnzone samt Ecken erkennen: zwei zusätzliche Rasterfelder pro Körperseite. Stillstand/Aufladung,0,85-s-Warnzeit und kurze aktive Phase in allen Welten beurteilen; an Rändern nur die Entladung abschneiden, niemals den Körper.
2. Teststart 13: vier vorbereitete Flugbahnen und Zielzeichen unterscheiden. Kurz vor dem Schuss abbiegen; das abgefeuerte Geschoss muss anschliessend seine Richtung behalten. Mehrere Geschosse, Körpertreffer und Verschwinden am Rand beobachten.
3. Teststart 14: geplante Drehung und gesamten Sturmkorridor erkennen. Während der Warnung ausweichen, danach nicht in die feste Spur fahren. Horizontalen/vertikalen Körper, Erholung und Pause während eines Sturms prüfen.
4. Teststart 15: gegnerischen Kopf, Körper und Schwanz sicher unterscheiden. Die Schatten-Schlange einen echten Apfel fressen lassen: sie wächst und neue Nahrung erscheint, eigenes Guthaben/Rundenäpfel bleiben gleich. Selbst einen Apfel fressen und normale einmalige Gutschrift vergleichen. Längere Körper und enge Wendungen beobachten.
5. Teststart16: echte und falsche Äpfel auch im kleinen Fenster unterscheiden. Fake mit dem Kopf sammeln: Guthaben10→9,3→2,1→0 und0→0; Länge/Punkte unverändert. HUD und nächsten Shop vergleichen, keine doppelte Abbuchung bei weiterem Verweilen. Reiner Körperkontakt sammelt nichts. Ablauf unberührter Fakes und Pause mitten in deren Lebensdauer prüfen.
6. Alle neuen Runden auf Einfach/Normal/Schwer mit längeren Schlangen, sechs Welten, verschiedenen Skins und eigener DPI spielen. Nach Pause, Tod, Neustart, Rundenabschluss und Hauptmenü dürfen keine Projektile, Fakeäpfel oder fremden Segmente übrig bleiben. Danach Runden 1–11 und Klassisch vergleichen. Tatsächliche Personen, Methoden, Geräte und Ergebnisse im Journal ergänzen.

## Manuelle Prüfung für 17–19 (END-03)

1. Teststart 17: schnelle 2×2-Figur und mehrere angekündigte Feuerlinien/-flächen erkennen, vor der Aktivierung umfahren und nach Ablauf wieder betreten. Lange Schlangen und bereits gepufferte Richtungen nahe Rand/Engstellen auf Fairness prüfen.
2. Teststart 18:3×3-Kern in allen Körperfeldern und ganzen angekündigten neuen Standort erkennen. Nur den Kopf in ein aktives violettes Feld führen: einmaliger Temposchub; Verlassen/Ablauf stellen das normale Tempo wieder her. Mehrere schnelle Turns müssen in FIFO-Reihenfolge funktionieren. Pause mitten im Feld-/Zielwarnen und im Tempowechsel; anschliessend Tod/Neustart ohne Resttempo.
3. Teststart 19: Warnportale, kleine Kreaturen und deren nächste Schritte unterscheiden. Die ersten Sekunden mit der Situation nach Sekunde 32 vergleichen; es dürfen höchstens sechs inklusive warnender Kreaturen bestehen. Ablauf einzelner Wesen, unabhängige Verfolgung und tödlichen Kontakt beobachten.
4. Alle sechs Welten, drei Schwierigkeiten, lange Schlangen und verschiedene Skins bei kleinen/maximierten Fenstern und eigener DPI beurteilen. Danach bisherige Runden und Klassisch mit Queue, Äpfeln und Highscores vergleichen. Rundenabschluss/Hauptmenü dürfen weder Feuer noch Felder, Kreaturen oder Tempoeffekte behalten. Tatsächliche Personen, Methoden, Geräte und Befunde im Journal nachtragen.

Automatische Tests, native Bilder, Fehler und tatsächliche Grenzen stehen in [TESTING.md](TESTING.md). Standbilder und beschleunigte Zustandsprüfungen sind keine menschliche Echtzeit-/Fairnessabnahme.
