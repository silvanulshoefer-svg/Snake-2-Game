# Comic-Asset-Spezifikation fuer Snake

**Bestandsaufnahme:** 06.11.2026. **Basis:** lokaler Workspace auf `feature/comic-board-40x20`.
**Zweck:** Konkrete Vorlage fuer eine externe Bild-KI. Diese Bestandsaufnahme erteilt keine Freigabe, Layout, Regeln oder vorhandene Grafiken zu aendern.

## 1. Messgrundlage und Status

- **Projektwerte** stammen aus Godot-Konfiguration, Code, Resources oder Dateimetadaten. **Berechnungen** sind aus diesen Werten abgeleitet. **Empfehlungen** sind Vorschlaege fuer spaetere Bildgenerierung, keine Projektanforderungen.
- Godot-Referenzcanvas: 1920x1080, `canvas_items`, Seitenverhaeltnis `keep`. Standardfenster 1280x720, Minimum 640x576.
- Normale Menues benutzen einen zentrierten logischen Bereich von 736x720. Bei 1920x1080 ist der einheitliche Skalierungsfaktor ca. 1.4556; bei 1280x720 ca. 0.9556; beim Minimum ca. 0.7556. Layoutmasse weiter unten sind vor diesem Menue-Transform.
- Der aktuell geaenderte Code im Workspace verwendet 40x20 Rasterzellen zu 42x42 Einheiten. Die Spielflaeche misst 1680x840, von (120,120) bis (1800,960) auf der 1920x1080-Canvas.
- Aeltere Eintraege in GRAPHICS.md, `godot/assets/backgrounds/README.md`, TODO.md und JOURNAL.md dokumentieren teilweise den frueheren Stand 24x20 beziehungsweise 1322x1190. Diese Spezifikation beschreibt die tatsaechlich vorgefundenen aktuellen Code-/Bilddateien und schreibt historische Notizen nicht um.
- Menues, HUD, Shopkarten, Aepfel, Gegner und Effekte werden weitgehend aus Godot-Controls und GDScript-Zeichnungen aufgebaut. Ein einzelner Szenenbaum pro Menue oder allgemeine PNG-Pipeline fuer Gegner existiert nicht.

## 2. Menues und Screenshots

Hintergruende werden in `scripts/ui/snake_menus.gd` ausgewaehlt und aus 1920x1080-Bildern gezeichnet. Die folgenden Referenzen liegen bereits lokal unter `.artifacts/comic16_visual/`, sind ignorierte Pruefartefakte und nicht Teil des Git-Repositories. Die Serie zeigt synthetisch vorbereitete Main-Ansichten bei 1280x720, keine menschliche Abnahme.

| Zustand | UI-Inhalt und Referenz | Verwendeter Hintergrund |
|---|---|---|
| Hauptmenue | Wortmarke/Version, Modus- und Rekordinfos, Hero-Flaeche, Spielen/Weiter, Highscores, Einstellungen, Sandbox, Beenden. `menu_main.png` | `01_hauptmenue.png` |
| Spielmodus | Klassisch, Roguelike, Sandbox und Zurueck. `menu_modes.png` | `03_spielmodus_auswahl.png` |
| Einstellungen | Farben, vier Schwierigkeitsstufen, Skinvorschau, sechs Welten, Animations-/Effektschalter, Audio/Grafik. `menu_settings.png` | `02_einstellungen.png` |
| Grafik | Fenstermodus, Aufloesungen, VSync, musiksynchrone Effekte. `menu_graphics.png` | `02_einstellungen.png` |
| Audio | Master/Musik/SFX-Regler, Mute-Schalter. Keine separate Referenz in der Serie. | `02_einstellungen.png` |
| Skin-Auswahl | 12 Themen-Skins und fuenf klassische Muster. `menu_skins.png` | `04_skin_auswahl.png` |
| Highscores | Rang, Name, Punktzahl und UTC-Datum; bis zu zehn Zeilen oder Leerzustand. Nicht separat fotografiert. | `01_hauptmenue.png` |
| Pause | Zusammenfassung, Fortsetzen, Audio, Neustart/neuer Durchlauf, Hauptmenue. `overlay_pause.png` | `06_pause.png` |
| Runde abgeschlossen | Rundenaepfel, Guthaben, Folgerunde und Hauptmenue. Nicht separat fotografiert. | `05_shop.png` |
| Shop | Guthaben, drei Angebote, Seltenheitsrahmen, Preis/Kauf, Besitzleiste, Reroll und Weiter. `menu_shop.png` | `05_shop.png` |
| Game Over | Classic/Roguelike Werte, Namenseingabe im Classic, Neustart/Hauptmenue. `overlay_game_over.png` | `07_game_over.png` |
| Roguelike-Sieg | Rundenzusammenfassung und Aktionen; nicht separat fotografiert. | `07_game_over.png` |
| Sandbox | Vollflaecheneditor mit Tabs fuer Runden, Power-ups, Spieler und Gegner; aeltere separate Aufnahme `menu_sandbox.png` (04.11.2026). | `03_spielmodus_auswahl.png` |
| Bossintro/-HUD | Bossname, Runde, Phase und Ueberlebenszeit-Anzeige; nicht separat fotografiert. | Weltbild; Bossintro nutzt zusaetzlich `01_hauptmenue.png` |
| Spielwelten | Je sechs Weltansichten: `world_classic.png`, `world_garden.png`, `world_starlight.png`, `world_paper.png`, `world_dusk.png`, `world_lagoon.png`. | jeweiliges Weltbild |

