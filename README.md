# Snake 2.0 – Informatik-Schulprojekt

**Shop-/Balanceanpassung03.11.2026:** «Nächste Runde» ist beim Shopeintritt und Fortsetzen0,5 s gesperrt. Ein Gratis-Reroll für alle, vier Portalstufen, zentral günstigere Preise und langsamere Gegner: [Regeln und Speicherkompatibilität](godot/SHOP_BALANCE.md).


## Musik und visuelle Akzente

Flammen, statisches Feld, kosmisches Leuchten, schwarzes Loch, Schild und Bosslichter reagieren subtil auf die tatsächliche Musikposition. Die sechs Welten sowie Menü und Shop besitzen passende Lichtakzente. Spieltempo, Gefahren, Eingaben und Apfelaufnahme bleiben unabhängig vom Takt.

Unter **Einstellungen → Grafik → Musiksynchronisierte Effekte** lassen sich die Akzente dauerhaft ein-/ausschalten. Vorhandene Skin-/Hintergrundschalter werden weiter beachtet. Musik-Mute lässt den internen Rhythmus weiterlaufen; eine Spielpause hält die Darstellung an. Crunch/Gold sind um3dB angehoben, gewöhnliche Menüklänge um6dB abgesenkt; Klangdateien und Kasse bleiben unverändert. [Technik, Tempi und Grenzen](godot/MUSIC_SYNC.md).

## Musik und Soundeffekte

Das Spiel enthält zehn eigens erzeugte Musikstücke für die sechs Welten, beide Bosse, Hauptmenü und Shop sowie35 Soundeffekte für Sammeln, Käufe, Gegner und Fähigkeiten. Die Stücke sind ungefähr62–80 Sekunden lang und wiederholbar; Musikwechsel blenden über0,85 Sekunden über. Alles ist bereits im Projekt enthalten, ohne Audio-Downloads oder Python zur Spielzeit.

Unter **Einstellungen → Audio** oder **Pause → Audio-Einstellungen** lassen sich Gesamt-, Musik- und Effektlautstärke von0–100 % einstellen. Musik und Effekte können einzeln stummgeschaltet werden. Änderungen wirken sofort und bleiben gespeichert; Zurück aus dem Spiel führt zur weiterhin pausierten Partie. Ein begrenzter Playerpool und Sammel-Cooldowns verhindern laute Effektstapel bei Kosmischem Sog.

Äpfel verwenden eine kurze echte Bissaufnahme; goldene Äpfel ergänzen einen leisen Schimmer. Erfolgreiche Käufe und Upgrades spielen eine echte Registrierkassenaufnahme mit Glocke und Mechanikklacken. Tatsächlicher Tod spielt einmal einen fallenden Game-Over-Klang und blendet die Musik kurz zurück. Schild und Phönix lösen keinen Todeston aus. Musik und31 Effekte wurden durch Codex original komponiert/synthetisiert; vier Effekte verwenden nachgewiesene CC0-Aufnahmen von Anthousai und Tompalompa. Native Mixer-/Loopprüfungen belegen funktionierende digitale Wiedergabe; eine menschliche Hörabnahme auf Lautsprechern/Kopfhörern ist noch offen. [Audiosystem](godot/AUDIO.md), [Stücke und Herkunft](godot/assets/audio/README.md), [tatsächliche Prüfungen](godot/TESTING.md).


Robin und Silvan entwickeln als Zweiergruppe für den Informatikunterricht eine Snake-Adaption. Das Spiel entsteht von Grund auf neu; ein bestehendes Open-Source-Spiel wird nicht übernommen. OpenAI Codex unterstützt als KI-Agent und übernimmt den grössten Teil der Programmierung. Das Team hat wenig Programmiererfahrung; Aufbau und Änderungen sollen deshalb verständlich und nachvollziehbar bleiben. Robin und Silvan prüfen das Grundspiel gemeinsam; weitere Zuständigkeiten sind offen. Tatsächliche menschliche Beiträge und KI-Einsatz werden getrennt dokumentiert.

## Neue Schwierigkeit Extrem

Unter **Einstellungen → Schwierigkeit → Extrem** wählen. Die bisherigen Stufen Einfach, Normal und Schwer behalten ihre Werte; Extrem verwendet direkt das Schlangentempo von Schwer: **75 ms pro Feld**. In Classic gilt nur dieses Tempo. Im Roguelike sind Gegner schneller und ihre tatsächlichen Rasterkörper grösser. Normale Bewegung läuft mit Faktor 1,30, Projektile und Bossbewegung mit 1,20; Angriffspausen werden durch 1,15 geteilt. Warn- und aktive Gefahrenzeiten bleiben erhalten.

Zu Beginn jeder Roguelike-Runde erhält die Schlange **ein zusätzliches Körpersegment je gespartem Apfel**. Massgeblich ist das verbleibende Guthaben nach den Shopkäufen. Das Guthaben wird nicht verbraucht. Jede Runde startet erneut von der bisherigen Basislänge drei plus aktuellem Guthaben; Zusatzlängen werden nicht über Runden aufsummiert. Normale und goldene Äpfel wachsen während der Runde wie bisher.

Beispiele: 0/10/25/50 gesparte Äpfel ergeben 3/13/28/53 Startsegmente. Nur die tatsächliche Brettkapazität begrenzt die Länge: Auf 24×20 Feldern passen maximal 480 Segmente, also 477 zusätzliche. Eine zusammenhängende Startformation bleibt vollständig im Brett und besitzt einen gültigen nächsten Schritt, auch bei voller Belegung mit Freigabe des Schwanzfelds. Bei null Zusatzsegmenten bleibt die bisherige mittige Startpose erhalten.

Die **Rundendauer ist auf Extrem wieder identisch mit den übrigen Stufen**, auch bei beiden Bossen. Die frühere guthabenabhängige Bonuszeit und deren HUD sind entfernt. Der Shop zeigt **«Gesparte Äpfel: 15 → +15 Körpersegmente»** und aktualisiert die Vorschau nach jedem Kauf. Bei ausgeschöpfter Brettkapazität zeigt er die tatsächliche begrenzte Zusatzlänge.

In **Sandbox → Runden → Extrem-Startlänge testen** einen endlichen Testwert eingeben und **Testguthaben übernehmen** wählen. Er gilt ab dem nächsten Rundenstart beziehungsweise Neustart, verändert die laufende Schlange nicht nachträglich und ist von unbegrenzten Käufen getrennt. **Testwert deaktivieren** entfernt ihn; ohne Testwert gibt es dort keine Zusatzsegmente. Ein reiner Timerreset verändert die Körperlänge nicht. Beim Verlassen der Sandbox werden Testwert und Optionen entfernt.

