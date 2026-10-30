# Roguelike-Shop: Grundlage für spätere Power-ups

Stand: **30.10.2026**, SHOP-01 bis SHOP-05. Der Produktionspool ist leer. Diese Erweiterung bereitet Angebote, Käufe, Besitzstände und Oberfläche vor; konkrete Power-ups und ihre Wirkungen, Preise oder Stufen legt der Nutzer später fest. Es gibt keine neuen Spielwirkungen und keine Testprodukte im regulären Spiel.

## Ablauf und Bedienung

Nach jeder überlebten Runde 1–19 öffnet der **POWER-UP-SHOP**. Nach Bossrunde 10 läuft zuerst dessen bisherige harmlose Abschlussanimation, einschliesslich Pause mit ESC/P; danach verschwindet auch die letzte Bossgrafik. Nach Runde 20 bleiben Hydra-Abschluss und Sieg erhalten. Klassisches Snake verwendet keinen Shop.

Der Shop zeigt abgeschlossene Runde, vorhandenes Apfelguthaben, drei Angebotsplätze und gegebenenfalls gekaufte Power-ups mit Stufen/Ladungen. Aktuell lautet der Leerzustand **Noch keine Power-ups verfügbar**; die drei leeren Karten sind keine Produkte und können nicht gekauft werden. **Nächste Runde** funktioniert ohne Kauf. ESC führt wie bei den bisherigen Ergebnisansichten ins Hauptmenü und beendet den Run. Tab/Enter und Maus bedienen die nativen Buttons; F11 bleibt verfügbar.

Während des Besuchs stehen Rundentimer, Schlange und Gegner still; Spielfeld und Gefahren sind ausgeblendet. Der Besuch ist zeitlich unbegrenzt. Die 0,14 Sekunden lange Schliessanimation deaktiviert Käufe und Weiter sofort; erst danach startet die nächste Runde. Eine Prüfung von Besuchs-ID und Bildschirm verwirft alte Callbackereignisse nach Hauptmenü oder Neustart. Nicht ausgegebene Äpfel und Besitzstände bleiben zwischen Runden erhalten; ein neuer Run, Classicstart, Hauptmenü und Teststart setzen Runzustände zurück.

## Zuständigkeiten im Code

| Datei | Aufgabe |
|---|---|
| `scripts/powerups/power_up_definition.gd` | Godot-Resource mit Metadaten, Voraussetzungen und wirkungsfreien Erweiterungshooks. |
| `scripts/powerups/power_up_rarities.gd` | Zentrale IDs, deutsche Namen, Farben, Integergewichte und gewichtete Auswahl. |
| `scripts/powerups/power_up_manager.gd` | Registrierung, feste Shopbesuche, Kaufprüfung, Besitz, Stufen, Ladungen und Lifecycle. |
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

Fehlt eine geeignete Definition der gewürfelten Seltenheit, erfolgt ein zweiter gewichteter Wurf ausschliesslich über verfügbare Seltenheiten mit ihren ursprünglichen relativen Gewichten. Das verändert die gespeicherten Grundgewichte nicht. Bei lückenhaftem Pool sind die tatsächlich sichtbaren Anteile deshalb bedingt auf verfügbare Definitionen. Nach Auswahl wird die ID für diesen Besuch entfernt; drei Plätze können keine Duplikate enthalten. Bei weniger als drei geeigneten Definitionen bleiben restliche Plätze leer. Ein vollständig leerer Pool ist ein regulärer Zustand.

## Definitionen und Erweiterung

Eine `SnakePowerUpDefinition`-Resource besitzt `id`, `display_name`, `description`, `icon`, `rarity`, `price`, `max_level`, `permanent`, `consumable`, `charges_per_purchase`, `allow_at_max_level` und `prerequisites`. Aktuelle Stufe, Ladungen und Aktivstatus gehören getrennt zum Runbesitz, nicht zur gemeinsam registrierten Definition. `charges_per_purchase = -1` bedeutet, dass kein Ladungszähler verwendet wird.

Voraussetzungen sind eine Zuordnung benötigter Power-up-IDs zu Mindeststufen. Weitere Bedingungen können spätere Resource-Unterklassen über `purchase_requirement(context)` ergänzen. Standardmässig werden ausgereizte Definitionen nicht angeboten; `allow_at_max_level` ist der ausdrückliche spätere Definitionsoverride. Eine temporäre Kennzeichnung allein erfindet keine Lebensdauer und löscht keinen Besitzstand.

Für ein später beschlossenes Power-up:

