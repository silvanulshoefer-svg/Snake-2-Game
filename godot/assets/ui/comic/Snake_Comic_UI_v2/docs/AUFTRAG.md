# Snake Roguelike – Vollständiges Comic-UI-Assetpaket erstellen

## Ziel

Erstelle ein vollständiges, professionelles und visuell einheitliches **2D-Comic-Assetpaket** für mein Godot-4-Snake-Roguelike.

Sämtliche vorhandenen UI-Elemente sollen einen neuen, zusammenhängenden Comic-Stil erhalten: Buttons, Panels, Karten, HUD, Icons, Shop, Power-ups, Sammelobjekte und benötigte UI-Effekte.

**Wichtig:** Es geht ausschliesslich um die Erstellung der Grafikdateien. Keine Änderungen am Godot-Code, an Spielmechaniken oder am Layout.

## 1. Verbindliche Referenzen

Verwende die bereitgestellte `COMIC_ASSET_SPEC.md` als technische Grundlage und die bereits vorhandenen 13 Comic-Hintergründe als visuelle Stilreferenz.

Die Bestandsaufnahme hat Vorrang gegenüber allgemeinen Annahmen.

- Erstelle keine nicht vorhandenen Funktionen.
- Berücksichtige alle dokumentierten Menüs und Zustände.
- Verwende die angegebenen Layoutgrössen und Seitenverhältnisse.
- Unterscheide logische Godot-Einheiten von tatsächlichen Pixeln.
- Behalte die bestehenden 1920×1080-Hintergründe unverändert.
- Die vorhandenen zehn Power-up-SVGs dürfen als Motivvorlage dienen, sollen aber ebenfalls durch neue Comic-Icons ersetzt werden.

## 2. Einheitlicher Comic-Stil

Alle neuen Grafiken müssen wirken, als kämen sie aus demselben hochwertigen 2D-Spiel.

**Gestaltung:**
- Kräftige, harmonisch abgestimmte Farben
- Saubere, dunkle und konsistente Aussenkonturen
- Hochwertiges Cel-Shading mit 2–3 klaren Schattenstufen
- Plastische, aber eindeutig zweidimensionale Formen
- Dezente Glanzlichter und gezielte Leuchteffekte
- Gute Lesbarkeit auch bei kleinen Anzeigegrössen
- Keine generischen Standard-Icons
- Keine fotorealistischen oder dreidimensional gerenderten Elemente
- Keine überladenen Verzierungen

Die Grafiken müssen zu allen sechs Welten passen: Cyber Neon, Dschungel, Weltraum, Retro Pixel, Vulkan und Unterwasser.

Verwende eine **einheitliche Grundgestaltung** mit dezenten weltabhängigen Farbvarianten, wo dies sinnvoll ist. Nicht sechs völlig unterschiedliche UI-Stile entwickeln.

## 3. Vollständiges Button-System

Erstelle neue Comic-Grafiken für die tatsächlich vorhandenen Buttons und interaktiven Elemente.

Berücksichtige unter anderem:
- Hauptaktionen: Spielen, Weiter, Fortsetzen, Neustart
- Navigation: Zurück, Hauptmenü, Beenden
- Spielmodi: Klassisch, Roguelike, Sandbox
- Einstellungen und Untermenüs
- Shop: Kaufen, Reroll, Weiter
- Skin- und Weltenauswahl
- Highscores
- Bestätigen und Abbrechen, sofern im tatsächlichen UI vorhanden

Erstelle für die verwendeten Buttontypen die Zustände:

- Normal
- Hover
- Gedrückt
- Deaktiviert
- Ausgewählt, falls erforderlich

**Keine Beschriftungen in die PNGs einbauen.** Texte werden weiterhin durch Godot dargestellt.

Verwende wiederverwendbare Button-Designs statt für jede Beschriftung ein eigenes Bild zu erstellen.

Die Buttons müssen Nine-Patch-kompatibel sein, damit Godot sie ohne Verzerrung auf unterschiedliche Breiten skalieren kann.

## 4. Panels, Karten und Container

Erstelle Comic-Rahmen und Hintergründe für:

- Hauptmenü-Hero-Bereich
- Menü- und Einstellungsbereiche
- Spielmodus-Karten
- Skin- und Weltenauswahl
- Highscore-Tabelle
- Shop-Karten
- Shop-Besitzleiste
- Pause
- Game Over
- Rundenzusammenfassung
- Roguelike-Sieg
- Bossintro
- Sandbox-Editor
- Tooltips und kleinere Informationsflächen, soweit tatsächlich verwendet

Erstelle möglichst wenige, sinnvoll wiederverwendbare Grundtypen mit Varianten.

Alle variabel skalierbaren Panels sollen Nine-Patch-kompatibel sein.

Die Mitte muss ruhig genug bleiben, damit Godot-Texte und Icons darüber gut lesbar sind.

### Shopkarten

Die drei Shopkarten werden bei 1920×1080 mit ungefähr 363×380 px dargestellt.

Empfohlene Assetgrösse: 726×760 px.

Erstelle Kartenrahmen für alle fünf Seltenheiten:

1. Gewöhnlich
2. Selten
3. Episch
4. Legendär
5. Galaktisch

Steigere die visuelle Besonderheit der Rahmen mit der Seltenheit, ohne Lesbarkeit und einheitliche Gestaltung zu verlieren.

## 5. Alle 22 Power-up-Icons neu gestalten

Erstelle **für jedes der 22 vorhandenen Power-ups ein komplett neues Icon** im gleichen Comic-Stil.

Jeweils:
- 128×128 px
- Transparentes PNG
- Quadratischer Canvas
- Ein klar erkennbares Motiv
- Keine Schrift
- Keine zusätzlichen Kartenrahmen
- Gute Erkennbarkeit bei 54×54 px im Shop

| Power-up | Bildmotiv |
|---|---|
| Schutzschild | Leuchtender Schutzschild |
| Wandportal | Magisches Portal durch eine Wand |
| Glück | Glücksklee oder Glückssymbol mit goldenem Akzent |
| Apfelmagnet | Magnet, der Äpfel anzieht |
| Graben | Schlange oder Bohrspur durch den Boden |
| Frostwelle | Eisige Schockwelle |
| Zeitlupe | Uhr mit verlangsamter Bewegung |
| Schockwelle | Kreisförmige Energiewelle |
| Rückspulung | Rückwärtslaufende Uhr oder Zeitpfeil |
| Phönix | Brennender Phönix |
| Raubtier | Gefährliche Schlangenfangzähne |
| Doppelgänger | Zwei identische Schlangenköpfe |
| Sprint | Blitzschnelle Schlange mit Bewegungslinien |
| Statisches Feld | Elektrische Kugel mit Blitzen |
| Apfelzüchter | Apfelbaum oder wachsender Apfel |
| Feuerschweif | Brennender Schlangenschweif |
| Schlangenkönig | Schlangenkopf mit goldener Krone |
| Zeitdieb | Magische Sanduhr |
| Schicksalswürfel | Leuchtender magischer Würfel |
| Kosmischer Sog | Kosmischer Wirbel, der Objekte anzieht |
| Unaufhaltsam | Mächtige Schlange, die Hindernisse durchbricht |
| Schwarzes Loch | Schwarzes Loch mit leuchtender Akkretionsscheibe |

Die galaktischen Icons sollen besonders eindrucksvoll aussehen, aber dieselbe visuelle Designsprache verwenden.

Die Motive sind Gestaltungsvorschläge. Vorhandene Spielgrafiken und die tatsächlichen Fähigkeiten haben Vorrang.

## 6. HUD vollständig überarbeiten

Erstelle passende Grafiken für die vorhandenen HUD-Elemente:

- Punktestand
- Highscore
- Rundenzähler
- Timer
- Apfelwährung
- Aktive Power-ups
- Fähigkeitsslots
- Schutzstatus
- Bossinformationen
- Weitere tatsächlich vorhandene Statusanzeigen

Berücksichtige die sieben dokumentierten Fähigkeitsslots, davon einen reservierten.

**Empfohlene Icongrösse: 64×64 px**, transparent.

Erstelle passende Slot-Hintergründe und Zustände für aktiv, inaktiv, ausgewählt und Cooldown, soweit diese Zustände tatsächlich verwendet werden.

Keine Zahlen, Zeiten oder dynamischen Werte in die Grafiken einbauen.

## 7. Weitere UI-Controls

Gestalte die tatsächlich vorhandenen:

- Slider und Regler für Audio
- Mute-Schalter
- Toggle-Buttons
- Schwierigkeitsauswahl
- Farbwahl-Elemente
- Auflösungsauswahl
- Fenstermodus-Auswahl
- Scrollbereiche
- Tabs der Sandbox
- Eingabefelder
- Fortschrittsanzeigen

Nicht benötigte Controls weglassen.

Erstelle passende Zustandsvarianten, soweit sie für eine saubere Integration erforderlich sind.

## 8. Äpfel und Sammelobjekte

Erstelle neue Comic-Grafiken für:

- Normalen roten Apfel
- Goldenen Apfel
- Kleine HUD-Apfelsymbole
- Shop-Währungssymbol

Normale und goldene Äpfel als getrennte transparente PNGs mit 64×64 px.

Sie müssen bei einer logischen Zellgrösse von 42×42 gut erkennbar bleiben.

Keine Zahlen oder Wertangaben in die Bilder integrieren.

## 9. UI-Effekte und Feedback

Erstelle passende visuelle UI-Effekte für tatsächlich vorhandene Ereignisse, beispielsweise:

- Button-Hover und Klick
- Shop-Kauf
- Reroll
- Seltenheitsglanz
- Power-up-Aktivierung
- Rundenabschluss
- Game Over
- Sieg
- Bosswarnung
- Apfel eingesammelt

Wo Animationen sinnvoll sind, verwende einzelne nummerierte Frames oder eindeutig dokumentierte Spritesheets.

Keine neuen Spielmechaniken oder zusätzlichen Gegneranimationen erstellen.

## 10. Technische Ausgabe

Alle Assets müssen direkt für Godot 4 geeignet sein.

- Transparente PNGs für Icons, Buttons, Panels und Effekte
- 128×128 px für Power-up-Icons
- 64×64 px für kleinere HUD-Icons und Äpfel
- Shopkarten ungefähr 726×760 px
- Andere Grössen entsprechend der `COMIC_ASSET_SPEC.md`
- Nine-Patch-kompatible Buttons und Panels
- Saubere Alpha-Kanten
- Keine unnötigen transparenten Ränder
- Keine Schrift oder Wasserzeichen
- Keine zusammengefassten Präsentationscollagen als Endergebnis

Erstelle eine nachvollziehbare Ordnerstruktur, beispielsweise:

`ui/buttons/`
`ui/panels/`
`ui/controls/`
`ui/hud/`
`ui/shop/`
`icons/powerups/`
`icons/navigation/`
`collectibles/`
`effects/`

Erstelle zusätzlich ein `manifest.json` oder eine Markdown-Übersicht mit Dateiname, Grösse, Verwendungszweck und gegebenenfalls Nine-Patch-Randangaben.

## 11. Qualitätskontrolle

Überprüfe vor Abschluss:

- Einheitlicher Comic-Stil über sämtliche Assets
- Alle 22 Power-up-Icons vorhanden
- Sämtliche tatsächlich benötigten UI-Elemente abgedeckt
- Korrekte Abmessungen und Transparenz
- Gute Lesbarkeit bei tatsächlicher Anzeigegrösse
- Keine erfundenen Buttons oder Funktionen
- Keine fehlenden Zustandsvarianten
- Keine beschädigten oder abgeschnittenen Motive

## 12. Vorgehen

Arbeite systematisch in dieser Reihenfolge:

1. Vorhandene Referenzen und Asset-Spezifikation analysieren.
2. Einheitliche visuelle Designsprache festlegen.
3. Wiederverwendbare Buttons, Panels und Controls erstellen.
4. Alle 22 Power-up-Icons erstellen.
5. HUD-Icons, Äpfel und Shopgrafiken erstellen.
6. Effekte und Varianten ergänzen.
7. Dateien strukturieren und Vollständigkeit prüfen.

Falls der gesamte Umfang nicht in einem Durchgang möglich ist, arbeite in klar abgegrenzten Paketen weiter und dokumentiere, welche Assets noch fehlen.

**Endziel:** Ein vollständiges, zusammenhängendes Comic-UI-Paket, das alle vorhandenen Benutzeroberflächen meines Snake-Roguelikes grafisch erneuert und ohne grundlegende Layoutänderungen in Godot integriert werden kann.