# Roguelike-Shop: vier Power-ups

Stand: **30.10.2026**, PU-01 bis PU-04 sowie LUCK-01 bis LUCK-04 auf der bestehenden SHOP-Architektur. Der Produktionspool enthält Schutzschild, Wandportal, Glück und Apfelmagnet, jeweils mit drei Stufen. Die vorhandenen Seltenheiten, Kaufguards, drei festen Plätze und das bestehende Apfelwallet bleiben erhalten. Ohne Glück gelten unverändert die Grundgewichte. Keine Testprodukte im regulären Spiel und keine neue Währung.

## Ablauf und Bedienung

Nach jeder überlebten Runde 1–19 öffnet der **POWER-UP-SHOP**. Nach Bossrunde 10 läuft zuerst dessen bisherige harmlose Abschlussanimation, einschliesslich Pause mit ESC/P; danach verschwindet auch die letzte Bossgrafik. Nach Runde 20 bleiben Hydra-Abschluss und Sieg erhalten. Klassisches Snake verwendet keinen Shop.

Der Shop zeigt abgeschlossene Runde, Apfelguthaben, drei Angebotsplätze und gekaufte Power-ups mit Stufen/Ladungen. Aus vier geeigneten Definitionen erscheinen drei unterschiedliche Angebote. Bei weniger als drei geeigneten Definitionen bleiben die übrigen Plätze leer. Erreichte Maximalstufen werden nicht mehr angeboten. Sind alle maximal, lautet der reguläre Leerzustand **Noch keine Power-ups verfügbar**. **Nächste Runde** funktioniert ohne Kauf. ESC führt ins Hauptmenü und beendet den Run. Tab/Enter und Maus bedienen die nativen Buttons; F11 bleibt verfügbar.

## Fähigkeiten und Preise

| Fähigkeit | Seltenheit | Stufe1 | Stufe2 | Stufe3 |
| --- | --- | --- | --- | --- |
| Schutzschild | Selten/Blau | 6Äpfel: ein Gegnertreffer | 8Äpfel: zusätzlich Selbstkontakt | 12Äpfel: zusätzlich Regeneration20s |
| Wandportal | Gewöhnlich/Grau | 5Äpfel: eine Ladung | 6Äpfel: setzt Restladungen auf zwei | 11Äpfel: unbegrenzt |
| Glück | Selten/Blau | 7Äpfel: 10%Goldchance | 9Äpfel: weiterhin10%, besserer nächster Shop | 16Äpfel: 20%, höhere Shopstufen nochmals+20% |
| Apfelmagnet | Gewöhnlich/Grau | 4Äpfel: Radius2 | 6Äpfel: Radius4 | 10Äpfel: Radius6 und+2Prozentpunkte Goldchance |

### Glück, Goldäpfel und Magnetflug

Die kombinierte Goldchance berechnet ausschliesslich `PowerUpManager.golden_apple_chance()`: Glück0/1/2/3 gibt0/10/10/20%, Magnet3 addiert2Prozentpunkte. Daraus ergeben sich0/2/10/12/20/22%, keine zweite unabhängige Goldauslosung. `SnakeRules.place_food(..., true)` entscheidet einmal je tatsächlichem Spawn. Ein neuer Apfel nach Spielerfang oder Diebstahl wird neu gewürfelt; reines Verschieben wegen Gegnerbelegung behält den Typ. Nie zusätzliche echte Äpfel; Fake-Äpfel sind ein getrenntes, unverändertes Gegnersystem.

Der Goldapfel hat einen eigenen metallischen, facettierten Apfelkörper mit Reflexionen, Blatt, Schimmer und drei kleinen Glitzerpunkten. Beim Fang entstehen Lichtblitz, begrenzte Goldpartikel und schwebendes**+5**. Er gibt fünf Einheiten an das vorhandene Wallet, aber nur einen Punkt beziehungsweise einen Runden-/Gesamtapfel und ein Wachstumssegment. Normale Äpfel geben weiterhin eine Einheit. Keine vorhandene Audioinfrastruktur, daher kein zusätzliches Soundsystem.

