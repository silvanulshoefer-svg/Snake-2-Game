# Roadmap – Snake

## Beschlossen: Boss-Stuck, Spinne/Extrem-Tempo, Wachstum, Glück, Segmentmagnet, Apfeldieb – 02.12.2026

Ausdrücklicher Nutzerauftrag: Maschinenwurm darf in keiner Stufe dauerhaft stecken bleiben (kein Teleport/Reset). Spinne in Normal 10 % langsamer, Netzschuss 20 % langsamer; Schlange in Extrem 30 % schneller. Fähigkeiten innerhalb einer Seltenheit nach Grösse gewichtet (vergrössernd 1, neutral 2, verkleinernd 3); Seltenheitsverteilung unverändert. Neue Fähigkeiten «Wachstumsschub» (Gewöhnlich, 10/20/30 % Zusatzsegment) und «Segmentmagnet» (Selten, Stufen 1–4). Glück: Goldäpfel 5/10/20 %. Apfeldieb-Runde 5 dauert 30 s. Umsetzung und offene Punkte: TODO BAL-04, POW-NEW-01, WORM-STUCK-01.

## Folgeauftrag: Comic-Redesign mit festem 16:9 – 04.11.2026

Ausdrücklicher Nutzerauftrag: die vorhandenen sechs Comic-Weltbilder in Hauptmenü, vorhandenen Menüs und Spiel verwenden; bestehende Comic-Schlangenskins, Spiel-/Menüfunktionen, Audio, Spielregeln und Speicherstände beibehalten. Godot 4 verwendet als Canvas-Referenz1920×1080, `canvas_items/keep`, dunkle Letterbox-Ränder und proportional vollständige Einpassung der 1322×1190-Weltbilder ohne Raster im Asset. Das programmatische 24×20-Raster bleibt exakt quadratisch, auf das leere Innenfeld der Bilder begrenzt und bleibt einzige Rasterquelle. UI erhält gemeinsame Comic-Konturen/Farben; native Ansichten und gezielte Regressionen unter COMIC16-01 in TODO/TESTING. Der native Readback bei angeforderter 3440×1440 lieferte auf dem aktuellen Gerät2560×1440; 3440-Geometrie ist automatisiert geprüft, reale Ultrawide-Anzeige und menschliche DPI-/Vollbildbeurteilung bleiben COMIC16-02 offen. Keine Spielmechanik und keine neuen Grafiken.

## Folgekorrektur: Comic-Kurven ohne Kurven-PNGs – 04.11.2026

Der Nutzer beauftragt als Nachkorrektur zu SKIN-PNG-01, die gelieferten Kurven-PNGs nicht mehr aktiv zu zeichnen. Die unveränderten geraden Körperplatten, Köpfe und Schwänze bleiben; ein begrenzter Bézier-Connector aus bestehenden Comic-Farben wird ausschliesslich unter 90°-Kurven und interpolierten Positionen gebatcht. Portal-Kanten bleiben getrennt. Kurven-PNG-Dateien verbleiben unverändert im gelieferten Assetpaket, werden aber vom Renderer nicht geladen. SKIN-PNG-03 erfasst Umsetzung und gezielte Prüfung in TODO.md; menschliche Geräte-/Spielgefühlbeurteilung bleibt SKIN-PNG-02. Keine Spielregeln oder neuen Skins, kein Commit/Push/Merge.

## Beschlossene PNG-Comic-Schlangensprites – 04.11.2026

Der Nutzer verwirft ausdrücklich die vorher vorbereiteten einfachen SVG-Comicvarianten als verbindliche Grafikquelle und stellt ein ZIP mit 60 einzelnen PNGs samt Manifest und Kompositionshinweisen bereit. Diese werden unter sechs neuen, unabhängig von Welten wählbaren IDs integriert: `retro_comic`, `cyber_comic`, `jungle_comic`, `volcano_comic`, `underwater_comic`, `space_comic`. Bestehende sechs prozedurale Themen-Skins und fünf klassische Muster bleiben unverändert. PNGs sind Vogelperspektive; Manifest-Pivots/Anschlüsse und Rasterinterpolation bestimmen die Darstellung. Kopf, drei Breiten, zwei Kurven, zwei Taper, Schwanzspitze und Effekt pro Welt. Spielregeln, Raster, Save/Highscores und Power-up-Logik bleiben unverändert. Technische Umsetzung/Nachweise unter SKIN-PNG-01 in TODO.md und godot/TESTING.md; menschliche Zielgeräte-/Nahtbeurteilung bleibt separat offen. Kein Commit/Push/Merge beauftragt.

## Folgekorrektur: Wandportal ohne Rundennachfüllung – 03.11.2026

Der Nutzer hebt ausschliesslich die zuvor beauftragte Rundennachfüllung auf. Wandportal-Ladungen bleiben künftig verbraucht beziehungsweise teilweise verbraucht, auch nach Laden eines Shop-Checkpoints. Vier Stufen, Kontingente1/2/3/unbegrenzt nach Kauf/Upgrade und Preise bleiben bestehen. BAL-03 implementiert und mit1504/0 gezielt geprüft. Der frühere Beschluss mit Rundennachfüllung unten ist in diesem Punkt historisch überholt. Die Veröffentlichung wurde anschliessend separat mit GIT-29 freigegeben und abgeschlossen.


## Beschlossen: Shopkomfort, Portal und Gegnerbalance – 03.11.2026

Nutzerauftrag: 0,5-s-Sperre beim Shopöffnen inklusive Fortsetzen; ein freier Standardreroll pro Besuch, Schicksalswürfel nur für zusätzliche5/3/1-Rerolls; zentrale Kaufpreise85 % mit bisheriger4-%-Rundenskalierung. Wandportal neu1/2/3/unbegrenzt bei Grundpreisen5/6/9/16 und vier Stufen, Ladungen je Runde auffüllen; alte unbegrenzte Stufe3 nach4 migrieren. Normale Gegner10 %, Projektile/Bosse5 % langsamer, bestehende Schwierigkeits-/Verlangsamungsfaktoren erhalten. Verfolger in Runde3 neu2×2, diagonal ohne Geschwindigkeitsvorteil und ohne blockierte Ecken zu schneiden, Extrem quadratisch vergrössert. BAL-01 dokumentiert Umsetzung/Tests; kein neuer Gegner, keine weitere Mechanik und keine Git-Veröffentlichung beauftragt. Frühere abweichende Beschlüsse bleiben historische Nachweise.

BAL-01 lokal implementiert und automatisiert geprüft; genaue Ergebnisse/Grenzen in TESTING.md. Native Beurteilung BAL-02 wegen Freigabeprüfungs-Anmeldung offen. Nachträglicher Git-Auftrag des Nutzers liegt vor; auf die spätere Antwort «Vorerst nur lokal weiterarbeiten» hin zurückgestellt (GIT-28).

Erneuter ausdrücklicher Git-Auftrag03.11.2026: Veröffentlichung des aktuellen BAL-01-Stands unter GIT-28 freigegeben; die zuvor vorläufige lokale Beschränkung ist für Commit/Push/Merge aufgehoben.

## Beauftragt: umfassende Laufzeitoptimierung – 03.11.2026

Nach den zusätzlichen Fähigkeiten und Beat-/Audioeffekten beauftragt der Nutzer eine erneute messgestützte Prüfung aller Systeme. Ziel sind weniger CPU-/Renderkosten, stabile Frametimes und begrenzte Ressourcen bei langen Schlangen, Gegnern, beiden Bossen und gleichzeitig aktiven Fähigkeiten. Grafik, Sounds, Gameplay, Balancing, Runformat und sämtliche Modi bleiben erhalten. OPT-01 bis OPT-04 technisch abgeschlossen: vollständige Regression4518/0, abschliessender Fokus2719/0, native248/0 und15 Lastszenarien mit identischen Modellen. Messwerte/Grenzen und verbleibende Renderkosten in godot/PERFORMANCE.md; OPT-05 hält die nicht isolierten Test-Shutdownreferenzen offen. Weiteres umfassendes Geometriebatching ist eine mögliche, noch nicht beschlossene Folgearbeit. Keine neuen Spielmechaniken oder Git-Veröffentlichung beschlossen.

## Beschlossen: musikgebundene visuelle Akzente – 02.11.2026

Ausdrücklicher Folgeauftrag: vorhandene Musik sowie Crunch/Kasse als Dateien erhalten, tatsächliche Audiowiedergabeposition mit bekannten BPM/Takt/Offsetdaten zentral für rein visuelle Akzente verwenden. Feuer, geeignete passive Effekte, Bossleuchten, sechs Welten, Menü und Shop rhythmisch/dezent gestalten; Pausen/Loops/Wechsel berücksichtigen und Grafiktoggle speichern. Crunch/Gold+3dB, gewöhnliche Menüauswahl/Bestätigung−6dB; Kasse und übrige wichtige Sounds unverändert. Keine Kopplung von Kollision/Tempo/Dauer/Eingaben/Belohnung an den Beat. SYNC-01 bis SYNC-03 am03.11.2026 technisch abgeschlossen: Gesamtsuite2701/0, finale Main-/Settings-/Weltnachprüfung90/0, native Wiedergabe über180s/alle zehn Loops und echte Main-/Sandbox-/Grafikbedienung geprüft; gepaarte native Lastproben mit identischen Modellen/fixen Nodes. SYNC-04 menschliche Rhythmus-/Gerätebeurteilung bleibt offen. Messwerte und Grenzen in godot/TESTING.md. Keine Git-Veröffentlichung beauftragt oder durchgeführt.