Die Aufnahme-Serie umfasst zusaetzlich sechs Weltansichten. Nicht separat belegt sind Audio, Highscores, Rundenzwischenbild, Roguelike-Sieg, Bossintro/Boss-HUD sowie Sandbox-Tod/-Abschluss. Screenbeschreibungen stammen dort aus dem aktuellen Builder-Code, nicht aus Bildschirmmessungen.

## 3. Vorhandene Hintergrund- und Bilddateien

Alle 13 aktiven Comic-Hintergrunddateien sind einzelne opake PNGs zu 1920x1080. Sie haben ein Verhaeltnis 16:9 und werden als ganze Canvas gezeichnet. Die Ecke-Alpha-Proben lagen bei 255.

| Gruppe | Dateien | Anzahl | Nutzung |
|---|---|---:|---|
| Spielwelten | `01_cyber_neon`, `02_dschungel`, `03_weltraum`, `04_retro_pixel`, `05_vulkan`, `06_unterwasser` unter `assets/backgrounds/comic13/01_spielwelten/` | 6 | Hintergruende im Spiel; weltabhaengige Dekoration/Rahmen. Das Raster und die eigentliche Spielflaeche werden vom Code gezeichnet. |
| Menues | `01_hauptmenue`, `02_einstellungen`, `03_spielmodus_auswahl`, `04_skin_auswahl`, `05_shop`, `06_pause`, `07_game_over` unter `assets/backgrounds/comic13/02_menues/` | 7 | Menue-/Overlayhintergruende. Text, Buttons und Panels werden separat dargestellt. |
| Aeltere Bodenbilder | sechs PNGs mit 1254x1254 unter `assets/backgrounds/floors/` | 6 | Pfade sind im Appearance-Katalog vorhanden, werden aber im aktiven `SnakeBoardBackground`-Zeichenpfad nicht abgerufen. Nicht als aktuelle Welt-Hintergrundvorlage annehmen. |
| Schlangenskins | 6 Welten x 10 transparente 128x128 PNGs unter `assets/snake_6_worlds/skins/` | 60 | `head_idle`, `body_large`, `body_medium`, `body_small`, `curve_left`, `curve_right`, `taper_large_to_medium`, `taper_medium_to_small`, `tail_tip`, `effect`; getrennte Texturen, Manifest in `assets/snake_6_worlds/manifest.json`. |

### Power-up-Icons

Es gibt 22 `.tres` Power-up-Definitionen. Zehn SVGs sind in Resources als Textur zugeordnet: `apple_breeder`, `black_hole`, `cosmic_suction`, `fate_dice`, `fire_tail`, `snake_king`, `sprint`, `static_field`, `time_thief`, `unstoppable`. Neun sind 64x64, `fate_dice.svg` ist 80x80; quadratisch und mit transparentem Canvas.

Zwölf Ressourcen haben keine statische Icon-Textur, daher zeigen die Angebotskarten dort kein Bildsymbol: `apple_magnet`, `burrow`, `doppelganger`, `frost_wave`, `luck`, `phoenix`, `predator`, `rewind`, `shield`, `shock_wave`, `time_slow`, `wall_portal`. Seltenheiten aus den Resources verteilen sich auf gewoehnlich, selten, episch, legendaer und galaktisch. Keine Kaufpreise werden hier als Grafikparameter festgeschrieben.

**Empfehlung:** Fuer fehlende Shopicons je ein transparentes PNG von 128x128; die vorhandenen zehn Motive als Stilreferenz verwenden und nicht neu erzeugen. HUD-Icons werden teilweise separat prozedural gezeichnet und sind keine zusaetzliche Icon-Datei.

## 4. Layoutmasse und empfohlene Exportgroessen