Magnetstufen ersetzen den Radius durch2/4/6 Rasterfelder. Massgeblich ist die euklidische Distanz zwischen Rastermittelpunkten von Kopf und echtem Apfel. Beim Start setzt `claim_food()` den eindeutigen Zustand `food_in_flight` und die lose Futterposition auf `NO_CELL`. Damit können Schlange, Apfeldieb und Schattenschlange diesen Apfel nicht gleichzeitig nehmen; die automatische Ersatzplatzierung wartet. Das separate `apple_flight.gd` beschleunigt die sichtbare Frucht zeitbasiert zum jeweils interpolierten Kopf, passt sein Tempo an die Schlangengeschwindigkeit an und begrenzt Einzelschritte. Bei einem Portalzielwechsel fliegt der Apfel weiter, ohne selbst zu teleportieren.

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
| `scripts/powerups/power_up_definition.gd` | Godot-Resource mit Metadaten, Voraussetzungen und wirkungsfreien Erweiterungshooks. |
| `scripts/powerups/power_up_rarities.gd` | Zentrale IDs, deutsche Namen, Farben, Integergewichte und gewichtete Auswahl. |
| `scripts/powerups/power_up_manager.gd` | Registrierung, feste Shopbesuche, Kaufprüfung, Besitz, Stufen, Ladungen und Lifecycle. |
| `resources/powerups/shield.tres`, `wall_portal.tres`, `luck.tres`, `apple_magnet.tres` | Vier freigegebene Definitionen mit Preisen, Texten und gegebenenfalls Ladungen jeStufe. |
| `scripts/roguelike/apple_flight.gd`, `scripts/presentation/collectible_apple_art.gd` | Zeitbasierter reservierter Flug und rein visuelle Gold-/Magnet-/Sammeleffekte. |
| `scripts/presentation/ability_art.gd` | Begrenzte rein visuelle Schild-/Portalereignisse; keine Kollisionsflächen. |
| `scripts/ui/ability_status_view.gd` | HUD-Symbol, Stufe, Ladungen und Regenerationsfortschritt aus Snapshots. |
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

### Shopchancen mit Glück

| Seltenheit | Glück0/1 | Glück2 | Glück3 |
| --- | ---: | ---: | ---: |
| Gewöhnlich | 54,95% | 40,9% | 29,08% |
| Selten | 30% | 35% | 42% |
| Episch | 12% | 18% | 21,6% |
| Legendär | 3% | 6% | 7,2% |
| Galaktisch | 0,05% | 0,1% | 0,12% |

Jede Spalte umfasst genau 10000 Tickets beziehungsweise 100 %. Stufe 3 multipliziert alle vier höheren Stufe-2-Gewichte mit 1,2; Gewöhnlich erhält den Rest. Der Nutzer hat diese Auslegung des Zusatzes «nochmal um 1/5» ausdrücklich bestätigt: «Ja, zusätzliche 20 % verwenden». Die Gewichte sind zentral konfiguriert. Nur neu generierte Besuche verwenden den dann aktuellen Besitz; ein Kauf würfelt bestehende Angebote nicht neu. Der aktuelle Pool hat nur gewöhnliche und seltene Produkte. Der bestehende relative Fallback berücksichtigt verfügbare Seltenheiten; die sichtbaren Kartenanteile sind deshalb nicht identisch mit einer Tabelle, für die alle fünf Seltenheiten verfügbar wären.

## Definitionen und Erweiterung

Eine `SnakePowerUpDefinition`-Resource besitzt `id`, `display_name`, `description`, `icon`, `rarity`, `price`, `max_level`, `permanent`, `consumable`, `charges_per_purchase`, `allow_at_max_level` und `prerequisites` sowie optionale `level_prices`, `level_descriptions`, `level_charges`. Die neuen pro-Stufe-Methoden liefern den nächsten Preis/Text und setzen bei Bedarf exakte Upgrade-Ladungen. Aktuelle Stufe, Ladungen und Aktivstatus gehören getrennt zum Runbesitz, nicht zur gemeinsam registrierten Definition. `charges_per_purchase = -1` bedeutet, dass kein Ladungszähler verwendet wird.

Voraussetzungen sind eine Zuordnung benötigter Power-up-IDs zu Mindeststufen. Weitere Bedingungen können spätere Resource-Unterklassen über `purchase_requirement(context)` ergänzen. Standardmässig werden ausgereizte Definitionen nicht angeboten; `allow_at_max_level` ist der ausdrückliche spätere Definitionsoverride. Eine temporäre Kennzeichnung allein erfindet keine Lebensdauer und löscht keinen Besitzstand.

Für ein später beschlossenes Power-up:

1. Metadaten als Resource beziehungsweise Unterklasse anlegen und die vom Nutzer festgelegten Werte eintragen.
2. Resource zentral mit `power_up_manager.register_definition(definition)` vor dem Shopbesuch registrieren. Der Manager validiert und kopiert sie; keine Einzelfallverzweigung in Karten, Zufallsauswahl oder Kaufcode nötig.
3. Die ausdrücklich beauftragte Wirkung an den passenden Schnittstellen der Resource ergänzen. Die Basishooks `round_started(context)`, `round_ended(context)` und `charge_consumed(context)` sind aktuell leer. Weitere Wirkungszeitpunkte können dann entsprechend dem konkreten Auftrag ergänzt werden.
4. Definition, Wirkung und Interaktionen gezielt testen. Technische Testdefinitionen bleiben ausschliesslich in Tests oder ignorierten QA-Helfern.

`on_round_started(round_number, context)` und `on_round_ended(round_number, context)` dispatchen einmal pro tatsächlicher Rundengrenze. Rundeende umfasst erfolgreichen Ablauf sowie Wand-/Selbst-/Gegnertod; Tod öffnet keinen Shop. Hookkontexte enthalten ID, Rundennummer, kopierten Eigen-/Gesamtbesitz und das echte Walletguthaben. `consume_charge(id, amount, context)` verwaltet erlaubte Ladungsentnahmen. Die vier freigegebenen Wirkungen werden über die schmalen Controller-/Rules-Schnittstellen angewendet; andere Gameplayregeln bleiben erhalten.

## Feste Angebote und sichere Käufe

`open_shop(completed_round, wallet)` erzeugt höchstens einen Besuch je abgeschlossener Runde 1–19. Wiederholtes Öffnen wählt nicht neu. Ein Snapshot enthält Session-ID, Runde, aktuelles Guthaben, immer drei Slots und kopierte Besitz-/Angebotsdaten. Die Sessionfolge bleibt über `reset_run()` monoton; alte Kaufereignisse passen dadurch auch nach einem Neustart nicht zu einem neuen Besuch.

Die UI meldet `shop_buy:<session_id>:<slot>`. `purchase()` prüft Session, Slot, bereits gekaufte Karte, Maximalstufe, Voraussetzungen und Guthaben erneut. Erst danach wird einmalig `wallet.try_spend(price)` aufgerufen, Besitz/Stufe/Ladungen aktualisiert und der Slot als gekauft markiert. Fehlgeschlagene Prüfungen buchen nichts ab. Ein Reentrancyguard sperrt verschachtelte Käufe und Zustandsänderungen während Prüf-/Hookaufrufen. Registrierung kopiert Resources; UI-Snapshots können die internen Preise/Angebote nicht überschreiben.

Nicht bezahlbare Karten sind deaktiviert; Käufe aktualisieren Guthaben und dieselben Karteninstanzen sofort. Gekaufte Karten bleiben **Gekauft**, ohne Ersatzangebot. `close_shop(session_id)` sperrt weitere Käufe, erhält aber die Bindung an dasselbe Runwallet für korrekte spätere Hookdaten. `reset_run()` verwirft Angebote/Besitz/Ladungen/Visitdaten, erhält registrierte Definitionen und erzeugt keine zweite Währung.

## Darstellung und Prüfgrenzen

Alle Karten besitzen eigene Raritätsrahmen; Legendär und Galaktisch ergänzen begrenzte Idle-Akzente. Galaktisch hat einen mehrfarbigen kosmischen Rahmen, Lichtpunkte und eine längere Erscheinungsanimation. Es werden keine Partikel-Nodes pro Funke angelegt. Dekorative Controls ignorieren Mauseingaben; Scrollbesitz und native Buttons bleiben bedienbar. Während Kaufaktualisierungen werden Karten nicht neu aufgebaut oder neu ausgewürfelt. Lange Texte sind zusätzlich über Tooltips lesbar.

Automatische Tests liegen in `test_power_up_shop.gd`, `test_shop_ui.gd`, `test_shop_app.gd` sowie den neuen `test_power_up_effects.gd` und `test_power_up_effects_app.gd`; bisherige Integrationssuiten behalten ihre Mechanikprüfungen und erhalten nur notwendige Shop-Flow-/Warteerwartungen. Tatsächliche Befehle, Counts, native Bilder, Fehlversuche und nicht durchgeführte menschliche Prüfungen stehen in [TESTING.md](TESTING.md). Die drei neuen Suiten test_luck_powerups.gd, test_apple_flight.gd und test_luck_magnet_app.gd prüfen Glück/Gold/Magnet. PU-04 und LUCK-04 bleiben zur menschlichen Beurteilung offen. Keine Commit-/Push-/Mergefreigabe für diesen neuen Auftrag.