## Beschlossen: echte Biss-/Kassenaufnahmen – 02.11.2026

Der Folgeauftrag ersetzt den als unnatürlich beurteilten synthetischen Crunch und die Kauf-/Upgrade-Akkorde durch bearbeitete echte CC0-Aufnahmen. Apfel von Anthousai/Freesound398756, Registrierkasse von Tompalompa/Freesound475915; kurze Schnitte0,24/0,27s und0,68s, keine Google-Snake-Originaldatei. Der bisherige Todessound, Musik und übrige Effekte bleiben erhalten. Quellen/Lizenz und selektive Wiedererzeugung dokumentieren, fehlende akustische Hörbeurteilung offen benennen. AUDIO-07 erfasst Umsetzung/Prüfung, AUDIO-05 konkrete menschliche Klangabnahme bleibt offen. Allgemeine Nutzerfreigabe und Git-Veröffentlichungsauftrag am02.11.2026 unter GIT-26.


## Beschlossen: Crunch und markanter Todessound – 02.11.2026

Folgeauftrag zur Vertonung: normaler Apfelbiss0,34s mit Knacken/Knirschen, goldener Biss0,42s mit leisem Schimmer; fallender Arcade-Tod1,62s mit tiefem Abschluss. Nur tatsächlicher Tod spielt einmal, keine Auslösung bei Schild/Phönix. Temporäre Musikabsenkung mit0,12s Abblendung, leiser Phase und sanfter Rückkehr bis1,95s; gespeicherte Lautstärken unverändert. Crunch-Gruppe220ms und maximal zwei Stimmen gegen Sog-Stapel. AUDIO-06 technisch geprüft260/0 plus native10/0; subjektive Klangbeurteilung AUDIO-05 offen. Allgemeine Nutzerfreigabe und Git-Veröffentlichungsauftrag am02.11.2026 unter GIT-26.


## Beschlossen: vollständige Originalvertonung – 02.11.2026

Ausdrücklicher Nutzerauftrag: Originalmusik für sechs Welten, Maschinenwurm, Chaos-Hydra, Hauptmenü und Shop; abwechslungsreiche Schleifen von ungefähr mindestens60 Sekunden und passende Ereignis-/Power-up-SFX. Dateien vorab erzeugen und mitliefern, keine Runtime-Synthese/Downloads. Zentrale Musiküberblendung und begrenzter SFX-Pool, Master/Music/SFX und dauerhafte sofortige Lautstärke-/Stummeinstellungen auch aus Pause. Bestehende Grafik, Spieltempo, KI und Speichersysteme erhalten. AUDIO-01 bis AUDIO-04 technisch abgeschlossen:45 Originaldateien, Gesamtsuite2104/0 in80 Suiten, native Wiedergabe/Loops17/0 und tatsächliche Main-Bedienung14/0; konstante Audio-Player/Cache bei Last. AUDIO-05 menschliche Klangbeurteilung bleibt offen. Genaue Grenzen in godot/TESTING.md. Allgemeine Nutzerfreigabe und Git-Veröffentlichungsauftrag am02.11.2026 unter GIT-25.


## Kosmischer Sog: begrenztes Wachstum – 02.11.2026

Ausdrücklicher Folgeauftrag: Nur Wachstum durch automatisch eingesaugte Äpfel endet bei 20 Segmenten inklusive Kopf. Permanente unbegrenzte Anziehung und volle 1/5-Gutschrift bleiben erhalten. Bereits längere Körper, Extrem-Startlänge und andere Wachstumsmechaniken werden nicht gekürzt. COSMIC-01 dokumentiert Umsetzung und Prüfungen; allgemeine Nutzerfreigabe und Git-Veröffentlichungsauftrag am02.11.2026 unter GIT-24.


## Beschlossen: Performance, automatische Angebotssets und Shop-Checkpoints – 02.11.2026

Ausdrücklicher Nutzerauftrag: gemessene Engpässe ohne Tempo-/Mechanik-/Effektabbau optimieren; nach Kauf aller tatsächlich vorhandenen Shopkarten kostenlos und ohne Würfelverbrauch ein neues Set ziehen; ausgeschöpften Katalog beenden. Normale Roguelike-Runs speichern ausschliesslich den letzten gültigen Shop und dessen Änderungen dauerhaft in versioniertem JSON unter user://, einschliesslich Besitz/Ladungen, Wallet, Wachstum, Angeboten, Glück-/Würfelzustand und nötigen RNG-Zuständen. Fortsetzen öffnet diesen Shop, nie eine übersprungene laufende Runde. Neuer Run verlangt bei vorhandenem Checkpoint Bestätigung; endgültiger Tod/Sieg beendet den Checkpoint, Hauptmenü/Sandbox/Classic nicht. Vorhandene SQLite-Highscores und Einstellungen bleiben unangetastet. RUN-01 bis RUN-03 erfassen Umsetzung/Prüfungen, RUN-04 menschliche Langzeitbeurteilung. RUN-01 bis RUN-03 technisch abgeschlossen: finaler Fokus248/0, native Menüs23/0, aktive schwere Szenarien18/0, Prozesswechsel5/0 und reproduzierbare Benchmarks. Gesamtlauf1893/2 mit anschliessend korrigierten/nachgeprüften alten Shop-Erwartungen; Messgrenzen und verbliebene Renderlast in TESTING. RUN-04 bleibt offen. Allgemeine Nutzerfreigabe und Git-Veröffentlichungsauftrag am02.11.2026; Nachweis GIT-23.


## Schicksalswürfel: ausdrücklich beschlossener Reroll – 02.11.2026

Der neue Nutzerauftrag erweitert den bisher festen Shop um einen besitzabhängigen Reroll. Schicksalswürfel ist episch, passiv, maximalStufe3, Grundpreise10/14/19 mit vorhandener4-%-Steigerung. Erster Reroll je Besuch gratis, weitere konstant5/3/1 Äpfel, weder Rundenskalierung noch Preiszunahme für Rerolls. Aktueller Besitz/Glück und bestehende Ausschlüsse gelten bei jeder neuen Ziehung; Upgrades erstatten den Gratis-Reroll nicht. Sandbox behält den direkten Katalog und erhält einen ausdrücklich beauftragten Testshop mit getrennten30 beziehungsweise unbegrenzten Testäpfeln. DICE-01 erfasst Umsetzung/Prüfungen, DICE-02 offene menschliche Beurteilung. Frühere Aussagen ohne Reroll beschreiben den damaligen Umfang; kein weiterer Ausbau beauftragt. Allgemeine Nutzerfreigabe und Git-Veröffentlichungsauftrag vom02.11.2026 unter GIT-22.


Stand der Bestandsprüfung: **2026-11-02**. Dies ist die langfristige Bereichsplanung von Robin und Silvan, keine Aufgabenliste zur selbstständigen Abarbeitung durch Codex. Konkrete Aufträge stehen in [TODO.md](TODO.md); der aktuelle Funktionsumfang und die Bedienung in [README.md](README.md). Nachweise: [JOURNAL.md](JOURNAL.md) und [TESTING.md](TESTING.md).

Planung und Entwicklung werden getrennt beurteilt. `Noch nicht besprochen` bedeutet hier: kein konkreter Beschluss in den bekannten Unterlagen dokumentiert; über Gespräche ausserhalb von Codex liegen keine Angaben vor. `Festgelegt` bezieht sich ausschliesslich auf den bereits ausdrücklich beauftragten Umfang. `Abgeschlossen` bewertet nur diesen Umfang und die genannten Prüfungen, nicht alle denkbaren künftigen Arbeiten oder eine unbekannte menschliche Abnahme. Für neue Bereiche wird keine Funktion vorausgewählt.

## Glück: Shopverbesserung auf jeder Stufe – 02.11.2026

Ausdrücklicher Folgeauftrag ersetzt die bisherige Gleichstellung von Stufe0/1 und die bisherige Stufe3-Shopverteilung. Neue Profile je Angebot: Gewöhnlich54,95/47,95/40,90/30,80 %, Selten30/32,5/35/38 %, Episch12/15/18/23 %, Legendär3/4,5/6/8 %, Galaktisch0,05/0,05/0,1/0,2 % für Besitz0/1/2/3. Je100 %, drei feste Plätze, proportionaler Fallback bei ausgeschöpften Seltenheiten und bestehende Ausschlüsse ohne neue Begrenzungen. Preise7/9/16 und Goldchancen10/10/20 % unverändert; aktuelle Karten werden nicht nachträglich neu gewürfelt, folgende Generierungen verwenden sofort den neuen Besitz. LUCK-05 erfasst Umsetzung/Prüfung, LUCK-06 die konkrete Langzeitbeurteilung. Allgemeine Nutzerfreigabe und Git-Veröffentlichungsauftrag vom02.11.2026 unter GIT-22.


## Sieben weitere beschlossene Power-ups – 02.11.2026