Gegnerwerte und Schwierigkeitsauswahl bleiben erhalten: [ENEMIES.md](godot/ENEMIES.md#extrem--02112026). Aktuelle Tests und offene menschliche Prüfung: [TESTING.md](godot/TESTING.md#extrem-startlänge-statt-bonuszeit--02112026--xlg-01-bis-xlg-03).

## Sandbox: Runden und Fähigkeiten direkt testen

Im Hauptmenü **Sandbox** wählen; derselbe Einstieg steht in der Modusauswahl. Unter **Runden** eine der 20 Kacheln anklicken. Namen, Dauern und Gegner stammen aus dem regulären Spiel: Runde 10 startet den Maschinenwurm, Runde 20 die Chaos-Hydra einschliesslich ihrer normalen Intros. Enter/Leertaste überspringt wie bisher das Intro. Die temporäre bisherige Rundenauswahl bleibt zusätzlich erhalten und startet weiterhin einen gewöhnlichen Roguelike-Test.

**F1** öffnet und schliesst während einer Sandbox-Sitzung das Testmenü. Spieler, Gegner, Projektile, Rundenuhr, Fähigkeiten und Spielanimationen pausieren im offenen Menü. Tabs und Scrollposition bleiben bei Käufen erhalten. Die vier Bereiche bieten:

| Bereich | Funktionen |
| --- | --- |
| Runden | Alle 20 regulären Runden, Neustart, vorherige/nächste Runde, Countdown anhalten und zurücksetzen. |
| Power-ups | Alle 21 registrierten Produkte nach Seltenheit; Stufe wählen, kaufen, maximieren, deaktivieren, Ladungen auffüllen, Abklingzeit löschen und aktive Effekte beenden. Globale Schaltflächen bearbeiten alle Produkte. |
| Spieler | Unsterblichkeit, gesamtes Spieltempo 0,25×/0,5×/1×/1,5×/2×, separates Schlangentempo, Länge 3–479, normale und goldene Äpfel an gültigen freien Positionen. |
| Gegner | Bewegung und Angriffe gemeinsam pausieren/fortsetzen, Gegner entfernen oder reguläre Besetzung neu erzeugen; vorhandene normale Typen gezielt hinzufügen, höchstens acht gleichzeitig. Bosse werden über ihre vollständigen Runden getestet. |

Das Guthaben zeigt **∞** über einen ausdrücklichen Sandbox-Schalter. Käufe verwenden dieselben Definitionen und angezeigten regulären Preise, ziehen aber keine Äpfel ab. Im normalen Roguelike bleiben drei zufällige Angebote, Preise und Währung unverändert. Galaktisch enthält Kosmischer Sog, Unaufhaltsam und Schwarzes Loch, unabhängig über Stufe 0/1 oder Reset schaltbar. Später registrierte Produkte erscheinen automatisch im Sandbox-Katalog.

Unsterblichkeit ist anfangs **eingeschaltet**. Sie verhindert tödliche Gegner-, Geschoss- und Gefahrenkontakte vor dem Verbrauch von Schild oder Phönix. Bei Wand-/Selbstkontakt wählt die bestehende Bewegungsregel eine gültige Ausweichrichtung; ist der Kopf vollständig eingeschlossen, wird ein zusammenhängender Körper gleicher Länge auf dem Brett neu angeordnet. Keine überlappenden oder ausserhalb liegenden Segmente. Nach dem Ausschalten gelten sofort die normalen Regeln. Ein vollständig gefülltes Brett führt zum Sandbox-Abschluss.

Power-up-Stufen bleiben bei Rundenwechseln erhalten. Rundennutzungen werden aufgefüllt; verbrauchte Phönixleben und die normale Zeitlupen-Abklingzeit werden dabei nicht erstattet. Mit **Ladungen auffüllen** beziehungsweise **Abklingzeit löschen** lassen sie sich ausdrücklich zurücksetzen. Graben zeigt seine tatsächlichen Restnutzungen aus dem bestehenden Grabmodell. **Aktivieren** im Panel verwendet denselben Fähigkeitspfad wie die aktuell eingestellte Taste; Zeit läuft erst nach dem Schliessen weiter. Rückspulung benötigt weiterhin einen echten ausreichend langen und sicheren Bewegungsverlauf.

Die separate Einstellung **Spielgeschwindigkeit** skaliert die Sandbox gemeinsam. Die Fähigkeit Zeitlupe wirkt zusätzlich nur auf ihre regulären Ziele. Die Countdown-Pause und der Countdown-Reset verändern nur die Rundenuhr; Gegnerangriffe und Bossphasenuhren laufen weiter. Die Bossanzeige zeigt deshalb die tatsächliche Phase. F1 pausiert hingegen alles. Die reguläre Begrenzung von Nachholschritten bei langen Frames bleibt erhalten.

Tod und Rundenende besitzen eigene Sandbox-Bildschirme mit Neustart und Rundenauswahl; kein normaler Shop oder Highscoreeintrag. **Sandbox verlassen** entfernt alle Testoptionen, Stufen und Effekte. Es werden weder Sandbox-Besitz noch Unsterblichkeit oder Tempo in Classic/Roguelike übernommen und keine Sandbox-Auswahl in den normalen Einstellungen gespeichert. Hintergründe und Skins werden wie bisher über die normalen Einstellungen gewählt. Technische Nachweise und offene menschliche Prüfungen: [godot/TESTING.md](godot/TESTING.md).

## Godot: Warnanzeigen, Elektrozone und Fake-Äpfel

Anpassung vom **30.10.2026**: Gewöhnliche Gegner- und Bossbewegungen zeigen keine Zielraster, roten Körper-Kollisionsrahmen oder Richtungspfeile mehr. Gegner und flüssige Animationen bleiben sichtbar, Kollisionen unverändert. Spezialangriffe werden weiterhin gelb angekündigt, auch Rammbockbahnen, Projektile, Laser und Bossangriffe. Der Elektrokäfer entlädt eine maximal6×6 grosse Zone inklusive seines2×2-Körpers. Fake-Äpfel ziehen einmalig einen Guthabenapfel ab, minimal0, ohne Länge oder Punkte zu verändern. Details: [godot/ENEMIES.md](godot/ENEMIES.md); Prüfungen und Grenzen: [godot/TESTING.md](godot/TESTING.md).

## Roguelike später fortsetzen und weiter einkaufen

Normale Roguelike-Runs speichern den zuletzt erreichten Shop automatisch in `user://roguelike_run.json`. Im Roguelike-Hauptmenü öffnet **Run fortsetzen – Runde N** genau diesen Shop mit Guthaben, Besitz und Angeboten. Unterbrochene laufende Runde erneut spielen; **Neuer Run** fragt vor dem Ersetzen nach. Endgültiger Tod/Sieg beendet den Speicherstand, freiwilliges Hauptmenü/Schliessen nicht. Sandbox/Classic, Highscores und Einstellungen bleiben getrennt. Details: [Run-Checkpoints](godot/RUN_CHECKPOINTS.md).

Sind alle aktuell vorhandenen Karten gekauft, erscheint kostenlos ein neues Angebotsset. Das benötigt keinen Schicksalswürfel und verbraucht keinen Gratis-Reroll. Maximierte Produkte bleiben ausgeschlossen; ist alles ausgebaut, erscheint **Alle Power-ups vollständig aufgewertet!**. Teilweise gekaufte Sets bleiben bis zum Abschluss beziehungsweise manuellen Reroll erhalten.

<a id="godot-power-up-shop-und-21-fähigkeiten"></a>

## Godot: Power-up-Shop und 22 Fähigkeiten

Neu vom **31.10.2026**: Alle folgenden Preise sind Grundpreise. Im Shop wird für die anstehende Runde einmalig `max(1, ceil(Grundpreis × (1 + 0.04 × (Runde - 1)) × 0.85))` berechnet und angezeigt. Ein Shop nach Runde 4 verkauft also für Runde 5; ein Grundpreis von 10 kostet dort seit03.11.2026 mit15-%-Reduktion10 Äpfel. Preis und Angebot bleiben bis zum Verlassen, einem Schicksalswürfel-Reroll oder dem vollständigen Kauf des Sets fest. Glück verändert weiterhin nur Chancen.

Nach überlebten Runden1–19 öffnet der **POWER-UP-SHOP**, nach Boss10 erst nach dessen bestehender Abschlussanimation. Der Shop hält das Spiel an, zeigt das vorhandene Apfelguthaben und besitzt drei feste Angebotsplätze sowie eine Besitzübersicht. **Nächste Runde** funktioniert ohne Kauf; Neuwürfeln erfordert Schicksalswürfel. Nach20 bleibt der finale Sieg, Classic ohne Shop.

**Schutzschild** (Selten/Blau, Stufenpreise 6/8/12 Äpfel) und **Wandportal** (Gewöhnlich/Grau, vier Grundpreise5/6/9/16 Äpfel) bleiben erhalten. Der Schild schützt einmal vor Gegnern/Angriffen, ab Stufe 2 auch vor Selbstkontakt und lädt ab Stufe 3 nach 20 aktiven Spielsekunden nach. Das Portal erlaubt 1/2/3 Ladungen beziehungsweise unbegrenzte Grenzübertritte auf Stufe4, ohne Rundennachfüllung; Kopf und Körper folgen rastergenau auf die Gegenseite. HUD zeigt Ladungen und Schildladezeit.

**Glück** (Selten/Blau, Preise 7/9/16 Äpfel) und **Apfelmagnet** (Gewöhnlich/Grau, 4/6/10 Äpfel) bleiben erhalten. Glück gibt je nach Stufe 10/10/20 % Goldchance und verbessert seit der Anpassung vom02.11.2026 auf jeder Stufe die folgenden Shopangebote. Seit der Balancinganpassung vom 31.10.2026 zieht der Magnet echte Äpfel aus 1/2/3 Feldern kreisförmiger Reichweite sichtbar zum bewegten Kopf; erst bei Ankunft gibt es Guthaben. Stufe 3 addiert weiterhin 2 Prozentpunkte Goldchance, gemeinsam maximal 22 %. Ein metallisch goldener Apfel gibt 5 Guthabenäpfel, zählt als ein gesammelter Apfel und wächst beim Spielerfang um ein Segment. Beim Magnetfang folgt das Wachstum im nächsten gültigen Rasterschritt. Fake-Äpfel bleiben unverändert. Glück und Apfelmagnet haben maximal drei Stufen, bleiben über Runden erhalten und entfallen danach aus dem Angebot. Ein neuer Durchlauf setzt alles zurück. Preise, genaue Shopchancen und Architektur: [godot/SHOP.md](godot/SHOP.md); Nachweise/Grenzen: [godot/TESTING.md](godot/TESTING.md).

| Shop-Seltenheit | Ohne Glück | Glück1 | Glück2 | Glück3 |
| --- | ---: | ---: | ---: | ---: |
| Gewöhnlich | 54,95 % | 47,95 % | 40,90 % | 30,80 % |
| Selten | 30 % | 32,50 % | 35 % | 38 % |
| Episch | 12 % | 15 % | 18 % | 23 % |
| Legendär | 3 % | 4,50 % | 6 % | 8 % |
| Galaktisch | 0,05 % | 0,05 % | 0,10 % | 0,20 % |

Die Profile gelten einzeln für alle drei neu erzeugten Angebote. Fehlt eine kaufbare Seltenheit, werden die Gewichte proportional auf verbleibende Seltenheiten verteilt. Bereits sichtbare Angebote bleiben beim Kauf unverändert; alle danach erzeugten Angebote nutzen sofort die neue Glückstufe. Mit Schicksalswürfel können die Angebote gezielt neu gezogen werden. Die Sandbox behält den direkten Katalog und bietet zusätzlich einen getrennten Zufalls-Testshop; ausgewählte Glückstufen verwenden dieselbe zentrale Konfiguration.


**Schicksalswürfel** (Episch/Violett, maximal3 Stufen, Grundpreise10/14/19 Äpfel mit bestehender Rundenskalierung) ermöglicht zusätzliche manuelle Rerolls. **Gratis neu laden** ist einmal pro Shopbesuch für alle verfügbar; danach kostet jeder weitere Reroll mit Würfel je Stufe5/3/1 Äpfel. Ohne Würfel gibt es keinen weiteren manuellen Reroll. Kosten stehen auf dem Button; Geldmangel oder ausgeschöpfter Katalog deaktivieren ihn. Alle Karten werden mit aktuellem Glück neu gezogen, Besitz/Upgrades bleiben erhalten. Ein Upgrade reduziert sofort die Kosten, schenkt aber keinen weiteren Gratis-Reroll. In der Sandbox im Tab **Power-ups** Stufe wählen und **Testshop · 30 Äpfel** oder **Testshop · ∞ Äpfel** öffnen; das Testguthaben ist getrennt. **Zurück zur Sandbox** startet keine neue Runde.

**Graben** ist episch/violett, kostet als Grundpreis unverändert 10/14/18/24 Äpfel und hat vier Stufen. Mit **Shift** aktiviert ihr einen Tunnel über 3/5/8 Felder, ab Stufe 4 über fünf aktive Sekunden. Pro Runde stehen auf den vier Stufen 2/2/3/3 Verwendungen bereit; zu Beginn jeder neuen Runde werden sie vollständig aufgefüllt. Der Kopf taucht zuerst ab und wieder auf; die Körpersegmente folgen. Eine dunkle Silhouette bleibt sichtbar, das HUD zeigt die aktuelle Grabentaste, verbleibende Verwendungen und Reststrecke beziehungsweise Countdown. Shift ist die Standardtaste; sie lässt sich unter **Einstellungen → Tastenbelegung** ändern. Oberirdische Restsegmente bleiben verwundbar. Selbstkontakt unterirdisch und gefährliches Auftauchen sind auch mit Schild tödlich. Wandportal und Richtungswechsel funktionieren weiter. Unterirdisch werden echte und Fake-Äpfel nicht eingesammelt; auch ein schon fliegender Magnetapfel wartet bis zum Auftauchen. Ein neuer Run setzt den Besitz zurück.

**Sieben neue Fähigkeiten, 31.10.2026:** Alle besitzen drei kaufbare Stufen. Die Preise unten sind Grundpreise; die bestehende dynamische Steigerung gilt auch hier.

| Standardtaste | Fähigkeit | Seltenheit | Grundpreise | Stufenwirkung |
| --- | --- | --- | --- | --- |
| 1 | Frostwelle | Selten | 7/10/14 | Radius 4/6/8 Felder, 2/3/4 s Frost, zwei Verwendungen pro Runde. Bosse werden um 25 % verlangsamt. |
| 2 | Zeitlupe | Selten | 8/11/15 | Gegner und Projektile 3/5/7 s lang 50 % langsamer; danach 20 s Abklingzeit. Schlange und Rundentimer bleiben normal schnell. |
| 3 | Schockwelle | Episch | 12/16/22 | Radius 3/5/7, 2/3/4 s Betäubung und sofortiges Entfernen zerstörbarer Projektile; zwei Verwendungen pro Runde. Bosse werden nicht betäubt. |
| 4 | Rückspulung | Episch | 12/17/23 | Einmal pro Runde 3/5/8 tatsächlich zurückgelegte Felder rückwärts abspielen. Nur ein sicherer vollständiger Zielkörper aus dem Verlauf verbraucht eine Ladung. |
| Passiv | Phönix | Legendär | 20/28/38 | Insgesamt 1/2/2 Wiederbelebungen pro Durchlauf; Stufe 3 zusätzlich 5 s Schutz nach jeder Wiederbelebung. Verbrauch bleibt bei Upgrades erhalten. |
| 5 | Raubtier | Legendär | 19/27/36 | Einmal pro Runde 3/5/8 s normale Gegner durch oberirdische Berührung besiegen. Bosse, Projektile und Gefahren bleiben gefährlich. |
| 6 | Doppelgänger | Legendär | 18/25/35 | Einmal pro Runde eine selbstständig Äpfel sammelnde Geisterschlange für 8/12/18 s; Stufe 3 ist 25 % schneller. Kein Wachstum der Spielerschlange. |

Die Fähigkeitenleiste zeigt sieben feste Plätze mit Symbol, Seltenheit, Stufe, Ladungen beziehungsweise Countdown. **1–6** (auch Num 1–6) sind die Standardtasten der aktiven Fähigkeiten; **7 bleibt reserviert**. Unter **Einstellungen → Tastenbelegung** lassen sich Frostwelle, Zeitlupe, Schockwelle, Rückspulung, Raubtier, Doppelgänger, Graben und Sprint jeweils einzeln belegen. Doppelbelegungen sowie Bewegungs-, Pause- und Escape-Tasten werden abgelehnt; Escape bricht eine laufende Auswahl ab. Die Belegung wird gespeichert und im HUD angezeigt; **Shift** für Graben und **Leertaste** für Sprint sind die bisherigen Standardwerte. In Menüs, Shop und Pause lösen Fähigkeitstasten nichts aus. Phönix besitzt keine Taste und greift erst nach einem nicht abgefangenen tödlichen Treffer; der Schild hat Vorrang. Stufen 1/2 besitzen dabei nur 0,15 s technischen Schutz. Fehlt ein sicherer Wiederbelebungsort, wird keine Ladung verschwendet.

Frost und Betäubung lassen Gegnerkörper weiterhin tödlich; aktive Projektile und Gefahren werden durch Frost nicht entfernt. Zeitlupe verlangsamt ausschliesslich die Gegnersysteme und kombiniert sich mit Frost ohne doppelte Skalierung. Rückspulung behält aktuelle Länge, Guthaben, gesammelte Äpfel und verbrauchte Ladungen; auch Graben-Verwendungen und Restbudget werden nicht zurückgesetzt. Der Doppelgänger sammelt echte normale/goldene Äpfel für 1/5 Guthaben und nutzt dieselbe eindeutige Apfelreservierung wie der Magnet. Alle temporären Effekte enden beim Rundenwechsel. Die Rundenladungen füllen sich auf; Zeitlupen-Abklingzeit und verbrauchte Phönix-Leben bleiben erhalten. Pause und Shop halten sämtliche Fähigkeitstimer an. Details und tatsächliche Testgrenzen stehen in [SHOP](godot/SHOP.md), [GRAPHICS](godot/GRAPHICS.md) und [TESTING](godot/TESTING.md).

**Zwei galaktische Dauerfähigkeiten, 02.11.2026:** **Kosmischer Sog** und **Unaufhaltsam** kosten je 25 Äpfel Grundpreis (bestehende Rundenteuerung), besitzen genau eine Stufe und bleiben nach Kauf ohne Taste/Ladungen/Abklingzeit aktiv. Beide können gleichzeitig ausgerüstet werden und verschwinden nach Kauf aus weiteren Angeboten. Die galaktische Seltenheitsstufe bleibt bei 0,05 % Grundgewicht mit den bestehenden Glücksverbesserungen; dieses Gewicht wird zwischen verfügbaren galaktischen Produkten geteilt.

Kosmischer Sog zieht jeden echten normalen/goldenen Apfel unabhängig von Entfernung schnell und sichtbar zum bewegten Kopf, auch während Graben und Bosskämpfen. Erst bei Ankunft gibt es unverändert 1/5 Guthaben; Wachstum durch den Sog endet bei 20 Segmenten inklusive Kopf (bereits vorgemerktes Wachstum zählt mit). Längere Körper bleiben erhalten und weitere Äpfel geben volles Guthaben; die gemeinsame Reservierung verhindert doppelte Fänge durch Magnet oder Geist. Der Nachfolgeapfel wird sofort angezogen. Fake-Äpfel bleiben unbeeinflusst. Unaufhaltsam zerstört normale Gegner bei tatsächlicher Berührung irgendeines Körpersegments für den Rest der Runde, entfernt berührte Projektile und ignoriert feindliche Flächen/Steuerungseffekte. Jeder echte Bosskörperkontakt zerstört den ganzen Boss; nach ungefähr zwei aktiven Sekunden erscheint er sicher wieder, bei Platzmangel wartet er. Phase und Rundentimer laufen weiter, kein vorzeitiger Sieg. Wände werden unbegrenzt mit dem bestehenden Körperübergang durchquert, ohne Portalladungen zu verbrauchen. **Selbstkollision bleibt immer tödlich, auch mit Schild, Phönix, Graben oder Sandbox-Unsterblichkeit.** Ein im selben Schritt frei werdendes Schwanzfeld bleibt legal. Tod/neuer Durchlauf setzt beide Passive zurück; Sandbox erlaubt unabhängiges Ein-/Ausschalten über Stufe 0/1 und Zurücksetzen. Cyan/violette Sogspuren, Körperschimmer und Kontaktimpulse ergänzen alle sechs Welten. Details: [SHOP](godot/SHOP.md), [Prüfungen](godot/TESTING.md).

**Sieben weitere Fähigkeiten, 02.11.2026:** Preise sind Grundpreise, die vorhandene Rundenteuerung gilt unverändert.

| Fähigkeit | Seltenheit | Grundpreise | Wirkung je Stufe |
| --- | --- | --- | --- |
| Sprint | Gewöhnlich | 4/6/9 | **Standardtaste Leertaste halten**: 1,5× aktuelles Tempo, 2/4/6 s Ausdauer; voll regeneriert nach8 aktiven Sekunden ohne Sprint. |
| Statisches Feld | Selten | 7/10/14 | Dauerhafter Kreis Radius2/3/4; normale Bewegung20/30/40 % langsamer, Bosse halb so stark. Projektile unverändert. |
| Apfelzüchter | Selten | 7/10/15 | Alle15/12/9 aktiven Sekunden ein zusätzlicher echter Apfel. Mehrere echte Äpfel und parallele Sog-/Magnetflüge möglich. |
| Feuerschweif | Episch | 11/15/20 | Verlassene Kopffelder brennen2 s; Gegner1/2/3 s betäubt, Bosse30 % langsamer. Körper und bestehende Angriffe bleiben gefährlich. |
| Schlangenkönig | Legendär | 19/27/36 | Jeder5./4./3. echte Apfel beschwört einen ungefährlichen goldenen Ablenkhelfer für5 s. Gold zählt als ein Apfel. |
| Zeitdieb | Legendär | 20/28/38 | Pro echter Einsammlung0,5/1/1,5 s weniger Restzeit; bei0 regulärer Shop. Keine Wirkung in Bossrunden10/20. |
| Schwarzes Loch | Galaktisch | 15 | Eine permanente Stufe: globale schnelle Anziehung normaler Gegner und ungefährliche Körperzerstörung; schwächere Bossanziehung. |

Alle sechs neuen Passiven benötigen keine Taste. Ihre Symbole und Sprintausdauer erscheinen im HUD ausserhalb des Bretts, auch kompakt. Die Leertaste behält im Bossintro ihre Überspringen-Funktion und wird in Menüs nicht als Sprint ausgewertet. Loslassen, Pause und Fokuswechsel beenden das Halten; verbleibende Ausdauer bleibt erhalten, auch über den Shop. Nach vollständiger Erschöpfung wird weiter regeneriert; zum erneuten Sprinten die Sprinttaste loslassen und erneut drücken. Jede Fähigkeit kann im Sandbox-Katalog unabhängig gekauft, aufgewertet, maximiert oder zurückgesetzt werden.

Zusätzliche Äpfel verwenden dieselbe Währung und normale/goldene Belohnungen1/5. Kosmischer Sog zieht sie gleichzeitig zum bewegten Kopf; eindeutige Reservierungen verhindern Doppelbelohnungen mit Magnet und Doppelgänger. Fake-Äpfel lösen weder Schlangenkönig noch Zeitdieb aus. Feuer betäubt, tötet aber nicht. Das Schwarze Loch entfernt normale Körper; bestehende Projektile/Flächen bleiben gefährlich. Beide Bosse behalten zusammenhängende Körper, Phasen und Angriffe. Mit Unaufhaltsam greift weiterhin dessen Bosszerstörung und sichere Wiederkehr; Selbstkontakt bleibt tödlich. Details/Prüfgrenzen: [SHOP](godot/SHOP.md), [TESTING](godot/TESTING.md).

## Godot: Chaos-Hydra – Finale in Runde 20

**Freigabe vom28.10.2026:** «commit push and merge» bestätigt gemäss AGENTS die allgemeine menschliche Prüfung/Zufriedenheit mit beiden Bosskämpfen und der Wurmreparatur und beauftragt deren Veröffentlichung (GIT-09). BOSS-04/HYDRA-04/WORM-03 sind für diese allgemeine Abnahme abgeschlossen; konkrete Prüfpersonen, Geräte, Dauer oder einzelne Methoden wurden nicht mitgeteilt.

Die **Chaos-Hydra** besitzt einen4×4-Körper und drei unabhängig bewegliche2×2-Köpfe: Zerstörung mit Gefahrenflächen, gezielte Projektile mit fester Flugbahn und Beschwörung endlicher kleiner Verfolger/Blockfelder. Nach einem überspringbaren3-s-Intro beginnen volle60s. Die Phasen **Erwachen**, **Chaos** und **Totales Chaos** erlauben bis zu einem, zwei und drei gleichzeitig angreifende Köpfe. Eine gemeinsame Steuerung begrenzt Gefahren und prüft Fluchtwege; sechs eigene Weltformen behalten dieselben Regeln.

**Teststart: Runde wählen → Runde20** startet direkt das Finale. Bei00:00 enden alle Gefahren sofort, die Köpfe lösen sich nacheinander auf und **ROGUELIKE ABGESCHLOSSEN / ALLE20 RUNDEN ÜBERLEBT!** erscheint mit Apfelsumme/Guthaben und Replay/Hauptmenü. Es gibt keine Runde21. Intro mit Enter/Leertaste überspringen, P/Esc pausiert auch die Auflösung. Aufbau/Parameter und manuelle Spielcheckliste: [godot/HYDRA.md](godot/HYDRA.md); tatsächliche Nachweise/Grenzen: [godot/TESTING.md](godot/TESTING.md). Allgemeine Nutzerfreigabe und gesonderter Veröffentlichungsauftrag siehe oben; nicht genannte Detailprüfungen bleiben ohne Nachweis.

## Godot: Maschinenwurm in Runde 10

Neu vom **27.10.2026**: Der erste Boss besteht aus sieben verbundenen **3×3-Segmenten** mit vollständigen Körperkollisionen und sechs eigenen Weltformen. Nach einem überspringbaren **2,4-s-Intro** gilt es, genau **60 Sekunden** zu überleben: Verfolgung, ab 40 s Rest zusätzlich angekündigte Laser, ab 20 s höheres Tempo und temporäre Gefahrenflächen. Die Anzeige **ÜBERLEBEN** leert sich mit der Zeit; der Boss hat keine Lebenspunkte. Äpfel, Guthaben, Pause, Todesanimation und der normale Übergang zu Runde 11 bleiben erhalten.

Direkt ausprobieren: **Hauptmenü → Teststart: Runde wählen → Runde 10**. Intro mit **Enter/Leertaste** überspringen, mit **P/Esc** pausieren. Aufbau, sechs Designs und zentrale Werte: [godot/BOSS.md](godot/BOSS.md). Technische Nachweise: [godot/TESTING.md](godot/TESTING.md). Die Umsetzung erfolgte auf `feature/chaos-hydra-boss`; Veröffentlichung und allgemeine Nutzerfreigabe vom28.10.2026 stehen unter GIT-09.

**Gezielte Reparatur:** Der Wurm plant jetzt mehrere vollständige Körperzustände voraus, erkennt Stillstand und prüft erreichbaren Fluchtraum auch direkt vor der Bewegung erneut. Unsichere Kombinationen aus Körper/Laser/Feldern werden verworfen. Bei fehlender Route blendet er ungefährlich aus und erscheint erst nach neuer vollständiger Spawnwarnung sicher wieder. Design, Phasen und60s bleiben erhalten; allgemeine Nutzerfreigabe siehe oben.

## Godot: Arcade-Redesign und Grafikoptionen

**Flüssige Gegnerbewegung, 30.10.2026:** Alle vorhandenen beweglichen Gegner und beide Bosse erhalten zeitbasierte Zwischenpositionen wie die Spielerschlange. Wurmteile, Hydra-Köpfe, Schattenkörper, Projektile und Kreaturen bleiben verbunden beziehungsweise unabhängig animiert. Designs und Spielregeln bleiben erhalten; Treffer und farbige Warn-/Gefahrfelder verwenden weiterhin die echten Rasterpositionen. Aufbau und Prüfungen: [GRAPHICS](godot/GRAPHICS.md), [TESTING](godot/TESTING.md). Neue menschliche Freigabe und Git-Veröffentlichung werden unter MOTION/GIT-10 in TODO/JOURNAL dokumentiert.

Neu vom **27.10.2026**: gemeinsames Arcade-Theme, animierte Buttons und Menüübergänge, übersichtlichere Panels und individuelle Animationen für alle 18 Gegner in ihren sechs Welten. Das 24×20-Brett nutzt mit quadratischen Zellen den verfügbaren Platz; breite Fenster zeigen HUD-Karten seitlich, kompakte Fenster eine obere Leiste. Die sechs Themenwelten setzen sich im dynamischen Randbereich fort.

Unter **Einstellungen → Grafik & Anzeige** stehen Fenster, randloses und unterstütztes exklusives Vollbild, passende Fensterauflösungen und VSync zur Auswahl. **F11** schaltet Vollbild/Fenster um und stellt die gemerkte Fenstergrösse wieder her. Anzeigeoptionen werden getrennt von Designs und Highscores gespeichert. Bedienung/Architektur: [godot/GRAPHICS.md](godot/GRAPHICS.md); tatsächliche Nachweise/Grenzen: [godot/TESTING.md](godot/TESTING.md). Mit «commit, push and merge» hat der Nutzer am27.10.2026 den aktuellen Stand allgemein freigegeben (ARC-05/GIT-08); konkrete Personen, Geräte, Dauer oder Einzelmethoden wurden nicht mitgeteilt.

**Folgeauftrag vom 04.11.2026: festes 16:9.** Die Godot-Referenzcanvas ist 1920×1080 (`canvas_items`, `keep`). Fenster- und Vollbildinhalte skalieren gleichmässig; abweichende physische Formate erhalten dunkle Seiten-/Oberbalken. Die sechs vorhandenen Weltbilder (1322×1190) werden vollständig und proportional eingepasst, nicht verzerrt oder beschnitten. Das 24×20-Raster wird weiterhin programmatisch auf dem tatsächlichen Spielfeld gezeichnet; die Bilddateien enthalten kein Raster. Die bisherige Fenster-/Vollbildbedienung sowie Spielmodi, Skins, Audio und Spielregeln bleiben erhalten. Details und Testgrenzen: [godot/GRAPHICS.md](godot/GRAPHICS.md), [godot/TESTING.md](godot/TESTING.md).

## Godot: Roguelike – 20 Runden

Klickt im Hauptmenü auf das gesamte **SNAKE-Banner** mit der Schlange, um **Klassisch** oder **Roguelike (20 Runden)** auszuwählen. Die Auswahl ist markiert und führt zurück ins Hauptmenü. Dort zeigt das Banner den gewählten Modus; **Spielen** startet ihn. Das Banner ist auch per Tastatur erreichbar. Die Auswahl bleibt in der vorhandenen `user://appearance.cfg` unter `[game] mode` gespeichert; ältere Dateien starten weiterhin klassisch. Bei einem Speicherfehler gilt die Auswahl für die Sitzung und eine Meldung informiert darüber.

Der klassische Modus und seine SQLite-Highscores bleiben erhalten. Im Roguelike überlebt ihr genau20 zeitgesteuerte Runden. Alle normalen Runden1–9 und11–19 enthalten jeweils einen eigenen Gegnertyp; Runde10 enthält den Maschinenwurm und Runde20 die Chaos-Hydra. Der Shop enthält die 21 oben beschriebenen Power-ups. Ein **roter Apfel** kennzeichnet die Rundenäpfel, eine **goldene Apfelmünze** das Guthaben, sowohl im HUD als auch auf dem Rundenabschluss.

| Runden | Dauer pro Runde |
|---|---|
| 1–5 | 00:20 |
| 6–9 | 00:40 |
| 10 | 01:00 Maschinenwurm; Timer erst nach dem Intro |
| 11–19 | 00:40 |
| 20 | 01:00 Chaos-Hydra; Timer erst nach dem Intro |

Das HUD zeigt Runde, Countdown, Rundenäpfel und Apfelguthaben je nach Fensterformat oberhalb oder seitlich des Spielfelds. Ein von der Spielerschlange gefressener Apfel wächst wie bisher um ein Segment und erhöht beide Apfelzähler genau einmal. Doppelgänger-Äpfel zählen und geben Guthaben, ohne Wachstum. Pause mit **ESC/P** hält auch den Timer an. Bei **00:00** stoppt das Spiel und öffnet nach Runden1–19 den Shop (nach10 zuerst die bisherige harmlose Bossauflösung). Dort könnt ihr beliebig lange bleiben; erst **Nächste Runde** startet nach kurzem Schliessen weiter.

Jede neue Runde beginnt mit der ursprünglichen Schlange aus **drei Segmenten**, Startrichtung rechts, gültiger Nahrung und leerem Eingabepuffer. Der Rundenapfelzähler startet bei null; das Guthaben bleibt im laufenden Durchlauf erhalten. Nach Runde 20 erscheint **SIEG!**, keine Runde 21. Eine nach allen verfügbaren Schutzfähigkeiten tatsächlich tödliche Kollision beendet den gesamten Durchlauf mit der vorhandenen Todesanimation. **Neuer Durchlauf** beginnt wieder bei Runde 1 und Guthaben null, auch beim Neustart aus der Pause.

Das Guthaben wird **im Arbeitsspeicher des aktuellen Durchlaufs** gehalten. Es wird nicht als klassischer Highscore gespeichert; eine Fortsetzung nach Schliessen der App ist nicht implementiert. Hauptmenü oder neuer Durchlauf beendet den bisherigen Run. Die Wahl von Skins, Hintergrund und Effekten bleibt wie bisher separat gespeichert.

Technischer Aufbau, Erweiterungspunkte und kurze manuelle Testanleitung: [godot/ROGUELIKE.md](godot/ROGUELIKE.md). Zentrale Zeiten und Bossflags stehen in `godot/scripts/roguelike/round_schedule.gd`. Keine Änderungen an Skins, Hintergrundwelten, Kollisionsregeln, Input-Queue oder bestehender Datenbank nötig. Tatsächliche Prüfnachweise und Grenzen: [godot/TESTING.md](godot/TESTING.md).

Der vorangegangene Stand mit Banner-Moduswahl bestand **296 Godot-Tests**; dessen Ergebnisse bleiben historisch in der Testdokumentation erhalten. Aktuelle Gegnerprüfungen stehen in [godot/TESTING.md](godot/TESTING.md). Ein vollständiger Durchlauf benötigt **12:20 Minuten aktive Spielzeit**, zuzüglich Boss-Intro, Pausen und Übergängen. Konkrete Langzeit-/Gerätemessungen werden nur dokumentiert, wenn tatsächlich durchgeführt.

### Gegner in Runde 1–5

| Runde | Gegner | Verhalten |
|---|---|---|
| 1 | Stachelmine | Zusammenhängende 2×2-Mine: vier angekündigte und danach vorübergehend tödliche Felder; wechselt den Standort. |
| 2 | Wanderkäfer | 2×2 Felder gross, doppelt so schnell wie vorher; angekündigte Kurven und Randumkehr berücksichtigen den ganzen Körper. |
| 3 | Verfolger | Vier Felder lang, zwei breit, mit eigenem Kopf/Körper/Ende. Dreht mit der angekündigten Bewegung und verfolgt vorausschauend. |
| 4 | Zeitbombe | 2×2-Körper, drei Sekunden Countdown; markiert Körper und umlaufenden Rand als 4×4-Explosion. Nur aktiv tödlich, am Brettrand abgeschnitten. |
| 5 | Apfeldieb | Läuft doppelt so schnell wie vorher zum Apfel. Bleibt 1×1 und ungefährlich; Diebstahl erzeugt nur neue Nahrung ohne Guthabenabzug. |

**Gelbe hohle Markierungen** kündigen Positionen oder den nächsten Schritt an; **rot umrandete Zellen** sind tödlich. Die Bombe zeigt ihre ganze spätere Fläche frühzeitig und hebt die letzten Countdownsekunden deutlicher hervor. Der Apfeldieb ist türkis markiert. Alle fünf Gegner erhalten je nach Welt eigene Formen und Motive; ihre Mechanik bleibt gleich.

Die neuen Grössen sind tatsächliche Rasterflächen und bestimmen Spawn, Bewegung, Warnung und Kollision. Der Verfolger ist seit03.11.2026 quadratisch2×2 Felder gross, auf Extrem3×3, und verfolgt auch diagonal mit gleicher Weggeschwindigkeit. Seine sechs Weltmotive bleiben erhalten. Neue Formen und Effekte behalten ihre Weltvarianten. Details und aktuelle Balancingwerte: [godot/ENEMIES.md](godot/ENEMIES.md).

Neue Gegner spawnen mit Abstand zum Kopf auf freien Feldern; ein inzwischen belegter Spawn wird vor Aktivierung verworfen. Fehlt bei einer langen Schlange sicherer Platz, wartet der Gegner. Pause stoppt Gegnerzeit und Animation; Abschluss, Tod oder Neustart entfernen Gegner und Angriffe. Balancingwerte stehen zentral in `godot/scripts/enemies/enemy_balance.gd`, Zeiten weiterhin in `round_schedule.gd`. Aufbau und manuelle Prüfung: [godot/ENEMIES.md](godot/ENEMIES.md).

### Neue Gegner in Runde 6–9 und 11 – 27.10.2026

**Temporäre Testhilfe:** Im Hauptmenü **Teststart: Runde wählen** anklicken, Runde 1–20 wählen und **Testrunde starten** drücken. Startet Roguelike mit frischer Schlange, vollem Rundentimer und Guthaben null direkt in der gewählten Runde. Normale nächste Runden funktionieren weiter; **Neuer Durchlauf** startet wieder bei 1. Auswahl und normal gewählter Spielmodus werden dadurch nicht gespeichert/verändert. Abschalten: `ENABLED = false` in `godot/scripts/dev/round_test_tools.gd`. Vollständige Entfernung: [Anleitung in ROGUELIKE.md](godot/ROGUELIKE.md#temporäre-startrundenauswahl).

| Runde | Gegner | Verhalten |
|---|---|---|
| 6 | Frostgeist | Hinterlässt verblassende Eisfelder. Frost verzögert Richtungswechsel zunächst um 0,3 s, für 1,6 s Statusdauer. Das Bewegungstempo bleibt unverändert. |
| 7 | Laserwächter | Warnt 1,15 s vor einer ganzen Reihe oder Spalte, feuert 0,5 s und wechselt die Achse. Ab Sekunde 20 erscheint ein zweiter unabhängiger Wächter. |
| 8 | Teleportgeist | Belegt 3×3 Felder und markiert alle neun Zielfelder 0,9 s lang. Ein inzwischen belegtes oder unsicheres Ziel wird verworfen. |
| 9 | Netzspinne | 2×2-Körper mit grösseren zusammenhängenden Netzen. Aktiver Kopfkontakt stoppt die ganze Schlange 0,75 s, danach 0,5 s Immunität. Spinne und Rundentimer laufen weiter; eingegebene Turns während Stopp werden verworfen. |
| 11 | Giftpilz | Kündigt drei Rasterringe schrittweise an; aktive Wolken verschwinden nach 4,4 s. Ab Sekunde 20 erzeugt ein zweiter Pilz eigene, überlappbare Wolken. |

Die Körper aller fünf neuen Gegner sind nach ihrer Spawnwarnung tödlich und entsprechend markiert. Neue Gefahren prüfen freien Platz und einen kurzen sicheren Ausweg; bei fehlendem Raum werden Angriffe verschoben oder ausgelassen. Das ist eine begrenzte technische Sicherheitsprüfung, keine Garantie für jede spätere Spielerroute. Jeder Typ besitzt sechs eigene Weltvarianten mit passenden Effekten; die Mechanik bleibt identisch. Runde 10, Rundendauern, Hintergründe und Highscore-Speicherung bleiben erhalten.

Alle Werte stehen in [enemy_balance.gd](godot/scripts/enemies/enemy_balance.gd). Verhalten, Sicherheitsgrenzen, Parameter und manuelle Prüfung: [godot/ENEMIES.md](godot/ENEMIES.md). Tatsächliche Tests: [godot/TESTING.md](godot/TESTING.md). Mit «commit push and merge» hat der Nutzer am 27.10.2026 den aktuellen Stand allgemein freigegeben (ADV-03, REWORK-04, SPIDER-02). Konkrete Testmethoden, Geräte und Dauer wurden nicht genannt; die vorgeschlagenen Einzelprüfungen gelten dadurch nicht als nachgewiesen.

### Neue Gegner in Runde 12–16 – 27.10.2026

| Runde | Gegner | Verhalten |
|---|---|---|
| 12 | Elektrokäfer | Schneller 2×2-Körper. Hält beim Aufladen an und warnt 0,85 s gelb vor einer6×6-Entladung inklusive Körper (zwei zusätzliche Felder je Seite). Maximal36 Felder, am Brettrand abgeschnitten;0,45 s elektrisch gefährlich. |
| 13 | Projektiljäger | Beweglicher 2×2-Jäger. Markiert während 0,7 s seine vier möglichen Schussbahnen und zielt auf den aktuellen Kopf. Beim Schuss wird eine Rasterrichtung festgelegt; bis zu fünf eigenständig fliegende Geschosse verlassen am Rand das Brett. |
| 14 | Rammbock | Drei Felder lang, zwei breit. Warnt eine Sekunde vor seiner Drehung und gesamten Sturmspur; stürmt dann bis zu neun Zellen mit festgelegter Richtung und erholt sich kurz. |
| 15 | Schatten-Schlange | Eigene fünf Startsegmente, erkennbarer Kopf und Schwanz. Sucht Äpfel ungefähr im Spielertempo, wächst beim Fressen und erzeugt neue Nahrung. Ihr gesamter Körper ist tödlich; ihre Äpfel zählen nicht für euch. |
| 16 | Illusionist | Langsamer 2×2-Körper erzeugt bis zu sechs falsche Äpfel mit violetter Aura. Kopfkontakt entfernt den Fake und zieht einmalig einen Guthabenapfel ab, minimal0; Länge und Punkte bleiben erhalten. Unberührte Fakes verschwinden nach6,5 s. |

Alle fünf erhalten je sechs eigene Weltformen und passende Angriffszeichen. Die vorhandene **Teststart: Runde wählen**-Hilfe startet direkt die gewünschte Runde. Parameter, genaue Rasterregeln und Prüfanleitung: [godot/ENEMIES.md](godot/ENEMIES.md). Technische Ergebnisse: [godot/TESTING.md](godot/TESTING.md). Mit «commit push and merge» hat der Nutzer am 27.10.2026 den aktuellen Stand allgemein freigegeben (LATE-03/GIT-06). Konkrete Geräte, Dauer und Einzelmethoden wurden nicht mitgeteilt; die vorgeschlagenen Einzelprüfungen gelten dadurch nicht als nachgewiesen.

### Letzte normale Gegner in Runde 17–19 – 27.10.2026

| Runde | Gegner | Verhalten |
|---|---|---|
| 17 | Brandstifter | Schneller 2×2-Körper erzeugt mehrere zusammenhängende Feuerlinien und kleine Flächen. Nach 0,85 s Warnung brennen sie 3,3 s. Belegte oder nicht sicher umfahrbare neue Flächen werden verworfen. |
| 18 | Gravitationskern | Tödlicher 3×3-Körper mit angekündigten Positionswechseln. Sein vorgewarntes Feld beschleunigt die Schlange bei aktivem Kopfkontakt auf das 1,45-Fache; beim Verlassen oder Ablauf gilt sofort wieder das normale Tempo. |
| 19 | Beschwörer | Langsamer 2×2-Körper erzeugt vorgewarnte, eigenständig verfolgende Kreaturen. Sie verschwinden nach acht aktiven Sekunden; die Häufigkeit und erlaubte Anzahl steigen bis Sekunde 32 auf maximal sechs. |

Jeder neue Typ besitzt sechs eigene Weltformen und passende Effekte. Gravitationsfelder sind violett markiert; nur der Kern selbst ist eine tödliche Körperfläche. Die bestehende Richtungsqueue bleibt erhalten, Tempoeffekte stapeln sich nicht. Über **Teststart: Runde wählen** könnt ihr jede neue Runde direkt testen. Werte und manuelle Checkliste: [godot/ENEMIES.md](godot/ENEMIES.md). Tatsächliche technische Prüfungen: [godot/TESTING.md](godot/TESTING.md). Mit «commit push and merge» hat der Nutzer am 27.10.2026 den aktuellen Stand allgemein freigegeben (END-03/GIT-07); konkrete Personen, Geräte, Dauer oder Einzelmethoden wurden nicht mitgeteilt. Runde 20 enthält weiterhin keinen implementierten Endboss.

## Godot: Themenskins, Themenwelten und freie Farben

Neu vom **26.10.2026**: **Cyber**, **Wald**, **Galaxie**, **Pixel**, **Lava** und **Korallen** besitzen eigene Paletten, Körpermuster, Köpfe und Schwanzdetails. Eine dauerhafte helle Kante mit dunkler Aussenkontur hält sie auf allen sechs Böden sichtbar. Zusätzlicher Oberflächenschimmer lässt sich unabhängig abschalten; die Kontur und die eigentlichen Muster bleiben erhalten. Die fünf bisherigen Muster mit freier Farbe sind weiterhin verfügbar. [Übersicht aller 36 Kombinationen](docs/skins/overview.png), [Technik und neue Skins ergänzen](godot/SKINS.md).

**PNG-Comicvarianten vom 04.11.2026:** Die sechs IDs `retro_comic`, `cyber_comic`, `jungle_comic`, `volcano_comic`, `underwater_comic` und `space_comic` verwenden die einzeln gelieferten transparenten Draufsicht-PNGs aus `godot/assets/snake_6_worlds/`. Die bisherigen sechs Themen-Skins und fünf klassischen Muster bleiben unverändert verfügbar. Die neue Comic-Auswahl ist unabhängig vom gewählten Hintergrund; Auswahl und Welt bleiben über die vorhandene Einstellungsdatei gespeichert. Importdetails, Anschlusslogik, Schwanzverjüngung und Prüfgrenzen stehen in [godot/SKINS.md](godot/SKINS.md) und [godot/TESTING.md](godot/TESTING.md).

Die sechs Themen setzen sich jetzt mit **passenden ruhigen Böden innerhalb des Spielfelds** fort: Technik, Waldboden, kosmischer Nebel, Pixelboden, Basalt und Unterwasserboden. Grössere Pflanzen, Planeten, Lava und Blasen bleiben am Rand. Das Brett bleibt 24 × 20 Zellen gross; eine feine Umrandung ersetzt den kräftigen Doppelrahmen.

Das gesamte Spiel bleibt auf der 1920×1080-Canvas; Godot letterboxt Fenster mit abweichendem Seitenverhältnis. Die Board-Transformation hält alle Spielobjekte gemeinsam ausgerichtet. Eine Zelle erhält weiterhin eine ganzzahlige Bildpixelgrösse; das 24×20-Raster besteht ausschliesslich aus programmatischen Godot-Linien und passt zur tatsächlichen Spielfeldgeometrie. Die Hintergrund-PNGs bleiben vollständig und proportional sichtbar; ihr leerer Mittelbereich enthält kein Raster.

Die klassischen Muster zeichnen die Schlange weiterhin **ohne Leuchten**, als durchgehenden runden Körper mit weichen Kurven und schmal auslaufendem Schwanz. Die neuen Themenskins verwenden eigene Oberflächen und dezente optionale Lichtakzente; Pixel hat rechtwinklige Formen und einen gestuften Schwanz. Beim Fressen öffnet sich das Maul, der Kopf reagiert kurz, Apfelstücke und Saftpartikel erscheinen und eine kleine Verdauungswelle läuft über den Körper. Das neue Schwanzsegment wächst weich. Die bestehende Input-Queue mit maximal drei Richtungswechseln und alle Rasterregeln bleiben erhalten. Nach einer Kollision läuft ungefähr eine Sekunde lang eine Todesanimation; danach erscheint Game Over. Pause friert auch die visuellen Effekte ein.

Unter **Einstellungen** wählt ihr unabhängig voneinander:

- **Klassische Farbe:** sechs Farbvorgaben oder **Eigene Farbe wählen …** für eine freie RGB-/Hex-Farbe mit sofortiger Vorschau. Die Themenskins behalten ihre eigenen Paletten; eure klassische Wunschfarbe bleibt gespeichert.
- **Schlangen-Skin → Skin auswählen:** zwölf Themenkarten und die bisherigen **Einfarbig**, **Bänder**, **Mosaik**, **Botanik**, **Schuppen**. Jede Karte zeigt eine Schlange auf dem aktuell gewählten Hintergrund. Anklicken oder per Pfeilen/Tab und Enter wählen; ESC führt zurück zu den Einstellungen.
- **Hintergrund:** **Cyber Neon**, **Dschungel**, **Weltraum**, **Retro Pixel**, **Vulkan** oder **Unterwasser**. Jede Vorschau zeigt den passenden Themenboden und seine Umgebung. Auswahl wechselt weich über 0,45 Sekunden.
- **Hintergrundanimationen: Ein / Aus:** bewegt ausschliesslich die Umgebung. Aus blendet dekorative Effekte aus; die statische Grafik und das Spielfeld bleiben sichtbar. Pause friert die Umgebungsbewegung ein.
- **Skin-Effekte: Ein / Aus:** schaltet den zusätzlichen Schimmer der neuen Skins unabhängig von der Umgebung. Muster, Kontur, Bewegung sowie Fress-/Wachstums-/Todesanimationen bleiben vorhanden.

Maus und Tastatur bedienen die Auswahl; Karten, Markierung und „Aktuell“-Text zeigen das Ergebnis. Farbe, Skin, Hintergrund und beide Effektschalter bleiben in `user://appearance.cfg` gespeichert, hier `%APPDATA%\SnakeSilvanRobinGodot\appearance.cfg`. Alte Design-Dateien bleiben über die bisherigen IDs lesbar; ein fehlender `skin_effects`-Wert bedeutet Ein, ohne die Datei beim Laden umzuschreiben. Die Schwierigkeit gilt weiterhin nur für die aktuelle Sitzung. Highscores bleiben unverändert in SQLite.

Bei einem Speicherfehler zeigt das Menü eine Meldung; die Auswahl gilt dann nur für die Sitzung. Erneutes Auswählen versucht die Speicherung wieder. Eine beschädigte vorhandene Einstellungsdatei wird nicht überschrieben; nach externer Reparatur das Spiel neu starten. Technischer Aufbau und Bedienung: [godot/FEATURES.md](godot/FEATURES.md). Aktuelle Testnachweise und manuelle Checkliste: [godot/TESTING.md](godot/TESTING.md). Der gemeldete erfolgreiche menschliche Spieltest vom 23.10.2026 betrifft den Stand vor diesem neuen Hintergrundsystem. Für die Themenwelten liegt noch kein menschliches Ergebnis vor.

Die Umgebungsgrafiken liegen lokal unter `godot/assets/backgrounds/`, die sechs neuen Böden unter `godot/assets/backgrounds/floors/`. Herkunft und vollständige Prompts des eingebauten Bildgenerators stehen in der [Umgebungsdokumentation](godot/assets/backgrounds/README.md) und [Bodendokumentation](godot/assets/backgrounds/floors/README.md). Für die Ausführung braucht es keine Bildgenerierung oder Netzwerkverbindung.

Technischer Nachweis des vorangegangenen Skin-Auftrags: **209 Godot-Tests erfolgreich**, alle 36 neuen Kombinationen nativ mit Skin-Effekten Ein/Aus geprüft und durch KI betrachtet. Skin-Galerie mit nativen Maus-/Tastaturereignissen bei drei Grössen sowie tatsächliche Persistenz in einem zweiten Prozess geprüft. Damalige begrenzte lokale Messung: kurze Schlange rund 16,7 ms pro Bild, synthetischer Maximalfall 17,5–23,4 ms Mittel bei den neuen Skins. Methoden und Grenzen in [godot/TESTING.md](godot/TESTING.md); aktuelle Regression siehe Roguelike oben. Echte längere Runden, eigene DPI-Einstellungen und andere Monitore bleiben manuell zu prüfen; keine Zusage konstanter 60 FPS.

## Godot-Migration – Grundlage vom 23.10.2026

Das aktuelle Spiel läuft ausschliesslich mit **Godot 4 und GDScript** unter `godot/`. Die ursprüngliche Migration vom 23.10.2026 entstand auf `migration/godot` und wurde mit Commit `29b4494`, die nachfolgende Grafik-/Animationsversion mit `5a7adcb` auf gesonderten Auftrag gepusht. Der damalige Python/Pygame-Prototyp war während der Migration als Referenz erhalten geblieben. Mit dem ausdrücklichen Bereinigungsauftrag vom 30.10.2026 ist seine Entfernung samt ausschliesslich darauf bezogenen Tests freigegeben. Persönliche Datenbanken und der weiterhin benötigte lesende Legacy-Import bleiben erhalten.

Übertragen wurden klassische Regeln und Steuerung, die sechs Ansichten, Pause/Fokusverlust/Neustart, drei Geschwindigkeiten, Neon-Grafik, Interpolation, Partikel sowie echte SQLite-Highscores. Damals bestanden **57 Godot-Tests** und ein separater Beenden-Test; Editorimport und Hauptszenenstart wurden ausgeführt, neun native Bildschirmbilder geprüft. Laut Nutzermitteilungen vom 23.10.2026 hat **Silvan alle Funktionen und Menüs geprüft und keine Fehler festgestellt**. Einzelne Prüfmethoden, Skalierungen und andere Geräte sind nicht gesondert dokumentiert. Der historische Funktionsvergleich steht in [godot/MIGRATION.md](godot/MIGRATION.md), der aktuelle Prüfumfang in [godot/TESTING.md](godot/TESTING.md).

### Godot öffnen und starten

1. **Godot 4.7.2 Standard** verwenden (GDScript; die .NET-Version wird nicht benötigt). Auf diesem Rechner wurde die vorhandene offizielle Download-ZIP nach `.tools/godot/` entpackt. Die Engine ist nicht im Git-Repository enthalten. Auf einem anderen Rechner Godot über das [offizielle Archiv](https://godotengine.org/download/archive/) beziehen.
2. Im Godot-Projektmanager **Importieren** wählen, `godot/project.godot` öffnen und **Importieren & Bearbeiten** bestätigen. Den ersten Import abwarten.
3. Im Godot-Editor **F5** beziehungsweise **Projekt ausführen** drücken. Die Hauptszene ist bereits eingestellt. Bei einer Nachfrage zur Rendertechnik **GL Compatibility** beibehalten.

Direkt im VS-Code-Terminal (PowerShell, im Repository-Ordner):

```powershell
& .\.tools\godot\Godot_v4.7.2-stable_win64.exe --path .\godot
```

Zum Öffnen im Editor:

```powershell
& .\.tools\godot\Godot_v4.7.2-stable_win64.exe --editor --path .\godot
```

Bei einer anderswo installierten Godot-Version den Pfad zur EXE ersetzen. Für Godot braucht ihr **weder Python noch Pygame oder pip**. Die native SQLite-Erweiterung ist unter `godot/addons/godot-sqlite/` mitgeliefert; diesen Ordner mitkopieren. Nur Windows x64 wurde praktisch geprüft; Desktop-Bibliotheken für Linux x64 und macOS sind ebenfalls enthalten, andere Plattformen nicht. Versionen/Lizenzen: [godot/DEPENDENCIES.md](godot/DEPENDENCIES.md).

Pfeiltasten/WASD bewegen, ESC/P pausieren, Menüs per Maus oder Tab/↑/↓ und Enter bedienen. Im Roguelike sind **1–6** (auch Num 1–6), **Shift** für Graben und **Leertaste** für Sprint die Standardtasten; alle acht aktiv auslösbaren Fähigkeiten lassen sich einzeln unter **Einstellungen → Tastenbelegung** ändern. **7** ist reserviert, Phönix passiv. Neu werden bis zu drei gültige Richtungswechsel nacheinander vorgemerkt, jeweils einer pro Raster-Schritt; eine volle Queue ignoriert weitere Eingaben. Direkte Umkehr und gleiche Folgerichtungen bleiben gesperrt. Pause leert den Puffer; pausierte Richtungstasten werden ignoriert. Schwierigkeiten: Einfach 180 ms, Normal 120 ms, Schwer und Extrem 75 ms pro Zelle; sie gelten nur während derselben App-Sitzung. Nach Game Over freiwillig einen gültigen Namen mit 1–16 Zeichen eingeben und speichern; Neustart/Hauptmenü ohne Speichern verwirft das Ergebnis. Es gibt weiterhin keinen Sound.

### Godot-Highscores

Godot verwendet weiterhin **SQLite**, jetzt unabhängig unter `user://highscores.sqlite3`. Auf diesem Windows-Rechner ist das **`%APPDATA%\SnakeSilvanRobinGodot\highscores.sqlite3`**. Im Editor findet ihr den Ordner über **Projekt → Benutzerdatenordner öffnen**. Namen, Punkte, UTC-Zeitstempel, Top 10 und Gleichstandsortierung bleiben erhalten.

Ist noch keine Godot-Datenbank vorhanden, wird eine gegebenenfalls erhaltene `data/highscores.sqlite3` im Repository-Ordner **nur lesend** in die neue Datei übernommen. Diese persönliche Alt-Datenbank bleibt trotz Entfernung des Pygame-Prototyps erhalten und wird von Git ignoriert. Sie wird nicht verändert oder gelöscht; eine bereits vorhandene Godot-Datei wird nicht überschrieben. Es gibt keine automatische Synchronisation. Fehlt die alte Datei, beginnt Godot mit einer leeren Liste. Fehlerhafte Datenbanken werden nicht zurückgesetzt; Spielen bleibt möglich, Speichern kann nach Behebung erneut versucht werden. Für eine Sicherung Godot und andere zugreifende Programme schliessen und die gewünschte Datei kopieren.

### Godot-Aufbau und Tests

`scenes/main.tscn` verbindet einen Controller, einen Eingabe-Node, die `Node2D`-Darstellung und native `Control`-Menüs auf einem `CanvasLayer`. Regeln, Brett und Schlange liegen unabhängig von der Oberfläche in `scripts/core/`; `scripts/data/score_store.gd` kapselt SQLite. Architektur und vorgesehene Einbindung späterer Erweiterungen: [godot/MIGRATION.md](godot/MIGRATION.md).

```powershell
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --editor --quit
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/run_tests.gd
& .\.tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path .\godot --script res://tests/test_quit.gd
```

Der Hauptlauf prüft Regeln, SQLite, Design-Speicherung, Integration und Darstellung; bei Erfolg meldet er `GODOT TESTS: … passed, 0 failed`, der separate Prozess `QUIT_PASS`. Die bewusst beschädigten/gesperrten Testdateien erzeugen erwartete SQLite-/ConfigFile-`ERROR`-Ausgaben; massgebend sind Testergebnis, keine unerwarteten Skriptfehler und Exit-Code 0. Die Tests verwenden eigene temporäre Dateien. Aktuelle Zahlen, ausgeführte Prüfungen und manuelle Checkliste: [godot/TESTING.md](godot/TESTING.md).

## Aufbau

```text
godot/
  project.godot          Aktuelles Godot-4-Projekt
  scenes/main.tscn       Hauptszene
  scripts/               Spielregeln, Controller, Eingaben, Gegner und Darstellung
  scripts/data/          SQLite- und Einstellungsspeicherung
  scripts/powerups/      Power-up- und Shopgrundlage
  tests/                 Automatisierte GDScript-Tests
  assets/                Lokale Grafiken und deren Herkunftshinweise
  addons/godot-sqlite/    Native SQLite-Erweiterung mit Lizenzhinweisen
docs/                    Dokumentierte Designübersichten
```

Die Spielregeln verwenden Rasterkoordinaten; die Darstellung interpoliert zwischen den Schritten. Das Spiel und die Tests laufen mit Godot. Details zu Regeln, Datenverwaltung und Oberfläche stehen in [godot/MIGRATION.md](godot/MIGRATION.md), die aktuellen Testbefehle und Nachweise in [godot/TESTING.md](godot/TESTING.md).

## Abgelöster Python/Pygame-Prototyp

Die alte Spielimplementierung (`main.py`, `snake_game/`), ihre ausschliesslich darauf bezogenen Python-Tests (`tests/`) und die Pygame-Abhängigkeits-/Startkonfiguration wurden nach Prüfung auf weitere Verwendung auf ausdrücklichen Nutzerauftrag entfernt. Diese Python-Tests waren keine Godot-Tests. Der frühere Quell- und Teststand bleibt in der Git-Historie erhalten, beispielsweise im Commit `2f30f00`; tatsächliche alte Testergebnisse bleiben als historische Nachweise in [TESTING.md](TESTING.md) und [JOURNAL.md](JOURNAL.md).

Persönliche Daten unter `data/`, der lesende Highscore-Import und die GDScript-Tests unter `godot/tests/` bleiben erhalten. Ignorierte lokale Python-Laufzeiten und QA-Helfer werden nicht pauschal gelöscht; sie sind keine Laufzeitabhängigkeit des Spiels.

## Organisation

- [ROADMAP.md](ROADMAP.md): langfristige Bereiche, aktueller Stand und offene Teamentscheidungen
- [TODO.md](TODO.md): konkrete Aufgaben mit Status, Kriterien, Priorität, Zuständigkeit und Issue-Feld; historische Einträge bleiben erhalten
- [JOURNAL.md](JOURNAL.md): Arbeitsjournal mit KI-Nachweis
- [AGENTS.md](AGENTS.md): Regeln für KI-Agenten
- [godot/TESTING.md](godot/TESTING.md): aktuelle Godot-Prüfungen und offene manuelle Tests
- [TESTING.md](TESTING.md): Einstieg in die Testdokumentation und historische Python-Nachweise
- [THIRD_PARTY.md](THIRD_PARTY.md): externe Abhängigkeiten und Lizenzhinweise

## Neuentwicklung und Lizenz

Das Spiel ist eine Neuentwicklung, heute mit Godot 4 und GDScript. Es wird kein Ursprungsprojekt als Spielgrundlage verwendet. Die Herkunft der lokalen Umgebungsgrafiken und Böden ist in ihren Asset-README-Dateien dokumentiert. **Offen:** Lizenz für den neu erstellten Projektcode.

Godot und godot-sqlite sind externe Komponenten; siehe [THIRD_PARTY.md](THIRD_PARTY.md) und [godot/DEPENDENCIES.md](godot/DEPENDENCIES.md). Bei weiteren Bibliotheken oder Assets Herkunft und Lizenz prüfen und erforderliche Hinweise erhalten.

## Zusammenarbeit auf GitHub – Vorschlag

1. Pro abgegrenzter Aufgabe ein Issue mit TODO-ID, Beschreibung, Abschlusskriterien und Testplan erstellen. Zuständigkeit erst nach Teamabsprache vergeben und in Issue und TODO gleich halten.
2. Pro ausdrücklich beauftragter Aufgabe einen passenden Branch verwenden, beispielsweise `docs/ORG-01-projektorganisation`. Den Ausgangsbranch entsprechend dem tatsächlichen Repository-Stand wählen; keine fremden Änderungen überschreiben.
3. Kleine, zusammenhängende Commits mit aussagekräftigen Nachrichten erstellen, etwa `docs: Roadmap und Projektorganisation aktualisieren` oder `test: bestehende Menünavigation prüfen`. Commit, Push und Merge benötigen jeweils einen ausdrücklichen Auftrag.
4. Einen Pull Request mit Issue-Verweis, Änderungen, tatsächlich ausgeführten Tests und offenen Problemen erstellen. Ein anderes Teammitglied prüft ihn vor dem Zusammenführen. Branch-Schutz für `main` mit Review-Pflicht nach Möglichkeit einrichten.
5. Robin und Silvan verwenden jeweils ihr eigenes GitHub-Konto und ihre korrekte Git-Autoridentität. Gemeinsame Arbeit mit Zustimmung über `Co-authored-by` und im Journal dokumentieren. Bei Squash-Merges beteiligte Autoren erhalten. Issues, PRs und Journal sollen die tatsächlichen Beiträge beider Personen nachvollziehbar machen. Von der KI erstellten Code als KI-Beitrag ausweisen; keine menschliche Programmierleistung behaupten, die nicht erbracht wurde.
6. Nach Prüfung TODO und Journal aktualisieren. Fehler mit Reproduktionsschritten, erwartetem und tatsächlichem Verhalten als Issue erfassen. KI-Einsatz im Journal und im betreffenden PR nennen; menschliche Prüfung festhalten.

Die Beschreibung ist ein Vorschlag und erstellt selbst keine Issues, Branches, PRs oder GitHub-Einstellungen. Die lesende Issue-Suche am 23.10.2026 lieferte für das Repository keine Treffer; deshalb sind derzeit keine konkreten Issue-Nummern in TODO.md verknüpft. Bereits tatsächlich durchgeführte Git-Arbeiten bleiben im Journal dokumentiert.

## Ablauf für zukünftige Funktionen

1. Robin und Silvan entscheiden und beauftragen den gewünschten Umfang.
2. Codex hält einen grundlegenden Beschluss in ROADMAP.md fest; ungeklärte Bereiche bleiben offen.
3. Für die beschlossene Funktion entstehen konkrete TODO-Aufgaben mit überprüfbaren Kriterien und bekannten Zuständigkeiten.
4. Codex prüft die Integration in die bestehende Architektur, setzt den Auftrag um und führt passende Tests aus.
5. TODO und JOURNAL werden automatisch aktualisiert, ROADMAP und README bei Bedarf. Ausstehende menschliche Tests bleiben klar offen.
6. Nach eurer Prüfung erfolgen Commit, Push oder Merge nur auf euren ausdrücklichen Auftrag.

## Noch zu klären

- Genauer Schulauftrag und Bewertungsraster; im Repository nicht vorhanden
- Weitere Aufgabenverteilung und Prioritäten zwischen Robin und Silvan
- Lizenz des neuen Projektcodes
- Schulische Vorgaben zum KI-Einsatz
- Pflichtumfang, Abgabetermin sowie Präsentations- und Fachgesprächsvorgaben
- Ergebnisse der noch offenen gemeinsamen menschlichen Abnahme


## Laufzeitoptimierung

Wiederholte Gegner-/HUD-Arbeit, unnötige Körperkopien und Positionsberechnungen sowie Effektallokationen wurden reduziert. Grafik, Beat, Sounds, Balancing und Speicherformat bleiben erhalten. Die technischen Messungen und weiterhin teuren Sandboxfälle stehen im [Performancebericht](godot/PERFORMANCE.md); reproduzierbare native Proben liegen unter godot/tests/.