1. Metadaten als Resource beziehungsweise Unterklasse anlegen und die vom Nutzer festgelegten Werte eintragen.
2. Resource zentral mit `power_up_manager.register_definition(definition)` vor dem Shopbesuch registrieren. Der Manager validiert und kopiert sie; keine Einzelfallverzweigung in Karten, Zufallsauswahl oder Kaufcode nötig.
3. Die ausdrücklich beauftragte Wirkung an den passenden Schnittstellen der Resource ergänzen. Die Basishooks `round_started(context)`, `round_ended(context)` und `charge_consumed(context)` sind aktuell leer. Weitere Wirkungszeitpunkte können dann entsprechend dem konkreten Auftrag ergänzt werden.
4. Definition, Wirkung und Interaktionen gezielt testen. Technische Testdefinitionen bleiben ausschliesslich in Tests oder ignorierten QA-Helfern.

`on_round_started(round_number, context)` und `on_round_ended(round_number, context)` dispatchen einmal pro tatsächlicher Rundengrenze. Rundeende umfasst erfolgreichen Ablauf sowie Wand-/Selbst-/Gegnertod; Tod öffnet keinen Shop. Hookkontexte enthalten ID, Rundennummer, kopierten Eigen-/Gesamtbesitz und das echte Walletguthaben. `consume_charge(id, amount, context)` verwaltet erlaubte Ladungsentnahmen. Aktuelle Implementierung ändert keine Snake-/Gegnerregel. Die konkrete Wirkung ist weiterhin eine spätere Aufgabe.

## Feste Angebote und sichere Käufe

`open_shop(completed_round, wallet)` erzeugt höchstens einen Besuch je abgeschlossener Runde 1–19. Wiederholtes Öffnen wählt nicht neu. Ein Snapshot enthält Session-ID, Runde, aktuelles Guthaben, immer drei Slots und kopierte Besitz-/Angebotsdaten. Die Sessionfolge bleibt über `reset_run()` monoton; alte Kaufereignisse passen dadurch auch nach einem Neustart nicht zu einem neuen Besuch.

Die UI meldet `shop_buy:<session_id>:<slot>`. `purchase()` prüft Session, Slot, bereits gekaufte Karte, Maximalstufe, Voraussetzungen und Guthaben erneut. Erst danach wird einmalig `wallet.try_spend(price)` aufgerufen, Besitz/Stufe/Ladungen aktualisiert und der Slot als gekauft markiert. Fehlgeschlagene Prüfungen buchen nichts ab. Ein Reentrancyguard sperrt verschachtelte Käufe und Zustandsänderungen während Prüf-/Hookaufrufen. Registrierung kopiert Resources; UI-Snapshots können die internen Preise/Angebote nicht überschreiben.

Nicht bezahlbare Karten sind deaktiviert; Käufe aktualisieren Guthaben und dieselben Karteninstanzen sofort. Gekaufte Karten bleiben **Gekauft**, ohne Ersatzangebot. `close_shop(session_id)` sperrt weitere Käufe, erhält aber die Bindung an dasselbe Runwallet für korrekte spätere Hookdaten. `reset_run()` verwirft Angebote/Besitz/Ladungen/Visitdaten, erhält registrierte Definitionen und erzeugt keine zweite Währung.

## Darstellung und Prüfgrenzen

Alle Karten besitzen eigene Raritätsrahmen; Legendär und Galaktisch ergänzen begrenzte Idle-Akzente. Galaktisch hat einen mehrfarbigen kosmischen Rahmen, Lichtpunkte und eine längere Erscheinungsanimation. Es werden keine Partikel-Nodes pro Funke angelegt. Dekorative Controls ignorieren Mauseingaben; Scrollbesitz und native Buttons bleiben bedienbar. Während Kaufaktualisierungen werden Karten nicht neu aufgebaut oder neu ausgewürfelt. Lange Texte sind zusätzlich über Tooltips lesbar.

Automatische Tests liegen in `test_power_up_shop.gd`, `test_shop_ui.gd` und `test_shop_app.gd`; bisherige Integrationssuiten behalten ihre Mechanikprüfungen und erhalten nur notwendige Shop-Flow-/Warteerwartungen. Tatsächliche Befehle, Counts, native Bilder, Fehlversuche und nicht durchgeführte menschliche Prüfungen stehen in [TESTING.md](TESTING.md). SHOP-05 bleibt für die menschliche Beurteilung offen. Keine Commit-/Push-/Mergefreigabe für diesen neuen Auftrag.