Ausdrücklich beauftragt: Sprint (gewöhnlich4/6/9), Statisches Feld (selten7/10/14), Apfelzüchter (selten7/10/15), Feuerschweif (episch11/15/20), Schlangenkönig (legendär19/27/36), Zeitdieb (legendär20/28/38), Schwarzes Loch (galaktisch15). Die ersten sechs haben drei Stufen, Schwarzes Loch eine. Sprint ist eine Haltefähigkeit auf Leertaste, die übrigen permanente Passive. Besitz bleibt im Run; bestehende Preisformel/Glück/Raritäten, alle Schwierigkeiten und Welten bleiben erhalten. Zusätzliche parallele echte Äpfel und Reservierungen, getrennte Bewegung-/Projektiluhren, sichere goldene Ablenkhelfer und schwache geometriesichere Bossanziehung sind notwendige Integrationen. Keine künstlichen Grenzen für Schwarzes Loch; bestehende Gefahren und Bosskontakt ohne Unaufhaltsam bleiben gefährlich. NEW7-01 bis NEW7-08 technisch abgeschlossen: vollständige1581/0 in73 Suiten und betroffener Fokus122/0, native37/0 und Shop29/0 sowie begrenzte Leistungsprobe5/0. Allgemeine Nutzerfreigabe NEW7-09 durch «commit push and merge» am02.11.2026 gemäss AGENTS, Veröffentlichung unter GIT-21 ausdrücklich beauftragt. Nicht genannte menschliche Einzelprüfungen bleiben ohne Nachweis; keine allgemeine FPS-Garantie aus der Belastungsprobe. Genaue Werte in README/SHOP, tatsächliche Prüfungen und Grenzen in godot/TESTING.md.


## Beschlossene galaktische Dauerfähigkeiten – 02.11.2026

Ausdrücklich beauftragt: Kosmischer Sog und Unaufhaltsam, je eine permanente passive Stufe, kombinierbar und ohne Aktivierungstaste, Ladungen oder Abklingzeit. Die mehrfachen konkreten Shop-/Testanforderungen von 25 Äpfeln Grundpreis werden gegenüber der abweichenden Eingangstabelle mit 15 verwendet; vorhandene dynamische Preise und galaktische Seltenheit samt Glück bleiben erhalten. Sog sammelt echte normale/goldene Äpfel sichtbar global über die bestehende Reservierung. Unaufhaltsam zerstört normale Gegner für die Runde, lässt Bosse nach ungefähr zwei Sekunden sicher wiederkehren und erlaubt unbegrenzte Wandübergänge; ausschliesslich tatsächlicher Selbstkontakt bleibt tödlich, vor Schild/Phönix/Sandbox-Unsterblichkeit. Bewusst übermächtig, keine zusätzlichen Balancinggrenzen. Sandbox, eigene cyan/violette Grafik und Prüfung gehören zum Auftrag. GAL-01 technisch abgeschlossen: final1544/0 in71 Suiten, native Spiel-/Sandboxprüfung41/0 und5/0 sowie begrenzte Leistungsproben erfolgreich. Allgemeine Nutzerfreigabe GAL-02 durch «commit push and merge» am 02.11.2026 gemäss AGENTS; konkrete nicht genannte Einzelmethoden bleiben ohne Nachweis. Veröffentlichung unter GIT-20 ausdrücklich beauftragt; genaue technische Methoden und Grenzen in godot/TESTING.md.


## Anpassung Extrem: Startlänge statt Bonuszeit – 02.11.2026

Der Folgeauftrag ersetzt ausschliesslich die besondere Apfelmechanik: keine guthabenabhängige Zeitverlängerung mehr, sondern bei jedem Rundenstart ein Zusatzsegment je verbleibendem Apfel nach Shopkäufen. Kein Guthabenverbrauch und keine Aufsummierung über Runden; ursprüngliche Basislänge und normales Wachstum erhalten. Nur die echte Brettkapazität begrenzt die Länge. Verbundene gültige Startformation, laufend aktualisierte Shopvorschau und separater endlicher Sandbox-Testwert sind beauftragt. Gegnerprofil, Tempo, Preise, Fähigkeiten und Auswahl bleiben unverändert. XLG-01 bis XLG-03 technisch abgeschlossen: Fokus 98/0, vollständige 1507/0 in 69 Suiten, nach letzter Fähigkeitenabsicherung 157 betroffene Fälle erneut grün, native 61/0 und Schutz-/Ressourcenvergleich erfolgreich; genaue Befehle und Grenzen in godot/TESTING.md. Allgemeine menschliche Freigabe des aktuellen Stands unter EXT-07 durch «commit push and merge» am 02.11.2026 gemäss AGENTS; konkrete nicht genannte Einzelmethoden bleiben ohne Nachweis. Veröffentlichung unter GIT-19. Die folgende Erstimplementierung mit Bonuszeit ist historisch und durch diesen Beschluss ersetzt. Gitveröffentlichung anschliessend ausdrücklich beauftragt; GIT-19 dokumentiert den Abschluss.

## Beschlossene Schwierigkeit Extrem – 02.11.2026

Der Nutzer beauftragt Extrem als zusätzliche Schwierigkeit mit exakt dem Schlangentempo von Schwer, schnellerer Gegnerbewegung, schnelleren Projektilen/Bossen, häufigeren Angriffen und grösseren rasterkompatiblen Körpern. Vorgeschlagene Faktoren 1,30/1,20/1,15 werden gezielt übernommen; bei der Grösse sind passende ganze Rasterfelder ausdrücklich zulässig. Hauptmechanik: Am regulären Rundenende einmalig min(aktuellem Apfelguthaben,30) Sekunden Zusatzüberleben festlegen, ohne Guthabenverbrauch und ohne erneute Verlängerung durch spätere Äpfel. Das gilt auch für beide Bosse. Shop, Preise, Goldäpfel und übrige Fähigkeiten bleiben erhalten. Die Sandbox erhält Extrem sowie einen separaten endlichen Testwert; ohne solchen Wert keine Zusatzzeit trotz unendlicher Kaufwährung. EXT-01 bis EXT-06 erfassen Umsetzung und Nachweise, EXT-07 die offene menschliche Beurteilung. Keine weitere Schwierigkeit, Gegnerart oder Gitveröffentlichung beauftragt. Technische Umsetzung EXT-01 bis EXT-06 abgeschlossen: alle 1534 Fälle über Gesamtlauf und gezielte Wiederholung abgedeckt; der erste Gesamtlauf war wegen eines anschliessend korrigierten Testspys rot. 336 native Kontrollen und sechs zusätzliche Schatten-Spawns, 66 Ansichten sowie begrenzte Leistungsprobe dokumentiert. Warn-/Aktivzeiten erhalten, Angriffscooldowns durch 1,15 geteilt. Menschliche Beurteilung EXT-07 bleibt offen; genaue Nachweise und Grenzen in godot/TESTING.md.

## Beschlossener Sandbox- und Testmodus – 31.10.2026

Der Nutzer beauftragt einen getrennten Sandbox-Modus mit allen 20 vorhandenen Runden, beiden Bossen, regulären Dauern und vollständigem Katalog der tatsächlich registrierten Power-ups. Die Sandbox verwendet dieselben Modelle für Gegner, Fähigkeiten, Kollisionen und Runden. Explizite unbegrenzte Währung, frei wählbare Stufen/Ladungen, Unsterblichkeit, F1-Testoberfläche, Timer-/Gegnerpause, Spieler-/Spieltempo und gültige Apfel-/Längenkontrollen sind beauftragt. Sandbox-Tod und Rundenabschluss führen zu eigenen Auswahlmöglichkeiten ohne normalen Zufallsshop. Normale Spielstände, Highscores, Guthaben und Präferenzen bleiben getrennt; alle Testoptionen enden beim Verlassen. SBX-01 bis SBX-06 erfassen Umsetzung und technische Nachweise, SBX-07 die spätere menschliche Beurteilung. SBX-01 bis SBX-06 technisch abgeschlossen: 1429/0 in 65 Suiten, 2717 native Kontrollen ohne Fehler und 41 gesichtete Bilder. Begrenzte Leistungs-/Nodeprobe und alle Grenzen stehen in godot/TESTING.md. Die allgemeine menschliche Freigabe SBX-07 sowie der Auftrag für Commit, Push und Merge folgten am 31.10.2026 durch «commit push and merge»; Veröffentlichung unter GIT-17. Konkrete nicht genannte Testmethoden und Geräte bleiben ohne Nachweis.

## Gezielte Fehlerkorrekturen Runde3 und Runde18 – 30.10.2026

Der Nutzer beauftragt ausschliesslich echte Vier-Richtungs-Bewegung des Verfolgers und die Profilierung/Optimierung der Gravitationsaktivierung. Keine neue Mechanik beschlossen. REPAIR-01 schliesst die nachgewiesene geometrische Spawnfalle der untersten horizontalen Ankerreihe aus; Planung/Tempo/Kollision und der vorherige starre Drehtransform bleiben erhalten. REPAIR-02 bündelt nur die nachweislich teure Gravitationsdarstellung und ersetzt den wiederholten Standort-Körperfilter durch eine gleichwertige Ankersperrmaske. Warn-/Feldzeiten,3×3-Kern,40Statusfelder, sechs Designs und alle übrigen Systeme erhalten. Tatsächliche technische Ergebnisse und Grenzen in [godot/TESTING.md](godot/TESTING.md), Abschlussstatus in TODO.md; menschliche Prüfung REPAIR-04 separat offen. Kein Commit/Push/Merge für diesen Auftrag.

