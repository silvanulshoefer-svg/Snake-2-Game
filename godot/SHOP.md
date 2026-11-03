# Roguelike-Shop: 22 Power-ups und dynamische Preise

**Aktuelle Anpassung03.11.2026:** [SHOP_BALANCE.md](SHOP_BALANCE.md) beschreibt die neue0,5-s-Eintrittssperre, einen Standard-Gratisreroll, vier Portalstufen ohne Rundennachfüllung,15-%-Kaufpreisreduktion und die Migration alter Preis-/Portalstände. Die folgenden datierten älteren Beschreibungen dokumentieren ihre damaligen Regeln.

## Kosmischer Sog: Wachstumsgrenze – 02.11.2026

`PowerUpManager.COSMIC_MAX_LENGTH = 20` begrenzt ausschliesslich Wachstum bei Ankunft eingesaugter Haupt-/Zusatzäpfel. Körperlänge plus bereits vorgemerktes Wachstum zählt gemeinsam, sodass gleichzeitige Flüge nicht darüber hinaus reservieren. Voller 1/5-Wert, Sammlung/Score und sichtbare permanente globale Anziehung bleiben bestehen. Es werden weder vorhandene Segmente noch bereits geschuldete Wachstumssegmente entfernt; Extrem und andere Aufnahmepfade behalten ihre Regeln. Die bestehenden einmaligen Apfelreservierungen/IDs verhindern weiterhin Doppelgutschriften.


## Schicksalswürfel – 02.11.2026

`fate_dice` ergänzt den Katalog auf22: episch, permanent passiv, drei Stufen, Grundpreise10/14/19 Äpfel. Kauf und Upgrade nutzen unverändert die4-%-Preisformel der kommenden Runde. Neues eigenes SVG aus Pfaden/Kreisen, durch Codex erstellt; keine fremde Vorlage/Assets oder neue Abhängigkeiten.

| Besitzstufe | Erster Reroll je Besuch | Jeder weitere Reroll |
| --- | ---: | ---: |
| 1 | Gratis | 5 Äpfel |
| 2 | Gratis | 3 Äpfel |
| 3 | Gratis | 1 Apfel |

Die Reroll-Kosten bleiben konstant und unterliegen keiner Rundenskalierung. `PowerUpManager.reroll(session_id)` prüft Besitz, aktive Sitzung, kaufbare Kandidaten und Guthaben vor Abbuchung/Zufallsverbrauch. `open_shop()` und Reroll verwenden dieselbe `_generate_offers()`-Ziehung: aktuelle Glückverteilung pro Platz, proportionaler Fallback, maximale Stufen ausgeschlossen, keine doppelten IDs im Set. Derselbe Gegenstand darf in einem folgenden Set erneut erscheinen; Besitz und Upgrades bleiben erhalten. Weniger als drei Kandidaten: nur vorhandene Karten sichtbar, leere Slots bleiben im sicheren Snapshot. Keine Kandidaten: Reroll deaktiviert und kein Geldabzug.

Ein eigener besuchslokaler Zähler wird nur beim Öffnen zurückgesetzt. Kauf schaltet den Button sofort frei, Upgrade ändert sofort die Folgekosten, ohne verbrauchten Gratis-Reroll zu erneuern. Ein erfolgreicher Reroll ersetzt alle Karten und erhöht die monotone Angebots-Sitzungsnummer: verzögerte Kauf-/Rerollaktionen des alten Sets werden abgelehnt. Ohne Reroll bleiben Karten/Preiszitate erhalten. Button zeigt vorab Gratis beziehungsweise5/3/1 Äpfel, ist bei Geldmangel deaktiviert und nutzt die bestehende Tastaturfokusschleife. Die vorhandene abbrechbare Karten-Revealanimation läuft erneut; kein eigener überlagernder Tweenstapel.

Sandbox: im Tab **Power-ups** Schicksalswürfel aufStufe1–3 setzen. **Testshop · 30 Äpfel** testet echte Abbuchungen/Geldmangel; **Testshop · ∞ Äpfel** testet unbegrenzte Wiederholungen. Beide verwenden denselben Shop/Manager und denselben Gratiszähler, aber eine getrennte Testwallet. Unbegrenzte Käufe verändern weder Runwährung noch den Gratiszähler. Rückkehr über **Zurück zur Sandbox**, ohne neue Runde; erneutes Öffnen ist ein neuer Besuch. Katalog bleibt unbegrenzt und direkt bedienbar. Die Preisreferenz entspricht der nächsten Runde; Sandbox20 verwendet dafür die letzte Shopreferenz nachRunde19.

Prüfungen und Grenzen: [TESTING](TESTING.md), DICE-01/02 in [TODO](../TODO.md). Frühere Abschnitte ohne Reroll sind durch diesen ausdrücklichen Folgeauftrag erweitert.


## Sieben weitere Fähigkeiten – 02.11.2026

