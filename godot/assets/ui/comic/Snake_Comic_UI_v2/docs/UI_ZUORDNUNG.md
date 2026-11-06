# Zuordnung zum bestehenden UI

Alle Rechtecke sind (x,y,Breite,Höhe) im vorhandenen logischen Menücanvas 736 × 720, sofern nicht ausdrücklich anders bezeichnet. Angaben beschreiben den Bestand und sind keine Layoutänderung. base/glass bedeuten ui/panels/base.png beziehungsweise glass.png. Wiederverwendung ist beabsichtigt.

| Ansicht/Bereich | Ressource und bestehender Einsatz |
|---|---|
| Hauptmenü | glass für Hero (32,112,672,244); base für Aktionen (32,406,672,184); Buttonfamilie für optionales Fortsetzen (32,354,672,42) und Aktionen |
| Spielmodus | base für Klassisch (32,226,672,142) und Roguelike (32,386,672,142); Buttons für Sandbox (32,548,672,54) und Zurück (32,618,672,54); passende classic/roguelike/sandbox-Navigation |
| Einstellungen | color_swatch_frame für dynamische Farbflächen ab y228; Buttonfamilie für Schwierigkeit (32,302,672,48); base für Skinvorschau (32,386,672,76) und Weltstreifen (32,501,672,76); toggle_on/off für bestehende Optionen ab y587 |
| Grafik | base für Moduszeile (32,243,672,76); Buttons und down-Icon für vorhandene Auswahlfelder, Auflösungsbuttons in drei Spalten ab y369; Toggles ab y511; keine neuen nativen Popupgrössen |
| Audio | base (32,217,672,392); slider_track und slider_handle für drei vorhandene Reglergruppen mit 96 Abstand; audio/mute und toggle-Zustände gemäss bestehender Stummschaltung |
| Skins | base als wiederverwendbare Unterlage der zwölf Karten, vier Spalten, ungefähr 159 × 83; Auswahl per Button-selected; base für Musterzeile (32,519,672,76). Vorhandene Skinvorschauen bleiben |
| Highscores | base (32,210,672,320); vorhandener Text-/Scrollbereich (48,222,640,296); zehn dynamische Zeilen oder bestehender Leerzustand; Zurück (32,552,672,54) |
| Pause | base (104,154,528,436); Buttonfamilie für Aktionen im vorhandenen Bereich (144,308,448,222) |
| Rundenabschluss | base (88,132,560,462); base für bestehende Statistikfelder 240 × 78; Aktionen (120,421,496,116); completion-Effekt |
| Game Over | base (88,118,560,496); Statistikfelder 240 × 73; input/input_focus (120,338,496,52); game_over-Effekt und restart-Symbol |
| Sieg | vorhandene Siegansicht mit base, bestehenden Statistiktexten und Buttonfamilie; completion-Effekt gemeinsam mit Rundenabschluss; keine neuen Werte |
| Shop | eigener bestehender Bildschirmraum: drei card_*-Rahmen, bei 1920er Referenz ungefähr 363 × 380, Höhe 328–380; 128er Power-up-Icon in 54er Anzeigerechteck; owned_strip für vorhandene 83 hohe Besitzzeile; kompakte Buttons für 47 hohe Aktionen. purchase/reroll/rarity_glint als Feedback |
| Sandbox | base im vorhandenen Vollbildbereich minus 16, Innenabstand 18; kompakte Buttonfamilie für bestehende mindestens 150 × 40 grosse Controls und Tabs; scroll_track/thumb; vorhandene Eingaben und Optionen behalten |
| Bossintro | base (72,208,592,292); progress_track/fill für bestehenden Fortschritt (120,380,496,8); Aktionsbutton (120,414,496,54); boss_warning-Effekt |
| Boss-HUD | metric_panel, round und timer für vorhandenen Namen/Runde/Phase/Überlebenszeit. Keine Boss-Lebenspunkte hinzufügen |
| Spiel-HUD | metric_panel für vorhandene 66 hohe Informationsfelder, responsive Seitenleiste bis 224; score/highscore/round/timer/shield nach vorhandenem Modus. Klassisch drei, Roguelike vier Metriken beibehalten |
| Fähigkeiten | slot_inactive/active/selected/cooldown, jeweils 64er PNG; sieben vorhandene Slots, einer reserviert. icons/powerups anhand der Resource-ID zuordnen |
| Sammelobjekte | collectibles/apple_red und apple_gold, strikte Draufsicht; gemeinsame rote Apfelressource auch für HUD und Shop; apple_collect/golden_apple_collect für vorhandene Sammelrückmeldung |

## Gemeinsame Zustände

`ui/buttons/{normal,hover,pressed,disabled,selected}.png` ist die vollständige wiederverwendbare Familie. Die gleichnamigen `_compact`-Dateien sind für kleinere Controls. Nicht für jeden Textbutton eine neue PNG erzeugen. Eingabefeld besitzt normal/focus; Toggle off/on. Native ColorPicker-/OptionButton-Popups bleiben vorhandene Controls. Farbinhalt des Swatches und Fortschritts-/Cooldownwerte bleiben dynamisch.

## Power-ups

Die Dateinamen unter icons/powerups entsprechen den Resource-IDs der Bestandsaufnahme: shield, wall_portal, luck, apple_magnet, burrow, frost_wave, time_slow, shock_wave, rewind, phoenix, predator, doppelganger, sprint, static_field, apple_breeder, fire_tail, snake_king, time_thief, fate_dice, cosmic_suction, unstoppable, black_hole. Die letzten drei tragen eine stärkere kosmische Lichtgestaltung. Das Motiv vermittelt die Grundidee; es definiert keine zusätzlichen Spielregeln.