## Freigegebene Ablösung des Python-Prototyps – 30.10.2026

Der Nutzer bestätigt Godot4/GDScript als aktuelles Spiel und beauftragt, den nachweislich ungenutzten Python/Pygame-Prototyp vollständig zu entfernen. Prüfung:15 versionierte Python-Dateien bestehen ausschliesslich aus altem Einstieg, Spielpaket und dessen Tests; keine Godot-/Build-/Automatisierungsabhängigkeit. Nur diese Dateien, Pygame-Anforderung und alte Python-Editorstartkonfiguration werden entfernt. Lokale Godot-/Dokumentationsprüfwerkzeuge, originale persönliche Highscores und alle Godot-Skripte/Tests/Assets bleiben erhalten. Git-Historie und historische Testergebnisse werden nicht umgeschrieben. CLEAN-01/CLEAN-02 und GIT-12 in TODO.md erfassen Prüfung, Bereinigung, Regression und ausdrücklich autorisierten Commit/Push/Merge. Die früheren Referenzerhalt-/Ablösesperren unten beschreiben den damaligen Stand und sind für diese freigegebene Bereinigung überholt; daraus wird keine zusätzliche menschliche Detailprüfung abgeleitet.

## Historischer Beschluss zur technischen Umstellung – 23.10.2026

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

### Beschlossene Verfolger-Drehkorrektur – 30.10.2026

Der Nutzer beauftragt ausschliesslich die Verfolgerdarstellung in Runde3: flüssig drehen ohne Schrumpfen/Wachsen oder Körperverformung, vier Drehrichtungen, schnelle Wechsel und Brettränder/Ecken in sechs Welten prüfen. Ein chaserspezifischer Renderpfad ersetzt den automatischen Fit in wechselnde Rechteckgrössen durch starre lokale Körpermasse und vorhandene Winkel-/Zentrumsinterpolation. Modelle,4×2/2×4-Kollision, Geschwindigkeit, KI, gemeinsame Bewegungsinterpolation und alle anderen Systeme bleiben erhalten. CHASER-01/CHASER-02 technisch abgeschlossen:983/0 Gesamttests und3433/0 native Kontrollen über sechs Welten, konstante Körpermasse und Randkorrektur unter einer Zelle in den geprüften Fällen. Menschliche Beurteilung CHASER-03 separat offen; ausdrücklich kein Commit/Push/Merge.

### Beschlossene flüssigere Gegnerbewegung – 30.10.2026

Der Nutzer bestätigt das funktionierende Ausgangsspiel und beauftragt ausschliesslich eine grafische Verbesserung aller vorhandenen beweglichen Gegner einschliesslich beider Bosse, Projektile und Kreaturen. Das bisherige Schlangenprinzip (vorherige/aktuelle Rasterposition und zeitbasierter Zwischenstand) wird in einer gemeinsamen reinen Präsentationskomponente verwendet. Warn-/Gefahrflächen bleiben autoritativ, Teleports und Lifecyclewechsel bewusst abrupt, bestehende Designs und sämtliche Spielregeln unverändert. MOTION-01 bis MOTION-03 technisch abgeschlossen:843/0 Gesamttests,79042/0 native Gegner- und3859/0 native Mainkontrollen; Modelle/Balance/Navigation/Input/DB/Display/Snake unverändert. Allgemeine menschliche Freigabe MOTION-04 separat dokumentiert. Neuer lokaler Branch feature/smooth-enemy-motion auf968f7b3. Die anschliessende ausdrückliche Nachricht «commit, push and merge» vom30.10.2026 bestätigt gemäss AGENTS allgemeine Prüfung/Zufriedenheit (MOTION-04) und autorisiert GIT-10 nach den laufenden technischen Abschlussprüfungen; konkrete menschliche Detailmethoden/Geräte nicht genannt.

### Beschlossenes Arcade-Redesign – 27.10.2026

**Anschliessende Nutzerfreigabe:** «commit, push and merge» bestätigt gemäss AGENTS die allgemeine Prüfung/Zufriedenheit mit dem aktuellen Stand und beauftragt die Veröffentlichung unter GIT-08. ARC-05 ist für diese allgemeine Abnahme abgeschlossen; konkrete Personen, Geräte, Dauer und Einzelmethoden wurden nicht genannt. Die nachfolgenden damaligen offenen Abnahmestände bleiben als Entwicklungsverlauf erhalten.

**Technischer Stand:** ARC-01 bis ARC-04 abgeschlossen:644 automatische Tests,5730 native Animationskontrollen und8684 native Gesamtansichtskontrollen/46 finale Bilder erfolgreich; Anzeige-/F11-/Speicherproben und begrenzte Präsentationsmessung dokumentiert. ARC-05 bleibt für menschliches Erscheinungsbild/Spielgefühl und eigene Monitore/DPI/Plattformen offen. Bedienung/Architektur in [godot/GRAPHICS.md](godot/GRAPHICS.md), tatsächliche Grenzen in [godot/TESTING.md](godot/TESTING.md). Keine Veröffentlichung vorgenommen.

Der neue Nutzeranhang beauftragt ein einheitliches hochwertigeres Interface, typgerechte Präsentationsanimationen aller 18 bestehenden Gegner in sechs Welten, gespeicherte Grafikoptionen mit Fenster/randlosem/unterstütztem exklusivem Vollbild, Auflösungen, VSync und F11. Das vorhandene 24×20-Raster bleibt rechteckig mit exakt quadratischen Zellen. Brett, HUD und rein dekorative Themenränder passen sich dem verfügbaren Fenster an, einschliesslich Live-Resize und breiten Formaten. Vorhandene Spielmechaniken, Gegner-KI, Kollisionsregeln, Skins/Welten, Modi und Datenbanken bleiben erhalten; keine neuen Gegner, Bosse oder Spielregeln. Umsetzung/technische Nachweise ARC-01 bis ARC-04, menschliche Beurteilung ARC-05 separat. Lokaler Branch feature/arcade-redesign; keine Commits, Pushes oder Merges beauftragt.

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
- **Aktueller Stand:** Godot: flache Schlange ohne Leuchten, runder Körper, schmaler Schwanz, Mund-/Apfel-/Verdauungseffekte; unabhängige Muster-, Farb- und Hintergrundauswahl. Ruhiges Raster, Interpolation und begrenzte Partikel bleiben erhalten. Automatisierte Tests und native KI-Bild-/Performanceprüfung; menschliche Beurteilung offen. Der frühere Pygame-Stil bleibt nur als historischer Entwicklungsstand in Git nachvollziehbar.
- **Planungsstatus:** Festgelegt für die beauftragte Designanpassung; weitere Gestaltung offen.
- **Entwicklungsstatus:** Abgeschlossen für die beauftragte technische Überarbeitung; Abnahme und Skalierungsprüfung offen.
- **Spätere Beschlüsse:** Weitere Gestaltung offen; aktueller Designbeschluss siehe oben.

## 3. Benutzeroberfläche und Menüs