Die sieben Definitionen `sprint`, `static_field`, `apple_breeder`, `fire_tail`, `snake_king`, `time_thief`, `black_hole` ergänzen den bestehenden Katalog auf21. Preise, Stufen und Bedienung stehen in [README](../README.md#godot-power-up-shop-und-21-fähigkeiten). Alle alten Ressourcen, Stufengewichte und die kommende Shoprunde in der4-%-Preisformel bleiben erhalten. Maximierter Besitz entfällt aus Angeboten. Schwarzes Loch kostet15 Grundpreis, die zuvor beauftragten galaktischen Fähigkeiten behalten25.

`ExtendedRunEffects` verwaltet Ausdauer, rundenlokalen Züchtertimer, Flammen, Helfer und zusätzliche Flugreservierungen. Dauerpassive verwenden vorhandene Ressourcen/Inventar/Sandbox, ohne neue Aktivierungsplätze oder Ladungen. Sprint erhält einen eigenen Haltezustand; beim Geschwindigkeitswechsel bleibt der normierte Fortschritt entlang der Rasterkante erhalten. Ausdauer regeneriert proportional zur aktuellen Kapazität in8 s, wird in Pause/Shop weder verbraucht noch regeneriert und über Runden erhalten. Rundewechsel entfernt Zusatzäpfel/Flammen/Helfer und setzt den Züchtertimer zurück; neuer Run/Tod räumt neue Laufzeitzustände auf. Der Schlangenkönig zählt nur tatsächlich während seines Besitzes gesammelte Äpfel, Gold einmal; sein Zähler bleibt über Runden erhalten.

Die reguläre Food-API bleibt für bestehende Gegner und Classic erhalten. Zusätzliche echte Äpfel liegen im selben Rules-Modell mit monotonen IDs, eigenem Goldstatus und Claimbit. Spawn schliesst vollständigen Spielerkörper, reservierte Gegner-/Gefahrenfelder, reguläres Food und weitere echte Äpfel aus. Kein freier Platz: diesen Zusatzspawn auslassen. Ein zentrales Gutschriftereignis für direkten Kopf-, Magnet-/Sog- und Geisterfang löst Schlangenkönig/Zeitdieb genau einmal aus. Gold gibt5 Guthaben und zählt als eine Einsammlung; Geisterfang wächst die Spielerschlange weiterhin nicht. Nachfolger des regulären Apfels bleiben unverändert. Kein rekursives Einsammeln, Fake-Äpfel unberührt. Parallele Flüge verfolgen jeweils den bewegten Kopf.

Statisches Feld berechnet belegte Rasterzellen gegen den Kopfkreis. Bewegungsfaktoren werden jedes aktive Update neu gesetzt, ausserhalb1,0. Bewegliche normale Gegner erhalten0,8/0,7/0,6, Bosse0,9/0,85/0,8. Stationäre Minen/Bomben/Laser/Giftangriffstimer und Projektile bleiben unberührt; beim Gravitationskern wird nur die Ortswechseluhr beeinflusst. Zeitlupe und Frost/Betäubung benutzen weiter ihre vorhandenen unabhängigen Uhren; Feuer verwendet vorhandene Betäubungszustände und einen endlichen Bossfaktor0,7. Aktive Projektile bleiben bestehen, Gegnerkörper tödlich. Feuerfelder sind auf eindeutige Brettzellen begrenzt und laufen nach2 s aus.

Goldene König-Helfer besitzen drei zusammenhängende Felder,5 s Lebenszeit und autonome diskrete Bewegung. Sie bevorzugen Abstand zum Spieler, verfügbare Zielverfolgung (Verfolger/Projektiljäger) priorisiert ihren Kopf. Sie sammeln nichts, verändern keine echten Spielerkollisionen und werden durch Gegnerkontakt entfernt. Bosse ohne unterstützten Zielwechsel behalten ihre normalen Ziele/Angriffe.

Zeitdieb führt eine eigene akkumulierte Zeitreduktion im vorhandenen RoundManager; reale verstrichene Zeit und Fähigkeitenuhren bleiben getrennt. Minimum0, anschliessend derselbe reguläre Rundenabschluss. Bossrunden lehnen Reduktion ab. Sandbox-Timerreset löscht Reduktion ebenfalls.

Schwarzes Loch zieht normale echte Körper und beschworene normale Einheiten über Rasterbewegungen zum aktuellen Kopf. Bestehende Verfolgung und Angriffe laufen weiter; Körperkontakt wird vor/nach Bewegung über vorhandene ungefährliche Normalgegnerzerstörung aufgelöst. Projektile und bereits aktive Flächen bleiben erhalten; keine zusätzliche Immunität gegen sie. Keine normale Wiedererzeugung zerstörter Körper. Bossanziehung ist schwach: je ungefähr0,65 s wird der bereits validierte Verfolgungsschritt um0,075 s vorgezogen. Kein zusätzlicher Wegsuchlauf, keine ausserplanmässige Geometrieänderung, keine automatische Bosszerstörung. Allein bleiben Bosskontakte tödlich; Unaufhaltsam besitzt weiterhin Priorität und seine bestehende Wiederkehr.

Eigene SVG-Geometrie und prozedurale Effekte, keine fremden Assets. Neue Flammen, Sprintschweif und Spiralen sowie normale Zusatzäpfel teilen sich gebündelte farbige Mesh-Geometrie; diese Resource wird bis zum nächsten Zeichenaufbau gehalten. Kurzereignisse verwenden die vorhandene begrenzte Liste. Partikel-/Zeichenbudgets begrenzen keine Spielwirkung. Kurze Leistungsproben sind keine allgemeine FPS-Zusage; genaue Ergebnisse/Grenzen in [TESTING](TESTING.md).


## Galaktische permanente Passive – 02.11.2026

`cosmic_suction` (Kosmischer Sog) und `unstoppable` (Unaufhaltsam) sind normale registrierte Definitionen mit eigenen SVG-Symbolen, je einer Stufe und Grundpreis 25. Die spätere mehrfach konkrete Preisvorgabe des Auftrags hat Vorrang vor der abweichenden Tabelle mit 15. Vorhandene `PowerUpRarities` und `DynamicPrices` bleiben unverändert: 5/10000 Grundgewicht für die Seltenheitsstufe insgesamt, Glück Stufe1/2/3 seit02.11.2026 mit5/10/20 Galaktisch-Tickets; vorhandene Gewichtung und Fallbacks bei ausgeschöpften Seltenheiten gelten. Nach Besitz nicht mehr angeboten. Keine Aktivierung, Ladungen, Laufzeit oder Abklingzeit; alter Sieben-Plätze-Hotkeyvertrag bleibt bestehen.

Sog verwendet die bestehende reguläre Apfelreservierung sowie die im Rules-Modell integrierten zusätzlichen echten Äpfel mit eindeutigen IDs und separaten Flugreservierungen; keine zweite Währung. Sofortige Reservierung über das ganze Brett, sichtbare schnelle Verfolgung des bewegten Kopfes, bei Ankunft bestehende normale/goldene Belohnung 1/5 und seit02.11.2026 Wachstum nur bis20 Segmente inklusive Kopf. Danach wird der nächste echte Apfel reserviert, ohne rekursives Einsammeln im selben Aufruf. Fake-Äpfel unberührt; Magnet und Geist können keinen bereits reservierten Apfel nochmals belohnen. Sog funktioniert auch unterirdisch und bei Bossen.

Unaufhaltsam hat Vorrang vor Raubtier, Schild, Phönix und Sandbox-Unsterblichkeit: echte Selbstkollision beendet den Durchlauf ohne Schutzverbrauch oder Wiederbelebung, mit unveränderter Schwanz-Ausnahme. Alle tatsächlichen Gegnerkörperfelder und Spielerkörpersegmente zählen, einschliesslich unterirdischer Segmente. Normale Gegner werden vollständig entfernt und für die Runde nicht erneut erzeugt. Berührte Projektile verschwinden; andere gefährliche Flächen und feindliche Verlangsamung/Netze/Gravitation schaden nicht. Eine verbliebene Illusionsfalle zieht mit Unaufhaltsam kein Guthaben ab. Bosskontakt löscht den ganzen Boss samt eigenen Angriffen und setzt eine ungefähr zweisekündige, pausierbare Wiederkehr an. Bestehende sichere Platzierung, aktuelle Phase und Rundenfortschritt bleiben erhalten; ohne Platz wartet der Boss. Unbegrenzte Wiederholung ohne zusätzliche Fähigkeitengrenze. Unbegrenztes Wand-Wrapping nutzt vorhandene Körperinterpolation und verbraucht keine Portalverwendung.

Beide werden im bestehenden Sandbox-Katalog automatisch unter Galaktisch gelistet, einzeln mit Stufe 0/1 und Reset schaltbar, auch gleichzeitig. Irrelevante Aktivierungs-/Ladungs-/Cooldown-Buttons sind für diese beiden ausgeblendet. Tod/neuer Run entfernt beide. Eigene prozedurale cyan/violette Effekte mit höchstens 16 verteilten Dauerschimmerpunkten und bestehender begrenzter Effektliste; diese Grafikbudgets begrenzen keine Spielwirkung. Herkunft der Symbole: [assets/powerups/README.md](assets/powerups/README.md). Nachweise und Grenzen: [TESTING.md](TESTING.md).


## Getrennter Sandbox-Katalog – 31.10.2026

**Hauptmenü → Sandbox → Power-ups** zeigt alle registrierten Produkte gleichzeitig, nach den fünf bestehenden Seltenheiten gruppiert. Stufenwahl, Kauf, Maximum, Deaktivieren, Ladungen, Abklingzeiten und Effektende greifen auf denselben Manager und dieselben Definitionen zu. Der ausdrückliche Sandbox-Schalter erlaubt Käufe ohne Guthabenprüfung oder Abzug; die Anzeige lautet ∞. Reguläre Grund- und Rundenpreise bleiben sichtbar. Der normale Roguelike-Shop mit drei zufälligen festen Angeboten wird dafür nicht verändert.

Das Grabenmodell bleibt alleiniger Besitzer seiner Restnutzungen; der Sandbox-Katalog liest diese für Anzeige und Auffüllen aus. Fähigkeiten werden über denselben Controllerpfad wie Shift und 1–6 aktiviert. Rückspulung benötigt einen echten sicheren Verlauf; Phönix bleibt passiv. Rundennutzungen werden beim Sandbox-Rundensprung aufgefüllt, verbrauchte Phönixleben und Zeitlupen-Abklingzeiten bleiben ohne ausdrückliche Testaktion erhalten. Beim Verlassen wird der ganze Sandboxbesitz zurückgesetzt. Bedienung und weitere Testoptionen: [README](../README.md#sandbox-runden-und-fähigkeiten-direkt-testen); technische Nachweise: [TESTING.md](TESTING.md).

## Regulärer Roguelike-Shop

Stand: **31.10.2026**, auf der bestehenden SHOP-, PU-, LUCK- und Graben-Architektur. Der Produktionspool enthält Schutzschild, Wandportal, Glück, Apfelmagnet, Frostwelle, Zeitlupe, Schockwelle, Rückspulung, Phönix, Raubtier und Doppelgänger mit jeweils drei Stufen sowie das epische Graben mit vier Stufen. Alle Angebote verwenden dieselbe rundenabhängige Preisformel. Die vorhandenen Seltenheiten, Kaufguards, drei festen Plätze und das bestehende Apfelwallet bleiben erhalten. Ohne Glück gelten unverändert die Grundgewichte. Keine Testprodukte im regulären Spiel und keine neue Währung.

## Ablauf und Bedienung

Nach jeder überlebten Runde 1–19 öffnet der **POWER-UP-SHOP**. Nach Bossrunde 10 läuft zuerst dessen bisherige harmlose Abschlussanimation, einschliesslich Pause mit ESC/P; danach verschwindet auch die letzte Bossgrafik. Nach Runde 20 bleiben Hydra-Abschluss und Sieg erhalten. Klassisches Snake verwendet keinen Shop.

Der Shop zeigt abgeschlossene Runde, Apfelguthaben, drei Angebotsplätze und gekaufte Power-ups mit Stufen/Ladungen. Aus dem Pool von 21 Definitionen erscheinen höchstens drei unterschiedliche geeignete Angebote. Bei weniger als drei geeigneten Definitionen bleiben die übrigen Plätze leer. Erreichte Maximalstufen werden nicht mehr angeboten; jede Definition verwendet ihre eigene maximale Stufenzahl. Sind alle maximal, lautet der reguläre Leerzustand **Noch keine Power-ups verfügbar**. **Nächste Runde** funktioniert ohne Kauf. ESC führt ins Hauptmenü und beendet den Run. Tab/Enter und Maus bedienen die nativen Buttons; F11 bleibt verfügbar.

## Fähigkeiten und Preise

Die Tabelle nennt **Grundpreise**. Die Karten zeigen den für die anstehende Runde berechneten Endpreis.

| Fähigkeit | Seltenheit | Stufe1 | Stufe2 | Stufe3 | Stufe4 |
| --- | --- | --- | --- | --- | --- |
| Schutzschild | Selten/Blau | 6Äpfel: ein Gegnertreffer | 8Äpfel: zusätzlich Selbstkontakt | 12Äpfel: zusätzlich Regeneration20s | — |
| Wandportal | Gewöhnlich/Grau | 5Äpfel: eine Ladung | 6Äpfel: setzt auf zwei | 9Äpfel: setzt auf drei | 16Äpfel: unbegrenzt |
| Glück | Selten/Blau | 7Äpfel: 10%Goldchance, besserer Shop | 9Äpfel: weiterhin10%, noch bessere Shopchancen | 16Äpfel: 20%, stärkste Shopverteilung | — |
| Apfelmagnet | Gewöhnlich/Grau | 4 Äpfel: Radius 1 | 6 Äpfel: Radius 2 | 10 Äpfel: Radius 3 und +2 Prozentpunkte Goldchance | — |
| Graben | Episch/Violett | 10 Äpfel: 3 Rasterfelder, 2 Verwendungen | 14 Äpfel: 5 Rasterfelder, 2 Verwendungen | 18 Äpfel: 8 Rasterfelder, 3 Verwendungen | 24 Äpfel: 5 Sekunden, 3 Verwendungen |
| Frostwelle | Selten/Blau | 7 Äpfel: Radius 4, Frost 2 s | 10 Äpfel: Radius 6, Frost 3 s | 14 Äpfel: Radius 8, Frost 4 s | — |
| Zeitlupe | Selten/Blau | 8 Äpfel: 3 s | 11 Äpfel: 5 s | 15 Äpfel: 7 s | — |
| Schockwelle | Episch/Violett | 12 Äpfel: Radius 3, Betäubung 2 s | 16 Äpfel: Radius 5, Betäubung 3 s | 22 Äpfel: Radius 7, Betäubung 4 s | — |
| Rückspulung | Episch/Violett | 12 Äpfel: 3 Felder | 17 Äpfel: 5 Felder | 23 Äpfel: 8 Felder | — |
| Phönix | Legendär/Gold | 20 Äpfel: 1 Wiederbelebung je Run | 28 Äpfel: maximal 2 je Run | 38 Äpfel: maximal 2 je Run, danach 5 s Schutz | — |
| Raubtier | Legendär/Gold | 19 Äpfel: 3 s | 27 Äpfel: 5 s | 36 Äpfel: 8 s | — |
| Doppelgänger | Legendär/Gold | 18 Äpfel: 8 s | 25 Äpfel: 12 s | 35 Äpfel: 18 s, 25 % schneller | — |

### Tasten und Fähigkeitenleiste

Die zentrale Belegung in `scripts/powerups/active_ability_catalog.gd` ordnet **1 → Frostwelle**, **2 → Zeitlupe**, **3 → Schockwelle**, **4 → Rückspulung**, **5 → Raubtier**, **6 → Doppelgänger** zu. Normale Ziffern und Nummernblock werden akzeptiert. **7 bleibt reserviert**, **Shift bleibt ausschliesslich Graben**. Phönix arbeitet passiv. Nur gekaufte Fähigkeiten können während aktiver Roguelike-Spielzeit ausgelöst werden; Pause, Menüs, Shop, Intro und Abschluss ignorieren Aktivierungsversuche. Tastaturwiederholungen lösen keine weiteren Aktivierungen aus.

Die sieben festen Slots zeigen Nummer, eigenes Symbol, Seltenheitsfarbe, Stufe, verbleibende Ladungen beziehungsweise Abklingzeit und aktiven Countdown. Nicht gekaufte Fähigkeiten sind gesperrt, Slot 7 ist frei. Schild, Portal und Graben behalten ihre Anzeigen; Phönix zeigt Stufe und verbleibende Run-Leben separat. Breite Ansichten verwenden die Seitenleiste, kompakte Ansichten die zugewiesene HUD-Fläche ausserhalb des Bretts.

### Frostwelle, Zeitlupe und Schockwelle

Frostwelle besitzt **zwei Verwendungen pro Runde**. Der Kreis prüft die tatsächlichen belegten Rasterzellen gegen Radius 4/6/8 um den aktuellen Kopf. Getroffene normale Gegner und beschworene normale Kreaturen halten Bewegung, Bewegungsanimation und Angriffsvorbereitung für 2/3/4 aktive Sekunden an. Ihre Körper bleiben tödlich. Bereits aktive Projektile und Gefahren bleiben bestehen. Bosse frieren nicht ein; ein getroffener Boss läuft für dieselbe Dauer mit Faktor **0,75** weiter. Ein weiterer bewusster Tastendruck darf eine verbleibende Ladung erneut einsetzen.

Zeitlupe verwendet **Faktor 0,5** auf Gegnerbewegung, gegnerische Projektile, Angriffs- und Vorbereitungstimer sowie Bossbewegung/-angriffe. Nach 3/5/7 aktiven Sekunden beginnt eine **Abklingzeit von 20 Sekunden**. Sie beginnt auch dann vollständig, wenn der Effekt wegen Rundeende vorzeitig endet. Die Restabklingzeit bleibt über den Rundenwechsel erhalten; Pause und Shop zählen nicht. Während Effekt oder Abklingzeit kann Zeitlupe nicht erneut aktiviert werden. Es gibt keine globale Engine-Zeitskalierung: Schlange, Eingaben, Rundentimer, Apfelanimation und eigene Fähigkeitstimer bleiben normal schnell.

Schockwelle besitzt **zwei Verwendungen pro Runde**. Ihre Wirkung tritt sofort ein: zerstörbare gegnerische Projektile im Radius 3/5/7 entfernen, normale Gegner für 2/3/4 Sekunden betäuben und noch nicht ausgelöste Angriffe abbrechen. Die Positionen und körperliche Gefahr der Gegner bleiben bestehen. Bosse werden nicht betäubt; ihre zerstörbaren Projektile können entfernt werden. Laser und bereits aktive Gefahrenfelder bleiben erhalten. Die sichtbare Welle verzögert die Wirkung nicht. Eine weitere verbleibende Ladung kann mit einem erneuten Tastendruck eingesetzt werden.

`enemy_ability_status.gd` und der vorhandene Director berechnen die effektiven Gegneruhren zentral. Frost und Betäubung haben Vorrang vor normaler Bewegung; Zeitlupe bleibt darunter aktiv und wirkt nach dem Auftauen weiter, solange ihre eigene Dauer reicht. Ein Geschwindigkeitsfaktor wird nicht mehrfach auf dasselbe Zeitsystem angewandt. Wiederholte Statusanwendungen verlängern die passende Restdauer, ohne einen Gegner dauerhaft anzuhalten. Frostwelle, Zeitlupe und Schockwelle funktionieren auch während Graben.

### Rückspulung

Rückspulung besitzt **eine Verwendung pro Runde**. `movement_history.gd` hält höchstens acht vorherige Bewegungen plus aktuelle Pose und einen begrenzten tatsächlichen Körperpfad fest. Pro Stufe werden 3/5/8 Rasterbewegungen mit **0,07 Sekunden je Rückschritt** rückwärts abgespielt; die Zwischenpositionen folgen dem gespeicherten Weg. Gespeichert werden Körperpositionen, Richtung und Tiefen jedes Segments. Der Zielkörper erhält die **aktuelle Länge** aus diesem tatsächlichen Pfad. Nach Wachstum wird kein unbekanntes Schwanzstück erfunden: Reicht der gespeicherte Weg nicht für einen vollständigen früheren Körper, wird dieser Zustand verworfen.

Ist das gewünschte Ziel durch einen Gegner oder eine aktive Gefahr blockiert, sucht die Fähigkeit entlang des gespeicherten Rückwegs in Richtung Gegenwart nach dem nächsten sicheren vollständigen Zustand. Fehlt jeder passende Zustand oder überhaupt ein Rückweg, wird keine Ladung verbraucht. Während der Rückwärtsbewegung besteht Schutz gegen Gegner und Projektile; nach ihrem Ende gelten sofort wieder die normalen Regeln. Die vorhandene Portalteilung verhindert lange Verbindungslinien quer durch das Brett.

Guthaben, bereits eingesammelte Äpfel, Score, offene Wachstumsansprüche, Gegner, Rundentimer und verbrauchte Power-up-Ladungen werden nicht zurückgesetzt. Insbesondere werden Graben-Verwendungen und Reststrecke/-zeit nicht erstattet. Unterirdische historische Ziele sind nur zulässig, solange der Grabeffekt noch aktiv ist; ein abgelaufener Tunnel wird durch Rückspulung nicht erneut aktiviert. Die Tiefen folgen dem zulässigen wiederhergestellten Zustand.

### Phönix

Phönix besitzt keine Aktivierungstaste. Nach einem tatsächlich tödlichen Treffer sucht der Controller zuerst einen sicheren vollständigen Körperzustand im jüngsten Verlauf, andernfalls eine andere gültige freie Position. Ein Schild, der den Treffer abfangen kann, wird vorher verwendet. Erst bei verfügbarer sicherer Wiederbelebung wird eine Phönixladung verbraucht; ohne sicheren Ort bleibt die Ladung erhalten und der normale Tod gilt weiter.

Die Lebensmaxima pro Durchlauf sind **1/2/2**, kein Rundenvorrat. Der Manager speichert den Verbrauch: Nach einem verbrauchten Leben auf Stufe 1 gibt der Kauf von Stufe 2 genau ein weiteres Leben; Stufe 3 erstattet keines. Rundenwechsel füllen Phönix nicht auf. Nach Wiederbelebung schützt Stufe 1/2 nur **0,15 Sekunden** gegen technische Doppeltreffer, Stufe 3 **fünf aktive Sekunden**. Dieser Schutz fängt auch Wand- und Selbstkontakte ab; ein ungültiger Schritt wird verworfen, statt den Körper zu überlappen oder ausserhalb des Bretts zu platzieren. Nach dem Schutz gelten wieder alle bisherigen Kollisionsregeln. Auch unterirdischer Selbstkontakt und tödliches Auftauchen können einen tatsächlich nötigen Phönix auslösen; die bisherigen Schild-Einschränkungen bleiben bestehen.

### Raubtier

Raubtier besitzt **eine Verwendung pro Runde** und läuft 3/5/8 aktive Sekunden. Oberirdische Körperkontakte besiegen normale Gegner sofort; weitere Gegner können während derselben Dauer folgen. Normale beschworene Gegner sind eingeschlossen. Bereits aktive Projektile und Gefahren werden beim Entfernen ihres Erzeugers weitergeführt. Der Effekt erzeugt keine Äpfel und besiegt keine Bosse. Wände, Selbstkontakt, Projektile, Laser, Feuer, Gift, Explosionen und elektrische Gefahren bleiben gefährlich. Unterirdische Segmente greifen keine Oberflächengegner an; oberirdische Restsegmente verwenden ihre tatsächliche Kontaktfläche.

### Doppelgänger

Doppelgänger besitzt **eine Verwendung pro Runde**. Eine unabhängige Geisterschlange mit drei Segmenten lebt 8/12/18 aktive Sekunden. Ihr Schritttempo entspricht dem normalen Spielerintervall, auf Stufe 3 geteilt durch **1,25**. Sie besitzt keine Power-ups, wächst nicht und blockiert die Spielerschlange nicht. Gegner oder Gefahren können jedes ihrer Segmente zerstören; dadurch endet sie ohne Erstattung vorzeitig. Sie arbeitet unabhängig vom Grabzustand des Spielers.

Die Wegsuche erfolgt nur beim logischen Rasterschritt: eine Breitensuche über höchstens das vorhandene **24×20-Brett** berücksichtigt Gegner, Gefahren, Wände und belegte eigene Körperteile; der im nächsten Schritt frei werdende Schwanz bleibt nutzbar. Falls kein sicherer Apfelweg existiert, folgt eine sichere Fortsetzung oder die Schlange wartet. Pro grossem Zeitintervall werden höchstens zwei Bewegungen verarbeitet; die echte Lebensdauer läuft trotzdem vollständig ab. Es gibt keine Wegsuche pro Renderframe.

Nur die echte Nahrung aus `SnakeRules` ist ein Ziel. Ein normaler Apfel gibt **eine**, ein goldener **fünf** Einheiten an dasselbe Spielerwallet und zählt genau einmal, ohne Spieler- oder Geisterwachstum. Der bestehende Nahrungsspawn erzeugt Ersatz. Fake-Äpfel werden weder gesucht noch eingesammelt. `food_in_flight` reserviert einen Magnetapfel exklusiv; ein monotoner `food_generation`-Wert identifiziert jeden echten Spawn. Die Geistersammlung benötigt Zelle **und** passende Generation, entfernt die alte Frucht atomar und kann denselben Apfel nicht doppelt vergüten, selbst wenn später dort erneut ein Apfel erscheint.

### Gemeinsame Zeit und Rundengrenzen

Eigene Fähigkeitstimer zählen ausschliesslich aktive Spielzeit und pausieren in Pause, Menüs, Shop und Bossintro/-abschluss. Aktive Effekte enden sauber bei Rundeende. Zum Start der nächsten Runde füllen Frostwelle und Schockwelle auf zwei, Rückspulung, Raubtier und Doppelgänger auf eine Verwendung auf. Graben behält 2/2/3/3 Verwendungen. Zeitlupe behält ihre normale Abklingzeit, Phönix seinen Run-Verbrauch. Gekaufte Stufen bleiben erhalten. Ein neuer Durchlauf entfernt sämtliche Stufen, Ladungen, Effekte und Abklingzeiten; klassisches Snake verwendet diese Fähigkeiten nicht.

### Zentrale Preisberechnung

Für alle Power-ups gilt `Endpreis = ceil(Grundpreis × (1 + 0.04 × (Runde - 1)))`. Dabei ist `Runde` die **anstehende** Runde: Ein Besuch nach abgeschlossener Runde 1 bietet Upgrades für Runde 2 an; nach Runde 19 gilt Runde 20. Für einen Grundpreis von 10 entstehen die Beispielpreise:

| Anstehende Runde | 1 | 5 | 10 | 15 | 20 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Endpreis in Äpfeln | 10 | 12 | 14 | 16 | 18 |

`SnakePowerUpPrices.for_round(base_price, upcoming_round)` in `scripts/powerups/power_up_prices.gd` berechnet das Aufrunden exakt mit Integer-Prozentwerten. `ROUND_INCREASE_PERCENT = 4` ist die zentrale Konfiguration. Die Resource-Grundpreise bleiben unverändert. Glück beeinflusst weiterhin ausschliesslich Gold- und Shopwahrscheinlichkeiten, nicht Preise. Es gibt keine zusätzliche Währung, nachträgliche Kaufverteuerung oder Rabatte.

Beim Öffnen wird für jeden Slot ein festes Angebot mit Grundpreis, Endpreis, Zielstufe und anstehender Runde gespeichert. Ein einzelner Kauf, Zeitablauf, Snapshots und wiederholte Öffnungsversuche verändern die noch offenen Zitate nicht. Eine gekaufte Karte behält ihren ursprünglichen Preis und Wirkungstext, solange andere Karten des Sets noch offen sind. Sobald alle tatsächlich vorhandenen Karten gekauft sind, wird genau einmal ein kostenloses neues Set für dieselbe anstehende Runde und die nun aktuellen Upgrade-Stufen/Glückwerte erzeugt. Schicksalswürfelzähler und Gratisstatus bleiben dabei unverändert; auch ein manueller Reroll erzeugt ein neues Set. Vollständig maximierter Katalog beendet die Erneuerung ohne Schleife. Normale Shops und erfolgreiche Aktionen werden als dauerhafte [Run-Checkpoints](RUN_CHECKPOINTS.md) gesichert.

### Graben

Linke oder rechte **Shift** aktiviert Graben, ohne die Taste halten zu müssen. Seit der Balancinganpassung vom 31.10.2026 erlauben die Stufen 1–3 genau 3/5/8 erfolgreiche Rasterschritte unter der Oberfläche. Stufe 4 verwendet weiterhin 5 Sekunden aktives Gameplay; Pause friert den Countdown ein. Die vier Stufen besitzen 2/2/3/3 Verwendungen pro Runde. Jede erfolgreiche Aktivierung verbraucht genau eine davon; nach dem Auftauchen des Kopfes kann eine verbleibende Verwendung erneut mit Shift aktiviert werden. Shift während eines laufenden Grabens, Menüs, Shop und Bossintro/-abschluss verbrauchen keine zusätzliche Verwendung. Zu Beginn jeder neuen Runde wird das gesamte stufenabhängige Kontingent aufgefüllt; ungenutzte Verwendungen werden nicht zusätzlich angesammelt. Ein neuer Run löscht den Besitz. Grundpreise und dynamische Preissteigerung bleiben unverändert.

Der Kopf taucht zuerst ab und nach Verbrauch der Reichweite beziehungsweise Zeit zuerst auf. Ein paralleler Tiefenverlauf lässt jedes Körpersegment dem vorauslaufenden Segment folgen; oberirdische Körperteile bleiben gegenüber Gegnern und Gefahren verwundbar. Oberflächengegner, Projektile und Spezialangriffe treffen unterirdische Segmente nicht. Richtungseingaben, normales Bewegungstempo und sämtliche Körperfelder für Selbstkollisionen bleiben erhalten. Unterirdischer Selbstkontakt ist auch mit Schild tödlich. Beim Auftauchen prüft der Controller den Kopf sofort gegen aktive Gefahren und Gegner; dabei helfen weder Schildladung noch bestehende Schildschutzphase. Wände bleiben gefährlich, ausser ein vorhandenes Wandportal greift; Portalnutzung erhält den Tiefenverlauf.

Unterirdisch werden weder echte noch Fake-Äpfel eingesammelt. Der Magnet startet keinen neuen Flug; ein bereits reservierter Apfel bleibt während des Grabens ohne Auszahlung angehalten und folgt nach dem Auftauchen wieder normal. Glücks- und Goldwahrscheinlichkeiten bleiben unverändert. Das HUD zeigt Symbol, Stufe, Shift, verbleibende Verwendungen als Rest/Maximum und verbleibende Felder beziehungsweise Sekunden; sind alle Verwendungen beendet, ist das Symbol ausgegraut. Weltabhängige Ein-/Austrittsöffnungen, kurze Partikel und eine gedämpfte violette Silhouette erhalten die Sichtbarkeit und flüssige Körperinterpolation in allen sechs Welten.

### Glück, Goldäpfel und Magnetflug

Die kombinierte Goldchance berechnet ausschliesslich `PowerUpManager.golden_apple_chance()`: Glück0/1/2/3 gibt0/10/10/20%, Magnet3 addiert2Prozentpunkte. Daraus ergeben sich0/2/10/12/20/22%, keine zweite unabhängige Goldauslosung. `SnakeRules.place_food(..., true)` entscheidet einmal je tatsächlichem Spawn. Ein neuer Apfel nach Spielerfang oder Diebstahl wird neu gewürfelt; reines Verschieben wegen Gegnerbelegung behält den Typ. Nie zusätzliche echte Äpfel; Fake-Äpfel sind ein getrenntes, unverändertes Gegnersystem.

Der Goldapfel hat einen eigenen metallischen, facettierten Apfelkörper mit Reflexionen, Blatt, Schimmer und drei kleinen Glitzerpunkten. Beim Fang entstehen Lichtblitz, begrenzte Goldpartikel und schwebendes**+5**. Beim Fang durch die Spielerschlange gibt er fünf Einheiten an das vorhandene Wallet, aber nur einen Punkt beziehungsweise einen Runden-/Gesamtapfel und ein Wachstumssegment. Beim Doppelgänger entfällt das Wachstum wie unten beschrieben. Normale Äpfel geben weiterhin eine Einheit. Keine vorhandene Audioinfrastruktur, daher kein zusätzliches Soundsystem.

Magnetstufen ersetzen den Radius seit dem 31.10.2026 durch 1/2/3 Rasterfelder; Grundpreise und die zusätzlichen 2 Prozentpunkte Goldchance auf Stufe 3 bleiben unverändert. Massgeblich ist die euklidische Distanz zwischen Rastermittelpunkten von Kopf und echtem Apfel. Beim Start setzt `claim_food()` den eindeutigen Zustand `food_in_flight` und die lose Futterposition auf `NO_CELL`. Damit können Schlange, Apfeldieb und Schattenschlange diesen Apfel nicht gleichzeitig nehmen; die automatische Ersatzplatzierung wartet. Das separate `apple_flight.gd` beschleunigt die sichtbare Frucht zeitbasiert zum jeweils interpolierten Kopf, passt sein Tempo an die Schlangengeschwindigkeit an und begrenzt Einzelschritte. Bei einem Portalzielwechsel fliegt der Apfel weiter, ohne selbst zu teleportieren.

Guthaben und Zähler ändern sich erst bei tatsächlicher sichtbarer Überlappung (höchstens3,5Pixel Abstand, frühestens nach0,1Sekunden). Danach wird genau einmal neues Futter erzeugt, sofern neben dem noch ausstehenden Wachstumssegment Platz bleibt. Das letzte freie Feld wird für dieses Segment reserviert; ein volles Brett und nur durch Gegner blockierte Futterplätze werden getrennt behandelt. Das Wachstumssegment entsteht durch Beibehalten des Schwanzes beim nächsten gültigen Rasterschritt; so entstehen keine doppelten Körperfelder mitten in einer Interpolation. Das ist eine technische Wachstumswarteschlange, keine weitere Belohnung. Pause friert Flug und Effekte ein; Tod/Rundeende/Neustart verwerfen einen noch nicht angekommenen Apfel ohne Guthaben. Vier kurze Sammeleffekte und ein Flug sind maximal aktiv; keine Effekt-Nodes/Tweens für diese Ergänzung.

Jeder Schildkauf setzt die verfügbare Ladung auf genau eins. Stufen1/2 regenerieren nicht; sie können nach Verbrauch weiterhin aufgewertet werden. Stufe3 startet nach jedem Verbrauch einen20-Sekunden-Countdown ausschliesslich während aktivem Gameplay. Pause, Shop, Bossintro/-abschluss und Spielende zählen nicht; Restzeit bleibt über Runden erhalten. Höchstens eine Ladung. Die Werte20s und0,85sSchutzphase sind zentral im PowerUpManager konfiguriert.

Gegnerkörper, Projektile und tödliche Spezialangriffe verwenden denselben Schild-Kollisionspfad; Selbstschutz erst abStufe2, niemals Wandschutz. Nach Verbrauch verhindert die begrenzte0,85sSchutzphase unmittelbare Folgetode durch Gegner und (abStufe2) Selbstkontakt, ohne weitere Ladung abzubuchen oder Eingaben zu sperren. Eine geschützte Selbstkollision bricht ausschliesslich den ungültigen Schritt ab: Körper und Länge bleiben gültig/unverändert, bisherige Richtung wird wiederhergestellt und die ungültig gewordene Inputkette verworfen. Anschliessend kann sofort eine neue sichere Richtung gewählt werden. Ohne Ausweichbewegung endet der Schutz; keine dauerhafte Unverwundbarkeit.

**Kollisionspriorität:** Zuerst Spielfeldgrenze prüfen. Nur ein verfügbares Wandportal darf die nächste Kopfzelle modulo Boardbreite/-höhe auf die Gegenseite setzen; die andere Achse bleibt erhalten. Danach normale Selbst-/Tail-/Futterregeln, danach Gegner-/Angriffskollision am Ziel. Ein reiner Wandteleport kostet keinen Schild; ein Gegner am Ziel kann separat eine Schildladung kosten. Bei geschützter Selbstkollision am Portalziel wird der ungültige Schritt insgesamt verworfen, daher keine Portalentnahme. Ein ungeschützter tödlicher Zielkontakt bleibt tödlich. Ladungen werden nur einmal im autoritativen Schritt abgerechnet, nicht durch Animationen.

Der Kopf teleportiert sofort logisch, der restliche Körper folgt wie gewohnt zellenweise. Die Darstellung interpoliert jede tatsächliche Randüberquerung über die kurze periodische Rasterkante, trennt den Zeichenpfad an Ein-/Austritt und rundet die Teilstücke getrennt. Globale Körperdistanz bleibt für Breite, Muster und echten Schwanz erhalten; keine neue Schwanzspitze an jeder Teilung und keine Verbindung durchs ganze Brett. Ein-/Austrittswirbel werden bei folgenden Segmenten kurz aufgefrischt; keine weiteren Ladungen. Schildring folgt der interpolierten Kopfposition. Transparenter blauer Schimmer, vier Energiepunkte, Trefferblitz/Schockwelle und Aufladeimpuls; Portalwirbel, kleine Partikel und Lichtakzente in sechs Weltfarben. Höchstens acht gemeinsame kurzlebige Effektereignisse, keine Effekt-Nodes oder Shader. Kein vorhandenes Audiosystem, daher kein Sound oder neuer Audio-Unterbau.

Im HUD erscheinen Schildsymbol/Stufe/Ladung beziehungsweise verbraucht, abStufe3Restzeit und Ladefortschritt sowie Portalstufe/Restladungen oder∞. Breite Ansichten nutzen eine kleine Seitenkarte; kompakte Ansichten die vorhandene Fusszeile. Keine Eingaben werden blockiert. Ein neuer Run, Hauptmenü, Classicstart oder Teststart setzt alle Besitz-/Ladungs-/Cooldown-/Effektzustände zurück.

Während des Besuchs stehen Rundentimer, Schlange und Gegner still; Spielfeld und Gefahren sind ausgeblendet. Der Besuch ist zeitlich unbegrenzt. Die 0,14 Sekunden lange Schliessanimation deaktiviert Käufe und Weiter sofort; erst danach startet die nächste Runde. Eine Prüfung von Besuchs-ID und Bildschirm verwirft alte Callbackereignisse nach Hauptmenü oder Neustart. Nicht ausgegebene Äpfel und Besitzstände bleiben zwischen Runden erhalten; ein neuer Run, Classicstart, Hauptmenü und Teststart setzen Runzustände zurück.

## Zuständigkeiten im Code

| Datei | Aufgabe |
|---|---|
| `scripts/powerups/power_up_definition.gd` | Resource mit Metadaten, Preisen, Effekten je Stufe, Ladungsbereich, Taste, Abklingzeit, Voraussetzungen und Erweiterungshooks. |
| `scripts/powerups/active_ability_catalog.gd` | Zentrale IDs, Tasten 1–6 und sieben feste HUD-Slots einschliesslich reservierter 7. |
| `scripts/powerups/power_up_rarities.gd` | Zentrale IDs, deutsche Namen, Farben, Integergewichte und gewichtete Auswahl. |
| `scripts/powerups/power_up_prices.gd` | Gemeinsame, zentral konfigurierbare Integer-Preisformel für die anstehende Runde. |
| `scripts/powerups/power_up_manager.gd` | Registrierung, feste Shopbesuche, Kaufprüfung, Besitz, Stufen, Ladungen und Lifecycle. |
| `resources/powerups/*.tres` | Zwölf freigegebene Definitionen mit Grundpreisen, Texten, Stufeneffekten und gegebenenfalls Ladungen je Stufe. |
| `scripts/roguelike/burrow_state.gd` | Rundenlokale Grabnutzung, Reichweite/Zeit, Segmenttiefen und Ein-/Austrittsöffnungen; kein eigener Besitz oder Wallet. |
| `scripts/roguelike/movement_history.gd` | Begrenzter echter Bewegungsverlauf und zeitlich aufgelöste Rückwärtsfolge; kein Inventar- oder Weltrollback. |
| `scripts/roguelike/ghost_snake.gd` | Dreisegmentiger Helfer, Rasterwegfindung, Bewegung, Lebensdauer und Auflösung. |
| `scripts/enemies/enemy_ability_status.gd` | Reale Frost-/Betäubungsdauer und zentrale Geschwindigkeitsfaktoren für Gegner. |
| `scripts/roguelike/apple_flight.gd`, `scripts/presentation/collectible_apple_art.gd` | Zeitbasierter reservierter Flug und rein visuelle Gold-/Magnet-/Sammeleffekte. |
| `scripts/presentation/ability_art.gd` | Begrenzte rein visuelle Schild-/Portalereignisse; keine Kollisionsflächen. |
| `scripts/presentation/active_ability_art.gd` | Begrenzte neue Wellen, Statusmotive, Geister-/Rückspuldarstellung, Phönix und HUD-Symbole. |
| `scripts/ui/ability_status_view.gd` | Sieben aktive Slots, passive Anzeigen, Ladungen und Countdown/Fortschritt aus Snapshots. |
| `scripts/roguelike/apple_wallet.gd` | Bestehendes Runwallet; `try_spend()` ändert nur verfügbares Guthaben. |
| `scripts/ui/power_up_shop_card.gd` | Wiederverwendbare native Angebotskarte und fünf Raritätsstile. |
| `scripts/ui/power_up_shop_view.gd` | Drei persistente Karten, Guthaben, Besitzübersicht und Übergang. |
| `scripts/ui/snake_menus.gd` | Shop an vorhandene Layout-/Fokus-/Menüsignale anbinden. |
| `scripts/game_controller.gd` | Rundenabschluss, Shopzustand, Kaufabsichten, Ende/Start und Reset verbinden. |

RoundManager-Zustände und Rundenplan bleiben erhalten. Der Shop ist ein Controllerbildschirm bei `ROUND_COMPLETE`; es gibt kein zweites Währungssystem. Definitionen, Besitz und Angebote liegen nur im Speicher. SQLite, persönliche Anzeige-/Designeinstellungen und ursprüngliche Pygame-Daten bleiben unverändert.

## Fünf Seltenheiten und exakte Auswahl

| ID | Anzeige | Farbe | Gewicht von 10000 | Grundwahrscheinlichkeit |
|---|---|---|---:|---:|
| `common` | Gewöhnlich | Grau | 5495 | 54,95 % |
| `rare` | Selten | Blau | 3000 | 30 % |
| `epic` | Episch | Violett | 1200 | 12 % |
| `legendary` | Legendär | Gold | 300 | 3 % |
| `galactic` | Galaktisch | Türkis/kosmisch | 5 | 0,05 % |

Die zentralen Konstanten ergeben 10000 Tickets und exakt 100 %. Ein gleichverteilter Integerwurf von 0–9999 trifft Galaktisch bei 9995–9999: genau fünf Tickets, keine gerundete Prozentzahl. Jeder Angebotsplatz beginnt mit einem unabhängigen Grundwurf. Innerhalb einer vorhandenen Seltenheit wird gleichverteilt eine geeignete Definition gewählt.

Fehlt eine geeignete Definition der gewürfelten Seltenheit, erfolgt ein zweiter gewichteter Wurf ausschliesslich über verfügbare Seltenheiten mit den relativen Gewichten des beim Generieren gültigen Glückprofils. Das verändert die gespeicherten Grundgewichte nicht. Bei lückenhaftem Pool sind die tatsächlich sichtbaren Anteile deshalb bedingt auf verfügbare Definitionen. Nach Auswahl wird die ID für diesen Besuch entfernt; drei Plätze können keine Duplikate enthalten. Bei weniger als drei geeigneten Definitionen bleiben restliche Plätze leer. Ein vollständig leerer Pool ist ein regulärer Zustand.

### Shopchancen mit Glück – Anpassung02.11.2026

| Seltenheit | Ohne Glück | Stufe1 | Stufe2 | Stufe3 |
| --- | ---: | ---: | ---: | ---: |
| Gewöhnlich | 54,95 % | 47,95 % | 40,90 % | 30,80 % |
| Selten | 30 % | 32,50 % | 35 % | 38 % |
| Episch | 12 % | 15 % | 18 % | 23 % |
| Legendär | 3 % | 4,50 % | 6 % | 8 % |
| Galaktisch | 0,05 % | 0,05 % | 0,10 % | 0,20 % |
| Total | 100 % | 100 % | 100 % | 100 % |

Jede Stufe verbessert seltenere Angebote. Stufe1 lässt den galaktischen Anteil ausdrücklich bei0,05 %, erhöht aber Selten/Episch/Legendär; kein künstlicher Galaktisch-Ausschluss. Alle Profile umfassen exakt10000 Integer-Tickets. Die frühere bestätigte Stufe3-Interpretation mit zusätzlichen20 % auf höhere Stufe2-Gewichte ist durch diesen ausdrücklichen Folgeauftrag ersetzt; historische Aussagen bleiben im Journal erhalten. Goldchancen10/10/20 % und Grundpreise7/9/16 bleiben unverändert, ebenso der zusätzliche Magnetbonus.

Die aktuelle Besitzstufe wird beim Erzeugen eines Besuchs gelesen; jeder der drei Plätze würfelt individuell mit diesem Profil. Beim Kauf/Upgrade ändert sich die zentrale Konfiguration sofort, bereits erzeugte Karten und Preise werden jedoch nicht neu gewürfelt. Alle danach erzeugten Angebote verwenden den neuen Besitz. Maximierte Produkte und bereits ausgewählte IDs bleiben ausgeschlossen. Fehlt eine kaufbare Seltenheit, gilt ihr bedingtes relatives Gewicht unter den noch verfügbaren Seltenheiten: `Gewicht / Summe verfügbarer Gewichte`; zusammen immer100 %. Die bestehende zweistufige Zufallsauswahl realisiert diese Verteilung unverändert. Bei weniger als drei Produkten bleiben Plätze leer, ohne verfügbares Produkt keine Ziehung. Rerolls nur mit Schicksalswürfel wie oben beschrieben; keine Seltenheitsbegrenzungen oder geänderten Kaufpreisregeln.

Der Produktionspool enthält Produkte aller fünf Seltenheiten. Sind alle verfügbar, gelten die Tabellenwerte pro Platz. Die Sandbox verwendet weiterhin den direkten vollständigen Katalog und erzeugt keine Zufallsangebote; gesetzter Glückbesitz liefert dasselbe zentrale Profil ohne Sonderverteilung.

## Definitionen und Erweiterung

Eine `SnakePowerUpDefinition`-Resource besitzt `id`, `display_name`, `description`, `icon`, `rarity`, `price`, `max_level`, `permanent`, `consumable`, `charges_per_purchase`, `allow_at_max_level` und `prerequisites` sowie optionale `level_prices`, `level_descriptions`, `level_charges`. Für aktive Fähigkeiten kommen `activation_key`, `icon_glyph`, `charge_scope`, `cooldown_seconds` und `level_effects` hinzu. Stufeneffekte enthalten etwa Radius, Dauer, Rückschritte oder Geschwindigkeitsfaktor. `price_for_level(level)` liefert den unveränderten Grundpreis der jeweiligen Stufe; die finale Rundenberechnung erfolgt ausschliesslich beim Erzeugen eines Shopangebots. Die pro-Stufe-Methoden liefern ausserdem den Wirkungstext und setzen bei Bedarf exakte Upgrade-Ladungen. `max_level` ist je Definition frei: Graben verwendet 4, die übrigen Produkte 3. Aktuelle Stufe, Ladungen, Verbrauch, Effektrestzeit und Abklingzeit gehören zum bestehenden `_owned`-Runbesitz im Manager, nicht zur gemeinsam registrierten Definition. Es gibt keine zweite Besitzverwaltung. `charges_per_purchase = -1` bedeutet, dass diese allgemeine Kaufregel keine zusätzlichen Ladungen vergibt; genaue Stufenladungen kommen gegebenenfalls aus `level_charges`.

Voraussetzungen sind eine Zuordnung benötigter Power-up-IDs zu Mindeststufen. Weitere Bedingungen können spätere Resource-Unterklassen über `purchase_requirement(context)` ergänzen. Standardmässig werden ausgereizte Definitionen nicht angeboten; `allow_at_max_level` ist der ausdrückliche spätere Definitionsoverride. Eine temporäre Kennzeichnung allein erfindet keine Lebensdauer und löscht keinen Besitzstand.

Für ein später beschlossenes Power-up:

1. Metadaten als Resource beziehungsweise Unterklasse anlegen und die vom Nutzer festgelegten Werte eintragen.
2. Resource zentral mit `power_up_manager.register_definition(definition)` vor dem Shopbesuch registrieren. Der Manager validiert und kopiert sie; keine Einzelfallverzweigung in Karten, Zufallsauswahl oder Kaufcode nötig.
3. Die ausdrücklich beauftragte Wirkung an den passenden Schnittstellen der Resource ergänzen. Die Basishooks `round_started(context)`, `round_ended(context)` und `charge_consumed(context)` sind aktuell leer. Weitere Wirkungszeitpunkte können dann entsprechend dem konkreten Auftrag ergänzt werden.
4. Definition, Wirkung und Interaktionen gezielt testen. Technische Testdefinitionen bleiben ausschliesslich in Tests oder ignorierten QA-Helfern.

`on_round_started(round_number, context)` und `on_round_ended(round_number, context)` dispatchen einmal pro tatsächlicher Rundengrenze. Rundeende umfasst erfolgreichen Ablauf sowie einen endgültigen Tod; eine erfolgreiche Phönixrettung beendet die Runde nicht. Tod öffnet keinen Shop. Hookkontexte enthalten ID, Rundennummer, kopierten Eigen-/Gesamtbesitz und das echte Walletguthaben. `consume_charge(id, amount, context)` verwaltet erlaubte Ladungsentnahmen. `can_activate_ability()` prüft ohne Entnahme; erst nach den weltabhängigen Sicherheitsprüfungen bestätigt `activate_ability()` die Aktivierung. `advance_gameplay()` und `next_effect_boundary()` halten zeitliche Grenzen exakt; die Bool-Rückgabe von `advance_gameplay()` meldet weiterhin ausschliesslich Schildregeneration. Der Manager liefert mit `burrow_level()` beziehungsweise `ability_snapshot().burrow_level` die Grab-Besitzstufe; der Controller und `BurrowState` verwalten Grabaktivierung, Rundenverfügbarkeit und Tiefenverlauf getrennt. `ability_snapshot()` liefert die sieben festen Slots, Fähigkeitendaten und den passiven Phönix für die UI. Die freigegebenen Wirkungen verwenden die vorhandenen Controller-/Rules-/Director-Schnittstellen.

## Feste Angebote und sichere Käufe

`open_shop(completed_round, wallet)` erzeugt höchstens einen Besuch je abgeschlossener Runde 1–19. Wiederholtes Öffnen wählt nicht neu. Ein Snapshot enthält Session-ID, `completed_round`, `upcoming_round = completed_round + 1`, aktuelles Guthaben, immer drei Slots und kopierte Besitz-/Angebotsdaten. Jedes belegte Angebot enthält die beim Öffnen eingefrorenen Felder `base_price`, `price` (Endpreis), `upgrade_level`, `upcoming_round` und `description`. `level` bleibt die aktuelle Besitzstufe und wird nach dem Kauf aktualisiert. Besitz-Snapshots beschreiben weiterhin den Besitz beziehungsweise nächsten Grundpreis; die UI und Kaufprüfung verwenden stets den eingefrorenen Endpreis des konkreten Angebots. Die Sessionfolge bleibt über `reset_run()` monoton; alte Kaufereignisse passen dadurch auch nach einem Neustart nicht zu einem neuen Besuch.

Die UI meldet `shop_buy:<session_id>:<slot>`. `purchase()` prüft Session, Slot, bereits gekaufte Karte, Maximalstufe, Voraussetzungen, Zielstufe und Guthaben erneut. Sowohl `can_buy` als auch `wallet.try_spend(offer.price)` verwenden denselben gespeicherten Endpreis. Erst nach erfolgreicher Prüfung wird einmalig abgebucht, Besitz/Stufe/Ladungen aktualisiert und der Slot als gekauft markiert. Fehlgeschlagene Prüfungen buchen nichts ab. Ein Reentrancyguard sperrt verschachtelte Käufe und Zustandsänderungen während Prüf-/Hookaufrufen. Registrierung kopiert Resources; UI-Snapshots können die internen Preise/Angebote nicht überschreiben.

Nicht bezahlbare Karten sind deaktiviert; Käufe aktualisieren Guthaben und dieselben Karteninstanzen sofort. Gekaufte Karten bleiben **Gekauft**, ohne Ersatzangebot. `close_shop(session_id)` sperrt weitere Käufe, erhält aber die Bindung an dasselbe Runwallet für korrekte spätere Hookdaten. `reset_run()` verwirft Angebote/Besitz/Ladungen/Visitdaten, erhält registrierte Definitionen und erzeugt keine zweite Währung.

## Darstellung und Prüfgrenzen

Alle Karten besitzen eigene Raritätsrahmen; Legendär und Galaktisch ergänzen begrenzte Idle-Akzente. Galaktisch hat einen mehrfarbigen kosmischen Rahmen, Lichtpunkte und eine längere Erscheinungsanimation. Es werden keine Partikel-Nodes pro Funke angelegt. Dekorative Controls ignorieren Mauseingaben; Scrollbesitz und native Buttons bleiben bedienbar. Während Kaufaktualisierungen werden Karten nicht neu aufgebaut oder neu ausgewürfelt. Lange Texte sind zusätzlich über Tooltips lesbar.

Automatische Tests liegen in `test_power_up_shop.gd`, `test_shop_ui.gd`, `test_shop_app.gd`, `test_power_up_effects.gd` und `test_power_up_effects_app.gd`; `test_luck_powerups.gd`, `test_apple_flight.gd` und `test_luck_magnet_app.gd` prüfen Glück/Gold/Magnet. `test_dynamic_prices.gd` prüft die bisherigen Grundpreise über Runde 1–20, Rundenzuordnung, feste Angebote, exakte Abbuchung, Kaufguards, unveränderte Glück-/Seltenheitswirkung sowie vier Graben-Upgrades und deren Maximalstufe. Die neuen Suiten `test_active_ability_inventory.gd`, `test_movement_history.gd`, `test_ghost_snake.gd`, `test_ability_enemy_effects.gd`, `test_active_ability_presentation.gd` und `test_seven_abilities_app.gd` prüfen die neuen Definitionen/Preise, Timer, Verlauf, Nahrungsgenerationen, Gegnerstatus, Darstellung und echte Controller-Verbindungen. Tatsächlich ausgeführte Befehle, Ergebnisse, native Bilder, Fehlversuche und offene menschliche Prüfungen stehen in [TESTING.md](TESTING.md). Frühere allgemeine Freigaben bleiben im Journal erhalten; der neue Auftrag für sieben Fähigkeiten erlaubt keine eigenständigen Commits, Pushes oder Merges.