Alle Werte in dieser Tabelle sind logische Godot-Einheiten vor Menu-Transform, sofern nicht anders markiert. PNG-Groessen sind unverbindliche Empfehlungen, keine aktuelle Pflicht.

| Element | Aktuelle Anordnung/Groesse | Empfehlung und Einbauort |
|---|---|---|
| Menueinhalt | 736x720, meist 672 breit, 32 Rand links/rechts. | Keine vollflaechigen PNGs fuer Text oder Interaktionen. |
| Hauptmenue | Hero (32,112) 672x244; Aktionen (32,406) 672x184; optional Weiter (32,354) 672x42. | Hintergrund separat 1920x1080; freie Textbereiche erhalten. |
| Spielmodus | Karten (32,226), (32,386), je 672x142; Sandbox y548, 672x54; Zurueck y618, 672x54. | Falls Kartenbilder gewuenscht: getrennte Hintergruende ohne Text; Panels separat. |
| Einstellungen | Farbchips y228; Schwierigkeit y302, 672x48; Skinvorschau y386, 672x76; Weltkarten y501, 672x76; Toggles y587; Navigation y630. | Keine Text-/Wertgrafiken in Hintergruende backen. |
| Grafik | Moduszeile (32,243) 672x76; Aufloesungen ab y369, drei Spalten; Sync y511, Erklaerung y570, Navigation y630. | Dynamische Controls getrennt halten. |
| Audio | Panel (32,217) 672x392; drei Reglergruppen im Abstand 96; Zurueck y630. | Keine Bilddatei vorhanden oder erforderlich. |
| Skin-Galerie | 12 Karten, vier Spalten, je ca. 159x83; Musterreihe (32,519) 672x76. | Skin-Bilder aus vorhandenen 128x128 Teilen, keine zusammengesetzten Sheets. |
| Highscores | Tabelle (32,210) 672x320; innen (48,222) 640x296; Zurueck (32,552) 672x54. | Namen/Zahlen bleiben Controls und dynamischer Text. |
| Shopkarte | Drei Spalten; bei 1920x1080 ca. 363x380, Hoehe clamp 328-380; Icon-Control 54x54. | Optionale Vorlage ca. 726x760 (2x), Nine-Patch-Rand; Karteninhalt, Rarity, Icons und Kaufbuttons separat. |
| Shopinhalt | Maximal 1120 breit; y24; Karten ab y+130; Besitzleiste 83 hoch; Kaufaktionen y=Fensterhoehe-80, Buttons 47 hoch. | Panels bei variabler Breite mit Nine-Patch statt Verzerrung strecken. |
| Pause | Karte (104,154) 528x436; Aktionsbereich (144,308) 448x222. | Panel als Nine-Patch, wenn Bildtausch gewuenscht ist. |
| Runde abgeschlossen | Karte (88,132) 560x462; zwei Statkarten 240x78; Aktionen (120,421) 496x116. | Text bleibt dynamisch, Panels ohne Text. |
| Classic Game Over | Karte (88,118) 560x496; Statkarten 240x73; Namensfeld (120,338) 496x52. | Buttons/Inputs als Controls erhalten. |
| Bossintro | Karte (72,208) 592x292; Fortschritt (120,380) 496x8; Aktion (120,414) 496x54. | Dynamischer Bossname/Status bleiben Text und Balken. |
| Sandbox | Fenstergross minus 16 Rand; Innenrand 18; Scroll-Tabs; Buttons mindestens 150x40. | Variable Inhalte nicht in festes Einzelbild einbetten. |
| Board | 40x20 Felder, 42x42; Spielflaeche 1680x840 an (120,120). Bei 1280x720 Canvaszelle ca. 28 px. | Aktive Weltbilder 1920x1080. Keine Rasterlinien ins Bild einzeichnen; Spielflaeche unter Linien ruhig und gut lesbar. |
| Spiel-HUD | Klassisch drei Metriken, Roguelike vier; Panels 66 hoch; responsive seitliche Leiste bis 224. Sieben Faehigkeitsslots, einer reserviert. | Symbole ggf. 64x64 transparent entwerfen, aber dynamische Labels/Status getrennt lassen. |
| Apfel/Waehrung | Prozedural; UI-Symbol 22x22, Shopwahrung 29x29; goldener Apfel basiert auf 28er Entwurfsgroesse, etwa 32x40 Motiv auf 42er Zelle. | Nur bei ausdruecklichem Ersatz normale/goldene Aepfel als getrennte transparente 64x64 PNG; keine +5-Schrift in Datei. |
| PNG-Skins | Je Teil 128x128 Quelle; Anzeige/Crop bis ca. eine 42er Zelle. | Bestehende Einzeldateien, Alpha, Pivot und Anschlusskanten erhalten. |
| Gegner/Bosse/Effekte | Prozedural gezeichnet, Groesse/Form je Gegnertyp, Phase und Welt; keine statische Gegnertextur-Pipeline. | Keine Sprite-Sheet- oder Pauschalgroesse aus dieser Bestandsaufnahme ableiten. |

