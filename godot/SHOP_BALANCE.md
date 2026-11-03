# Shop, Wandportal und Gegnerbalance – 03.11.2026

Diese ausdrücklich beauftragte Anpassung ersetzt die früheren abweichenden Regeln. Umsetzung und technische Prüfung: Codex; verantwortliche Person nicht zugeordnet. Keine neuen Assets oder Abhängigkeiten.

## Shop

Jeder Eintritt in den regulären Shop und jedes Fortsetzen eines Shop-Checkpoints sperrt «Nächste Runde» für 0,5 echte Sekunden. Die zentrale Controllerprüfung gilt auch für direkte Menüaktionen; die Oberfläche zeigt den Button deaktiviert. Abgewiesene Aktionen werden verworfen. Kauf, Reroll oder automatische Angebotssets verlängern die Eintrittssperre nicht. Auch der Sandbox-Testshop verwendet dieselbe sichere Ausgangssperre.

Jeder Shopbesuch bietet einen kostenlosen manuellen Reroll, ohne Fähigkeit. Danach sind weitere manuelle Rerolls nur mit Schicksalswürfel möglich: Stufe1/2/3 kostet konstant5/3/1 Äpfel. Kauf oder Upgrade des Würfels schenkt keinen zusätzlichen Gratis-Reroll. Automatisches Erneuern nach Kauf aller Karten bleibt kostenlos und verändert den Rerollzähler nicht. Geldmangel und ausgeschöpfter Katalog sperren kostenpflichtige Rerolls vor Abbuchung oder Zufallsverbrauch.

Die zentrale Preisformel in `power_up_prices.gd` lautet für Kauf und Upgrade:

`max(1, ceil(Grundpreis × (1 + 0.04 × (anstehende Runde − 1)) × 0.85))`

Es wird erst am Ende auf ganze Äpfel aufgerundet; ganzzahlige Prozentrechnung verhindert zusätzliche Rundungsfehler. Alle Schwierigkeiten verwenden dieselbe Formel. Beispiel: Grundpreis10 vorRunde5 kostet10 statt zuvor12 Äpfel. Ressourcen behalten ihre Grundpreise, abgesehen vom ausdrücklich neu gestuften Portal. Rerollkosten werden nicht reduziert oder rundenabhängig erhöht. Sandbox-Unendlich bleibt eine getrennte Kaufoption.

## Wandportal und Speicherkompatibilität

| Stufe | Ladungen nach Kauf/Upgrade | Grundpreis vor Preisformel |
| --- | --- | --- |
| 1 | 1 | 5 |
| 2 | 2 | 6 |
| 3 | 3 | 9 |
| 4 | unbegrenzt, HUD ∞ | 16 |

Seit der ausdrücklichen Folgeanpassung vom03.11.2026 gibt es keine Rundennachfüllung. Verbleibende Ladungen bleiben über Runden und gespeicherte Shops erhalten. Kauf/Upgrade setzt sie wie bisher auf das Kontingent der gekauften Stufe; nur Stufe4 ist unbegrenzt. Regeln, Zielprüfung und Körper-/Teleportanimation bleiben erhalten.

Die Checkpointhülle bleibt Version1; der Shop-Nutzdatenblock erhält `shop_version: 2`. Ältere Blöcke ohne diese Kennung werden vor der normalen strikten Validierung gezielt konvertiert. Gekaufte alte unbegrenzte Stufe3 wird Stufe4 samt unbegrenzten Ladungen. Stufe1/2 und bereits verbrauchte Rerolls bleiben erhalten. Alte Preiszitate werden zuerst gegen die damaligen Grund-/Rundenpreise geprüft und danach auf die neue zentrale Formel umgestellt; ein ungekauftes altes Portal-Stufe3-Angebot wird zum neuen endlichen dritten Upgrade. Guthaben und Besitz werden dabei nicht belastet. Neue Speicherstände werden nicht erneut migriert; veränderte Preiszitate und unbekannte Shopversionen werden abgewiesen. Das nächste reguläre Speichern schreibt das neue Format.

## Gegner und Verfolger

`enemy_difficulty.gd` wendet einmalig Bewegungsfaktoren0,90 für normale Gegner und beschworene normale Kreaturen sowie0,95 für Bosskörper und gegnerische Projektile an. Schrittzeiten werden durch diesen Faktor geteilt. Das ergibt genau10 beziehungsweise5 % weniger Weg pro Sekunde. Die bisherigen Extrem- und Statusfaktoren kommen weiterhin in ihren bestehenden Schichten hinzu; Spielerbewegung, Warnzeiten, Angriffscooldowns und Muster werden dadurch nicht verändert.

Der Runde3-Verfolger hat2×2 belegte Felder; Extrem verwendet eine kompakte3×3-Form. Ein A*-Pfad auf Rasterankern erlaubt acht Richtungen und prüft das gesamte Körperrechteck. Diagonale Kanten prüfen zusätzlich beide seitlichen Zwischenrechtecke, damit keine blockierte Ecke geschnitten wird. Vor dem tatsächlichen Schritt wird die Belegung erneut geprüft. Diagonale Schritte dauern √2-mal so lange; alle Schritte bleiben an benachbarten Rasterankern. Die bisherige kurze Zielvorhersage bleibt bestehen.

Die Darstellung verwendet die bestehenden sechs kompakten Weltmotive auf einem kompakten Körper und eine feste rotationsunabhängige Hülle. Der Bewegungsrenderer akzeptiert diagonale Nachbarpositionen und interpoliert Position und Winkel; keine neuen Tweens. Die alten langen Leuchtstreifen werden für diese Form durch einen passenden kurzen Akzent ersetzt. Die Darstellung erzeugt keine Bewegungsvorschau oder zusätzlichen Kollisionsfelder.

## Prüfungen und Grenzen

Die tatsächlichen Befehle, Ergebnisse, fehlgeschlagenen Vorläufe und offenen nativen Prüfungen stehen in [TESTING.md](TESTING.md). BAL-01 in [TODO.md](../TODO.md) hält den Abschlussstatus fest. Die bekannte Testprozess-Shutdownfrage OPT-05 bleibt separat offen. Eine technische Prüfung ersetzt keine menschliche Balancebeurteilung auf den Zielgeräten.