**Temporäre Testhilfe – 27.10.2026:** Der Nutzer beauftragt eine frei wählbare Startrunde zum Testen, die nach Fertigstellung einfach entfernbar sein soll. Separater Hauptmenübutton mit Runde 1–20, frischer Schlange und Guthaben null. Eigene Hilfsdatei mit Abschaltschalter und markierten Anbindungen; keine neue dauerhafte Spielmechanik oder Speicherung. Umsetzung/Prüfung DEV-01 in TODO.md; [Entfernungsanleitung](godot/ROGUELIKE.md#temporäre-startrundenauswahl).

**Freigegebene Menüanpassung – 26.10.2026:** Der anschliessende Nutzerauftrag ersetzt den direkten Roguelike-Startbutton durch die Auswahl über das vollständig anklickbare SNAKE-Banner. Klassisch/Roguelike werden markiert gewählt, ins Hauptmenü übernommen und in der vorhandenen Einstellungsdatei gespeichert. Play startet die gewählte Variante. Roter Apfel und goldene Apfelmünze kennzeichnen Rundenäpfel/Guthaben konsistent im HUD und Rundenabschluss. Dies ändert keine Rundendauern, Apfelzählung oder Spielregeln. Konkrete Prüfung und Status: MENU-01/MENU-02 in TODO.md.

- **Bereich:** Menüführung, Einstellungen und Bedienbarkeit.
- **Aktueller Stand:** Godot bietet Hauptmenü, Spiel, Pause, Game Over, Highscores, Einstellungen, Auswahl Klassisch/Roguelike, Runden-HUD, Shop und eigenen Sieg. Drei Geschwindigkeiten derselben Snake-Mechanik; Menüführung per Maus/Tastatur automatisiert und mit synthetischen nativen Eingaben geprüft. Godot verwendet native Controls. Die ausschliessliche Python-VSCode-Startkonfiguration ist mit dem Prototyp abgelöst; aktuelle menschliche Editor-/Spielprüfung noch offen.
- **Planungsstatus:** Festgelegt für die bestehenden Menüs; weitere Arbeiten offen.
- **Entwicklungsstatus:** Abgeschlossen für den automatisiert geprüften Menüumfang; echte Bedienung weiterhin offen.
- **Spätere Beschlüsse:** Offen; noch keine Erweiterung eingetragen.

## 4. Gegner

### Beschlossene Warnungs-, Elektro- und Fake-Apfel-Anpassung – 30.10.2026

Der Nutzer beauftragt ausschliesslich drei gezielte Änderungen: Keine visuellen normalen Bewegungsvorschauen oder roten Körper-Kollisionsraster mehr, weiterhin gelbe Spezialangriffswarnungen einschliesslich Rammbockbahn; Elektrokäferentladung als abgeschnittener6×6-Bereich inklusive unverändertem2×2-Körper; Fake-Äpfel ziehen einmalig ein vorhandenes Guthaben ab, minimal0, statt die Schlange zu verkürzen. Logische Kollisionsfelder, Bewegungsplanung/-interpolation, alle anderen Angriffsmuster/-zeiten, Bossmechaniken und Shop bleiben erhalten. ADJUST-01 bis ADJUST-04 technisch abgeschlossen:959/0 Gesamttests, finale103/0 Warnungs-/Motion-/BossArtfälle sowie native532/0 und5231/0; Grenzen und Rendererdiagnosen in godot/TESTING.md. Menschliche Beurteilung ADJUST-05 und separat beobachtete Diagnose einer unveränderten Garten-Partikelfunktion ADJUST-06 offen. Vorhandene uncommittete Shopgrundlage bleibt erhalten; kein Commit/Push/Merge für diesen Auftrag.

**Nutzerfreigabe vom28.10.2026:** «commit push and merge» bestätigt gemäss AGENTS allgemeine Prüfung/Zufriedenheit mit Maschinenwurm10, Chaos-Hydra20 und Wurmreparatur und autorisiert GIT-09. BOSS-04/HYDRA-04/WORM-03 sind für diese allgemeine Abnahme abgeschlossen. Konkrete Personen, Geräte, Dauer oder Einzelmethoden wurden nicht mitgeteilt; die nachfolgenden offenen Abnahmestände vom27.10. bleiben als Verlauf erhalten.

### Beschlossene Maschinenwurm-Reparatur – 27.10.2026

Während der Endbossbearbeitung meldete der Nutzer Festfahren und vollständiges Einschliessen beim Maschinenwurm. Der zusätzliche Auftrag gibt gezielte Vollkörper-Routenplanung, Stillstandserkennung und sichere angekündigte Wiederherstellung sowie eine stärkere Erreichbarkeits-/Fluchtprüfung vor kritischer Bewegung und Angriffen frei. Raster,60s, drei Phasen, Angriffstypen und sechs bestehende Designs/Animationen bleiben erhalten; Hydra, andere Gegner und Kernsteuerung werden durch diese Reparatur nicht geändert. WORM-01/WORM-02 technisch abgeschlossen:16 Navigations-/9 Recovery-Appfälle, finale796/0 Gesamtsuite und6421/0 native Wiederherstellungskontrollen/88 Bilder; Fehlerrepros und begrenzte60s-/CPU-Proben in godot/TESTING.md. Menschliche Prüfung WORM-03 separat offen. Keine Git-Veröffentlichung.

### Beschlossener finaler Boss – 27.10.2026

Der neue Nutzeranhang konkretisiert Runde20 als **Chaos-Hydra**: 4×4-Zentralkörper, drei unabhängig bewegliche2×2-Köpfe und dekorative verbundene Hälse bei unverändertem24×20-Raster. Die Kopfrollen sind vorgewarnte endliche Flächen, feste gezielte Projektilbahnen sowie begrenzte endliche Verfolger/Blockfelder. Zentrale Koordination erlaubt in Phase1 normalerweise einen, in Phase2 zwei und in Phase3 drei gleichzeitig angreifende Köpfe mit Caps und gemeinsamer Fluchtprüfung. Etwa3s überspringbares Intro, danach genau60s Überleben ohne Boss-HP; Phasen bei40/20s Rest. Sechs eigene Weltformen, passendes HUD, pausierbare Animationen und sequenzielle Auflösung vor besonderem Endbildschirm sind beauftragt. Äpfel/Guthaben bleiben erhalten, keine Runde21. HYDRA-01 bis HYDRA-03 technisch abgeschlossen auf feature/chaos-hydra-boss:33/24/14 neue Fälle, finale796/0 Gesamt,1019908 Raster-/6921 nativeArt-/3859 nativeMainkontrollen erfolgreich. Menschliche Prüfung HYDRA-04 separat offen. Der spätere Maschinenwurm-Reparaturauftrag ist oben getrennt erfasst; klassischer Modus unverändert. Keine weiteren Mechaniken oder Git-Veröffentlichungen.

### Beschlossener erster Boss – 27.10.2026

Der neue Nutzeranhang beauftragt ausschliesslich Runde10 mit dem Maschinenwurm: ungefähr sieben verbundene3×3-Segmente inklusive Kopf und Schwanz, Verfolgung und vollständige Rasterkollisionen. Überspringbares2–3s-Intro ohne Spielerbewegung/Kollision/Timer, danach genau60s Überleben ohne Boss-Lebenspunkte. Bei40s Rest kommen angekündigte endliche Laser hinzu, bei20s höheres Tempo, häufigere Laser und angekündigte temporäre Felder mit Fluchtprüfung. Sechs eigene Weltformen, passende Animationen und Boss-Überlebensanzeige sind beschlossen. Normale Startschlange, Äpfel/Guthaben, Pause/Cleanup und normaler Abschluss→11 bleiben erhalten. BOSS-01 bis BOSS-03 technisch abgeschlossen auf feature/machine-worm-boss; menschliche Beurteilung BOSS-04 separat. Runde20 bleibt ohne konkretisierten Endboss; keine weiteren Mechaniken oder Git-Veröffentlichungen beauftragt.

**Technischer Abschluss:** BOSS-01 bis BOSS-03 implementiert und geprüft:700/0 automatische Tests,997/0 native Bossdarstellungskontrollen und3724/0 native Gesamtansichtskontrollen mit63 Bildern; zusätzliche Raster-/Zeitgrenz- und begrenzte CPU-Proben in [godot/TESTING.md](godot/TESTING.md). Aufbau, drei Phasen und zentrale Parameter in [godot/BOSS.md](godot/BOSS.md). Menschliche Fairness-/Gestaltungsbeurteilung BOSS-04 offen; keine Boss-Git-Veröffentlichung.

### Beschlossene letzte normale Gegner – 27.10.2026

**Anschliessende Nutzerfreigabe:** «commit push and merge» bestätigt gemäss AGENTS Prüfung/Zufriedenheit mit dem aktuellen Stand und autorisiert die Veröffentlichung unter GIT-07. END-03 ist für diese allgemeine Abnahme abgeschlossen; konkrete Personen, Geräte, Dauer und Einzelmethoden wurden nicht genannt. Die nachfolgende damalige offene Abnahme bleibt als Entwicklungsverlauf erhalten.

Der neue Nutzeranhang konkretisiert Runde 17 als 2×2-Brandstifter mit häufigen angekündigten, zusammenhängenden und endlichen Feuerflächen; Runde 18 als 3×3-Gravitationskern mit vorgewarntem Positionswechsel und nicht stapelbarem Snake-Temposchub ausschliesslich im aktiven Kopfkontaktfeld; Runde 19 als langsamen 2×2-Beschwörer mit selbstständig verfolgenden, vorgewarnten und endlichen kleinen Kreaturen. Aktive Rundenzeit steigert die Beschwörungshäufigkeit bei fester Maximalzahl. Alle drei erhalten sechs passende Weltformen und thematische Effekte. Raster, Input-Queue, bisherige Gegner, Skins/Hintergründe, Rundendauern und klassischer Modus bleiben erhalten. END-01/END-02 technisch abgeschlossen:569 automatische Tests,15 unabhängige Grenzkontrollen und 1122 native Kontrollen erfolgreich;52 gezielte Gravitationsbild-Nachkontrollen separat,45 finale Bilder. Grenzen in godot/TESTING.md, neue menschliche Beurteilung END-03 offen. Runde 10/20 weiterhin für spätere Bosse reserviert; der Endboss wird nicht mitbeauftragt. Keine Commits, Pushes oder Merges.

### Beschlossene Gegner für Runden 12–16 – 27.10.2026

**Anschliessende Nutzerfreigabe:** «commit push and merge» bestätigt gemäss AGENTS Prüfung/Zufriedenheit mit dem aktuellen Stand und autorisiert die Veröffentlichung unter GIT-06. LATE-03 ist für diese allgemeine Abnahme abgeschlossen; konkrete Personen, Geräte, Dauer und Einzelmethoden wurden nicht genannt. Die nachfolgende damalige offene Abnahme bleibt als Entwicklungsverlauf erhalten.

Der aktuelle Nutzeranhang gibt genau fünf weitere Typen frei: 2×2-Elektrokäfer mit angekündigter kurzer elektrischer Nachbarschaftsfläche (maximal 4×4 einschliesslich Körper); beweglicher 2×2-Projektiljäger mit geradlinigen unabhängigen Rastergeschossen; richtungsabhängig 3×2/2×3 grosser Rammbock mit vorgewarntem festem Sturmkorridor; eigene Schatten-Schlange ab Länge fünf mit Apfelsuche/Wachstum ohne Spielerguthaben; langsamer 2×2-Illusionist mit mehreren endlichen, unterscheidbaren falschen Äpfeln, die drei Schwanzsegmente bis mindestens Startlänge entfernen. Alle erhalten sechs thematische Darstellungen bei identischer Mechanik, zentrale Parameter und passende Tests. Bestehende Gegner/Mechaniken und Hintergrundassets bleiben erhalten. LATE-01/LATE-02 technisch abgeschlossen: 517 automatische Tests, 17 unabhängige Grenzkontrollen und 1637 native Kontrollen/92 Bilder erfolgreich; Grenzen in godot/TESTING.md. Neue menschliche Abnahme LATE-03 separat offen. Runde 10/20 weiter ohne Bossimplementierung; 17–19 bleiben ohne Gegner. Kein Commit, Push oder Merge beauftragt.

**Freigabe des aktuellen Stands – 27.10.2026:** «commit push and merge» bestätigt gemäss AGENTS die Prüfung/Zufriedenheit des Nutzers und beauftragt die Veröffentlichung einschliesslich Testhilfe. ADV-03, REWORK-04 und SPIDER-02 sind damit für die allgemeine Abnahme abgeschlossen; Einzelmethoden, Geräte, Dauer und prüfende Personen wurden nicht genannt. Die nachfolgenden damaligen offenen Abnahmestände bleiben als Verlauf erhalten. Git-Ergebnisse: GIT-05 in TODO/JOURNAL.

### Beschlossene Netzspinnenänderung – 27.10.2026

Der neue Nutzerauftrag vergrössert ausschliesslich Runde-9-Spinne auf 2×2 echte Rasterfelder und mehr zusammenhängende, sichtbare, kurzlebige Netzflächen in allen sechs Welten. Die frühere Abbiegesperre wird vollständig durch einen kurzen Bewegungsstopp der ganzen Schlange ersetzt: zunächst 0,75 s, danach 0,5 s Immunität gegen erneutes Festkleben. Spinne/andere Gegner und Rundentimer laufen weiter; Spinnenkontakte mit jedem ruhenden Segment sind tödlich. Während Pause stehen auch Stopp-/Immunitätstimer und Spinne still. SPIDER-01 technisch umgesetzt und geprüft: 469 automatische Tests sowie 328 native Kontrollen/32 Bilder erfolgreich; menschliche Beurteilung SPIDER-02 offen. Frühere Netzsperren-Beschlüsse bleiben historisch erhalten; übrige Gegner und Testhilfe werden nicht neu beauftragt.

### Beschlossene Überarbeitung – 27.10.2026

Der neue Nutzeranhang konkretisiert die vorhandenen Typen: Mine/Käfer/Bombe 2×2 Rasterfelder, Verfolger gedreht 4×2 mit neuem länglichem Design, Teleportgeist 3×3; Bombe mit angekündigter 4×4-Explosion und korrekter Randbehandlung. Käfer und Apfeldieb erhalten doppeltes bisheriges Tempo. Frosttempo wird vollständig durch zunächst 0,3 s verzögerte Richtungswechsel bei unverändertem Bewegungstempo ersetzt. Netzsperren müssen zuverlässig bei aktiven Kopfkontakten auslösen; gemeinsame Steuerungseffektverwaltung ist beauftragt. Runde 7 und 11 erhalten nach 20 aktiven Sekunden einen zweiten unabhängigen Wächter beziehungsweise Pilz. Bestehende Weltvarianten, Raster, übrige Mechaniken und temporäre Testhilfe bleiben erhalten; keine neue Bossmechanik oder weitere Gegnertypen. REWORK-01 bis REWORK-03 technisch abgeschlossen: 454 automatische Tests sowie 1498 native Darstellungsprüfungen/80 Bilder erfolgreich. Menschliche neue Balanceprüfung REWORK-04 offen. Dieser Beschluss ersetzt die kleineren Körper und den Frosttemposchub der nachfolgenden historischen Beschlüsse; frühere Nachweise bleiben erhalten. Aktueller Aufbau: [godot/ENEMIES.md](godot/ENEMIES.md).

### Beschlossene Gegner für Runden 6–9 und 11 – 27.10.2026

Der neue Nutzeranhang beauftragt Frostgeist (6), Laserwächter (7), Teleportgeist (8), Netzspinne (9) und Giftpilz (11). Festgelegt sind kurzlebige Frostfelder mit begrenztem Temposchub, abwechselnde angekündigte Laserreihen/-spalten, markierte und erneut sicherheitsgeprüfte Teleportziele, kurze Netzsperren mit bereinigter Input-Queue sowie schrittweise angekündigte Giftwolken. Jeder Typ erhält sechs passende Weltvarianten; Mechaniken und Raster bleiben pro Welt identisch. Sicherheitsprüfungen für lange Schlangen, Pause, Bereinigung und zentral konfigurierbare Werte gehören zum Auftrag. Gegner 1–5 und Runde 10 werden nicht verändert. Keine Bossmechanik, Kombinationen, Shop oder Power-ups beschlossen.

ADV-01/ADV-02 sind technisch umgesetzt und geprüft: 420 automatisierte Tests, 1124 native Darstellungsprüfungen und 79 Bilder; neue Formen/Effekte durch KI betrachtet. Konkrete Aufgaben ADV-01 bis ADV-03 in TODO.md. Verhalten, Parameter und manuelle Prüfung: [godot/ENEMIES.md](godot/ENEMIES.md); tatsächliche technische Ergebnisse und Grenzen: [godot/TESTING.md](godot/TESTING.md). Menschliche Beurteilung der neuen Schwierigkeit bleibt separat ADV-03 offen. 10/20 sind weiterhin nur für spätere Bosse reserviert, 12–19 bleiben ohne Gegner. Kein Commit, Push oder Merge für diesen Auftrag.

### Beschlossene Balanceanpassung – 26.10.2026

**Anschliessende Freigabe:** Der Nutzer bestätigt mit «push commit and merge» gemäss AGENTS seine Prüfung/Zufriedenheit und beauftragt die Veröffentlichung des aktuellen Gegnerstands. BAL-03 ist für diese allgemeine Abnahme abgeschlossen; konkrete Geräte, Einzelmethoden oder Testdauer wurden nicht genannt und werden nicht daraus abgeleitet. Git-Ergebnisse werden unter GIT-04/JOURNAL nachgetragen.

Der Nutzer bestätigt funktionierende, aber zu einfache Gegner und beauftragt grössere Figuren sowie deutlich höheres Tempo beziehungsweise kürzere Angriffszyklen. Umsetzung BAL-01/BAL-02: zentrale 35-%-Darstellung, mobile Geschwindigkeit +50 %, häufigere Käferkurven und kurze vorausschauende Verfolgung. Mine wechselt ihre Position häufiger mit 1,1 s Vorwarnung; die Bombe kündigt neun Kreuzfelder an und zählt drei Sekunden herunter. Bestehende Rastertrefferzellen bleiben sichtbar und fair, kleine dekorative Überhänge erzeugen keine Nachbartreffer. Rundendauern, Schlangensteuerung, Apfelzählung, Skins und Welten bleiben unverändert; keine neuen Typen oder Mechaniken. Tatsächliche neue Tests werden in TESTING/JOURNAL dokumentiert; menschliche Beurteilung dieser neuen Werte bleibt BAL-03. Kein Commit, Push oder Merge.

### Beschlossene Gegner für Runde 1–5 – 26.10.2026

Der neue Nutzeranhang beauftragt genau einen Typ pro früher Runde: 1 Stachelmine mit angekündigter Standortverlagerung, 2 langsamer Wanderkäfer mit Randumkehr, 3 langsamer kardinaler Verfolger, 4 Zeitbombe mit sichtbarem Countdown/kleiner angekündigter Fläche, 5 ungefährlicher Apfeldieb ohne Abzug gesammelten Guthabens. Faire freie Spawns, Vorwarnung, Pausenstopp und vollständige Bereinigung an Übergängen sind Teil des Auftrags. Ein zentrales Balance-Modul hält Geschwindigkeiten, Intervalle, Sicherheitsabstand und Warnzeiten. Gegnerlogik und Darstellung sind getrennt; alle fünf erhalten eigene Varianten für die sechs bestehenden Welten. Kernregeln/Queue, Skins, Hintergründe und Raster bleiben erhalten.

Umsetzung und Prüfstand: ENEMY-01 bis ENEMY-04 in TODO.md; Architektur, Parameter und manuelle Anleitung in [godot/ENEMIES.md](godot/ENEMIES.md). Runden 6–20 bleiben vorerst ohne Gegner; keine Bossmechanik, Kombinationen, Shop oder Power-ups freigegeben. Konkrete weitere Typen und Bossverhalten bleiben offen. Kein Commit, Push oder Merge im Gegnerauftrag.

- **Bereich:** Freigegebenes Gegnersystem für alle normalen Runden1–9 und11–19 sowie Bosse in10/20.
- **Aktueller Stand:**18 normale Verhaltensklassen mit108 Weltvarianten sowie Maschinenwurm/Chaos-Hydra in10/20 mit je sechs eigenen Bossformen. Director und Controller verbinden Effekte, Boss-Intro/-HUD, temporäres Gravitationstempo und Apfelereignisse. Gezielte Wurmreparatur technisch geprüft; Ergebnisse und Grenzen in godot/TESTING.md.
- **Planungsstatus:** Alle normalen Gegnertypen und beide Bosse festgelegt; keine weiteren Typen vorausgewählt.
- **Entwicklungsstatus:** Alle normalen Gegner und Maschinenwurm technisch geprüft; auf Nutzerauftrag wurde die zwischenzeitliche rasterfeste Maschinenwurm-Kurvendarstellung zunächst auf den ersten Comic-Importstand mit sieben 126×126-Segmentplatten zurückgesetzt (BOSS-COMIC-03). BOSS-COMIC-04 ersetzt die inneren Platten durch eine geteilte Textur entlang des vorhandenen Pfads. Der anschliessende Feinschliff BOSS-COMIC-05 (geglättete Kurven, Gelenk-Overlay und bündige Rohranschlüsse) wurde auf Nutzerauftrag wegen des schlechten visuellen Ergebnisses zurückgenommen; aktuell gilt wieder BOSS-COMIC-04. Dessen fokussierte Renderer-Regression besteht mit 34 Tests, darunter 12 Renderer-Frames. Native Runde 10/20 und Sichtprüfung bleiben offen. Nachweise und Grenzen in godot/TESTING.md; gemeinsame menschliche Bossbeurteilung BOSS-04 weiterhin offen. Historisch: Ursprünglich ENEMY-01 bis ENEMY-03 technisch abgeschlossen (361 Tests/499 native Kontrollen). Anschliessende Balanceänderung BAL-01/BAL-02 ebenfalls technisch geprüft: 375 automatisierte Tests, 360 native Pixelprüfungen und Hauptszene mit 697 Kontrollen/50 Bildern erfolgreich. Nutzer meldete vorherige Gegner funktionierend, aber zu einfach; damaliges menschliches Spielgefühl der neuen Werte BAL-03 offen.
- **Spätere Beschlüsse:** Weitere Mechaniken erst mit eigenem Auftrag konkretisieren.

## 5. Power-ups und Fähigkeiten

### Beschlossene sieben Fähigkeiten – 31.10.2026

Der Nutzer konkretisiert Frostwelle/Zeitlupe (Selten), Schockwelle/Rückspulung (Episch) sowie Phönix/Raubtier/Doppelgänger (Legendär), jeweils mit drei Stufen und vorgegebenen Preisen und Wirkungen. Die aktiven Tasten 1–6 folgen dieser Reihenfolge ohne Phönix; Taste 7 ist reserviert. Shift bleibt Graben, Phönix passiv. Beauftragt sind selektive Gegneruhren ohne globale Engine-Skalierung, ein begrenzter tatsächlicher Bewegungs-/Grabtiefenverlauf, sichere Rückspulung/Wiederbelebung und ein unabhängiger Apfelsammler. Bestehende dynamische 4%-Preise, Glück, Produkte, Runden, Bosse und der klassische Modus bleiben erhalten. ABIL-01 bis ABIL-06 sind technisch abgeschlossen: finale Gesamtsuite mit 1330 bestandenen und 0 fehlgeschlagenen Fällen in 61 Suiten, native Prüfungen mit 745/0 und 5340/0 sowie 70 gesichteten Bildern, begrenzte normale Leistungsprobe mit 576/0. Details und Leistungsgrenzen stehen in [TESTING](godot/TESTING.md). Die allgemeine menschliche Freigabe ABIL-07 und der Auftrag für Commit, Push und Merge folgten am 31.10.2026 durch «commit push and merge»; Veröffentlichung unter GIT-16. Konkrete nicht genannte Testmethoden und Geräte bleiben ohne Nachweis. Keine weiteren Produkte beauftragt.

### Beschlossene Balance von Graben und Apfelmagnet – 31.10.2026

Der anschliessende Nutzerauftrag verstärkt ausschliesslich Graben und reduziert die Magnetreichweite. Graben erhält auf Stufe 1/2/3 jeweils 3/5/8 Felder unter der Oberfläche und auf Stufe 4 weiterhin fünf aktive Sekunden. Die vier Stufen erlauben 2/2/3/3 Verwendungen pro Runde, zu jedem neuen Rundenstart vollständig aufgefüllt und als verbleibende Verwendungen im HUD sichtbar. Shift, Körperanimation und alle bisherigen Kollisionsregeln bleiben erhalten. Der Magnetradius beträgt neu 1/2/3 Rasterfelder als Kreis; sichtbarer Flug zum Kopf und die zwei zusätzlichen Prozentpunkte Goldchance auf Stufe 3 bleiben erhalten. Grundpreise von Graben (10/14/18/24) und Apfelmagnet (4/6/10) sowie die dynamische Preisformel bleiben unverändert. Dieser Beschluss ersetzt nur die entsprechenden früheren Balancewerte in den folgenden historischen Aufträgen. Aktuelle Regeln stehen in [SHOP](godot/SHOP.md), Aufgaben und Nachweise in [TODO](TODO.md) und [TESTING](godot/TESTING.md). Keine weiteren Funktionen oder Gitaktionen beauftragt.

### Beschlossene dynamische Preise und Graben – 31.10.2026

Der Nutzer beauftragt für alle Power-ups `ceil(Grundpreis × (1 + 0.04 × (anstehende Runde - 1)))`, beim Öffnen des Shops eingefroren und zentral konfigurierbar. Bestehende Grundpreise und Seltenheitsgewichte bleiben erhalten. Graben ergänzt als epische fünfte Fähigkeit vier Stufen mit Grundpreisen 10/14/18/24, Aktivierung über linke oder rechte Shift-Taste und einer Nutzung pro Runde: 2/4/6 Rasterfelder, Stufe 4 fünf aktive Sekunden. Der Kopf wechselt zuerst die Ebene, Körperteile folgen ihrem Verlauf; Oberflächengefahren treffen nur oberirdische Segmente. Unterirdische Selbstkollision und gefährliches Auftauchen sind trotz Schild tödlich. Portal und Steuerung bleiben funktionsfähig; unterirdisch kein Apfelsammeln oder Magnetflugfortschritt. Die konkrete Verbindung mit laufendem Magnetflug, Statusfeldern und bestehenden Kollisionsfrühabbrüchen wird gezielt geprüft. Aufgaben PRICE-01/BURROW-01 bis BURROW-04, Architektur in [SHOP](godot/SHOP.md), tatsächliche Ergebnisse/Grenzen in [TESTING](godot/TESTING.md). Keine weiteren Fähigkeiten oder Gitaktionen beauftragt.

### Erste konkret freigegebene Fähigkeiten – 30.10.2026

Der Nutzer beauftragt ausschliesslich Schutzschild(Selten/Blau,6/8/12Äpfel) und Wandportal(Gewöhnlich/Grau,5/6/11Äpfel), jeweils drei Stufen. Schild: einmal Gegnerschutz, abStufe2Selbstschutz, abStufe3Regeneration nach20aktivenSekunden und kurze kontrollierte Trefferimmunität. Portal:1/2/unbegrenzte Übertritte, rastergenau mit einzeln folgenden Körpersegmenten und unveränderter Zielkollision. Beide nutzen die vorhandenen Definitionen, Stufen/Ladungen, Wallet und Shopauswahl; keine weiteren Fähigkeiten, kein Reroll oder neue Audio-/Speicherarchitektur. Sechs thematische Effekte und HUD-Ladungs-/Regenerationsanzeige gehören zum Auftrag. Konkrete Aufgaben PU-01 bis PU-04, Architektur/Preise in [godot/SHOP.md](godot/SHOP.md), tatsächliche Nachweise/Grenzen in [godot/TESTING.md](godot/TESTING.md). Keine Commit-/Push-/Mergefreigabe für diese neue Aufgabe.

### Beschlossene Glück-/Magnet-Erweiterung – 30.10.2026

Der aktuelle Auftrag ergänzt Glück (Selten,7/9/16Äpfel) und Apfelmagnet (Gewöhnlich,4/6/10Äpfel), jeweils maximal drei Stufen. Glück gibt10/10/20%Goldchance, abStufe2 die vorgeschlagenen höheren Shopchancen und aufStufe3 nochmals einFünftel mehr für höhere Seltenheiten. Magnetradius2/4/6 nach Rastermittelpunktdistanz, Stufe3 zusätzlich2Prozentpunkte Goldchance. Ein echter Goldapfel ersetzt normales Futter, gibt5bestehendeWährungseinheiten, zählt und wächst einmal. Sichtbarer reservierter Flug zum interpolierten Kopf, Belohnung erst bei Ankunft, keine Fake-Anziehung/Doppelentnahme. Schild/Portal und übrige Systeme erhalten. Auslegung/Tabellen in [SHOP](godot/SHOP.md), technische Nachweise/Grenzen in [TESTING](godot/TESTING.md), Aufgaben LUCK-01 bis LUCK-04. Keine weiteren Produkte, keine Gitaktionen beauftragt.

### Historischer Beschluss zur Shopgrundlage – 30.10.2026

Der Nutzer beauftragt ausschliesslich technische Grundlage und vollständige Shopoberfläche zwischen erfolgreich abgeschlossenen Runden1–19, einschliesslich Boss10. Nach20 bleibt der Sieg, Classic ohne Shop. Drei feste einzigartige Angebote ohne Neuwürfeln, vorhandene Apfelwährung, fünf Seltenheiten Gewöhnlich54,95%/Selten30%/Episch12%/Legendär3%/Galaktisch0,05%, Resource-Definitionen und zentrale Kauf-/Besitz-/Lifecycleverwaltung sind festgelegt. Konkrete Power-ups, Wirkungen, Preise, maximale Stufen und weitere Eigenschaften einzelner Typen entwirft der Nutzer später; Produktionspool deshalb leer. Keine tatsächlichen Spieleffekte oder weiteren Gameplayfunktionen freigegeben. Technische Umsetzung SHOP-01 bis SHOP-04, menschliche Beurteilung SHOP-05 separat. Neuer lokaler Branch feature/roguelike-shop-foundation aufc7a08cb8, keine Commit-/Push-/Mergefreigabe für diese neue Arbeit.

- **Bereich:** Künftige Arbeiten an Power-ups und Fähigkeiten.
- **Aktueller Stand:** Zwölf ausdrücklich freigegebene Produkte. Die bisherigen fünf sind allgemein freigegeben; die neuen sieben mit fester Leiste sind unter ABIL-01 bis ABIL-06 technisch geprüft. Die allgemeine menschliche Freigabe ABIL-07 liegt seit dem Gitauftrag vom 31.10.2026 vor; konkrete nicht belegte manuelle Methoden bleiben offen. Nachweise und Grenzen in godot/TESTING.md; Veröffentlichung unter GIT-16.
- **Planungsstatus:** Schutzschild, Wandportal, Glück, Apfelmagnet, Graben, Frostwelle, Zeitlupe, Schockwelle, Rückspulung, Phönix, Raubtier, Doppelgänger und dynamische Preise konkret festgelegt; weitere Power-ups/Wirkungen offen.
- **Entwicklungsstatus:** Historische Shopgrundlage SHOP-01 bis SHOP-04 mit923automatischenTests sowie882ShopView-/3528Mainkontrollen abgeschlossen; damaligeGrundlage ohneSpielwirkung. Die vier später freigegebenen Wirkungen sind separat unter PU/LUCK dokumentiert. Menschliche Beurteilung SHOP-05 offen; bekannte Ressourcenwarnung SHOP-06 bleibt separat.
- **Spätere Beschlüsse:** Weitere Definitionen/Wirkungen über diese zwölf hinaus entscheidet der Nutzer; keine zusätzlichen Typen oder Preise vorauswählen.

## 6. Spielmodi

### Beschlossene kürzere Rundendauern – 26.10.2026

Der Gegnerauftrag ersetzt die ursprünglichen Zeiten ausdrücklich: Runden 1–5 je **20 s**, 6–9 und 11–19 je **40 s**, 10/20 je **60 s**. Insgesamt **740 s / 12:20 Minuten** aktive Spielzeit. Zentrale Konfiguration bleibt RoundSchedule; Pause, manuelle Übergänge und Sieg nach 20 bleiben erhalten. Bossflags 10/20 bedeuten weiterhin keinen implementierten Boss. Runde 1–5 verwenden die oben beschlossenen Gegner, 6–20 bleiben leer. Das zuvor freigegebene klassische Spiel und die gespeicherte Banner-Moduswahl bleiben bestehen.

### Beschlossenes Roguelike-Grundsystem – 26.10.2026

Historischer Grundsystem-Beschluss vor dem Gegnerauftrag: **Roguelike – 20 Runden** als zusätzlicher Modus neben klassischem Snake. Ursprünglich 1–5 je 30 Sekunden, 6–9/11–19 je 60 Sekunden, 10/20 je 90 Sekunden; durch den neueren Beschluss oben ersetzt. Die letzten beiden sind intern als Bossrunden markiert. Sichtbarer bildratenunabhängiger Timer, Rundenäpfel, Gesamtäpfel und getrenntes verfügbares Guthaben sind umgesetzt. Pause, Tod und Abschluss stoppen den Countdown. Die nächste Runde beginnt ausschliesslich nach Spieleraktion mit drei Startsegmenten, neuer freier Nahrung, leerer Queue und zurückgesetzten Effekten. Guthaben bleibt im laufenden Durchlauf erhalten; ein neuer Run setzt es zurück. Nach Runde 20 folgt ein eigener Sieg, keine Runde 21.

Der zentrale RoundManager und der Rundenplan sind von Regeln, Wallet und UI getrennt. Das Guthaben liegt nur im Arbeitsspeicher dieses Durchlaufs; keine neue Save-Datei oder Fortsetzung nach App-Ende beschlossen. Der Rundenabschluss ist ein späterer Shop-Einstiegspunkt. Langfristiges Ziel laut Auftrag: Gegner/Herausforderungen je Runde, Bosse in 10/20 und Käufe mit Äpfeln zwischen Runden. Die ersten fünf Gegnertypen wurden inzwischen separat konkretisiert; Fähigkeiten, Preise und zusätzliche Siegbedingungen bleiben offen. Keine neuen Maps oder Änderungen an Skins/Welten/Queue/Kernkollisionsregeln.

ROUND-01 bis ROUND-03 technisch umgesetzt und geprüft: **272 Godot-Tests**, native UI-Prüfung bei drei Grössen sowie integrierter Lauf aller 20 Runden mit synthetischen Zeitschritten und Eingaben. Dies ist kein menschlich gespielter 18:30-Minuten-Durchlauf; ROUND-04 bleibt offen. Umsetzung lokal auf `feature/roguelike-rounds`, kein Commit, Push oder Merge. Architektur, genaue Zeiten und manuelle Anleitung: [godot/ROGUELIKE.md](godot/ROGUELIKE.md); Nachweise und Grenzen: [godot/TESTING.md](godot/TESTING.md).

- **Bereich:** Klassischer Modus und beschlossenes Roguelike-Rundensystem.
- **Aktueller Stand:** Klassisches Snake erhalten; Roguelike-Grundsystem implementiert und technisch geprüft. Einfach/Normal/Schwer bleiben Geschwindigkeiten der Snake-Mechanik.
- **Planungsstatus:** Festgelegt für das 20-Runden-Grundsystem; konkrete spätere Inhalte offen.
- **Entwicklungsstatus:** Abgeschlossen für ROUND-01 bis ROUND-03; menschliche Abnahme und spätere Systeme offen.
- **Spätere Beschlüsse:** Weitere Gegner-/Bossmechaniken, konkrete Power-up-Wirkungen und weitere Modi erst nach ausdrücklicher Konkretisierung umsetzen. Die jetzt beschlossene Shopgrundlage ist separat in Abschnitt5 erfasst.

## 7. Maps und Level

- **Bereich:** Spätere Planung von Spielfeldern, Umgebungen und Leveln.
- **Aktueller Stand:** Ein festes Raster mit 24 × 20 Zellen ist vorhanden; keine zusätzlichen Maps oder Levelsysteme implementiert.
- **Planungsstatus:** Noch nicht besprochen für Erweiterungen.
- **Entwicklungsstatus:** Nicht begonnen für Erweiterungen dieses Bereichs.
- **Spätere Beschlüsse:** Offen; kein Map- oder Levelkonzept vorausgewählt.

## 8. Highscores und Datenbank

- **Bereich:** Dauerhafte Ergebnisverwaltung und Datenspeicherung.
- **Aktueller Stand:** Godot verwendet eine echte lokale SQLite-Datenbank mit Namen, Punkten und UTC-Zeitstempel; Top10, stabile Sortierung, Rekord, Validierung und Fehlerbehandlung automatisiert geprüft. Das ursprüngliche Schema bleibt nach Ablösung des Python-Prototyps erhalten. Godot speichert unter `user://highscores.sqlite3` und übernimmt vorhandene alte Einträge bei Bedarf einmalig lesend; die persönliche Quelldatenbank bleibt erhalten. Alle Geschwindigkeiten des klassischen Modus teilen dieselbe Rangliste. Roguelike schreibt dort keine Ergebnisse oder Guthaben; seine Zähler gelten nur für den aktuellen Run. Eigener menschlicher Neustart-/Speichertest des aktuellen Stands noch nicht nachgewiesen.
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

- Alle normalen Typen für1–9/11–19 und beide Bosse für10/20 sind konkret beauftragt; weitere Mechaniken erst separat beschliessen. Neue menschliche Boss-/Reparaturbeurteilung bleibt offen.
- Power-up- und Fähigkeitenkonzept festlegen.
- Roguelike-Inhalte und allfällige weitere Spielmodi über das beschlossene Rundengrundsystem hinaus festlegen.
- Das beauftragte Arcade-Redesign auf eigenen Geräten beurteilen (ARC-05); weitere grafische Ideen bleiben offen.
- Map- und Levelkonzept festlegen.
- Sound- und Musikkonzept festlegen.
- Weitere Erweiterungen festlegen.
- Projektlizenz und schulischen Abschlussrahmen klären.

Beschlüsse werden erst eingetragen, sobald Robin und Silvan sie tatsächlich getroffen und mitgeteilt haben. Erst danach entstehen passende konkrete Aufgaben in TODO.md.