## 5. Zeichenstil und Bild-KI-Vorgaben

1. Keine Texte, Zahlen, Preise, Tastaturhinweise, Logos oder Wasserzeichen in Hintergruende einbetten. Die Anwendung rendert sie dynamisch.
2. Menue-/Welt-Hintergruende separat mit 1920x1080, 16:9, opakem Hintergrund ausgeben. Kein Crop und keine Transparenz. Menuebereiche mit Titel und Controls ruhig halten.
3. Weltgrafiken duerfen den Comicrahmen enthalten; innerhalb der echten Boardflaeche (120,120)-(1800,960) keine Rasterlinien, Zellmarkierungen oder kontraststarken Dekoobjekte. Das Board und seine Rasterlinien werden programmatisch gerendert.
4. Falls Controls als Grafik ersetzt werden: Panels, variable Karten und Buttons ohne Schrift erstellen; fuer variable Breite Nine-Patch-kompatible Kanten und ruhige/kachelbare Mitte. Keine Nine-Patches fuer Hintergruende, Icons, Aepfel oder Snake-Segmente.
5. Fuer Power-up-Icons 128x128 quadratisch mit transparentem Hintergrund; ein Motiv pro Datei. Die zehn vorhandenen SVGs als Referenz erhalten. Keine Motive als UI-Text oder Kartenrahmen generieren.
6. Vorhandene Skin-PNGs sind einzeln und transparent. Anschluesse, Zentrum/Pivot, Aussenkontur und Dateiaufteilung erhalten; nicht in ein Atlasbild zusammenfassen.
7. Gegner, Bossformen, Warnfelder, Projektile und animierte Power-up-Effekte sind prozedural. Ein Bild-KI-Auftrag dafuer benoetigt separate Anforderungen je Motiv; diese Spezifikation fordert keine Migration an.
8. Vor Projektuebernahme Herkunft und Nutzungsrechte aller neuen Assets klaeren und dokumentieren. Exportpruefung: Abmessungen, Transparenz, Textfreiheit, Silhouette, Safe-Zone und unverzerrte Skalierung.

## 6. Grenzen der Bestandsaufnahme

- Keine neue Spielinstanz gestartet und keine Screenshots erstellt. Vorhandene Capture-Serie ist synthetisch und nicht jeder Screenzustand ist abgebildet.
- Keine Godot-Tests fuer diese Analyse durchgefuehrt. Vorhandene Test-/Capturehistorie steht in `godot/TESTING.md` und ist hier kein neuer Testerfolg.
- Highscores, Audio, Rundenzwischenbild, Bossintro/-HUD, Sieg und Sandbox-Endzustaende wurden aus Builder-Code beschrieben, nicht separat visuell gemessen.
- Systemschrift-Fallbackfolge ist aus dem Theme bekannt; die effektiv installierte Schrift und reale Metriken auf anderen Geraeten sind nicht geprueft.
- Zielmonitor, DPI-Skalierung, Vollbildmodi und sonstige reale Displayformate wurden nicht geprueft. Screenshotreferenzen beweisen keine Bedienbarkeit.
- Popupdarstellung des nativen ColorPicker-/OptionButton-Systems kann je Fenster/OS variieren und ist nicht mit fester Pixelgroesse im Code abgebildet.
- Die alten 1254x1254 Bodenbilder haben noch Appearance-Katalogpfade, werden aber nicht im aktuellen Boardrenderer abgerufen. Ob sie kuenftig wieder verwendet werden, ist offen.

## 7. Relevante Quellorte

`godot/project.godot`, `godot/scenes/main.tscn`, `godot/scripts/ui/snake_menus.gd`, `arcade_theme.gd`, `arcade_button.gd`, `power_up_shop_view.gd`, `power_up_shop_card.gd`, `ability_status_view.gd`, `sandbox_menu_view.gd`, `audio_settings_view.gd`, `godot/scripts/presentation/board_layout.gd`, `board_background.gd`, `world_environment.gd`, `board_view.gd`, `snake_comic_art.gd`, `collectible_apple_art.gd`, `active_ability_art.gd`, `godot/scripts/data/appearance_catalog.gd`, `godot/scripts/powerups/power_up_definition.gd`, `godot/resources/powerups/*.tres`.