# Roguelike-Checkpoints

**Kompatibilität03.11.2026:** Die Checkpointhülle bleibt Version1. Der Shopblock verwendet nun `shop_version: 2`; alte unbegrenzte Portalstufe3 wird4, alte Zitate werden validiert und neu bepreist. Der Standard-Gratisreroll verwendet weiterhin `rerolls_used`, einschliesslich verbrauchter Verwendungen ohne Würfel. Fortsetzen sperrt den Rundenstart erneut0,5 s. [Migration im Detail](SHOP_BALANCE.md).

Seit dem Auftrag vom 02.11.2026 bleibt der zuletzt erreichte normale Roguelike-Shop erhalten. Nach beispielsweise Runde5 wird der Shop vor Runde6 gespeichert. Wird Runde6 unterbrochen, öffnet **Run fortsetzen – Runde 6** wieder diesen Shop; Runde6 muss erneut gespielt werden.

## Bedienung

Im Hauptmenü den Roguelike-Modus auswählen. Bei gültigem Speicherstand erscheint **Run fortsetzen – Runde N**. Die bisherigen Angebote, Guthaben und Power-up-Stufen werden geladen. Der normale Button **Nächste Runde** beginnt die zugehörige Runde. **Neuer Run** fragt vor dem Ersetzen eines vorhandenen Runs, auch bei inkompatibler Datei nach; **Abbrechen** erhält ihn. Freiwilliges Hauptmenü/Schliessen löscht nichts. Endgültiger Tod oder Sieg nach Runde20 entfernt den Checkpoint einschliesslich Sicherung. Eine erfolgreiche Phönix-Wiederbelebung beendet den Run nicht.

Sandbox und Classic schreiben diesen normalen Run nicht. Die Sandbox besitzt weiterhin ihren eigenen Testshop. Highscores und Einstellungen bleiben in ihren bisherigen SQLite-/Config-Dateien; ihre Speichertechnologie und die persönliche Altdatenbank wurden nicht geändert.

## Speichergrenze und Daten

Der Controller schreibt nur bei aktivem normalem Roguelike-Run im abgeschlossenen Rundenzustand und geöffnetem Shop: Eintritt, erfolgreicher Kauf/Upgrade, Reroll, automatische Set-Erneuerung und vor regulärem Shopende. Es gibt keinen Speicheraufruf für laufende Runden und keinen notwendigen Shutdown-Save. Ein Absturz nach dem letzten abgeschlossenen Schreibvorgang benötigt keine reguläre Beenden-Aktion.

Gespeichert werden Schwierigkeit, nächste Runde, Guthaben und Apfelstatistik, Besitzstufen und verbleibende Ladungen einschliesslich Phönix-Verbrauch, persistente Abkling-/Schildzustände, aktuelle Schlangenlänge, anfängliche Extrem-Zusatzlänge und ausstehendes Wachstum, lokaler Score, King-Apfelzähler und Sprintausdauer. Angebote enthalten ID, gekauften Status, Zielstufe und Preiszitat; der Schicksalswürfelzähler erhält den verbrauchten Gratisstatus. Shop-, Futter- und Effekt-RNG-Zustände werden als Dezimalstrings gespeichert, damit JSON keine64-Bit-Präzision verliert.

Die bestehende Regel für neue Runden bleibt bestehen: Grundkörper neu aufbauen, Extrem-Zusatzlänge aus dem aktuellen Guthaben neu berechnen. Die gespeicherte vergangene Körperlänge wird beim Laden des Shops wiederhergestellt, nicht als neuer zusätzlicher Wachstumsbonus in jede Folgerunde addiert. Zeitlich begrenzte Gegner, Projektile, Flammen, Helfer, Fluganimationen, Eingabequeue und laufende Angriffe werden nicht gespeichert. Normale rundenbezogene Fähigkeitsladungen werden beim nächsten echten Rundenstart wie bisher aufgefüllt; Phönix-Verbrauch bleibt erhalten.

## Format und Schutz vor unvollständigen Dateien

`scripts/data/run_checkpoint_store.gd` schreibt standardmässig `user://roguelike_run.json`, Version1. Eine Hülle enthält den JSON-Nutzdatenstring und dessen SHA-256-Prüfsumme. Maximal262144 UTF-8-Bytes; kein Object-/Resource-Deserialisieren. `run_checkpoint_path` kann in isolierten Testfixtures explizit überschrieben werden; automatisierte Main-Fixtures mit deaktivierten automatischen Ticks verwenden andernfalls einen vom eigenen Datenbankpfad abgeleiteten Checkpoint und niemals die normale Spielerdatei.

Schreibfolge: `.tmp` vollständig schreiben/flushen/schliessen; bisherige Hauptdatei nach `.bak` verschieben; fertige temporäre Datei an den Hauptnamen übernehmen. Beim Lesen wird bei fehlerhafter Hülle die vorherige vollständige Sicherung versucht, niemals eine unfertige `.tmp`. Endgültiges Löschen schreibt zuerst eine Beendet-Markierung, bevor Hauptdatei/Sicherung/Tempdatei entfernt werden. Damit lässt sich eine alte Sicherung nach unterbrochenem Löschen nicht als aktiver Run laden. Dateisystemfehler werden abgefangen und im Menü beziehungsweise Shop angezeigt. Prüfsumme ist Korruptionserkennung, kein Schutz gegen absichtliches Bearbeiten.

Vor Übernahme prüfen Store, Controller und PowerUpManager Version/Grösse, Datentypen, endliche Zahlen und Grenzen, bekannte Definitionen/Stufen/Ladungen, Phönix-Konsistenz, Rundenzuordnung, eindeutige Slots/IDs und passende Upgradepreise. Wirkungstexte stammen beim Laden wieder aus den registrierten Definitionen. Ein vollständig validierter Kandidat ersetzt erst danach den Livezustand; ungültige oder inkompatible Daten führen zu einer verständlichen Meldung statt Parserfehlern oder halben Inventaren.

## Automatische Shop-Erneuerung

Alle tatsächlich vorhandenen Angebote gekauft: genau eine kostenlose neue Ziehung über dieselbe Auswahl wie beim Shopstart/Reroll. Weniger als drei Kandidaten ergeben weniger sichtbare Karten. Ein leeres Ergebnis beendet die Erneuerung; vollständig maximierter Katalog zeigt **Alle Power-ups vollständig aufgewertet!**. Die Runde und die4-%-Preisformel bleiben gleich, aktuelle Glückstufe und Maximalausschlüsse gelten neu. Die automatische Erneuerung verändert weder Schicksalswürfelzähler noch Gratisstatus. Nur der manuelle Reroll benötigt den Würfel und kostet nach der ersten Verwendung5/3/1 Äpfel.

Jedes ersetzte Set erhält eine neue monotone Angebots-Sitzungsnummer, damit alte Kaufaktionen nicht auf neue Karten angewendet werden. Der Besuchszähler für Gratis-Rerolls ist davon unabhängig. Besitz und bereits bezahlte Upgrades bleiben erhalten. Noch nicht vollständig gekaufte Sets behalten ihre übrigen Karten und Preiszitate.

Prüfbefehle, Ergebnisse, Messgrenzen und offene menschliche Langzeitprüfung stehen in [TESTING.md](TESTING.md) und RUN-01 bis RUN-04 in [TODO.md](../TODO.md).
